/client/proc/open_filter_editor(atom/in_atom)
	if(!istype(in_atom) || QDELETED(in_atom) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	var/datum/filter_editor/editor = new(in_atom)
	editor.ui_interact(mob)

/datum/filter_editor
	var/atom/target

/datum/filter_editor/New(atom/target)
	src.target = target

/datum/filter_editor/ui_state(mob/user)
	return GLOB.staff_state

/datum/filter_editor/ui_status(mob/user, datum/ui_state/state)
	if(QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, user))
		return UI_CLOSE
	return ..()

/datum/filter_editor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Filterrific")
		ui.open()

/datum/filter_editor/ui_static_data(mob/user)
	return list("filter_info" = GLOB.master_filter_info)

/datum/filter_editor/ui_data(mob/user)
	var/list/target_filter_data = list()
	for(var/list/filter_info as anything in target.filter_data)
		var/list/entry = filter_info.Copy()
		if(istype(entry["transform"], /matrix))
			var/matrix/filter_transform = entry["transform"]
			entry["transform"] = list("a" = filter_transform.a, "b" = filter_transform.b, "c" = filter_transform.c, "d" = filter_transform.d, "e" = filter_transform.e, "f" = filter_transform.f)
		if(entry["icon"])
			entry["icon"] = "[entry["icon"]]"
		target_filter_data += list(entry)
	return list(
		"target_name" = target.name,
		"target_filter_data" = target_filter_data,
		"has_unmanaged_filters" = has_unmanaged_filters(target),
		"can_mass_apply" = check_rights(R_FUN, FALSE, user),
	)

/datum/filter_editor/proc/has_unmanaged_filters(atom/filter_target)
	if(length(filter_target.filters) != length(filter_target.filter_data))
		return TRUE
	for(var/list/filter_info as anything in filter_target.filter_data)
		if(!filter_target.get_filter(filter_info["name"]))
			return TRUE
	return FALSE

/datum/filter_editor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(usr, state) != UI_INTERACTIVE || has_unmanaged_filters(target))
		return

	var/name = params["name"]
	var/list/filter_info = istext(name) ? target.get_filter_data(name, FALSE) : null
	if(action == "add_filter")
		var/filter_type = params["type"]
		if(!istext(name) || !length(name) || !isnum(params["priority"]) || !istext(filter_type) || !(filter_type in GLOB.master_filter_info))
			return FALSE
		while(target.get_filter_data(name, FALSE))
			name = "[name]-dupe"
		target.add_filter(name, params["priority"], list("type" = filter_type))
		return TRUE
	if(action == "mass_apply")
		if(!check_rights(R_FUN) || !length(target.filter_data))
			return FALSE
		var/path = params["path"]
		if(!istext(path))
			return FALSE
		var/filter_path = text2path(path)
		if(!ispath(filter_path, /atom))
			return FALSE
		var/count = 0
		for(var/atom/recipient as anything in world)
			if(recipient == target || !istype(recipient, filter_path) || QDELETED(recipient) || has_unmanaged_filters(recipient))
				continue
			recipient.filter_data = deep_copy_list(target.filter_data)
			recipient.update_filters()
			count++
		var/message = "[key_name(usr)] applied filters from [target] to [count] instances of [filter_path]."
		message_admins(message)
		log_admin(message)
		return TRUE
	if(!filter_info)
		return FALSE

	var/list/type_info = GLOB.master_filter_info[filter_info["type"]]
	var/list/defaults = type_info?["defaults"]
	switch(action)
		if("edit_color_matrix")
			var/field = type_info?["color_matrix_field"]
			if(!field || params["field_name"] != field)
				return FALSE
			var/datum/color_matrix_editor/filter/editor = new(ui.user.client, src, filter_info, field)
			editor.ui_interact(ui.user)
		if("remove_filter")
			target.remove_filter(name)
		if("rename_filter")
			var/new_name = params["new_name"]
			if(!istext(new_name) || !length(new_name) || target.get_filter_data(new_name, FALSE))
				return FALSE
			target.remove_filter(name, update = FALSE)
			target.add_filter(new_name, filter_info["priority"], filter_info)
		if("change_priority")
			if(!isnum(params["new_priority"]))
				return FALSE
			target.change_filter_priority(name, params["new_priority"])
		if("transition_filter_value", "modify_filter_value")
			var/list/new_data = params["new_data"]
			if(!islist(new_data) || !defaults)
				return FALSE
			for(var/key in new_data)
				if(!(key in defaults) || key == "icon" || key == "transform")
					return FALSE
			if(action == "transition_filter_value")
				target.transition_filter(name, new_data, 4)
			else
				target.modify_filter(name, new_data)
		if("modify_color_value", "modify_icon_value")
			var/field = action == "modify_color_value" ? params["field_name"] : "icon"
			if(!defaults || !(field in list("color", "threshold", "icon")) || !(field in defaults))
				return FALSE
			var/new_value
			if(action == "modify_color_value")
				new_value = input(usr, "Pick new filter color", "Filterrific Colors!") as color|null
			else
				new_value = input(usr, "Pick icon:", "Icon") as null|icon
			if(!new_value || QDELETED(ui) || ui.closing || ui_status(usr, state) != UI_INTERACTIVE || target.get_filter_data(name, FALSE) != filter_info || has_unmanaged_filters(target))
				return FALSE
			var/list/new_data = list()
			new_data[field] = new_value
			target.modify_filter(name, new_data)
		if("modify_transform_value")
			var/transform_key = params["transform_key"]
			var/transform_value = params["transform_value"]
			if(filter_info["type"] != "layer" || !(transform_key in list("a", "b", "c", "d", "e", "f")) || !isnum(transform_value))
				return FALSE
			var/matrix/new_transform = filter_info["transform"] ? matrix(filter_info["transform"]) : matrix()
			new_transform.vars[transform_key] = transform_value
			target.modify_filter(name, list("transform" = new_transform))
		else
			return FALSE
	return TRUE
