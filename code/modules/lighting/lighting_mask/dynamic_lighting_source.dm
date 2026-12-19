/// Canonical hybrid mask producer. Static and overlay lights never enter this path.
/datum/dynamic_light_source
	var/atom/source_atom
	var/atom/contained_atom
	var/turf/source_turf
	var/light_power = 0
	var/light_range = 0
	var/light_color = NONSENSICAL_VALUE
	var/mask_type
	var/obj/effect/lighting_mask_holder/mask_holder
	var/atom/movable/lighting_mask/our_mask
	/// Every ancestor tracks this source so nested container movement refreshes it.
	var/list/atom/tracked_containers

/datum/dynamic_light_source/New(atom/owner, mask_type = /atom/movable/lighting_mask)
	..()
	source_atom = owner
	src.mask_type = mask_type
	source_turf = get_turf(owner)
	mask_holder = new(source_turf)
	our_mask = new mask_type
	our_mask.attached_atom = owner
	mask_holder.assign_mask(our_mask)
	set_light(owner.light_range, owner.light_power, owner.light_color)
	update_position()

/datum/dynamic_light_source/Destroy(force)
	untrack_containers()
	QDEL_NULL(mask_holder)
	our_mask = null
	if(source_atom?.light == src)
		source_atom.light = null
	source_atom = null
	source_turf = null
	return ..()

/datum/dynamic_light_source/proc/untrack_containers()
	if(contained_atom)
		UnregisterSignal(contained_atom, COMSIG_ATOM_DIR_CHANGE)
	for(var/atom/container as anything in tracked_containers)
		LAZYREMOVE(container.hybrid_light_sources, src)
	tracked_containers = null
	contained_atom = null

/datum/dynamic_light_source/proc/find_containing_atom()
	untrack_containers()
	var/atom/container = source_atom
	while(container)
		LAZYADD(tracked_containers, container)
		LAZYOR(container.hybrid_light_sources, src)
		contained_atom = container
		if(!ismovable(container) || !ismovable(container.loc))
			break
		container = container.loc
	if(contained_atom)
		RegisterSignal(contained_atom, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_holder_turn))
		our_mask.rotate_mask_on_holder_turn(contained_atom.dir)

/datum/dynamic_light_source/proc/on_holder_turn(atom/source, old_direction, new_direction)
	SIGNAL_HANDLER
	our_mask.rotate_mask_on_holder_turn(new_direction)
	our_mask.set_radius(light_range)

/datum/dynamic_light_source/proc/set_light(l_range, l_power, l_color = NONSENSICAL_VALUE)
	if(l_range != light_range)
		light_range = l_range
		our_mask.set_radius(l_range)
	if(l_power != light_power)
		light_power = l_power
		our_mask.set_intensity(l_power)
	if(l_color != NONSENSICAL_VALUE && l_color != light_color)
		light_color = l_color
		our_mask.set_color(l_color)

/datum/dynamic_light_source/proc/update_position()
	source_turf = get_turf(source_atom)
	find_containing_atom()
	if(source_turf)
		mask_holder.forceMove(source_turf)
	else
		mask_holder.moveToNullspace()
	mask_holder.rebind_plane(source_turf)
	our_mask.queue_mask_update()
