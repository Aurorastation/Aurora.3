/client/proc/vv_expose_datum(target)
	var/datum/datum_value = isdatum(target) ? target : null
	if(!check_rights(R_ADMIN))
		return
	var/client/recipient = input(mob, "Select a player to receive a read-only snapshot", "Show VV To Player") as null|anything in GLOB.clients
	if(!recipient || (datum_value && QDELETED(datum_value)) || !check_rights(R_ADMIN, FALSE, mob))
		return
	var/datum/asset/asset_cache_datum = get_asset_datum(/datum/asset/simple/vv)
	asset_cache_datum.send(recipient)
	var/list/output = list("<html><head><link rel='stylesheet' type='text/css' href='[SSassets.transport.get_asset_url("view_variables.css")]'></head><body><h2>[html_encode("[target]")]</h2><ul>")
	if(isalist(target))
		var/alist/alist_value = target
		for(var/key, value in alist_value)
			output += vv_shared_row(key, value)
	else if(islist(target))
		var/list/list_value = target
		var/is_normal_list = IS_NORMAL_LIST(list_value)
		for(var/index in 1 to length(list_value))
			var/entry = list_value[index]
			var/is_associated = is_normal_list && !isnull(entry) && IS_VALID_ASSOC_KEY(entry) && !isnull(list_value[entry])
			output += vv_shared_row(is_associated ? entry : index, is_associated ? list_value[entry] : entry)
	else
		for(var/variable in datum_value.make_variable_list())
			output += vv_shared_row(variable, datum_value.vars[variable])
	output += "</ul></body></html>"
	if(!recipient || (datum_value && QDELETED(datum_value)) || !check_rights(R_ADMIN, FALSE, mob))
		return
	vv_log_datum_action(target, "showed [key_name(recipient)] variables for")
	recipient << browse(jointext(output, ""), "window=shared_variables;size=520x720")

/proc/vv_shared_row(key, value)
	var/display = isalist(value) ? "/alist ([length(value)])" : (islist(value) ? "/list ([length(value)])" : "[value]")
	return "<li>[html_encode("[key]")] = [html_encode(display)]</li>"

/client/proc/vv_modify_traits(datum/target)
	if(!check_rights(R_VAREDIT|R_DEV))
		return
	var/operation = tgui_alert(mob, "Add or remove a trait?", "Modify Traits", list("Add", "Remove", "Cancel"))
	if(QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	var/trait
	var/list/sources
	if(operation == "Add")
		trait = tgui_input_text(mob, "Enter the trait ID", "Add Trait")
	else if(operation == "Remove")
		trait = tgui_input_list(mob, "Select a trait", "Remove Trait", target.status_traits)
		if(!trait)
			return
		var/list/current_sources = GET_TRAIT_SOURCES(target, trait)
		var/choice = tgui_alert(mob, "Remove all removable sources or a specific source?", "Remove Trait", list("All", "Specific", "Cancel"))
		if(choice == "Specific")
			var/source = tgui_input_list(mob, "Select the trait source", "Remove Trait", current_sources)
			if(isnull(source))
				return
			sources = list(source)
		else if(choice != "All")
			return
	if(!trait || QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	if(operation == "Add")
		ADD_TRAIT(target, trait, "admin-granted")
	else
		REMOVE_TRAIT(target, trait, sources)
	vv_log_datum_action(target, "used [operation] Trait ([trait]) on")
	debug_variables_open(target)

/client/proc/vv_modify_attachment(datum/target, action)
	if(!check_rights(R_DEBUG))
		return
	var/adding = action == VV_HK_ADDCOMPONENT
	var/mass_remove = action == VV_HK_MASS_REMOVECOMPONENT
	var/list/types = list()
	if(adding)
		types += subtypesof(/datum/component)
	else
		for(var/component_type in target._datum_components)
			types += component_type
	// Elements are singletons, so there is no list of attached elements on the host.
	types += subtypesof(/datum/element)
	var/path = tgui_input_list(mob, "Choose a component or element", adding ? "Add Component/Element" : "Remove Component/Element", sortList(types))
	if(!ispath(path, /datum/component) && !ispath(path, /datum/element))
		return
	var/list/arguments = list(path)
	var/source
	if(adding && ispath(path, /datum/component))
		var/datum/component/component_type = path
		if(initial(component_type.dupe_mode) == COMPONENT_DUPE_SOURCES)
			source = tgui_input_text(mob, "Enter a source for the component", "Add Component", "admin-granted")
			if(isnull(source))
				return
	if(adding || ispath(path, /datum/element))
		for(var/index in 1 to 32)
			var/list/value = vv_prompt_value("Argument [index] for [path]", allow_done = TRUE)
			if(!value)
				return
			if(!length(value))
				break
			arguments.Insert(length(arguments) + 1, value)
	if(QDELETED(target) || !check_rights(R_DEBUG, FALSE, mob))
		return
	if(adding)
		if(ispath(path, /datum/component))
			target._AddComponent(arguments, source)
		else
			var/datum/element/element = SSdcs.GetElement(arguments)
			if(!element)
				return
			arguments[1] = target
			if(element.Attach(arglist(arguments)) == ELEMENT_INCOMPATIBLE)
				to_chat(src, SPAN_WARNING("[path] is incompatible with [target]."))
				return
		vv_log_datum_action(target, "added [path] to")
	else if(mass_remove)
		var/target_type = target.type
		var/scope = tgui_alert(mob, "Remove [path] from all [target_type] instances?", "Mass Remove", list("Exact Type", "Include Subtypes", "Cancel"))
		if(!(scope in list("Exact Type", "Include Subtypes")) || !check_rights(R_DEBUG, FALSE, mob))
			return
		var/count = 0
		for(var/datum/recipient as anything in vv_attachment_targets(target_type, scope == "Include Subtypes"))
			if(QDELETED(recipient))
				continue
			if(!check_rights(R_DEBUG, FALSE, mob))
				break
			vv_remove_attachment(recipient, path, arguments)
			count++
			CHECK_TICK
		vv_log_datum_action(target_type, "ran mass removal of [path] on [count] instances of")
	else
		vv_remove_attachment(target, path, arguments)
		vv_log_datum_action(target, "removed [path] from")
	if(!QDELETED(target))
		debug_variables_open(target)

/proc/vv_attachment_targets(target_type, include_subtypes)
	. = list()
	if(ispath(target_type, /atom))
		for(var/atom/target in world)
			if(target.type == target_type || (include_subtypes && istype(target, target_type)))
				. += target
			CHECK_TICK
	else
		for(var/datum/target)
			if(target.type == target_type || (include_subtypes && istype(target, target_type)))
				. += target
			CHECK_TICK

/proc/vv_remove_attachment(datum/target, path, list/arguments)
	if(ispath(path, /datum/element))
		target._RemoveElement(arguments.Copy())
	else
		for(var/datum/component/component as anything in target.GetComponents(path))
			qdel(component)

/client/proc/vv_log_datum_action(target, action)
	log_admin("[key_name(src)] [action] [target].")
	message_admins(SPAN_NOTICE("[key_name_admin(src)] [html_encode(action)] [html_encode("[target]")]."))

/client/proc/vv_edit_datum_variable(target, list/href_list)
	if(!check_rights(R_VAREDIT|R_DEV))
		return
	var/variable = GET_VV_VAR_TARGET
	if(href_list[VV_HK_BASIC_EDIT] || href_list[VV_HK_BASIC_CHANGE])
		if(!isdatum(target) && !istype(target, /client))
			to_chat(usr, "This can only be used on instances of types /client or /datum")
			return
		modify_variables(target, variable, href_list[VV_HK_BASIC_EDIT] ? 1 : 0)
	else if(href_list[VV_HK_BASIC_MASSEDIT])
		if(!isatom(target))
			to_chat(usr, "This can only be used on instances of type /atom")
			return
		cmd_mass_modify_object_variables(target, variable)
	return TRUE

/client/proc/vv_dispatch_datum_topic(datum/target, list/href_list)
	var/static/list/actions = list(
		VV_HK_ADMIN_RENAME = 0,
		VV_HK_EDIT_FILTERS = 0,
		VV_HK_EDIT_COLOR_MATRIX = 0,
		VV_HK_TEST_MATRIXES = 0,
		VV_HK_EDIT_PARTICLES = 0,
		VV_HK_TRIGGER_EXPLOSION = 0,
		VV_HK_TRIGGER_EMP = 0,
		VV_HK_MASS_DEL_TYPE = 0,
		VV_HK_PLAYER_PANEL = 0,
		VV_HK_GIVE_SPELL = R_ADMIN|R_FUN,
		VV_HK_GODMODE = R_FUN,
		VV_HK_GIB = 0,
		VV_HK_DUST = R_ADMIN|R_FUN,
		VV_HK_DROP_ALL = R_DEBUG|R_ADMIN,
		VV_HK_DIRECT_CONTROL = 0,
		VV_HK_REGEN_ICONS = 0,
		VV_HK_SET_SPECIES = R_FUN,
		VV_HK_MAKE_SKELETON = R_FUN,
		VV_HK_TAG = 0,
		VV_HK_TAGS = 0,
		VV_HK_EXPOSE = 0,
		VV_HK_DELETE = 0,
		VV_HK_ADDCOMPONENT = 0,
		VV_HK_REMOVECOMPONENT = 0,
		VV_HK_MASS_REMOVECOMPONENT = 0,
		VV_HK_MODIFY_TRAITS = 0,
		VV_HK_MODIFY_TRANSFORM = 0,
		VV_HK_DOWNLOAD_SPRITE = 0,
		VV_HK_SPIN_ANIMATION = 0,
		VV_HK_STOP_ALL_ANIMATIONS = 0,
		VV_HK_SHOW_HIDDENPRINTS = 0,
		VV_HK_ADD_REAGENT = 0,
		VV_HK_ARMOR_MOD = 0,
		VV_HK_AUTO_RENAME = 0,
		VV_HK_OBSERVE_FOLLOW = 0,
		VV_HK_GET_MOVABLE = 0,
		VV_HK_ADD_REMOVE_FACTION = 0,
		VV_HK_GET_FACTIONS = 0,
		VV_HK_WEAKREF_RESOLVE = R_VAREDIT|R_DEV,
		VV_HK_ATOM_SAY = R_FUN,
		VV_HK_REMOVE_SPELL = R_FUN,
		VV_HK_GIVE_MOB_ACTION = R_FUN,
		VV_HK_REMOVE_MOB_ACTION = R_FUN,
		VV_HK_REGEN_ICONS_FULL = R_VAREDIT|R_DEV,
		VV_HK_BUILDMODE = R_ADMIN|R_SPAWN,
		VV_HK_GIVE_DIRECT_CONTROL = R_ADMIN,
		VV_HK_OFFER_GHOSTS = R_ADMIN,
		VV_HK_VIEW_PLANES = R_DEBUG,
		VV_HK_GIVE_ACCESS = R_ADMIN,
		VV_HK_GIVE_SPEECH_IMPEDIMENT = R_FUN,
		VV_HK_ADD_MOOD = R_FUN,
		VV_HK_REMOVE_MOOD = R_FUN,
		VV_HK_GIVE_HALLUCINATION = R_FUN,
		VV_HK_NAVIGATE_TO_MARKED_OBJECT = R_ADMIN,
		VV_HK_MARTIAL_ART = R_FUN,
		VV_HK_COPY_OUTFIT = R_SPAWN,
		VV_HK_TO_OUTFIT_EDITOR = R_VAREDIT|R_DEV,
		VV_HK_MOD_MUTATIONS = R_FUN,
		VV_HK_MOD_QUIRKS = R_FUN,
		VV_HK_MODIFY_BODYPART = R_FUN,
		VV_HK_MODIFY_ORGANS = R_FUN,
		VV_HK_TURN_INTO_MMI = R_FUN,
		VV_HK_SPACEVINE_PURGE = R_DEBUG,
		VV_HK_BEGIN_NARSIE_ROUNDEND = R_ADMIN,
	)
	for(var/action in actions)
		if(!href_list[action])
			continue
		if(istype(target) && !QDELETED(target) && (!actions[action] || check_rights(actions[action], FALSE, mob)))
			if(!istype(target, /datum/configuration))
				target.vv_do_topic(src, action)
		return TRUE
	return FALSE
