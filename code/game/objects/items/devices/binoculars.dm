/obj/item/binoculars

	name = "binoculars"
	desc = "A pair of binoculars."
	icon = 'icons/obj/item/binoculars.dmi'
	icon_state = "binoculars"
	item_state = "binoculars"
	action_button_name = "Toggle Binoculars"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	force = 11
	w_class = WEIGHT_CLASS_SMALL
	throwforce = 5.0
	throw_range = 15
	throw_speed = 3

	var/tileoffset = 7
	var/viewsize = 7

/obj/item/binoculars/attack_self(mob/user)
	if(do_after(user, 1.5 SECONDS))
		user.visible_message(SPAN_NOTICE("[user] looks into the binoculars."), SPAN_NOTICE("You look through the binoculars."))
		zoom(user, tileoffset, viewsize, show_zoom_message = FALSE)

/obj/item/binoculars/high_power
	name = "high power laser designator"
	desc = "A pair of high power binoculars, with a laser designator and communications link to ship targeting computers. Can be used to designate targets for ship weapons."
	icon_state = "binoculars_high"
	tileoffset = 8

	var/obj/effect/shuttle_landmark/automatic/laser_designated/designation
	var/mob/spotter
	var/list/obj/effect/overmap/visitable/ship/linked_ships = list()
	var/list/obj/structure/machinery/computer/ship/targeting/linked_targeting_consoles = list()

/obj/item/binoculars/high_power/Initialize()
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	return INITIALIZE_HINT_LATELOAD

/obj/item/binoculars/high_power/Destroy()
	if(spotter)
		UnregisterSignal(spotter, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(src, COMSIG_MOVABLE_MOVED)
	spotter = null
	QDEL_NULL(designation)
	return ..()

///Links the binoculars to the targetting consoles on the ship it spawns on. They can stil be re-linked to new consoles.
/obj/item/binoculars/high_power/LateInitialize()
	. = ..()
	var/obj/effect/overmap/visitable/ship/ship = get_map_sector(src)
	if(!istype(ship))
		return

	for(var/obj/structure/machinery/computer/ship/targeting/targeting_console in SSmachinery.machinery)
		if(get_map_sector(targeting_console) == ship)
			link_targeting_console(targeting_console)

/obj/item/binoculars/high_power/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += SPAN_NOTICE("Use these binoculars in hand to zoom in on distant objects.")
	. += SPAN_NOTICE("Clicking on a targeting console with the binoculars will link them to that console. Clicking on a target with the binoculars will designate that target for ship weapons.")
	. += SPAN_NOTICE("The binoculars can be unlinked from all consoles by right clicking and using the [SPAN_BOLD("Unlink All Targeting Consoles")] verb.")

/obj/item/binoculars/high_power/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	var/list/linked_ship_names = list()
	for(var/obj/effect/overmap/visitable/ship/ship in linked_ships)
		if(QDELETED(ship))
			continue

		linked_ship_names += ship.name

	if(length(linked_ship_names))
		. += SPAN_NOTICE("\The [src] is linked to [jointext(linked_ship_names, ", ")].")
	else
		. += SPAN_WARNING("\The [src] isn't linked to any ships.")

/obj/item/binoculars/high_power/proc/link_targeting_console(obj/structure/machinery/computer/ship/targeting/targeting_console, mob/user, announce = FALSE)
	if(!targeting_console || QDELETED(targeting_console))
		return FALSE

	LAZYDISTINCTADD(linked_targeting_consoles, targeting_console)
	var/obj/effect/overmap/visitable/ship/ship = get_map_sector(targeting_console)
	if(ship)
		LAZYDISTINCTADD(linked_ships, ship)
	if(announce)
		if(ship)
			to_chat(user, SPAN_NOTICE("You link \the [src] to \the [targeting_console]."))
			targeting_console.say("Laser designator link established.")
			playsound(targeting_console, 'sound/machines/compbeep1.ogg', 60)
		else
			to_chat(user, SPAN_NOTICE("You fail to link \the [src] to \the [targeting_console] because \the [targeting_console] is not connected to a ship."))
			playsound(targeting_console, 'sound/machines/buzz-two.ogg', 60)
			return FALSE
	return TRUE

/obj/item/binoculars/high_power/verb/unlink_all_consoles()
	set name = "Unlink All Targeting Consoles"
	set category = "Object"
	set src in usr

	if(use_check_and_message(usr))
		return

	if(!length(linked_targeting_consoles) && !length(linked_ships))
		to_chat(usr, SPAN_WARNING("\The [src] isn't linked to any targeting consoles or ships."))
		return

	linked_targeting_consoles.Cut()
	linked_ships.Cut()
	to_chat(usr, SPAN_NOTICE("You unlink \the [src] from all targeting consoles and ships."))

/obj/item/binoculars/high_power/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!user)
		return

	if(istype(target, /obj/structure/machinery/computer/ship/targeting))
		if(proximity_flag)
			link_targeting_console(target, user, TRUE)
		return

	var/turf/target_turf = get_turf(target)
	if(!target_turf)
		return

	visible_message(SPAN_NOTICE("\The [user] points the laser designator, switches on the beam and begins dialing in the range."))
	if(do_after(user, 2 SECONDS, src, DO_UNIQUE))
		QDEL_NULL(designation)
		designation = new(target_turf, user, src)
		if(!designation || QDELETED(designation)) //If this failed, don't ping the targeting consoles.
			return

		if(spotter != user)
			if(spotter)
				UnregisterSignal(spotter, COMSIG_MOVABLE_MOVED) //If you handed the binoculars to a friend, redo the signal.
			spotter = user
			RegisterSignal(spotter, COMSIG_MOVABLE_MOVED, PROC_REF(on_spotter_moved))
		RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(on_binoculars_moved))

		for(var/obj/structure/machinery/computer/ship/targeting/targeting_console in linked_targeting_consoles)
			if(!QDELETED(targeting_console))
				targeting_console.receive_laser_designation(target_turf) //Tell the linked consoles that a new target has been designated.
		return

/obj/item/binoculars/high_power/proc/on_spotter_moved(atom/movable/moved, atom/old_loc, movement_dir, forced, list/old_locs)
	SIGNAL_HANDLER
	clear_designation()

/obj/item/binoculars/high_power/proc/on_binoculars_moved(atom/movable/moved, atom/old_loc, movement_dir, forced, list/old_locs)
	SIGNAL_HANDLER
	clear_designation()

/obj/item/binoculars/high_power/proc/clear_designation()
	QDEL_NULL(designation)
	if(spotter)
		UnregisterSignal(spotter, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(src, COMSIG_MOVABLE_MOVED)
	spotter = null
