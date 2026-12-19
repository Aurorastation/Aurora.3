// Adapted from Polaris's AI Build Mode.
// https://github.com/PolarisSS13/Polaris/blob/6cd19fe0dec6b5f18b6b18c3eb36af7bf3359f25/code/modules/admin/verbs/buildmode.dm

/datum/build_mode/ai_control
	name = "AI Control"
	icon_state = "buildmode10"
	mode_icon = 'icons/misc/buildmode.dmi'
	/// Maps selected mobs' weak references to their private selection and status images.
	var/list/selected_mobs = list()
	var/client/selection_client
	/// The four private HUD edges of the current selection preview.
	var/list/image/drag_preview_edges
	var/client/drag_preview_client
	var/turf/drag_preview_start
	var/turf/drag_preview_end

/datum/build_mode/ai_control/Destroy()
	Deactivate()
	return ..()

/datum/build_mode/ai_control/Deactivate()
	clear_drag_preview()
	for(var/datum/weakref/selection as anything in selected_mobs)
		selection_client?.images -= selected_mobs[selection]
	selected_mobs.Cut()
	selection_client = null
	STOP_PROCESSING(SSprocessing, src)

/datum/build_mode/ai_control/process()
	if(selection_client != user?.client || host?.current_build_mode != src || !can_control_mob_ai(user))
		Deactivate()
		return PROCESS_KILL
	for(var/datum/weakref/selection as anything in selected_mobs.Copy())
		var/mob/living/unit = selection.resolve()
		if(QDELETED(unit) || unit.stat == DEAD || !unit.has_AI())
			remove_selection(selection)
			continue
		var/list/markers = selected_mobs[selection]
		update_status_markers(unit.ai_holder, markers[2], markers[3])

/datum/build_mode/ai_control/proc/add_selection(mob/living/unit, datum/weakref/selection)
	selection_client = user.client
	var/image/selection_marker = create_marker(unit, "ai_sel")
	var/image/status_marker = create_marker(unit, "ai_0")
	var/image/stance_marker = create_marker(unit, "ais_0")
	update_status_markers(unit.ai_holder, status_marker, stance_marker)
	var/list/markers = list(selection_marker, status_marker, stance_marker)
	selected_mobs[selection] = markers
	selection_client.images += markers
	START_PROCESSING(SSprocessing, src)

/datum/build_mode/ai_control/proc/remove_selection(datum/weakref/selection)
	selection_client?.images -= selected_mobs[selection]
	selected_mobs -= selection
	if(!length(selected_mobs))
		Deactivate()

/datum/build_mode/ai_control/proc/create_marker(atom/target, state)
	var/image/marker = image(mode_icon, target, state, HUD_BASE_LAYER)
	marker.plane = HUD_PLANE
	marker.appearance_flags = KEEP_APART|NO_CLIENT_COLOR|RESET_ALPHA|RESET_COLOR|RESET_TRANSFORM
	return marker

/datum/build_mode/ai_control/proc/update_status_markers(datum/ai_holder/ai, image/status_marker, image/stance_marker)
	if(ai.stance == AI_STANCE_SLEEP)
		status_marker.icon_state = "ai_1"
	else
		status_marker.icon_state = ai.busy ? "ai_2" : "ai_0"
	stance_marker.icon_state = "ais_[ai.stance]"

/datum/build_mode/ai_control/Help()
	to_chat(user, SPAN_NOTICE("Left-click a mob to toggle its selection. Left-click elsewhere to clear the group."))
	to_chat(user, SPAN_NOTICE("Drag a box to replace the selection. Shift + drag adds mobs to the selection."))
	to_chat(user, SPAN_NOTICE("Middle-click a selected AI mob to edit the group, or an unselected AI mob to edit it individually."))
	to_chat(user, SPAN_NOTICE("Alt + left-click an AI mob to toggle hostility. Shift + left-click pauses or resumes its AI and resets its orders."))
	to_chat(user, SPAN_NOTICE("Ctrl + left-click an AI mob to copy its faction. Ctrl + right-click a living mob to paste it."))
	to_chat(user, SPAN_NOTICE("Right-click a turf to move, or a living mob to follow or attack based on hostility and faction."))
	to_chat(user, SPAN_NOTICE("Shift + right-click a mob to follow it regardless of faction, or a turf to prioritize moving or place paused mobs there."))
	to_chat(user, SPAN_NOTICE("Force Attack: Alt + right-click a mob, object, or turf to order an attack."))

/datum/build_mode/ai_control/proc/update_drag_preview(atom/drag_start_atom, atom/drag_end_atom, list/parameters)
	var/turf/start = get_turf(drag_start_atom)
	var/turf/end = get_turf(drag_end_atom)
	if(usr != user || !can_control_mob_ai(user) || parameters["right"] || parameters["middle"] || !start || !end || start == end || start.z != end.z)
		clear_drag_preview()
		return
	if(drag_preview_client == user.client && drag_preview_start == start && drag_preview_end == end)
		return
	if(drag_preview_client != user.client)
		clear_drag_preview()
	drag_preview_start = start
	drag_preview_end = end

	var/turf/corner = locate(min(start.x, end.x), min(start.y, end.y), start.z)
	var/width = (abs(start.x - end.x) + 1) * ICON_SIZE_X
	var/height = (abs(start.y - end.y) + 1) * ICON_SIZE_Y
	var/edge_width = 2
	if(!drag_preview_edges)
		drag_preview_edges = list()
		for(var/edge_index in 1 to 4)
			var/image/edge = image('icons/turf/areas.dmi', corner, "white", HUD_ABOVE_ITEM_LAYER)
			edge.plane = HUD_PLANE
			edge.color = "#78e4ff"
			edge.appearance_flags = KEEP_APART|NO_CLIENT_COLOR|RESET_ALPHA|RESET_COLOR|RESET_TRANSFORM
			drag_preview_edges += edge
		drag_preview_client = user.client
		drag_preview_client.images += drag_preview_edges

	position_drag_edge(drag_preview_edges[1], corner, width, edge_width, 0, 0)
	position_drag_edge(drag_preview_edges[2], corner, width, edge_width, 0, height - edge_width)
	position_drag_edge(drag_preview_edges[3], corner, edge_width, height, 0, 0)
	position_drag_edge(drag_preview_edges[4], corner, edge_width, height, width - edge_width, 0)

/datum/build_mode/ai_control/proc/position_drag_edge(image/edge, turf/corner, width, height, offset_x, offset_y)
	var/matrix/edge_scale = matrix()
	edge_scale.Scale(width / ICON_SIZE_X, height / ICON_SIZE_Y)
	edge.transform = edge_scale
	edge.loc = corner
	edge.pixel_x = offset_x + (width - ICON_SIZE_X) / 2
	edge.pixel_y = offset_y + (height - ICON_SIZE_Y) / 2

/datum/build_mode/ai_control/proc/clear_drag_preview()
	drag_preview_client?.images -= drag_preview_edges
	drag_preview_edges = null
	drag_preview_client = null
	drag_preview_start = null
	drag_preview_end = null

/datum/build_mode/ai_control/proc/select_drag_box(atom/drag_start_atom, atom/drag_end_atom, list/parameters)
	clear_drag_preview()
	if(usr != user || !can_control_mob_ai(user) || parameters["right"] || parameters["middle"])
		return FALSE
	var/turf/start = get_turf(drag_start_atom)
	var/turf/end = get_turf(drag_end_atom)
	if(!start || !end || start == end || start.z != end.z)
		return FALSE

	if(!parameters["shift"])
		Deactivate()
	var/min_x = min(start.x, end.x)
	var/max_x = max(start.x, end.x)
	var/min_y = min(start.y, end.y)
	var/max_y = max(start.y, end.y)
	for(var/mob/living/unit in GLOB.living_mob_list)
		if(unit.z != start.z || unit.x < min_x || unit.x > max_x || unit.y < min_y || unit.y > max_y)
			continue
		if(QDELETED(unit) || unit.stat == DEAD || !isturf(unit.loc) || !unit.has_AI())
			continue
		var/datum/weakref/selection = WEAKREF(unit)
		if(!(selection in selected_mobs))
			add_selection(unit, selection)
	to_chat(user, SPAN_NOTICE("Selected [length(selected_mobs)] AI mobs."))
	return TRUE

/datum/build_mode/ai_control/OnClick(atom/clicked, list/parameters)
	if(usr != user || !can_control_mob_ai(user) || QDELETED(clicked))
		return
	var/mob/living/clicked_mob = astype(clicked)
	if(parameters["middle"])
		if(clicked_mob?.has_AI() && clicked_mob.stat != DEAD)
			var/datum/weakref/clicked_ref = WEAKREF(clicked_mob)
			var/list/panel_selection = (clicked_ref in selected_mobs) ? selected_mobs : list(clicked_ref)
			var/datum/tgui_module/mob_ai_control/panel = new(user.client, panel_selection)
			panel.ui_interact(user)
		return
	if(parameters["left"])
		var/action
		if(parameters["ctrl"])
			action = "copy_faction"
		else if(parameters["shift"])
			action = "toggle_pause"
		else if(parameters["alt"])
			action = "toggle_hostility"
		if(action)
			apply_mob_ai_setting(user, clicked_mob, action)
			return
		if(!clicked_mob)
			Deactivate()
			to_chat(user, SPAN_NOTICE("Cleared AI selection."))
			return
		if(!clicked_mob.has_AI() || clicked_mob.stat == DEAD)
			return
		var/datum/weakref/selection = WEAKREF(clicked_mob)
		if(selection in selected_mobs)
			remove_selection(selection)
			to_chat(user, SPAN_NOTICE("Deselected [clicked_mob]."))
		else
			add_selection(clicked_mob, selection)
			to_chat(user, SPAN_NOTICE("Selected [clicked_mob]."))
		return
	if(!parameters["right"])
		return
	if(parameters["ctrl"])
		apply_mob_ai_setting(user, clicked_mob, "paste_faction")
		return
	if(!parameters["alt"] && istype(clicked, /obj/structure/lattice/catwalk/indoor/grate))
		clicked = get_turf(clicked)
		if(!clicked)
			return
	var/accepted = 0
	for(var/datum/weakref/selection as anything in selected_mobs.Copy())
		var/mob/living/unit = selection.resolve()
		if(QDELETED(unit) || !unit.has_AI() || unit.stat == DEAD)
			remove_selection(selection)
			continue
		if(issue_order(unit, clicked, parameters))
			accepted++
	if(accepted && user.client)
		var/order_icon = isturf(clicked) && !parameters["alt"] ? "ai_turforder" : "ai_targetorder"
		flick_overlay_global(create_marker(clicked, order_icon), list(user.client), 0.8 SECONDS)
	to_chat(user, SPAN_NOTICE("[accepted] of [length(selected_mobs)] selected mobs accepted the order."))

/datum/build_mode/ai_control/proc/issue_order(mob/living/unit, atom/clicked, list/parameters)
	var/datum/ai_holder/ai = unit.ai_holder
	if(unit == clicked)
		return FALSE
	if(parameters["alt"])
		if(!ai.force_attack(clicked))
			return FALSE
		Log("Ordered [log_info_line(unit)] to attack [log_info_line(clicked)].")
		return TRUE
	if(isturf(clicked))
		if(ai.stance == AI_STANCE_SLEEP)
			if(!parameters["shift"] || !unit.forceMove(clicked))
				return FALSE
			ai.home_turf = clicked
			Log("Placed paused mob [log_info_line(unit)] at [log_info_line(clicked)].")
			return TRUE
		if(unit.z != clicked.z)
			return FALSE
		ai.forget_everything()
		if(!ai.give_destination(clicked, 0, !!parameters["shift"]))
			return FALSE
		ai.home_turf = clicked
		Log("Ordered [log_info_line(unit)] to move to [log_info_line(clicked)].")
		return TRUE
	if(!isliving(clicked) || ai.admin_paused || unit.z != clicked.z)
		return FALSE
	if(!parameters["shift"] && ai.hostile && !unit.AIIsAlly(clicked))
		if(!ai.can_attack(clicked, FALSE))
			return FALSE
		ai.forget_everything()
		if(!ai.give_target(clicked))
			return FALSE
		Log("Ordered [log_info_line(unit)] to attack [log_info_line(clicked)].")
		return TRUE
	ai.forget_everything()
	if(!ai.set_follow(clicked))
		return FALSE
	Log("Ordered [log_info_line(unit)] to follow [log_info_line(clicked)].")
	return TRUE

/proc/can_control_mob_ai(mob/user)
	return user?.client && (isstoryteller(user) || check_rights(R_ADMIN|R_SPAWN, FALSE, user))

/client/proc/open_mob_ai_panel()
	set name = "Open Mob AI panel"
	set category = "Special Verbs"

	var/mob/user = mob
	if(usr != user || !can_control_mob_ai(user))
		return
	var/datum/click_handler/build_mode/build_handler = astype(user.GetClickHandler())
	var/datum/build_mode/ai_control/ai_mode = astype(build_handler?.current_build_mode)
	var/list/selection = list()
	for(var/datum/weakref/mob_ref as anything in ai_mode?.selected_mobs)
		var/mob/living/unit = mob_ref.resolve()
		if(!QDELETED(unit) && unit.stat != DEAD && unit.has_AI())
			selection += mob_ref

	if(!length(selection))
		var/list/mob/living/choices = list()
		for(var/mob/living/unit in GLOB.living_mob_list)
			if(!QDELETED(unit) && unit.stat != DEAD && unit.has_AI())
				choices += unit
		if(!length(choices))
			to_chat(user, SPAN_NOTICE("There are no AI-controlled mobs to edit."))
			return
		var/mob/living/unit = tgui_input_list(user, "Select an AI-controlled mob.", "Mob AI", choices)
		if(mob != user || !can_control_mob_ai(user) || QDELETED(unit) || unit.stat == DEAD || !unit.has_AI())
			return
		selection += WEAKREF(unit)

	var/datum/tgui_module/mob_ai_control/panel = new(src, selection)
	panel.ui_interact(user)

/client
	/// Faction copied from the Mob AI panel, available only to this client.
	var/copied_mob_ai_faction

/datum/tgui_module/mob_ai_control
	var/client/owner
	/// Snapshot of the selection when this panel opened.
	var/list/datum/weakref/mob_refs = list()

/datum/tgui_module/mob_ai_control/New(client/owner, list/selection)
	..()
	src.owner = owner
	for(var/datum/weakref/mob_ref as anything in selection)
		mob_refs += mob_ref

/datum/tgui_module/mob_ai_control/Destroy()
	owner = null
	mob_refs = null
	return ..()

/datum/tgui_module/mob_ai_control/ui_state(mob/user)
	return GLOB.always_state

/datum/tgui_module/mob_ai_control/proc/get_editable_mobs(mob/user)
	if(!user?.client || user.client != owner || !can_control_mob_ai(user))
		return null
	var/list/mob/living/editable_mobs = list()
	for(var/datum/weakref/mob_ref as anything in mob_refs)
		var/mob/living/unit = mob_ref.resolve()
		if(!QDELETED(unit) && unit.stat != DEAD && unit.has_AI())
			editable_mobs += unit
	return editable_mobs

/datum/tgui_module/mob_ai_control/ui_status(mob/user, datum/ui_state/state)
	if(!length(get_editable_mobs(user)))
		return UI_CLOSE
	return ..()

/datum/tgui_module/mob_ai_control/ui_interact(mob/user, datum/tgui/ui)
	if(!length(get_editable_mobs(user)))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MobAiControl", "Mob AI", 440, 310)
		ui.open()

/datum/tgui_module/mob_ai_control/ui_close(mob/user)
	. = ..()
	qdel(src)

/datum/tgui_module/mob_ai_control/ui_data(mob/user)
	var/list/mob/living/editable_mobs = get_editable_mobs(user)
	if(!length(editable_mobs))
		return list()
	var/mob/living/unit = editable_mobs[1]
	var/datum/ai_holder/ai = unit.ai_holder
	var/paused_count = 0
	var/hostile_count = 0
	var/mixed_faction = FALSE
	for(var/mob/living/member as anything in editable_mobs)
		if(member.ai_holder.admin_paused)
			paused_count++
		if(member.ai_holder.hostile)
			hostile_count++
		if(member.faction != unit.faction)
			mixed_faction = TRUE
	var/static/list/stance_labels = list("Asleep", "Idle", "Warning", "Approaching", "Fighting", "Searching", "Repositioning", "Moving", "Following", "Fleeing", "Disabled", "Special")
	return list(
		"name" = unit.name,
		"count" = length(editable_mobs),
		"paused_count" = paused_count,
		"hostile_count" = hostile_count,
		"faction" = mixed_faction ? null : unit.faction,
		"mixed_faction" = mixed_faction,
		"copied_faction" = owner.copied_mob_ai_faction,
		"stance" = stance_labels[ai.stance + 1],
		"target" = ai.target?.name,
		"destination" = ai.destination ? "[ai.destination.x], [ai.destination.y], [ai.destination.z]" : null,
	)

/datum/tgui_module/mob_ai_control/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/list/mob/living/editable_mobs = get_editable_mobs(ui.user)
	if(!length(editable_mobs))
		return
	if(action == "copy_faction")
		var/mob/living/first = editable_mobs[1]
		for(var/mob/living/member as anything in editable_mobs)
			if(member.faction != first.faction)
				return FALSE
		return apply_mob_ai_setting(ui.user, first, action)
	if(!(action in list("pause", "resume", "enable_hostility", "disable_hostility", "set_faction", "paste_faction")))
		return FALSE
	var/changed = 0
	var/group_edit = length(editable_mobs) > 1
	for(var/mob/living/unit as anything in editable_mobs)
		if(apply_mob_ai_setting(ui.user, unit, action, params ? params["faction"] : null, !group_edit))
			changed++
	if(group_edit && changed)
		to_chat(ui.user, SPAN_NOTICE("Updated [changed] of [length(editable_mobs)] AI mobs."))
	return changed > 0

/// Shared storyteller settings actions for the panel and Build Mode shortcuts.
/proc/apply_mob_ai_setting(mob/user, mob/living/unit, action, new_faction, show_feedback = TRUE)
	if(!can_control_mob_ai(user) || QDELETED(unit))
		return FALSE
	if(action != "paste_faction" && (unit.stat == DEAD || !unit.has_AI()))
		return FALSE
	var/client/owner = user.client
	var/datum/ai_holder/ai = unit.ai_holder
	var/change
	switch(action)
		if("toggle_pause", "pause", "resume")
			var/should_pause = action == "toggle_pause" ? !ai.admin_paused : action == "pause"
			if(ai.admin_paused == should_pause)
				return FALSE
			ai.admin_paused = should_pause
			if(ai.admin_paused)
				ai.go_sleep()
				GLOB.move_manager.stop_looping(unit)
			else
				if(!ai.go_wake())
					ai.admin_paused = TRUE
					if(show_feedback)
						to_chat(user, SPAN_WARNING("\The [unit]'s AI cannot resume while it is incapacitated."))
					return FALSE
			change = ai.admin_paused ? "paused AI" : "unpaused AI"
		if("toggle_hostility", "enable_hostility", "disable_hostility")
			var/should_be_hostile = action == "toggle_hostility" ? !ai.hostile : action == "enable_hostility"
			if(ai.hostile == should_be_hostile)
				return FALSE
			ai.hostile = should_be_hostile
			var/mob/living/simple_animal/hostile/icarus_drone/drone = astype(unit)
			if(drone)
				drone.hostile_drone = ai.hostile
			change = ai.hostile ? "enabled hostility" : "disabled hostility"
		if("copy_faction")
			owner.copied_mob_ai_faction = unit.faction
			to_chat(user, SPAN_NOTICE("Copied faction '[unit.faction]'."))
			return TRUE
		if("set_faction", "paste_faction")
			var/faction = action == "paste_faction" ? owner.copied_mob_ai_faction : new_faction
			if(action == "paste_faction" && !istext(faction) && show_feedback)
				to_chat(user, SPAN_WARNING("Ctrl + left-click an AI mob to copy a faction first."))
				return FALSE
			if(!istext(faction) || faction == unit.faction)
				return
			var/static/regex/faction_format = regex(@"^[a-zA-Z0-9 _.'-]{1,64}$")
			if(action == "set_faction" && (length_char(faction) > 64 || !faction_format.Find(faction)))
				return
			change = "changed faction from '[unit.faction]' to '[faction]'"
			unit.faction = faction
		else
			return
	log_admin("MOB AI - [key_name(user)] - [change] for [log_info_line(unit)].")
	if(show_feedback)
		to_chat(user, SPAN_NOTICE("Mob AI: [change] for [unit]."))
	return TRUE
