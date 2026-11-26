/datum/unit_test/milla_shaft
	name = "MILLA: Three-deck shaft, floor seal and hull breach"
	groups = list("map", "milla")

/datum/unit_test/milla_shaft/start_test()
	// Reserved decks occupy different XY locations on the same physical z.
	var/datum/turf_reservation/R = SSmapping.request_turf_block_reservation(3, 3, 3, turf_type_override = /turf/simulated/wall)
	if(!R)
		TEST_FAIL("Could not allocate three test decks.")
		return UNIT_TEST_FAILED
	var/list/decks = list()
	for(var/i in 1 to 3)
		var/turf/corner = R.bottom_left_turfs[i]
		var/turf/T = locate(corner.x + 1, corner.y + 1, corner.z)
		var/turf/simulated/S = T.ChangeTurf(i < 3 ? /turf/simulated/open/airless : /turf/simulated/floor/airless)
		decks += S
	var/turf/simulated/top = decks[1]
	var/turf/simulated/middle = decks[2]
	var/turf/simulated/bottom = decks[3]
	var/datum/gas_mixture/gas = bottom.return_air()
	gas.adjust_gas_temp(GAS_HELIUM, 90, T20C)
	var/initial_energy = gas.heat_capacity() * gas.temperature
	var/obj/item/pen/tracer = new(bottom)
	var/obj/item/pen/secured = new(bottom)
	secured.anchored = TRUE
	SSair.milla_frame(async = TRUE)
	bottom.return_air() // Machinery and breathing read through the same worker barrier.
	var/fail_reason
	if(tracer.loc != middle)
		fail_reason = "The pressure pulse failed to carry a loose pen up one deck."
	if(secured.loc != bottom)
		fail_reason = "Airflow moved an anchored item."
	qdel(secured)
	qdel(tracer)
	for(var/i in 1 to 7)
		SSair.milla_frame()
	var/mol_sum = 0
	var/energy_sum = 0
	for(var/turf/simulated/T as anything in decks)
		var/datum/gas_mixture/sample = T.return_air()
		mol_sum += sample.get_gas(GAS_HELIUM)
		energy_sum += sample.heat_capacity() * sample.temperature
	var/datum/gas_mixture/top_air = top.return_air()
	if(top_air.get_gas(GAS_HELIUM) < 1 || abs(mol_sum - 90) > 0.01 || abs(energy_sum - initial_energy) > 5)
		fail_reason = "Open shaft: [top_air.get_gas(GAS_HELIUM)] mol at top, [mol_sum] mol total, energy delta [energy_sum-initial_energy] J"
	var/trapped = top_air.get_gas(GAS_HELIUM)
	// A solid floor on the upper tile seals that face while retaining room air.
	top = top.ChangeTurf(/turf/simulated/floor/airless)
	var/turf/breach = get_step(bottom, EAST)
	breach.ChangeTurf(/turf/space, ignore_override = TRUE)
	for(var/i in 1 to 18)
		SSair.milla_frame()
	top_air = top.return_air()
	var/datum/gas_mixture/middle_air = middle.return_air()
	if(abs(top_air.get_gas(GAS_HELIUM) - trapped) > 0.01 || middle_air.get_gas(GAS_HELIUM) >= trapped * 0.8)
		fail_reason = "Breach: sealed top [top_air.get_gas(GAS_HELIUM)] mol (expected [trapped]), connected middle [middle_air.get_gas(GAS_HELIUM)] mol"
	qdel(R)
	if(fail_reason)
		TEST_FAIL(fail_reason)
		return UNIT_TEST_FAILED
	TEST_PASS("A loose pen traveled up the shaft. Gas and heat were conserved across three decks, and the rebuilt floor isolated the top deck during a breach.")
	return UNIT_TEST_PASSED

/datum/unit_test/milla_roundstart_leaks
	name = "MILLA: Mapped pressure boundaries"
	groups = list("map", "milla")
	priority = 500 // After ruin placement and before the destructive shaft test.

/datum/unit_test/milla_roundstart_leaks/start_test()
	var/leaks = 0
	var/list/examples = list()
	SSair.milla_finish()
	for(var/turf/simulated/T in world)
		CHECK_TICK
		if(T.blocks_air & AIR_BLOCKED)
			continue
		if(!T.air)
			T.make_air()
		if(XGM_PRESSURE(T.air) < 50)
			continue
		for(var/d in GLOB.gzn_check)
			var/turf/N = get_zstep(T, d)
			if(!N || !SSair.milla_can_flow(T, N, d))
				continue
			var/datum/gas_mixture/neighbor_air = N.air || N.return_air()
			if(XGM_PRESSURE(neighbor_air) >= 1)
				continue
			leaks++
			if(length(examples) < 12)
				var/where = "[get_area(T)] ([T.x],[T.y],[T.z]) toward ([N.x],[N.y],[N.z])"
				#if defined(UNIT_TEST)
				for(var/template in GLOB.turfs_to_map_type)
					if(T in GLOB.turfs_to_map_type[template])
						where += " in [template]"
						break
				#endif
				examples += where
	if(leaks)
		TEST_FAIL("[leaks] open faces from pressurized tiles to vacuum. [english_list(examples)]")
		return UNIT_TEST_FAILED
	TEST_PASS("Mapped pressurized tiles have no open faces to vacuum.")
	return UNIT_TEST_PASSED
