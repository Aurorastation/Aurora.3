///Holder for lighting mask, this is done for ensuing correct render as a viscontents
/obj/effect/lighting_mask_holder
	name = ""
	anchored = TRUE
	appearance_flags = NONE	//Removes TILE_BOUND meaning that the lighting mask will be visible even if the source turf is not.
	glide_size = INFINITY //prevent shadow jitter
	///The movable mask this holder is holding in its vis contents
	var/atom/movable/lighting_mask/held_mask

/obj/effect/lighting_mask_holder/proc/assign_mask(atom/movable/lighting_mask/mask)
	vis_contents += mask
	held_mask = mask
	mask.mask_holder = src
	rebind_plane(get_turf(src))

/obj/effect/lighting_mask_holder/Destroy(force)
	vis_contents -= held_mask
	QDEL_NULL(held_mask)
	return ..()

/obj/effect/lighting_mask_holder/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	held_mask?.queue_mask_update()//held mask can be null when it is deleted

/// Both vis-content mask and holder must use the same Plane Cube offset.
/obj/effect/lighting_mask_holder/proc/rebind_plane(turf/source_turf)
	SET_PLANE_EXPLICIT(src, LIGHTING_PLANE, source_turf)
	if(held_mask)
		SET_PLANE_EXPLICIT(held_mask, LIGHTING_PLANE, source_turf)
