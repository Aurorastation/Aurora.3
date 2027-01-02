//a docking port based on an airlock
/obj/structure/machinery/embedded_controller/radio/airlock/docking_port
	name = "docking port controller"
	var/datum/computer/file/embedded_program/airlock/docking/airlock_program
	var/datum/computer/file/embedded_program/docking/airlock/docking_program
	tag_secure = TRUE

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/Initialize()
	. = ..()
	airlock_program = new/datum/computer/file/embedded_program/airlock/docking(src)
	docking_program = new/datum/computer/file/embedded_program/docking/airlock(src, airlock_program)
	program = docking_program

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "DockingAirlockConsole", name, ui_x=470, ui_y=250)
		ui.open()

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/ui_data(mob/user)
	return list(
		"chamber_pressure" = round(airlock_program.memory["chamber_sensor_pressure"]),
		"exterior_status" = airlock_program.memory["exterior_status"],
		"interior_status" = airlock_program.memory["interior_status"],
		"processing" = airlock_program.memory["processing"],
		"docking_status" = docking_program.get_docking_status(),
		"airlock_disabled" = !(docking_program.undocked() || docking_program.override_enabled),
		"override_enabled" = docking_program.override_enabled
	)

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/ui_act(action, params)
	. = ..()
	if(.)
		return

	if(action == "command")
		var/clean = FALSE
		switch(params["command"])	//anti-HTML-hacking checks
			if("cycle_ext")
				clean = TRUE
			if("cycle_int")
				clean = TRUE
			if("force_ext")
				clean = TRUE
			if("force_int")
				clean = TRUE
			if("abort")
				clean = TRUE
			if("toggle_override")
				clean = TRUE
		if(clean)
			program.receive_user_command(params["command"])
			return TRUE

//A docking controller for an airlock based docking port
/datum/computer/file/embedded_program/docking/airlock
	var/datum/computer/file/embedded_program/airlock/docking/airlock_program

/datum/computer/file/embedded_program/docking/airlock/New(var/obj/structure/machinery/embedded_controller/M, var/datum/computer/file/embedded_program/airlock/docking/A)
	..(M)
	airlock_program = A
	airlock_program.master_prog = src

/datum/computer/file/embedded_program/docking/airlock/receive_user_command(command)
	if (command == "toggle_override")
		if (override_enabled)
			disable_override()
		else
			enable_override()
		return

	..(command)
	airlock_program.receive_user_command(command)	//pass along to subprograms

/datum/computer/file/embedded_program/docking/airlock/process()
	airlock_program.process()
	..()

/datum/computer/file/embedded_program/docking/airlock/receive_signal(datum/signal/signal, receive_method, receive_param)
	airlock_program.receive_signal(signal, receive_method, receive_param)
	if(signal.data["door_status"] == "closed" && signal.data["lock_status"] == "locked")
		var/tag = signal.data["tag"]
		if(tag == airlock_program.tag_interior_door || tag == airlock_program.tag_exterior_door)
			queue_docking_check()
	..(signal, receive_method, receive_param)

/datum/computer/file/embedded_program/docking/airlock/get_port_status()
	. = ..()
	if(.)
		return
	if(!airlock_program.done_cycling())
		var/phase = airlock_program.memory["cycle_status"]
		if(phase == "Idle")
			phase = "Equalizing"
		return "[lowertext(phase)] ([airlock_program.memory["chamber_sensor_pressure"]] kPa)"
	return get_hatch_status(airlock_program.tag_interior_door, airlock_program.tag_exterior_door)

/// Tell the docking port to start getting ready for docking - e.g. pressurize
/datum/computer/file/embedded_program/docking/airlock/prepare_for_docking()
	airlock_program.begin_dock_cycle()

/// Are we ready for docking?
/datum/computer/file/embedded_program/docking/airlock/ready_for_docking()
	return airlock_program.done_cycling()

/// We are docked, open the doors or whatever.
/datum/computer/file/embedded_program/docking/airlock/finish_docking()
	airlock_program.enable_mech_regulators()
	airlock_program.open_doors()

/// Tell the docking port to start getting ready for undocking - e.g. close those doors.
/datum/computer/file/embedded_program/docking/airlock/prepare_for_undocking()
	testing("[src.name] is closing doors")
	airlock_program.stop_cycling()
	// A pilot can relaunch while the previous open command is still in flight.
	// Send the new order to every leaf, even if the last report said closed.
	airlock_program.signalDoor(airlock_program.tag_interior_door, "secure_close")
	airlock_program.signalDoor(airlock_program.tag_exterior_door, "secure_close")
	airlock_program.disable_mech_regulators()

/// Are we ready for undocking?
/datum/computer/file/embedded_program/docking/airlock/ready_for_undocking()
	if(override_enabled)
		return airlock_program.check_exterior_door_secured() || airlock_program.check_interior_door_secured()
	return airlock_program.check_doors_secured() && docking_doors_secured(airlock_program.tag_interior_door, airlock_program.tag_exterior_door)

//An airlock controller to be used by the airlock-based docking port controller.
//Same as a regular airlock controller but allows disabling of the regular airlock functions when docking
/datum/computer/file/embedded_program/airlock/docking
	var/datum/computer/file/embedded_program/docking/airlock/master_prog

/datum/computer/file/embedded_program/airlock/docking/receive_user_command(command)
	if (master_prog.undocked() || master_prog.override_enabled)	//only allow the port to be used as an airlock if nothing is docked here or the override is enabled
		..(command)

/datum/computer/file/embedded_program/airlock/docking/proc/enable_mech_regulators()
	enable_mech_regulation()

/datum/computer/file/embedded_program/airlock/docking/proc/disable_mech_regulators()
	disable_mech_regulation()

/datum/computer/file/embedded_program/airlock/docking/proc/open_doors()
	toggleDoor(memory["interior_status"], tag_interior_door, memory["secure"], "open")
	toggleDoor(memory["exterior_status"], tag_exterior_door, memory["secure"], "open")

/datum/computer/file/embedded_program/airlock/docking/cycleDoors(var/target)
	if (master_prog.undocked() || master_prog.override_enabled)	//only allow the port to be used as an airlock if nothing is docked here or the override is enabled
		..(target)

/*** DEBUG VERBS ***

/datum/computer/file/embedded_program/docking/proc/print_state()
	to_world("id_tag: [id_tag]")
	to_world("dock_state: [dock_state]")
	to_world("control_mode: [control_mode]")
	to_world("tag_target: [tag_target]")
	to_world("response_sent: [response_sent]")

/datum/computer/file/embedded_program/docking/post_signal(datum/signal/signal, comm_line)
	to_world("Program [id_tag] sent a message!")
	print_state()
	to_world("[id_tag] sent command \"[signal.data["command"]]\" to \"[signal.data["recipient"]]\"")
	..(signal)

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/verb/view_state()
	set category = "Debug"
	set src in view(1)
	src.program:print_state()

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/verb/spoof_signal(var/command as text, var/sender as text)
	set category = "Debug"
	set src in view(1)
	var/datum/signal/signal = new
	signal.data["tag"] = sender
	signal.data["command"] = command
	signal.data["recipient"] = id_tag

	src.program:receive_signal(signal)

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/verb/debug_init_dock(var/target as text)
	set category = "Debug"
	set src in view(1)
	src.program:initiate_docking(target)

/obj/structure/machinery/embedded_controller/radio/airlock/docking_port/verb/debug_init_undock()
	set category = "Debug"
	set src in view(1)
	src.program:initiate_undocking()

*/
