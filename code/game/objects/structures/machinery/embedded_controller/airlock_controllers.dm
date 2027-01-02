#define DEVICE_CONTROL_RANGE 15 // vaguely the size of the viewpoint

//base type for controllers of two-door systems
/obj/structure/machinery/embedded_controller/radio/airlock
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED
	// Setup parameters only
	radio_filter = RADIO_AIRLOCK
	var/tag_exterior_door
	var/tag_interior_door
	var/tag_airpump
	var/tag_chamber_sensor
	var/tag_exterior_sensor
	var/tag_interior_sensor
	var/tag_airlock_mech_sensor
	var/tag_shuttle_mech_sensor
	var/tag_secure = FALSE
	var/tag_air_alarm
	var/cycle_to_external_air = FALSE
	var/has_interior_sensor
	var/has_exterior_sensor

/obj/structure/machinery/embedded_controller/radio/airlock/Initialize(mapload, given_id_tag, given_frequency, given_tag_exterior_door, given_tag_interior_door, given_tag_airpump, given_tag_chamber_sensor, given_tag_exterior_sensor, given_tag_interior_sensor, defer_program = FALSE)
	. = ..(mapload)
	if(given_id_tag)
		id_tag = given_id_tag
	if(given_frequency)
		set_frequency(given_frequency)
	if(given_tag_exterior_door)
		tag_exterior_door = given_tag_exterior_door
	if(given_tag_interior_door)
		tag_interior_door = given_tag_interior_door
	if(given_tag_airpump)
		tag_airpump = given_tag_airpump
	if(given_tag_chamber_sensor)
		tag_chamber_sensor = given_tag_chamber_sensor
	if(given_tag_exterior_sensor)
		tag_exterior_sensor = given_tag_exterior_sensor
	if(given_tag_interior_sensor)
		tag_interior_sensor = given_tag_interior_sensor
	if(!defer_program)
		program = new /datum/computer/file/embedded_program/airlock(src)

/obj/structure/machinery/embedded_controller/radio/airlock/attackby(obj/item/attacking_item, mob/user)
	//Swiping ID on the access button
	if (attacking_item.GetID())
		attack_hand(user)
		return TRUE
	return ..()

/obj/structure/machinery/embedded_controller/radio/airlock/attack_hand(mob/user)
	if(!allowed(user))
		to_chat(user, SPAN_WARNING("Access denied."))
		return FALSE
	return ..()

//Advanced airlock controller for when you want a more versatile airlock controller - useful for turning simple access control rooms into airlocks
/obj/structure/machinery/embedded_controller/radio/airlock/advanced_airlock_controller
	name = "Advanced Airlock Controller"

/obj/structure/machinery/embedded_controller/radio/airlock/advanced_airlock_controller/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AirlockConsoleAdvanced", name, ui_x=470, ui_y=390)
		ui.open()

/obj/structure/machinery/embedded_controller/radio/airlock/advanced_airlock_controller/ui_data(mob/user)
	var/list/data = list()

	data["controller_powered"] = !(stat & NOPOWER)
	data["chamber_pressure"] = round(program.memory["chamber_sensor_pressure"])
	data["cycle_status"] = program.memory["cycle_status"]
	data["exterior_door_state"] = program.memory["exterior_status"]["state"]
	data["exterior_door_lock"] = program.memory["exterior_status"]["lock"]
	data["exterior_door_power"] = program.memory["exterior_status"]["power"]
	data["has_exterior_sensor"] = has_exterior_sensor
	data["external_pressure"] = round(program.memory["external_sensor_pressure"])
	data["interior_door_state"] = program.memory["interior_status"]["state"]
	data["interior_door_lock"] = program.memory["interior_status"]["lock"]
	data["interior_door_power"] = program.memory["interior_status"]["power"]
	data["has_interior_sensor"] = has_interior_sensor
	data["internal_pressure"] = round(program.memory["internal_sensor_pressure"])
	data["pump_status"] = program.memory["pump_status"]
	data["processing"] = program.memory["processing"]
	data["purge"] = program.memory["purge"]
	data["secure"] = program.memory["secure"]

	return data

/obj/structure/machinery/embedded_controller/radio/airlock/advanced_airlock_controller/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(action == "command")
		var/command_name = sanitize(params["command"])
		program.receive_user_command(command_name)

//Airlock controller for airlock control - most airlocks on the station use this
/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller
	name = "Airlock Controller"
	tag_secure = TRUE
	/// Prevents deconstruction steps, TRUE by default. Gets overriden in initialize if it was built by players.
	/// Acts as an OOC protection for mapped-in instances.
	var/deconstruction_protected = TRUE
	var/buildstage = 1

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/Initialize(mapload, dir, building = 0)
	if(!building)
		return ..()

	// Defer program creation for player-built controllers and avoid forwarding dir/building as tag args
	. = ..(mapload, null, null, null, null, null, null, null, null, TRUE)
	if(dir)
		set_dir(dir)
	deconstruction_protected = FALSE
	on = FALSE
	buildstage = 0
	panel_open = TRUE
	set_frequency(1380)
	pixel_x = ((dir & (NORTH|SOUTH)) ? 0 : (dir == EAST ? 22 : -22))
	pixel_y = ((dir & (NORTH|SOUTH)) ? (dir == NORTH ? 32 : -19) : 0)

	assign_uid()
	id_tag = "airlock_[rand(100000, 999999)]_[uid]"
	tag_airpump = "[id_tag]_airpump_chamber"
	tag_chamber_sensor = "[id_tag]_sensor_chamber"
	tag_exterior_sensor = "[id_tag]_sensor_exterior"
	tag_exterior_door = "[id_tag]_door_exterior"
	tag_interior_door = "[id_tag]_door_interior"

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()

	if(distance > 1)
		. += "You are too far away to get a better look."
		return

	if(buildstage == 0)
		. += "<br>There are no connected wires."

	if(panel_open)
		. += "<br>Maintenance panel is screwed open. You can use a multitool to link \the [src] into machinery buffer, which will let you \
		connect airlock components like airlock sensors, air vents and access buttons."

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.GetID())
		return ..()

	if(deconstruction_protected)
		to_chat(user, SPAN_WARNING("You cannot seem to get past the anti-tampering protections of this device!"))
		return

	if(buildstage == 1 && default_deconstruction_screwdriver(user, attacking_item))
		// default_deconstruction_screwdriver() handles the "panel_open" on/off
		on = !on
		update_icon()
		balloon_alert(user, "panel [panel_open ? "opened" : "closed"]")
		SStgui.update_uis(src)
		return

	if(!panel_open)
		balloon_alert(user, "open the panel first!")
		return

	return ..()

// ------ Multitool act

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/multitool_act(mob/living/user, obj/item/tool)
	if(buildstage != 1)
		balloon_alert(user, "insert some cables first!")
		return ITEM_INTERACT_SUCCESS

	if(get_atmospherics_skill(user) < SKILL_LEVEL_TRAINED)
		to_chat(user, SPAN_WARNING("You lack the atmospherics training to configure \the [src]'s linking node."))
		return ITEM_INTERACT_SUCCESS

	var/obj/item/multitool/MT = tool
	MT.set_buffer(src)
	to_chat(user, SPAN_NOTICE("You attach \the [src]'s linking node to \the [MT]'s machinery buffer."))
	return ITEM_INTERACT_SUCCESS

// ------ Wirecutter act

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/wirecutter_act(mob/living/user, obj/item/tool)
	if(buildstage != 1)
		balloon_alert(user, "there are no cables to cut!")
		return ITEM_INTERACT_SUCCESS

	if(program)
		program.unset_master()
		QDEL_NULL(program)

	on = FALSE
	update_icon()
	balloon_alert(user, "cables removed")
	new /obj/item/stack/cable_coil(get_turf(src), 5)
	playsound(src.loc, 'sound/items/Wirecutter.ogg', 50, 1)
	buildstage = 0
	SStgui.update_uis(src)

	return ITEM_INTERACT_SUCCESS

// ------ Cable act

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/cable_act(mob/living/user, obj/item/tool)
	if(buildstage != 0)
		balloon_alert(user, "the circuit is already wired!")
		return ITEM_INTERACT_SUCCESS

	var/obj/item/stack/cable_coil/C = tool
	if(C.use(5))
		balloon_alert(user, "cables inserted")
		buildstage = 1
		SStgui.update_uis(src)
	else
		balloon_alert(user, "insufficient cables, at least 5 needed")

	return ITEM_INTERACT_SUCCESS

// ------ Wrench act

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/wrench_act(mob/living/user, obj/item/tool)
	if(buildstage != 0)
		balloon_alert(user, "remove the wires first!")
		return ITEM_INTERACT_SUCCESS

	to_chat(user, "You remove the \the [src] assembly from the wall!")
	var/turf/T = get_turf(src)
	new /obj/item/frame/airlock_controller(T)
	tool.play_tool_sound(T, 50)
	qdel(src)

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/proc/get_linked_components()
	var/list/links = list(
		"interior_door" = list(),
		"exterior_door" = list(),
		"chamber_pump" = list(),
		"chamber_sensor" = list(),
		"interior_button" = list(),
		"exterior_button" = list(),
		"exterior_sensor" = list(),
		"pump_out_internal" = list(),
		"pump_out_external" = list()
	)
	if(!radio_connection)
		return links

	var/turf/controller_turf = get_turf(src)
	if(!controller_turf)
		return links

	var/list/candidates = list()
	if(radio_connection.devices[RADIO_AIRLOCK])
		candidates += radio_connection.devices[RADIO_AIRLOCK]
	if(radio_connection.devices[RADIO_DEFAULT])
		candidates += radio_connection.devices[RADIO_DEFAULT]

	for(var/obj/device in candidates)
		if(device == src || QDELETED(device))
			continue

		var/turf/device_turf = get_turf(device)
		if(!device_turf || device_turf.z != controller_turf.z || get_dist(controller_turf, device_turf) > DEVICE_CONTROL_RANGE)
			continue

		if(istype(device, /obj/structure/machinery/door/airlock))
			var/obj/structure/machinery/door/airlock/door = device
			if(door.id_tag == tag_interior_door)
				links["interior_door"] += door
			else if(door.id_tag == tag_exterior_door)
				links["exterior_door"] += door

		else if(istype(device, /obj/structure/machinery/atmospherics/unary/vent_pump))
			var/obj/structure/machinery/atmospherics/unary/vent_pump/pump = device
			if(pump.id_tag == tag_airpump)
				links["chamber_pump"] += pump
			else if(pump.id_tag == "[id_tag]_pump_out_internal")
				links["pump_out_internal"] += pump
			else if(pump.id_tag == "[id_tag]_pump_out_external")
				links["pump_out_external"] += pump

		else if(istype(device, /obj/structure/machinery/airlock_sensor))
			var/obj/structure/machinery/airlock_sensor/sensor = device
			if(sensor.id_tag == tag_chamber_sensor)
				links["chamber_sensor"] += sensor
			else if(sensor.id_tag == tag_exterior_sensor)
				links["exterior_sensor"] += sensor

		else if(istype(device, /obj/structure/machinery/access_button))
			var/obj/structure/machinery/access_button/button = device
			if(button.master_tag == id_tag)
				if(button.command == "cycle_interior")
					links["interior_button"] += button
				else if(button.command == "cycle_exterior")
					links["exterior_button"] += button

	return links

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/proc/has_required_links(list/links)
	return length(links["interior_door"]) \
		&& length(links["exterior_door"]) \
		&& length(links["chamber_pump"]) \
		&& length(links["chamber_sensor"]) \
		&& length(links["interior_button"]) \
		&& length(links["exterior_button"])

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AirlockConsoleStandard", name, ui_x=470, ui_y=450)
		ui.open()

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/ui_data(mob/user)
	var/list/data = list()

	var/in_setup_mode = !deconstruction_protected && (!program || panel_open)
	data["controller_powered"] = !(stat & NOPOWER)
	data["setup_mode"] = in_setup_mode

	if(in_setup_mode)
		var/list/links = get_linked_components()
		var/list/component_links = list()
		for(var/slot in links)
			var/list/slot_devices = links[slot]
			var/obj/first_device = length(slot_devices) ? slot_devices[1] : null
			var/device_online = TRUE
			if(istype(first_device, /obj/structure/machinery/airlock_sensor))
				var/obj/structure/machinery/airlock_sensor/sensor = first_device
				device_online = sensor.on && !sensor.panel_open
			else if(istype(first_device, /obj/structure/machinery/access_button))
				var/obj/structure/machinery/access_button/button = first_device
				device_online = button.on && !button.panel_open
			component_links[slot] = list(
				"linked" = length(slot_devices) > 0,
				"count" = length(slot_devices),
				"name" = first_device ? first_device.name : null,
				"online" = device_online
			)

		var/has_setup_skill = (get_atmospherics_skill(user) >= SKILL_LEVEL_TRAINED)
		data["setup_available"] = (buildstage == 1)
		data["has_setup_skill"] = has_setup_skill
		data["ready_to_activate"] = (buildstage == 1 && has_setup_skill && !!has_required_links(links))
		data["configured"] = !!program
		data["panel_open"] = panel_open
		data["external_air_cycling"] = !!(length(links["pump_out_internal"]) && length(links["pump_out_external"]))
		data["component_links"] = component_links
		data["id_tag"] = id_tag
		data["frequency"] = frequency
		return data

	data["chamber_pressure"] = round(program.memory["chamber_sensor_pressure"])
	data["cycle_status"] = program.memory["cycle_status"]
	data["exterior_door_state"] = program.memory["exterior_status"]["state"]
	data["exterior_door_lock"] = program.memory["exterior_status"]["lock"]
	data["exterior_door_power"] = program.memory["exterior_status"]["power"]
	data["interior_door_state"] = program.memory["interior_status"]["state"]
	data["interior_door_lock"] = program.memory["interior_status"]["lock"]
	data["interior_door_power"] = program.memory["interior_status"]["power"]
	data["pump_status"] = program.memory["pump_status"]
	data["processing"] = program.memory["processing"]

	return data

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(action == "refresh")
		SStgui.update_uis(src)
		return TRUE

	if(action == "finish_setup")
		if(deconstruction_protected || buildstage != 1 || (program && !panel_open))
			return TRUE

		if(get_atmospherics_skill(usr) < SKILL_LEVEL_TRAINED)
			to_chat(usr, SPAN_WARNING("You lack the atmospherics training to finalize \the [src]!"))
			return TRUE

		var/list/links = get_linked_components()
		if(!has_required_links(links))
			return TRUE

		if(program)
			program.unset_master()
			QDEL_NULL(program)

		for(var/slot in list("chamber_sensor", "exterior_sensor"))
			for(var/obj/structure/machinery/airlock_sensor/sensor in links[slot])
				sensor.previousPressure = null

		has_exterior_sensor = length(links["exterior_sensor"]) > 0
		cycle_to_external_air = !!(length(links["pump_out_internal"]) && length(links["pump_out_external"]))
		program = new /datum/computer/file/embedded_program/airlock(src)
		update_icon()
		SStgui.update_uis(src)
		return TRUE

	if(action == "command")
		var/command_name = sanitize(params["command"])
		if(program && !panel_open)
			program.receive_user_command(command_name)

//Access controller for door control - used in virology and the like
/obj/structure/machinery/embedded_controller/radio/airlock/access_controller
	icon = 'icons/obj/airlock_machines.dmi'
	icon_state = "access_control_standby"

	name = "Access Controller"
	tag_secure = TRUE

/obj/structure/machinery/embedded_controller/radio/airlock/access_controller/update_icon()
	ClearOverlays()
	if(on && program)
		if(program.memory["processing"])
			icon_state = "access_control_process"
		else
			icon_state = "access_control_standby"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "access_control_off"

/obj/structure/machinery/embedded_controller/radio/airlock/access_controller/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AirlockConsoleAccess", name, ui_x=470, ui_y=290)
		ui.open()

/obj/structure/machinery/embedded_controller/radio/airlock/access_controller/ui_data(mob/user)
	var/list/data = list()

	var/ext_door_status = (program.memory["exterior_status"]["state"] == "closed" && program.memory["exterior_status"]["lock"] == "locked")
	var/int_door_status = (program.memory["interior_status"]["state"] == "closed" && program.memory["interior_status"]["lock"] == "locked")

	data["exterior_secured"] = ext_door_status
	data["interior_secured"] = int_door_status
	data["processing"] = program.memory["processing"]

	return data

/obj/structure/machinery/embedded_controller/radio/airlock/access_controller/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(action == "command")
		var/command_name = sanitize(params["command"])
		program.receive_user_command(command_name)

#undef DEVICE_CONTROL_RANGE
