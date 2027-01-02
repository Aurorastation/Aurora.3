// Variables to not even show in the list.
// step_* and bound_* are here because they literally break the game and do nothing else.
// parent_type is here because it's pointless to show in VV.
GLOBAL_LIST_INIT(vv_var_blacklist, list("bound_x", "bound_y", "bound_height", "bound_width", "bounds", "parent_type", "step_x", "step_y", "step_size"))

/datum/proc/can_vv_get(var_name)
	return TRUE

/// Called when a var is edited with the new value to change to
/datum/proc/vv_edit_var(var_name, var_value)
	if(var_name == NAMEOF(src, vars))
		return FALSE
	if(!can_vv_get(var_name)) //This if block does not exist in tgstation code
		return FALSE
	vars[var_name] = var_value
	datum_flags |= DF_VAR_EDITED
	return TRUE

/**
 * Gets all the dropdown options in the vv menu.
 * When overriding, make sure to call . = ..() first and appent to the result, that way parent items are always at the top and child items are further down.
 * Add separators by doing VV_DROPDOWN_OPTION("", "---")
 */
/datum/proc/vv_get_dropdown()
	SHOULD_CALL_PARENT(TRUE)

	. = list()
	VV_DROPDOWN_OPTION(VV_HK_CALLPROC, "Call Proc")
	VV_DROPDOWN_OPTION(VV_HK_MARK, "Mark Object")
	VV_DROPDOWN_OPTION(VV_HK_TAG, "Toggle Datum Tag")
	if(length(usr?.client?.holder?.tagged_datums))
		VV_DROPDOWN_OPTION(VV_HK_TAGS, "Open Tagged Datum")
	if(check_rights(R_ADMIN, FALSE))
		VV_DROPDOWN_OPTION(VV_HK_EXPOSE, "Show VV To Player")
	if(check_rights(R_DEBUG, FALSE))
		VV_DROPDOWN_OPTION(VV_HK_DELETE, "Delete")
		VV_DROPDOWN_OPTION(VV_HK_ADDCOMPONENT, "Add Component/Element")
		VV_DROPDOWN_OPTION(VV_HK_REMOVECOMPONENT, "Remove Component/Element")
		VV_DROPDOWN_OPTION(VV_HK_MASS_REMOVECOMPONENT, "Mass Remove Component/Element")
	if(check_rights(R_VAREDIT|R_DEV, FALSE))
		VV_DROPDOWN_OPTION(VV_HK_MODIFY_TRAITS, "Modify Traits")

/datum/proc/vv_do_topic(client/admin, action)
	switch(action)
		if(VV_HK_TAG)
			admin.vv_toggle_tag(src)
		if(VV_HK_TAGS)
			admin.vv_open_tagged_datum()
		if(VV_HK_EXPOSE)
			admin.vv_expose_datum(src)
		if(VV_HK_DELETE)
			admin.vv_admin_delete(src)
		if(VV_HK_ADDCOMPONENT, VV_HK_REMOVECOMPONENT, VV_HK_MASS_REMOVECOMPONENT)
			admin.vv_modify_attachment(src, action)
		if(VV_HK_MODIFY_TRAITS)
			admin.vv_modify_traits(src)
		else
			return FALSE
	return TRUE

/datum/proc/vv_get_header()
	. = list()
	if(("name" in vars) && !isatom(src))
		. += "<b>[vars["name"]]</b><br>"
