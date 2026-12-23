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
	var/datum/weakref/hud_ref = viewers_to_huds[client_ref]
	var/datum/hud/our_hud = hud_ref?.resolve()
	if(our_hud)
		return our_hud.get_plane_group(PLANE_GROUP_POPUP_WINDOW(src))

	var/datum/plane_master_group/popup/pop_planes = new(PLANE_GROUP_POPUP_WINDOW(src), assigned_map)
	viewers_to_huds[client_ref] = WEAKREF(show_to.mob.hud_used)
	pop_planes.attach_to(show_to.mob.hud_used)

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
