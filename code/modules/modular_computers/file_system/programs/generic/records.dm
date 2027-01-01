/datum/computer_file/program/records
	filename = "employee_directory"
	filedesc = "Employee Directory"
	extended_desc = "Browse public employee information and access departmental records with an authorized ID."

	program_icon_state = "employment_record"
	program_key_icon_state = "lightblue_key"
	color = LIGHT_COLOR_BLUE
	available_on_ntnet = TRUE
	size = 6

	requires_ntnet = TRUE
	requires_ntnet_feature = NTNET_SYSTEMCONTROL
	requires_access_to_run = FALSE
	requires_access_to_download = FALSE
	usage_flags = PROGRAM_ALL_REGULAR | PROGRAM_STATIONBOUND
	tgui_id = "Records"

	var/records_type = 0
	var/edit_type = 0
	var/datum/record/general/active
	var/listener/record/rconsole/listener
	var/authenticated = FALSE
	var/authenticated_name
	var/authenticated_character_id
	var/default_screen = "Public"
	/// Viewer reference strings mapped to their independently loaded comment pages.
	var/list/comment_pages = list()
	var/list/medical_access = list(/datum/access/horizon/medical_equip::id, /datum/access/horizon/forensics_lockers::id, /datum/access/horizon/robotics::id, /datum/access/horizon/hop::id)
	var/list/security_access = list(/datum/access/horizon/security::id, /datum/access/horizon/forensics_lockers::id, /datum/access/horizon/lawyer::id, /datum/access/horizon/hop::id)
	var/list/employment_access = list(/datum/access/horizon/heads::id, /datum/access/horizon/lawyer::id, /datum/access/horizon/consular::id)
	var/typechoices = list(
		"physical_status" = list("Active", "*Deceased*", "*SSD*", "*Missing*", "Physically Unfit", "Disabled"),
		"criminal_status" = list("None", "*Arrest*", "Search", "Incarcerated", "Parolled", "Released"),
		"mental_status" = list("Stable", "*Insane*", "*Unstable*", "*Watch*"),
		"blood_type" = list("A-", "B-", "AB-", "O-", "A+", "B+", "AB+", "O+", "SBS")
	)

/datum/computer_file/program/records/New()
	. = ..()
	listener = new(src)

/datum/computer_file/program/records/Destroy()
	active = null
	clear_comment_page()
	QDEL_NULL(listener)
	. = ..()

/datum/computer_file/program/records/pai
	extended_desc = "This program is used to view crew records."
	usage_flags = PROGRAM_SILICON_PAI
	available_on_ntnet = FALSE

/datum/computer_file/program/records/proc/logout()
	authenticated = FALSE
	authenticated_name = null
	authenticated_character_id = null
	records_type = 0
	edit_type = 0
	clear_comment_page()

/datum/computer_file/program/records/proc/login(obj/item/card/id/id_card)
	logout()
	if(!istype(id_card) || !id_card.registered_name)
		return FALSE

	authenticated = TRUE
	authenticated_name = "[id_card.registered_name], [id_card.assignment]"
	authenticated_character_id = get_id_card_character_id(id_card)
	if(has_access(req_one_access = employment_access, accesses = id_card.access))
		records_type |= RECORD_GENERAL
		edit_type |= RECORD_GENERAL
	if(has_access(req_one_access = medical_access, accesses = id_card.access))
		records_type |= RECORD_MEDICAL
		edit_type |= RECORD_MEDICAL
	if(has_access(req_one_access = security_access, accesses = id_card.access))
		records_type |= RECORD_SECURITY
		edit_type |= RECORD_SECURITY
	return TRUE

/datum/computer_file/program/records/ui_data(mob/user)
	var/list/data = list(
		"activeview" = "list",
		"defaultview" = default_screen,
		"editingvalue" = ""
	)

	var/headerdata = get_header_data(data["_PC"])
	if(headerdata)
		data["_PC"] = headerdata

	data["authenticated"] = authenticated
	data["authenticated_name"] = authenticated_name
	if(!authenticated)
		return data

	data["canprint"] = !!(computer?.nano_printer)

	data["available_types"] = records_type
	data["editable"] = edit_type
	data["physical_status_options"] = typechoices["physical_status"]
	data["criminal_status_options"] = typechoices["criminal_status"]
	data["mental_status_options"] = typechoices["mental_status"]
	data["blood_type_options"] = typechoices["blood_type"]
	data["medical_options"] = typechoices["medical"]
	var/datum/record_comment_page/comment_page = get_comment_page(user)
	data["record_comments"] = list()
	data["record_comments_type"] = comment_page.record_type
	data["record_comments_page"] = comment_page.page
	data["record_comments_total"] = comment_page.total
	data["record_comments_page_size"] = RECORD_COMMENT_PAGE_SIZE
	data["record_comments_loading"] = comment_page.loading
	data["record_comments_error"] = comment_page.error
	for(var/datum/record/record_comment/record_comment in comment_page.results)
		var/list/comment_data = record_comment.Listify(decode_html = TRUE)
		comment_data["editable"] = can_modify_comment(record_comment)
		data["record_comments"] += list(comment_data)
	data["allrecords"] = list()
	data["allrecords_locked"] = list()
	for(var/tR in sortRecord(SSrecords.records))
		var/datum/record/general/R = tR
		data["allrecords"] += list(list(
			"id" = R.id,
			"name" = R.name,
			"rank" = R.rank,
			"has_notes" = (records_type & RECORD_GENERAL) ? html_decode(R.notes) : "",
			"fingerprint" = (records_type & RECORD_SECURITY) ? R.fingerprint : "",
			"dna" = (records_type & RECORD_MEDICAL) && R.medical ? R.medical.blood_dna : ""
		))

	if(active)
		data["front"] = icon2base64(active.photo_front)
		data["side"] = icon2base64(active.photo_side)
		data["active"] = list(
			"id" = active.id,
			"name" = active.name,
			"rank" = active.rank,
			"age" = active.age,
			"sex" = active.sex,
			"species" = active.species,
			"physical_status" = active.physical_status
		)
		if(records_type & RECORD_GENERAL)
			data["active"] += list(
				"citizenship" = active.citizenship,
				"religion" = active.religion,
				"employer" = active.employer,
				"notes" = html_decode(active.notes),
				"notes_html" = active.notes_as_paper_html(),
				"ccia_notes" = active.ccia_record,
				"ccia_actions" = active.ccia_actions
			)
		if(records_type & RECORD_SECURITY)
			data["active"]["fingerprint"] = active.fingerprint
			data["active"]["security"] = active.security?.Listify(excluded = list("comments"), decode_html = TRUE)
		if(records_type & RECORD_MEDICAL)
			data["active"]["mental_status"] = active.mental_status
			data["active"]["medical"] = active.medical?.Listify(excluded = list("comments"), decode_html = TRUE)
	else
		data["active"] = null
	return data

/datum/computer_file/program/records/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "login")
		var/obj/item/card/id/id_card = usr.GetIdCard()
		if(!login(id_card))
			to_chat(usr, SPAN_WARNING("Login failed: unable to scan a registered ID."))
		. = TRUE

	if(action == "logout")
		logout()
		active = null
		. = TRUE

	if(!authenticated)
		return

	var/datum/record_comment_page/comment_page = get_comment_page(ui.user)
	switch(action)
		if("setactive")
			active = SSrecords.find_record("id", params["setactive"])
			clear_comment_page()
			. = TRUE

		if("loadcomments")
			var/record_type = params["record_type"]
			if(active && can_view_comments(record_type))
				request_comment_page(comment_page, record_type, 1)
			. = TRUE

		if("commentpage")
			var/record_type = params["record_type"]
			var/new_page = text2num(params["page"])
			if(active && can_view_comments(record_type) && new_page >= 1)
				request_comment_page(comment_page, record_type, new_page, TRUE)
			. = TRUE

		//Key is the variable we want to edit. Value is what we set it to.
		if("editrecord")
			if(!active)
				return
			var/datum/record/record_to_edit = active
			var/key = params["key"]
			var/value = sanitize(params["value"], encode = 0, extra = 0)
			var/record_type = params["record_type"]
			if(record_type)
				if(!(record_type in list("security", "medical")))
					return
				record_to_edit = active.vars[record_type]
			if(record_to_edit && canEdit(key, record_type))
				if(isnum(record_to_edit.vars[key]))
					value = text2num(value)
				record_to_edit.vars[key] = value
				SSrecords.onModify(active)
				. = TRUE

		if("deleterecord")
			if(active && canEdit("name"))
				var/datum/record/general/selected_record = active
				var/confirm = tgui_alert(usr, "Are you sure you want to delete this record?", "Confirm Deletion", list("No", "Yes"))
				if(confirm == "Yes" && !QDELETED(selected_record) && active == selected_record && authenticated && canEdit("name"))
					SSrecords.remove_record(selected_record)
					active = null
				. = TRUE

		if("newrecord")
			if(edit_type & RECORD_GENERAL)
				clear_comment_page()
				active = new /datum/record/general()
				SSrecords.add_record(active)
				. = TRUE

		if("addcomment")
			var/record_type = params["record_type"]
			if(!active || !can_manage_comments(record_type))
				return
			var/datum/record/general/selected_record = active
			var/comment_text = tgui_input_text(usr, "Enter the new comment.", "[capitalize(record_type)] Record Comment", multiline = TRUE, encode = FALSE)
			comment_text = sanitize(comment_text, MAX_MESSAGE_LEN, encode = 0, extra = 0)
			if(!comment_text || QDELETED(comment_page) || active != selected_record || !can_manage_comments(record_type))
				return
			var/datum/record/record_comment/record_comment = selected_record.add_comment(record_type, comment_text, authenticated_name, usr.ckey, authenticated_character_id)
			if(selected_record.character_id && !record_comment.db_id)
				to_chat(usr, SPAN_WARNING("The comment was added for this round, but could not be saved to the persistent database."))
			if(record_comment.db_id)
				request_comment_page(comment_page, record_type, 1, TRUE)
			else
				comment_page.request_id++
				QDEL_LIST(comment_page.results)
				comment_page.record = selected_record
				comment_page.record_type = record_type
				load_round_comment_page(comment_page, record_type, 1)
				comment_page.loading = FALSE
				comment_page.loaded = TRUE
			. = TRUE

		if("editcomment")
			var/record_type = params["record_type"]
			if(!active || !can_manage_comments(record_type))
				return
			var/datum/record/general/selected_record = active
			var/datum/record/record_comment/record_comment = find_comment(comment_page, record_type, params["comment_id"])
			if(!can_modify_comment(record_comment))
				return
			var/comment_text = tgui_input_text(usr, "Edit this comment.", "[capitalize(record_type)] Record Comment", default = html_decode(record_comment.comment), multiline = TRUE, encode = FALSE)
			comment_text = sanitize(comment_text, MAX_MESSAGE_LEN, encode = 0, extra = 0)
			if(!comment_text || active != selected_record || !can_manage_comments(record_type) || record_comment != find_comment(comment_page, record_type, params["comment_id"]) || !can_modify_comment(record_comment))
				return
			var/old_comment = record_comment.comment
			var/old_updated_by = record_comment.updated_by
			var/old_updated_at = record_comment.updated_at
			record_comment.comment = comment_text
			record_comment.updated_by = usr.ckey
			record_comment.updated_at = "[time2text(world.realtime, "DDD MMM DD hh:mm:ss")], [GLOB.game_year]"
			if(record_comment.db_id && !record_comment.save_to_db())
				record_comment.comment = old_comment
				record_comment.updated_by = old_updated_by
				record_comment.updated_at = old_updated_at
				to_chat(usr, SPAN_WARNING("The comment could not be saved to the persistent database."))
				return
			var/datum/record/record_comment/round_comment = find_round_comment(record_type, record_comment.id)
			if(round_comment && round_comment != record_comment)
				round_comment.comment = record_comment.comment
				round_comment.updated_by = record_comment.updated_by
				round_comment.updated_at = record_comment.updated_at
			. = TRUE

		if("deletecomment")
			var/record_type = params["record_type"]
			if(!active || !can_manage_comments(record_type))
				return
			var/datum/record/record_comment/record_comment = find_comment(comment_page, record_type, params["comment_id"])
			if(!can_modify_comment(record_comment) || tgui_alert(usr, "Delete this record comment?", "Delete Comment", list("Cancel", "Delete")) != "Delete")
				return
			if(!active || !can_manage_comments(record_type) || record_comment != find_comment(comment_page, record_type, params["comment_id"]) || !can_modify_comment(record_comment))
				return
			if(record_comment.db_id && !record_comment.delete_from_db(usr.ckey))
				to_chat(usr, SPAN_WARNING("The comment could not be deleted from the persistent database."))
				return
			var/datum/record/record_comment/round_comment = find_round_comment(record_type, record_comment.id)
			if(round_comment)
				var/list/round_comments = active.get_comments(record_type)
				round_comments -= round_comment
			comment_page.results -= record_comment
			if(round_comment && round_comment != record_comment)
				qdel(round_comment)
			qdel(record_comment)
			comment_page.total = max(0, comment_page.total - 1)
			if(active.character_id)
				request_comment_page(comment_page, record_type, comment_page.page, TRUE)
			. = TRUE

		if("print")
			if(!active)
				return
			if(!computer?.nano_printer)
				to_chat(usr, SPAN_WARNING("No printer is installed in this device."))
				return TRUE

			var/print_scope = params["scope"] || "all"
			var/list/excluded = list()
			var/print_title = "Employee Record ([active.name])"
			switch(print_scope)
				if("public")
					excluded += active.advanced_fields
					excluded += "notes"
					excluded += "comments"
					excluded += "security"
					excluded += "fingerprint"
					excluded += "medical"
					excluded += "mental_status"
					print_title = "Employee Public Record ([active.name])"
				if("employment")
					if(!(records_type & RECORD_GENERAL))
						return
					excluded += "security"
					excluded += "fingerprint"
					excluded += "medical"
					excluded += "mental_status"
					print_title = "Employee Employment Record ([active.name])"
				if("security")
					if(!(records_type & RECORD_SECURITY))
						return
					excluded += active.advanced_fields
					excluded += "notes"
					excluded += "comments"
					excluded += "medical"
					excluded += "mental_status"
					print_title = "Employee Security Record ([active.name])"
				if("medical")
					if(!(records_type & RECORD_MEDICAL))
						return
					excluded += active.advanced_fields
					excluded += "notes"
					excluded += "comments"
					excluded += "security"
					excluded += "fingerprint"
					print_title = "Employee Medical Record ([active.name])"
				if("all")
					if(!(records_type & RECORD_GENERAL))
						excluded += active.advanced_fields
						excluded += "notes"
						excluded += "comments"
					if(!(records_type & RECORD_SECURITY))
						excluded += "security"
						excluded += "fingerprint"
					if(!(records_type & RECORD_MEDICAL))
						excluded += "medical"
						excluded += "mental_status"
				else
					return

			var/out = active.Printify(excluded)
			if(print_scope == "all")
				INVOKE_ASYNC(src, PROC_REF(print_all_records), out, print_title, active, records_type, usr)
				return TRUE
			if(print_scope != "public" && comment_page.loaded && comment_page.record == active && can_view_comments(comment_page.record_type) && print_scope == comment_page.record_type)
				out += format_printed_comments(comment_page.record_type, comment_page.results, comment_page.page, comment_page.total)
			if(!computer.nano_printer.print_text(out, print_title))
				to_chat(usr, SPAN_WARNING("The printer could not complete the print job. Check that it is enabled, functional, and has paper."))
			return TRUE

/datum/computer_file/program/records/proc/format_printed_comments(var/record_type, var/list/comments, var/page, var/total)
	var/total_pages = max(1, CEILING(total, RECORD_COMMENT_PAGE_SIZE) / RECORD_COMMENT_PAGE_SIZE)
	. = "<center><h3>[capitalize(record_type)] Comments (Page [page] of [total_pages])</h3></center>"
	if(!length(comments))
		. += "No comments found.<br>"
		return
	var/first_comment = TRUE
	for(var/datum/record/record_comment/record_comment in comments)
		if(!first_comment)
			. += "<hr>"
		. += "[record_comment.as_html()]<br>"
		first_comment = FALSE

/datum/computer_file/program/records/proc/print_all_records(var/record_contents, var/print_title, var/datum/record/general/printed_record, var/record_access, var/mob/user)
	var/list/comment_types = list()
	if(record_access & RECORD_GENERAL)
		comment_types += "employment"
	if(record_access & RECORD_SECURITY)
		comment_types += "security"
	if(record_access & RECORD_MEDICAL)
		comment_types += "medical"

	for(var/record_type in comment_types)
		var/list/result
		var/delete_comments = FALSE
		if(printed_record.character_id)
			result = load_record_comment_page(printed_record.character_id, record_type, 1, printed_record.get_comments(record_type))
			delete_comments = !result["error"]
		if(!result || result["error"])
			var/list/failed_comments = result?["comments"]
			QDEL_LIST(failed_comments)
			var/list/round_comments = printed_record.get_comments(record_type)
			var/list/page_comments = list()
			var/round_total = length(round_comments)
			var/page_end = min(round_total, RECORD_COMMENT_PAGE_SIZE)
			for(var/position = 1, position <= page_end, position++)
				page_comments += round_comments[round_total - position + 1]
			result = list(
				"comments" = page_comments,
				"page" = 1,
				"total" = round_total
			)
		var/list/printed_comments = result["comments"]
		record_contents += format_printed_comments(record_type, printed_comments, result["page"], result["total"])
		if(delete_comments)
			QDEL_LIST(printed_comments)

	if(!computer?.nano_printer)
		to_chat(user, SPAN_WARNING("No printer is installed in this device."))
		return
	if(!computer.nano_printer.print_text(record_contents, print_title))
		to_chat(user, SPAN_WARNING("The printer could not complete the print job. Check that it is enabled, functional, and has paper."))

/datum/computer_file/program/records/proc/canEdit(key, record_type)
	if(record_type == "security")
		return (key in list("criminal", "crimes", "notes")) && !!(edit_type & RECORD_SECURITY)
	if(record_type == "medical")
		return (key in list("blood_type", "blood_dna", "notes")) && !!(edit_type & RECORD_MEDICAL)

	switch(key)
		if("fingerprint")
			return !!(edit_type & RECORD_SECURITY)
		if("physical_status")
			return !!((edit_type & RECORD_MEDICAL) || (edit_type & RECORD_GENERAL))
		if("mental_status")
			return !!(edit_type & RECORD_MEDICAL)
		if("species")
			return !!((edit_type & RECORD_MEDICAL) || (edit_type & RECORD_GENERAL))
		if("name", "age", "sex", "rank", "citizenship", "religion", "employer", "notes")
			return !!(edit_type & RECORD_GENERAL)
	return FALSE

/datum/computer_file/program/records/proc/can_manage_comments(var/record_type)
	switch(record_type)
		if("employment")
			return !!(edit_type & RECORD_GENERAL)
		if("medical")
			return !!(edit_type & RECORD_MEDICAL)
		if("security")
			return !!(edit_type & RECORD_SECURITY)
	return FALSE

/datum/computer_file/program/records/proc/can_view_comments(var/record_type)
	switch(record_type)
		if("employment")
			return !!(records_type & RECORD_GENERAL)
		if("medical")
			return !!(records_type & RECORD_MEDICAL)
		if("security")
			return !!(records_type & RECORD_SECURITY)
	return FALSE

/datum/computer_file/program/records/proc/can_modify_comment(var/datum/record/record_comment/record_comment)
	if(!record_comment || !authenticated_character_id)
		return FALSE
	var/datum/record/record_comment/round_comment = find_round_comment(record_comment.record_type, record_comment.id)
	return round_comment?.creator_character_id == authenticated_character_id

/datum/computer_file/program/records/proc/get_comment_page(mob/user)
	var/viewer_ref = REF(user)
	if(!comment_pages[viewer_ref])
		comment_pages[viewer_ref] = new /datum/record_comment_page()
	return comment_pages[viewer_ref]

/datum/computer_file/program/records/proc/clear_comment_page()
	QDEL_LIST_ASSOC_VAL(comment_pages)

/datum/computer_file/program/records/proc/request_comment_page(datum/record_comment_page/comment_page, record_type, page, force = FALSE)
	if(QDELETED(comment_page) || !active || !can_view_comments(record_type))
		return
	if(!force && (comment_page.loaded || comment_page.loading) && comment_page.record == active && comment_page.record_type == record_type && comment_page.page == page)
		return

	comment_page.request_id++
	QDEL_LIST(comment_page.results)
	comment_page.record = active
	comment_page.record_type = record_type
	comment_page.page = max(1, round(page))
	comment_page.total = 0
	comment_page.loading = TRUE
	comment_page.error = FALSE
	comment_page.loaded = FALSE
	if(!active.character_id)
		load_round_comment_page(comment_page, record_type, comment_page.page)
		comment_page.loading = FALSE
		comment_page.loaded = TRUE
		return
	INVOKE_ASYNC(src, PROC_REF(async_load_comment_page), comment_page, comment_page.request_id)

/datum/computer_file/program/records/proc/async_load_comment_page(datum/record_comment_page/comment_page, request_id)
	var/datum/record/general/selected_record = comment_page.record
	var/record_type = comment_page.record_type
	var/page = comment_page.page
	var/list/result = load_record_comment_page(selected_record.character_id, record_type, page, selected_record.get_comments(record_type))
	if(QDELETED(src) || QDELETED(comment_page) || request_id != comment_page.request_id || active != selected_record)
		var/list/stale_comments = result["comments"]
		QDEL_LIST(stale_comments)
		return
	if(result["error"])
		var/list/failed_comments = result["comments"]
		QDEL_LIST(failed_comments)
		load_round_comment_page(comment_page, record_type, page)
		comment_page.error = TRUE
	else
		comment_page.results = result["comments"]
		comment_page.page = result["page"]
		comment_page.total = result["total"]
		comment_page.error = FALSE
	comment_page.loading = FALSE
	comment_page.loaded = TRUE
	SStgui.update_uis(computer)

/datum/computer_file/program/records/proc/load_round_comment_page(datum/record_comment_page/comment_page, record_type, page)
	var/list/round_comments = active?.get_comments(record_type)
	comment_page.total = length(round_comments)
	var/total_pages = max(1, CEILING(comment_page.total, RECORD_COMMENT_PAGE_SIZE) / RECORD_COMMENT_PAGE_SIZE)
	comment_page.page = clamp(round(page), 1, total_pages)
	var/start = ((comment_page.page - 1) * RECORD_COMMENT_PAGE_SIZE) + 1
	var/end = min(comment_page.total, start + RECORD_COMMENT_PAGE_SIZE - 1)
	for(var/position = start, position <= end, position++)
		var/datum/record/record_comment/record_comment = round_comments[comment_page.total - position + 1]
		comment_page.results += record_comment.copy_comment()

/datum/computer_file/program/records/proc/find_comment(datum/record_comment_page/comment_page, record_type, comment_id)
	if(QDELETED(comment_page) || comment_page.record_type != record_type || comment_page.record != active)
		return
	for(var/datum/record/record_comment/record_comment in comment_page.results)
		if(record_comment.id == comment_id && record_comment.record_type == record_type)
			return record_comment

/datum/computer_file/program/records/proc/find_round_comment(var/record_type, var/comment_id)
	for(var/datum/record/record_comment/record_comment in active?.get_comments(record_type))
		if(record_comment.id == comment_id)
			return record_comment

/// A viewer's comment page. Cached comments are copies owned by this datum.
/datum/record_comment_page
	var/datum/record/general/record
	var/record_type
	var/list/datum/record/record_comment/results = list()
	var/page = 1
	var/total = 0
	var/loading = FALSE
	var/error = FALSE
	var/loaded = FALSE
	var/request_id = 0

/datum/record_comment_page/Destroy()
	QDEL_LIST(results)
	record = null
	return ..()

/*
 * Listener for record changes
 */

/listener/record/rconsole/on_delete(var/datum/record/r)
	. = FALSE
	var/datum/computer_file/program/records/t = target
	if(istype(t))
		if(t.active == r)
			t.active = null
			t.clear_comment_page()
			. = TRUE
		if(.)
			SStgui.update_uis(t.computer)

/listener/record/rconsole/on_modify(var/datum/record/r)
	var/datum/computer_file/program/records/t = target
	if(istype(t))
		if(t.active == r)
			SStgui.update_uis(t.computer)
