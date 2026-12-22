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

/atom/movable/render_step/thermal/Initialize(mapload, atom/movable/source)
	. = ..()
	// Preserve luminance detail within the two heat bands.
	if(isliving(source))
		color = list(
			0.12, 0.18, 0.04, 0,
			0.24, 0.36, 0.08, 0,
			0.04, 0.06, 0.01, 0,
			0, 0, 0, 1,
			0.85, 0.16, 0.08, 0,
		)
	else
		color = list(
			0.15, 0.33, 0.36, 0,
			0.3, 0.66, 0.72, 0,
			0.05, 0.11, 0.12, 0,
			0, 0, 0, 1,
			0.95, 0.43, 0.04, 0,
		)
	RegisterSignal(source, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_deck_changed))

/atom/movable/render_step/thermal/proc/on_deck_changed(atom/movable/source, turf/old_turf, turf/new_turf, same_z_layer)
	SIGNAL_HANDLER
	if(!same_z_layer)
		SET_PLANE(src, THERMAL_PLANE, new_turf)

/// Attach exactly one live heat signature while the source is warm.
/atom/movable/proc/set_thermal_signature(enabled)
	var/atom/movable/render_step/thermal/signature = locate() in vis_contents
	if(!enabled)
		if(signature)
			remove_vis_contents(signature)
			qdel(signature)
		return
	if(signature || QDELETED(src))
		return
	if(!render_target)
		render_target = REF(src)
	signature = new(null, src)
	add_vis_contents(signature)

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
