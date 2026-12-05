/obj/structure/supply_pod/personnel
	name = "personnel drop pod"
	icon_state = "transport_pod"
	desc = "A reinforced, pressurized drop pod with two passenger seats. Click it to board, or use a grab or drag someone onto it to load them. Use grab intent to remove a passenger. Occupants can leave while it is docked."
	max_capacity = 2
	open = TRUE
	density = FALSE
	var/datum/gas_mixture/cabin_air

/obj/structure/supply_pod/personnel/Initialize(mapload)
	. = ..()
	cabin_air = new(CELL_VOLUME, T20C)
	cabin_air.adjust_multi(GAS_OXYGEN, MOLES_O2STANDARD, GAS_NITROGEN, MOLES_N2STANDARD)
	update_icon()

/obj/structure/supply_pod/personnel/Destroy()
	// Destruction must release passengers before the movable parent deletes its contents.
	var/turf/exit_turf = get_turf(src)
	if(!exit_turf)
		exit_turf = get_recovery_turf()
	if(exit_turf)
		for(var/atom/movable/passenger in contents.Copy())
			passenger.forceMove(exit_turf)
			if(ismob(passenger))
				var/mob/person = passenger
				person.reset_view()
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
	if(ishuman(arrived) && !QDELETED(src))
		update_icon()

/obj/structure/supply_pod/personnel/Exited(atom/movable/gone, direction)
	. = ..()
	if(ishuman(gone) && !QDELETED(src))
		open = pod_state == SUPPLY_POD_DOCKED && !get_used_capacity()
		density = !open
		update_icon()

/obj/structure/supply_pod/personnel/get_examine_text(mob/user, distance, is_adjacent, infix, suffix)
	. = ..()
	for(var/mob/living/carbon/human/person in contents)
		. += SPAN_NOTICE("It contains <a href='byond://?src=[REF(src)];examine_passenger=[REF(person)]'>[html_encode(person.name)]</a>.")

/obj/structure/supply_pod/personnel/Topic(href, list/href_list)
	if(href_list["examine_passenger"])
		var/mob/living/carbon/human/person = locate(href_list["examine_passenger"])
		if(usr && istype(person) && !QDELETED(person) && person.loc == src && (usr.loc == src || (src in view(usr))))
			examinate(usr, person)
		return TRUE
	return ..()

/obj/structure/supply_pod/personnel/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Boarding takes five seconds. Loading another person with a grab or by dragging them onto the pod takes ten seconds."
	. += "Click the docked pod with grab intent to remove a passenger."

/obj/structure/supply_pod/personnel/remove_air(amount)
	return cabin_air?.remove(amount)

/obj/structure/supply_pod/personnel/assume_air(datum/gas_mixture/giver)
	cabin_air?.merge(giver)
	return TRUE

/obj/structure/supply_pod/personnel/get_used_capacity()
	var/occupants = 0
	for(var/mob/living/carbon/human/person in contents)
		occupants++
	return occupants

/obj/structure/supply_pod/personnel/can_launch_payload(mob/user)
	if(get_used_capacity() > max_capacity)
		to_chat(user, SPAN_WARNING("[src] has too many passengers."))
		return FALSE
	for(var/atom/movable/load in contents)
		if(!ishuman(load))
			to_chat(user, SPAN_WARNING("[src] only accepts passengers and their carried equipment. Remove loose cargo before launch."))
			return FALSE
	var/list/seated_mobs = list()
	for(var/mob/living/carbon/human/person in contents)
		seated_mobs |= person
		// Installed organs can contain living implementation mobs, such as an IPC's MMI brain.
		for(var/obj/item/organ/internal/organ in person.internal_organs)
			if(organ.owner == person && organ.loc == person)
				seated_mobs |= organ.get_all_contents_of_type(/mob/living)
		// A gestalt's constituent nymphs are part of the passenger, not extra passengers.
		for(var/mob/living/carbon/alien/diona/nymph in person.contents)
			if(nymph.gestalt == person)
				seated_mobs |= nymph
	for(var/mob/living/extra in get_all_contents_of_type(/mob/living))
		if(!(extra in seated_mobs))
			to_chat(user, SPAN_WARNING("Each passenger must occupy their own seat."))
			return FALSE
	return TRUE

/obj/structure/supply_pod/personnel/attack_hand(mob/user)
	if(user.loc == src)
		if(!user.incapacitated() && !user.restrained())
			eject_person(user)
		return TRUE
	if(user.a_intent == I_GRAB)
		remove_passenger(user)
		return TRUE
	attempt_board_person(user, user)
	return TRUE

/obj/structure/supply_pod/personnel/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/grab))
		var/obj/item/grab/grab = attacking_item
		attempt_board_person(grab.affecting, user, grab)
		return TRUE
	return ..()

/obj/structure/supply_pod/personnel/mouse_drop_receive(atom/dropped, mob/user, params)
	return attempt_board_person(dropped, user)

/obj/structure/supply_pod/personnel/proc/can_continue_boarding(mob/living/carbon/human/person, mob/user, obj/item/grab/grab)
	if(QDELETED(src) || QDELETED(person) || QDELETED(user))
		return FALSE
	if(grab && (QDELETED(grab) || grab.affecting != person || grab.assailant != user || user.get_active_hand() != grab))
		return FALSE
	return can_board_person(person, user)

/obj/structure/supply_pod/personnel/proc/attempt_board_person(mob/living/carbon/human/person, mob/user, obj/item/grab/grab)
	if(!can_continue_boarding(person, user, grab))
		return FALSE
	var/delay = person == user ? PERSONNEL_POD_BOARD_TIME : PERSONNEL_POD_LOAD_TIME
	if(person == user)
		user.visible_message(SPAN_NOTICE("[user] starts climbing into [src]."))
	else
		user.visible_message(SPAN_NOTICE("[user] starts putting [person] into [src]."))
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
	var/list/passengers = list()
	for(var/mob/living/carbon/human/person in contents)
		passengers += person
	if(!length(passengers))
		to_chat(user, SPAN_WARNING("There is nobody inside [src]."))
		return FALSE
	var/mob/living/carbon/human/passenger = passengers[1]
	if(length(passengers) > 1)
		passenger = tgui_input_list(user, "Which passenger do you want to remove?", "Remove Passenger", passengers)
	if(QDELETED(src) || !passenger || QDELETED(passenger) || QDELETED(user) || user.incapacitated() || user.restrained() || !Adjacent(user))
		return FALSE
	if(!eject_person(passenger))
		return FALSE
	user.visible_message(SPAN_NOTICE("[user] pulls [passenger] out of [src]."))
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
		to_chat(user, SPAN_WARNING("[person] must be unbuckled and free to move before boarding."))
		return FALSE
	if(get_used_capacity() >= max_capacity)
		to_chat(user, SPAN_WARNING("Both passenger seats are occupied."))
		return FALSE
	return TRUE

/obj/structure/supply_pod/personnel/proc/board_person(mob/living/carbon/human/person, mob/user)
	if(!can_board_person(person, user))
		return FALSE
	person.stop_pulling()
	if(ismob(person.pulledby))
		var/mob/puller = person.pulledby
		puller.stop_pulling()
	if(!person.forceMove(src))
		return FALSE
	person.reset_view(src)
	open = FALSE
	density = TRUE
	update_icon()
	visible_message(SPAN_NOTICE("[person] boards [src]."))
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
	person.reset_view()
	open = !get_used_capacity()
	density = !open
	update_icon()
	return TRUE

/obj/structure/supply_pod/personnel/relaymove(mob/user, direction)
	. = ..()
	if(user.loc == src && !user.incapacitated() && !user.restrained())
		eject_person(user)

/obj/structure/supply_pod/personnel/verb/eject()
	set src in view(1)
	set category = "Object"
	set name = "Eject Personnel Pod"
	if(!isliving(usr) || usr.incapacitated() || usr.restrained())
		return
	if(usr.loc == src)
		eject_person(usr)
	else if(Adjacent(usr))
		open_pod(usr)

/obj/structure/supply_pod/personnel/open_pod(mob/user)
	if(pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("[src] must land before it can be opened."))
		return FALSE
	open = TRUE
	density = FALSE
	for(var/mob/living/carbon/human/person in contents.Copy())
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
