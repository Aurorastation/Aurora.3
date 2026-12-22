/obj/structure/machinery/computer/telecomms/traffic
	name = "telecommunications traffic control"
	icon_screen = "computer_generic"
	icon_keyboard = "green_key"
	icon_keyboard_emis = "green_key_mask"
	light_color = LIGHT_COLOR_GREEN
	req_access = list(/datum/access/horizon/tcomsat::id)

	/// Network probed by this console. Map variants can choose another network.
	var/network = "tcommsat"
	/// Servers found by the latest scan.
	var/list/obj/structure/machinery/telecomms/server/servers
	/// Editor feedback is kept for the operator who ran the action.
	var/list/feedback_by_user

/obj/structure/machinery/computer/telecomms/traffic/attack_hand(mob/user)
	. = ..()
	if(stat & (BROKEN|NOPOWER))
		return
	ui_interact(user)

/obj/structure/machinery/computer/telecomms/traffic/attack_ai(mob/user)
	if(ai_can_interact(user) && !(stat & (BROKEN|NOPOWER)))
		ui_interact(user)

/obj/structure/machinery/computer/telecomms/traffic/ui_interact(mob/user, datum/tgui/ui)
	if(!servers && (allowed(user) || emagged))
		scan_network()
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "TelecommsTrafficControl", "Telecommunications Traffic Control")
		ui.open()

/obj/structure/machinery/computer/telecomms/traffic/ui_close(mob/user)
	LAZYREMOVE(feedback_by_user, REF(user))
	return ..()

/obj/structure/machinery/computer/telecomms/traffic/proc/scan_network()
	servers = list()
	for(var/obj/structure/machinery/telecomms/server/server in range(25, src))
		if(server.network == network)
			servers += server

/obj/structure/machinery/computer/telecomms/traffic/proc/server_available(obj/structure/machinery/telecomms/server/server)
	return !QDELETED(server) && server.network == network && server.z == z && get_dist(src, server) <= 25

/obj/structure/machinery/computer/telecomms/traffic/ui_data(mob/user)
	if(!(allowed(user) || emagged))
		return list("authorized" = FALSE)

	var/list/server_data = list()
	for(var/obj/structure/machinery/telecomms/server/server as anything in servers)
		if(!server_available(server))
			continue
		var/list/frequencies = server.ntsl_test_frequencies()
		if(!length(frequencies))
			continue
		server_data += list(list(
			"ref" = REF(server),
			"id" = server.id,
			"online" = server.use_power && !(server.stat & BROKEN),
			"source" = server.rawcode,
			"revision" = server.ntsl_revision,
			"enabled" = server.autoruncode,
			"error" = server.ntsl_error,
			"frequencies" = frequencies,
		))
	return list(
		"authorized" = TRUE,
		"network" = network,
		"servers" = server_data,
		"feedback" = LAZYACCESS(feedback_by_user, REF(user)),
	)

/obj/structure/machinery/computer/telecomms/traffic/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	if((stat & (BROKEN|NOPOWER)) || !(allowed(user) || emagged))
		return FALSE

	if(action == "open_reference")
		if(!GLOB.ntsl_script_reference)
			GLOB.ntsl_script_reference = new
		GLOB.ntsl_script_reference.ui_interact(user)
		return TRUE

	if(action == "scan")
		var/requested_network = params["network"]
		if(istext(requested_network))
			requested_network = trim(requested_network)
			if(!length(requested_network) || length(requested_network) > 15)
				return FALSE
			network = requested_network
		LAZYREMOVE(feedback_by_user, REF(user))
		scan_network()
		return TRUE

	var/obj/structure/machinery/telecomms/server/server
	for(var/obj/structure/machinery/telecomms/server/candidate as anything in servers)
		if(server_available(candidate) && REF(candidate) == params["server"])
			server = candidate
			break
	if(!server || !length(server.ntsl_test_frequencies()))
		return FALSE
	switch(action)
		if("save", "test")
			var/source = params["source"]
			if(!istext(source))
				return FALSE
			if(length(source) > NTSL_MAX_SOURCE)
				return editor_feedback(user, server, "error", "The script exceeds [NTSL_MAX_SOURCE] bytes.")
			if(action == "test" || length(source))
				if(TIMER_COOLDOWN_RUNNING(user, "ntsl_compile"))
					return editor_feedback(user, server, "error", "Wait half a second between previews and saves.")
				TIMER_COOLDOWN_START(user, "ntsl_compile", 0.5 SECONDS)
			if(action == "test")
				return test_ntsl(user, server, source, params)
			if(server.ntsl_revision != params["revision"])
				return editor_feedback(user, server, "error", "The saved script changed. Reload it before saving your draft.")
			var/error = server.set_ntsl_code(source)
			if(error)
				return editor_feedback(user, server, "error", error)
			audit_ntsl(user, server, length(source) ? "saved the script" : "removed the script")
			return editor_feedback(user, server, "success", length(source) ? "Script compiled and saved." : "Script removed.")
		if("set_enabled")
			if(!length(server.rawcode) || server.ntsl_revision != params["revision"])
				return editor_feedback(user, server, "error", "Reload the saved script before changing signal execution.")
			if(!(params["enabled"] in list(TRUE, FALSE)))
				return FALSE
			if(server.autoruncode == params["enabled"])
				return FALSE
			server.autoruncode = params["enabled"]
			audit_ntsl(user, server, server.autoruncode ? "enabled execution" : "paused execution")
			return editor_feedback(user, server, "success", server.autoruncode ? "Signal execution enabled." : "Signal execution paused.")
		if("clear_memory")
			if(server.ntsl_memory != "{}")
				server.ntsl_memory = "{}"
				audit_ntsl(user, server, "cleared script memory")
			return editor_feedback(user, server, "success", "Script memory cleared.")
	return FALSE

/obj/structure/machinery/computer/telecomms/traffic/proc/audit_ntsl(mob/user, obj/structure/machinery/telecomms/server/server, action)
	log_admin_private("NTSL: [key_name(user)] [action] on [server.type] ([server.x],[server.y],[server.z]), revision [server.ntsl_revision], enabled [server.autoruncode], console emagged [emagged].")

/obj/structure/machinery/computer/telecomms/traffic/proc/editor_feedback(mob/user, obj/structure/machinery/telecomms/server/server, kind, message, list/preview)
	LAZYSET(feedback_by_user, REF(user), list("server" = REF(server), "kind" = kind, "message" = message, "preview" = preview))
	return TRUE

/obj/structure/machinery/computer/telecomms/traffic/proc/test_ntsl(mob/user, obj/structure/machinery/telecomms/server/server, source, list/params)
	var/message = params["message"]
	if(!istext(message) || !length(message) || length(message) >= MAX_MESSAGE_LEN)
		return editor_feedback(user, server, "error", "Enter a test message within the radio message limit.")
	var/frequency = server.ntsl_frequency(params["frequency"])
	if(!frequency || (length(server.freq_listening) && !(frequency in server.freq_listening)))
		return editor_feedback(user, server, "error", "The server does not handle that test frequency.")

	var/datum/signal/subspace/vocal/signal = new(server, frequency, WEAKREF(user), GLOB.all_languages[LANGUAGE_TCB], html_encode(message), "says")
	var/list/result = server.evaluate_ntsl(signal, source)
	if(!result?["ok"])
		return editor_feedback(user, server, "error", result?["error"] || "The NTSL interpreter is unavailable.")
	var/list/output = result["signal"]
	var/list/broadcasts = result["broadcasts"]
	var/list/preview = list(
		"passed" = output["pass"] && length(output["content"]),
		"frequency" = output["freq"],
		"source" = output["source"],
		"content" = output["content"],
		"broadcasts" = length(broadcasts),
	)
	return editor_feedback(user, server, "test", "Test completed.", preview)

/obj/structure/machinery/computer/telecomms/traffic/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(attacking_item.use_tool(src, user, 20, volume = 50))
			if (src.stat & BROKEN)
				to_chat(user, SPAN_NOTICE("The broken glass falls out."))
				var/obj/structure/computerframe/A = new /obj/structure/computerframe( src.loc )
				new /obj/item/material/shard( src.loc )
				var/obj/item/circuitboard/comm_traffic/M = new /obj/item/circuitboard/comm_traffic( A )
				for (var/obj/C in src)
					C.forceMove(src.loc)
				A.circuit = M
				A.state = 3
				A.icon_state = "3"
				A.anchored = 1
				qdel(src)
			else
				to_chat(user, SPAN_NOTICE("You disconnect the monitor."))
				var/obj/structure/computerframe/A = new /obj/structure/computerframe( src.loc )
				var/obj/item/circuitboard/comm_traffic/M = new /obj/item/circuitboard/comm_traffic( A )
				for (var/obj/C in src)
					C.forceMove(src.loc)
				A.circuit = M
				A.state = 4
				A.icon_state = "4"
				A.anchored = 1
				qdel(src)
	SStgui.update_uis(src)
	return

/obj/structure/machinery/computer/telecomms/traffic/emag_act(var/remaining_charges, var/mob/user)
	if(!emagged)
		playsound(src.loc, 'sound/effects/sparks4.ogg', 75, 1)
		emagged = 1
		to_chat(user, SPAN_NOTICE("You disable the security protocols."))
		SStgui.update_uis(src)
		return 1

/// Read-only popup. The editor has a different UI host so both windows can stay open.
GLOBAL_DATUM(ntsl_script_reference, /datum/ntsl_script_reference)

/datum/ntsl_script_reference/ui_state(mob/user)
	return GLOB.always_state

/datum/ntsl_script_reference/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NtslScriptReference", "NTSL Script Reference")
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/ntsl_script_reference/ui_static_data(mob/user)
	var/list/languages = list()
	for(var/key in GLOB.ntsl_languages)
		var/name = GLOB.ntsl_languages[key]
		var/datum/language/language = GLOB.all_languages[name]
		languages[key] = list("name" = name, "assignable" = !!(language?.flags & TCOMSSIM))
	return list("reference" = list(
		"channels" = GLOB.ntsl_channels,
		"languages" = languages,
	))
