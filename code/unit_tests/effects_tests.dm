/datum/effect_system/sparks/unit_test_emitter
	var/list/particles = list()

/datum/effect_system/sparks/unit_test_emitter/emit_particle(turf/spawn_at, direction)
	var/obj/effect/visual/sparks/particle = ..()
	particles += WEAKREF(particle)
	return particle

/datum/unit_test/sparks_reusable_emitter
	name = "EFFECTS: Bound spark emitters can be queued repeatedly"
	groups = list("generic", "create and destroy")

/datum/unit_test/sparks_reusable_emitter/start_test()
	var/turf/spawn_at = locate()
	var/obj/effect/holder = new(spawn_at)
	var/datum/effect_system/sparks/unit_test_emitter/emitter = new(spawn_at, FALSE, 1, list())
	emitter.bind(holder)
	var/queued_twice = TRUE
	var/halted_twice = TRUE

	for(var/iteration in 1 to 2)
		emitter.queue()
		if(!(emitter in SSeffects.effect_systems))
			queued_twice = FALSE
		// Match SSeffects.fire(): dequeue before processing the burst.
		STOP_EFFECT(emitter)
		if(emitter.process() != EFFECT_HALT)
			halted_twice = FALSE

	var/spark_count = length(emitter.particles)
	for(var/datum/weakref/particle_ref as anything in emitter.particles)
		qdel(particle_ref.resolve())
	qdel(emitter)
	qdel(holder)

	TEST_ASSERT(queued_twice, "A bound spark emitter could not be queued after its first burst.")
	TEST_ASSERT(halted_twice, "A bound spark emitter did not halt after each burst.")
	TEST_ASSERT_EQUAL(spark_count, 2, "Two bursts requesting one spark each must create two sparks in total.")
	return TEST_PASS("Bound spark emitters can queue multiple bursts with the requested spark count.")

/datum/unit_test/sparks_snapshot_cleanup
	name = "EFFECTS: Spark deletion releases processing snapshots and timers"
	groups = list("generic", "create and destroy")

/datum/unit_test/sparks_snapshot_cleanup/start_test()
	var/turf/spawn_at = locate()
	var/datum/effect_system/sparks/emitter = new(spawn_at, FALSE)
	// Nullspace prevents ignition or collisions while testing timer cleanup.
	var/obj/effect/visual/sparks/visual = new()
	QUEUE_EFFECT(emitter)
	SSeffects.processing_effects += emitter
	visual.start(NORTH)
	var/has_timer = visual.pulse_timer && length(visual._active_timers)
	var/independent = !(visual in SSeffects.visuals) && !(visual in SSeffects.processing_visuals)

	qdel(emitter)
	qdel(visual)

	TEST_ASSERT(!(emitter in SSeffects.effect_systems), "Deleted spark emitter remained in the active queue.")
	TEST_ASSERT(!(emitter in SSeffects.processing_effects), "Deleted spark emitter remained in the processing snapshot.")
	TEST_ASSERT(!(emitter.datum_flags & DF_ISPROCESSING), "Deleted spark emitter retained its processing flag.")
	TEST_ASSERT(independent, "A spark particle unexpectedly joined the visual processing queues.")
	TEST_ASSERT(has_timer, "Starting a spark did not create its lifetime timer.")
	TEST_ASSERT(!visual.pulse_timer && !length(visual._active_timers), "Deleted spark retained its lifetime timer.")
	return TEST_PASS("Deleting sparks releases emitter queues and cancels particle timers.")
