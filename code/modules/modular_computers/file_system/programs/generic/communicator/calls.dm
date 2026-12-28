/datum/computer_file/program/communicator/proc/request_voice_call(datum/computer_file/program/communicator/target_comm, target_address)
	if(active_call && target_comm?.active_call == active_call)
		computer.output_error("That communicator is already in this call.")
		return FALSE
	if(!send_comm_request(target_address, CALL_REQUESTS))
		computer.output_error("Unable to call {[target_address]}.")
		return FALSE
	current_tab = COMM_CALL_TAB
	target_comm.current_tab = COMM_CALL_TAB
	computer.output_notice("Calling {[target_address]}...")
	refresh_icon_state()
	target_comm.refresh_icon_state()
	return TRUE

/datum/computer_file/program/communicator/proc/cancel_voice_call(datum/computer_file/program/communicator/target_comm, target_address, message)
	cancel_comm_request(target_address, CALL_REQUESTS)
	if(message && target_comm)
		target_comm.computer.output_error(message)
	current_tab = initial(current_tab)
	if(target_comm?.current_tab == COMM_CALL_TAB && !target_comm.active_call)
		target_comm.current_tab = initial(target_comm.current_tab)
	refresh_icon_state()
	target_comm?.refresh_icon_state()
	return TRUE

/datum/computer_file/program/communicator/proc/call_checks(caller_address)
	if(QDELETED(src) || !(caller_address in comm_requests[INCOMING_REQUESTS][CALL_REQUESTS]) || active_call)
		connecting_to_address = null
		return FALSE
	var/datum/computer_file/program/communicator/caller_comm = GLOB.active_communicator_apps[caller_address]
	if(QDELETED(caller_comm) || GLOB.active_communicator_apps[get_computer_address()] != src)
		computer.output_error("Connection to {[caller_address]} lost!")
		connecting_to_address = null
		return FALSE
	return TRUE

/datum/computer_file/program/communicator/proc/accept_call(datum/computer_file/program/communicator/caller_comm)
	var/caller_address = caller_comm?.get_computer_address()
	if(!caller_address || !call_checks(caller_address))
		return FALSE
	connecting_to_address = caller_address
	caller_comm.cancel_comm_request(get_computer_address(), CALL_REQUESTS)

	var/datum/comm_call/new_call = caller_comm.active_call
	if(!new_call)
		new_call = new()
		new_call.add_device(caller_comm)
	new_call.add_device(src)

	connecting_to_address = null
	speakerphone_on = FALSE
	microphone_on = TRUE
	current_tab = COMM_CALL_TAB
	caller_comm.current_tab = COMM_CALL_TAB
	computer.output_notice("Connection to [caller_comm.computer] established!")
	caller_comm.computer.output_notice("Connection to [computer] established!")

	// A connected phone must not keep ringing other callers.
	var/list/other_callers = comm_requests[INCOMING_REQUESTS][CALL_REQUESTS].Copy()
	for(var/other_address in other_callers)
		var/datum/computer_file/program/communicator/other_comm = GLOB.active_communicator_apps[other_address]
		if(other_comm)
			other_comm.cancel_voice_call(src, get_computer_address(), "[get_user_name()] is now busy.")
		else
			comm_requests[INCOMING_REQUESTS][CALL_REQUESTS] -= other_address
	refresh_icon_state()
	caller_comm.refresh_icon_state()
	return TRUE

/datum/computer_file/program/communicator/proc/set_active_call(datum/comm_call/new_call)
	active_call = new_call
	var/static/list/holder_signals = list(COMSIG_ITEM_POST_EQUIPPED, COMSIG_ITEM_REMOVE, COMSIG_ITEM_DROPPED, COMSIG_MOVABLE_MOVED)
	if(active_call)
		RegisterSignals(computer, holder_signals, PROC_REF(update_call_indicator))
	else
		UnregisterSignal(computer, holder_signals)
	update_call_indicator()

/datum/computer_file/program/communicator/proc/update_call_indicator()
	SIGNAL_HANDLER
	var/mob/living/holder = computer?.loc
	if(!active_call || !istype(holder) || QDELETED(holder) || !holder.is_holding(computer))
		holder = null
	if(call_indicator?.master == holder)
		return
	if(call_indicator)
		LAZYREMOVE(call_indicator.master.update_on_z, call_indicator)
		QDEL_NULL(call_indicator)
	if(!holder)
		return

	// Face the tail toward the holder, to the left of the normal typing bubble.
	call_indicator = new(null, holder)
	call_indicator.icon_state = "default0"
	call_indicator.appearance_flags = APPEARANCE_UI
	call_indicator.transform = matrix().Scale(-1, 1)
	// Mirror the 64px frame about the holder's 32px tile center.
	call_indicator.pixel_x -= WORLD_ICON_SIZE
	holder.add_vis_contents(call_indicator)
	LAZYADD(holder.update_on_z, call_indicator)

/datum/computer_file/program/communicator/proc/end_call(message)
	if(!active_call)
		return FALSE
	active_call.remove_device(src, message)
	if(current_tab == COMM_CALL_TAB)
		current_tab = initial(current_tab)
	refresh_icon_state()
	return TRUE
