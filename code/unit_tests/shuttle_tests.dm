/datum/unit_test/shuttle_landmarks_shall_exist
	name = "SHUTTLE: Defined shuttle landmarks shall exist."
	groups = list("map")

/datum/unit_test/shuttle_landmarks_shall_exist/start_test()
	var/failed = 0

	for(var/A in subtypesof(/datum/shuttle/autodock))
		var/datum/shuttle/autodock/shuttle = A
		// Check start location and transition locations exist
		var/found_current_location = FALSE
		var/found_transition_location = FALSE
		for(var/L in subtypesof(/obj/effect/shuttle_landmark))
			var/obj/effect/shuttle_landmark/landmark = L
			if(initial(landmark.landmark_tag) == initial(shuttle.current_location))
				found_current_location = TRUE
			if(initial(landmark.landmark_tag) == initial(shuttle.landmark_transition))
				found_transition_location = TRUE

		if(initial(shuttle.current_location) && !found_current_location)
			TEST_FAIL("Failed to find 'current_location' landmark for [shuttle].")
			failed++
		if(initial(shuttle.landmark_transition) && !found_transition_location)
			TEST_FAIL("Failed to find 'landmark_transition' landmark for [shuttle].")
			failed++

	if(failed)
		TEST_FAIL("[failed] shuttle transition and start location landmarks were not found.")
	else
		TEST_PASS("All shuttle transition and start location landmarks were found.")
	return TRUE

/datum/unit_test/shuttle_rotation
	name = "SHUTTLE: Landmark-relative offsets rotate clockwise."
	groups = list("generic")

/datum/unit_test/shuttle_rotation/start_test()
	var/list/north = rotate_shuttle_offset(2, 1, 0)
	var/list/east = rotate_shuttle_offset(2, 1, 90)
	var/list/south = rotate_shuttle_offset(2, 1, 180)
	var/list/west = rotate_shuttle_offset(2, 1, 270)

	if(!((north[1] == 2) && (north[2] == 1)))
		TEST_FAIL("Zero-degree shuttle offset was [english_list(north)], expected 2, 1.")
		return TRUE
	if(!((east[1] == 1) && (east[2] == -2)))
		TEST_FAIL("90-degree shuttle offset was [english_list(east)], expected 1, -2.")
		return TRUE
	if(!((south[1] == -2) && (south[2] == -1)))
		TEST_FAIL("180-degree shuttle offset was [english_list(south)], expected -2, -1.")
		return TRUE
	if(!((west[1] == -1) && (west[2] == 2)))
		TEST_FAIL("270-degree shuttle offset was [english_list(west)], expected -1, 2.")
		return TRUE

	TEST_PASS("Shuttle offsets rotated correctly for every cardinal orientation.")
	return TRUE

/datum/unit_test/shuttle_docking_air
	name = "SHUTTLE: Docking skips pumping only for clean, equalized air."
	groups = list("generic")

/datum/unit_test/shuttle_docking_air/start_test()
	var/datum/computer/file/embedded_program/airlock/docking/program = new
	var/datum/gas_mixture/earth_standard/sample = new
	TEST_ASSERT(program.is_cabin_air(sample), "Standard cabin air failed the docking check.")
	TEST_ASSERT(!program.can_skip_dock_cycle(), "Default data without live instruments bypassed cycling.")
	program.memory["internal_sensor_pressure"] = ONE_ATMOSPHERE / 2
	TEST_ASSERT(!program.is_cabin_air(sample), "A pressure mismatch bypassed cycling.")
	program.memory["internal_sensor_pressure"] = ONE_ATMOSPHERE
	sample.adjust_gas(GAS_NITROGEN, -1)
	sample.adjust_gas(GAS_PHORON, 1)
	TEST_ASSERT(!program.is_cabin_air(sample), "Contamination at matching pressure bypassed cycling.")
	qdel(sample)
	qdel(program)
	TEST_PASS("Docking checks pressure and composition and requires live instruments.")
	return TRUE

/datum/unit_test/shuttle_hangar_controllers
	name = "SHUTTLE: Horizon hangars have matching shuttle controllers."
	groups = list("map")
	map_path = list("sccv_horizon")

/datum/unit_test/shuttle_hangar_controllers/start_test()
	for(var/shuttle_name in list("Intrepid", "Quark", "Spark", "Canary"))
		var/datum/shuttle/autodock/overmap/shuttle = SSshuttle.shuttles[shuttle_name]
		TEST_ASSERT_NOTNULL(shuttle, "Missing [shuttle_name] shuttle.")
		var/datum/computer/file/embedded_program/docking/onboard = SSshuttle.docking_registry[shuttle.dock_target]
		var/obj/effect/shuttle_landmark/home = SSshuttle.get_landmark(initial(shuttle.current_location))
		var/obj/structure/machinery/embedded_controller/radio/ship_port = onboard?.master
		var/obj/structure/machinery/embedded_controller/radio/hangar_port = home?.docking_controller?.master
		TEST_ASSERT_NOTNULL(ship_port, "No [shuttle_name] controller for [shuttle.dock_target].")
		TEST_ASSERT_NOTNULL(hangar_port, "Missing [shuttle_name] hangar controller.")
		TEST_ASSERT_EQUAL(ship_port.frequency, hangar_port.frequency, "Mismatched [shuttle_name] docking frequencies.")
	TEST_PASS("All four Horizon hangars have matching controllers.")
	return TRUE
