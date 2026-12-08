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
