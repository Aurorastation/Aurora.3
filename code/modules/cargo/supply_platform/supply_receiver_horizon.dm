/// Two explicitly mapped landing pads sharing steel storage and a computer.
/// With SOUTH direction, map horizon at the lower landing position and horizon_bay
/// two tiles north of it. Grating, railings, and the computer are mapped separately.
/obj/structure/machinery/supply_endpoint/receiver/horizon
	name = "Horizon supply receiver (Bay 1)"
	desc = "A twin-bay supply receiver operated by a shared control computer."
	console_link_range = 5
	var/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/second_bay

/obj/structure/machinery/supply_endpoint/receiver/horizon/build_platform()
	if(!(dir in GLOB.cardinals))
		set_dir(SOUTH)

/obj/structure/machinery/supply_endpoint/receiver/horizon/LateInitialize()
	var/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/bay = locate() in get_layout_turf(0, 2)
	if(bay)
		link_second_bay(bay)
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/link_second_bay(obj/structure/machinery/supply_endpoint/receiver/horizon_bay/bay)
	if(!bay || QDELETED(bay) || get_turf(bay) != get_layout_turf(0, 2))
		return FALSE
	if((second_bay && second_bay != bay) || (bay.assembly && bay.assembly != src))
		return FALSE
	second_bay = bay
	bay.assembly = src
	bay.set_dir(dir)
	bay.requires_external_power = requires_external_power
	if(linked_console?.has_linked_pad())
		bay.linked_console = linked_console
	bay.power_change()
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/Destroy()
	// The other mapped landing pad and scenery remain in place if Bay 1 is removed.
	linked_console?.unlink_pad()
	if(second_bay)
		second_bay.assembly = null
		if(second_bay.active_pod)
			if(second_bay.active_pod.pod_state != SUPPLY_POD_DOCKED)
				second_bay.active_pod.begin_recovery()
			else if(second_bay.active_pod.current_endpoint != second_bay)
				second_bay.active_pod.begin_emergency_recall(second_bay)
		second_bay = null
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/get_layout_turf(delta_x, delta_y)
	var/list/offset = rotate_shuttle_offset(delta_x, delta_y, dir2angle(dir) - dir2angle(SOUTH))
	return locate(x + offset[1], y + offset[2], z)

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_controlled_pads()
	. = list(src)
	if(second_bay && !QDELETED(second_bay))
		. += second_bay

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_console_distance(obj/structure/machinery/supply_console/computer)
	. = ..()
	var/list/loading_turfs = get_loading_turfs()
	if(second_bay && !QDELETED(second_bay))
		loading_turfs |= second_bay.get_loading_turfs()
	for(var/turf/T in loading_turfs)
		. = min(., get_dist(T, computer))

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_metal_capacity()
	return 2 * pod_metal_cost

/// Map this landing pad two tiles behind horizon; both pads use the same computer.
/obj/structure/machinery/supply_endpoint/receiver/horizon_bay
	name = "Horizon supply receiver (Bay 2)"
	var/obj/structure/machinery/supply_endpoint/receiver/horizon/assembly

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/build_platform()
	return

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/LateInitialize()
	for(var/obj/structure/machinery/supply_endpoint/receiver/horizon/receiver in range(2, src))
		if(receiver.link_second_bay(src))
			break
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/Destroy()
	var/obj/structure/machinery/supply_console/computer = linked_console
	if(assembly?.second_bay == src)
		assembly.second_bay = null
	// The shared computer still controls Bay 1 if only Bay 2 is removed.
	linked_console = null
	assembly = null
	. = ..()
	computer?.update_icon()

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/get_console_anchor()
	return assembly

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/get_metal_storage()
	return assembly ? assembly : src

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	return assembly && !QDELETED(assembly) && assembly.within_supply_range(target)
