/obj/structure/machinery/door/window
	name = "interior door"
	desc = "A strong door."
	icon = 'icons/obj/structure/window/window_panes.dmi'
	icon_state = "left"
	var/base_state = "left"
	alpha = 196
	layer = SIDE_WINDOW_LAYER
	min_force = 4
	hitsound = 'sound/effects/glass_hit.ogg'
	maxhealth = OBJECT_HEALTH_MEDIUM
	visible = 0.0
	atom_flags = ATOM_FLAG_CHECKS_BORDER
	opacity = 0
	var/obj/item/airlock_electronics/electronics = null
	/// The thrown mob currently breaking through the windoor, allowing it to finish moving through before the windoor is deleted.
	var/datum/weakref/mob_breakthrough_mob
	explosion_resistance = 5
	air_properties_vary_with_direction = 1

	atmos_canpass = CANPASS_PROC
	pass_flags_self = PASSGLASS
	supports_painting = TRUE

/obj/structure/machinery/door/window/Initialize(mapload)
	. = ..()
	if (!mapload)
		update_nearby_tiles()

	if (LAZYLEN(req_access))
		icon_state = "[icon_state]"
		base_state = icon_state
	update_icon()

/obj/structure/machinery/door/window/update_icon()
	// Match pane layering so people north of the glass appear behind it.
	layer = (dir == SOUTH || dir == NORTH) ? ABOVE_HUMAN_LAYER : initial(layer)
	if(!density != !operating) //XOR, baby
		icon_state = base_state
	else
		icon_state = "[base_state]open"
	update_emissive_block()

/obj/structure/machinery/door/window/Destroy()
	density = FALSE
	update_nearby_tiles()
	return ..()

/obj/structure/machinery/door/window/CollidedWith(atom/bumped_atom)
	//Fucking snowflake code
	SHOULD_CALL_PARENT(FALSE)
	SEND_SIGNAL(src, COMSIG_ATOM_BUMPED, bumped_atom)

	var/mob/M = bumped_atom
	if (!( ROUND_IS_STARTED ) || operating || !density || !istype(M) || !allowed(M))
		return

	if(ishuman(M) || isrobot(M) || isbot(M) || istype(M, /mob/living/simple_animal/spiderbot) || ismech(M))
		INVOKE_ASYNC(src, PROC_REF(handle_collision_opening), M)

/obj/structure/machinery/door/window/proc/handle_collision_opening(var/mob/M)
	if(!operable())
		if(do_after(M, 1 SECOND, src))
			// The VM here is before open and the wording is backwards because density gets set after a background sleep in open
			visible_message("\The [M] [density ? "pushes" : "pulls"] \the [src] [density ? "open" : "closed"].", visible_message_flags = LOCAL_MESSAGE)
			open()
	else
		open()
		addtimer(CALLBACK(src, PROC_REF(close)), check_access(null) ? 5 SECONDS : 2 SECONDS)

/obj/structure/machinery/door/window/allowed(mob/M)
	. = ..()
	if(!operable() || !density) // Unpowered windoors can just be slid open, open windoors can always be closed
		return TRUE
	use_power_oneoff(50) // Just powering the RFID and maybe a weak motor
	if(operable() && . == FALSE)
		flick("[base_state]deny", src)

/obj/structure/machinery/door/window/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(mover?.movement_type & PHASING)
		return TRUE
	var/movingdir = get_dir(loc,target)
	if(movingdir == 0)
		movingdir = get_dir(loc,mover)
	if(movingdir & dir)
		if(air_group)
			return FALSE
		return !density || try_mob_breakthrough(mover)
	else
		return TRUE

/obj/structure/machinery/door/window/CheckExit(atom/movable/mover as mob|obj, turf/target as turf)
	if(istype(mover) && mover.pass_flags & PASSGLASS)
		return 1
	if(get_dir(loc, target) == dir)
		return !density || try_mob_breakthrough(mover)
	else
		return 1

/obj/structure/machinery/door/window/CanAStarPass(to_dir, datum/can_pass_info/pass_info, turf/entered_turf)
	return !(to_dir & dir) || (pass_info.movement_type & PHASING) || ..()

/obj/structure/machinery/door/window/CanAStarExit(to_dir, datum/can_pass_info/pass_info, turf/source_turf)
	return to_dir != dir || (pass_info.pass_flags & PASSGLASS) || ..()

/// Allows a thrower with twice the thrown mob's effective mass in lift capacity to send them through a windoor.
/obj/structure/machinery/door/window/proc/try_mob_breakthrough(atom/movable/mover)
	if(!isliving(mover) || !mover.throwing)
		return FALSE

	var/mob/living/thrown_mob = mover
	var/mob/living/thrower = mover.throwing.get_thrower()
	if(!istype(thrower) || thrower == thrown_mob)
		return FALSE
	if(thrower.get_lift_capacity() < thrown_mob.get_effective_mass() * MOB_STRENGTH_VERY_STRONG)
		return FALSE

	if(mob_breakthrough_mob)
		return mob_breakthrough_mob.resolve() == thrown_mob
	mob_breakthrough_mob = WEAKREF(thrown_mob)
	addtimer(CALLBACK(src, PROC_REF(complete_mob_breakthrough), WEAKREF(thrown_mob), mover.throwing.speed), 0)
	return TRUE

/// Hurts the thrown mob and destroys the windoor after movement through it has been permitted.
/obj/structure/machinery/door/window/proc/complete_mob_breakthrough(datum/weakref/thrown_mob_ref, throw_speed)
	mob_breakthrough_mob = null
	var/mob/living/thrown_mob = thrown_mob_ref.resolve()
	if(!istype(thrown_mob) || QDELETED(src))
		return
	thrown_mob.turf_collision(src, throw_speed, SFX_GLASS_CRACK)
	on_death(display_message = TRUE)

/obj/structure/machinery/door/window/open(var/forced=FALSE)
	set waitfor = FALSE

	if(!can_open() && !forced)
		return FALSE
	operating = TRUE
	flick("[base_state]opening", src)
	playsound(src.loc, 'sound/machines/windowdoor.ogg', 100, 1)
	update_icon()
	sleep(1 SECOND)

	explosion_resistance = 0
	set_density(FALSE)
	update_nearby_tiles()
	operating = FALSE
	return TRUE

/obj/structure/machinery/door/window/close(var/forced=FALSE)
	set waitfor = FALSE

	if (!can_close() && !forced)
		return FALSE
	operating = TRUE
	flick("[base_state]closing", src)
	playsound(src.loc, 'sound/machines/windowdoor.ogg', 100, 1)
	update_icon()

	set_density(TRUE)
	explosion_resistance = initial(explosion_resistance)
	update_nearby_tiles()

	sleep(1 SECOND)

	operating = FALSE
	return 1

/obj/structure/machinery/door/window/on_death(damage, damage_flags, damage_type, armor_penetration, obj/weapon, display_message = FALSE)
	new /obj/item/trash/broken_electronics(loc)
	new /obj/item/material/shard(loc)
	var/obj/item/stack/cable_coil/CC = new /obj/item/stack/cable_coil(loc)
	CC.amount = 2
	CC.update_icon()
	src.density = FALSE
	playsound(src, SFX_BREAK_GLASS, 70, 1)
	if(display_message)
		visible_message("[src] shatters!", visible_message_flags = LOCAL_MESSAGE)
	qdel(src)

/obj/structure/machinery/door/window/attack_hand(mob/user as mob)
	. = ..()
	var/mob/living/carbon/human/H = user
	if(istype(H) && H.species.can_shred(H))
		user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
		playsound(src.loc, 'sound/effects/glass_hit.ogg', 75, 1)
		user.visible_message(SPAN_DANGER("[user] smashes against [src]."),
								SPAN_DANGER("You smash against [src]!"))
		add_damage(25)
		return
	else
		return attackby(null, user)

/obj/structure/machinery/door/window/emag_act(var/remaining_charges, var/mob/user)
	if (density && operable())
		emagged = 1
		flick("[src.base_state]spark", src)
		sleep(6)
		open()
		desc = "A strong door. It keeps trying to close, but is jammed."
		return 1

/obj/structure/machinery/door/window/attackby(obj/item/attacking_item, mob/user)

	//If it's in the process of opening/closing, ignore the click
	if (operating)
		return TRUE

	if(istype(attacking_item, /obj/item/paint_sprayer))
		var/obj/item/paint_sprayer/sprayer = attacking_item
		sprayer.paint_colourable(src, user)
		return TRUE

	//Emags and ninja swords? You may pass.
	if (istype(attacking_item, /obj/item/melee/energy/blade))
		if(emag_act(10, user))
			spark(src.loc, 5)
			playsound(src.loc, SFX_SPARKS, 50, 1)
			playsound(src.loc, 'sound/weapons/blade.ogg', 50, 1)
			visible_message(SPAN_WARNING("The glass door was sliced open by [user]!"), visible_message_flags = LOCAL_MESSAGE)
		return TRUE

	//If it's emagged, crowbar can pry electronics out.
	if (emagged == 1 && attacking_item.tool_behaviour == TOOL_CROWBAR)
		user.visible_message("[user] dismantles the windoor.", "You start to dismantle the windoor.")
		if(attacking_item.use_tool(src, user, 60, volume = 50))
			to_chat(user, SPAN_NOTICE("You dismantled the windoor!"))
			new /obj/item/trash/broken_electronics(loc)
			var/obj/item/stack/cable_coil/CC = new /obj/item/stack/cable_coil(loc)
			CC.amount = 2
			var/obj/item/stack/material/glass/reinforced/rglass = new /obj/item/stack/material/glass/reinforced(loc)
			rglass.amount = 5
			qdel(src)
		return TRUE

	if(isobj(attacking_item) && attacking_item.tool_behaviour == TOOL_CROWBAR && user.a_intent == I_HELP)
		if(!operable())
			visible_message("\The [user] forces \the [src] [density ? "open" : "closed"].", visible_message_flags = LOCAL_MESSAGE)
			if(density)
				open(TRUE)
			else
				close(TRUE)
		else
			to_chat(user, SPAN_NOTICE("\The [src]'s motors resist your efforts to force it."))
		return TRUE

	//If it's a weapon, smash windoor. Unless it's an id card, agent card, ect.. then ignore it (Cards really shouldnt damage a door anyway)
	if(src.density && istype(attacking_item, /obj/item) && !istype(attacking_item, /obj/item/card))
		user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
		var/aforce = attacking_item.force
		playsound(src.loc, 'sound/effects/glass_hit.ogg', 75, 1)
		visible_message(SPAN_DANGER("[src] was hit by [attacking_item]."), visible_message_flags = LOCAL_MESSAGE)
		if(attacking_item.damtype == DAMAGE_BRUTE || attacking_item.damtype == DAMAGE_BURN)
			add_damage(aforce, attacking_item.damage_flags(), attacking_item.damtype, attacking_item.armor_penetration, attacking_item)
		return TRUE

	if(!istype(attacking_item, /obj/item/forensics))
		src.add_fingerprint(user)

	if(allowed(user))
		if(!operable())
			if (!user.Adjacent(src))
				to_chat(user, SPAN_WARNING("\The [src] is unpowered."))
				return TRUE
			if(!do_after(user, 1 SECOND, src))
				return TRUE
			visible_message("\The [user] [density ? "pushes" : "pulls"] \the [src] [density ? "open" : "closed"].", visible_message_flags = LOCAL_MESSAGE)
		if (src.density)
			open()
		else
			close()
		return TRUE

/obj/structure/machinery/door/window/brigdoor
	name = "secure door"
	icon = 'icons/obj/structure/window/window_panes.dmi'
	icon_state = "leftsecure"
	base_state = "leftsecure"
	req_access = list(/datum/access/horizon/security::id)
	maxhealth = OBJECT_HEALTH_VERY_HIGH

	var/id = null

/obj/structure/machinery/door/window/brigdoor/allowed(mob/M)
	if(!operable()) // Brigdoors are the exception to the "fail open" windoor - they lock closed
		to_chat(M, SPAN_WARNING("\The [src] refuses to budge in its unpowered state."))
		return FALSE
	. = ..()

/obj/structure/machinery/door/window/brigdoor/power_change()
	..()
	if((stat & NOPOWER) && !density)
		close(TRUE)

/obj/structure/machinery/door/window/northleft
	dir = NORTH

/obj/structure/machinery/door/window/eastleft
	dir = EAST

/obj/structure/machinery/door/window/westleft
	dir = WEST

/obj/structure/machinery/door/window/southleft
	dir = SOUTH

/obj/structure/machinery/door/window/northright
	dir = NORTH
	icon_state = "right"
	base_state = "right"

/obj/structure/machinery/door/window/eastright
	dir = EAST
	icon_state = "right"
	base_state = "right"

/obj/structure/machinery/door/window/westright
	dir = WEST
	icon_state = "right"
	base_state = "right"

/obj/structure/machinery/door/window/southright
	dir = SOUTH
	icon_state = "right"
	base_state = "right"

/obj/structure/machinery/door/window/brigdoor/northleft
	dir = NORTH

/obj/structure/machinery/door/window/brigdoor/eastleft
	dir = EAST

/obj/structure/machinery/door/window/brigdoor/westleft
	dir = WEST

/obj/structure/machinery/door/window/brigdoor/southleft
	dir = SOUTH

/obj/structure/machinery/door/window/brigdoor/northright
	dir = NORTH
	icon_state = "rightsecure"
	base_state = "rightsecure"

/obj/structure/machinery/door/window/brigdoor/eastright
	dir = EAST
	icon_state = "rightsecure"
	base_state = "rightsecure"

/obj/structure/machinery/door/window/brigdoor/westright
	dir = WEST
	icon_state = "rightsecure"
	base_state = "rightsecure"

/obj/structure/machinery/door/window/brigdoor/southright
	dir = SOUTH
	icon_state = "rightsecure"
	base_state = "rightsecure"

/obj/structure/machinery/door/window/desk
	name = "desk door"
	icon = 'icons/obj/structure/window/desk_windoors.dmi'

/obj/structure/machinery/door/window/desk/northleft
	dir = NORTH

/obj/structure/machinery/door/window/desk/eastleft
	dir = EAST

/obj/structure/machinery/door/window/desk/westleft
	dir = WEST

/obj/structure/machinery/door/window/desk/southleft
	dir = SOUTH

/obj/structure/machinery/door/window/desk/northright
	dir = NORTH
	icon_state = "right"
	base_state = "right"

/obj/structure/machinery/door/window/desk/eastright
	dir = EAST
	icon_state = "right"
	base_state = "right"

/obj/structure/machinery/door/window/desk/westright
	dir = WEST
	icon_state = "right"
	base_state = "right"

/obj/structure/machinery/door/window/desk/southright
	dir = SOUTH
	icon_state = "right"
	base_state = "right"
