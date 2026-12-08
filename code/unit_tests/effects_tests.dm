/datum/unit_test/sparks_reusable_emitter
	name = "EFFECTS: Bound spark emitters can be queued repeatedly"
	groups = list("generic", "create and destroy")

/datum/unit_test/sparks_reusable_emitter/start_test()
	var/turf/spawn_at = locate()
	var/obj/effect/holder = new(spawn_at)
	var/datum/effect_system/sparks/emitter = bind_spark(holder, 1, list())
	var/list/original_visuals = SSeffects.visuals.Copy()
	var/queued_twice = TRUE
	var/halted_twice = TRUE

	for(var/iteration in 1 to 2)
		emitter.queue()
		if(!(emitter in SSeffects.effect_systems))
			queued_twice = FALSE
		// Match SSeffects.fire(): dequeue the emitter before processing its burst.
		STOP_EFFECT(emitter)
		if(emitter.process() != EFFECT_HALT)
			halted_twice = FALSE

	var/list/created_visuals = SSeffects.visuals - original_visuals
	var/spark_count = length(created_visuals)
	QDEL_LIST(created_visuals)
	qdel(emitter)
	qdel(holder)

	TEST_ASSERT(queued_twice, "A bound spark emitter could not be queued after its first burst.")
	TEST_ASSERT(halted_twice, "A bound spark emitter did not halt after each burst.")
	TEST_ASSERT_EQUAL(spark_count, 2, "Two bursts requesting one spark each must create two sparks in total.")
	return TEST_PASS("Bound spark emitters can queue multiple bursts with the requested spark count.")

/datum/unit_test/sparks_snapshot_cleanup
	name = "EFFECTS: Spark deletion releases processing snapshots"
	groups = list("generic", "create and destroy")

/datum/unit_test/sparks_snapshot_cleanup/start_test()
	var/turf/spawn_at = locate()
	var/datum/effect_system/sparks/emitter = new(spawn_at, FALSE)
	// Keep the visual in nullspace so ticking its fade cannot ignite anything on the test turf.
	var/obj/effect/visual/sparks/visual = new()
	QUEUE_EFFECT(emitter)
	QUEUE_VISUAL(visual)
	// Simulate entries still waiting in a paused effects pass.
	SSeffects.processing_effects += emitter
	SSeffects.processing_visuals += visual
	visual.start(NORTH)
	visual.life_ticks = 2
	visual.tick()

	qdel(emitter)
	qdel(visual)

	TEST_ASSERT(!(emitter in SSeffects.effect_systems), "Deleted spark emitter remained in the active queue.")
	TEST_ASSERT(!(emitter in SSeffects.processing_effects), "Deleted spark emitter remained in the processing snapshot.")
	TEST_ASSERT(!(visual in SSeffects.visuals), "Deleted spark remained in the active queue.")
	TEST_ASSERT(!(visual in SSeffects.processing_visuals), "Deleted spark remained in the processing snapshot.")
	TEST_ASSERT(!(emitter.datum_flags & DF_ISPROCESSING), "Deleted spark emitter retained its processing flag.")
	TEST_ASSERT(!(visual.datum_flags & DF_ISPROCESSING), "Deleted spark retained its processing flag.")
	TEST_ASSERT(!length(visual._active_timers), "Deleted spark retained its movement timer.")
	return TEST_PASS("Deleting sparks releases both processing queues and pending movement timers.")

#ifdef UNIT_TEST
/datum/unit_test/forced_movement_notifications
	name = "MOVEMENT: Forced movement sends one notification"
	groups = list("generic", "create and destroy")
	var/move_events = 0

/datum/unit_test/forced_movement_notifications/start_test()
	var/turf/spawn_at = locate()
	var/turf/destination = get_step(spawn_at, NORTH)
	TEST_ASSERT(destination, "Could not locate a destination for the forced movement test.")
	var/obj/effect/mover = new(spawn_at)
	RegisterSignal(mover, COMSIG_MOVABLE_MOVED, PROC_REF(record_movement))
	var/moved = mover.forceMove(destination)
	UnregisterSignal(mover, COMSIG_MOVABLE_MOVED)
	qdel(mover)
	TEST_ASSERT(moved, "Forced movement did not complete.")
	TEST_ASSERT_EQUAL(move_events, 1, "Forced movement must notify listeners exactly once.")
	return TEST_PASS("Forced movement sends exactly one movement notification.")

/datum/unit_test/forced_movement_notifications/proc/record_movement()
	SIGNAL_HANDLER
	move_events++

/datum/effect/effect/system/smoke_spread/unit_test_lifecycle
	var/list/emitted = list()

/datum/effect/effect/system/smoke_spread/unit_test_lifecycle/create_smoke()
	var/obj/effect/smoke/smoke = ..()
	emitted += WEAKREF(smoke)
	return smoke

/datum/unit_test/smoke_spread_cleanup
	name = "EFFECTS: Smoke spread releases deleted particles and cancels pending work"
	groups = list("generic", "create and destroy")
	priority = 900
	async = TRUE
	var/datum/effect/effect/system/smoke_spread/unit_test_lifecycle/emitter
	var/finished = FALSE
	var/probe_deadline

/datum/unit_test/smoke_spread_cleanup/start_test()
	emitter = new()
	emitter.set_up(2, 0, null)
	emitter.start()
	// Cancel a separate spread before its deferred particle creation can run.
	var/datum/effect/effect/system/smoke_spread/unit_test_lifecycle/cancelled = new()
	cancelled.set_up(2, 0, null)
	cancelled.start()
	qdel(cancelled)
	if(length(cancelled._active_timers) || length(cancelled.emitted))
		TEST_FAIL("Deleting a smoke spread did not cancel its deferred creation timers.")
	probe_deadline = world.time + 25 SECONDS
	addtimer(CALLBACK(src, PROC_REF(delete_particles)), 1 SECOND)
	return TRUE

/datum/unit_test/smoke_spread_cleanup/proc/delete_particles()
	if(length(emitter.emitted) != 2 || emitter.total_smoke != 2)
		TEST_FAIL("Smoke spread failed to create and account for exactly two particles.")
	// Each helper returns before waiting for GC; only weak references survive.
	for(var/datum/weakref/smoke_ref as anything in emitter.emitted)
		delete_particle(smoke_ref)
	// A pending movement or expiry timer must release the reservation even when
	// another source deleted its particle. The longest path takes under 14 seconds.
	addtimer(CALLBACK(src, PROC_REF(inspect_cleanup)), 20 SECONDS)

/datum/unit_test/smoke_spread_cleanup/proc/delete_particle(datum/weakref/smoke_ref)
	var/obj/effect/smoke/smoke = smoke_ref.resolve()
	if(!smoke)
		TEST_FAIL("Smoke spread particle expired before the early-deletion fixture ran.")
		return
	qdel(smoke)

/datum/unit_test/smoke_spread_cleanup/proc/inspect_cleanup()
	if(emitter.total_smoke || length(emitter._active_timers))
		TEST_FAIL("Smoke spread retained particle reservations or pending timers after early deletion: particles=[emitter.total_smoke], timers=[length(emitter._active_timers)].")
	else
		TEST_PASS("Smoke spread cancels deferred creation and releases early-deleted particles without pending work.")
	qdel(emitter)
	emitter = null
	finished = TRUE

/datum/unit_test/smoke_spread_cleanup/check_result()
	if(!finished && world.time > probe_deadline)
		TEST_FAIL("Smoke spread cleanup callbacks timed out; inspect timer and runtime logs.")
		qdel(emitter)
		emitter = null
		finished = TRUE
	return finished

/mob/living/simple_animal/hostile/hivebotbeacon/unit_test_activation
	var/warp_calls = 0

/mob/living/simple_animal/hostile/hivebotbeacon/unit_test_activation/Initialize(mapload)
	// Model a mapped beacon: omit the unrelated arrival smoke and 45-second timer.
	return ..(TRUE)

/mob/living/simple_animal/hostile/hivebotbeacon/unit_test_activation/warpbots()
	warp_calls++

/datum/unit_test/hivebot_beacon_activation_cleanup
	name = "SIMPLE MOBS: Beacon activation cancels after deletion or disabling"
	groups = list("generic", "simple mob ai", "create and destroy")
	priority = 850
	async = TRUE
	var/list/beacons = list()
	var/finished = FALSE
	var/inspection_at

/datum/unit_test/hivebot_beacon_activation_cleanup/start_test()
	for(var/scenario in list("control", "deleted", "deleted late", "disabled early", "disabled late", "unconscious early", "unconscious late"))
		var/mob/living/simple_animal/hostile/hivebotbeacon/unit_test_activation/beacon = new(locate(2, 2, 1))
		MOB_STOP_THINKING(beacon)
		beacons[scenario] = beacon
		beacon.activate_beacon()
		var/first_timer = beacon.activation_timer
		beacon.activate_beacon()
		if(!first_timer || beacon.activation_timer != first_timer)
			TEST_FAIL("Beacon [scenario] did not queue exactly one activation sequence when called twice.")
		if(scenario == "deleted")
			qdel(beacon)
		else if(scenario == "disabled early")
			beacon.activated = -1
		else if(scenario == "unconscious early")
			// Life() recalculates stat; sustain unconsciousness through both stages.
			beacon.paralysis = 100
			beacon.set_stat(UNCONSCIOUS)
	// Interrupt the remaining fixtures between their two activation stages.
	inspection_at = world.time + 3 SECONDS
	addtimer(CALLBACK(src, PROC_REF(disable_late)), 18)
	addtimer(CALLBACK(src, PROC_REF(inspect_activation)), 3 SECONDS)
	return TRUE

/datum/unit_test/hivebot_beacon_activation_cleanup/proc/disable_late()
	var/mob/living/simple_animal/hostile/hivebotbeacon/beacon = beacons["disabled late"]
	if(!QDELETED(beacon))
		beacon.activated = -1
	beacon = beacons["unconscious late"]
	if(!QDELETED(beacon))
		beacon.paralysis = 100
		beacon.set_stat(UNCONSCIOUS)
	beacon = beacons["deleted late"]
	if(!QDELETED(beacon))
		qdel(beacon)

/datum/unit_test/hivebot_beacon_activation_cleanup/proc/inspect_activation()
	var/passed = TRUE
	// Do not iterate an associative list containing the fixtures: BYOND can copy its
	// values into a hidden iterator snapshot. Drain it instead, one helper per fixture.
	while(length(beacons))
		var/scenario = beacons[1]
		if(!inspect_and_release_beacon(scenario))
			passed = FALSE
	finished = TRUE
	if(passed)
		TEST_PASS("Beacon activation completes once and cancels across both timer stages.")

/datum/unit_test/hivebot_beacon_activation_cleanup/proc/inspect_and_release_beacon(scenario, verify = TRUE)
	var/mob/living/simple_animal/hostile/hivebotbeacon/unit_test_activation/beacon = beacons[scenario]
	beacons -= scenario
	var/passed = TRUE
	if(verify)
		var/expected_calls = scenario == "control" ? 1 : 0
		var/expected_state = scenario == "control" ? 1 : (findtext(scenario, "disabled") ? -1 : 0)
		if(findtext(scenario, "unconscious") && (beacon.stat != UNCONSCIOUS || !beacon.paralysis))
			TEST_FAIL("Beacon [scenario] did not remain unconscious for its cancellation fixture.")
			passed = FALSE
		if(beacon.warp_calls != expected_calls || beacon.activated != expected_state)
			TEST_FAIL("Beacon [scenario] resumed activation or spawned reinforcements after cancellation, or the control did not activate.")
			passed = FALSE
		if(beacon.activation_timer)
			TEST_FAIL("Beacon [scenario] retained a pending activation stage after completion or cancellation.")
			passed = FALSE
	qdel(beacon)
	if(length(beacon._active_timers))
		TEST_FAIL("Beacon [scenario] retained timers after deletion.")
		passed = FALSE
	beacon = null
	return passed

/datum/unit_test/hivebot_beacon_activation_cleanup/check_result()
	if(!finished && world.time >= inspection_at + 1 SECOND)
		TEST_FAIL("Beacon activation inspection did not finish; check for a runtime in the timer callback.")
		while(length(beacons))
			inspect_and_release_beacon(beacons[1], FALSE)
		finished = TRUE
	return finished
#endif
