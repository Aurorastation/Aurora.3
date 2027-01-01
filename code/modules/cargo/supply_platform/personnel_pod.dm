/obj/structure/supply_pod/personnel
	name = "personnel drop pod"
	icon_state = "transport_pod"
	desc = "A reinforced, pressurized drop pod with space for two passengers or one exosuit."
	max_capacity = 2
	open = TRUE
	density = FALSE
	var/datum/gas_mixture/cabin_air
	var/atom/transit_view_target
	var/list/transit_viewers = list()
	/// Let the pilot release the boarding movement key before it can eject the mech.
	var/mech_movement_exit_time = 0

/obj/structure/supply_pod/personnel/Initialize(mapload)
	. = ..()
	cabin_air = new(CELL_VOLUME, T20C)
	cabin_air.adjust_multi(GAS_OXYGEN, MOLES_O2STANDARD, GAS_NITROGEN, MOLES_N2STANDARD)
	var/static/list/loc_connections = list(COMSIG_ATOM_ENTERED = PROC_REF(on_turf_entered))
	AddElement(/datum/element/connect_loc, loc_connections)
	update_icon()

/obj/structure/supply_pod/personnel/Destroy()
	update_transit_view(null)
	// Destruction must release passengers before the movable parent deletes its contents.
	var/turf/exit_turf = get_turf(src)
	if(!exit_turf)
		exit_turf = get_recovery_turf()
	if(exit_turf)
		for(var/atom/movable/passenger in contents.Copy())
			passenger.forceMove(exit_turf)
			if(isliving(passenger))
				update_passenger_view(passenger)
	QDEL_NULL(cabin_air)
	return ..()

/obj/structure/supply_pod/personnel/return_air()
	return cabin_air

/obj/structure/supply_pod/personnel/blocks_local_speech()
	return pod_state != SUPPLY_POD_DOCKED

/obj/structure/supply_pod/personnel/update_icon()
	if(get_used_capacity())
		open = FALSE
		density = TRUE
	return ..()

/obj/structure/supply_pod/personnel/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	if(is_passenger(arrived) && !QDELETED(src))
		update_icon()

/obj/structure/supply_pod/personnel/Exited(atom/movable/gone, direction)
	. = ..()
	if(is_passenger(gone) && !QDELETED(src))
		open = pod_state == SUPPLY_POD_DOCKED && !get_used_capacity()
		density = !open
		update_icon()

/obj/structure/supply_pod/personnel/get_examine_text(mob/user, distance, is_adjacent, infix, suffix)
	. = ..()
	for(var/mob/living/person in get_passengers())
		. += SPAN_NOTICE("It contains <a href='byond://?src=[REF(src)];examine_passenger=[REF(person)]'>[html_encode(person.name)]</a>.")

/obj/structure/supply_pod/personnel/Topic(href, list/href_list)
	if(href_list["examine_passenger"])
		var/mob/living/person = locate(href_list["examine_passenger"])
		if(usr && is_passenger(person) && !QDELETED(person) && person.loc == src && (usr.loc == src || (src in view(usr))))
			examinate(usr, person)
		return TRUE
	return ..()

/obj/structure/supply_pod/personnel/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Click the docked pod to board. Boarding takes five seconds."
	. += "Use a grab on the pod or drag someone onto it to load them. Loading another person takes ten seconds."
	. += "Click the docked pod with grab intent to remove a passenger."
	. += "Occupants can move or use Eject Personnel Pod to leave while the pod is docked."
	. += "Walk an exosuit onto an empty, docked pod to board. An exosuit fills both passenger slots; everyone inside it travels with it without taking additional slots."
	. += "Carried positronic brains and diona nymphs do not occupy additional passenger slots."

/obj/structure/supply_pod/personnel/remove_air(amount)
	return cabin_air?.remove(amount)

/obj/structure/supply_pod/personnel/assume_air(datum/gas_mixture/giver)
	cabin_air?.merge(giver)
	return TRUE

/obj/structure/supply_pod/personnel/get_used_capacity()
	var/used_capacity = 0
	for(var/mob/living/passenger in get_passengers())
		used_capacity += istype(passenger, /mob/living/heavy_vehicle) ? max_capacity : 1
	return used_capacity

/obj/structure/supply_pod/personnel/proc/is_passenger(atom/movable/passenger)
	return ishuman(passenger) || istype(passenger, /mob/living/heavy_vehicle)

/obj/structure/supply_pod/personnel/proc/get_passengers()
	var/list/passengers = list()
	for(var/mob/living/passenger in contents)
		if(!QDELETED(passenger) && is_passenger(passenger))
			passengers += passenger
	return passengers

/// A seat includes its passenger's carried nymphs, positronic brains, and installed organs.
/// A mech fills the pod regardless of the living occupants anywhere inside it.
/obj/structure/supply_pod/personnel/proc/get_passenger_mobs(mob/living/passenger)
	var/list/allowed = list(passenger)
	if(ishuman(passenger))
		var/mob/living/carbon/human/person = passenger
		for(var/obj/item/organ/internal/organ in person.internal_organs)
			if(organ.owner == person && organ.loc == person)
				allowed |= organ.get_all_contents_of_type(/mob/living)
		allowed |= person.get_all_contents_of_type(/mob/living/carbon/alien/diona)
		for(var/obj/item/mmi/digital/posibrain/brain in person.get_all_contents_of_type(/obj/item/mmi/digital/posibrain))
			if(brain.brainmob?.loc == brain)
				allowed |= brain.brainmob
	else if(istype(passenger, /mob/living/heavy_vehicle))
		allowed |= passenger.get_all_contents_of_type(/mob/living)
	return allowed

/obj/structure/supply_pod/personnel/can_launch_payload(mob/user)
	if(get_used_capacity() > max_capacity)
		to_chat(user, SPAN_WARNING("[src] has too many passengers."))
		return FALSE
	for(var/atom/movable/load in contents)
		if(!is_passenger(load))
			to_chat(user, SPAN_WARNING("[src] only accepts passengers and their carried equipment. Remove loose cargo before launch."))
			return FALSE
	var/list/seated_mobs = list()
	for(var/mob/living/person in get_passengers())
		seated_mobs |= get_passenger_mobs(person)
	for(var/mob/living/extra in get_all_contents_of_type(/mob/living))
		if(!(extra in seated_mobs))
			to_chat(user, SPAN_WARNING("Each passenger must occupy their own seat."))
			return FALSE
	return TRUE

/// An empty pod may have been closed manually; let a boarding mech pass its collision.
/obj/structure/supply_pod/personnel/CanPass(atom/movable/mover, turf/target, height, air_group)
	if(istype(mover, /mob/living/heavy_vehicle) && can_board_mech(mover))
		return TRUE
	return ..()

/obj/structure/supply_pod/personnel/proc/on_turf_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER
	if(istype(arrived, /mob/living/heavy_vehicle) && isturf(old_loc) && get_dist(old_loc, src) <= 1)
		board_mech(arrived)

/obj/structure/supply_pod/personnel/proc/can_board_mech(mob/living/heavy_vehicle/mech)
	return !QDELETED(src) && istype(mech) && !QDELETED(mech) && pod_state == SUPPLY_POD_DOCKED && !one_way_delivery && isturf(loc) && isturf(mech.loc) && Adjacent(mech) && !mech.buckled_to && !get_used_capacity()

/obj/structure/supply_pod/personnel/proc/board_mech(mob/living/heavy_vehicle/mech)
	if(!can_board_mech(mech))
		return FALSE
	return board_passenger(mech)

/obj/structure/supply_pod/personnel/proc/update_passenger_view(mob/living/passenger, boarding = FALSE)
	passenger.reset_view(boarding ? src : null)
	if(istype(passenger, /mob/living/heavy_vehicle))
		var/mob/living/heavy_vehicle/mech = passenger
		for(var/mob/occupant in mech.get_all_contents_of_type(/mob))
			if(occupant != mech)
				occupant.reset_view(boarding ? src : occupant.loc)

/obj/structure/supply_pod/personnel/update_transit_view(atom/view_target)
	if(QDELETED(view_target))
		view_target = null
	transit_view_target = view_target
	var/list/occupants = view_target ? get_all_contents_of_type(/mob/living) : list()
	for(var/mob/living/viewer as anything in transit_viewers.Copy())
		if(QDELETED(viewer))
			transit_viewers -= viewer
			continue
		if(viewer in occupants)
			continue
		UnregisterSignal(viewer, COMSIG_MOB_RESET_VIEW)
		transit_viewers -= viewer
		viewer.reset_view(viewer.loc)
	for(var/mob/living/viewer as anything in occupants)
		if(QDELETED(viewer))
			continue
		if(!(viewer in transit_viewers))
			transit_viewers += viewer
			RegisterSignal(viewer, COMSIG_MOB_RESET_VIEW, PROC_REF(on_passenger_reset_view))
		// Also restores the flight camera after a reconnect or a change of controlling client.
		viewer.reset_view(view_target)

/obj/structure/supply_pod/personnel/proc/on_passenger_reset_view(mob/living/viewer, list/view_target)
	SIGNAL_HANDLER
	// Mob life and mech cameras may reset the eye while the physical passenger stays aboard.
	if(!QDELETED(transit_view_target) && (src in get_nested_locs(viewer)))
		view_target[1] = transit_view_target

/obj/structure/supply_pod/personnel/handle_hand_interaction(mob/user)
	if(user.loc == src)
		if(!user.incapacitated() && !user.restrained())
			eject_person(user)
		return TRUE
	if(user.a_intent == I_GRAB)
		remove_passenger(user)
		return TRUE
	attempt_board_person(user, user)
	return TRUE

/obj/structure/supply_pod/personnel/grab_attack(obj/item/grab/grab, mob/user)
	attempt_board_person(grab.grabbed, user, grab)
	return TRUE

/obj/structure/supply_pod/personnel/mouse_drop_receive(atom/dropped, mob/user, params)
	return attempt_board_person(dropped, user)

/obj/structure/supply_pod/personnel/proc/can_continue_boarding(mob/living/carbon/human/person, mob/user, obj/item/grab/grab)
	if(QDELETED(src) || QDELETED(person) || QDELETED(user))
		return FALSE
	if(grab && (QDELETED(grab) || grab.grabbed != person || grab.grabber != user || !user.is_holding(grab) || !grab.validate_grab()))
		return FALSE
	return can_board_person(person, user)

/obj/structure/supply_pod/personnel/proc/attempt_board_person(mob/living/carbon/human/person, mob/user, obj/item/grab/grab)
	if(!can_continue_boarding(person, user, grab))
		return FALSE
	var/delay = person == user ? PERSONNEL_POD_BOARD_TIME : PERSONNEL_POD_LOAD_TIME
	if(person == user)
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] starts climbing into [src]."))
	else
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] starts putting [visual_actor(person)] into [src]."))
	if(!do_mob(user, person, delay, needhand = !!grab, extra_checks = CALLBACK(src, PROC_REF(can_continue_boarding), person, user, grab)))
		return FALSE
	if(!can_continue_boarding(person, user, grab) || !board_person(person, user))
		return FALSE
	if(grab && !QDELETED(grab))
		qdel(grab)
	return TRUE

/obj/structure/supply_pod/personnel/proc/remove_passenger(mob/user)
	if(!isliving(user) || user.incapacitated() || user.restrained() || !Adjacent(user) || !isturf(loc))
		return FALSE
	if(pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("[src] must land before a passenger can be removed."))
		return FALSE
	var/list/passengers = get_passengers()
	if(!length(passengers))
		to_chat(user, SPAN_WARNING("There is nobody inside [src]."))
		return FALSE
	var/mob/living/passenger = passengers[1]
	if(length(passengers) > 1)
		passenger = tgui_input_list(user, "Which passenger do you want to remove?", "Remove Passenger", passengers)
	if(QDELETED(src) || !passenger || QDELETED(passenger) || QDELETED(user) || user.incapacitated() || user.restrained() || !Adjacent(user))
		return FALSE
	if(!eject_person(passenger))
		return FALSE
	user.visible_message(SPAN_NOTICE("[visual_actor(user)] pulls [visual_actor(passenger)] out of [src]."))
	return TRUE

/obj/structure/supply_pod/personnel/proc/can_board_person(mob/living/carbon/human/person, mob/user)
	if(QDELETED(src) || QDELETED(person) || QDELETED(user) || !ishuman(person) || !isliving(user) || user.incapacitated() || user.restrained())
		return FALSE
	if(pod_state != SUPPLY_POD_DOCKED || one_way_delivery)
		to_chat(user, SPAN_WARNING("[src] is not available for boarding."))
		return FALSE
	if(!isturf(loc) || !isturf(person.loc) || !Adjacent(user) || !person.Adjacent(user) || !Adjacent(person))
		return FALSE
	if(person.anchored || person.buckled_to)
		to_chat(user, SPAN_WARNING("[person.get_name_for(user)] must be unbuckled and free to move before boarding."))
		return FALSE
	if(get_used_capacity() >= max_capacity)
		to_chat(user, SPAN_WARNING("Both passenger slots are occupied."))
		return FALSE
	return TRUE

/obj/structure/supply_pod/personnel/proc/board_person(mob/living/carbon/human/person, mob/user)
	if(!can_board_person(person, user))
		return FALSE
	return board_passenger(person)

/obj/structure/supply_pod/personnel/proc/board_passenger(mob/living/person)
	// Release both outgoing and incoming grips before moving into the cabin.
	var/list/grabs_to_release = person.get_active_grabs()
	if(length(person.grabbed_by))
		grabs_to_release |= person.grabbed_by
	for(var/obj/item/grab/grab as anything in grabs_to_release)
		qdel(grab)
	if(!person.forceMove(src))
		return FALSE
	if(istype(person, /mob/living/heavy_vehicle))
		var/mob/living/heavy_vehicle/mech = person
		mech_movement_exit_time = max(world.time + PERSONNEL_POD_MECH_EXIT_DELAY, mech.next_mecha_move)
	update_passenger_view(person, boarding = TRUE)
	open = FALSE
	density = TRUE
	update_icon()
	visible_message(SPAN_NOTICE("[visual_actor(person)] boards [src]."))
	return TRUE

/obj/structure/supply_pod/personnel/proc/eject_person(mob/person)
	if(pod_state != SUPPLY_POD_DOCKED || person.loc != src)
		to_chat(person, SPAN_WARNING("The pod must touch down before you can leave."))
		return FALSE
	var/turf/exit_turf = get_turf(src)
	if(!exit_turf)
		return FALSE
	if(!person.forceMove(exit_turf))
		return FALSE
	update_passenger_view(person)
	open = !get_used_capacity()
	density = !open
	update_icon()
	return TRUE

/obj/structure/supply_pod/personnel/relaymove(mob/user, direction)
	. = ..()
	if(istype(user, /mob/living/heavy_vehicle) && world.time < mech_movement_exit_time)
		return
	if(user.loc == src && !user.incapacitated() && !user.restrained())
		eject_person(user)

/obj/structure/supply_pod/personnel/finish_landing()
	. = ..()
	if(.)
		// Boarding protection must not delay departure after a completed flight.
		mech_movement_exit_time = 0

/obj/structure/supply_pod/personnel/verb/eject()
	set src in view(1)
	set category = "Object"
	set name = "Eject Personnel Pod"
	if(!isliving(usr) || usr.incapacitated() || usr.restrained())
		return
	var/mob/passenger = usr
	if(istype(usr.loc, /mob/living/heavy_vehicle) && usr.loc.loc == src)
		passenger = usr.loc
	if(passenger.loc == src)
		eject_person(passenger)
	else if(Adjacent(usr))
		open_pod(usr)

/obj/structure/supply_pod/personnel/open_pod(mob/user)
	if(pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("[src] must land before it can be opened."))
		return FALSE
	open = TRUE
	density = FALSE
	for(var/mob/living/person in get_passengers())
		eject_person(person)
	// Return loose equipment dropped by a passenger while inside the cabin.
	for(var/atom/movable/equipment in contents.Copy())
		equipment.forceMove(get_turf(src))
	update_icon()
	return TRUE

/obj/structure/supply_pod/personnel/close_pod(mob/user)
	if(pod_state != SUPPLY_POD_DOCKED)
		return FALSE
	open = FALSE
	density = TRUE
	update_icon()
	return TRUE

/obj/structure/supply_pod/personnel/load_from_endpoint(obj/structure/machinery/supply_endpoint/endpoint, mob/user)
	to_chat(user, SPAN_WARNING("Passengers must board [src] directly. It cannot load cargo from the platform."))
	return FALSE

/obj/structure/supply_pod/personnel/unload_to_endpoint(obj/structure/machinery/supply_endpoint/endpoint, mob/user)
	if(current_endpoint != endpoint)
		return FALSE
	return open_pod(user)

/obj/structure/supply_pod/personnel/unload_delivery(mob/user)
	return open_pod(user)
