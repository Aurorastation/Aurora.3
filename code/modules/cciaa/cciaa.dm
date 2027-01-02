/datum/admins/proc/create_admin_fax()
	set name = "Send Admin Fax"
	set desc = "Send a fax from Central Command."
	set category = "Special Verbs.Narration/Messaging"

	if (check_rights(R_ADMIN|R_CCIAA|R_FUN) || usr.client?.has_storyteller_access())
		var/list/faxes = list()
		for(var/obj/structure/machinery/photocopier/faxmachine/F in GLOB.allfaxes)
			faxes[F.department] = F

		if(!length(faxes))
			to_chat(usr, SPAN_WARNING("No valid fax machines located!"))
			return

		if (usr.client?.has_storyteller_access())
			to_chat(usr, SPAN_DANGER("CCIA NOTE: Remember that you should only interact via CentComm faxes as they relate to your current odyssey. For any questions, please consult CCIA via Discord."))

		var/department = tgui_input_list(usr, "Pick a fax machine.", "Send Admin Fax", faxes)
		var/obj/structure/machinery/photocopier/faxmachine/fax = faxes[department]
		if (!istype(fax))
			to_chat(usr, SPAN_WARNING("Couldn't find a fax machine to send this to!"))
			return

		//todo: sanitize
		var/input = tgui_input_text(usr, "Please enter a message to reply to via secure connection. BBCode and HTML allowed.", \
					"Outgoing message from Centcomm", "", MAX_BOOK_MESSAGE_LEN, TRUE)
		if (!input)
			to_chat(usr, SPAN_WARNING("Cancelled."))
			return

		var/customname = tgui_input_text(usr, "Pick a title for the report.", "Title")
		if (!customname)
			to_chat(usr, SPAN_WARNING("Cancelled."))
			return

		var/announce = tgui_alert(usr, "Do you wish to announce the fax being sent?", "Announce Fax", list("Yes", "No"))
		if(announce == "Yes")
			announce = TRUE

		// Create the reply message
		var/obj/item/paper/P = new /obj/item/paper(null) //hopefully the null loc won't cause trouble for us
		P.set_content("[SSatlas.current_map.boss_name] - [customname]", input)

		// Stamps
		var/image/stampoverlay = image('icons/obj/bureaucracy.dmi')
		stampoverlay.icon_state = "paper_stamp-cent"
		if(!P.stamped)
			P.stamped = new
		P.stamped += /obj/item/stamp
		P.AddOverlays(stampoverlay)
		P.stamps += "<HR><i>This paper has been stamped by the Central Command Bluespace Relay.</i>"

		if(fax.receivefax(P))
			if(announce == 1)
				command_announcement.Announce("A fax has been sent to the [department] fax machine.", "Fax Sent")
			to_chat(usr, SPAN_NOTICE("Message transmitted successfully."))
			log_and_message_admins("sent a fax message to the [department] fax machine. (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[fax.x];Y=[fax.y];Z=[fax.z]'>JMP</a>)")

			GLOB.sent_faxes += P
		else
			to_chat(usr, SPAN_WARNING("Message reply failed."))
			qdel(P)
		return
	else
		to_chat(usr, SPAN_WARNING("You do not have enough powers to do this."))
		return

/client/proc/check_fax_history()
	set name = "Check fax history"
	set desc = "Look up the faxes sent this round."
	set category = "Special Verbs.Narration/Messaging"

	if (check_rights(R_ADMIN|R_CCIAA|R_FUN) || usr.client?.has_storyteller_access())
		var/data = "<center><a href='byond://?_src_=holder;CentcommFaxReply=1'>Send New Fax</a></center>"
		data += "<hr>"
		data += "<center><b>Received Faxes:</b></center><br>"

		if (GLOB.arrived_faxes && GLOB.arrived_faxes.len)
			for (var/obj/item/item in GLOB.arrived_faxes)
				data += "[html_encode(item.name)] - <a href='byond://?AdminFaxView=[REF(item)]'>view message</a><br>"
		else
			data += "<center>No faxes have been received.</center>"

		data += "<hr><center><b>Sent Faxes:</b></center><br>"

		if (GLOB.sent_faxes && GLOB.sent_faxes.len)
			for (var/obj/item/item in GLOB.sent_faxes)
				data += "[html_encode(item.name)] - <a href='byond://?AdminFaxView=[REF(item)]'>view message</a><br>"
		else
			data += "<center>No faxes have been sent out.</center>"

		usr << browse("<HTML><HEAD><TITLE>Centcomm Fax History</TITLE></HEAD><BODY>[data]</BODY></HTML>", "window=Centcomm Fax History")
		return
	else
		to_chat(usr, SPAN_WARNING("You do not have enough powers to do this."))
		return


/// Display an archived fax or a single page of an archived bundle.
/client/proc/view_admin_fax(fax_reference, page_reference = null)
	if(!holder && !has_storyteller_access())
		return

	var/obj/item/fax = locate(fax_reference)
	if(QDELETED(fax) || (!(fax in GLOB.arrived_faxes) && !(fax in GLOB.sent_faxes)))
		to_chat(src, SPAN_WARNING("That fax is no longer available."))
		return

	var/obj/item/paper_bundle/bundle = fax
	if(!isnull(page_reference))
		var/page = text2num(page_reference)
		if(!istype(bundle) || !isnum(page) || page != round(page) || page < 1 || page > length(bundle.pages))
			return
		fax = bundle.pages[page]
	else if(istype(bundle))
		var/list/links = list()
		for(var/page in 1 to length(bundle.pages))
			var/obj/item/page_item = bundle.pages[page]
			links += "<a href='byond://?AdminFaxViewPage=[page];paper_bundle=[REF(bundle)]'>Page [page] - [html_encode(page_item.name)]</a>"
		src << browse(HTML_SKELETON(jointext(links, "<br>")), "window=FaxBundle")
		return

	if(QDELETED(fax))
		return
	if(istype(fax, /obj/item/paper))
		var/obj/item/paper/paper = fax
		paper.show_content(mob, TRUE)
	else if(istype(fax, /obj/item/photo))
		var/obj/item/photo/photo = fax
		photo.show(mob)
	else
		to_chat(src, SPAN_WARNING("This fax cannot be displayed."))

/client/proc/launch_ccia_shuttle()
	set name = "Launch CCIA Shuttle"
	set desc = "Launches the CCIA Shuttle."
	set category = "Special Verbs"

	var/datum/shuttle/autodock/ferry/S = SSshuttle.shuttles["SCC Shuttle"]
	S.launch(usr)
