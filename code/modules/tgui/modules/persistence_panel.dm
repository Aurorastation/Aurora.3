/datum/tgui_module/persistence_panel
	var/list/objects_data = null
	var/list/records_data = null
	var/list/generics_data = null

/datum/tgui_module/persistence_panel/ui_interact(mob/user, var/datum/tgui/ui)
	if(!can_use_persistence_panel(user))
		return

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "PersistencePanel", "Persistence Panel", 900, 700)
		ui.open()

/datum/tgui_module/persistence_panel/ui_data(mob/user)
	var/list/data = list()
	data["status_initialized"] = SSpersistence.init_success
	data["map_supported"] = SSpersistence.map_supports_persistence
	data["saving_active"] = !SSpersistence.prevent_saving
	data["objects_tracked"] = length(SSpersistence.object_track_register)
	data["records_cached"] = SSpersistence.history_cache_count
	data["generics_cached"] = length(SSpersistence.generic_cache)
	data["is_admin"] = check_rights(R_ADMIN, 0, user)

	return data

/datum/tgui_module/persistence_panel/ui_static_data(mob/user)
	var/list/data = list()
	data["objects_loaded"] = !isnull(objects_data)
	data["records_loaded"] = !isnull(records_data)
	data["generics_loaded"] = !isnull(generics_data)
	data["objects"] = objects_data || list()
	data["records"] = records_data || list()
	data["generics"] = generics_data || list()

	return data

/datum/tgui_module/persistence_panel/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	// Instead of return TRUE for a regular update, return FALSE and call ui.send_update() before.
	// Returning TRUE will cause static_ui_data to be sent, which in this panel is costly.

	if(!can_use_persistence_panel(ui.user)) // Code behind permissions check
		return FALSE

	if(action == "toggle_saving") // Toggle persistence saving at round end
		if(!check_rights(R_ADMIN))
			return FALSE

		var/message = ""
		var/options = list()
		if(SSpersistence.prevent_saving)
			message = "The persistence subsystem will NOT save at the end of the round. Do you want to re-enable it?"
			options = list("Re-enable saving", "Cancel")
		else
			message = "The persistence subsystem will save at the end of the round. Do you want to prevent this? This can be un-done before the round ends."
			options = list("Prevent saving", "Cancel")

		var/confirm = tgui_alert(usr, message, "Toggle Persistence Saving", options)
		if(confirm == "Prevent saving")
			SSpersistence.prevent_saving = TRUE
			to_world(FONT_LARGE(EXAMINE_BLOCK_RED("Persistence saving at the end of the round has been [SPAN_BOLD(SPAN_WARNING("disabled"))] by an administrator.")))
			log_and_message_admins("has toggled persistence saving at round end, it is now disabled", usr)
		else if (confirm == "Re-enable saving")
			SSpersistence.prevent_saving = FALSE
			to_world(FONT_LARGE(EXAMINE_BLOCK_RED("Persistence saving at the end of the round has been [SPAN_BOLD(SPAN_GOOD("re-enabled"))] by an administrator.")))
			log_and_message_admins("has toggled persistence saving at round end, it is now re-enabled", usr)

		ui.send_update()
		return FALSE

	if(action == "load_tab")
		var/target_tab = params["tab"]
		if(target_tab == "Objects" && isnull(objects_data))
			objects_data = get_tracked_objects_data()
		else if(target_tab == "Records" && isnull(records_data))
			records_data = get_history_records_data()
		else if(target_tab == "Generics" && isnull(generics_data))
			generics_data = get_generic_records_data()
		else
			return FALSE
		return !QDELETED(ui)

	if(action == "refresh") // Tab-scoped data pull
		var/target_tab = params["tab"]
		if(target_tab == "Objects")
			objects_data = get_tracked_objects_data()
		else if(target_tab == "Records")
			records_data = get_history_records_data()
		else if(target_tab == "Generics")
			generics_data = get_generic_records_data()
		else
			if(!isnull(objects_data))
				objects_data = get_tracked_objects_data()
			if(!isnull(records_data))
				records_data = get_history_records_data()
			if(!isnull(generics_data))
				generics_data = get_generic_records_data()
		return !QDELETED(ui)

	if (action == "jump") // Object jump
		var/atom/target = locate(params["ref"])
		if(!target || !istype(target))
			to_chat(ui.user, SPAN_WARNING("Object can no longer be found."))
			return FALSE

		var/turf/T = get_turf(target)
		if(!T)
			to_chat(ui.user, SPAN_WARNING("Object can no longer be found."))
			return FALSE

		var/client/C = ui.user?.client
		if(!C)
			return FALSE
		if(!isghost(usr))
			C.admin_ghost()
		C.jumptocoord(T.x, T.y, T.z)
		return FALSE

	if(action == "edit") // Object VV
		var/client/C = ui.user?.client
		if(!C)
			return FALSE

		var/atom/target = locate(params["ref"])
		if(!target || !istype(target))
			to_chat(ui.user, SPAN_WARNING("object can no longer be found."))
			return FALSE

		C.debug_variables(target)
		return FALSE

	return FALSE

/datum/tgui_module/persistence_panel/proc/get_tracked_objects_data()
	var/list/objects = list()
	for(var/obj/track as anything in SSpersistence.object_track_register)
		CHECK_TICK
		var/turf/T = get_turf(track)
		objects += list(list(
			"ref" = REF(track), // Needed for VV action
			"type" = "[track.type]",
			"name" = track.name,
			"x" = T?.x || 0,
			"y" = T?.y || 0,
			"z" = T?.z || 0,
			"created_at" = track.persistent_objects_created_at,
			"expires_at" = track.persistent_objects_expires_at
		))
	return objects

/datum/tgui_module/persistence_panel/proc/get_history_records_data()
	var/list/history_types = typesof(/singleton/persistent_type/history) - list(/singleton/persistent_type/history, /singleton/persistent_type/history/character)
	var/list/records = list()

	for(var/type_path in history_types)
		CHECK_TICK
		var/singleton/persistent_type/history/type_instance = GET_SINGLETON(type_path)
		if(!type_instance)
			continue

		records += list(build_history_type_data(type_instance))

	return records

/datum/tgui_module/persistence_panel/proc/build_history_type_data(var/singleton/persistent_type/history/type_instance)
	return list(
		"type" = get_persistent_type_display_name(type_instance),
		"title" = type_instance.title,
		"description" = type_instance.description,
		"requires_attribute" = type_instance.requires_attribute,
		"attributes" = SSpersistence.historyGetPanelRecordsForType(type_instance)
	)

/datum/tgui_module/persistence_panel/proc/get_generic_records_data()
	var/list/generics = list()
	var/custom_types = typesof(/singleton/persistent_type/generic) - /singleton/persistent_type/generic

	for(var/type_path in custom_types)
		CHECK_TICK
		var/singleton/persistent_type/generic/type_instance = GET_SINGLETON(type_path)
		if(!type_instance)
			continue

		var/list/type_data = build_generic_type_data(type_instance)
		type_data["attributes"] = SSpersistence.genericGetPanelRecordsForType(type_instance)
		generics += list(type_data)

	return generics

/datum/tgui_module/persistence_panel/proc/build_generic_type_data(var/singleton/persistent_type/generic/type_instance)
	var/list/type_parts = return_typenames(type_instance.type)
	return list(
		"type" = type_parts[length(type_parts)],
		"title" = type_instance.title,
		"description" = type_instance.description,
		"requires_attribute" = type_instance.requires_attribute,
		"attributes" = list()
	)

/datum/tgui_module/persistence_panel/proc/get_persistent_type_display_name(var/singleton/persistent_type/type_instance)
	var/list/type_parts = return_typenames(type_instance.type)
	var/type_name = type_parts[length(type_parts)]
	if(istype(type_instance, /singleton/persistent_type/history/character))
		return "Character - [type_name]"

	return type_name

/datum/tgui_module/persistence_panel/proc/can_use_persistence_panel(var/mob/user)
	return check_rights(R_ADMIN|R_MOD|R_DEV, 0, user)
