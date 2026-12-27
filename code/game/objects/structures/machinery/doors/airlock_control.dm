#define AIRLOCK_CONTROL_RANGE 22

// This code allows for airlocks to be controlled externally by setting an id_tag and comm frequency (disables ID access)
/obj/structure/machinery/door/airlock
	var/id_tag
	var/frequency
	var/tmp/shockedby
	var/tmp/datum/radio_frequency/radio_connection
	var/tmp/cur_command = null	//the command the door is currently attempting to complete
	var/tmp/waiting_for_roundstart

/obj/structure/machinery/door/airlock/receive_signal(datum/signal/signal)
	if(!signal || signal.encryption) return

	if(id_tag != signal.data["tag"] || !signal.data["command"]) return

	// Status requests need to work while the door is unpowered so that remote
	// controllers can distinguish a power failure from a closed, locked door.
	if(signal.data["command"] == "update")
		send_status()
		return

	if (!arePowerSystemsOn()) return //no power

	cur_command = signal.data["command"]
	execute_current_command()

/obj/structure/machinery/door/airlock/proc/execute_current_command()
	set waitfor = FALSE
	if(operating)
		if (emagged == 1)
			// Come back and try again later.
			queue_command()
		return //emagged or busy doing something else

	if (!cur_command)
		return

	do_command(cur_command)
	if (command_completed(cur_command))
		cur_command = null
	else
		queue_command()

/obj/structure/machinery/door/airlock/proc/queue_command()
	if (waiting_for_roundstart)
		return

	if (ROUND_IS_STARTED)
		addtimer(CALLBACK(src, PROC_REF(execute_current_command)), 2 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)
	else
		SSticker.OnRoundstart(CALLBACK(src, PROC_REF(handle_queue_command)))
		waiting_for_roundstart = TRUE

/obj/structure/machinery/door/airlock/proc/handle_queue_command()
	waiting_for_roundstart = null
	execute_current_command()

/obj/structure/machinery/door/airlock/proc/do_command(var/command)
	switch(command)
		if("open")
			open()

		if("close")
			close()

		if("unlock")
			unlock()

		if("lock")
			lock()

		if("secure_open")
			unlock()

			sleep(2)
			open()

			lock()

		if("secure_close")
			unlock()
			close()

			sleep(2)
			lock()

	send_status()

/obj/structure/machinery/door/airlock/proc/command_completed(var/command)
	switch(command)
		if("open")
			return (!density)

		if("close")
			return density

		if("unlock")
			return !locked

		if("lock")
			return locked

		if("secure_open")
			return (locked && !density)

		if("secure_close")
			return (locked && density)

	return 1	//Unknown command. Just assume it's completed.

/obj/structure/machinery/door/airlock/proc/send_status(var/bumped = 0)
	if(radio_connection)
		var/datum/signal/signal = new
		signal.transmission_method = TRANSMISSION_RADIO
		signal.data["tag"] = id_tag
		signal.data["timestamp"] = world.time

		signal.data["door_status"] = density?("closed"):("open")
		signal.data["lock_status"] = locked?("locked"):("unlocked")
		signal.data["power"] = arePowerSystemsOn()

		if (bumped)
			signal.data["bumped_with_access"] = 1

		radio_connection.post_signal(src, signal, range = AIRLOCK_CONTROL_RANGE, filter = RADIO_AIRLOCK)


/obj/structure/machinery/door/airlock/proc/set_frequency(new_frequency)
	SSradio.remove_object(src, frequency)
	frequency = new_frequency
	radio_connection = new_frequency ? SSradio.add_object(src, frequency, RADIO_AIRLOCK) : null

// ------ Airlock sensor

/obj/structure/machinery/airlock_sensor
	name = "airlock sensor"
	icon = 'icons/obj/airlock_machines.dmi'
	icon_state = "airlock_sensor_off"

	anchored = 1
	power_channel = AREA_USAGE_ENVIRON
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED

	var/id_tag
	var/master_tag
	var/frequency = 1379
	var/command = "cycle"

	var/datum/radio_frequency/radio_connection

	var/on = TRUE
	var/alert = 0
	var/previousPressure

	/// Prevents deconstruction steps, TRUE by default. Gets overriden in initialize if it was built by players.
	/// Acts as an OOC protection for mapped-in instances.
	var/deconstruction_protected = TRUE
	var/buildstage = 1

/obj/structure/machinery/airlock_sensor/Initialize(mapload, dir, building = 0)
	. = ..()
	set_frequency(frequency)
	if(SSradio)
		set_frequency(frequency)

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

/obj/structure/machinery/airlock_sensor/Destroy()
	if(SSradio)
		SSradio.remove_object(src,frequency)
	return ..()

/obj/structure/machinery/airlock_sensor/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()

	if(distance > 1)
		. += "You are too far away to get a better look."
		return

	if(buildstage == 0)
		. += "<br>There are no connected wires."

	if(panel_open)
		. += "<br>Maintenance panel is screwed open. You can use a multitool to link \the [src] to a device saved in machinery buffer."

/obj/structure/machinery/airlock_sensor/proc/set_frequency(new_frequency)
	SSradio.remove_object(src, frequency)
	frequency = new_frequency
	radio_connection = SSradio.add_object(src, frequency, RADIO_AIRLOCK)

/obj/structure/machinery/airlock_sensor/update_icon()
	ClearOverlays()
	if(on && !panel_open)
		if(alert)
			icon_state = "airlock_sensor_alert"
		else
			icon_state = "airlock_sensor_standby"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "airlock_sensor_off"

/obj/structure/machinery/airlock_sensor/attackby(obj/item/attacking_item, mob/user)
	//Swiping ID on the access button
	if(attacking_item.GetID())
		attack_hand(user)
		return TRUE

	if(deconstruction_protected)
		to_chat(user, SPAN_WARNING("You cannot seem to get past the anti-tampering protections of this device!"))
		return

	if(buildstage == 1 && default_deconstruction_screwdriver(user, attacking_item))
		on = !on
		if(on)
			previousPressure = null
		update_icon()
		balloon_alert(user, "panel [panel_open ? "opened" : "closed"]")
		return

	if(!panel_open)
		balloon_alert(user, "open the panel first!")
		return

	return ..()

// ------ Multitool act

/obj/structure/machinery/airlock_sensor/multitool_act(mob/living/user, obj/item/tool)
	if(buildstage != 1)
		balloon_alert(user, "insert some cables first!")
		return ITEM_INTERACT_SUCCESS

	if(get_atmospherics_skill(user) < SKILL_LEVEL_TRAINED)
		to_chat(user, SPAN_WARNING("You lack the atmospherics training to link \the [src]!"))
		return ITEM_INTERACT_SUCCESS

	var/obj/item/multitool/MT = user.get_active_hand()
	if(isrobot(user))
		var/mob/living/silicon/robot/R = user
		MT = R.return_multitool()

	var/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/AC = MT?.get_buffer()
	if(!istype(AC))
		to_chat(user, SPAN_WARNING("Current device in the buffer isn't a compatible for linking!"))
		return ITEM_INTERACT_SUCCESS

	var/selection = tgui_alert(user, "Select the side this sensor is located at.", "Airlock Sensor Configuration", list("Cancel", "Exterior", "Chamber"))
	if(!selection || selection == "Cancel")
		return ITEM_INTERACT_SUCCESS

	if(selection == "Chamber")
		id_tag = "[AC.id_tag]_sensor_chamber"
	else
		id_tag = "[AC.id_tag]_sensor_exterior"

	balloon_alert(user, "airlock sensor linked")
	set_frequency(AC.frequency)
	master_tag = "[AC.id_tag]"

	return ITEM_INTERACT_SUCCESS

// ------ Wirecutter act

/obj/structure/machinery/airlock_sensor/wirecutter_act(mob/living/user, obj/item/tool)
	if(buildstage != 1)
		balloon_alert(user, "there are no cables to cut!")
		return ITEM_INTERACT_SUCCESS

	balloon_alert(user, "cables removed")
	new/obj/item/stack/cable_coil(get_turf(src), 5)
	playsound(src.loc, 'sound/items/Wirecutter.ogg', 50, 1)
	buildstage = 0

	return ITEM_INTERACT_SUCCESS

// ------ Cable act

/obj/structure/machinery/airlock_sensor/cable_act(mob/living/user, obj/item/tool)
	if(buildstage != 0)
		balloon_alert(user, "the circuit is already wired!")
		return ITEM_INTERACT_SUCCESS

	var/obj/item/stack/cable_coil/C = tool
	if (C.use(5))
		balloon_alert(user, "cables inserted")
		buildstage = 1
	else
		balloon_alert(user, "insufficient cables, at least 5 needed")

	return ITEM_INTERACT_SUCCESS

// ------ Wrench act

/obj/structure/machinery/airlock_sensor/wrench_act(mob/living/user, obj/item/tool)
	if(buildstage != 0)
		balloon_alert(user, "remove the wires first!")
		return ITEM_INTERACT_SUCCESS

	to_chat(user, "You remove the \the [src] assembly from the wall!")
	var/turf/T = get_turf(src)
	new /obj/item/frame/airlock_sensor(T)
	tool.play_tool_sound(T, 50)
	qdel(src)

/obj/structure/machinery/airlock_sensor/attack_hand(mob/user)
	. = ..()
	add_fingerprint(usr)
	if(!allowed(user))
		to_chat(user, SPAN_WARNING("Access denied."))
		return FALSE

	var/datum/signal/signal = new
	signal.transmission_method = TRANSMISSION_RADIO
	signal.data["tag"] = master_tag
	signal.data["command"] = command

	radio_connection.post_signal(src, signal, range = AIRLOCK_CONTROL_RANGE, filter = RADIO_AIRLOCK)
	ClearOverlays()
	flick("airlock_sensor_cycle", src)
	AddOverlays(emissive_appearance(icon, "airlock_sensor_cycle-e", src))
	SSicon_update.add_to_queue(src)

/obj/structure/machinery/airlock_sensor/process()
	if(on)
		var/datum/gas_mixture/air_sample = return_air()
		var/pressure = round(XGM_PRESSURE(air_sample),0.1)

		if(abs(pressure - previousPressure) > 0.001 || previousPressure == null)
			var/datum/signal/signal = new
			signal.transmission_method = TRANSMISSION_RADIO
			signal.data["tag"] = id_tag
			signal.data["timestamp"] = world.time
			signal.data["pressure"] = num2text(pressure)

			radio_connection.post_signal(src, signal, range = AIRLOCK_CONTROL_RANGE, filter = RADIO_AIRLOCK)

			previousPressure = pressure

			alert = (pressure < ONE_ATMOSPHERE*0.8)

			update_icon()

// ------ Airlock sensor subtypes

/obj/structure/machinery/airlock_sensor/airlock_interior
	command = "cycle_interior"

/obj/structure/machinery/airlock_sensor/airlock_exterior
	command = "cycle_exterior"

// ------ Access button

/obj/structure/machinery/access_button
	allow_restricted_hand_interaction = TRUE
	name = "access button"
	icon = 'icons/obj/airlock_machines.dmi'
	icon_state = "access_button_standby"
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED

	anchored = TRUE
	power_channel = AREA_USAGE_ENVIRON

	var/master_tag
	var/frequency = 1449
	var/command = "cycle"

	var/datum/radio_frequency/radio_connection

	var/on = TRUE

	/// Prevents deconstruction steps, TRUE by default. Gets overriden in initialize if it was built by players.
	/// Acts as an OOC protection for mapped-in instances.
	var/deconstruction_protected = TRUE
	var/buildstage = 1


/obj/structure/machinery/access_button/Initialize(mapload, dir, building = 0)
	. = ..()

	if(SSradio)
		set_frequency(frequency)

	if(!building)
		return

	if(dir)
		src.set_dir(dir)
	deconstruction_protected = FALSE
	buildstage = 0
	panel_open = TRUE
	on = FALSE
	pixel_x = ((dir & (NORTH|SOUTH)) ? 0 : (dir == EAST ? 22 : -22))
	pixel_y = ((dir & (NORTH|SOUTH)) ? (dir == NORTH ? 32 : -19) : 0)

	update_icon()

/obj/structure/machinery/access_button/Destroy()
	if(SSradio)
		SSradio.remove_object(src, frequency)
	return ..()

/obj/structure/machinery/access_button/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()

	if(distance > 1)
		. += "You are too far away to get a better look."
		return

	if(buildstage == 0)
		. += "<br>There are no connected wires."

	if(panel_open)
		. += "<br>Maintenance panel is screwed open. You can use a multitool to link \the [src] to a device saved in machinery buffer."

/obj/structure/machinery/access_button/update_icon()
	ClearOverlays()
	if(on && !panel_open)
		icon_state = "access_button_standby"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "access_button_off"

/obj/structure/machinery/access_button/attackby(obj/item/attacking_item, mob/user)
	//Swiping ID on the access button
	if(attacking_item.GetID())
		attack_hand(user)
		return TRUE

	if(deconstruction_protected)
		to_chat(user, SPAN_WARNING("You cannot seem to get past the anti-tampering protections of this device!"))
		return // cancels following tool_acts

	// this isn't in screwdriver_act so we don't need to do panel check in every tool_act
	if(buildstage == 1 && default_deconstruction_screwdriver(user, attacking_item))
		on = !on
		update_icon()
		balloon_alert(user, "panel [panel_open ? "opened" : "closed"]")
		return

	if(!panel_open)
		balloon_alert(user, "open the panel first!")
		return

	return ..()

// ------ Multitool act

/obj/structure/machinery/access_button/multitool_act(mob/living/user, obj/item/tool)
	if(buildstage != 1)
		balloon_alert(user, "insert some cables first!")
		return ITEM_INTERACT_SUCCESS

	if(get_atmospherics_skill(user) < SKILL_LEVEL_TRAINED)
		to_chat(user, SPAN_WARNING("You lack the atmospherics training to link \the [src]!"))
		return ITEM_INTERACT_SUCCESS

	var/obj/item/multitool/MT = user.get_active_hand()
	if(isrobot(user))
		var/mob/living/silicon/robot/R = user
		MT = R.return_multitool()

	var/obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller/AC = MT?.get_buffer()
	if(!istype(AC))
		to_chat(user, SPAN_WARNING("Current device in the buffer isn't a compatible for linking!"))
		return ITEM_INTERACT_SUCCESS

	var/selection = tgui_alert(user, "Select the side this button is located at.", "Access Button Configuration", list("Cancel", "Exterior", "Interior"))
	if(!selection || selection == "Cancel")
		return ITEM_INTERACT_SUCCESS

	if(selection == "Interior")
		command = "cycle_interior"
	else
		command = "cycle_exterior"

	balloon_alert(user, "access button linked")
	set_frequency(AC.frequency)
	master_tag = "[AC.id_tag]"

	return ITEM_INTERACT_SUCCESS

// ------ Wirecutter act

/obj/structure/machinery/access_button/wirecutter_act(mob/living/user, obj/item/tool)
	if(buildstage != 1)
		balloon_alert(user, "there are no cables to cut!")
		return ITEM_INTERACT_SUCCESS

	balloon_alert(user, "cables removed")
	new/obj/item/stack/cable_coil(get_turf(src), 5)
	playsound(src.loc, 'sound/items/Wirecutter.ogg', 50, 1)
	buildstage = 0

	return ITEM_INTERACT_SUCCESS

// ------ Cable act

/obj/structure/machinery/access_button/cable_act(mob/living/user, obj/item/tool)
	if(buildstage != 0)
		balloon_alert(user, "the circuit is already wired!")
		return ITEM_INTERACT_SUCCESS

	var/obj/item/stack/cable_coil/C = tool
	if (C.use(5))
		balloon_alert(user, "cables inserted")
		buildstage = 1
	else
		balloon_alert(user, "insufficient cables, at least 5 needed!")

	return ITEM_INTERACT_SUCCESS

// ------ Wrench act

/obj/structure/machinery/access_button/wrench_act(mob/living/user, obj/item/tool)
	if(buildstage != 0)
		balloon_alert(user, "remove the wires first!")
		return ITEM_INTERACT_SUCCESS

	to_chat(user, "You remove the \the [src] assembly from the wall!")
	var/turf/T = get_turf(src)
	new /obj/item/frame/access_button(T)
	tool.play_tool_sound(T, 50)
	qdel(src)

/obj/structure/machinery/access_button/attack_hand(mob/user)
	. = ..()
	add_fingerprint(usr)
	if(!allowed(user))
		to_chat(user, SPAN_WARNING("Access denied"))

	else if(radio_connection)
		var/datum/signal/signal = new
		signal.transmission_method = TRANSMISSION_RADIO
		signal.data["tag"] = master_tag
		signal.data["command"] = command

		radio_connection.post_signal(src, signal, range = AIRLOCK_CONTROL_RANGE, filter = RADIO_AIRLOCK)
	flick("access_button_cycle", src)
	AddOverlays(emissive_appearance(icon, "access_button_cycle-e", src))
	SSicon_update.add_to_queue(src)

/obj/structure/machinery/access_button/proc/set_frequency(new_frequency)
	SSradio.remove_object(src, frequency)
	frequency = new_frequency
	radio_connection = SSradio.add_object(src, frequency, RADIO_AIRLOCK)

/obj/structure/machinery/access_button/Destroy()
	if(SSradio)
		SSradio.remove_object(src, frequency)
	return ..()

// ------ Access button subtypes

/obj/structure/machinery/access_button/airlock_interior
	frequency = 1379
	command = "cycle_interior"

/obj/structure/machinery/access_button/airlock_exterior
	frequency = 1379
	command = "cycle_exterior"

// ------

/obj/structure/machinery/door/airlock/proc/command(var/new_command)
	cur_command = new_command

	//if there's no power, receive the signal but just don't do anything. This allows airlocks to continue to work normally once power is restored
	if(arePowerSystemsOn())
		INVOKE_ASYNC(src, PROC_REF(execute_current_command))

#undef AIRLOCK_CONTROL_RANGE
