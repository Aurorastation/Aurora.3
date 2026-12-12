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
	. = ..()
	if(!building)
		return

	if(dir)
		src.set_dir(dir)
	deconstruction_protected = FALSE
	on = FALSE
	buildstage = 0
	panel_open = TRUE
	pixel_x = ((dir & (NORTH|SOUTH)) ? 0 : (dir == EAST ? 22 : -22))
	pixel_y = ((dir & (NORTH|SOUTH)) ? (dir == NORTH ? 32 : -19) : 0)

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/attackby(obj/item/attacking_item, mob/user)
	if(deconstruction_protected)
		to_chat(user, SPAN_WARNING("You cannot seem to get past the anti-tampering protections of this device!"))
		return ..()

	if(buildstage == 1 && default_deconstruction_screwdriver(user, attacking_item))
		on = !on
		update_icon()
		balloon_alert(user, "panel [panel_open ? "opened" : "closed"]")
		return

	if(!panel_open)
		balloon_alert(user, "you need the panel open first")
		return ..()

	switch(buildstage)
		if(1)
			if(attacking_item.tool_behaviour == TOOL_MULTITOOL)
				var/obj/item/multitool/MT = attacking_item
				MT.set_buffer(src)
				to_chat(user, SPAN_NOTICE("You attach \the [src]'s linking node to \the [MT]'s machinery buffer."))
				return

			else if(attacking_item.tool_behaviour == TOOL_WIRECUTTER)
				balloon_alert(user, "cables removed")
				new/obj/item/stack/cable_coil(get_turf(src), 5)
				playsound(src.loc, 'sound/items/Wirecutter.ogg', 50, 1)
				buildstage = 0
				return

		if(0)
			if(attacking_item.tool_behaviour == TOOL_CABLECOIL)
				var/obj/item/stack/cable_coil/C = attacking_item
				if (C.use(5))
					balloon_alert(user, "cables inserted")
					buildstage = 1
				else
					balloon_alert(user, "insufficient cables, at least 5 needed")
				return TRUE

			else if(attacking_item.tool_behaviour == TOOL_WRENCH)
				to_chat(user, "You remove the \the [src] assembly from the wall!")
				var/turf/T = get_turf(src)
				new /obj/item/frame/airlock_controller(T)
				attacking_item.play_tool_sound(T, 50)
				qdel(src)
				return TRUE

	return ..()

/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AirlockConsoleStandard", name, ui_x=470, ui_y=330)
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
	if(on && program)
		if(program.memory["processing"])
			icon_state = "access_control_process"
		else
			icon_state = "access_control_standby"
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
