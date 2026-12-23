/**
 * Internal atom that uses render relays to apply "appearance things" to a render source.
 */
/atom/movable/render_step
	name = "render step"
	plane = DEFAULT_PLANE
	layer = FLOAT_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = KEEP_APART|KEEP_TOGETHER|RESET_TRANSFORM

/atom/movable/render_step/Initialize(mapload, atom/source)
	. = ..()
	verbs.Cut()

	if(!source)
		return

	render_source = source.render_target
	SET_PLANE_EXPLICIT(src, initial(plane), source)
	RegisterSignal(source, COMSIG_QDELETING, PROC_REF(on_source_deleting))

/atom/movable/render_step/ex_act(severity)
	return FALSE

/atom/movable/render_step/singularity_act()
	return

/atom/movable/render_step/singularity_pull(atom/singularity, current_size)
	return

/atom/movable/render_step/proc/blob_act()
	return

/atom/movable/render_step/forceMove(atom/destination, no_tp = FALSE, harderforce = FALSE)
	if(harderforce)
		return ..()

/atom/movable/render_step/proc/on_source_deleting(atom/source)
	SIGNAL_HANDLER

	if(!QDELING(src))
		qdel(src)

/**
 * Render step that modifies an atom's color.
 */
/atom/movable/render_step/color
	name = "color step"
	appearance_flags = KEEP_APART|KEEP_TOGETHER|RESET_COLOR|RESET_TRANSFORM

/atom/movable/render_step/color/Initialize(mapload, atom/source, color)
	. = ..()
	src.color = color

/**
 * Render step that makes the passed-in render source block emissives.
 */
/atom/movable/render_step/emissive_blocker
	name = "emissive blocker"
	plane = EMISSIVE_PLANE
	appearance_flags = EMISSIVE_APPEARANCE_FLAGS|RESET_TRANSFORM

/atom/movable/render_step/emissive_blocker/Initialize(mapload, atom/source)
	. = ..()
	src.color = GLOB.em_block_color

/**
 * Sample the owner's current appearance, including its clothing, pose and animation.
 * As a visual child this follows the owner's visibility, without a per-viewer search or a copy of its overlays.
 */
/atom/movable/render_step/thermal
	name = "thermal signature"
	plane = THERMAL_PLANE
	appearance_flags = KEEP_APART|KEEP_TOGETHER|RESET_COLOR|RESET_TRANSFORM
	vis_flags = VIS_INHERIT_LAYER
	/// Skip rebuilding the color matrix until the temperature changes appreciably.
	var/sampled_temperature

/atom/movable/render_step/thermal/Initialize(mapload, atom/movable/source)
	. = ..()
	RegisterSignal(source, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_deck_changed))
	if(isitem(source))
		RegisterSignal(source, COMSIG_MOVABLE_MOVED, PROC_REF(on_item_moved))
		on_item_moved(source)

/// Inventory icons must never paint heat into the map. The item may still be lit when dropped.
/atom/movable/render_step/thermal/proc/on_item_moved(obj/item/source)
	SIGNAL_HANDLER
	if(isturf(source.loc))
		vis_flags &= ~VIS_HIDE
	else
		vis_flags |= VIS_HIDE

/// Use finer steps around body temperature, coarser ones at furnace and flame temperatures.
/atom/movable/render_step/thermal/proc/sample_temperature(temperature)
	var/step_size = 0.25
	if(temperature >= T0C + 200)
		step_size = 5
	else if(temperature >= T0C + 50)
		step_size = 2
	temperature = round(clamp(temperature, 0, 1500), step_size)
	if(!isnull(sampled_temperature) && sampled_temperature == temperature)
		return
	sampled_temperature = temperature

	var/list/rgb_channels = rgb2num(rgb_gradient(temperature, \
		0, "#72FFFF", \
		T0C, "#209BFF", \
		T20C, "#65336F", \
		T0C + 30, "#BD2046", \
		T0C + 37, "#FF4810", \
		T0C + 42, "#FF8812", \
		T0C + 80, "#FFBD31", \
		T0C + 300, "#FFEEA3", \
		1500, "#FFFFFF" \
	))
	// Retain the source's luminance and fade gently into the scene near room temperature.
	var/contrast = clamp((abs(temperature - T20C) - THERMAL_NEUTRAL_RANGE) / 6, 0, 1)
	color = list(
		0.09, 0.09, 0.09, 0,
		0.18, 0.18, 0.18, 0,
		0.03, 0.03, 0.03, 0,
		0, 0, 0, contrast,
		rgb_channels[1] / 300, rgb_channels[2] / 300, rgb_channels[3] / 300, 0,
	)

/atom/movable/render_step/thermal/proc/on_deck_changed(atom/movable/source, turf/old_turf, turf/new_turf, same_z_layer)
	SIGNAL_HANDLER
	if(!same_z_layer)
		SET_PLANE(src, THERMAL_PLANE, new_turf)

/// Use kelvin for every source. Null means there is no exposed heat source, unlike zero kelvin.
/atom/movable/proc/set_thermal_signature(temperature)
	if(QDELETED(src))
		return
	var/atom/movable/render_step/thermal/signature = locate() in vis_contents
	if(isnull(temperature) || abs(temperature - T20C) <= THERMAL_NEUTRAL_RANGE)
		if(signature)
			remove_vis_contents(signature)
			qdel(signature)
		return
	if(!signature)
		if(!render_target)
			render_target = REF(src)
		signature = new(null, src)
		add_vis_contents(signature)
	signature.sample_temperature(temperature)

/// Empty pipe networks and tanks can retain their last temperature after venting.
/obj/structure/machinery/proc/set_gas_thermal_signature(datum/gas_mixture/gas)
	set_thermal_signature(gas?.total_moles > 0 ? gas.temperature : null)

/**
 * Render step that makes the passed-in render source glow.
 */
/atom/movable/render_step/emissive
	name = "emissive"
	plane = EMISSIVE_PLANE
	appearance_flags = EMISSIVE_APPEARANCE_FLAGS|RESET_TRANSFORM

/atom/movable/render_step/emissive/Initialize(mapload, source)
	. = ..()
	src.color = GLOB.emissive_color
