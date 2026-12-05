// Included only in the generated benchmark DME. Production builds use neither probe.
GLOBAL_VAR(atmos_bench_record)
GLOBAL_VAR_INIT(atmos_bench_main_us, 0)
GLOBAL_VAR_INIT(atmos_bench_in_air, FALSE)
GLOBAL_LIST_EMPTY(atmos_bench_slices)

#ifdef BENCH_PROFILE_TICKS
GLOBAL_LIST_EMPTY(atmos_bench_work)

/proc/bench_tick_start()
	if(GLOB.atmos_bench_record)
		return rustg_time_microseconds("atmos-bench")

/proc/bench_tick_end(label, start)
	if(!isnull(start) && GLOB.atmos_bench_record)
		GLOB.atmos_bench_work[label] += rustg_time_microseconds("atmos-bench") - start
#endif

/datum/controller/subsystem/air/fire(resumed = FALSE, no_mc_tick = FALSE)
	if(!GLOB.atmos_bench_record)
		return bench_original_fire(resumed, no_mc_tick)
	var/start = rustg_time_microseconds("atmos-bench")
	GLOB.atmos_bench_in_air = TRUE
	. = bench_original_fire(resumed, no_mc_tick)
	GLOB.atmos_bench_in_air = FALSE
	var/elapsed = rustg_time_microseconds("atmos-bench") - start
	GLOB.atmos_bench_main_us += elapsed
	GLOB.atmos_bench_slices += elapsed

#ifdef BENCH_MILLA_WORKER
/datum/controller/subsystem/air/proc/milla_pull(turf/simulated/T)
	if(!GLOB.atmos_bench_record || GLOB.atmos_bench_in_air)
		return bench_original_pull(T)
	var/start = rustg_time_microseconds("atmos-bench")
	. = bench_original_pull(T)
	var/elapsed = rustg_time_microseconds("atmos-bench") - start
	GLOB.atmos_bench_main_us += elapsed
	GLOB.atmos_bench_slices += elapsed
#else
#ifdef BENCH_MILLA
/datum/controller/subsystem/air/proc/milla_finish()
	if(!milla_pending)
		return
	if(!GLOB.atmos_bench_record || GLOB.atmos_bench_in_air)
		return bench_original_finish()
	var/start = rustg_time_microseconds("atmos-bench")
	. = bench_original_finish()
	var/elapsed = rustg_time_microseconds("atmos-bench") - start
	GLOB.atmos_bench_main_us += elapsed
	GLOB.atmos_bench_slices += elapsed
#endif
#endif

/datum/unit_test/atmos_round_benchmark
	name = "Atmos benchmark"
	groups = list("atmos-benchmark")
	var/list/crew = list()
	var/list/routes = list()
	var/list/probes
	var/list/stair_tiles = list()
	var/outfile

/datum/unit_test/atmos_round_benchmark/start_test()
	// Sleeping suspends the unit-test subsystem while the master controller keeps ticking.
	UNTIL(SSticker.current_state == GAME_STATE_PLAYING)
	outfile = "data/bench-[world.GetConfig("env","ATMOS_BENCH_RUN")].jsonl"
	probes = list(locate(115,111,1), locate(115,111,2), locate(114,111,3))
	for(var/turf/T as anything in probes)
		if(!istype(T.loc, /area/horizon/stairwell/starboard))
			CRASH("Wrong benchmark map or stairwell coordinate: [T] [T.loc]")
	for(var/area/horizon/stairwell/starboard/A in world)
		for(var/turf/simulated/T in A)
			if(!(T.blocks_air & AIR_BLOCKED))
				stair_tiles += T
	for(var/z in 1 to 3)
		var/list/places = list()
		for(var/area/horizon/hallway/primary/A in world)
			if(A.horizon_deck != z)
				continue
			for(var/turf/simulated/floor/T in A)
				var/turf/N = get_step(T, EAST)
				if(istype(N,/turf/simulated/floor) && N.loc == A && turf_clear(T) && turf_clear(N))
					places += T
		if(length(places) < 8)
			CRASH("Insufficient hallway tiles on deck [z]")
		for(var/i in 1 to 8)
			var/turf/T = places[1 + round((i-1) * length(places)/8)]
			var/mob/living/carbon/human/H = new(T)
			crew += H
			routes[H] = list(T, get_step(T,EAST))
	sleep(15 SECONDS)
	var/incident = world.GetConfig("env","ATMOS_BENCH_SCENARIO")
	if(!(incident in list("breach","fire","hotfire")))
		CRASH("Unknown benchmark incident [incident]")
	world.log << "ATMOS BENCH ready [incident], [length(crew)] crew, [length(stair_tiles)] staircase tiles, [world.tick_lag] ds tick."
	measure("normal")
	if(incident == "hotfire")
		measure("normal_late") // Same minute of round time as the standard fire and breach.
	if(incident != "breach")
		for(var/turf/simulated/T as anything in stair_tiles)
			// The severe case releases hot gas on deck one only. All upper-deck fuel is cold.
			var/source_temp = incident == "hotfire" && T.z == 1 ? 6000 : T20C
			T.assume_gas(GAS_PHORON, 8, source_temp)
		var/turf/simulated/start = probes[1]
		if(!start.hotspot_expose(1000,1000))
			CRASH("Lower deck did not ignite")
	else
		var/turf/hull = locate(116,110,1)
		hull.ChangeTurf(/turf/space, ignore_override = TRUE)
	measure(incident)
	TEST_PASS("Recorded a full normal and incident window.")
	return UNIT_TEST_PASSED

/datum/unit_test/atmos_round_benchmark/proc/snapshot()
	var/list/pressure = list()
	var/list/temp = list()
	var/list/burning = list(0,0,0)
	for(var/turf/simulated/T as anything in probes)
#ifdef BENCH_MILLA_EFFECTS
		T.milla_read_air()
#else
#ifdef BENCH_MILLA_WORKER
		if(SSair.milla_publishing && T.milla_epoch != SSair.milla_epoch)
			SSair.milla_pull(T)
#endif
#endif
#ifdef BENCH_MILLA
		var/datum/gas_mixture/mix = T.air
#else
		var/datum/gas_mixture/mix = T.zone?.air || T.air
#endif
		pressure += SAFE_XGM_PRESSURE(mix)
		temp += mix?.temperature || 0
	for(var/obj/hotspot/H as anything in SSair.active_hotspots)
		if(H.z >= 1 && H.z <= 3 && istype(get_area(H), /area/horizon/stairwell/starboard))
			burning[H.z]++
	return list("p"=pressure, "k"=temp, "fires"=burning)

/datum/unit_test/atmos_round_benchmark/proc/measure(label)
	var/list/ticks = list()
	var/list/samples = list(snapshot())
	var/steps = 0
	var/next_walk = 1000000
	GLOB.atmos_bench_main_us = 0
	GLOB.atmos_bench_slices = list()
	#ifdef BENCH_MILLA_WORKER
#ifdef BENCH_MILLA_EFFECTS
	var/committed = text2num(SSair.milla_call("committed_tiles"))
	var/effects = SSair.milla_effect_total
	var/batches = SSair.milla_batch_total
	var/machine_tiles = SSair.milla_batched_tiles
#endif
	var/frames = SSair.milla_frames
	var/retries = SSair.milla_retries
	var/worker_pid = SSair.milla_call("pid")
	var/worker_cpu_start = call_ext("bench_cpu.dll", "bench_worker_cpu")(worker_pid)
#else
	var/frames = SSair.times_fired
#endif
	var/cpu_start = call_ext("bench_cpu.dll","bench_cpu")()
	rustg_time_reset("atmos-bench")
	var/previous = rustg_time_microseconds("atmos-bench")
#ifdef BENCH_PROFILE_TICKS
	var/list/profile = list()
	var/list/cycles = list()
	for(var/datum/controller/subsystem/SS as anything in Master.subsystems)
		cycles[SS.name] = SS.times_fired
	var/sim_time = world.time
	GLOB.atmos_bench_work = list()
#endif
	var/begin = previous
	GLOB.atmos_bench_record = TRUE
	while(previous - begin < 60000000)
		sleep(world.tick_lag)
		var/now = rustg_time_microseconds("atmos-bench")
#ifdef BENCH_PROFILE_TICKS
		profile += list(list(world.time - sim_time, call_ext("bench_cpu.dll","bench_cpu")(), GLOB.atmos_bench_work))
		sim_time = world.time
		GLOB.atmos_bench_work = list()
#endif
		ticks += now - previous
		previous = now
		if(now - begin >= next_walk)
#ifdef BENCH_PROFILE_TICKS
			var/walk_start = bench_tick_start()
#endif
			next_walk += 1000000
			samples += list(snapshot())
			for(var/mob/living/carbon/human/H as anything in crew)
				var/list/pair = routes[H]
				var/turf/target = H.loc == pair[1] ? pair[2] : pair[1]
				if(H.Move(target, get_dir(H,target)))
					steps++
#ifdef BENCH_PROFILE_TICKS
			bench_tick_end("benchmark crew and probes", walk_start)
#endif
	GLOB.atmos_bench_record = FALSE
	var/cpu_end = call_ext("bench_cpu.dll","bench_cpu")()
	var/list/result = list("phase"=label, "duration_us"=previous-begin, "cpu_begin_ms"=cpu_start, "cpu_end_ms"=cpu_end, "air_us"=GLOB.atmos_bench_main_us, "slices_us"=GLOB.atmos_bench_slices, "air_frames"=SSair.times_fired-frames, "ticks_us"=ticks, "deck_samples"=samples, "crew_steps"=steps, "stair_tiles"=length(stair_tiles), "target_tick_ms"=100*world.tick_lag)
#ifdef BENCH_MILLA_WORKER
	result["air_frames"] = SSair.milla_frames-frames
	result["retries"] = SSair.milla_retries-retries
	result["worker_cpu_begin_ms"] = worker_cpu_start
	result["worker_cpu_end_ms"] = call_ext("bench_cpu.dll", "bench_worker_cpu")(worker_pid)
#endif
#ifdef BENCH_MILLA_EFFECTS
	result["native_tiles"] = text2num(SSair.milla_call("committed_tiles")) - committed
	result["effects"] = SSair.milla_effect_total - effects
	result["machine_batches"] = SSair.milla_batch_total - batches
	result["machine_tiles"] = SSair.milla_batched_tiles - machine_tiles
#endif
#ifdef BENCH_PROFILE_TICKS
	for(var/datum/controller/subsystem/SS as anything in Master.subsystems)
		cycles[SS.name] = SS.times_fired - cycles[SS.name]
	result["subsystem_cycles"] = cycles
	result["profile"] = profile
#endif
	text2file(json_encode(result), outfile)
	world.log << "ATMOS BENCH recorded [label]: [length(ticks)] ticks, [result["air_frames"]] air frames."
