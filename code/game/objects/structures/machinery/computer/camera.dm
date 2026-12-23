/obj/structure/machinery/computer/security
	name = "security camera monitor"
	desc = "Used to access the various cameras on the station."
	icon_screen = "cameras"
	icon_keyboard = "yellow_key"
	icon_keyboard_emis = "yellow_key_mask"
	light_color = LIGHT_COLOR_YELLOW
	var/list/console_networks
	var/mapping = FALSE
	/// A currently active program running on the computer.
	var/datum/computer_file/program/camera_monitor/camera_monitor_program
	circuit = /obj/item/circuitboard/security

/obj/structure/machinery/computer/security/Initialize()
	if(!console_networks)
		console_networks = SSatlas.current_map.station_networks.Copy()
	. = ..()
	camera_monitor_program = new("Compless")
	camera_monitor_program.console = src

/obj/structure/machinery/computer/security/Destroy()
	QDEL_NULL(camera_monitor_program)
	return ..()

/obj/structure/machinery/computer/security/attack_ai(var/mob/user as mob)
	if(!ai_can_interact(user))
		return
	return attack_hand(user)

/obj/structure/machinery/computer/security/ui_status(mob/user, datum/ui_state/state)
	if(!operable() || !camera_monitor_program)
		return UI_CLOSE
	return ..()

/obj/structure/machinery/computer/security/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, camera_monitor_program.tgui_id, camera_monitor_program.filedesc)
		ui.autoupdate = camera_monitor_program.ui_auto_update
		ui.open()

/obj/structure/machinery/computer/security/ui_data(mob/user)
	return camera_monitor_program.ui_data(user)

/obj/structure/machinery/computer/security/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(camera_monitor_program)
		. = camera_monitor_program.ui_act(action, params, ui, state)

/obj/structure/machinery/computer/security/attack_hand(var/mob/user as mob)
	. = ..()
	if(.)
		return
	if(!(z in GetConnectedZlevels(starting_z_level)) && !SSatlas.current_map.is_always_available_network_level(z))
		to_chat(user, "Unable to establish a connection.")
		return
	if(!isAI(user))
		user.set_machine(src)
	ui_interact(user)

/// Double-clicking a nearby object can change this viewer's feed within the selected network.
/obj/structure/machinery/computer/security/proc/jump_on_click(mob/user, atom/target)
	var/datum/tgui/ui = SStgui.get_open_ui(user, src)
	if(!ui || !camera_monitor_program || user.machine != src)
		return
	ui.process_status()
	if(ui.status != UI_INTERACTIVE)
		return
	var/atom/movable/screen/map_view/camera/feed = camera_monitor_program.feeds[ui]
	if(!feed)
		return

	var/obj/structure/machinery/camera/jump_to
	if(istype(target, /obj/structure/machinery/camera))
		jump_to = target
	else if(ishuman(target))
		var/mob/living/carbon/human/human = target
		jump_to = locate() in human.head
	else if(isrobot(target))
		var/mob/living/silicon/robot/robot = target
		jump_to = robot.camera
	else if(isobj(target))
		jump_to = locate() in target
	else if(isturf(target))
		var/area/target_area = get_area(target)
		var/best_distance = INFINITY
		for(var/obj/structure/machinery/camera/candidate in GLOB.cameranet.cameras)
			if(!isturf(candidate.loc) || get_area(candidate) != target_area || candidate.z != target.z)
				continue
			if(!(feed.network in candidate.network) || !candidate.can_use())
				continue
			var/distance = get_dist(candidate, target)
			if(distance < best_distance)
				best_distance = distance
				jump_to = candidate

	if(jump_to && camera_monitor_program.switch_to_camera(ui, jump_to))
		ui.send_update()

/obj/structure/machinery/computer/security/telescreen
	name = "Telescreen"
	desc = "Used for watching an empty arena."
	icon = 'icons/obj/computer.dmi'
	icon_state = "wallframe"
	icon_screen = null
	light_range_on = 0
	console_networks = list(NETWORK_THUNDER)
	density = 0
	circuit = null
	is_holographic = FALSE

/obj/structure/machinery/computer/security/telescreen/entertainment
	name = "entertainment monitor"
	desc = "Damn, why do they never have anything interesting on these things?"
	icon_screen = "entertainment"
	light_color = "#FFEEDB"
	light_range_on = 2
	circuit = null

/obj/structure/machinery/computer/security/wooden_tv
	name = "security camera monitor"
	desc = "An old TV hooked into the stations camera network."
	icon = 'icons/obj/computer.dmi'
	icon_state = "television"
	icon_screen = "detective_tv"
	circuit = null
	light_color = "#3848B3"
	light_power_on = 0.5

/obj/structure/machinery/computer/security/mining
	name = "outpost camera monitor"
	desc = "Used to access the various cameras on the outpost."
	icon_screen = "miningcameras"
	icon_keyboard = "purple_key"
	icon_keyboard_emis = "purple_key_mask"
	light_color = LIGHT_COLOR_PURPLE
	console_networks = list("MINE")
	circuit = /obj/item/circuitboard/security/mining

/obj/structure/machinery/computer/security/engineering
	name = "engineering camera monitor"
	desc = "Used to monitor fires and breaches."
	icon_screen = "engineeringcameras"
	icon_keyboard = "yellow_key"
	icon_keyboard_emis = "yellow_key_mask"
	light_color = LIGHT_COLOR_YELLOW
	circuit = /obj/item/circuitboard/security/engineering

/obj/structure/machinery/computer/security/engineering/terminal
	name = "engineering camera monitor"
	icon = 'icons/obj/modular_computers/modular_terminal.dmi'
	icon_screen = "engines"
	icon_keyboard = "power_key"
	icon_keyboard_emis = "power_key_mask"
	is_connected = TRUE
	has_off_keyboards = TRUE
	can_pass_under = FALSE
	light_power_on = 1

/obj/structure/machinery/computer/security/engineering/Initialize()
	if(!console_networks)
		console_networks = GLOB.engineering_networks.Copy()
	. = ..()

/obj/structure/machinery/computer/security/nuclear
	name = "head mounted camera monitor"
	desc = "Used to access the built-in cameras in helmets."
	icon_screen = "syndicam"
	icon_keyboard = "red_key"
	icon_keyboard_emis = "red_key_mask"
	light_color = LIGHT_COLOR_RED
	console_networks = list(NETWORK_MERCENARY)
	circuit = null

/obj/structure/machinery/computer/security/nuclear/Initialize()
	. = ..()
	req_access = list(150)

/obj/structure/machinery/computer/security/terminal
	name = "public camera monitor"
	icon = 'icons/obj/modular_computers/modular_terminal.dmi'
	icon_screen = "cameras"
	icon_keyboard = "security_key"
	icon_keyboard_emis = "security_key_mask"
	is_connected = TRUE
	has_off_keyboards = TRUE
	can_pass_under = FALSE
	light_power_on = 1

/obj/structure/machinery/computer/security/terminal/public
	console_networks = list(NETWORK_EXPEDITION, NETWORK_NEWS)
	circuit = /obj/item/circuitboard/security/public
