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
	if(!cur_command)
		return
	if(operating)
		queue_command()
		return

	var/command = cur_command
	do_command(command)
	if(command != cur_command)
		return
	if(command_completed(command))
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
			if(density)
				unlock()
				sleep(0.2 SECONDS)
				if(cur_command != command)
					return
				open()
			if(!operating && !density)
				lock()

		if("secure_close")
			if(!density)
				unlock()
				close()
			if(!operating && density)
				lock()

	send_status()

/obj/structure/machinery/door/airlock/finish_operation()
	..()
	// Bolt in the requested position, or reverse if a new order arrived in motion.
	if(cur_command == "secure_open" || cur_command == "secure_close")
		execute_current_command()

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
	if(new_frequency)
		frequency = new_frequency
		radio_connection = SSradio.add_object(src, frequency, RADIO_AIRLOCK)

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

	var/on = 1
	var/alert = 0
	var/previousPressure

/obj/structure/machinery/airlock_sensor/update_icon()
	ClearOverlays()
	if(on)
		if(alert)
			icon_state = "airlock_sensor_alert"
		else
			icon_state = "airlock_sensor_standby"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "airlock_sensor_off"

/obj/structure/machinery/airlock_sensor/attackby(obj/item/attacking_item, mob/user)
	//Swiping ID on the access button
	if (attacking_item.GetID())
		attack_hand(user)
		return TRUE
	return ..()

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

/obj/structure/machinery/airlock_sensor/proc/set_frequency(new_frequency)
	SSradio.remove_object(src, frequency)
	frequency = new_frequency
	radio_connection = SSradio.add_object(src, frequency, RADIO_AIRLOCK)

/obj/structure/machinery/airlock_sensor/Initialize()
	. = ..()
	set_frequency(frequency)
	if(SSradio)
		set_frequency(frequency)

/obj/structure/machinery/airlock_sensor/Destroy()
	if(SSradio)
		SSradio.remove_object(src,frequency)
	return ..()

/obj/structure/machinery/airlock_sensor/airlock_interior
	command = "cycle_interior"

/obj/structure/machinery/airlock_sensor/airlock_exterior
	command = "cycle_exterior"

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

	var/on = 1


/obj/structure/machinery/access_button/update_icon()
	ClearOverlays()
	if(on)
		icon_state = "access_button_standby"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "access_button_off"

/obj/structure/machinery/access_button/attackby(obj/item/attacking_item, mob/user)
	//Swiping ID on the access button
	if(attacking_item.GetID())
		attack_hand(user)
		return TRUE
	return ..()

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

/obj/structure/machinery/access_button/Initialize()
	. = ..()

	if(SSradio)
		set_frequency(frequency)

	update_icon()

/obj/structure/machinery/access_button/Destroy()
	if(SSradio)
		SSradio.remove_object(src, frequency)
	return ..()

/obj/structure/machinery/access_button/airlock_interior
	frequency = 1379
	command = "cycle_interior"

/obj/structure/machinery/access_button/airlock_exterior
	frequency = 1379
	command = "cycle_exterior"

/obj/structure/machinery/door/airlock/proc/command(var/new_command)
	cur_command = new_command

	//if there's no power, receive the signal but just don't do anything. This allows airlocks to continue to work normally once power is restored
	if(arePowerSystemsOn())
		INVOKE_ASYNC(src, PROC_REF(execute_current_command))
