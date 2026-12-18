/obj/structure/barricade/plasteel
	STACK_RECIPE(folding_plasteel_barricade, MATERIAL_PLASTEEL, "folding plasteel barricade", time = 12 SECONDS, on_floor = TRUE, required_tool = /obj/item/weldingtool, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	parent_type = /obj/structure/barricade/panel
	name = "folding plasteel barricade"
	desc = "A sturdy barricade made out of plasteel panels. It can be lowered to allow passage."
	icon = 'icons/obj/structure/barricade/plasteel.dmi'
	icon_state = "plasteel_closed_0"
	maxhealth = 800
	armor = list(
		MELEE = 0,
		BULLET = ARMOR_BALLISTIC_PISTOL,
		LASER = ARMOR_LASER_KEVLAR,
		ENERGY = 30,
		BOMB = 0,
		BIO = ARMOR_BIO_SHIELDED,
		FIRE = 80
	)
	stack_type = /obj/item/stack/material/plasteel
	material = MATERIAL_PLASTEEL
	build_amt = 8
	stack_amount = 8
	destroyed_stack_amount = 4
	hitsound = 'sound/effects/metalhit.ogg'
	barricade_type = "plasteel"
	coverage = 90
	density = FALSE
	closed = TRUE
	disassembly_time = 8 SECONDS
	var/linked = FALSE
	var/linkable = TRUE
	var/hasconnectionoverlay = TRUE
	var/next_flip = 0

/obj/structure/barricade/plasteel/update_icon()
	..()
	if(!linked || !anchored || !hasconnectionoverlay)
		return
	for(var/direction in GLOB.cardinals)
		if(direction & (dir | REVERSE_DIR(dir)))
			continue
		for(var/obj/structure/barricade/plasteel/cade in get_step(src, direction))
			if(cade.dir == dir && cade.linked && cade.anchored && cade.closed == closed)
				AddOverlays(image(icon, icon_state = closed ? "[barricade_type]_closed_connection_[direction]" : "[barricade_type]_connection_[direction]"))

/obj/structure/barricade/plasteel/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use an empty hand to raise or lower this barricade."
	if(linkable)
		. += "Use a crowbar on secured barricades to link them to adjacent, aligned barricades."

/obj/structure/barricade/plasteel/crowbar_act(mob/living/user, obj/item/tool)
	if(..())
		return TRUE
	if(build_state != BARRICADE_BSTATE_SECURED || !linkable || !anchored)
		return FALSE
	if(busy)
		return TRUE
	linked = !linked
	tool.play_tool_sound(src, 25)
	balloon_alert_to_viewers(linked ? "linked" : "unlinked")
	refresh_connections()
	return TRUE

/obj/structure/barricade/plasteel/wrench_act(mob/living/user, obj/item/tool)
	var/was_anchored = anchored
	. = ..()
	if(was_anchored != anchored)
		if(!anchored)
			linked = FALSE
		refresh_connections()

/obj/structure/barricade/plasteel/Destroy()
	var/turf/T = get_turf(src)
	linked = FALSE
	. = ..()
	if(T)
		for(var/direction in GLOB.cardinals)
			for(var/obj/structure/barricade/plasteel/cade in get_step(T, direction))
				cade.update_icon()

/obj/structure/barricade/plasteel/proc/refresh_connections()
	update_icon()
	for(var/direction in GLOB.cardinals)
		for(var/obj/structure/barricade/plasteel/cade in get_step(src, direction))
			cade.update_icon()

/obj/structure/barricade/plasteel/attack_hand(mob/user)
	if(!Adjacent(user) || !user.can_fine_manipulate() || use_check_and_message(user))
		return FALSE
	. = ..()
	if(. || QDELETED(src))
		return .
	if(!anchored || busy)
		return FALSE
	if(world.time < next_flip)
		balloon_alert(user, "flipped too recently")
		return TRUE
	user.visible_message(SPAN_NOTICE("[user] [closed ? "raises" : "lowers"] [src]."), SPAN_NOTICE("You [closed ? "raise" : "lower"] [src]."))
	toggle_closed(!closed)
	return TRUE

/// Updates a connected row exactly once, including barricades already in the desired state.
/obj/structure/barricade/plasteel/proc/toggle_closed(new_closed)
	var/list/obj/structure/barricade/plasteel/pending = list(src)
	var/list/obj/structure/barricade/plasteel/visited = list(src)
	while(length(pending))
		var/obj/structure/barricade/plasteel/cade = pending[length(pending)]
		pending.len--
		if(cade.closed != new_closed)
			cade.closed = new_closed
			cade.density = !new_closed
			cade.next_flip = world.time + 1 SECOND
			playsound(cade, 'sound/items/wrench.ogg', 25, TRUE)
		if(!cade.linked || !cade.anchored)
			continue
		for(var/direction in GLOB.cardinals)
			if(direction & (cade.dir | REVERSE_DIR(cade.dir)))
				continue
			for(var/obj/structure/barricade/plasteel/neighbor in get_step(cade, direction))
				if(neighbor.dir != cade.dir || !neighbor.linked || !neighbor.anchored || (neighbor in visited))
					continue
				visited += neighbor
				pending += neighbor
	for(var/obj/structure/barricade/plasteel/cade as anything in visited)
		cade.refresh_connections()

/obj/structure/barricade/plasteel/wired
	is_wired = TRUE
