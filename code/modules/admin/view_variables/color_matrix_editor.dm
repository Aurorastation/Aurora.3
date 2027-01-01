/datum/color_matrix_editor
	var/client/owner
	var/datum/weakref/target
	var/atom/movable/screen/map_view/proxy_view
	var/list/current_color

/datum/color_matrix_editor/New(client/user, atom/target_atom, initial_color)
	owner = user
	target = WEAKREF(target_atom)
	current_color = color_to_full_rgba_matrix(initial_color)

	var/mutable_appearance/view = image('icons/testing/colortest.dmi', "colors")
	if(!(target_atom.appearance_flags & PLANE_MASTER))
		view = image(target_atom)

	proxy_view = new
	proxy_view.generate_view("color_matrix_proxy_[REF(src)]_view")
	proxy_view.appearance = view
	proxy_view.plane = GAME_PLANE
	proxy_view.set_position(1, 1)
	update_preview()

/datum/color_matrix_editor/Destroy()
	QDEL_NULL(proxy_view)
	return ..()

/datum/color_matrix_editor/ui_state(mob/user)
	return GLOB.staff_state

/datum/color_matrix_editor/ui_status(mob/user, datum/ui_state/state)
	if(!user?.client || user.client != owner || !target?.resolve() || !check_rights(R_VAREDIT|R_DEV, FALSE, user))
		return UI_CLOSE
	return ..()

/datum/color_matrix_editor/ui_static_data(mob/user)
	return list("mapRef" = proxy_view.assigned_map)

/datum/color_matrix_editor/ui_data(mob/user)
	return list("currentColor" = current_color)

/datum/color_matrix_editor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ColorMatrixEditor")
		if(!ui.open())
			qdel(ui)
			qdel(src)
			return
		proxy_view.display_to(user, ui.window)

/datum/color_matrix_editor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(ui.user, state) != UI_INTERACTIVE)
		return
	switch(action)
		if("transition_color")
			var/list/new_color = params["color"]
			if(!islist(new_color) || length(new_color) != 20)
				return FALSE
			for(var/index in 1 to 20)
				if(!isnum(new_color[index]))
					return FALSE
			current_color = new_color
			update_preview()
			return TRUE
		if("confirm")
			if(on_confirm())
				SStgui.close_uis(src)
				return TRUE
	return FALSE

/datum/color_matrix_editor/ui_close(mob/user)
	. = ..()
	qdel(src)

/datum/color_matrix_editor/proc/update_preview()
	animate(proxy_view, time = 4, color = current_color)

/datum/color_matrix_editor/proc/on_confirm()
	var/atom/target_atom = target.resolve()
	return target_atom?.vv_edit_var("color", current_color)

/client/proc/open_color_matrix_editor(atom/target_atom)
	if(!istype(target_atom) || QDELETED(target_atom) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	var/datum/color_matrix_editor/editor = new(src, target_atom, target_atom.color)
	editor.ui_interact(mob)

/datum/color_matrix_editor/filter
	var/datum/filter_editor/filter_editor
	var/list/selected_filter
	var/field_name

/datum/color_matrix_editor/filter/New(client/user, datum/filter_editor/editor, list/filter_entry, matrix_field)
	filter_editor = editor
	selected_filter = filter_entry
	field_name = matrix_field
	var/list/type_info = GLOB.master_filter_info[filter_entry["type"]]
	var/list/defaults = type_info["defaults"]
	var/color = isnull(filter_entry[field_name]) ? defaults[field_name] : filter_entry[field_name]
	return ..(user, editor.target, color)

/datum/color_matrix_editor/filter/ui_status(mob/user, datum/ui_state/state)
	. = ..()
	if(. == UI_CLOSE)
		return
	var/atom/target_atom = target.resolve()
	if(target_atom.get_filter_data(selected_filter["name"], FALSE) != selected_filter || filter_editor.has_unmanaged_filters(target_atom))
		return UI_CLOSE

/datum/color_matrix_editor/filter/update_preview()
	var/list/preview_data = selected_filter.Copy()
	preview_data[field_name] = current_color
	proxy_view.filters = list(convert_list_to_filter(preview_data))

/datum/color_matrix_editor/filter/on_confirm()
	var/atom/target_atom = target.resolve()
	var/list/changes = list()
	changes[field_name] = current_color
	if(!target_atom?.modify_filter(selected_filter["name"], changes))
		return FALSE
	SStgui.update_uis(filter_editor)
	return TRUE
