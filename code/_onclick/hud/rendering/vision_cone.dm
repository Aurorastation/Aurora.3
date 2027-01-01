// Each occupied mob layer has one off-screen pass shared by all mobs on that layer.
// The masked output returns to GAME_PLANE as a world image at the original layer.
// Screen relays cannot be used here: HUD subplanes sort above world objects.
GLOBAL_LIST_INIT(vision_cone_layers, list())
GLOBAL_LIST_INIT(vision_cone_planes, list())

/datum/vision_cone_layer
	var/source_plane
	var/target_layer
	var/users = 0
	/// Passes owned by plane groups, including popup and test groups without clients.
	var/list/atom/movable/screen/plane_master/vision_cone_mobs/passes = list()

/datum/vision_cone_layer/New(new_plane, new_layer)
	..()
	source_plane = new_plane
	target_layer = new_layer

/proc/get_vision_cone_layer(target_layer)
	var/datum/vision_cone_layer/existing = GLOB.vision_cone_layers["[target_layer]"]
	if(existing)
		return existing
	for(var/source_plane in FOV_MOB_PLANE_START to FOV_MOB_PLANE_END)
		if(GLOB.vision_cone_planes["[source_plane]"])
			continue
		var/datum/vision_cone_layer/created = new(source_plane, target_layer)
		GLOB.vision_cone_layers["[target_layer]"] = created
		GLOB.vision_cone_planes["[source_plane]"] = created
		for(var/client/viewer in GLOB.clients)
			viewer.mob?.hud_used?.add_vision_cone_layer(created)
		return created
	CRASH("Ran out of vision-cone planes for mob layer [target_layer].")

/datum/vision_cone_layer/proc/release()
	if(--users)
		return
	for(var/atom/movable/screen/plane_master/vision_cone_mobs/pass as anything in passes.Copy())
		qdel(pass)
	GLOB.vision_cone_layers -= "[target_layer]"
	GLOB.vision_cone_planes -= "[source_plane]"
	qdel(src)

/mob/living
	// Keep body and equipment together when relaying them at the mob's layer.
	appearance_flags = DEFAULT_APPEARANCE_FLAGS | TILE_BOUND | LONG_GLIDE | KEEP_TOGETHER
	var/datum/vision_cone_layer/vision_cone_layer

/// The visible plane, after any off-screen mob pass has been composited.
/atom/proc/get_render_plane()
	return plane

/mob/living/get_render_plane()
	return vision_cone_layer && PLANE_TO_TRUE(plane) == vision_cone_layer.source_plane ? MUTATE_PLANE(GAME_PLANE, src) : plane

/// Disguises must copy the visible plane without borrowing another mob's pass or render target.
/mob/living/proc/copy_visual_appearance(atom/source)
	var/own_render_target = render_target
	var/visible_plane = source.get_render_plane()
	var/true_plane = PLANE_TO_TRUE(visible_plane)
	if(isnull(true_plane))
		true_plane = visible_plane
	appearance = source.appearance
	render_target = own_render_target
	SET_PLANE_IMPLICIT(src, true_plane)
	appearance_flags |= KEEP_TOGETHER
	update_vision_cone_plane()

/// Use this setter for runtime layer changes, including grabs, buckling and hiding.
/atom/proc/set_layer(new_layer)
	layer = new_layer

/mob/living/set_layer(new_layer)
	. = ..()
	update_vision_cone_plane()

/mob/living/proc/update_vision_cone_plane()
	if(QDELETED(src))
		return
	var/true_plane = PLANE_TO_TRUE(plane)
	if(isnull(true_plane))
		true_plane = plane
	if(vision_cone_layer && true_plane == vision_cone_layer.source_plane && layer == vision_cone_layer.target_layer)
		return
	// Explicit non-game planes (e.g. inventory/preview appearances) remain independent.
	var/on_game_plane = true_plane == GAME_PLANE || (vision_cone_layer && true_plane == vision_cone_layer.source_plane)
	if(vision_cone_layer)
		vision_cone_layer.release()
		vision_cone_layer = null
	if(!on_game_plane)
		return
	if(layer < 0)
		SET_PLANE_IMPLICIT(src, GAME_PLANE)
		return
	vision_cone_layer = get_vision_cone_layer(layer)
	vision_cone_layer.users++
	SET_PLANE_IMPLICIT(src, vision_cone_layer.source_plane)

/mob/living/on_changed_z_level(turf/old_turf, turf/new_turf, same_z_layer, notify_contents = TRUE)
	. = ..()
	update_vision_cone_plane()

/atom/movable/screen/plane_master/fov_exemptions
	name = "Vision cone exemptions"
	documentation = "Live silhouettes keep the viewer and grabbed mobs visible through the cone."
	color = list(0,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,0,255, 1,1,1,0)
	plane = FOV_EXEMPT_PLANE
	render_target = FOV_EXEMPT_RENDER_TARGET
	render_relay_planes = list()
	offsetting_flags = BLOCKS_PLANE_OFFSETTING
	multiz_scaled = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/plane_master/field_of_vision_blocker/Initialize(mapload, datum/hud/hud_owner, datum/plane_master_group/home, offset = 0)
	. = ..()
	add_filter("peripheral_vision", 1, alpha_mask_filter(icon = get_vision_cone_peripheral_mask(), flags = MASK_INVERSE))
	add_filter("exempt_mobs", 2, alpha_mask_filter(render_source = FOV_EXEMPT_RENDER_TARGET, flags = MASK_INVERSE))

/atom/movable/screen/plane_master/fov_overlay
	name = "Vision cone terrain shading"
	documentation = "Shades terrain outside the cone without hiding terrain or tinting HUD controls."
	plane = FOV_OVERLAY_PLANE
	render_relay_planes = list(RENDER_PLANE_MASTER)
	offsetting_flags = BLOCKS_PLANE_OFFSETTING | OFFSET_RELAYS_MATCH_HIGHEST
	multiz_scaled = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/plane_master/fov_overlay/Initialize(mapload, datum/hud/hud_owner, datum/plane_master_group/home, offset = 0)
	. = ..()
	add_filter("peripheral_vision", 1, alpha_mask_filter(icon = get_vision_cone_peripheral_mask(), flags = MASK_INVERSE))

/atom/movable/screen/plane_master/vision_cone_mobs
	name = "vision cone mob layer"
	documentation = "Masks one occupied mob layer on one deck and returns it at its original drawing layer."
	render_target = "*fov_mobs"
	appearance_flags = PLANE_MASTER | NO_CLIENT_COLOR
	render_relay_planes = list()
	multiz_scaled = FALSE
	var/datum/vision_cone_layer/layer_group
	var/image/world_relay

/atom/movable/screen/plane_master/vision_cone_mobs/Initialize(mapload, datum/hud/hud_owner, datum/plane_master_group/home, offset = 0, datum/vision_cone_layer/group)
	layer_group = group
	plane = group.source_plane
	. = ..()
	group.passes += src
	render_target = "*fov_mobs_[plane]"
	if(home.map)
		// Popup feeds have their own unmasked rendering context.
		add_relay_to(GET_NEW_PLANE(GAME_PLANE, offset), relay_layer = group.target_layer)
		return
	add_filter("vision_cone", 1, alpha_mask_filter(render_source = FIELD_OF_VISION_BLOCKER_RENDER_TARGET, flags = MASK_INVERSE))
	world_relay = new
	world_relay.plane = GET_NEW_PLANE(GAME_PLANE, offset)
	world_relay.layer = group.target_layer
	world_relay.render_source = render_target
	world_relay.appearance_flags = DEFAULT_APPEARANCE_FLAGS | PASS_MOUSE | KEEP_TOGETHER | RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM

/atom/movable/screen/plane_master/vision_cone_mobs/Destroy()
	var/datum/hud/hud = home?.our_hud
	if(hud?.fov_planes["[plane]"] == src)
		hud.fov_planes -= "[plane]"
	hud?.mymob?.canon_client?.images -= world_relay
	layer_group?.passes -= src
	layer_group = null
	QDEL_NULL(world_relay)
	return ..()

/atom/movable/screen/plane_master/vision_cone_mobs/show_to(mob/mymob)
	. = ..()
	if(. && world_relay && home.our_hud)
		home.our_hud.fov_planes["[plane]"] = src
		home.our_hud.update_vision_cone_relays()
	return .

/atom/movable/screen/plane_master/vision_cone_mobs/hide_from(mob/mymob)
	var/datum/hud/hud = home?.our_hud
	if(hud?.fov_planes["[plane]"] == src)
		hud.fov_planes -= "[plane]"
	mymob?.canon_client?.images -= world_relay
	return ..()

/datum/hud/proc/add_vision_cone_layer(datum/vision_cone_layer/group)
	for(var/key in master_groups)
		var/datum/plane_master_group/masters = master_groups[key]
		masters.add_vision_cone_layer(group, 0, SSmapping.max_plane_offset)
		masters.refresh_hud()
	update_vision_cone_relays()

/datum/plane_master_group/proc/add_vision_cone_layer(datum/vision_cone_layer/group, starting_offset, ending_offset)
	for(var/plane_offset in starting_offset to ending_offset)
		var/source_plane = GET_NEW_PLANE(group.source_plane, plane_offset)
		if(plane_masters["[source_plane]"])
			continue
		var/atom/movable/screen/plane_master/vision_cone_mobs/pass = new(null, null, src, plane_offset, group)
		plane_masters["[source_plane]"] = pass

/// Keep a separate world anchor so leaning, floating and attack animations on the eye
/// cannot displace the entire mob pass. Only the eye and its containers are followed.
/atom/movable/vision_cone_relay_anchor
	name = "vision cone relay anchor"
	anchored = TRUE
	simulated = FALSE
	invisibility = INVISIBILITY_ABSTRACT
	// Images inherit mouse suppression from their anchor, even with PASS_MOUSE.
	mouse_opacity = MOUSE_OPACITY_ICON
	animate_movement = 2

/client/proc/set_view_size(new_view)
	change_view(new_view)

/client/proc/set_view_offset(new_x, new_y)
	pixel_x = new_x
	pixel_y = new_y
	mob?.update_vision_cone()

/datum/hud/proc/update_vision_cone_relays()
	var/client/viewer = mymob?.client
	if(!viewer)
		return
	if(!fov_anchor)
		fov_anchor = new
	var/atom/eye = viewer.eye || mymob
	var/list/eye_containers = list()
	var/atom/container = eye
	var/atom/movable/moving_eye
	while(ismovable(container) && !QDELETED(container))
		eye_containers += container
		moving_eye = container
		container = container.loc
	for(var/atom/old_container as anything in fov_eye_containers)
		if(!(old_container in eye_containers))
			UnregisterSignal(old_container, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	for(var/atom/new_container as anything in eye_containers)
		if(!(new_container in fov_eye_containers))
			RegisterSignal(new_container, COMSIG_MOVABLE_MOVED, PROC_REF(on_vision_cone_eye_moved))
			RegisterSignal(new_container, COMSIG_QDELETING, PROC_REF(on_vision_cone_eye_deleted))
	fov_eye_containers = eye_containers
	fov_anchor.glide_size = viewer.glide_size || moving_eye?.glide_size || 0
	var/turf/eye_turf = get_turf(eye)
	if(fov_anchor.loc != eye_turf)
		if(eye_turf)
			fov_anchor.forceMove(eye_turf)
		else
			fov_anchor.moveToNullspace()
	var/list/view_size = getviewsize(viewer.view)
	var/offset_x = -round((view_size[1] - 1) / 2) * world.icon_size + viewer.pixel_x
	var/offset_y = -round((view_size[2] - 1) / 2) * world.icon_size + viewer.pixel_y
	for(var/key in fov_planes)
		var/atom/movable/screen/plane_master/vision_cone_mobs/pass = fov_planes[key]
		if(QDELETED(pass) || !pass.world_relay || pass.is_outside_bounds)
			viewer.images -= pass?.world_relay
			continue
		pass.world_relay.loc = fov_anchor
		pass.world_relay.pixel_x = offset_x
		pass.world_relay.pixel_y = offset_y
		viewer.screen |= pass
		viewer.images |= pass.world_relay

/datum/hud/proc/on_vision_cone_eye_moved()
	SIGNAL_HANDLER
	update_vision_cone_relays()

/datum/hud/proc/on_vision_cone_eye_deleted(atom/source)
	SIGNAL_HANDLER
	UnregisterSignal(source, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	fov_eye_containers -= source
	if(!QDELETED(mymob) && mymob.client?.eye == source && source != mymob)
		mymob.client.set_eye(mymob, MOB_PERSPECTIVE)

/datum/hud/proc/clear_vision_cone_rendering()
	for(var/atom/container as anything in fov_eye_containers)
		UnregisterSignal(container, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	fov_eye_containers.Cut()
	QDEL_NULL(fov_anchor)
	clear_vision_cone_exemptions()
	for(var/key in fov_planes)
		var/atom/movable/screen/plane_master/vision_cone_mobs/pass = fov_planes[key]
		mymob?.client?.screen -= pass
		mymob?.client?.images -= pass.world_relay

/// Live silhouettes clear the blocker over ourselves and the mobs we are grabbing.
/// Their render targets include equipment and animations; no appearance copies are kept.
/datum/hud/proc/update_vision_cone_exemptions(list/exempt_mobs)
	for(var/mob/living/old_mob as anything in fov_exemptions)
		if(!(old_mob in exempt_mobs))
			remove_vision_cone_exemption(old_mob)
	for(var/mob/living/exempt_mob as anything in exempt_mobs)
		var/image/exemption = fov_exemptions[exempt_mob]
		if(!exemption)
			exemption = image(loc = exempt_mob)
			exemption.plane = FOV_EXEMPT_PLANE
			exemption.appearance_flags = DEFAULT_APPEARANCE_FLAGS | KEEP_APART | RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM
			fov_exemptions[exempt_mob] = exemption
			RegisterSignal(exempt_mob, COMSIG_QDELETING, PROC_REF(remove_vision_cone_exemption))
		if(!exempt_mob.render_target)
			exempt_mob.render_target = REF(exempt_mob)
		exemption.render_source = exempt_mob.render_target
		mymob.client.images |= exemption

/datum/hud/proc/remove_vision_cone_exemption(mob/living/exempt_mob)
	var/image/exemption = fov_exemptions[exempt_mob]
	if(!exemption)
		return
	UnregisterSignal(exempt_mob, COMSIG_QDELETING)
	mymob?.client?.images -= exemption
	fov_exemptions -= exempt_mob
	qdel(exemption)

/datum/hud/proc/clear_vision_cone_exemptions()
	for(var/mob/living/exempt_mob as anything in fov_exemptions)
		remove_vision_cone_exemption(exempt_mob)
