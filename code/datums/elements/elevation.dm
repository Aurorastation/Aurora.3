/**
 * Manages the elevation of the turf the source is on
 * The atom with the highest pixel_shift gets to set the elevation of the turf to that value.
 *
 * Aurora also supports a separate shift for the rest of a multi-tile source's footprint.
 */
/datum/element/elevation
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY
	var/list/source_heights = list()
	var/list/source_lower_heights = list()
	var/list/source_surfaces = list()

/// Sets the support height and optionally contributes it to the anchor turf and the rest of the footprint.
/datum/element/elevation/Attach(datum/target, pixel_shift = 12, lower_pixel_shift = 0, affects_walkers = TRUE)
	var/obj/source = target
	if(!istype(source) || !isnum(pixel_shift) || !pixel_shift || (affects_walkers && pixel_shift < 0))
		return ELEMENT_INCOMPATIBLE
	. = ..()
	source.elevation_support_height = pixel_shift
	if(!affects_walkers)
		source.buckled?.update_surface_elevation()
		return
	source_heights[source] = pixel_shift
	if(lower_pixel_shift > 0)
		source_lower_heights[source] = lower_pixel_shift
	RegisterSignal(source, COMSIG_MOVABLE_MOVED, PROC_REF(on_source_moved))
	register_surfaces(source)

/datum/element/elevation/Detach(datum/target)
	var/obj/source = target
	source.elevation_support_height = 0
	UnregisterSignal(source, COMSIG_MOVABLE_MOVED)
	unregister_surfaces(source)
	source_heights -= source
	source_lower_heights -= source
	source.buckled?.update_surface_elevation()
	return ..()

/datum/element/elevation/proc/on_source_moved(obj/source, atom/old_loc)
	SIGNAL_HANDLER
	if(old_loc == source.loc)
		return
	unregister_surfaces(source)
	register_surfaces(source)

/datum/element/elevation/proc/register_surfaces(obj/source)
	if(!isturf(source.loc))
		return
	var/lower_height = source_lower_heights[source]
	var/list/surfaces = lower_height ? source.locs.Copy() : list(source.loc)
	source_surfaces[source] = surfaces
	for(var/turf/surface as anything in surfaces)
		add_source(source, surface, surface == source.loc ? source_heights[source] : lower_height)

/datum/element/elevation/proc/unregister_surfaces(obj/source)
	var/list/surfaces = source_surfaces[source]
	source_surfaces -= source
	for(var/turf/surface as anything in surfaces)
		remove_source(source, surface)

/datum/element/elevation/proc/add_source(obj/source, turf/surface, height)
	if(!length(surface.elevation_sources))
		RegisterSignal(surface, COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON, PROC_REF(on_initialized_on))
		RegisterSignal(surface, COMSIG_TURF_CHANGE, PROC_REF(on_surface_changing))
	LAZYSET(surface.elevation_sources, source, height)
	surface.refresh_elevation()

/datum/element/elevation/proc/remove_source(obj/source, turf/surface)
	if(!isturf(surface) || !length(surface.elevation_sources))
		return
	surface.elevation_sources -= source
	if(!length(surface.elevation_sources))
		UnregisterSignal(surface, list(COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON, COMSIG_TURF_CHANGE))
		surface.elevation_sources = null
	surface.refresh_elevation()

/// Turf replacement preserves signal registrations. Restore the elevation sources once the new turf exists.
/datum/element/elevation/proc/on_surface_changing(turf/surface, path, list/new_baseturfs, flags, list/post_change_callbacks)
	SIGNAL_HANDLER
	post_change_callbacks += CALLBACK(src, PROC_REF(restore_surface), surface.elevation_sources)

/datum/element/elevation/proc/restore_surface(list/previous_sources, turf/replacement)
	for(var/obj/source as anything in previous_sources)
		if(!QDELETED(source) && (replacement in source_surfaces[source]) && !(source in replacement.elevation_sources))
			LAZYSET(replacement.elevation_sources, source, previous_sources[source])
	if(!length(replacement.elevation_sources))
		UnregisterSignal(replacement, list(COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON, COMSIG_TURF_CHANGE))
	replacement.refresh_elevation()

/// Applies the turf's elevation to living mobs initialized on it.
/datum/element/elevation/proc/on_initialized_on(turf/surface, atom/movable/entrant)
	SIGNAL_HANDLER
	if(isliving(entrant) && entrant.loc == surface)
		var/mob/living/living = entrant
		living.update_surface_elevation()

/turf
	/// Elevating objects on this tile and their pixel offsets.
	var/list/elevation_sources

/// Highest surface on this turf, optionally excluding an object carried by the caller.
/turf/proc/get_surface_elevation(atom/movable/excluded_source = null)
	var/height = 0
	for(var/obj/source as anything in elevation_sources)
		if(source == excluded_source)
			continue
		height = max(height, elevation_sources[source])
	return height

/turf/proc/refresh_elevation()
	for(var/mob/living/living in src)
		living.update_surface_elevation()
	for(var/obj/vehicle/vehicle in src)
		vehicle.update_surface_elevation()

/atom/movable
	/// Current contribution from the walking surface or buckle support to pixel_z.
	var/surface_elevation = 0

/atom/movable/reset_offsets(anim_time = 2)
	. = ..()
	pixel_z += surface_elevation

/atom/movable/proc/get_buckle_elevation()
	return 0

/obj
	/// Occupant height supplied by an attached elevation element.
	var/elevation_support_height = 0

/obj/get_buckle_elevation()
	return elevation_support_height

/mob/living/get_buckle_elevation()
	return surface_elevation

/obj/vehicle/get_buckle_elevation()
	return surface_elevation + ..()

/obj/vehicle/update_surface_elevation(animate_step = FALSE)
	var/turf/surface = loc
	set_surface_elevation(isturf(surface) ? surface.get_surface_elevation(load) : 0, animate_step)
	if(istype(load, /atom/movable) && load.loc == loc && load.buckled_to != src)
		load.set_surface_elevation(surface_elevation, animate_step)

/atom/movable/proc/update_surface_elevation(animate_step = FALSE)
	var/height = 0
	if(isturf(loc) && buckled_to?.loc == loc && !HAS_TRAIT(src, TRAIT_IGNORE_ELEVATION))
		height = buckled_to.get_buckle_elevation()
	set_surface_elevation(height, animate_step)

/mob/living/update_surface_elevation(animate_step = FALSE)
	if(buckled_to || HAS_TRAIT(src, TRAIT_IGNORE_ELEVATION))
		return ..()
	var/turf/surface = loc
	set_surface_elevation(isturf(surface) ? surface.get_surface_elevation() : 0, animate_step)

/mob/living/proc/on_surface_elevation_state_changed()
	SIGNAL_HANDLER
	update_surface_elevation()

/// Applies or reverts the walking surface's contribution to pixel_z.
/atom/movable/proc/set_surface_elevation(height, animate_step = FALSE)
	if(height == surface_elevation)
		return
	var/height_change = height - surface_elevation
	surface_elevation = height
	if(animate_step)
		animate(src, pixel_z = height_change, time = 0.2 SECONDS, flags = ANIMATION_RELATIVE | ANIMATION_PARALLEL)
	else
		pixel_z += height_change
	if(buckled?.buckled_to == src && buckled.loc == loc)
		buckled.update_surface_elevation(animate_step)
