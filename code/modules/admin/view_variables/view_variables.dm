#define ICON_STATE_CHECKED 1 /// this dmi is checked. We don't check this one anymore.
#define ICON_STATE_NULL 2 /// this dmi has null-named icon_state, allowing it to show a sprite on vv editor.

// Acceptable 'in world', as VV would be incredibly hampered otherwise
/client/proc/debug_variables(datum/D in world)
	set category = "Debug"
	set name = "View Variables"
	debug_variables_open(D)

/client/proc/debug_variables_open(datum/thing, collection_page = 1, root_list_link, list_path = "", read_only_list = FALSE)
	if(!check_rights(0))
		return

	if(!thing)
		return

	var/static/list/blacklist = list(/datum/configuration)
	if(is_type_in_list(thing,blacklist))
		return

	var/is_alist = isalist(thing)
	var/is_collection = is_alist || vv_is_list(thing)

	if(!is_collection && !isdatum(thing) && !istype(thing, /client))
		return

	var/refid = REF(thing)
	var/icon/sprite
	var/hash

	var/type = is_alist ? /alist : (is_collection ? /list : thing.type)
	var/no_icon = FALSE

	if(isatom(thing))
		sprite = getFlatIcon(thing)
		if(!sprite)
			no_icon = TRUE

	else if(isimage(thing))
		// icon_state=null shows first image even if dmi has no icon_state for null name.
		// This list remembers which dmi has null icon_state, to determine if icon_state=null should display a sprite
		// (NOTE: icon_state="" is correct, but saying null is obvious)
		var/static/list/dmi_nullstate_checklist = list()
		var/image/image_object = thing
		var/icon_filename_text = "[image_object.icon]" // "icon(null)" type can exist. textifying filters it.
		if(icon_filename_text)
			if(image_object.icon_state)
				sprite = icon(image_object.icon, image_object.icon_state)

			else // it means: icon_state=""
				if(!dmi_nullstate_checklist[icon_filename_text])
					dmi_nullstate_checklist[icon_filename_text] = ICON_STATE_CHECKED
					if(icon_exists(image_object.icon, ""))
						// this dmi has nullstate. We'll allow "icon_state=null" to show image.
						dmi_nullstate_checklist[icon_filename_text] = ICON_STATE_NULL

				if(dmi_nullstate_checklist[icon_filename_text] == ICON_STATE_NULL)
					sprite = icon(image_object.icon, image_object.icon_state)

	var/sprite_text
	if(sprite)
		hash = md5(sprite)
		src << browse_rsc(sprite, "vv[hash].png")
		sprite_text = no_icon ? "\[NO ICON\]" : "<img src='vv[hash].png'></td><td>"

	var/title = html_encode("[thing] ([refid]) = [type]")
	var/formatted_type = replacetext(html_encode("[type]"), "/", "<wbr>/")

	send_rsc(usr, 'code/js/view_variables.js', "view_variables.js")
	var/datum/asset/asset_cache_datum = get_asset_datum(/datum/asset/simple/vv)
	asset_cache_datum.send(usr)

	var/list/header
	var/list/dropdownoptions
	var/refresh_link = "byond://?_src_=vars;datumrefresh=[refid]"
	var/list/variable_html
	var/collection_navigation = ""
	var/list_start = 1
	var/can_edit_list = FALSE
	if(is_collection)
		var/list/list_value = thing
		var/list_length = is_alist ? length(thing) : list_value.len
		var/resolvable = locate(refid) == thing
		can_edit_list = root_list_link && !read_only_list && islist(thing) && !is_alist && IS_NORMAL_LIST(thing) && resolvable
		var/page_size = 200
		var/page = clamp(round(collection_page || 1), 1, max(1, CEILING(list_length / page_size, 1)))
		list_start = (page - 1) * page_size + 1
		var/list_end = min(list_length, list_start + page_size - 1)
		var/base = root_list_link ? "[root_list_link];listpath=[url_encode(list_path)]" : "byond://?_src_=vars;Vars=[refid]"
		refresh_link = "[base];page=[page]"
		var/edit_link = can_edit_list ? "[refresh_link];listtarget=[refid]" : null
		header = list("<b>[type] ([list_length])</b>")
		dropdownoptions = vv_collection_dropdown(thing, edit_link, resolvable && (is_alist || islist(thing)))
		var/nested_link = root_list_link ? "[base][length(list_path) ? "." : ""]" : null
		variable_html = vv_collection_rows(thing, list_start, list_end, edit_link, nested_link)
		if(length(list_path))
			collection_navigation += "<a href='[root_list_link]'>Back to root list</a> "
		if(page > 1)
			collection_navigation += "<a href='[base];page=[page - 1]'>Previous</a> "
		if(list_end < list_length)
			collection_navigation += "<a href='[base];page=[page + 1]'>Next</a>"
	else
		header = thing.vv_get_header()
		dropdownoptions = thing.vv_get_dropdown()
	var/search_cookie = vv_search_cookie(thing)
	var/ref_line = "@[copytext(refid, 2, -1)]" // get rid of the brackets, add a @ prefix for copy pasting in asay
	var/marked_line = holder.marked_datum == thing ? VV_MSG_MARKED : null
	var/tag_index = isdatum(thing) && length(holder.tagged_datums) ? holder.tagged_datums.Find(WEAKREF(thing)) : 0
	var/tagged_line = tag_index ? VV_MSG_TAGGED(tag_index) : null
	var/varedited_line = isdatum(thing) && (thing.datum_flags & DF_VAR_EDITED) ? VV_MSG_EDITED : null
	var/deleted_line = isdatum(thing) && thing.gc_destroyed ? VV_MSG_DELETED : null
	var/ui_scale = prefs?.ui_scale

	var/html = {"
		<html>
		<head>
			<script src='view_variables.js'></script>
			<meta http-equiv='Content-Type' content='text/html; charset=UTF-8'>
			<title>[title]</title>
			<link rel="stylesheet" type="text/css" href="[SSassets.transport.get_asset_url("view_variables.css")]">
			[!ui_scale && window_scaling ? "<style>body {zoom: [100 / window_scaling]%;}</style>" : ""]
		</head>
		<body onload='selectTextField()' onkeydown='return handleKeydown(event)'>
			<div align='center'>
				<table width='100%'><tr>
					<td width='50%'>
						<table align='center' width='100%'>
							<tr>
								<td>
									[sprite_text]
									<div align='center'>
										[header.Join()]
									</div>
								</td>
							</tr>
						</table>
						<div align='center'>
							<b><font size='1'>[formatted_type]</font></b>
							<br><b><font size='1'>[html_encode(ref_line)]</font></b>
							<span id='marked'>[marked_line]</span>
							<span id='tagged'>[tagged_line]</span>
							<span id='varedited'>[varedited_line]</span>
							<span id='deleted'>[deleted_line]</span>
						</div>
					</td>
					<td width='50%'>
						<div align='center'>
							<a id='refresh_link' href='[refresh_link]'>Refresh</a>
							<div class='dropdown-content' onfocusout='closeDropdown(event, this)'>
								<input type='text' id='vvDropdownInput' aria-label='Select action' placeholder='Select Action' oninput='filterDropdown()' onfocus='filterDropdown()' />
								<div id='vvDropdownDiv' class='dropdown-options'>
									[dropdownoptions.Join()]
								</div>
							</div>
						</div>
					</td>
				</tr></table>
			</div>
			<hr/>
			<font size='1'>
				[is_collection && !can_edit_list ? "<b>READ ONLY</b>" : {"
					<b>E</b> - Edit, tries to determine the variable type by itself.<br/>
					<b>C</b> - Change, asks you for the var type first.<br/>
					[is_collection ? "<b>-</b> - Remove this list entry.<br/>" : "<b>M</b> - Mass modify: changes this variable for all objects of this type.<br/>"]
				"}]
			</font>
			<hr/>
			<table width='100%'><tr>
				<td width='20%'>
					<div align='center'>
						<b>Search:</b>
					</div>
				</td>
				<td width='80%'>
					<input type='text'
						id='filter'
						name='filter_text'
						data-search-cookie="[html_encode(search_cookie)]"
						oninput='updateSearch()'
						style='width:100%;' />
				</td>
			</tr></table>
			<hr/>
			[collection_navigation]
			<ol id='vars' start='[list_start]'>
				[is_collection ? jointext(variable_html, "") : make_view_variables_var_list(thing)]
			</ol>
		</body>
		</html>
		"}

	var/size_string = "size=475x650"
	if(ui_scale && window_scaling)
		size_string = "size=[475 * window_scaling]x[650 * window_scaling]"

	src << browse(html, "window=variables[refid];[size_string]")

/proc/vv_search_cookie(target)
	var/static/cookieoffset = rand(1, 9999) //to force cookies to reset after the round.
	return "vv-[cookieoffset]-[REF(target)]-search"


/client/proc/view_extended_list(datum/owner, variable, list/root, list/href_list, by_owner = FALSE)
	var/list/owned_list = vv_get_list_var(owner, variable)
	if(!owned_list)
		return
	if(by_owner)
		if(!vv_list_needs_owner(owned_list))
			return
		root = owned_list
	else if(root != owned_list)
		return
	var/read_only_list = by_owner || !IS_NORMAL_LIST(root)

	var/list/path_indices = splittext(href_list["listpath"] || "", ".")
	var/list/target = vv_resolve_list_path(root, path_indices)
	if(!target)
		return

	var/static/list/list_actions = list(
		VV_HK_LIST_ADD,
		VV_HK_LIST_EDIT,
		VV_HK_LIST_CHANGE,
		VV_HK_LIST_REMOVE,
		VV_HK_LIST_ERASE_NULLS,
		VV_HK_LIST_ERASE_DUPES,
		VV_HK_LIST_SHUFFLE,
		VV_HK_LIST_SET_LENGTH,
	)
	var/action
	for(var/action_key in list_actions)
		if(href_list[action_key])
			action = action_key
			break
	var/base = by_owner ? vv_special_list_link(owner, variable) : "[VV_HREF_TARGET_INTERNAL(root, VV_HK_VIEW_LIST)];original_datum=[REF(owner)];[VV_HK_VARNAME]=[url_encode(variable)]"
	var/list_path = href_list["listpath"] || ""
	if(action && !read_only_list && islist(target) && IS_NORMAL_LIST(target) && locate(href_list["listtarget"]) == target)
		var/index = text2num(href_list["index"])
		if(!vv_do_list(target, owner, variable, root, action, index, path_indices))
			return
		if(vv_get_list_var(owner, variable) != root || vv_resolve_list_path(root, path_indices) != target)
			return

	debug_variables_open(target, text2num(href_list["page"]), base, list_path, read_only_list)

/client/proc/vv_update_display(datum/thing, span, content)
	src << output("[span]:[content]", "variables[REF(thing)].browser:replace_span")

/client/proc/vv_update_variable(datum/thing, variable)
	if(QDELETED(thing) || !check_rights(0, FALSE, mob) || !(variable in thing.vars) || (variable in GLOB.vv_var_blacklist) || !thing.can_vv_get(variable))
		return
	vv_update_display(thing, "vv-variable-[url_encode(variable)]", make_view_variables_value(thing, thing.vars[variable], variable))
	if(thing.datum_flags & DF_VAR_EDITED)
		vv_update_display(thing, "varedited", VV_MSG_EDITED)
	switch(variable)
		if("name")
			vv_update_display(thing, "name", html_encode("[thing]"))
		if("dir")
			var/atom/atom_value = thing
			if(istype(atom_value))
				vv_update_display(thing, "dir", dir2text(atom_value.dir) || "[atom_value.dir]")
		if("real_name")
			vv_update_display(thing, "real_name", html_encode(thing.vars[variable] || "No real name"))
		if("damtype")
			vv_update_display(thing, "vv-damtype", html_encode(uppertext("[thing.vars[variable]]")))
		if("force")
			vv_update_display(thing, "vv-force", html_encode("[thing.vars[variable]]"))

#undef ICON_STATE_CHECKED
#undef ICON_STATE_NULL
