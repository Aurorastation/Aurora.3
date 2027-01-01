GLOBAL_LIST_INIT(vv_bitfields, list(
	"vis_flags" = list(
		"VIS_INHERIT_ICON" = VIS_INHERIT_ICON,
		"VIS_INHERIT_ICON_STATE" = VIS_INHERIT_ICON_STATE,
		"VIS_INHERIT_DIR" = VIS_INHERIT_DIR,
		"VIS_INHERIT_LAYER" = VIS_INHERIT_LAYER,
		"VIS_INHERIT_PLANE" = VIS_INHERIT_PLANE,
		"VIS_INHERIT_ID" = VIS_INHERIT_ID,
		"VIS_UNDERLAY" = VIS_UNDERLAY,
		"VIS_HIDE" = VIS_HIDE,
	),
	"appearance_flags" = list(
		"KEEP_APART" = KEEP_APART,
		"KEEP_TOGETHER" = KEEP_TOGETHER,
		"LONG_GLIDE" = LONG_GLIDE,
		"NO_CLIENT_COLOR" = NO_CLIENT_COLOR,
		"PIXEL_SCALE" = PIXEL_SCALE,
		"PLANE_MASTER" = PLANE_MASTER,
		"RESET_ALPHA" = RESET_ALPHA,
		"RESET_COLOR" = RESET_COLOR,
		"RESET_TRANSFORM" = RESET_TRANSFORM,
		"TILE_BOUND" = TILE_BOUND,
		"PASS_MOUSE" = PASS_MOUSE,
		"TILE_MOVER" = TILE_MOVER,
	),
	"sight" = list(
		"SEE_INFRA" = SEE_INFRA,
		"SEE_SELF" = SEE_SELF,
		"SEE_MOBS" = SEE_MOBS,
		"SEE_OBJS" = SEE_OBJS,
		"SEE_TURFS" = SEE_TURFS,
		"SEE_PIXELS" = SEE_PIXELS,
		"SEE_THRU" = SEE_THRU,
	),
	"movement_type" = list(
		"GROUND" = GROUND,
		"FLYING" = FLYING,
		"VENTCRAWLING" = VENTCRAWLING,
		"FLOATING" = FLOATING,
		"PHASING" = PHASING,
		"UPSIDE_DOWN" = UPSIDE_DOWN,
	),
	"turf_flags" = list(
		"UNUSED_RESERVATION_TURF" = UNUSED_RESERVATION_TURF,
		"RESERVATION_TURF" = RESERVATION_TURF,
		"TURF_FLAG_NOJAUNT" = TURF_FLAG_NOJAUNT,
		"TURF_FLAG_BACKGROUND" = TURF_FLAG_BACKGROUND,
	),
	"datum_flags" = list(
		"DF_USE_TAG" = DF_USE_TAG,
		"DF_VAR_EDITED" = DF_VAR_EDITED,
		"DF_ISPROCESSING" = DF_ISPROCESSING,
	),
	"status_flags" = list(
		"CANSTUN" = CANSTUN,
		"CANWEAKEN" = CANWEAKEN,
		"CANPARALYSE" = CANPARALYSE,
		"CANPUSH" = CANPUSH,
		"LEAPING" = LEAPING,
		"PASSEMOTES" = PASSEMOTES,
		"NOFALL" = NOFALL,
		"GODMODE" = GODMODE,
		"FAKEDEATH" = FAKEDEATH,
		"DISFIGURED" = DISFIGURED,
		"XENO_HOST" = XENO_HOST,
		"NO_ANTAG" = NO_ANTAG,
	),
	"atom_flags" = list(
		"ATOM_FLAG_CHECKS_BORDER" = ATOM_FLAG_CHECKS_BORDER,
		"ATOM_FLAG_NO_BLOOD" = ATOM_FLAG_NO_BLOOD,
		"ATOM_FLAG_NO_REACT" = ATOM_FLAG_NO_REACT,
		"ATOM_FLAG_OPEN_CONTAINER" = ATOM_FLAG_OPEN_CONTAINER,
		"ATOM_FLAG_POUR_CONTAINER" = ATOM_FLAG_POUR_CONTAINER,
		"ATOM_FLAG_HTML_USE_INITIAL_ICON" = ATOM_FLAG_HTML_USE_INITIAL_ICON,
		"ATOM_FLAG_ALWAYS_ALLOW_PICKUP" = ATOM_FLAG_ALWAYS_ALLOW_PICKUP,
		"ATOM_FLAG_DISPENSER" = ATOM_FLAG_DISPENSER,
		"ATOM_FLAG_OBSCURES_BELOW" = ATOM_FLAG_OBSCURES_BELOW,
		"ATOM_AWAITING_OVERLAY_UPDATE" = ATOM_AWAITING_OVERLAY_UPDATE,
		"ATOM_FLAG_ADJACENT_EXCEPTION" = ATOM_FLAG_ADJACENT_EXCEPTION,
	),
	"movable_flags" = list(
		"MOVABLE_FLAG_PROXMOVE" = MOVABLE_FLAG_PROXMOVE,
		"MOVABLE_FLAG_EFFECTMOVE" = MOVABLE_FLAG_EFFECTMOVE,
		"MOVABLE_FLAG_DEL_SHUTTLE" = MOVABLE_FLAG_DEL_SHUTTLE,
		"MOVABLE_FLAG_WHEELED" = MOVABLE_FLAG_WHEELED,
	),
	"obj_flags" = list(
		"OBJ_FLAG_ROTATABLE" = OBJ_FLAG_ROTATABLE,
		"OBJ_FLAG_ROTATABLE_ANCHORED" = OBJ_FLAG_ROTATABLE_ANCHORED,
		"OBJ_FLAG_SIGNALER" = OBJ_FLAG_SIGNALER,
		"OBJ_FLAG_NOFALL" = OBJ_FLAG_NOFALL,
		"OBJ_FLAG_MOVES_UNSUPPORTED" = OBJ_FLAG_MOVES_UNSUPPORTED,
		"OBJ_FLAG_CONDUCTABLE" = OBJ_FLAG_CONDUCTABLE,
	),
	"item_flags" = list(
		"ITEM_FLAG_NO_BLUDGEON" = ITEM_FLAG_NO_BLUDGEON,
		"ITEM_FLAG_PHORON_GUARD" = ITEM_FLAG_PHORON_GUARD,
		"ITEM_FLAG_THICK_MATERIAL" = ITEM_FLAG_THICK_MATERIAL,
		"ITEM_FLAG_AIRTIGHT" = ITEM_FLAG_AIRTIGHT,
		"ITEM_FLAG_NO_SLIP" = ITEM_FLAG_NO_SLIP,
		"ITEM_FLAG_BLOCK_GAS_SMOKE_EFFECT" = ITEM_FLAG_BLOCK_GAS_SMOKE_EFFECT,
		"ITEM_FLAG_FLEXIBLE_MATERIAL" = ITEM_FLAG_FLEXIBLE_MATERIAL,
		"ITEM_FLAG_INJECTION_PORT" = ITEM_FLAG_INJECTION_PORT,
		"ITEM_FLAG_LIGHT_STEP" = ITEM_FLAG_LIGHT_STEP,
		"ITEM_FLAG_SOUND_PROTECTION" = ITEM_FLAG_SOUND_PROTECTION,
		"ITEM_FLAG_SHOW_FLAVOR_TEXT" = ITEM_FLAG_SHOW_FLAVOR_TEXT,
		"ITEM_FLAG_HELD_MAP_TEXT" = ITEM_FLAG_HELD_MAP_TEXT,
		"ITEM_FLAG_NO_MOVE" = ITEM_FLAG_NO_MOVE,
		"ITEM_FLAG_SURGERY" = ITEM_FLAG_SURGERY,
		"DEPLOY_ON_INITIALIZE" = DEPLOY_ON_INITIALIZE,
		"IS_DEPLOYED" = IS_DEPLOYED,
		"DEPLOYED_NO_PICKUP" = DEPLOYED_NO_PICKUP,
		"DEPLOYED_WRENCH_DISASSEMBLE" = DEPLOYED_WRENCH_DISASSEMBLE,
	),
	"slot_flags" = list(
		"SLOT_OCLOTHING" = SLOT_OCLOTHING,
		"SLOT_ICLOTHING" = SLOT_ICLOTHING,
		"SLOT_GLOVES" = SLOT_GLOVES,
		"SLOT_EYES" = SLOT_EYES,
		"SLOT_EARS" = SLOT_EARS,
		"SLOT_MASK" = SLOT_MASK,
		"SLOT_HEAD" = SLOT_HEAD,
		"SLOT_FEET" = SLOT_FEET,
		"SLOT_ID" = SLOT_ID,
		"SLOT_BELT" = SLOT_BELT,
		"SLOT_BACK" = SLOT_BACK,
		"SLOT_POCKET" = SLOT_POCKET,
		"SLOT_TWOEARS" = SLOT_TWOEARS,
		"SLOT_TIE" = SLOT_TIE,
		"SLOT_HOLSTER" = SLOT_HOLSTER,
		"SLOT_WRISTS" = SLOT_WRISTS,
		"SLOT_S_STORE" = SLOT_S_STORE,
		"SLOT_PANTS" = SLOT_PANTS,
	),
	"flags_inv" = list(
		"HIDEGLOVES" = HIDEGLOVES,
		"HIDESUITSTORAGE" = HIDESUITSTORAGE,
		"HIDEJUMPSUIT" = HIDEJUMPSUIT,
		"HIDESHOES" = HIDESHOES,
		"HIDETAIL" = HIDETAIL,
		"HIDEMASK" = HIDEMASK,
		"HIDEEARS" = HIDEEARS,
		"HIDEEYES" = HIDEEYES,
		"HIDEFACE" = HIDEFACE,
		"HIDEWRISTS" = HIDEWRISTS,
		"HIDEPANTS" = HIDEPANTS,
	),
	"rights" = list(
		"R_BUILDMODE" = R_BUILDMODE,
		"R_ADMIN" = R_ADMIN,
		"R_BAN" = R_BAN,
		"R_FUN" = R_FUN,
		"R_SERVER" = R_SERVER,
		"R_DEBUG" = R_DEBUG,
		"R_POSSESS" = R_POSSESS,
		"R_PERMISSIONS" = R_PERMISSIONS,
		"R_STEALTH" = R_STEALTH,
		"R_REJUVENATE" = R_REJUVENATE,
		"R_VAREDIT" = R_VAREDIT,
		"R_SOUNDS" = R_SOUNDS,
		"R_SPAWN" = R_SPAWN,
		"R_MOD" = R_MOD,
		"R_DEV" = R_DEV,
		"R_CCIAA" = R_CCIAA,
	),
	"pass_flags" = list(
		"PASSTABLE" = PASSTABLE,
		"PASSGLASS" = PASSGLASS,
		"PASSGRILLE" = PASSGRILLE,
		"PASSBLOB" = PASSBLOB,
		"PASSMOB" = PASSMOB,
		"PASSCLOSEDTURF" = PASSCLOSEDTURF,
		"LETPASSTHROW" = LETPASSTHROW,
		"PASSMACHINE" = PASSMACHINE,
		"PASSSTRUCTURE" = PASSSTRUCTURE,
		"PASSFLAPS" = PASSFLAPS,
		"PASSDOORS" = PASSDOORS,
		"PASSVEHICLE" = PASSVEHICLE,
		"PASSITEM" = PASSITEM,
		"LETPASSCLICKS" = LETPASSCLICKS,
		"PASSWINDOW" = PASSWINDOW,
		"PASSDOORHATCH" = PASSDOORHATCH,
		"PASSTRACE" = PASSTRACE,
		"PASSRAILING" = PASSRAILING,
		"PASSSHIELD" = PASSSHIELD,
	),
	"pass_flags_self" = list(
		"PASSTABLE" = PASSTABLE,
		"PASSGLASS" = PASSGLASS,
		"PASSGRILLE" = PASSGRILLE,
		"PASSBLOB" = PASSBLOB,
		"PASSMOB" = PASSMOB,
		"PASSCLOSEDTURF" = PASSCLOSEDTURF,
		"LETPASSTHROW" = LETPASSTHROW,
		"PASSMACHINE" = PASSMACHINE,
		"PASSSTRUCTURE" = PASSSTRUCTURE,
		"PASSFLAPS" = PASSFLAPS,
		"PASSDOORS" = PASSDOORS,
		"PASSVEHICLE" = PASSVEHICLE,
		"PASSITEM" = PASSITEM,
		"LETPASSCLICKS" = LETPASSCLICKS,
		"PASSWINDOW" = PASSWINDOW,
		"PASSDOORHATCH" = PASSDOORHATCH,
		"PASSTRACE" = PASSTRACE,
		"PASSRAILING" = PASSRAILING,
		"PASSSHIELD" = PASSSHIELD,
	),
))

// Variables not to expand the lists of. Vars is pointless to expand, and overlays/underlays cannot be expanded.
/var/list/view_variables_dont_expand = list("overlays", "underlays", "vars", "screen", "our_overlays", "priority_overlays", "queued_overlays")

/proc/make_view_variables_var_list(datum/D)
	. = ""
	var/list/variables = D.make_variable_list()
	variables = sortList(variables)
	for(var/x in variables)
		CHECK_TICK
		. += make_view_variables_var_entry(D, x, D.vars[x])

/datum/proc/make_variable_list()
	. = list()
	for(var/x in vars)
		CHECK_TICK
		if(x in GLOB.vv_var_blacklist)
			continue
		if(!can_vv_get(x))
			continue
		. += x
	return .

/proc/get_matching_bitflags(var_name, value)
	if(!isnum(value))
		return null
	var/list/valid_bitflags = GLOB.vv_bitfields[var_name]
	if(!length(valid_bitflags))
		return null

	var/list/flags = list()
	for(var/bit_name in valid_bitflags)
		if(value & valid_bitflags[bit_name])
			flags += bit_name
	return flags

/proc/make_view_variables_value(datum/owner, value, varname = "*", list/active_collections)
	if(isnull(value))
		return "<span class='value'>null</span>"

	if(istext(value))
		return "<span class='value'>\"[html_encode(value)]\"</span>"

	if(isicon(value))
		return "<span class='type'>icon</span> <span class='value'>[value]</span>"

	if(isfilter(value))
		var/datum/filter_value = value
		return "/filter (<span class='value'>[filter_value.type] [REF(filter_value)]</span>)"

	if(isfile(value))
		return "<span class='type'>file</span> <span class='value'>'[html_encode("[value]")]'</span>"

	if(isappearance(value) || isimage(value))
		return "<span class='type'>[get_debug_type(value, FALSE)]</span> <span class='value'>[vv_appearance_value(value)]</span>"

	if(istype(value, /datum))
		var/datum/datum_value = value
		return datum_value.debug_variable_value()

	if(isclient(value))
		var/client/client_value = value
		return "<span class='type'>client</span> <span class='value'><a href='byond://?_src_=vars;Vars=[REF(client_value)]'>[REF(client_value)]</a> - [html_encode("[client_value]")] ([client_value.type])</span>"

	if(isalist(value))
		var/alist/alist_value = value
		var/refid = REF(alist_value)
		var/link = "<a href='byond://?_src_=vars;Vars=[refid]'>/alist ([alist_value.len])</a>"
		if(!alist_value.len || alist_value.len > VV_NORMAL_LIST_NO_EXPAND_THRESHOLD || (varname in view_variables_dont_expand) || (refid in active_collections))
			return link

		LAZYINITLIST(active_collections)
		active_collections += refid
		var/list/items = list()
		for(var/key, entry in alist_value)
			items += "<li>[vv_collection_value(key, active_collections = active_collections)] = [vv_collection_value(entry, active_collections = active_collections)]</li>"
		active_collections -= refid
		return "[link]<ul>[items.Join()]</ul>"

	if(vv_is_list(value))
		var/list/list_value = value
		var/refid = REF(list_value)
		if(refid in active_collections)
			return vv_collection_value(list_value)

		var/label = "/list ([list_value.len])"
		if(owner && varname != "*" && usr?.client?.vv_get_list_var(owner, varname))
			var/link = vv_list_needs_owner(list_value) ? vv_special_list_link(owner, varname) : "[VV_HREF_TARGET_INTERNAL(list_value, VV_HK_VIEW_LIST)];[VV_HK_VARNAME]=[url_encode(varname)];original_datum=[REF(owner)]"
			label += " <a href='[link]'>View List</a>"
		label = "<span class='type'>[get_debug_type(value, FALSE)]</span> <span class='value'>[label]</span>"

		var/is_normal_list = IS_NORMAL_LIST(list_value)
		if(!list_value.len || (varname in view_variables_dont_expand) || list_value.len > (is_normal_list ? 99 : VV_SPECIAL_LIST_NO_EXPAND_THRESHOLD))
			return label

		LAZYINITLIST(active_collections)
		active_collections += refid
		var/list/items = list()
		for(var/index in 1 to list_value.len)
			var/key = list_value[index]
			var/entry
			if(is_normal_list && IS_VALID_ASSOC_KEY(key))
				entry = list_value[key]
			var/key_text = make_view_variables_value(null, key, active_collections = active_collections)
			if(isnull(entry)) // we still want to display non-null false values, such as 0 or ""
				items += "<li>[index]: [key_text]</li>"
			else
				items += "<li>[index]: [key_text] -> [make_view_variables_value(null, entry, active_collections = active_collections)]</li>"
		active_collections -= refid
		return "[label]<ul>[items.Join()]</ul>"

	// if it's a number, is it a bitflag?
	var/list/matching_bitflags = get_matching_bitflags(varname, value)
	var/value_text = html_encode("[value]")
	if(!isnull(matching_bitflags))
		value_text = length(matching_bitflags) ? html_encode(matching_bitflags.Join(", ")) : "NONE"
	return "<span class='type'>[get_debug_type(value, FALSE)]</span> <span class='value'>[value_text]</span>"

/datum/proc/debug_variable_value()
	var/refid = REF(src)
	var/link = "<a href='byond://?_src_=vars;Vars=[refid]'>[refid]</a>"
	var/display = "[src]"
	var/label = display && display != "[type]" ? "[html_encode(display)] ([type])" : "[type]"
	return "<span class='type'>[get_debug_type(src, FALSE)]</span> <span class='value'>[link] - [label]</span>"

/datum/weakref/debug_variable_value()
	. = ..()
	if(check_rights(R_VAREDIT|R_DEV, FALSE))
		. += " [VV_HREF_TARGET(src, VV_HK_WEAKREF_RESOLVE, "(Resolve)")]"

/matrix/debug_variable_value()
	return {"<span class='value'>
		<table class='matrixbrak'><tbody><tr><td class='lbrak'>&nbsp;</td><td>
		<table class='matrix'>
		<tbody>
			<tr><td>[a]</td><td>[d]</td><td>0</td></tr>
			<tr><td>[b]</td><td>[e]</td><td>0</td></tr>
			<tr><td>[c]</td><td>[f]</td><td>1</td></tr>
		</tbody>
		</table></td><td class='rbrak'>&nbsp;</td></tr></tbody></table></span>"}

/proc/make_view_variables_var_entry(datum/D, varname, value, level=0)
	var/ecm = null

	if(D)
		//These are the VV_HK_BASIC_* defines
		ecm = {"
			([VV_HREF_TARGET_1V(D, VV_HK_BASIC_EDIT, "E", varname)])
			([VV_HREF_TARGET_1V(D, VV_HK_BASIC_CHANGE, "C", varname)])
			([VV_HREF_TARGET_1V(D, VV_HK_BASIC_MASSEDIT, "M", varname)])
			"}

	var/valuestr = make_view_variables_value(D, value, varname)

	return "<li>[ecm]<span class='key'>[varname]</span> = <span id='vv-variable-[url_encode(varname)]'>[valuestr]</span></li>"

/proc/vv_collection_value(value, nested_link, list/active_collections)
	if(vv_is_list(value))
		var/list/list_value = value
		var/label = "/list ([list_value.len])"
		var/link = nested_link
		if(!link && !vv_list_needs_owner(list_value))
			link = "byond://?_src_=vars;Vars=[REF(list_value)]"
		return link ? "<a href='[link]'>[label]</a>" : label
	return make_view_variables_value(null, value, active_collections = active_collections)

/proc/vv_collection_rows(target, start, end, edit_link, nested_link_prefix)
	. = list()
	if(end < start)
		return
	if(isalist(target))
		var/alist/alist_value = target
		var/index = 0
		for(var/key, value in alist_value)
			index++
			if(index < start)
				continue
			if(index > end)
				break
			. += "<li>(READ ONLY) [vv_collection_value(key)] = [vv_collection_value(value)]</li>"
		return
	var/list/list_value = target
	var/is_normal_list = IS_NORMAL_LIST(list_value)
	for(var/index in start to end)
		var/entry = list_value[index]
		var/is_associated = is_normal_list && !isnull(entry) && IS_VALID_ASSOC_KEY(entry) && !isnull(list_value[entry])
		var/value = is_associated ? list_value[entry] : entry
		var/prefix = "(READ ONLY) "
		if(edit_link)
			prefix = {"(<a href='[edit_link];[VV_HK_LIST_EDIT]=TRUE;index=[index]'>E</a>) (<a href='[edit_link];[VV_HK_LIST_CHANGE]=TRUE;index=[index]'>C</a>) (<a href='[edit_link];[VV_HK_LIST_REMOVE]=TRUE;index=[index]'>-</a>) "}
		var/nested_link = nested_link_prefix && vv_is_list(value) ? "[nested_link_prefix][index]" : null
		var/key = is_associated ? vv_collection_value(entry) : index
		. += "<li>[prefix][key] = [vv_collection_value(value, nested_link)]</li>"
