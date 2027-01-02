
/client/proc/view_var_Topic(href, href_list, hsrc)
	//This should all be moved over to datum/admins/Topic() or something ~Carn
	if( (usr.client != src) || !src.holder )
		return
	if(href_list["Vars"])
		var/vars_target = locate(href_list["Vars"])
		if(href_list["special_varname"]) // Some special vars can't be located even if you have their ref, you have to use this instead
			view_extended_list(vars_target, href_list["special_varname"], null, href_list, by_owner = TRUE)
			return
		debug_variables_open(vars_target, collection_page = text2num(href_list["page"]))
	var/target = GET_VV_TARGET
	if(href_list[VV_HK_EXPOSE] && (islist(target) || isalist(target)))
		vv_expose_datum(target)
		return
	if(vv_dispatch_datum_topic(target, href_list))
		return
	if(href_list[VV_HK_DEBUG_APPEARANCE])
		vv_debug_appearance(target)
		return

	if(GET_VV_VAR_TARGET && (href_list[VV_HK_BASIC_EDIT] || href_list[VV_HK_BASIC_CHANGE] || href_list[VV_HK_BASIC_MASSEDIT]))
		if(!vv_edit_datum_variable(target, href_list))
			return

	else if(GET_VV_VAR_TARGET && href_list[VV_HK_VIEW_LIST])
		if(!check_rights(R_VAREDIT|R_DEV))	return

		var/datum/list_owner = locate(href_list["original_datum"])
		view_extended_list(list_owner, GET_VV_VAR_TARGET, target, href_list)

	else if(href_list[VV_HK_MARK])
		if(!vv_mark_datum(href_list))
			return

	else if(href_list[VV_HK_ROTATE])
		if(!vv_rotate_atom(href_list))
			return

	else if(href_list[VV_HK_MAKE_MONKEY] || href_list[VV_HK_MAKE_ROBOT] || href_list[VV_HK_MAKE_SLIME] || href_list[VV_HK_MAKE_AI])
		if(!vv_change_human_type(href, href_list))
			return

	else if(href_list[VV_HK_ADD_LANGUAGE] || href_list[VV_HK_REMOVE_LANGUAGE] || href_list[VV_HK_ADD_VERB] || href_list[VV_HK_REMOVE_VERB])
		if(!vv_modify_mob_languages_and_verbs(href_list))
			return

	else if(href_list[VV_HK_ADD_ORGAN] || href_list[VV_HK_REMOVE_ORGAN])
		if(!vv_modify_organs(href_list))
			return

	else if(href_list[VV_HK_ADJUST_DAMAGE])
		if(!vv_adjust_mob_damage(href_list))
			return

	else if(href_list[VV_HK_CALLPROC])
		if(isdatum(target) || istype(target, /client)) // can call on clients too, not just datums
			callproc_targetpicked(1, target)

	if(href_list["datumrefresh"])
		var/datum/DAT = locate(href_list["datumrefresh"])
		if(istype(DAT, /datum) || istype(DAT, /client) || islist(DAT) || isalist(DAT))
			debug_variables_open(DAT)

	return
