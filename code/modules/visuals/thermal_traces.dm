/// A timed surface reading. Only cooling objects process, and reheating reuses the same render step.
/atom/movable/render_step/thermal
	var/atom/movable/cooling_source
	var/start_temperature
	var/idle_temperature
	var/start_strength
	var/cooling_until
	var/cooling_duration
	/// Held guns use the visible in-hand appearance, never an inventory icon.
	var/atom/movable/render_step/held_heat
	var/mob/living/carbon/human/holder

/atom/movable/proc/leave_thermal_trace(temperature, duration, strength = 1, idle)
	var/atom/movable/render_step/thermal/trace = set_thermal_signature(temperature, strength = strength)
	if(!trace)
		return
	trace.cooling_source = src
	trace.start_temperature = temperature
	trace.start_strength = strength
	trace.idle_temperature = idle
	trace.cooling_until = world.time + duration
	trace.cooling_duration = duration
	if(istype(src, /obj/item/gun))
		trace.sync_held_heat()
	START_PROCESSING(SSprocessing, trace)

/atom/movable/render_step/thermal/process()
	if(QDELETED(cooling_source))
		return PROCESS_KILL
	var/remaining = (cooling_until - world.time) / cooling_duration
	var/ambient = cooling_source.thermal_ambient()
	var/target = isnull(idle_temperature) ? ambient : idle_temperature
	var/temperature = target + (start_temperature - target) * remaining
	if(remaining <= 0 || (isnull(idle_temperature) && abs(temperature - ambient) <= THERMAL_NEUTRAL_RANGE))
		var/atom/movable/source = cooling_source
		cooling_source = null
		source.set_thermal_signature(idle_temperature, ambient)
		return PROCESS_KILL
	sample_temperature(temperature, ambient, start_strength)
	if(istype(cooling_source, /obj/item/gun))
		sync_held_heat()

/atom/movable/render_step/thermal/Destroy()
	if(datum_flags & DF_ISPROCESSING)
		STOP_PROCESSING(SSprocessing, src)
	cooling_source = null
	clear_held_heat()
	clear_insulation()
	return ..()

/atom/movable/render_step/thermal/proc/clear_held_heat()
	if(held_heat)
		holder?.remove_vis_contents(held_heat)
		QDEL_NULL(held_heat)
	holder = null

/atom/movable/render_step/thermal/proc/sync_held_heat()
	var/mob/living/carbon/human/user = cooling_source?.loc
	if(!istype(user) || user.cloaked || !isturf(user.loc))
		clear_held_heat()
		return
	var/slot = user.get_bp_holding(cooling_source)
	var/image/hand = slot ? LAZYACCESS(user.held_item_overlays, slot) : null
	if(!hand)
		clear_held_heat()
		return
	if(holder != user || !held_heat)
		clear_held_heat()
		holder = user
		held_heat = new(null)
		held_heat.vis_flags = VIS_INHERIT_DIR
		holder.add_vis_contents(held_heat)
	SET_PLANE(held_heat, THERMAL_PLANE, holder)
	held_heat.layer = ABOVE_HUMAN_LAYER
	held_heat.overlays = list(hand)
	held_heat.color = color

/// A short-lived mark visible only on the thermal plane. Never create blood or forensic evidence.
/obj/effect/temp_visual/thermal_footprint
	name = "residual warmth"
	icon = 'icons/effects/fluidtracks.dmi'
	icon_state = "human2"
	plane = THERMAL_PLANE
	layer = BELOW_OBJ_LAYER
	duration = 4 SECONDS
	randomdir = FALSE
	alpha = 65

/obj/effect/temp_visual/thermal_footprint/Initialize(mapload, new_dir)
	. = ..()
	animate(src, alpha = 0, time = duration)
