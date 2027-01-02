/// Checks a barricade's physical edge, including the opposite edge of the neighboring turf.
/proc/can_place_barricade(turf/T, direction, obj/structure/barricade/ignored)
	if(!istype(T) || !isfloor(T) || T.density || istype(T, /turf/space) || !(direction in GLOB.cardinals))
		return FALSE

	var/turf/other = get_step(T, direction)
	if(!other || other.density)
		return FALSE

	for(var/obj/O in T)
		if(O == ignored || QDELETED(O))
			continue
		if(istype(O, /obj/structure/barricade) && O.dir == direction)
			return FALSE
		if(O.density && (!(O.atom_flags & ATOM_FLAG_CHECKS_BORDER) || O.dir & direction))
			return FALSE

	for(var/obj/O in other)
		if(O == ignored || QDELETED(O))
			continue
		if((O.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (O.dir & REVERSE_DIR(direction)) && (O.density || istype(O, /obj/structure/barricade)))
			return FALSE

	return TRUE

ABSTRACT_TYPE(/obj/structure/barricade)
	stack_recipe_type = /datum/stack_recipe/barricade
	climbable = TRUE
	anchored = TRUE
	density = TRUE
	atom_flags = ATOM_FLAG_CHECKS_BORDER
	maxhealth = OBJECT_HEALTH_LOW
	pass_flags_self = LETPASSTHROW
	/// Stack recovered when disassembled or destroyed.
	var/obj/item/stack/stack_type
	var/stack_amount = 5
	var/destroyed_stack_amount = 0
	/// Maximum projectile interception chance at full integrity.
	var/coverage = 80
	var/barricade_type = "barricade"
	var/can_change_dmg_state = TRUE
	var/damage_state = BARRICADE_DMG_NONE
	/// For folding barricades, TRUE means the barricade is lowered.
	var/closed = FALSE
	/// Whether this type supports barbed wire.
	var/can_wire = FALSE
	var/is_wired = FALSE
	/// Nonzero for structures that can be collected using a shovel.
	var/shovel_disassembly_time = 0

/datum/stack_recipe/barricade
	lock_placement = TRUE

/datum/stack_recipe/barricade/check_placement(mob/living/user, direction)
	var/turf/site = get_turf(user)
	if(user.loc != site || !can_place_barricade(site, direction))
		return "Blocked edge"
	return ..()

/datum/stack_recipe/barricade/create_product(loc, dir, mob/user)
	return new result_type(loc, user, dir)

/obj/structure/barricade/Initialize(mapload, mob/user, direction)
	if(direction)
		set_dir(direction)
	if(is_wired)
		climbable = FALSE
	. = ..()
	if(is_wired)
		set_maxhealth(maxhealth + BARRICADE_WIRE_HEALTH)
		add_health(BARRICADE_WIRE_HEALTH)
	update_health()

/obj/structure/barricade/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(!anchored)
		. += "Alt-click to rotate this barricade."
	. += "Fire across the barricade from directly behind it to avoid obstructing your shots."

/obj/structure/barricade/upgrade_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(can_wire && !is_wired)
		. += "Use a length of barbed wire on this barricade to prevent climbing and make it hazardous to attack at close range."

/obj/structure/barricade/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(is_wired)
		. += "Wirecutters can remove the barbed wire."
	if(shovel_disassembly_time)
		. += "Use a shovel to take the barricade apart."

/obj/structure/barricade/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(is_wired)
		. += SPAN_INFO("Barbed wire covers the top of this barricade, preventing it from being climbed.")

/obj/structure/barricade/update_icon()
	CutOverlays()
	icon_state = get_barricade_icon_state()

	if(!closed)
		switch(dir)
			if(SOUTH)
				layer = ABOVE_HUMAN_LAYER
			if(NORTH)
				layer = initial(layer) - 0.01
			else
				reset_plane_and_layer()

		if(!anchored)
			reset_plane_and_layer()
	else
		layer = OBJ_LAYER

	if(is_wired)
		AddOverlays(image(icon, icon_state = closed ? "[barricade_type]_closed_wire" : "[barricade_type]_wire"))

	..()

/obj/structure/barricade/proc/get_barricade_icon_state()
	var/state = closed ? "[barricade_type]_closed" : barricade_type
	return can_change_dmg_state ? "[state]_[damage_state]" : state

/// Coverage and durability are separate; even a damaged barricade retains some coverage.
/obj/structure/barricade/proc/get_coverage()
	if(!anchored || !density || !maxhealth)
		return 0
	return coverage * max(0.3, health / maxhealth)

/obj/structure/barricade/CanAStarPass(to_dir, datum/can_pass_info/pass_info, turf/entered_turf)
	return !(to_dir & dir) || (pass_info.movement_type & PHASING) || ..()

/obj/structure/barricade/CanPass(atom/movable/mover, turf/target, height = 1.5, air_group = 0)
	if(!mover || !density || (mover.movement_type & PHASING) || air_group || !height)
		return TRUE
	if(!(get_dir(loc, target) & dir))
		return TRUE
	if(istype(mover, /obj/projectile))
		return check_cover(mover)
	if(mover.throwing)
		if(is_wired && isliving(mover))
			return FALSE
		return !prob(get_coverage() / 3)
	return ..()

/obj/structure/barricade/CheckExit(atom/movable/mover, turf/target)
	if(!mover || !density || (mover.movement_type & PHASING) || !(get_dir(loc, target) & dir))
		return TRUE
	if(istype(mover, /obj/projectile))
		return check_cover(mover, TRUE)
	if(mover.throwing)
		if(is_wired && isliving(mover))
			return FALSE
		return !prob(get_coverage() / 3)
	return !!(mover.pass_flags & pass_flags_self)

/// Only decides whether a projectile crosses the edge. The projectile collision pipeline handles impacts.
/obj/structure/barricade/proc/check_cover(obj/projectile/projectile, leaving = FALSE)
	if(projectile.impacted[weak_reference] || (projectile.movement_type & PHASING))
		return TRUE
	if(projectile.original == src)
		return FALSE
	if(leaving && projectile.starting && get_dist(projectile.starting, src) <= 1)
		return TRUE
	return !prob(get_coverage())

/obj/structure/barricade/can_climb(mob/living/user, post_climb_check = FALSE)
	if(!density)
		return FALSE
	if(is_wired)
		to_chat(user, SPAN_WARNING("The barbed wire prevents you from climbing over [src]!"))
		return FALSE
	if(!..())
		return FALSE

	var/turf/our_turf = get_turf(src)
	var/turf/other = get_step(our_turf, dir)
	if(user.loc != our_turf && user.loc != other)
		return FALSE
	var/turf/destination = user.loc == our_turf ? other : our_turf
	if(!destination || destination.density)
		return FALSE
	for(var/obj/O in destination)
		if(O == src || !O.density || (O.atom_flags & ATOM_FLAG_CHECKS_BORDER))
			continue
		return FALSE
	return TRUE

/obj/structure/barricade/attack_robot(mob/user)
	return attack_hand(user)

/obj/structure/barricade/attackby(obj/item/attacking_item, mob/user, params)
	if(user?.a_intent == I_HURT && attacking_item.force && !(attacking_item.item_flags & ITEM_FLAG_NO_BLUDGEON))
		wire_retaliation(user)
	return ..()

/obj/structure/barricade/attack_generic(mob/user, damage, attack_message, environment_smash, armor_penetration, attack_flags, damage_type)
	if(!damage || !isliving(user))
		return FALSE
	var/mob/living/attacker = user
	attacker.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	visible_message(SPAN_DANGER("[attacker] [attack_message ? attack_message : "hits"] [src]!"), visible_message_flags = LOCAL_MESSAGE)
	if(hitsound)
		playsound(src, hitsound, 50, TRUE)
	wire_retaliation(attacker)
	attacker.do_attack_animation(src)
	add_damage(damage, attack_flags, damage_type ? damage_type : DAMAGE_BRUTE, armor_penetration)
	return TRUE

/obj/structure/barricade/proc/wire_retaliation(mob/living/attacker)
	if(!is_wired || !density || !isliving(attacker) || !Adjacent(attacker))
		return
	visible_message(SPAN_DANGER("The barbed wire on [src] slices into [attacker]!"), visible_message_flags = LOCAL_MESSAGE)
	attacker.apply_damage(5, DAMAGE_BRUTE, attacker.get_active_held_item_slot(), "barbed wire", DAMAGE_FLAG_SHARP|DAMAGE_FLAG_EDGE, 25)

/obj/structure/barricade/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	. = ..()
	if(. || user.a_intent == I_HURT)
		return
	if(istype(tool, /obj/item/stack/barbed_wire))
		var/obj/item/stack/barbed_wire/wire = tool
		if(!can_wire || is_wired)
			return ITEM_INTERACT_BLOCKING
		balloon_alert_to_viewers("adding wire...")
		if(do_after(user, 2 SECONDS, src, DO_REPAIR_CONSTRUCT) && !QDELETED(src) && !QDELETED(wire) && user.get_active_hand() == wire && user.can_use_held_item(wire) && !is_wired && wire.use(1))
			playsound(src, 'sound/effects/barbed_wire_movement.ogg', 25, TRUE)
			is_wired = TRUE
			climbable = FALSE
			RemoveElement(/datum/element/climbable)
			set_maxhealth(maxhealth + BARRICADE_WIRE_HEALTH)
			add_health(BARRICADE_WIRE_HEALTH)
		return ITEM_INTERACT_SUCCESS
	if(stack_type && istype(tool, stack_type))
		return apply_stack(user, tool)
	if(shovel_disassembly_time && tool.is_shovel())
		return disassemble_with_tool(user, tool, shovel_disassembly_time)

/obj/structure/barricade/proc/disassemble_with_tool(mob/living/user, obj/item/tool, delay)
	balloon_alert_to_viewers("disassembling...")
	if(tool.use_tool(src, user, delay, volume = 40) && !QDELETED(src))
		barricade_deconstruct(TRUE)
	return ITEM_INTERACT_SUCCESS

/// Handled by the appropriate material-specific repair or construction path.
/obj/structure/barricade/proc/apply_stack(mob/living/user, obj/item/stack/stack)
	return NONE

/obj/structure/barricade/proc/repair_with_stack(mob/living/user, obj/item/stack/stack, repair_amount)
	if(health >= maxhealth)
		balloon_alert(user, "already repaired")
		return ITEM_INTERACT_SUCCESS
	balloon_alert_to_viewers("repairing...")
	if(do_after(user, 2 SECONDS, src, DO_REPAIR_CONSTRUCT) && !QDELETED(src) && !QDELETED(stack) && user.get_active_hand() == stack && user.can_use_held_item(stack) && health < maxhealth && stack.use(1))
		add_health(repair_amount)
		balloon_alert_to_viewers("repaired")
	return ITEM_INTERACT_SUCCESS

/obj/structure/barricade/wirecutter_act(mob/living/user, obj/item/tool)
	if(!is_wired)
		return FALSE
	balloon_alert_to_viewers("removing wire...")
	if(!tool.use_tool(src, user, 2 SECONDS, volume = 25) || QDELETED(src) || !is_wired)
		return TRUE
	is_wired = FALSE
	climbable = initial(climbable)
	if(climbable)
		AddElement(/datum/element/climbable)
	// Removing wire reduces capacity, not the barricade's current damage.
	set_maxhealth(maxhealth - BARRICADE_WIRE_HEALTH, TRUE)
	update_health()
	new /obj/item/stack/barbed_wire(loc)
	balloon_alert_to_viewers("removed")
	return TRUE

/obj/structure/barricade/proc/barricade_deconstruct(disassembled = FALSE)
	if(QDELETED(src))
		return
	if(disassembled && is_wired)
		new /obj/item/stack/barbed_wire(loc)
	if(stack_type)
		var/recovered = disassembled ? get_refund_amount() : destroyed_stack_amount
		if(recovered > 0)
			new stack_type(loc, recovered)
	density = FALSE
	qdel(src)

/obj/structure/barricade/proc/get_refund_amount()
	return clamp(round(stack_amount * health / maxhealth), 0, stack_amount)

/obj/structure/barricade/ex_act(severity)
	switch(severity)
		if(1)
			add_damage(maxhealth, DAMAGE_FLAG_EXPLODE, DAMAGE_BRUTE)
		if(2)
			add_damage(maxhealth * 0.5, DAMAGE_FLAG_EXPLODE, DAMAGE_BRUTE)
		if(3)
			add_damage(maxhealth * 0.25, DAMAGE_FLAG_EXPLODE, DAMAGE_BRUTE)

/obj/structure/barricade/Move()
	. = ..()
	if(.)
		if(dir & EAST)
			set_dir(EAST)
		else if(dir & WEST)
			set_dir(WEST)
		update_icon()

/obj/structure/barricade/set_dir(ndir)
	var/old_dir = dir
	. = ..()
	if(dir != old_dir)
		update_icon()

/obj/structure/barricade/update_health()
	. = ..()
	if(!health || QDELETED(src))
		return
	update_damage_state()
	update_icon()

/obj/structure/barricade/add_health(repair_amount)
	. = ..()
	if(.)
		update_health()

/obj/structure/barricade/on_death(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	visible_message(SPAN_DANGER("[src] falls apart!"), visible_message_flags = LOCAL_MESSAGE)
	barricade_deconstruct()

/obj/structure/barricade/proc/update_damage_state()
	switch(round(health / maxhealth * 100))
		if(0 to 25)
			damage_state = BARRICADE_DMG_HEAVY
		if(25 to 50)
			damage_state = BARRICADE_DMG_MODERATE
		if(50 to 75)
			damage_state = BARRICADE_DMG_SLIGHT
		if(75 to INFINITY)
			damage_state = BARRICADE_DMG_NONE

/obj/structure/barricade/verb/count_rotate()
	set name = "Rotate Barricade Counter-Clockwise"
	set category = "Object"
	set src in oview(1)
	rotate(usr, 1)

/obj/structure/barricade/verb/clock_rotate()
	set name = "Rotate Barricade Clockwise"
	set category = "Object"
	set src in oview(1)
	rotate(usr, -1)

/obj/structure/barricade/rotate(mob/user, rotation_dir = -1)
	if(world.time <= user.next_move || !ishuman(user) || use_check_and_message(user))
		return
	if(anchored)
		balloon_alert(user, "fastened to the floor")
		return
	var/new_dir = turn(dir, 90 * rotation_dir)
	if(!can_place_barricade(get_turf(src), new_dir, src))
		balloon_alert(user, "edge occupied")
		return
	user.next_move = world.time + 3
	set_dir(new_dir)

/obj/structure/barricade/AltClick(mob/user)
	rotate(user)
