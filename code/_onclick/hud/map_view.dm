/**
 * A screen object, which acts as a container for turfs and other things
 * you want to show on the map, which you usually attach to "vis_contents".
 * Additionally manages the plane masters required to display said container contents.
 */
INITIALIZE_IMMEDIATE(/atom/movable/screen/map_view)
/atom/movable/screen/map_view
	name = "screen"
	// Map view has to be on the lowest plane to enable proper lighting.
	layer = GAME_PLANE
	plane = GAME_PLANE
	del_on_map_removal = FALSE

	// Weakrefs of all our client viewers -> a weakref to the HUD datum they last used.
	var/list/datum/weakref/viewers_to_huds = list()
	// TGUI windows whose map controls are not visible yet. These need explicit signal cleanup if we delete first.
	var/list/datum/tgui_window/pending_windows = list()

/atom/movable/screen/map_view/Destroy()
	for(var/datum/tgui_window/window as anything in pending_windows.Copy())
		if(QDELETED(window))
			continue
		UnregisterSignal(window, COMSIG_TGUI_WINDOW_VISIBLE)
	pending_windows = null

	for(var/datum/weakref/client_ref as anything in viewers_to_huds.Copy())
		hide_from_client(client_ref.resolve())
	viewers_to_huds = null

	return ..()

/atom/movable/screen/map_view/proc/generate_view(map_key)
	// Map keys have to start and end with an A-Z character,
	// and definitely not with a square bracket or number.
	assigned_map = map_key
	set_position(1, 1)

/**
 * Generates and displays the map view to a client.
 *
 * If you need the view in TGUI, pass the tgui window so display waits until
 * the BYOND map control is visible.
 */
/atom/movable/screen/map_view/proc/display_to(mob/show_to, datum/tgui_window/window)
	if(window && !window.visible)
		pending_windows |= window
		RegisterSignal(window, COMSIG_TGUI_WINDOW_VISIBLE, PROC_REF(display_on_ui_visible))
	else
		display_to_client(show_to?.client)

/atom/movable/screen/map_view/proc/display_on_ui_visible(datum/tgui_window/window, client/show_to)
	SIGNAL_HANDLER
	display_to_client(show_to)
	pending_windows -= window
	UnregisterSignal(window, COMSIG_TGUI_WINDOW_VISIBLE)

/atom/movable/screen/map_view/proc/display_to_client(client/show_to)
	if(!show_to?.mob?.hud_used)
		return

	show_to.register_map_obj(src)
	// Plane masters on the main screen do not apply to popup map controls.
	// Allocate a popup group lazily so blending, render targets, and relays are local to this submap.
	var/datum/weakref/client_ref = WEAKREF(show_to)
	var/datum/hud/our_hud = show_to.mob.hud_used
	var/datum/weakref/hud_ref = WEAKREF(our_hud)
	var/group_key = PLANE_GROUP_POPUP_WINDOW(src)
	var/datum/plane_master_group/popup/pop_planes = our_hud.get_plane_group(group_key)
	// Reconnecting replaces the client, but the mob can retain its HUD and popup.
	if(viewers_to_huds[client_ref] != hud_ref)
		for(var/datum/weakref/old_client_ref as anything in viewers_to_huds.Copy())
			if(viewers_to_huds[old_client_ref] == hud_ref)
				viewers_to_huds -= old_client_ref
		viewers_to_huds[client_ref] = hud_ref
	if(pop_planes)
		return pop_planes

	pop_planes = new(group_key, assigned_map)
	pop_planes.attach_to(our_hud)

	return pop_planes

/atom/movable/screen/map_view/proc/hide_from(mob/hide_from)
	hide_from_client(hide_from?.canon_client)

/atom/movable/screen/map_view/proc/hide_from_client(client/hide_from)
	if(!hide_from)
		return

	hide_from.clear_map(assigned_map)

	var/datum/weakref/client_ref = WEAKREF(hide_from)
	var/datum/weakref/hud_ref = viewers_to_huds[client_ref]
	viewers_to_huds -= client_ref

	var/datum/hud/clear_from = hud_ref?.resolve()
	if(!clear_from)
		return

	var/datum/plane_master_group/popup/pop_planes = clear_from.get_plane_group(PLANE_GROUP_POPUP_WINDOW(src))
	qdel(pop_planes)

/atom/movable/screen/map_view/camera
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/mob/viewer
	/// Network selected by this viewer, retained when the feed is stopped.
	var/network
	var/obj/structure/machinery/camera/camera
	var/mob/living/tracked_mob
	var/atom/movable/screen/background/background
	var/list/atom/movable/screen/fullscreen/lighting_backdrop/backdrops

/atom/movable/screen/map_view/camera/Destroy()
	set_camera(null)
	viewer = null
	QDEL_NULL(background)
	QDEL_LIST(backdrops)
	return ..()

/atom/movable/screen/map_view/camera/proc/set_camera(obj/structure/machinery/camera/selected)
	if(camera == selected)
		return
	if(camera)
		LAZYREMOVE(camera.active_feeds, src)
	camera = selected
	if(camera)
		LAZYADD(camera.active_feeds, src)
		if(!assigned_map)
			var/static/next_id = 0
			generate_view("camera[++next_id]map")
	else
		hide_from_client(viewer?.client)
		vis_contents.Cut()
	update_tracking()

/// A carried camera may change hands without changing the selected camera.
/atom/movable/screen/map_view/camera/proc/update_tracking()
	var/mob/living/carrier = isliving(camera?.loc) ? camera.loc : null
	if(tracked_mob == carrier)
		return
	tracked_mob?.tracking_cancelled()
	tracked_mob = carrier
	tracked_mob?.tracking_initiated()

/atom/movable/screen/map_view/camera/generate_view(map_key)
	. = ..()
	background = new
	background.assigned_map = assigned_map
	background.del_on_map_removal = FALSE
	backdrops = list(
		new /atom/movable/screen/fullscreen/lighting_backdrop/lit_secondary,
		new /atom/movable/screen/fullscreen/lighting_backdrop/backplane,
	)
	for(var/atom/movable/screen/fullscreen/lighting_backdrop/backdrop as anything in backdrops)
		backdrop.assigned_map = assigned_map
		backdrop.del_on_map_removal = FALSE

/// Only send remote turfs once the native control exists. Turf contents then update live.
/atom/movable/screen/map_view/camera/proc/refresh(datum/tgui/ui)
	var/client/client = viewer.client
	var/datum/weakref/hud_ref = viewers_to_huds[WEAKREF(client)]
	var/mounted = ui.window?.visible && (assigned_map in ui.open_byondui_elements)
	if(hud_ref && (!mounted || hud_ref.resolve() != viewer.hud_used))
		hide_from_client(client)
	if(!mounted || !viewer.hud_used)
		return

	update_tracking()
	var/turf/origin = get_turf(camera)
	var/list/visible_turfs = list()
	var/min_x = origin.x
	var/min_y = origin.y
	for(var/turf/visible in camera.can_see())
		visible_turfs += visible
		min_x = min(min_x, visible.x)
		min_y = min(min_y, visible.y)
	if(!(vis_contents ~= visible_turfs))
		vis_contents = visible_turfs

	// BYOND anchors a turf group at its lower left. Keep the camera centered near walls.
	var/radius = camera.view_range
	set_position(1 + radius + min_x - origin.x, 1 + radius + min_y - origin.y)
	background.fill_rect(1, 1, 2 * radius + 1, 2 * radius + 1)
	client.register_map_obj(background)
	for(var/atom/movable/screen/fullscreen/lighting_backdrop/backdrop as anything in backdrops)
		if(backdrop.view != radius)
			backdrop.update_for_view(radius)
			backdrop.screen_loc = "[assigned_map]:[backdrop.screen_loc]"
		SET_PLANE(backdrop, LIGHTING_PLANE, origin)
		client.register_map_obj(backdrop)

	// Register before the plane group attaches so it can enable the space mask.
	// The map owns this skybox and clears it with the rest of the feed.
	if(SSparallax.initialized)
		var/atom/movable/screen/parallax_home/skybox = locate() in client.screen_maps[assigned_map]
		if(!skybox)
			skybox = new
			skybox.assigned_map = assigned_map
			skybox.screen_loc = "[assigned_map]:[skybox.screen_loc]"
		if(skybox.sync_map_view(origin, radius, !(client.prefs?.toggles_secondary & PARALLAX_IS_STATIC)))
			client.register_map_obj(skybox)

	var/datum/plane_master_group/popup/group = display_to_client(client)
	var/offset = GET_TURF_PLANE_OFFSET(origin)
	if(group.view_offset != offset)
		group.view_offset = offset
		group.build_planes_offset(viewer.hud_used, offset)

/// Live three-by-three communicator feed, using the same popup rendering as camera monitoring.
/atom/movable/screen/map_view/communicator
	// Only the camera's contents should draw at the southwest anchor.
	icon = null
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/atom/movable/screen/background/background
	var/list/atom/movable/screen/fullscreen/lighting_backdrop/backdrops
	/// Private to this feed. World images don't reliably render in popup maps.
	var/atom/movable/screen/text/speech
	/// Last tile actually shown, not the intermediate tile of a diagonal move.
	var/turf/camera_origin
	/// Rebase the turf block only after the camera has settled.
	var/glide_timer
	/// A visual child, not a screen anchor: its pixel offsets move the turfs.
	var/atom/movable/screen/scene

/atom/movable/screen/map_view/communicator/Initialize(mapload)
	. = ..()
	var/static/next_id = 0
	generate_view("communicator[++next_id]map")
	background = new
	background.assigned_map = assigned_map
	background.del_on_map_removal = FALSE
	background.fill_rect(1, 1, 3, 3)
	backdrops = list(
		new /atom/movable/screen/fullscreen/lighting_backdrop/lit_secondary,
		new /atom/movable/screen/fullscreen/lighting_backdrop/backplane,
	)
	for(var/atom/movable/screen/fullscreen/lighting_backdrop/backdrop as anything in backdrops)
		backdrop.assigned_map = assigned_map
		backdrop.del_on_map_removal = FALSE

/atom/movable/screen/map_view/communicator/Destroy()
	clear_speech()
	if(glide_timer)
		deltimer(glide_timer)
	vis_contents.Cut()
	QDEL_NULL(scene)
	. = ..()
	QDEL_NULL(speech)
	QDEL_NULL(background)
	QDEL_LIST(backdrops)

/// Keep the text inside the three-tile viewport even when the map origin shifts.
/atom/movable/screen/map_view/communicator/proc/show_speech(client/viewer, message, speech_color)
	clear_speech()
	if(!speech)
		speech = new
		speech.assigned_map = assigned_map
		speech.del_on_map_removal = FALSE
		speech.maptext_width = 3 * ICON_SIZE_X
		speech.set_position(1, 3)
	var/text = generate_text_image(message)
	var/height
	WXH_TO_HEIGHT(viewer.MeasureText(text, null, speech.maptext_width), height)
	if(QDELETED(src) || !viewer)
		return
	speech.color = speech_color
	speech.maptext = text
	speech.maptext_height = clamp(height, ICON_SIZE_Y, 2 * ICON_SIZE_Y)
	speech.maptext_y = ICON_SIZE_Y - speech.maptext_height
	viewer.register_map_obj(speech)
	langchat_timer = addtimer(CALLBACK(src, PROC_REF(clear_speech)), 4 SECONDS, TIMER_STOPPABLE)

/atom/movable/screen/map_view/communicator/proc/clear_speech()
	if(langchat_timer)
		deltimer(langchat_timer)
		langchat_timer = null
	if(speech)
		speech.maptext = null

/atom/movable/screen/map_view/communicator/proc/refresh(datum/tgui/ui, turf/origin, subject_glide = 0)
	var/client/viewing_client = ui.user.client
	var/datum/weakref/hud_ref = viewers_to_huds[WEAKREF(viewing_client)]
	var/mounted = ui.window?.visible && (assigned_map in ui.open_byondui_elements)
	if(hud_ref && (!mounted || hud_ref.resolve() != ui.user.hud_used))
		hide_from_client(viewing_client)
	if(!mounted || !ui.user.hud_used)
		camera_origin = null
		if(glide_timer)
			deltimer(glide_timer)
			glide_timer = null
		if(scene)
			animate(scene)
		if(langchat_timer)
			clear_speech()
		return

	// Map controls have independent stylesheets. Match the main map's runetext
	// when this feed mounts, including after a reconnect or HUD change.
	if(hud_ref?.resolve() != ui.user.hud_used)
		winset(viewing_client, assigned_map, "style=\"[MAP_STYLESHEET]\"")

	update_scene(origin, subject_glide)
	viewing_client.register_map_obj(background)
	for(var/atom/movable/screen/fullscreen/lighting_backdrop/backdrop as anything in backdrops)
		if(backdrop.view != 1)
			backdrop.update_for_view(1)
			backdrop.screen_loc = "[assigned_map]:[backdrop.screen_loc]"
		SET_PLANE(backdrop, LIGHTING_PLANE, origin)
		viewing_client.register_map_obj(backdrop)

	if(SSparallax.initialized)
		var/atom/movable/screen/parallax_home/skybox = locate() in viewing_client.screen_maps[assigned_map]
		if(!skybox)
			skybox = new
			skybox.assigned_map = assigned_map
			skybox.screen_loc = "[assigned_map]:[skybox.screen_loc]"
		if(skybox.sync_map_view(origin, 1, !(viewing_client.prefs?.toggles_secondary & PARALLAX_IS_STATIC)))
			viewing_client.register_map_obj(skybox)

	var/datum/plane_master_group/popup/group = display_to_client(viewing_client)
	if(!group)
		return
	var/offset = GET_TURF_PLANE_OFFSET(origin)
	if(group.view_offset != offset)
		group.view_offset = offset
		group.build_planes_offset(ui.user.hud_used, offset)

/// BYOND places the southwest-most turf at the screen anchor. Keep the old
/// and new views together until the pan completes, without widening sight.
/atom/movable/screen/map_view/communicator/proc/update_scene(turf/origin, subject_glide = 0)
	if(!scene)
		scene = new
		scene.icon = null
		scene.plane = GAME_PLANE
		scene.layer = GAME_PLANE
		scene.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		vis_contents = list(scene)
		set_position(1, 1)
		camera_origin = null
		animate(src)
	if(camera_origin == origin && glide_timer)
		return
	var/list/visible_turfs = list()
	for(var/turf/visible in get_hear(1, origin))
		visible_turfs += visible
	var/turf/previous_turf = camera_origin
	var/duration
	if(camera_origin != origin)
		if(glide_timer)
			deltimer(glide_timer)
			glide_timer = null
		if(previous_turf && previous_turf.z == origin.z && get_dist(previous_turf, origin) == 1 && subject_glide > 0)
			// The client interpolates between server ticks.
			duration = ICON_SIZE_ALL / subject_glide * world.tick_lag
			for(var/turf/previous in scene.vis_contents)
				if(get_dist(previous, camera_origin) <= 1)
					visible_turfs |= previous
		camera_origin = origin
	// Removing the trailing edge changes the southwest anchor even if the
	// carrier is stationary. Compute both translations against the same anchor.
	var/min_x = origin.x
	var/min_y = origin.y
	for(var/turf/visible as anything in visible_turfs)
		min_x = min(min_x, visible.x)
		min_y = min(min_y, visible.y)
	// A pickup can change a stack without changing the visible turfs.
	update_item_stacks(visible_turfs, min_x, min_y, MUTATE_PLANE(GAME_PLANE, origin))
	if(scene.vis_contents ~= visible_turfs)
		if(previous_turf == origin)
			return
	else
		scene.vis_contents = visible_turfs
	var/end_x = (1 + min_x - origin.x) * ICON_SIZE_X
	var/end_y = (1 + min_y - origin.y) * ICON_SIZE_Y
	// Replace any preceding pan. A transform lets the client interpolate
	// fractional positions instead of rounding two independent pixel offsets.
	animate(scene)
	if(duration)
		var/start_x = (1 + min_x - previous_turf.x) * ICON_SIZE_X
		var/start_y = (1 + min_y - previous_turf.y) * ICON_SIZE_Y
		scene.transform = TRANSLATE_MATRIX(start_x, start_y)
		animate(scene, transform = TRANSLATE_MATRIX(end_x, end_y), time = duration, easing = LINEAR_EASING)
		// A client can still be drawing the last frames when the server timer
		// fires. Let the next step replace this cleanup during continuous motion.
		glide_timer = addtimer(CALLBACK(src, PROC_REF(finish_glide)), duration + 2 * world.tick_lag, TIMER_STOPPABLE)
	else
		scene.transform = TRANSLATE_MATRIX(end_x, end_y)

#define VIDEO_STACK_LIMIT 8

/// Turf vis_contents draw tied items first-on-top. Restore the upper items in
/// world order on the same moving scene, leaving turf and mob glides native.
/atom/movable/screen/map_view/communicator/proc/update_item_stacks(list/visible_turfs, min_x, min_y, item_plane)
	var/list/corrections = list()
	var/list/stack = list()
	for(var/turf/visible as anything in visible_turfs)
		if(visible.vis_flags & VIS_HIDE)
			continue
		stack.Cut()
		// Walk from the top and stop after finding one item beneath the
		// correction limit. The native turf already draws the bottom item.
		for(var/index in length(visible.contents) to 1 step -1)
			var/obj/item/item = visible.contents[index]
			if(!istype(item))
				continue
			if(item.layer != OBJ_LAYER || item.plane != item_plane || item.invisibility || (item.vis_flags & VIS_HIDE))
				continue
			if(item.throwing || item.alpha != 255 || item.render_target || item.render_source || (item.appearance_flags & RESET_TRANSFORM))
				continue
			if(item.last_move && item.glide_size > 0 && world.time < item.l_move_time + ICON_SIZE_ALL / item.glide_size * world.tick_lag)
				continue
			stack += item
			if(length(stack) > VIDEO_STACK_LIMIT)
				break
		for(var/index in 1 to length(stack) - 1)
			var/obj/item/item = stack[index]
			var/mutable_appearance/copy = new(item.appearance)
			copy.pixel_x += (visible.x - min_x) * ICON_SIZE_X
			copy.pixel_y += (visible.y - min_y) * ICON_SIZE_Y
			copy.layer = ABOVE_OBJ_LAYER - (ABOVE_OBJ_LAYER - OBJ_LAYER) * index / (VIDEO_STACK_LIMIT + 1)
			corrections += copy.appearance
	if(!(scene.overlays ~= corrections))
		scene.overlays = corrections

#undef VIDEO_STACK_LIMIT

/atom/movable/screen/map_view/communicator/proc/finish_glide()
	glide_timer = null
	if(camera_origin)
		update_scene(camera_origin)
