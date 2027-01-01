// Returns which access is relevant to passed network. Used by the program.
/proc/get_camera_access(var/network)
	if(!network)
		return FALSE

	. = SSatlas.current_map.get_network_access(network)
	if (.)
		return

	switch(network)
		if(NETWORK_THUNDER, NETWORK_NEWS, NETWORK_EXPEDITION)
			return FALSE
		if(NETWORK_REACTOR,NETWORK_ENGINEERING,NETWORK_ENGINEERING_OUTPOST,NETWORK_ALARM_ATMOS,NETWORK_ALARM_FIRE,NETWORK_ALARM_POWER)
			return /datum/access/horizon/engine::id
		if(NETWORK_MEDICAL)
			return /datum/access/horizon/medical::id
		if(NETWORK_SECURITY)
			return /datum/access/horizon/security::id
		if(NETWORK_RESEARCH,NETWORK_RESEARCH_OUTPOST)
			return /datum/access/horizon/research::id
		if(NETWORK_MINE,NETWORK_SUPPLY,NETWORK_CIVILIAN_WEST,NETWORK_EXPEDITION,NETWORK_CALYPSO,NETWORK_POD)
			return /datum/access/horizon/mailsorting::id // Cargo office - all cargo staff should have access here.
		if(NETWORK_COMMAND,NETWORK_TELECOM,NETWORK_CIVILIAN_EAST,NETWORK_CIVILIAN_MAIN,NETWORK_CIVILIAN_SURFACE, NETWORK_SERVICE, NETWORK_FIRST_DECK, NETWORK_SECOND_DECK, NETWORK_THIRD_DECK, NETWORK_INTREPID)
			return /datum/access/horizon/heads::id
		if(NETWORK_CRESCENT,NETWORK_ERT)
			return /datum/access/centcomm/cent_specops::id
		if(NETWORK_CRYO_OUTPOST)
			return /datum/access/away/cryo_outpost_access::id

	return /datum/access/horizon/security::id // Default for all other networks

/datum/computer_file/program/camera_monitor
	filename = "cammon"
	filedesc = "Camera Monitoring"
	program_icon_state = "cameras"
	program_key_icon_state = "yellow_key"
	extended_desc = "This program allows remote access to station's camera system. Some camera networks may have additional access requirements."
	size = 12
	available_on_ntnet = TRUE
	requires_ntnet = TRUE
	required_access_download = /datum/access/horizon/heads::id
	color = LIGHT_COLOR_ORANGE
	usage_flags = PROGRAM_CONSOLE | PROGRAM_LAPTOP
	tgui_id = "CameraMonitoring"
	/// Each open TGUI has its own selection, including on shared consoles.
	var/list/atom/movable/screen/map_view/camera/feeds = list()
	/// Dedicated monitors are wired NTNet endpoints without a modular computer.
	var/obj/structure/machinery/computer/security/console

/datum/computer_file/program/camera_monitor/Destroy()
	clear_feeds()
	console = null
	return ..()

/datum/computer_file/program/camera_monitor/ui_host()
	if(console)
		return console
	return ..()

/datum/computer_file/program/camera_monitor/background_program()
	. = ..()
	clear_feeds()

/datum/computer_file/program/camera_monitor/kill_program(forced)
	. = ..()
	clear_feeds()

/datum/computer_file/program/camera_monitor/proc/clear_feeds()
	for(var/datum/tgui/ui as anything in feeds.Copy())
		close_feed(ui)

/datum/computer_file/program/camera_monitor/proc/close_feed(datum/tgui/ui)
	SIGNAL_HANDLER
	UnregisterSignal(ui, list(COMSIG_QDELETING, COMSIG_TGUI_NOT_INTERACTIVE))
	var/atom/movable/screen/map_view/camera/feed = feeds[ui]
	feeds -= ui
	qdel(feed)

/datum/computer_file/program/camera_monitor/ui_data(mob/user)
	var/list/data = initial_data()
	var/list/networks = available_networks(user)
	var/datum/tgui/ui = SStgui.get_open_ui(user, console || computer)
	var/atom/movable/screen/map_view/camera/feed = feeds[ui]
	if(feed && (feed.viewer != user || !(feed.network in networks)))
		close_feed(ui)
		feed = null

	if(feed?.camera)
		if(!can_watch(ui, feed.camera, feed.network))
			feed.set_camera(null)
		else
			feed.refresh(ui)

	// TGUI merges partial updates, so explicitly clear stale selections.
	data["networks"] = networks
	data["current_network"] = feed?.network
	data["cameras"] = feed ? GLOB.camera_repository.cameras_in_network(feed.network) : null
	data["current_camera"] = feed?.camera?.nano_structure()
	data["camera_map"] = feed?.camera ? feed.assigned_map : null
	data["ai"] = isAI(user)
	return data

/// Read the current circuit configuration, including networks set during reconstruction.
/datum/computer_file/program/camera_monitor/proc/supported_networks()
	return console ? console.console_networks : SSatlas.current_map.station_networks

/// The menu and both selection actions must enforce the same network restrictions.
/datum/computer_file/program/camera_monitor/proc/available_networks(mob/user)
	var/list/networks = list()
	for(var/network in supported_networks())
		if(can_access_network(user, get_camera_access(network)))
			networks += network
	return networks

/datum/computer_file/program/camera_monitor/proc/check_network_access(var/mob/user, var/access)
	if(!access)
		return 1

	if(!istype(user))
		return 0

	var/I = user.GetIdCard()
	if(!I)
		return 0

	var/list/access_list
	if(islist(I))
		access_list = I
	else if(istype(I, /obj/item))
		var/obj/item/item = I
		access_list = item.GetAccess()

	if(access in access_list)
		return 1

	return 0

/// If no network_access is passed, or if 0 is returned, we treat this as no camera access required. Allowed it.
/datum/computer_file/program/camera_monitor/proc/can_access_network(var/mob/user, var/network_access)
	// No access passed, or 0 which is considered no access requirement. Allow it.
	if(!network_access)
		return TRUE

	return (check_network_access(user, /datum/access/horizon/security::id) && GLOB.security_level >= SEC_LEVEL_BLUE) || check_network_access(user, network_access)

/// Callers must also check that the selected network is available to this viewer.
/datum/computer_file/program/camera_monitor/proc/can_watch(datum/tgui/ui, obj/structure/machinery/camera/camera, network)
	if(ui.status != UI_INTERACTIVE || !ui.user.client || ui.user.stat || ui.user.blinded)
		return FALSE
	if(QDELETED(camera) || !(camera in GLOB.cameranet.cameras) || !(network in camera.network) || !camera.can_use())
		return FALSE

	var/turf/camera_turf = get_turf(camera)
	if(!camera_turf || !GLOB.ntnet_global)
		return FALSE
	if(console)
		return console.operable() && (camera_turf.z in GLOB.ntnet_global.get_reachable_z_levels_for_endpoint(console, requires_ntnet_feature, ethernet = TRUE))
	if(computer?.active_program != src || !computer.network_card || program_state != PROGRAM_STATE_ACTIVE)
		return FALSE
	return (camera_turf.z in GLOB.ntnet_global.get_reachable_z_levels(computer.network_card, requires_ntnet_feature))

/datum/computer_file/program/camera_monitor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return TRUE

	var/atom/movable/screen/map_view/camera/feed = feeds[ui]
	switch(action)
		if("switch_network")
			var/network = params["switch_network"]
			if(!(network in available_networks(ui.user)))
				to_chat(ui.user, SPAN_WARNING("Network access denied."))
				return TRUE
			if(!feed)
				feed = new
				feeds[ui] = feed
				feed.viewer = ui.user
				RegisterSignals(ui, list(COMSIG_QDELETING, COMSIG_TGUI_NOT_INTERACTIVE), PROC_REF(close_feed))
			if(feed.network != network)
				feed.set_camera(null)
				feed.network = network
			return TRUE

		if("switch_camera")
			var/obj/structure/machinery/camera/camera = locate(params["switch_camera"]) in GLOB.cameranet.cameras
			return switch_to_camera(ui, camera)

		if("reset")
			feed?.set_camera(null)
			if(isAI(ui.user))
				ui.user.reset_view(null)
			return TRUE

/// Both the list and the console double-click shortcut select through this path.
/datum/computer_file/program/camera_monitor/proc/switch_to_camera(datum/tgui/ui, obj/structure/machinery/camera/camera)
	var/atom/movable/screen/map_view/camera/feed = feeds[ui]
	if(!feed || feed.viewer != ui.user || !istype(camera) || QDELETED(camera))
		return FALSE
	if(!(camera in GLOB.cameranet.cameras) || !(feed.network in camera.network) || !(feed.network in available_networks(ui.user)))
		to_chat(ui.user, SPAN_WARNING("Network access denied."))
		return FALSE

	// The AI moves its own eye to the location instead of watching a feed.
	if(isAI(ui.user))
		var/mob/living/silicon/ai/ai = ui.user
		if(!ai.is_in_chassis())
			return FALSE
		ai.eyeobj.setLoc(get_turf(camera))
		ai.client.set_eye(ai.eyeobj)
		return TRUE

	if(!can_watch(ui, camera, feed.network))
		to_chat(ui.user, SPAN_NOTICE("This camera is offline or out of range."))
		return FALSE
	feed.set_camera(camera)
	return TRUE

// ERT Variant of the program
/datum/computer_file/program/camera_monitor/ert
	filename = "ntcammon"
	filedesc = "Advanced Camera Monitoring"
	extended_desc = "This program allows remote access to station's camera system. Some camera networks may have additional access requirements. This version has an integrated database with additional encrypted keys."
	size = 14
	available_on_ntnet = FALSE

// The ERT variant has access to ERT and crescent cams, but still checks for accesses. ERT members should be able to use it.
/datum/computer_file/program/camera_monitor/ert/supported_networks()
	return ..() | list(NETWORK_ERT, NETWORK_CRESCENT)

/datum/computer_file/program/camera_monitor/news
	filename = "idcammon"
	filedesc = "Public Camera Monitoring"
	extended_desc = "This program allows remote access to station's camera system. Some camera networks may have additional access requirements. This version has has a connection to news and expeditionary networks."
	size = 2
	required_access_download = null
	usage_flags = PROGRAM_ALL

/datum/computer_file/program/camera_monitor/news/supported_networks()
	return list(NETWORK_NEWS, NETWORK_EXPEDITION)
