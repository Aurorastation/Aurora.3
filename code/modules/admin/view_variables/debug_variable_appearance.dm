/proc/can_edit_appearance_debugger(mob/user)
	return check_rights(R_DEBUG, FALSE, user) && check_rights(R_VAREDIT, FALSE, user)

/proc/can_view_appearance_debugger(mob/user)
	return check_rights(R_DEV, FALSE, user) || can_edit_appearance_debugger(user)

/proc/vv_appearance_value(value)
	. = html_encode("[value]")
	if(can_view_appearance_debugger(usr))
		. += " [VV_HREF_TARGET(value, VV_HK_DEBUG_APPEARANCE, "Debug Appearance")]"

/client/proc/vv_debug_appearance(target)
	if(!holder || !can_view_appearance_debugger(mob))
		return
	if(!isatom(target) && !isimage(target) && !isappearance(target))
		return
	if(!holder.appearance_debug)
		holder.appearance_debug = new(holder)
	holder.appearance_debug.set_target(target)
	holder.appearance_debug.ui_interact(mob)
	return

/client/proc/vv_show_appearance_mirror(mutable_appearance/appearance)
	if(!can_view_appearance_debugger(mob) || !appearance)
		return
	var/static/list/properties = list(
		"name", "icon", "icon_state", "dir", "pixel_x", "pixel_y", "pixel_z", "pixel_w",
		"alpha", "color", "blend_mode", "appearance_flags", "plane", "layer", "transform",
		"invisibility", "mouse_opacity", "render_source", "render_target", "screen_loc", "maptext",
		"maptext_x", "maptext_y", "maptext_width", "maptext_height", "filters", "overlays", "underlays",
	)
	var/datum/asset/asset_cache_datum = get_asset_datum(/datum/asset/simple/vv)
	asset_cache_datum.send(src)
	var/list/output = list({"
		<html><head><title>Appearance Snapshot</title>
		<link rel="stylesheet" type="text/css" href="[SSassets.transport.get_asset_url("view_variables.css")]">
		</head><body><h3>Appearance Snapshot (Read Only)</h3><ol>
		"})
	for(var/property in properties)
		if(!(property in appearance.vars))
			continue
		var/value = appearance.vars[property]
		if(istype(value, /matrix))
			output += "<li><span class='key'>[property]</span> = [make_view_variables_value(null, value)]</li>"
			continue
		var/display = isnull(value) ? "null" : "[value]"
		if(islist(value))
			display = property == "color" ? json_encode(value) : "/list ([length(value)])"
		output += "<li><span class='key'>[property]</span> = <span class='value'>[html_encode(display)]</span></li>"
	output += "</ol></body></html>"
	src << browse(jointext(output, ""), "window=vv_appearance_mirror;size=640x720")
