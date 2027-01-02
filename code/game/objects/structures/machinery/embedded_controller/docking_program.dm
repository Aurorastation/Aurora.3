
#define STATE_UNDOCKED		0
#define STATE_DOCKING		1
#define STATE_UNDOCKING		2
#define STATE_DOCKED		3

#define MODE_NONE			0
#define MODE_SERVER			1
#define MODE_CLIENT			2	//The one who initiated the docking, and who can initiate the undocking. The server cannot initiate undocking, and is the one responsible for deciding to accept a docking request and signals when docking and undocking is complete. (Think server == station, client == shuttle)

#define MESSAGE_RESEND_TIME 5	//how long (in seconds) do we wait before resending a message

/*
	*** STATE TABLE ***

	MODE_CLIENT|STATE_UNDOCKED		sent a request for docking and now waiting for a reply.
	MODE_CLIENT|STATE_DOCKING		server told us they are OK to dock, waiting for our docking port to be ready.
	MODE_CLIENT|STATE_DOCKED		idle - docked as client.
	MODE_CLIENT|STATE_UNDOCKING		we are either waiting for our docking port to be ready or for the server to give us the OK to finish undocking.

	MODE_SERVER|STATE_UNDOCKED		should never happen.
	MODE_SERVER|STATE_DOCKING		someone requested docking, we are waiting for our docking port to be ready.
	MODE_SERVER|STATE_DOCKED		idle - docked as server
	MODE_SERVER|STATE_UNDOCKING		client requested undocking, we are waiting for our docking port to be ready.

	MODE_NONE|STATE_UNDOCKED		idle - not docked.
	MODE_NONE|anything else			should never happen.

	*** Docking Signals ***

	Docking
	Client sends request_dock
	Server sends confirm_dock to say that yes, we will serve your request
	When client is ready, sends confirm_dock
	Server sends confirm_dock back to indicate that docking is complete

	Undocking
	Client sends request_undock
	When client is ready, sends confirm_undock
	Server sends confirm_undock back to indicate that docking is complete

	Note that in both cases each side exchanges confirm_dock before the docking operation is considered done.
	The client first sends a confirm message to indicate it is ready, and then finally the server will send it's
	confirm message to indicate that the operation is complete.

	Note also that when docking, the server sends an additional confirm message. This is because before docking,
	the server and client do not have a defined relationship. Before undocking, the server and client are already
	related to each other, thus the extra confirm message is not needed.

	*** Override, what is it? ***

	The purpose of enabling the override is to prevent the docking program from automatically doing things with the docking port when docking or undocking.
	Maybe the shuttle is full of plamsa/phoron for some reason, and you don't want the door to automatically open, or the airlock to cycle.
	This means that the prepare_for_docking/undocking and finish_docking/undocking procs don't get called.

	The docking controller will still check the state of the docking port, and thus prevent the shuttle from launching unless they force the launch (handling forced
	launches is not the docking controller's responsibility). In this case it is up to the players to manually get the docking port into a good state to undock
	(which usually just means closing and locking the doors).

	In line with this, docking controllers should prevent players from manually doing things when the override is NOT enabled.
*/


/datum/computer/file/embedded_program/docking
	var/tag_target				//the tag of the docking controller that we are trying to dock with
	var/dock_state = STATE_UNDOCKED
	var/control_mode = MODE_NONE
	var/response_sent = 0		//so we don't spam confirmation messages
	var/resend_counter = 0		//for periodically resending confirmation messages in case they are missed

	var/override_enabled = 0	//when enabled, do not open/close doors or cycle airlocks and wait for the player to do it manually
	var/received_confirm = 0	//for undocking, whether the server has received a confirmation from the client

/datum/computer/file/embedded_program/docking/New()
	..()
	if(id_tag)
		SSshuttle.docking_registry[id_tag] = src

/datum/computer/file/embedded_program/docking/Destroy()
	SSshuttle.docking_registry -= id_tag
	return ..()

/datum/computer/file/embedded_program/docking/receive_signal(datum/signal/signal, receive_method, receive_param)
	var/receive_tag = signal.data["tag"]		//for docking signals, this is the sender id
	var/command = signal.data["command"]
	var/recipient = signal.data["recipient"]	//the intended recipient of the docking signal

	if (recipient != id_tag)
		return	//this signal is not for us

	switch (command)
		if ("confirm_dock")
			if (control_mode == MODE_CLIENT && dock_state == STATE_UNDOCKED && receive_tag == tag_target)
				dock_state = STATE_DOCKING
				broadcast_docking_status()
				if (!override_enabled)
					prepare_for_docking()
				queue_docking_check()

			else if (control_mode == MODE_CLIENT && dock_state == STATE_DOCKING && receive_tag == tag_target)
				dock_state = STATE_DOCKED
				broadcast_docking_status()
				if (!override_enabled)
					finish_docking()	//client done docking!
				response_sent = 0
				SEND_SIGNAL(src, COMSIG_DOCKING_COMPLETE)
			else if (control_mode == MODE_SERVER && dock_state == STATE_DOCKING && receive_tag == tag_target)	//client just sent us the confirmation back, we're done with the docking process
				received_confirm = 1
				queue_docking_check()

		if ("request_dock")
			if (control_mode == MODE_NONE && dock_state == STATE_UNDOCKED)
				control_mode = MODE_SERVER

				dock_state = STATE_DOCKING
				broadcast_docking_status()

				tag_target = receive_tag
				if (!override_enabled)
					prepare_for_docking()
				send_docking_command(tag_target, "confirm_dock")	//acknowledge the request

		if ("confirm_undock")
			if (control_mode == MODE_CLIENT && dock_state == STATE_UNDOCKING && receive_tag == tag_target)
				if (!override_enabled)
					finish_undocking()
				reset()		//client is done undocking!
				SEND_SIGNAL(src, COMSIG_DOCKING_COMPLETE)
			else if (control_mode == MODE_SERVER && dock_state == STATE_UNDOCKING && receive_tag == tag_target)
				received_confirm = 1
				queue_docking_check()

		if ("request_undock")
			if (control_mode == MODE_SERVER && dock_state == STATE_DOCKED && receive_tag == tag_target)
				dock_state = STATE_UNDOCKING
				broadcast_docking_status()

				if (!override_enabled)
					prepare_for_undocking()

		if ("dock_error")
			if (receive_tag == tag_target)
				reset()

/// Radio delivery is synchronous. Coalesce replies from paired doors and run
/// after the sender has finished updating its state, without ticking machinery.
/datum/computer/file/embedded_program/docking/proc/queue_docking_check()
	if(dock_state == STATE_DOCKING || dock_state == STATE_UNDOCKING)
		addtimer(CALLBACK(src, PROC_REF(advance_docking)), 1 TICKS, TIMER_UNIQUE)

/datum/computer/file/embedded_program/docking/proc/advance_docking()
	switch(dock_state)
		if (STATE_DOCKING)	//waiting for our docking port to be ready for docking
			if (ready_for_docking())
				if (control_mode == MODE_CLIENT)
					if (!response_sent)
						send_docking_command(tag_target, "confirm_dock")	//tell the server we're ready
						response_sent = 1

				else if (control_mode == MODE_SERVER && received_confirm)
					send_docking_command(tag_target, "confirm_dock")	//tell the client we are done docking.

					dock_state = STATE_DOCKED
					broadcast_docking_status()

					if (!override_enabled)
						finish_docking()	//server done docking!
					response_sent = 0
					received_confirm = 0

		if (STATE_UNDOCKING)
			if (ready_for_undocking())
				if (control_mode == MODE_CLIENT)
					if (!response_sent)
						send_docking_command(tag_target, "confirm_undock")	//tell the server we are OK to undock.
						response_sent = 1

				else if (control_mode == MODE_SERVER && received_confirm)
					send_docking_command(tag_target, "confirm_undock")	//tell the client we are done undocking.
					if (!override_enabled)
						finish_undocking()
					reset()		//server is done undocking!

/datum/computer/file/embedded_program/docking/process()
	advance_docking()

	// Only machinery ticks count towards retransmission.
	if (response_sent || resend_counter > 0)
		resend_counter++

	if (resend_counter >= MESSAGE_RESEND_TIME || (dock_state != STATE_DOCKING && dock_state != STATE_UNDOCKING))
		response_sent = 0
		resend_counter = 0

	//handle invalid states
	if (control_mode == MODE_NONE && dock_state != STATE_UNDOCKED)
		if (tag_target)
			send_docking_command(tag_target, "dock_error")
		reset()
	if (control_mode == MODE_SERVER && dock_state == STATE_UNDOCKED)
		control_mode = MODE_NONE


/datum/computer/file/embedded_program/docking/proc/initiate_docking(var/target)
	if (dock_state != STATE_UNDOCKED || control_mode == MODE_SERVER)	//must be undocked and not serving another request to begin a new docking handshake
		return

	tag_target = target
	control_mode = MODE_CLIENT

	send_docking_command(tag_target, "request_dock")

/datum/computer/file/embedded_program/docking/proc/initiate_undocking()
	if (dock_state != STATE_DOCKED || control_mode != MODE_CLIENT)		//must be docked and must be client to start undocking
		return

	dock_state = STATE_UNDOCKING
	broadcast_docking_status()

	if (!override_enabled)
		prepare_for_undocking()

	send_docking_command(tag_target, "request_undock")
	queue_docking_check()

//tell the docking port to start getting ready for docking - e.g. pressurize
/datum/computer/file/embedded_program/docking/proc/prepare_for_docking()
	return

//are we ready for docking?
/datum/computer/file/embedded_program/docking/proc/ready_for_docking()
	return 1

//we are docked, open the doors or whatever.
/datum/computer/file/embedded_program/docking/proc/finish_docking()
	return

//tell the docking port to start getting ready for undocking - e.g. close those doors.
/datum/computer/file/embedded_program/docking/proc/prepare_for_undocking()
	return

//we are docked, open the doors or whatever.
/datum/computer/file/embedded_program/docking/proc/finish_undocking()
	return

//are we ready for undocking?
/datum/computer/file/embedded_program/docking/proc/ready_for_undocking()
	return 1

/datum/computer/file/embedded_program/docking/proc/enable_override()
	override_enabled = 1

/datum/computer/file/embedded_program/docking/proc/disable_override()
	override_enabled = 0

/datum/computer/file/embedded_program/docking/proc/reset()
	dock_state = STATE_UNDOCKED
	broadcast_docking_status()

	control_mode = MODE_NONE
	tag_target = null
	response_sent = 0
	received_confirm = 0

/datum/computer/file/embedded_program/docking/proc/force_undock()
	if (tag_target)
		send_docking_command(tag_target, "dock_error")
	reset()

/datum/computer/file/embedded_program/docking/proc/docked()
	return (dock_state == STATE_DOCKED)

/datum/computer/file/embedded_program/docking/proc/undocked()
	return (dock_state == STATE_UNDOCKED)

//returns 1 if we are saftely undocked (and the shuttle can leave)
/datum/computer/file/embedded_program/docking/proc/can_launch()
	return undocked()

/datum/computer/file/embedded_program/docking/proc/send_docking_command(var/recipient, var/command)
	var/datum/signal/signal = new
	signal.data["tag"] = id_tag
	signal.data["command"] = command
	signal.data["recipient"] = recipient
	post_signal(signal)

/datum/computer/file/embedded_program/docking/proc/broadcast_docking_status()
	var/datum/signal/signal = new
	signal.data["tag"] = id_tag
	signal.data["dock_status"] = get_docking_status()
	post_signal(signal)

/// Several leaves can share a tag. The last door's radio report alone cannot
/// tell us whether the entire opening is sealed.
/datum/computer/file/embedded_program/docking/proc/docking_doors_secured(inner_tag, outer_tag, require_both = FALSE)
	var/obj/structure/machinery/embedded_controller/radio/controller = master
	if(!controller)
		return FALSE
	var/interior = FALSE
	var/exterior = FALSE
	for(var/obj/structure/machinery/door/airlock/door in SSradio.get_devices(controller.frequency, RADIO_AIRLOCK))
		if(door.id_tag == inner_tag)
			interior = TRUE
		else if(outer_tag && door.id_tag == outer_tag)
			exterior = TRUE
		else
			continue
		if(!door.density || !door.locked || door.operating || door.cur_command == "secure_open" || door.cur_command == "open")
			return FALSE
	// Some docks have only one set of doors. Check every mapped leaf on
	// departure, but only allow a sealed two-sided chamber to skip cycling.
	return !require_both || (interior && exterior)

/// A confirmed dock and a passable hatch are separate events.
/datum/computer/file/embedded_program/docking/proc/get_port_status()
	if(!master || !master.on || (master.stat & (NOPOWER | BROKEN)))
		return "controller offline"
	if(override_enabled)
		return "manual override"

/// Check each leaf before reporting that the doors are open.
/datum/computer/file/embedded_program/docking/proc/get_hatch_status(inner_tag, outer_tag)
	var/obj/structure/machinery/embedded_controller/radio/controller = master
	var/inner_found = FALSE
	var/outer_found = FALSE
	for(var/obj/structure/machinery/door/airlock/door in SSradio.get_devices(controller.frequency, RADIO_AIRLOCK))
		if(door.id_tag == inner_tag)
			inner_found = TRUE
		else if(outer_tag && door.id_tag == outer_tag)
			outer_found = TRUE
		else
			continue
		if(docked() && !door.density)
			continue
		if(!docked() && door.density && door.locked && !door.operating)
			continue
		if(!door.arePowerSystemsOn())
			return "door unpowered"
		if(door.welded)
			return "door welded"
		if(docked())
			return door.operating ? "doors opening" : "doors closed"
		if(door.operating)
			return "doors closing"
		if(!door.density && door.safe)
			for(var/turf/tile in door.locs)
				for(var/atom/movable/obstacle in tile)
					if(obstacle.blocks_airlock())
						return "door obstructed"
		return door.density ? "waiting for bolts" : "door still open"
	if(docked() && inner_found && (!outer_tag || outer_found))
		return "doors open"

/datum/computer/file/embedded_program/docking/proc/get_docking_status()
	switch (dock_state)
		if (STATE_UNDOCKED) return "undocked"
		if (STATE_DOCKING) return "docking"
		if (STATE_UNDOCKING) return "undocking"
		if (STATE_DOCKED) return "docked"


#undef STATE_UNDOCKED
#undef STATE_DOCKING
#undef STATE_UNDOCKING
#undef STATE_DOCKED

#undef MODE_NONE
#undef MODE_SERVER
#undef MODE_CLIENT
