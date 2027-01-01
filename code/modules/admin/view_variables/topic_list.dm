// LISTS - CAN NOT DO VV_DO_TOPIC BECAUSE LISTS AREN'T DATUMS :(
/client/proc/vv_do_list(list/target, datum/owner, variable, list/root, action, index, list/path_indices)
	var/entry
	var/current_value
	var/assoc = FALSE
	var/list/new_value
	var/list/association
	var/new_length
	if(action in list(VV_HK_LIST_EDIT, VV_HK_LIST_CHANGE, VV_HK_LIST_REMOVE))
		if(!index || index != round(index) || index < 1 || index > length(target))
			return
		entry = target[index]
		assoc = !isnull(entry) && IS_VALID_ASSOC_KEY(entry) && !isnull(target[entry])
		current_value = assoc ? target[entry] : entry
		if(action == VV_HK_LIST_REMOVE)
			if(tgui_alert(mob, "Remove item number [index] from the list?", "Confirm", list("Yes", "No")) != "Yes")
				return
		else
			new_value = vv_prompt_value("Item [index]", current_value, action == VV_HK_LIST_EDIT)
			if(!length(new_value))
				return
	else if(action == VV_HK_LIST_ADD)
		new_value = vv_prompt_value("Add list item")
		if(!length(new_value))
			return
		if(!isnull(new_value[1]) && IS_VALID_ASSOC_KEY(new_value[1]))
			var/choice = tgui_alert(mob, "Would you like to associate a value with the list entry?", "Add Item", list("Yes", "No", "Cancel"))
			if(isnull(choice) || choice == "Cancel")
				return
			if(choice == "Yes")
				association = vv_prompt_value("Associated value")
				if(!length(association))
					return
	else if(action == VV_HK_LIST_SET_LENGTH)
		new_length = input(mob, "Enter the new length", "Set Length", length(target)) as null|num
		if(isnull(new_length) || new_length < 0 || new_length != round(new_length) || new_length > max(50000, length(target)))
			return

	if(vv_get_list_var(owner, variable) != root || vv_resolve_list_path(root, path_indices) != target)
		return
	if(action in list(VV_HK_LIST_EDIT, VV_HK_LIST_CHANGE, VV_HK_LIST_REMOVE))
		if(index > length(target) || target[index] != entry || vv_list_entry_value(target, index) != current_value)
			return
	switch(action)
		if(VV_HK_LIST_EDIT, VV_HK_LIST_CHANGE)
			if(assoc)
				target[entry] = new_value[1]
			else
				target[index] = new_value[1]
		if(VV_HK_LIST_REMOVE)
			target.Cut(index, index + 1)
		if(VV_HK_LIST_ADD)
			target.Insert(length(target) + 1, new_value)
			if(association)
				target[new_value[1]] = association[1]
		if(VV_HK_LIST_ERASE_DUPES)
			var/list/seen = list()
			var/position = 1
			while(position <= length(target))
				var/value = target[position]
				if(seen.Find(value))
					target.Cut(position, position + 1)
				else
					seen.Insert(length(seen) + 1, list(value))
					position++
		if(VV_HK_LIST_ERASE_NULLS)
			list_clear_nulls(target)
		if(VV_HK_LIST_SET_LENGTH)
			target.len = new_length
		if(VV_HK_LIST_SHUFFLE)
			for(var/position in 1 to length(target) - 1)
				target.Swap(position, rand(position, length(target)))
		else
			return
	owner.datum_flags |= DF_VAR_EDITED
	vv_log_datum_action(owner, "modified list [variable] ([action]) on")
	return TRUE

/client/proc/vv_get_list_var(datum/owner, variable)
	if((!isdatum(owner) && !isclient(owner)) || QDELETED(owner) || istype(owner, /datum/configuration))
		return
	if(!istext(variable) || (variable in GLOB.vv_var_blacklist) || !(variable in owner.vars) || !owner.can_vv_get(variable))
		return
	if(!check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	if((variable in GLOB.VVlocked) && !check_rights(R_DEBUG|R_DEV, FALSE, mob))
		return
	if(((variable in GLOB.VVckey_edit) || (variable in GLOB.VVicon_edit_lock)) && !check_rights(R_FUN|R_DEBUG|R_DEV, FALSE, mob))
		return
	if(VVdynamic_lock[variable] && !check_rights(VVdynamic_lock[variable], FALSE, mob))
		return
	var/list/list_value = owner.vars[variable]
	if(!vv_is_list(list_value))
		return
	if(variable in view_variables_dont_expand)
		if(IS_NORMAL_LIST(list_value) || !(variable in list("overlays", "underlays", "screen")))
			return
	return list_value

/proc/vv_is_list(value)
	return !isalist(value) && (islist(value) || (!isdatum(value) && hascall(value, "Cut"))) // Some special lists don't count as lists, but can be detected by if they have list procs

/proc/vv_list_needs_owner(list/list_value)
	// This is because some lists either don't count as lists or a locate on their ref will return null
	return !islist(list_value) || locate(REF(list_value)) != list_value

/proc/vv_special_list_link(datum/owner, variable)
	return "byond://?_src_=vars;Vars=[REF(owner)];special_varname=[url_encode(variable)]"

/proc/vv_list_entry_value(list/target, index)
	var/entry = target[index]
	if(IS_NORMAL_LIST(target) && !isnull(entry) && IS_VALID_ASSOC_KEY(entry) && !isnull(target[entry]))
		return target[entry]
	return entry

/proc/vv_resolve_list_path(list/root, list/path_indices)
	var/list/target = root
	for(var/part in path_indices)
		if(!length(part))
			continue
		var/index = text2num(part)
		if(!index || index != round(index) || index < 1 || index > target.len)
			return
		var/nested = vv_list_entry_value(target, index)
		if(!vv_is_list(nested))
			return
		target = nested
	return target

/client/proc/vv_collection_dropdown(target, edit_link, resolvable)
	. = list()
	if(edit_link)
		var/static/list/actions = list(
			"Add Item" = VV_HK_LIST_ADD,
			"Remove Nulls" = VV_HK_LIST_ERASE_NULLS,
			"Remove Dupes" = VV_HK_LIST_ERASE_DUPES,
			"Set len" = VV_HK_LIST_SET_LENGTH,
			"Shuffle" = VV_HK_LIST_SHUFFLE,
		)
		for(var/label in actions)
			. += "<a href='[edit_link];[actions[label]]=TRUE' style='display:none;'>[label]</a>"
	if(resolvable && check_rights(R_ADMIN, FALSE, mob))
		. += "<a href='[VV_HREF_TARGET_INTERNAL(target, VV_HK_EXPOSE)]' style='display:none;'>Show VV To Player</a>"
