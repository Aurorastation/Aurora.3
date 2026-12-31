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
	var/obj/structure/machinery/power/supermatter/crystal = new(bottom)
	SSair.milla_frame(async = TRUE)
	gas.adjust_gas_temp(GAS_NITROGEN, 3, T20C) // Retained by machinery before the worker started.
	bottom.return_air()
	if(!SSair.milla_pending)
		qdel(crystal)
		qdel(tracer)
		qdel(secured)
		qdel(R)
		TEST_FAIL("Reading the live mixture joined the worker.")
		return UNIT_TEST_FAILED
	SSair.milla_finish()
	initial_energy += 3 * gas_data.specific_heat[GAS_NITROGEN] * T20C
	var/fail_reason
	// An effect may already have fetched this tile. The pressure read must not create a view.
	var/datum/gas_mixture/previous_view = middle.air
	var/pressure = middle.milla_pressure()
	if(middle.air != previous_view || pressure <= 0)
		fail_reason = "The pressure lookup changed the cached view or missed the gas entering the shaft ([pressure] kPa)."
	var/datum/gas_mixture/sample_air = middle.milla_read_air()
	if(abs(pressure - XGM_PRESSURE(sample_air)) > 0.01)
		fail_reason = "The pressure lookup consumed or misreported the worker result."
	if(tracer.loc != middle)
		fail_reason = "The pressure pulse failed to carry a loose pen up one deck."
	if(secured.loc != bottom)
		fail_reason = "Airflow moved an anchored item."
	if(crystal.loc != bottom || crystal.anchored || crystal.AirflowCanMove(100))
		fail_reason = "The supermatter crystal moved with the pressure pulse or became anchored."
	qdel(crystal)
	qdel(secured)
	qdel(tracer)
	for(var/i in 1 to 7)
		SSair.milla_frame()
	var/mol_sum = 0
	var/energy_sum = 0
	var/nitrogen_sum = 0
	for(var/turf/simulated/T as anything in decks)
		var/datum/gas_mixture/sample = T.return_air()
		mol_sum += sample.get_gas(GAS_HELIUM)
		nitrogen_sum += sample.get_gas(GAS_NITROGEN)
		energy_sum += sample.heat_capacity() * sample.temperature
	var/datum/gas_mixture/top_air = top.return_air()
	if(top_air.get_gas(GAS_HELIUM) < 1 || abs(mol_sum - 90) > 0.01 || abs(nitrogen_sum - 3) > 0.01 || abs(energy_sum - initial_energy) > 5)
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
	TEST_PASS("A loose pen traveled up the shaft while the unanchored crystal stayed put. Gas and heat were conserved across three decks, and the rebuilt floor isolated the top deck during a breach.")
	return UNIT_TEST_PASSED

/datum/unit_test/milla_shutter
	name = "MILLA: A shutter seals the room and hides gas graphics"
	groups = list("map", "milla")

/datum/unit_test/milla_shutter/start_test()
	var/datum/turf_reservation/R = SSmapping.request_turf_block_reservation(5, 3, 1, turf_type_override = /turf/simulated/wall)
	if(!R)
		TEST_FAIL("Could not reserve the shutter test room.")
		return UNIT_TEST_FAILED
	var/turf/corner = R.bottom_left_turfs[1]
	var/turf/simulated/hot = locate(corner.x + 1, corner.y + 1, corner.z)
	var/turf/simulated/threshold = get_step(hot, EAST)
	var/turf/simulated/cold = get_step(threshold, EAST)
	hot = hot.ChangeTurf(/turf/simulated/floor/airless)
	threshold = threshold.ChangeTurf(/turf/simulated/floor/airless)
	cold = cold.ChangeTurf(/turf/simulated/floor/airless)
	hot.assume_gas(GAS_HELIUM, 100, 600)
	threshold.assume_gas(GAS_NITROGEN, 100, 200)
	cold.assume_gas(GAS_NITROGEN, 100, 200)
	var/obj/structure/machinery/door/blast/shutters/shutter = new(threshold)
	var/list/problems = list()
	for(var/i in 1 to 5)
		SSair.milla_frame()
	// With no unread worker result, a fresh view must retain the room's air.
	var/datum/gas_mixture/room = cold.return_air()
	var/datum/gas_mixture/source = hot.return_air()
	if(room.get_gas(GAS_HELIUM) || abs(room.temperature - 200) > 0.01 || abs(source.temperature - 600) > 0.01)
		problems += "Heat or gas crossed the closed shutter."
	var/obj/gas_overlay/fog = threshold.air.get_tile_overlay(GAS_COLD)
	var/obj/gas_overlay/rendered_fog = fog.get_offset_overlay(threshold)
	if(!(fog in threshold.air.graphic) || (rendered_fog in threshold.vis_contents))
		problems += "The closed shutter displayed cold fog or the fog was missing from the mixture."
	shutter.set_density(FALSE)
	shutter.update_nearby_tiles()
	if(!(rendered_fog in threshold.vis_contents) || !SSair.milla_can_flow(threshold, cold, EAST))
		problems += "Opening the shutter did not restore the fog and gas path."
	SSair.milla_frame()
	SSair.milla_frame()
	if(room.get_gas(GAS_HELIUM) <= 0 || room.temperature <= 200)
		problems += "The open shutter did not pass warm gas."
	threshold.assume_gas(GAS_HELIUM, 1000, 1500)
	threshold.milla_update_effects()
	var/obj/gas_overlay/heat = threshold.air.get_tile_overlay(GAS_HEAT)
	if(!(heat.get_offset_overlay(threshold) in threshold.vis_contents))
		problems += "The open shutter did not display heat."
	shutter.set_density(TRUE)
	shutter.update_nearby_tiles()
	for(var/obj/gas_overlay/overlay in threshold.vis_contents)
		problems += "Closing the shutter left [overlay.gas_id] visible."
	qdel(shutter)
	qdel(R)
	if(length(problems))
		TEST_FAIL(jointext(problems, " "))
		return UNIT_TEST_FAILED
	TEST_PASS("The shutter blocked gas, heat and fog when closed and restored the open path.")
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
		// Standalone ruin fixtures are loaded onto bare z-levels with a synthetic vacuum.
		// In play these templates are placed inside a generated planetary atmosphere.
		if(istype(get_map_template(T.z), /datum/map_template/ruin/exoplanet))
			continue
		// These two derelicts are intentionally mapped with depressurized rooms.
		if(istype(T.loc, /area/hivebothub) || istype(T.loc, /area/idris_wreck))
			continue
		if(T.milla_pressure() < 50)
			continue
		for(var/d in GLOB.gzn_check)
			var/turf/N = get_zstep(T, d)
			if(!N || !SSair.milla_can_flow(T, N, d))
				continue
			// The drydock shuttle maps airless floor within its pressure hull.
			if(istype(T.loc, /area/shuttle/decrepit_shipyard_shuttle) && N.loc == T.loc && istype(N, /turf/simulated/floor))
				continue
			if(N.milla_pressure() >= 1)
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

/datum/unit_test/milla_shaft_fire
	name = "MILLA: Constructed deck contains fire until the shaft reopens"
	groups = list("map", "milla")

/datum/unit_test/milla_shaft_fire/start_test()
	var/datum/turf_reservation/R = SSmapping.request_turf_block_reservation(3, 3, 2, turf_type_override = /turf/simulated/wall)
	if(!R)
		TEST_FAIL("Could not reserve two decks.")
		return UNIT_TEST_FAILED
	var/turf/corner = R.bottom_left_turfs[1]
	var/turf/simulated/top = locate(corner.x+1, corner.y+1, corner.z)
	top = top.ChangeTurf(/turf/simulated/open/airless)
	corner = R.bottom_left_turfs[2]
	var/turf/simulated/bottom = locate(corner.x+1, corner.y+1, corner.z)
	bottom = bottom.ChangeTurf(/turf/simulated/floor/airless)
	var/mob/living/carbon/human/operator = new(bottom)
	var/obj/item/stack/tile/floor/full_stack/tiles = new(operator)
	var/obj/item/stack/rods/rods = new(operator)
	var/list/problems = list()
	var/original_tiles = tiles.get_amount()
	top.attackby(tiles, operator)
	if(!isopenspace(top) || tiles.get_amount() != original_tiles)
		problems += "An unsupported tile sealed the shaft."
	var/datum/gas_mixture/upper_air = top.return_air()
	var/datum/gas_mixture/lower_air = bottom.return_air()
	lower_air.adjust_gas_temp(GAS_PHORON, 1, T20C)
	if(bottom.hotspot_expose(1000, 1000) || !QDELETED(bottom.hotspot))
		problems += "A spark ignited gas without an oxidizer."
	lower_air.adjust_gas(GAS_PHORON, -1)
	for(var/datum/gas_mixture/mix in list(upper_air, lower_air))
		mix.adjust_multi_temp(GAS_OXYGEN, 75, T20C, GAS_PHORON, 8, T20C, GAS_NITROGEN, 15, T20C)
	var/obj/item/assembly/igniter/spark = new(bottom)
	spark.activate()
	qdel(spark)
	SSair.milla_frame()
	if(QDELETED(bottom.hotspot) || lower_air.get_gas(GAS_CO2) <= 0 || !QDELETED(top.hotspot))
		problems += "The initial ignition was not confined to the lower deck."
	top.attackby(rods, operator)
	top.attackby(tiles, operator)
	if(!istype(top, /turf/simulated/floor) || tiles.get_amount() != original_tiles - 1)
		problems += "Lattice and plating failed to seal the shaft."
	qdel(tiles)
	qdel(rods)
	qdel(operator)
	var/lower_burned = FALSE
	var/upper_burned = FALSE
	for(var/i in 1 to 5)
		SSair.milla_frame()
		lower_burned ||= !QDELETED(bottom.hotspot)
		upper_burned ||= !QDELETED(top.hotspot)
	upper_air = top.return_air()
	var/sealed_temp = upper_air.temperature
	if(!lower_burned || lower_air.get_gas(GAS_CO2) < 1)
		problems += "Igniter failed to sustain a lower-deck fire."
	if(upper_burned || upper_air.get_gas(GAS_CO2) > 0.001 || abs(upper_air.get_gas(GAS_PHORON)-8) > 0.001 || sealed_temp >= PHORON_FLASHPOINT)
		problems += "Fire crossed the sealed deck ([sealed_temp] K)."
	if(abs(sealed_temp - T20C) > 0.01)
		problems += "The sealed deck changed the upper temperature from [T20C] to [sealed_temp] K."
	// The reserved wall block does not define what should be underneath this plating.
	// Give the fixture the baseturf of an open shaft before dismantling the deck.
	top.baseturf = /turf/simulated/open/airless
	top.ReplaceWithLattice()
	if(!SSair.milla_can_flow(bottom, top, UP))
		problems += "Removing the plating failed to reopen the air path."
	upper_burned = FALSE
	var/reopened_temp = sealed_temp
	var/reopened_co2 = 0
	for(var/i in 1 to 8)
		SSair.milla_frame()
		upper_air = top.return_air()
		reopened_temp = upper_air.temperature
		reopened_co2 = upper_air.get_gas(GAS_CO2)
		if(!QDELETED(top.hotspot) && reopened_temp > sealed_temp && reopened_co2 >= 1)
			upper_burned = TRUE
			break
	if(!upper_burned || reopened_temp <= sealed_temp || reopened_co2 < 1)
		problems += "Reopening the shaft failed to carry heat and ignite the upper deck ([sealed_temp] to [reopened_temp] K, [reopened_co2] mol CO2)."
	else
		var/singleton/reagent/water/water = GET_SINGLETON(/singleton/reagent/water)
		water.touch_turf(top, 10)
		SSair.milla_frame()
		if(!QDELETED(top.hotspot) || top.hotspot_expose(1000, 1000))
			problems += "The extinguished upper deck reignited during fire protection."
	qdel(R)
	if(length(problems))
		TEST_FAIL(jointext(problems, " "))
		return UNIT_TEST_FAILED
	TEST_PASS("Upper deck after five sealed frames: [round(sealed_temp, 0.1)] K, no combustion. After reopening: [round(reopened_temp, 0.1)] K and active fire. Water suppressed reignition.")
	return UNIT_TEST_PASSED

/datum/unit_test/milla_canister_fire
	name = "MILLA: Closed canister reacts independently of room air"
	groups = list("map", "milla")

/datum/unit_test/milla_canister_fire/start_test()
	var/turf/T = locate(1, 1, 1)
	var/obj/structure/machinery/portable_atmospherics/canister/C = new(T)
	var/datum/gas_mixture/mix = C.air_contents
	mix.adjust_multi_temp(GAS_N2O, 6, T20C, GAS_HYDROGEN, 2, T20C)
	C.process()
	var/cold_product = mix.get_gas(GAS_CO2)
	var/initial_oxidizer = mix.get_gas(GAS_N2O)
	mix.temperature = HYDROGEN_FLASHPOINT + 1
	var/initial_energy = mix.temperature * mix.heat_capacity()
	C.process()
	var/fuel_used = 2 - mix.get_gas(GAS_HYDROGEN)
	var/oxidizer_used = initial_oxidizer - mix.get_gas(GAS_N2O)
	var/product = mix.get_gas(GAS_CO2)
	var/energy_error = abs(mix.temperature * mix.heat_capacity() - initial_energy - fuel_used * MILLA_FIRE_FUEL_ENERGY_RELEASE)
	qdel(C)
	if(cold_product || fuel_used <= 0 || abs(oxidizer_used - 1.5 * fuel_used) > 0.001 || abs(product - oxidizer_used) > 0.001 || energy_error > 2)
		TEST_FAIL("Canister reacted incorrectly: cold CO2 [cold_product], fuel [fuel_used], oxidizer [oxidizer_used], product [product], energy error [energy_error] J.")
		return UNIT_TEST_FAILED
	TEST_PASS("A closed canister stayed inert at room temperature, then burned hydrogen with nitrous oxide and retained the reaction heat and products.")
	return UNIT_TEST_PASSED

/datum/unit_test/milla_machine_air
	name = "MILLA: Portable scrubbers consume batched room air"
	groups = list("map", "milla")

/datum/unit_test/milla_machine_air/start_test()
	var/datum/turf_reservation/R = SSmapping.request_turf_block_reservation(5, 3, 1, turf_type_override = /turf/simulated/wall)
	if(!R)
		TEST_FAIL("Could not reserve the scrubber compartments.")
		return UNIT_TEST_FAILED
	var/turf/corner = R.bottom_left_turfs[1]
	var/turf/simulated/left = locate(corner.x+1, corner.y+1, corner.z)
	var/turf/simulated/right = locate(corner.x+3, corner.y+1, corner.z)
	left = left.ChangeTurf(/turf/simulated/floor/airless)
	right = right.ChangeTurf(/turf/simulated/floor/airless)
	// Finish the previous frame before recording which tiles the scrubbers read.
	SSair.milla_finish()
	var/list/machines = list()
	for(var/turf/simulated/T as anything in list(left, right))
		T.assume_gas(GAS_HELIUM, 10, T20C)
		var/obj/structure/machinery/portable_atmospherics/powered/scrubber/M = new(T)
		machines += M
		M.on = TRUE
		M.process()
	var/batches = SSair.milla_batch_total
	SSair.milla_frame()
	var/reason
	if(SSair.milla_batch_total <= batches || left.milla_epoch != SSair.milla_epoch || right.milla_epoch != SSair.milla_epoch)
		reason = "The machinery tiles missed the batched read."
	for(var/obj/structure/machinery/portable_atmospherics/powered/scrubber/M as anything in machines)
		var/turf/simulated/T = M.loc
		var/captured = M.air_contents.get_gas(GAS_HELIUM)
		var/datum/gas_mixture/remaining = T.return_air_for_machinery()
		if(captured <= 0 || abs(remaining.get_gas(GAS_HELIUM) + captured - 10) > 0.01)
			reason = "A scrubber captured [captured] mol with [remaining.get_gas(GAS_HELIUM)] mol left in its room."
		qdel(M)
	qdel(R)
	if(reason)
		TEST_FAIL(reason)
		return UNIT_TEST_FAILED
	TEST_PASS("Both scrubbers transferred helium into their tanks and their room readings refreshed together.")
	return UNIT_TEST_PASSED

/datum/unit_test/milla_deferred_effects
	name = "MILLA: A rebuilt turf discards its deferred fire effect"
	groups = list("milla", "map")

/datum/unit_test/milla_deferred_effects/start_test()
	var/datum/turf_reservation/R = SSmapping.request_turf_block_reservation(5, 3, 1, turf_type_override = /turf/simulated/wall)
	if(!R)
		TEST_FAIL("Could not reserve the effect tiles.")
		return UNIT_TEST_FAILED
	var/turf/corner = R.bottom_left_turfs[1]
	var/list/tiles = list()
	for(var/i in 1 to 3)
		var/turf/T = locate(corner.x + i, corner.y + 1, corner.z)
		tiles += T.ChangeTurf(/turf/simulated/floor/airless)

	SSair.milla_frame(TRUE)
	while(SSair.milla_pending)
		SSair.milla_publish()
	while(length(SSair.milla_prefetch))
		SSair.milla_prefetch_machines()

	// Supply a known page order inside a real publication to force this interleaving.
	SSair.milla_effect_page = list()
	SSair.milla_effect_index = 1
	for(var/turf/T as anything in tiles)
		SSair.milla_effect_page += list(list(T.x, T.y, T.z, 0, 0, 1, 0))
	var/effects_before = SSair.milla_effect_total
	var/prior_limit = Master.current_ticklimit
	Master.current_ticklimit = -1
	SSair.milla_drain_page(TRUE)
	Master.current_ticklimit = prior_limit
	var/yielded = SSair.milla_effect_total == effects_before + 1
	var/turf/rebuilt = tiles[2]
	rebuilt = rebuilt.ChangeTurf(/turf/simulated/floor/plating)
	SSair.milla_drain_page()
	var/turf/first = tiles[1]
	var/turf/last = tiles[3]
	var/correct = yielded && SSair.milla_effect_total == effects_before + 2 && !QDELETED(first.hotspot) && QDELETED(rebuilt.hotspot) && !QDELETED(last.hotspot)
	SSair.milla_finish()
	qdel(R)
	if(!correct)
		TEST_FAIL("A paused page repeated or lost an effect, or applied fire to the rebuilt floor.")
		return UNIT_TEST_FAILED
	TEST_PASS("Fire was delivered once to each surviving tile and skipped the floor replaced between slices.")
	return UNIT_TEST_PASSED
