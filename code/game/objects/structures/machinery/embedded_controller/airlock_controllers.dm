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

/obj/structure/machinery/embedded_controller/radio/airlock/Initialize(mapload, given_id_tag, given_frequency, given_tag_exterior_door, given_tag_interior_door, given_tag_airpump, given_tag_chamber_sensor)
	. = ..()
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

/// The program that actually runs the pressure cycle. Docking ports wrap it in a docking program, so they override this.
/obj/structure/machinery/embedded_controller/radio/airlock/proc/get_airlock_program()
	return program

/**
 * Adds the cycle mode and activity readout, shared by every airlock based controller panel, to the given ui data.
 *
 * * data - The ui data list being built by the caller's `ui_data()`, which is modified in place
 */
/obj/structure/machinery/embedded_controller/radio/airlock/proc/add_cycle_ui_data(list/data)
	var/datum/computer/file/embedded_program/airlock/cycle_program = get_airlock_program()
	data["fast_cycle"] = cycle_program.memory["fast_cycle"]
	data["activity"] = cycle_program.memory["activity"]
	data["fault"] = !!cycle_program.memory["fault"]

/obj/structure/machinery/embedded_controller/radio/airlock/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(action == "set_fast_cycle")
		var/datum/computer/file/embedded_program/airlock/cycle_program = get_airlock_program()
		cycle_program.memory["fast_cycle"] = !!text2num(params["fast"])
		return TRUE

//Advanced airlock controller for when you want a more versatile airlock controller - useful for turning simple access control rooms into airlocks
/obj/structure/machinery/embedded_controller/radio/airlock/advanced_airlock_controller
	name = "Advanced Airlock Controller"

/obj/structure/machinery/embedded_controller/radio/airlock/advanced_airlock_controller/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AirlockConsoleAdvanced", name, ui_x=470, ui_y=450)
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
	add_cycle_ui_data(data)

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

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AirlockConsoleStandard", name, ui_x=470, ui_y=390)
		ui.open()

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/ui_data(mob/user)
	var/list/data = list()

	data["controller_powered"] = !(stat & NOPOWER)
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
	add_cycle_ui_data(data)

	return data

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(action == "command")
		var/command_name = sanitize(params["command"])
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
