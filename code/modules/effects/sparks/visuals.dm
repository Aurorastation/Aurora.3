// -- Spark visual effect --
/obj/effect/visual/sparks
	name = "sparks"
	icon_state = "sparks"
	anchored = 1
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/visual/sparks/Initialize(mapload)
	. = ..(mapload)
	life_ticks = rand(5,10)

/obj/effect/visual/sparks/tick()
	. = ..()
	if (. == EFFECT_DESTROY)
		return

	var/turf/T = get_turf(src)
	if(T)
		T.hotspot_expose(1000, 100)

	if (life_ticks == 1)
		animate(src, alpha = 0, time = 2, easing = SINE_EASING | EASE_IN)

/obj/effect/visual/sparks/start(var/direction)
	if (direction)
		addtimer(CALLBACK(src, PROC_REF(do_step), direction), 5, TIMER_STOPPABLE | TIMER_DELETE_ME)

/obj/effect/visual/sparks/proc/do_step(direction)
	step(src, direction)

#ifdef UNIT_TEST
/obj/effect/visual/sparks
	/// Store values rather than references so diagnostics cannot keep an emitter or turf alive.
	var/gc_details

/obj/effect/visual/sparks/Destroy()
	gc_details = "Spark at deletion: life_ticks=[life_ticks], alpha=[alpha], timers=[length(_active_timers)], queued=[src in SSeffects.visuals], in_processing_snapshot=[src in SSeffects.processing_visuals]"
	return ..()

/obj/effect/visual/sparks/dump_harddel_info()
	if(harddel_deets_dumped)
		return
	harddel_deets_dumped = TRUE
	return gc_details
#endif
