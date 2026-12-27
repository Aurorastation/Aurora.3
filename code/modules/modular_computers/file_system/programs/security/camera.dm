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
	var/obj/structure/machinery/camera/current_camera
	var/current_network
	/// Used for camera monitor consoles from which this interface can be launched. If it exists, only provide that console's "console_networks" networks.
	var/list/monitored_networks = list()
	/// Used by non-modular camera consoles that run this program - abstracts as modular comp w/ network card.
	var/atom/ntnet_endpoint
	var/ntnet_endpoint_ethernet = FALSE
	var/ntnet_endpoint_long_range = FALSE

/datum/computer_file/program/camera_monitor/ui_host()
	if(ntnet_endpoint)
		return ntnet_endpoint
	return ..()

/datum/computer_file/program/camera_monitor/ui_data(mob/user)
	var/list/data = initial_data()

	data["current_camera"] = current_camera ? current_camera.nano_structure() : null
	data["current_network"] = current_network

	var/list/all_networks = list()
	var/list/available_networks = list()

	// If this UI was generated from a camera monitoring console, then only that console's networks will be available...
	if(monitored_networks && (length(monitored_networks) >= 1))
		available_networks = monitored_networks

	// ...otherwise (if it was launched from a standard modular computer), get all networks to which the user has access.
	else
		available_networks = SSatlas.current_map.station_networks

	for(var/network in available_networks)
		all_networks += list(
			list(
				"tag" = network,
				"has_access" = can_access_network(user, get_camera_access(network))
			)
		)

	all_networks = modify_networks_list(all_networks)

	data["networks"] = all_networks

	if(current_network)
		data["cameras"] = GLOB.camera_repository.cameras_in_network(current_network)

	return data

// Intended to be overriden by subtypes to manually add non-station networks to the list.
/datum/computer_file/program/camera_monitor/proc/modify_networks_list(var/list/networks)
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

/datum/computer_file/program/camera_monitor/proc/can_reach_camera(var/obj/structure/machinery/camera/C)
	if(!C?.can_use())
		return FALSE

	var/turf/camera_turf = get_turf(C)
	if(!camera_turf || !GLOB.ntnet_global)
		return FALSE

	if(computer?.network_card)
		return (camera_turf.z in GLOB.ntnet_global.get_reachable_z_levels(computer.network_card, requires_ntnet_feature))

	return (camera_turf.z in GLOB.ntnet_global.get_reachable_z_levels_for_endpoint(ntnet_endpoint, requires_ntnet_feature, ntnet_endpoint_ethernet, ntnet_endpoint_long_range))

/datum/computer_file/program/camera_monitor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return TRUE

	switch(action)
		if("switch_camera")
			var/obj/structure/machinery/camera/C = locate(params["switch_camera"]) in GLOB.cameranet.cameras
			if(!C)
				return
			if(!(current_network in C.network))
				return

			var/access_granted = FALSE
			for(var/network in C.network)
				if(can_access_network(usr, get_camera_access(network)))
					access_granted = TRUE //We only need access to one of the networks.
			if(!access_granted)
				to_chat(usr, SPAN_WARNING("Access unauthorized."))
				return

			switch_to_camera(usr, C)
			return TRUE

		if("switch_network")
			// Either security access, or access to the specific camera network's department is required in order to access the network.
			if(can_access_network(usr, get_camera_access(params["switch_network"])))
				current_network = params["switch_network"]
			else
				to_chat(usr, SPAN_WARNING("\The [ui_host()] shows an \"Network access denied\" error message."))
			return TRUE

		if("reset")
			reset_current()
			usr.reset_view(current_camera)
			return TRUE

/datum/computer_file/program/camera_monitor/kill_program(forced)
	reset_current()
	return ..()

/datum/computer_file/program/camera_monitor/proc/switch_to_camera(var/mob/user, var/obj/structure/machinery/camera/C)
	//don't need to check if the camera works for AI because the AI jumps to the camera location and doesn't actually look through cameras.
	if(isAI(user))
		var/mob/living/silicon/ai/A = user
		// Only allow non-carded AIs to view because the interaction with the eye gets all wonky otherwise.
		if(!A.is_in_chassis())
			return FALSE

		A.eyeobj.setLoc(get_turf(C))
		A.client.set_eye(A.eyeobj)
		return TRUE

	if(!can_reach_camera(C))
		to_chat(user, SPAN_NOTICE("This camera is too far away to connect to!"))
		return FALSE

	set_current(C)
	var/obj/host = ui_host()
	if(host)
		user.set_machine(host)
	user.reset_view(current_camera)

	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.handle_vision()

	return TRUE

/datum/computer_file/program/camera_monitor/check_eye(mob/user)
	if(user.stat || user.blinded)
		return -1
	if(!current_camera)
		return 0

	if(!can_reach_camera(current_camera))
		reset_current()
		return -1

	var/viewflag = current_camera.check_eye(user)
	if(viewflag < 0)
		reset_current()
	return viewflag

/datum/computer_file/program/camera_monitor/grants_equipment_vision(mob/user)
	if(user.stat || user.blinded || !current_camera)
		return FALSE
	if(!can_reach_camera(current_camera))
		return FALSE
	return current_camera.grants_equipment_vision(user)

/datum/computer_file/program/camera_monitor/proc/set_current(var/obj/structure/machinery/camera/C)
	if(current_camera == C)
		return

	if(current_camera)
		reset_current()

	current_camera = C
	if(current_camera)
		var/mob/living/L = current_camera.loc
		if(istype(L))
			L.tracking_initiated()

/datum/computer_file/program/camera_monitor/proc/reset_current()
	if(current_camera)
		var/mob/living/L = current_camera.loc
		if(istype(L))
			L.tracking_cancelled()
	current_camera = null

// ERT Variant of the program
/datum/computer_file/program/camera_monitor/ert
	filename = "ntcammon"
	filedesc = "Advanced Camera Monitoring"
	extended_desc = "This program allows remote access to station's camera system. Some camera networks may have additional access requirements. This version has an integrated database with additional encrypted keys."
	size = 14
	available_on_ntnet = FALSE

// The ERT variant has access to ERT and crescent cams, but still checks for accesses. ERT members should be able to use it.
/datum/computer_file/program/camera_monitor/ert/modify_networks_list(var/list/networks)
	..()
	networks.Add(list(list("tag" = NETWORK_ERT, "has_access" = 1)))
	networks.Add(list(list("tag" = NETWORK_CRESCENT, "has_access" = 1)))
	return networks

/datum/computer_file/program/camera_monitor/news
	filename = "idcammon"
	filedesc = "Public Camera Monitoring"
	extended_desc = "This program allows remote access to station's camera system. Some camera networks may have additional access requirements. This version has has a connection to news and expeditionary networks."
	size = 2
	required_access_download = null
	usage_flags = PROGRAM_ALL

/datum/computer_file/program/camera_monitor/news/modify_networks_list(var/list/networks)
	networks = list()
	networks.Add(list(list("tag" = NETWORK_NEWS, "has_access" = 1)))
	networks.Add(list(list("tag" = NETWORK_EXPEDITION, "has_access" = 1)))
	return networks
