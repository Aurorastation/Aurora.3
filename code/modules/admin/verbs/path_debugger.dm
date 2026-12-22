GLOBAL_DATUM_INIT(pathfind_dude, /obj/pathfind_guy, new())

/obj/pathfind_guy

/datum/admins/var/datum/pathfind_debug/path_debug

/client/proc/test_pathfinding()
	set name = "Toggle Pathfind Testing"
	set category = "Debug"

	if(!check_rights(R_DEBUG))
		return
	var/action = holder.path_debug ? "disabled" : "enabled"
	log_admin("[key_name(src)] [action] their pathfinding debug tools")
	if(!holder.path_debug)
		holder.path_debug = new(holder)
	else
		QDEL_NULL(holder.path_debug)

/// Enables testing/visualization of pathfinding work
/datum/pathfind_debug
	var/datum/admins/owner
	var/datum/path_debug_action/jps/jps_debug
	var/datum/path_debug_action/sssp/sssp_debug
	var/mob/tracked_mob

/datum/pathfind_debug/New(datum/admins/owner)
	src.owner = owner
	hook_client()

/datum/pathfind_debug/Destroy()
	if(tracked_mob)
		UnregisterSignal(tracked_mob, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_LOGIN))
	tracked_mob = null
	QDEL_NULL(jps_debug)
	QDEL_NULL(sssp_debug)
	owner = null
	return ..()

/datum/pathfind_debug/proc/hook_client()
	var/mob/user = owner.owner?.mob
	if(!user)
		return
	if(user == tracked_mob && jps_debug && sssp_debug)
		if(isliving(user))
			user.update_action_buttons()
		else
			owner.owner.screen |= list(jps_debug.button, sssp_debug.button)
		return
	if(tracked_mob)
		UnregisterSignal(tracked_mob, list(COMSIG_MOB_LOGOUT, COMSIG_MOB_LOGIN))
	tracked_mob = user
	QDEL_NULL(jps_debug)
	QDEL_NULL(sssp_debug)
	jps_debug = new
	jps_debug.Grant(owner.owner.mob)
	sssp_debug = new
	sssp_debug.Grant(owner.owner.mob)
	RegisterSignal(user, COMSIG_MOB_LOGOUT, PROC_REF(on_logout))

/datum/pathfind_debug/proc/on_logout(mob/logging_out)
	SIGNAL_HANDLER
	UnregisterSignal(logging_out, COMSIG_MOB_LOGOUT)
	QDEL_NULL(jps_debug)
	QDEL_NULL(sssp_debug)
	var/mob/new_mob = owner.owner?.mob
	tracked_mob = new_mob || logging_out
	RegisterSignal(tracked_mob, COMSIG_MOB_LOGIN, PROC_REF(on_login))

/datum/pathfind_debug/proc/on_login(mob/logging_in)
	SIGNAL_HANDLER
	UnregisterSignal(logging_in, COMSIG_MOB_LOGIN)
	hook_client()

/datum/pathfind_debug/proc/toggle(datum/path_debug_action/selected)
	if(selected.configuring || !(owner?.owner?.holder?.rights & R_DEBUG))
		return
	if(selected.active)
		selected.Deactivate()
		return
	selected.configuring = TRUE
	selected.Activate()
	if(!QDELETED(selected))
		selected.configuring = FALSE

/// The Pathfinder exclusion argument accepts a single turf, not a turf type.
/proc/resolve_path_debug_blacklist(text_blacklist)
	var/turf_type = text2path(text_blacklist)
	if(ispath(turf_type, /turf))
		var/turf/excluded = locate(turf_type)
		return excluded

/// Layer for pathfinding arrows
#define PATH_ARROW_DEBUG_LAYER 7
/// Layer for pathfinding overlays
#define PATH_DEBUG_LAYER 8

/datum/path_debug_action
	parent_type = /datum/action
	background_icon = 'icons/hud/action_buttons/actions.dmi'
	var/client/viewer
	var/mob/registered_mob
	var/button_screen_loc
	var/configuring = FALSE
	var/request_id = 0
	var/list/image/display_images = list()

/datum/path_debug_action/Grant(mob/user)
	viewer = user?.client
	if(!viewer)
		return
	if(isliving(user))
		return ..(user)

	// Ghosts have no action list, so attach the same action button directly to their HUD.
	button = new()
	button.owner = src
	button.name = UpdateName()
	button.screen_loc = button_screen_loc
	button.mouse_opacity = MOUSE_OPACITY_OPAQUE
	button.update_icon()
	viewer.screen += button

/datum/path_debug_action/Trigger()
	if(viewer && usr?.client == viewer && (viewer.holder?.rights & R_DEBUG))
		INVOKE_ASYNC(viewer.holder.path_debug, TYPE_PROC_REF(/datum/pathfind_debug, toggle), src)

/datum/path_debug_action/IsAvailable()
	return !!(viewer?.holder?.rights & R_DEBUG)

/datum/path_debug_action/Destroy()
	if(registered_mob)
		UnregisterSignal(registered_mob, COMSIG_MOB_CLICKON)
	registered_mob = null
	clear_visuals()
	viewer?.screen -= button
	QDEL_NULL(button)
	viewer = null
	return ..()

/datum/path_debug_action/Activate()
	registered_mob = viewer.mob
	RegisterSignal(registered_mob, COMSIG_MOB_CLICKON, PROC_REF(clicked_somethin))
	active = TRUE
	if(button)
		button.alpha = 255

/datum/path_debug_action/Deactivate()
	if(registered_mob)
		UnregisterSignal(registered_mob, COMSIG_MOB_CLICKON)
	registered_mob = null
	request_id++
	clear_visuals()
	active = FALSE
	if(button)
		button.alpha = 160

/datum/path_debug_action/proc/clicked_somethin(datum/source, atom/clicked, list/modifiers)
	SIGNAL_HANDLER
	if(!(viewer?.holder?.rights & R_DEBUG))
		return NONE
	if(LAZYACCESS(modifiers, RIGHT_CLICK))
		return NONE

	var/turf/clunked = get_turf(clicked)
	if(!clunked)
		return NONE

	if(LAZYACCESS(modifiers, SHIFT_CLICK))
		right_clicked(clunked)
	else
		left_clicked(clunked)

	update_visuals()
	if(path_ready())
		pathfind()

/datum/path_debug_action/proc/left_clicked(turf/clicked_on)
	return

/datum/path_debug_action/proc/right_clicked(turf/clicked_on)
	return

/datum/path_debug_action/proc/update_visuals()
	clear_visuals()
	build_visuals()
	viewer?.images += display_images

/datum/path_debug_action/proc/clear_visuals()
	viewer?.images -= display_images
	display_images = list()

/datum/path_debug_action/proc/build_visuals()
	return

/datum/path_debug_action/proc/path_ready()
	return FALSE

/datum/path_debug_action/proc/pathfind()
	request_id++
	INVOKE_ASYNC(src, PROC_REF(run_the_path), GLOB.pathfind_dude, request_id)
	GLOB.pathfind_dude.moveToNullspace()

/datum/path_debug_action/proc/run_the_path(atom/movable/middle_man, id)
	return

/datum/path_debug_action/proc/render_path(list/turf/draw_list)
	if(!length(draw_list))
		return list()

	var/list/image/turf_images = list()
	// Render everything but the first and last
	for(var/i in 1 to (length(draw_list) - 1))
		var/turf/problem_child = draw_list[i]
		var/turf/next = draw_list[i + 1]
		turf_images += render_turf(problem_child, get_dir(problem_child, next))

	return turf_images

/datum/path_debug_action/proc/render_turf(turf/draw, direction)
	var/image/arrow = image('icons/turf/path_debug.dmi', draw, "arrow", PATH_ARROW_DEBUG_LAYER, direction)
	arrow.plane = HUD_PLANE
	return arrow

/datum/path_debug_action/jps
	name = "JPS Test"
	button_icon = 'icons/turf/path_debug.dmi'
	button_icon_state = "jps"
	button_screen_loc = "WEST,NORTH-2"

	// Mirror vars for jps calls
	var/turf/source_turf
	var/turf/target_turf
	var/max_distance
	var/min_distance
	var/allowed_on_space
	var/turf/blacklisted_turf
	var/diagonal_handling
	/// List of turfs we are showing to our owner currently
	var/list/turf/display_turfs

/datum/path_debug_action/jps/Activate()
	var/mob/user = viewer.mob
	max_distance = tgui_input_number(viewer.mob, "How far should we be allowed to try and path", "Max Distance", min_value = 1, default = 30)
	if(isnull(max_distance) || QDELETED(src) || viewer?.mob != user)
		return
	min_distance = tgui_input_number(viewer.mob, "How close should we try and get to the target before stopping", "Min Distance", min_value = 0, default = 0)
	if(isnull(min_distance) || QDELETED(src) || viewer?.mob != user)
		return
	allowed_on_space = tgui_alert(viewer.mob, "Are we allowed to path over space?", "Space Pathing", buttons = list("Yes", "No")) == "Yes"
	if(QDELETED(src) || viewer?.mob != user)
		return
	var/text_blacklist = tgui_input_text(viewer.mob, "Enter any turf path you want to blacklist (You get one)", "Turf Blacklist")
	if(QDELETED(src) || !viewer || viewer.mob != user)
		return
	blacklisted_turf = resolve_path_debug_blacklist(text_blacklist)
	diagonal_handling = DIAGONAL_DO_NOTHING
	switch(tgui_input_list(viewer.mob, "Pick how you want to handle diagonal moves", "Diagonal Moves", list("Leave Them Be", "Drop All", "Drop Odd Ones")))
		if("Leave Them Be")
			diagonal_handling = DIAGONAL_DO_NOTHING
		if("Drop All")
			diagonal_handling = DIAGONAL_REMOVE_ALL
		if("Drop Odd Ones")
			diagonal_handling = DIAGONAL_REMOVE_CLUNKY
	if(!QDELETED(src) && viewer?.mob == user)
		return ..()

/datum/path_debug_action/jps/Deactivate()
	source_turf = null
	target_turf = null
	display_turfs = list()
	return ..()

/datum/path_debug_action/jps/left_clicked(turf/clicked_on)
	source_turf = clicked_on
	display_turfs = list()

/datum/path_debug_action/jps/right_clicked(turf/clicked_on)
	target_turf = clicked_on
	display_turfs = list()

/datum/path_debug_action/jps/build_visuals()
	. = ..()
	if(source_turf)
		var/image/start = image('icons/turf/path_debug.dmi', source_turf, "start", PATH_DEBUG_LAYER)
		start.plane = HUD_PLANE
		display_images += start
	if(target_turf)
		var/image/end = image('icons/turf/path_debug.dmi', target_turf, "end", PATH_DEBUG_LAYER)
		end.plane = HUD_PLANE
		display_images += end

	display_images += render_path(display_turfs)

/datum/path_debug_action/jps/path_ready()
	return (source_turf && target_turf)

/datum/path_debug_action/jps/run_the_path(atom/movable/middle_man, id)
	middle_man.forceMove(source_turf)
	var/list/turf/result = get_path_to(middle_man, target_turf, max_distance, min_distance, list(), !allowed_on_space, blacklisted_turf, skip_first = FALSE, diagonal_handling = diagonal_handling)
	if(!QDELETED(src) && active && id == request_id)
		display_turfs = result
		update_visuals()

/datum/path_debug_action/sssp
	name = "Pathmap Test"
	button_icon = 'icons/turf/path_debug.dmi'
	button_icon_state = "sssp"
	button_screen_loc = "WEST+1,NORTH-2"

	// Mirror vars for sssp calls
	var/turf/source_turf
	var/max_distance
	var/allowed_on_space
	var/turf/blacklisted_turf
	// Turf to display the path to (optional)
	var/turf/target_turf
	/// List of turfs we are showing to our owner currently
	var/datum/path_map/shown_map
	var/turf/pending_source

/datum/path_debug_action/sssp/Activate()
	var/mob/user = viewer.mob
	max_distance = tgui_input_number(viewer.mob, "How far should we be allowed to try and path", "Max Distance", min_value = 1, default = 30)
	if(isnull(max_distance) || QDELETED(src) || viewer?.mob != user)
		return
	allowed_on_space = tgui_alert(viewer.mob, "Are we allowed to path over space?", "Space Pathing", buttons = list("Yes", "No")) == "Yes"
	if(QDELETED(src) || viewer?.mob != user)
		return
	var/text_blacklist = tgui_input_text(viewer.mob, "Enter any turf path you want to blacklist (You get one)", "Turf Blacklist")
	if(QDELETED(src) || !viewer || viewer.mob != user)
		return
	blacklisted_turf = resolve_path_debug_blacklist(text_blacklist)
	return ..()

/datum/path_debug_action/sssp/Deactivate()
	source_turf = null
	target_turf = null
	shown_map = null
	pending_source = null
	return ..()

/datum/path_debug_action/sssp/left_clicked(turf/clicked_on)
	source_turf = clicked_on
	shown_map = null
	pending_source = null

/datum/path_debug_action/sssp/right_clicked(turf/clicked_on)
	if(clicked_on == target_turf)
		target_turf = null
		return
	target_turf = clicked_on

/datum/path_debug_action/sssp/build_visuals()
	. = ..()
	if(source_turf)
		var/image/start = image('icons/turf/path_debug.dmi', source_turf, "start", PATH_DEBUG_LAYER)
		start.plane = HUD_PLANE
		display_images += start

	if(target_turf)
		var/image/end = image('icons/turf/path_debug.dmi', target_turf, "end", PATH_DEBUG_LAYER)
		end.plane = HUD_PLANE
		display_images += end
		if(shown_map)
			display_images += render_path(shown_map.get_path_to(target_turf))
	else
		if(!shown_map)
			return
		var/list/turf/next_closest = shown_map.next_closest
		var/turf/start = shown_map?.start
		for(var/turf/next_dude as anything in next_closest)
			if(next_dude == start)
				continue
			display_images += render_turf(next_dude, get_dir(next_dude, next_closest[next_dude]))

/datum/path_debug_action/sssp/path_ready()
	return (source_turf && source_turf != shown_map?.start && source_turf != pending_source)

/datum/path_debug_action/sssp/run_the_path(atom/movable/middle_man, id)
	pending_source = source_turf
	middle_man.forceMove(source_turf)
	var/datum/path_map/result = get_sssp(middle_man, max_distance, list(), !allowed_on_space, blacklisted_turf)
	if(!QDELETED(src) && active && id == request_id)
		pending_source = null
		shown_map = result
		update_visuals()

#undef PATH_DEBUG_LAYER
#undef PATH_ARROW_DEBUG_LAYER
