
// The proc you should always use to set the light of this atom.
/atom/proc/set_light(l_range, l_power, l_color = NONSENSICAL_VALUE, mask_type = null)
	if(SEND_SIGNAL(src, COMSIG_ATOM_SET_LIGHT, l_range, l_power, l_color, mask_type) & COMPONENT_BLOCK_LIGHT_UPDATE)
		return
	if(l_range > 0 && l_range < MINIMUM_USEFUL_LIGHT_RANGE)
		l_range = MINIMUM_USEFUL_LIGHT_RANGE
	var/previous_update_in_progress = light_update_in_progress
	light_update_in_progress = TRUE
	if(!isnull(l_power))
		set_light_power(l_power)
	if(!isnull(l_range))
		set_light_range(l_range)
		set_light_on(light_range > 0)
	if(l_color != NONSENSICAL_VALUE)
		set_light_color(l_color)
	if(!isnull(mask_type))
		light_mask_type = mask_type
	light_update_in_progress = previous_update_in_progress
	if(!light_update_in_progress)
		update_light()

/// Routes canonical producers without creating hybrid datums for overlay lights.
/atom/proc/update_light()
	SHOULD_NOT_SLEEP(TRUE)
	if(QDELETED(src))
		return
	if(light_system == STATIC_LIGHT)
		static_update_light()
		return
	if(light_system != HYBRID_LIGHT || !light_power || !light_range)
		QDEL_NULL(light)
		return
	var/mask_type = light_mask_type || /atom/movable/lighting_mask
	if(light && light.mask_type != mask_type)
		QDEL_NULL(light)
	if(!light)
		light = new /datum/dynamic_light_source(src, mask_type)
	else
		light.set_light(light_range, light_power, light_color)
		light.update_position()

/atom/proc/fade_light(new_colour, time)
	var/old_mask_color = light?.our_mask?.color
	set_light_color(new_colour)
	if(light?.our_mask)
		light.our_mask.color = old_mask_color
		animate(light.our_mask, color = light_color, time = time)
	else
		update_light()

/**
 * Updates the atom's opacity value.
 *
 * This exists to act as a hook for associated behavior.
 * It notifies (potentially) affected light sources so they can update (if needed).
 */
/atom/proc/set_opacity(new_opacity)
	if (new_opacity == opacity)
		return
	SEND_SIGNAL(src, COMSIG_ATOM_SET_OPACITY, new_opacity)
	. = opacity
	opacity = new_opacity
	return .

/atom/movable/set_opacity(new_opacity)
	. = ..()
	if(isnull(.) || !isturf(loc))
		return

	if(opacity)
		AddElement(/datum/element/light_blocking)
	else
		RemoveElement(/datum/element/light_blocking)

/turf/set_opacity(new_opacity)
	. = ..()
	if(isnull(.))
		return
	recalculate_directional_opacity()

/atom/proc/flash_lighting_fx(range = FLASH_LIGHT_RANGE, power = FLASH_LIGHT_POWER, color = COLOR_WHITE, duration = FLASH_LIGHT_DURATION)
	return new /obj/effect/light_flash(get_turf(src), range, power, color, duration)

/obj/effect/light_flash/Initialize(mapload, range = FLASH_LIGHT_RANGE, power = FLASH_LIGHT_POWER, color = COLOR_WHITE, duration = FLASH_LIGHT_DURATION)
	light_range = range
	light_power = power
	light_color = color
	. = ..()
	set_light_on(TRUE)
	if(duration)
		QDEL_IN(src, duration)

/// Setter for the light power of this atom.
/atom/proc/set_light_power(new_power)
	if(new_power == light_power)
		return
	if(SEND_SIGNAL(src, COMSIG_ATOM_SET_LIGHT_POWER, new_power) & COMPONENT_BLOCK_LIGHT_UPDATE)
		return
	. = light_power
	light_power = new_power
	SEND_SIGNAL(src, COMSIG_ATOM_UPDATE_LIGHT_POWER, .)
	if(!light_update_in_progress && !IS_OVERLAY_LIGHT_SYSTEM(light_system))
		update_light()
	return .

/// Setter for the light range of this atom.
/atom/proc/set_light_range(new_range)
	// We put this check in here instead of set_light() because the consequences of bypassing it are dire (see define comment).
	if(new_range > LIGHT_MAXIMUM_RANGE)
		new_range = LIGHT_MAXIMUM_RANGE
	if(new_range == light_range)
		return
	if(SEND_SIGNAL(src, COMSIG_ATOM_SET_LIGHT_RANGE, new_range) & COMPONENT_BLOCK_LIGHT_UPDATE)
		return
	. = light_range
	light_range = new_range
	SEND_SIGNAL(src, COMSIG_ATOM_UPDATE_LIGHT_RANGE, .)
	if(!light_update_in_progress && !IS_OVERLAY_LIGHT_SYSTEM(light_system))
		update_light()
	return .

/// Setter for the light color of this atom.
/atom/proc/set_light_color(new_color)
	if(new_color == light_color)
		return
	if(SEND_SIGNAL(src, COMSIG_ATOM_SET_LIGHT_COLOR, new_color) & COMPONENT_BLOCK_LIGHT_UPDATE)
		return
	. = light_color
	light_color = new_color
	SEND_SIGNAL(src, COMSIG_ATOM_UPDATE_LIGHT_COLOR, .)
	if(!light_update_in_progress && !IS_OVERLAY_LIGHT_SYSTEM(light_system))
		update_light()
	return .

/// Setter for whether or not this atom's light is on.
/atom/proc/set_light_on(new_value)
	if(new_value == light_on)
		return
	if(SEND_SIGNAL(src, COMSIG_ATOM_SET_LIGHT_ON, new_value) & COMPONENT_BLOCK_LIGHT_UPDATE)
		return
	. = light_on
	light_on = new_value
	SEND_SIGNAL(src, COMSIG_ATOM_UPDATE_LIGHT_ON, .)
	if(!light_update_in_progress && !IS_OVERLAY_LIGHT_SYSTEM(light_system))
		update_light()
	return .

/// Setter for the light flags of this atom.
/atom/proc/set_light_flags(new_value)
	if(new_value == light_flags)
		return
	if(SEND_SIGNAL(src, COMSIG_ATOM_SET_LIGHT_FLAGS, new_value) & COMPONENT_BLOCK_LIGHT_UPDATE)
		return
	. = light_flags
	light_flags = new_value
	SEND_SIGNAL(src, COMSIG_ATOM_UPDATE_LIGHT_FLAGS, .)
	return .

/atom/proc/get_light_offset()
	return list(light_pixel_x || 0, light_pixel_y || 0)

/atom/proc/debug_lights()
	return

/// Whether this atom should suppress overlay lights emitted by directly contained movables.
/atom/proc/blocks_contained_overlay_light(atom/movable/contained_light_source)
	return FALSE
