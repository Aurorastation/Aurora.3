/*
 *
 *  MILLA map tests.
 *  Shuttle Pressurized.
 *
 *
 */

#define UT_NORMAL 1                   // Standard one atmosphere 20celsius
#define UT_VACUUM 2                   // Vacume on simulated turfs
#define UT_NORMAL_COLD 3              // Cold but standard atmosphere.
#define UT_NORMAL_COOL 4              // Cool (5C) but standard atmosphere.

#define FAILURE 0
#define SUCCESS 1

#if defined(UNIT_TEST)
/**
 * A list of string-keyes lists that maps the type of what we put there to the turfs
 *
 * Keys are strings of typepaths, values are lists of turfs
 *
 * list("/datum/map_template/whatever" = list(/turf/simulated, /turf/simulated))
 */
GLOBAL_LIST_EMPTY(turfs_to_map_type)
#endif

//
// Generic check for an area.
//

/datum/unit_test/milla_area_test
	name = "MILLA: Area Test Template"
	groups = list("map")

	var/area_path = null                    // Put the area you are testing here.
	var/expectation = UT_NORMAL             // See defines above.

/datum/unit_test/milla_area_test/start_test()
	var/list/test = test_air_in_area(area_path, expectation)

	if(isnull(test))
		TEST_FAIL("Check Runtimed")

	if(test["result"] == SUCCESS)
		TEST_PASS(test["msg"])
	else
		TEST_FAIL(test["msg"])
	return 1

// ==================================================================================================

//
//	The primary helper proc.
//
/proc/test_air_in_area(var/test_area, var/expectation = UT_NORMAL)
	var/test_result = list("result" = FAILURE, "msg"    = "")

	var/area/A = locate(test_area)

	if(!istype(A, test_area))
		test_result["msg"] = "Unable to get [test_area]"
		return test_result

	var/checked = 0

	for(var/turf/simulated/T in A)

		if(!istype(T) || (T.blocks_air & AIR_BLOCKED) || istype(T, /turf/simulated/floor/airless))
			continue

		var/t_msg = "Turf: [T] |  Location: [T.x] // [T.y] // [T.z]"

		var/datum/gas_mixture/GM = T.return_air()
		var/pressure = XGM_PRESSURE(GM)
		var/temp = GM.temperature


		if(expectation == UT_VACUUM)
			if(pressure > 10)
				test_result["msg"] = "Pressure out of bounds: [pressure]Pa at [temp]K | [t_msg] | expectation: VACUUM"
				return test_result


		if(expectation == UT_NORMAL || expectation == UT_NORMAL_COLD || expectation == UT_NORMAL_COOL)
			if(abs(pressure - ONE_ATMOSPHERE) > 10)
				test_result["msg"] = "Pressure out of bounds: [pressure]Pa | [t_msg]"
				return test_result

			if(expectation == UT_NORMAL)
				if(abs(temp - T20C) > 10)
					test_result["msg"] = "Temperature out of bounds: [temp]K at [pressure]Pa | [t_msg] | expectation: NORMAL"
					return test_result

			if(expectation == UT_NORMAL_COLD)
				if(temp > 120)
					test_result["msg"] = "Temperature out of bounds: [temp]K at [pressure]Pa | [t_msg] | expectation: NORMAL_COLD"
					return test_result

			if(expectation == UT_NORMAL_COOL)
				if(temp > 283)
					test_result["msg"] = "Temperature out of bounds: [temp]K at [pressure]Pa | [t_msg] | expectation: NORMAL_COOL"
					return test_result

		checked++

	if(checked)
		test_result["result"] = SUCCESS
		test_result["msg"] = "Checked [checked] tiles"
	else
		test_result["msg"] = "No tiles checked."

	return test_result


// ==================================================================================================

/datum/unit_test/milla_area_test/supply_centcomm
	name = "MILLA: Supply Shuttle (CentComm)"
	area_path = /area/supply/dock

/datum/unit_test/milla_area_test/ai_chamber
	name = "MILLA: AI Chamber"
	area_path = /area/horizon/ai/chamber

/datum/unit_test/milla_area_test/xenobio
	name = "MILLA: Xenobiology"
	area_path = /area/horizon/rnd/xenobiology

/*
/datum/unit_test/milla_area_test/mining_area
	name = "MILLA: Mining Area (Vacuum)"
	area_path = /area/mine/explored
	expectation = UT_VACUUM
	disabled = 1
	why_disabled = "Asteroid Generation disabled"
 */

// ==================================================================================================


// Here we move a shuttle then test it's area once the shuttle has arrived.

/datum/unit_test/milla_supply_shuttle_moved
	name = "MILLA: Supply Shuttle (When Moved)"
	groups = list("map")

	async = TRUE				// We're moving the shuttle using built in procs.

	var/datum/shuttle/autodock/ferry/supply/shuttle = null

	var/testtime = 0	//Used as a timer.

/datum/unit_test/milla_supply_shuttle_moved/start_test()
	if(!SSshuttle)
		TEST_FAIL("The shuttle controller is not setup at time of test.")
		return 1
	if(!SSshuttle.shuttles.len)
		if(length(SSatlas.current_map.map_shuttles))
			TEST_FAIL("This map should have shuttles, but it doesn't!")
			return 1
		else
			TEST_PASS("This map is not supposed to have any shuttles.")
			return 1

	shuttle = SScargo.shuttle
	if(isnull(shuttle))
		return 1

	// Initiate the Move.
	SScargo.movetime = 5 // Speed up the shuttle movement.
	shuttle.short_jump(shuttle.get_location_waypoint(!shuttle.location))

	return 1

/datum/unit_test/milla_supply_shuttle_moved/check_result()
	if(!shuttle)
		TEST_PASS("This map has no supply shuttle.")
		return 1
	if(shuttle.moving_status == SHUTTLE_IDLE && !shuttle.at_station())
		TEST_FAIL("Shuttle Did not Move")
		return 1

	if(!shuttle.at_station())
		return 0

	if(!testtime)
		testtime = world.time+40                // Wait another 2 ticks then proceed.

	if(world.time < testtime)
		return 0


	for(var/area/A in shuttle.shuttle_area)
		var/list/test = test_air_in_area(A.type)
		if(isnull(test))
			TEST_FAIL("Check Runtimed")
			return 1

		switch(test["result"])
			if(SUCCESS) TEST_PASS(test["msg"])
			else        TEST_FAIL(test["msg"])
	return 1

#undef UT_NORMAL
#undef UT_VACUUM
#undef UT_NORMAL_COLD
#undef UT_NORMAL_COOL
#undef SUCCESS
#undef FAILURE
