/// Two independent receiver bays sharing one grating assembly, steel supply, and computer.
/// With SOUTH direction, src is the lower L in this 3x5 grating footprint:
/// XXX
/// XLX
/// XXX
/// XLX
/// XXX
/// North and east railings replace the former curbs; stair openings remain clear.
/obj/structure/machinery/supply_endpoint/receiver/horizon
	name = "Horizon supply receiver (Bay 1)"
	desc = "A twin-bay supply receiver operated by a shared control computer."
	console_link_range = 5
	var/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/second_bay

/obj/structure/machinery/supply_endpoint/receiver/horizon/build_platform()
	if(!(dir in GLOB.cardinals))
		set_dir(SOUTH)
	var/turf/second_landing = get_layout_turf(0, 2)
	if(!get_turf(src) || !second_landing)
		return
	second_bay = new(second_landing, dir, src)
	for(var/delta_x = -1, delta_x <= 1, delta_x++)
		for(var/delta_y = -1, delta_y <= 3, delta_y++)
			var/turf/T = get_layout_turf(delta_x, delta_y)
			if(!T || T == get_turf(src) || T == second_landing)
				continue
			platform_tiles += new /obj/structure/supply_platform_tile(T)
	for(var/delta_y = -1, delta_y <= 3, delta_y += 2)
		add_layout_railing(1, delta_y, EAST)
	add_layout_railing(0, 3, NORTH)
	add_layout_railing(1, 3, NORTH)
	// Refresh connections after every railing has its final position and direction.
	for(var/obj/structure/railing/railing in platform_railings)
		railing.update_icon()

/obj/structure/machinery/supply_endpoint/receiver/horizon/Destroy()
	// Unlink both bays before destroying either, leaving the independent computer intact.
	linked_console?.unlink_pad()
	QDEL_NULL(second_bay)
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/get_layout_turf(delta_x, delta_y)
	var/list/offset = rotate_shuttle_offset(delta_x, delta_y, dir2angle(dir) - dir2angle(SOUTH))
	return locate(x + offset[1], y + offset[2], z)

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/add_layout_railing(delta_x, delta_y, railing_direction)
	var/turf/T = get_layout_turf(delta_x, delta_y)
	if(!T)
		return
	var/obj/structure/railing/supply_platform/railing = new(T)
	railing.set_dir(turn(railing_direction, dir2angle(SOUTH) - dir2angle(dir)))
	platform_railings += railing

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_controlled_pads()
	. = list(src)
	if(second_bay && !QDELETED(second_bay))
		. += second_bay

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_console_distance(obj/structure/machinery/supply_console/computer)
	. = ..()
	if(second_bay && !QDELETED(second_bay))
		. = min(., get_dist(second_bay, computer))
	for(var/obj/structure/supply_platform_tile/tile in platform_tiles)
		. = min(., get_dist(tile, computer))

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_metal_capacity()
	return 2 * pod_metal_cost

/// Internal second bay: no duplicate platform or independent computer.
/obj/structure/machinery/supply_endpoint/receiver/horizon_bay
	name = "Horizon supply receiver (Bay 2)"
	var/obj/structure/machinery/supply_endpoint/receiver/horizon/assembly

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/Initialize(mapload, d = 0, obj/structure/machinery/supply_endpoint/receiver/horizon/owner)
	assembly = owner
	if(assembly)
		requires_external_power = assembly.requires_external_power
	. = ..()
	if(!assembly)
		return INITIALIZE_HINT_QDEL

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/build_platform()
	return

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/LateInitialize()
	return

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
