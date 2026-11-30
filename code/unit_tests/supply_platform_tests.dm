/datum/unit_test/supply_pad_computer_lifecycle
	name = "CARGO: Supply pads and their computers are independent linked objects"
	groups = list("map", "overmap")

/datum/unit_test/supply_pad_computer_lifecycle/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the supply pad test.")
	var/turf/landing_turf = locate(8, 8, test_z)
	TEST_ASSERT_NOTNULL(landing_turf, "Could not locate a turf for the supply pad test.")
	var/obj/structure/machinery/supply_endpoint/platform/pad = new(landing_turf)
	var/turf/computer_turf = locate(9, 7, test_z)
	TEST_ASSERT_EQUAL(pad.get_docking_turf(), landing_turf, "The pad's landing position is not its own tile.")
	TEST_ASSERT_EQUAL(pad.get_console_turf(), computer_turf, "The computer is not at the southeast corner of the pad.")
	TEST_ASSERT_NULL(pad.linked_console, "A standalone pad created a computer of its own.")
	TEST_ASSERT_EQUAL(length(pad.get_loading_turfs()), 9, "The landing pad does not have a 3x3 loading area.")
	TEST_ASSERT_EQUAL(length(pad.platform_tiles) + 1, 9, "The pad and its surrounding grating do not form nine tiles.")
	var/list/platform_parts = pad.platform_tiles.Copy() + pad.platform_railings + pad.platform_border
	var/obj/structure/railing/supply_platform/north_railing
	for(var/obj/structure/railing/supply_platform/railing in pad.platform_railings)
		if(railing.dir == NORTH && get_turf(railing) == get_step(landing_turf, NORTHEAST))
			north_railing = railing
			break
	TEST_ASSERT_NOTNULL(north_railing, "The top-right north-facing railing is missing.")
	for(var/overlay_entry in north_railing.atom_overlay_cache)
		var/image/rail_overlay = overlay_entry
		TEST_ASSERT(rail_overlay.icon_state != "corneroverlay0", "The north-facing rail retained a stale corner overlay from its initial direction.")
	var/overlay_count = length(north_railing.atom_overlay_cache)
	north_railing.update_icon()
	north_railing.update_icon()
	TEST_ASSERT_EQUAL(length(north_railing.atom_overlay_cache), overlay_count, "Refreshing the railing accumulated old overlays.")

	var/obj/structure/machinery/supply_console/computer = new(computer_turf)
	TEST_ASSERT_EQUAL(computer.linked_pad, pad, "A computer in the matching corner did not automatically link to its pad.")
	TEST_ASSERT_EQUAL(pad.linked_console, computer, "The pad did not retain its separate linked computer.")
	var/list/control_data = computer.ui_data(null)
	TEST_ASSERT(control_data["pad_linked"], "The computer's UI did not report its linked pad.")
	TEST_ASSERT_EQUAL(control_data["endpoint_type"], "platform", "The computer did not obtain its controls from the linked pad.")

	var/obj/structure/machinery/supply_console/other_computer = new(locate(7, 7, test_z))
	TEST_ASSERT(!other_computer.link_to_pad(pad), "A second computer took over an assigned pad.")
	qdel(other_computer)
	qdel(computer)
	TEST_ASSERT(!QDELETED(pad), "Deleting the computer also deleted its landing pad.")
	TEST_ASSERT_NULL(pad.linked_console, "Deleting the computer left a stale link on the pad.")
	for(var/atom/part in platform_parts)
		TEST_ASSERT(!QDELETED(part), "Deleting the computer deleted part of the pad's grating or railings.")

	computer = new(computer_turf)
	TEST_ASSERT_EQUAL(computer.linked_pad, pad, "A replacement computer could not link to the surviving pad.")
	qdel(pad)
	TEST_ASSERT(!QDELETED(computer), "Deleting the landing pad also deleted its computer.")
	TEST_ASSERT_NULL(computer.linked_pad, "Deleting the pad left a stale link on its computer.")
	for(var/atom/part in platform_parts)
		TEST_ASSERT(QDELETED(part), "Deleting the pad left its grating or railings behind.")
	control_data = computer.ui_data(null)
	TEST_ASSERT(!control_data["pad_linked"], "The surviving computer did not return to pad selection.")

	// The reverse spawn order must also work for mapped or separately spawned components.
	pad = new(landing_turf)
	TEST_ASSERT_EQUAL(computer.linked_pad, pad, "A pad placed after its computer did not link automatically.")
	computer.forceMove(locate(12, 12, test_z))
	TEST_ASSERT(!computer.has_linked_pad(), "A computer retained control after moving away from the pad.")
	TEST_ASSERT_NULL(pad.linked_console, "An out-of-range computer kept the pad reserved.")
	qdel(computer)
	qdel(pad)
	TEST_PASS("Pads and computers link in either spawn order, reject competing controllers, and survive each other's deletion.")
	return TRUE

/datum/unit_test/supply_pad_deployment_kits
	name = "CARGO: Both supply pad packs deploy the selected pad and its separate computer"
	groups = list("map", "overmap")

/datum/unit_test/supply_pad_deployment_kits/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the supply pack test.")
	var/turf/user_turf = locate(10, 10, test_z)
	TEST_ASSERT_NOTNULL(user_turf, "Could not locate a turf for the supply pack test.")
	for(var/kit_type in list(/obj/item/supply_platform_kit, /obj/item/supply_platform_kit/receiver))
		var/obj/item/supply_platform_kit/kit = new kit_type
		for(var/deployment_direction in list(NORTH, SOUTH, EAST, WEST))
			var/turf/pad_turf = get_step(user_turf, deployment_direction)
			var/turf/computer_turf = kit.get_deployment_console_turf(pad_turf, deployment_direction)
			var/list/footprint = kit.get_deployment_turfs(pad_turf)
			TEST_ASSERT_EQUAL(length(footprint), 25, "The placement preview does not cover the full pad and border.")
			TEST_ASSERT(computer_turf in footprint, "The computer's position falls outside the deployment footprint.")
			var/turf/border_turf = get_step(get_step(pad_turf, NORTH), NORTH)
			var/obj/structure/closet/crate/obstruction = new(border_turf)
			TEST_ASSERT_EQUAL(kit.get_deployment_obstruction(border_turf, null), obstruction, "The preview did not detect an obstruction on the outer border.")
			var/can_deploy_obstructed = kit.can_deploy_at(pad_turf, null, deployment_direction)
			qdel(obstruction)
			TEST_ASSERT(!can_deploy_obstructed, "A pack accepted an obstructed deployment footprint.")
			TEST_ASSERT(kit.can_deploy_at(pad_turf, null, deployment_direction), "A clear deployment footprint was rejected.")

			var/obj/structure/machinery/supply_endpoint/pad = kit.deploy_pad(pad_turf, deployment_direction)
			TEST_ASSERT(istype(pad, kit.pad_type), "The pack deployed the wrong type of supply pad.")
			TEST_ASSERT_EQUAL(pad.get_docking_turf(), pad_turf, "The deployed landing tile differs from the preview.")
			TEST_ASSERT_EQUAL(get_dir(user_turf, pad), deployment_direction, "The pad was placed to the side instead of in front of the user.")
			TEST_ASSERT_NOTNULL(pad.linked_console, "The deployment pack did not provide a linked computer.")
			TEST_ASSERT_EQUAL(get_turf(pad.linked_console), computer_turf, "The deployed computer differs from its preview position.")
			TEST_ASSERT_EQUAL(pad.linked_console.linked_pad, pad, "The deployed computer did not link back to the pad.")
			qdel(pad.linked_console)
			qdel(pad)
		qdel(kit)
	TEST_PASS("Both packs deploy the correct pad and linked computer in every orientation, using the same footprint as their preview.")
	return TRUE
