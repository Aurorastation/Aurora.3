/obj/structure/supply_pod/personnel
	name = "personnel drop pod"
	desc = "A reinforced, pressurized drop pod with two passenger seats. Click it to board, or drag someone onto it to assist them. Occupants can leave while it is docked."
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
	if(length(get_all_contents_of_type(/mob/living)) != get_used_capacity())
		to_chat(user, SPAN_WARNING("Each passenger must occupy their own seat."))
		return FALSE
	return TRUE

/obj/structure/supply_pod/personnel/attack_hand(mob/user)
	if(user.loc == src)
		if(!user.incapacitated() && !user.restrained())
			eject_person(user)
		return TRUE
	board_person(user, user)
	return TRUE

/obj/structure/supply_pod/personnel/mouse_drop_receive(atom/dropped, mob/user, params)
	if(!can_board_person(dropped, user))
		return FALSE
	if(dropped != user)
		user.visible_message(SPAN_NOTICE("[user] starts helping [dropped] into [src]."))
		if(!do_mob(user, dropped, 3 SECONDS, needhand = FALSE))
			return TRUE
	board_person(dropped, user)
	return TRUE

/obj/structure/supply_pod/personnel/proc/can_board_person(mob/living/carbon/human/person, mob/user)
	if(!ishuman(person) || !isliving(user) || user.incapacitated() || user.restrained())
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
	person.forceMove(exit_turf)
	person.reset_view()
	open = TRUE
	density = FALSE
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
