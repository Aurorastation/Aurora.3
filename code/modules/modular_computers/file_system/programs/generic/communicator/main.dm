/// Active, registered communicator applications, keyed by their public-facing NTNet number.
GLOBAL_LIST_EMPTY(active_communicator_apps)

/datum/computer_file/program/communicator
	filename = "ntnet_comm"
	filedesc = "Communicator"
	program_icon_state = "comm"
	extended_desc = "A private NTNet client for direct calls, contacts, and text messages."
	size = 16
	// NTNet is required for communication, not for local history and settings.
	requires_ntnet = FALSE
	requires_ntnet_feature = NTNET_COMMUNICATION
	available_on_ntnet = FALSE
	usage_flags = PROGRAM_COMMUNICATOR
	network_destination = "NTNet Communicator Service"
	tgui_id = "Communicator"

	/// Communication service availability, independent of general NTNet reception.
	var/has_service = FALSE
	/// The phone call this device is currently connected to.
	var/datum/comm_call/active_call
	/// Separate from the holder's own typing bubble, so both can be visible.
	var/atom/movable/typing_indicator/call_indicator
	/// Associative list of the other party's address to a shared text conversation.
	var/alist/active_chats = alist()
	/// Local contact book: address to last-known display name.
	var/alist/friends = alist()
	/// Incoming and outgoing signaling requests.
	var/alist/comm_requests = alist(
		INCOMING_REQUESTS = alist(
			CALL_REQUESTS = list(),
			FRIEND_REQUESTS = list(),
		),
		OUTGOING_REQUESTS = alist(
			CALL_REQUESTS = list(),
			FRIEND_REQUESTS = list(),
		)
	)

	var/current_tab = COMM_HOME_TAB
	/// The conversation open on this device, independent of the TGUI window.
	var/selected_chat_address
	var/connecting_to_address
	var/custom_username
	var/visible_on_network = TRUE
	var/speakerphone_on = FALSE
	var/microphone_on = TRUE

	/// Limited video feed state. Only one person can view from a device at once.
	var/video_call_on = FALSE
	var/mob/video_viewer
	var/datum/computer_file/program/communicator/video_target
	/// Native map control embedded in the requesting viewer's communicator UI.
	var/atom/movable/screen/map_view/communicator/video_feed
	/// The outermost movable carrying the remote camera, while the feed exists.
	var/atom/movable/video_subject
	/// Whether this device is displaying approved remote projections.
	var/hologram_on = FALSE
	/// Participants who consented to being projected by this device in this call.
	var/list/datum/computer_file/program/communicator/approved_holograms = list()
	/// Receiver approvals pending for video/hologram features, keyed by feature then address.
	var/alist/incoming_feature_requests = alist(VIDEO_REQUESTS = list(), HOLOGRAM_REQUESTS = list())
	var/alist/outgoing_feature_requests = alist(VIDEO_REQUESTS = list(), HOLOGRAM_REQUESTS = list())
	var/mob/pending_video_viewer

/datum/computer_file/program/communicator/New(obj/item/modular_computer/comp)
	. = ..()
	if(!istype(comp))
		return
	RegisterSignal(computer, COMSIG_MOD_COMPUTER_HW_INSTALLED, PROC_REF(on_hw_installed))
	RegisterSignal(computer, COMSIG_MOD_COMPUTER_HW_UNINSTALLED, PROC_REF(on_hw_uninstalled))

/datum/computer_file/program/communicator/Destroy()
	remove_from_active()
	clean_variables(clear_chats = TRUE)
	return ..()

/datum/computer_file/program/communicator/run_program(mob/user)
	if(!get_computer_address())
		computer.output_error("ERROR: Unable to locate network card.")
		return FALSE
	. = ..()
	if(!.)
		return FALSE
	has_service = !!get_signal(requires_ntnet_feature)
	add_to_active()
	refresh_icon_state()
	incoming_feature_requests = alist(VIDEO_REQUESTS = list(), HOLOGRAM_REQUESTS = list())
	outgoing_feature_requests = alist(VIDEO_REQUESTS = list(), HOLOGRAM_REQUESTS = list())
	pending_video_viewer = null
	return TRUE

/datum/computer_file/program/communicator/kill_program(forced)
	. = ..()
	has_service = FALSE
	remove_from_active()
	clean_variables()
	current_tab = initial(current_tab)
	refresh_icon_state()
	return .

/datum/computer_file/program/communicator/process_tick()
	var/available = !!get_signal(requires_ntnet_feature)
	if(available != has_service)
		has_service = available
		if(has_service)
			add_to_active()
		else
			remove_from_active()
			clean_variables()
	if(video_call_on && !update_video_view())
		stop_video_call()
	return TRUE

/datum/computer_file/program/communicator/event_registered()
	. = ..()
	add_to_active()
	update_static_data_for_all_viewers()

/datum/computer_file/program/communicator/event_unregistered()
	. = ..()
	remove_from_active()
	clean_variables()
	update_static_data_for_all_viewers()

/datum/computer_file/program/communicator/proc/on_hw_installed(obj/item/modular_computer/source, mob/living/user, obj/item/computer_hardware/hardware)
	SIGNAL_HANDLER
	if(istype(hardware, /obj/item/computer_hardware/network_card))
		has_service = !!get_signal(requires_ntnet_feature)
		add_to_active()

/datum/computer_file/program/communicator/proc/on_hw_uninstalled(obj/item/modular_computer/source, mob/living/user, obj/item/computer_hardware/hardware)
	SIGNAL_HANDLER
	if(!istype(hardware, /obj/item/computer_hardware/network_card))
		return
	var/obj/item/computer_hardware/network_card/network_card = hardware
	has_service = FALSE
	remove_from_active(network_card.identification_addr)
	clean_variables()

/// Registers the application without ever replacing a device already using the same number.
/datum/computer_file/program/communicator/proc/add_to_active(address)
	address ||= get_computer_address()
	if(!has_service || program_state != PROGRAM_STATE_ACTIVE || !address || !computer?.registered_id || !validate_ntnet_address(address))
		return FALSE
	address = lowertext(address)
	var/datum/computer_file/program/communicator/existing = GLOB.active_communicator_apps[address]
	if(existing && existing != src)
		computer.output_error("ERROR: Communicator number {[address]} is already in use.")
		return FALSE
	GLOB.active_communicator_apps[address] = src
	return TRUE

/datum/computer_file/program/communicator/proc/remove_from_active(address)
	address ||= get_computer_address()
	if(address && GLOB.active_communicator_apps[address] == src)
		GLOB.active_communicator_apps -= address

/// Recheck both endpoints for user actions that can arrive between device ticks.
/datum/computer_file/program/communicator/proc/can_reach(datum/computer_file/program/communicator/target)
	if(!target || target == src || !has_service || !target.has_service)
		return FALSE
	if(GLOB.active_communicator_apps[get_computer_address()] != src || GLOB.active_communicator_apps[target.get_computer_address()] != target)
		return FALSE
	return get_signal(requires_ntnet_feature) && target.get_signal(requires_ntnet_feature)

/// Ends transient communications. Contacts and message history survive normal power/network loss.
/datum/computer_file/program/communicator/proc/clean_variables(clear_chats = FALSE)
	stop_video_call()
	hologram_on = FALSE
	if(active_call)
		active_call.remove_device(src)

	var/our_address = get_computer_address()
	for(var/category in comm_requests[INCOMING_REQUESTS])
		var/list/incoming_copy = comm_requests[INCOMING_REQUESTS][category].Copy()
		for(var/address in incoming_copy)
			var/datum/computer_file/program/communicator/other_comm = GLOB.active_communicator_apps[address]
			if(our_address && other_comm)
				other_comm.cancel_comm_request(our_address, category)
			// Our address may already be absent from the directory.
			comm_requests[INCOMING_REQUESTS][category] -= address

	for(var/category in comm_requests[OUTGOING_REQUESTS])
		var/list/outgoing_copy = comm_requests[OUTGOING_REQUESTS][category].Copy()
		for(var/address in outgoing_copy)
			cancel_comm_request(address, category)

	connecting_to_address = null
	if(current_tab == COMM_CALL_TAB)
		current_tab = initial(current_tab)

	if(clear_chats)
		selected_chat_address = null
		var/list/chats_to_detach = list()
		for(var/address in active_chats)
			chats_to_detach |= active_chats[address]
		for(var/datum/comm_chat/chat as anything in chats_to_detach)
			chat.remove_participant(src)
		active_chats.Cut()
	refresh_icon_state()

/datum/computer_file/program/communicator/proc/get_computer_address()
	return lowertext(computer?.network_card?.identification_addr)

/datum/computer_file/program/communicator/proc/get_user_name()
	var/obj/item/modular_computer/handheld/communicator/communicator = computer
	return custom_username || communicator?.directory_name || computer?.registered_id?.registered_name

/// Apply the same name validation to loadout preferences and in-game settings.
/datum/computer_file/program/communicator/proc/set_display_name(name_input)
	var/new_name = sanitize(name_input, MAX_NAME_LEN)
	if(!new_name || new_name == "__reset" || new_name == computer?.registered_id?.registered_name)
		custom_username = null
	else
		custom_username = new_name

/datum/computer_file/program/communicator/proc/get_device_tier()
	var/obj/item/modular_computer/handheld/communicator/communicator = computer
	return communicator?.communicator_tier || COMMUNICATOR_TIER_BASIC

/datum/computer_file/program/communicator/proc/get_tier_name()
	switch(get_device_tier())
		if(COMMUNICATOR_TIER_HOLOGRAPHIC)
			return "Holographic"
		if(COMMUNICATOR_TIER_VIDEO)
			return "Video"
	return "Basic"

/datum/computer_file/program/communicator/proc/is_valid_request_category(category)
	return category == CALL_REQUESTS || category == FRIEND_REQUESTS

/datum/computer_file/program/communicator/proc/request_feature(datum/computer_file/program/communicator/target_comm, feature, mob/requester)
	if(!active_call || !target_comm || target_comm == src || !(target_comm in active_call.connected_comms) || !(feature in list(VIDEO_REQUESTS, HOLOGRAM_REQUESTS)))
		return FALSE
	if(feature == VIDEO_REQUESTS && length(outgoing_feature_requests[feature]))
		return FALSE
	if(feature == HOLOGRAM_REQUESTS && (target_comm in approved_holograms))
		return FALSE
	var/source_address = get_computer_address()
	if(!source_address || (source_address in target_comm.incoming_feature_requests[feature]))
		return FALSE
	outgoing_feature_requests[feature] |= target_comm.get_computer_address()
	target_comm.incoming_feature_requests[feature] |= source_address
	if(feature == VIDEO_REQUESTS)
		pending_video_viewer = requester
	target_comm.computer.get_notification("New [feature] request!", 1, get_user_name())
	target_comm.refresh_icon_state()
	refresh_icon_state()
	return TRUE

/datum/computer_file/program/communicator/proc/respond_feature_request(datum/computer_file/program/communicator/source_comm, feature, approved)
	if(!active_call || source_comm?.active_call != active_call || !(feature in list(VIDEO_REQUESTS, HOLOGRAM_REQUESTS)))
		return FALSE
	var/source_address = source_comm?.get_computer_address()
	if(!source_address || !(source_address in incoming_feature_requests[feature]))
		return FALSE
	incoming_feature_requests[feature] -= source_address
	source_comm.outgoing_feature_requests[feature] -= get_computer_address()
	if(approved)
		if(feature == VIDEO_REQUESTS)
			source_comm.begin_video_call(source_comm.pending_video_viewer, src)
		else if(feature == HOLOGRAM_REQUESTS)
			source_comm.approved_holograms |= src
			source_comm.hologram_on = TRUE
			source_comm.active_call?.refresh_holograms()
	var/response_text = approved ? "approved" : "denied"
	source_comm.computer.get_notification("Your [feature] request was [response_text] by [get_user_name()].", 1, get_user_name())
	if(feature == VIDEO_REQUESTS)
		source_comm.pending_video_viewer = null
	refresh_icon_state()
	source_comm.refresh_icon_state()
	return TRUE

/datum/computer_file/program/communicator/proc/send_comm_request(target_address, category)
	target_address = lowertext(target_address)
	var/source_address = get_computer_address()
	var/datum/computer_file/program/communicator/target_comm = GLOB.active_communicator_apps[target_address]
	if(!is_valid_request_category(category) || !can_reach(target_comm))
		return FALSE
	if(target_address in comm_requests[OUTGOING_REQUESTS][category])
		return FALSE
	if(category == CALL_REQUESTS && length(comm_requests[OUTGOING_REQUESTS][CALL_REQUESTS]))
		return FALSE
	if(!target_comm.receive_comm_request(source_address, category))
		return FALSE
	comm_requests[OUTGOING_REQUESTS][category] |= target_address
	refresh_icon_state()
	return TRUE

/datum/computer_file/program/communicator/proc/cancel_comm_request(target_address, category)
	if(!is_valid_request_category(category))
		return FALSE
	target_address = lowertext(target_address)
	comm_requests[OUTGOING_REQUESTS][category] -= target_address
	var/source_address = get_computer_address()
	var/datum/computer_file/program/communicator/target_comm = GLOB.active_communicator_apps[target_address]
	if(source_address && target_comm)
		target_comm.comm_requests[INCOMING_REQUESTS][category] -= source_address
		target_comm.refresh_icon_state()
	if(category == CALL_REQUESTS)
		leave_empty_call_tab()
		target_comm?.leave_empty_call_tab()
	refresh_icon_state()
	return TRUE

/// The peer may have gone offline while this device was ringing or dialing.
/datum/computer_file/program/communicator/proc/leave_empty_call_tab()
	if(current_tab == COMM_CALL_TAB && !active_call && !length(comm_requests[INCOMING_REQUESTS][CALL_REQUESTS]) && !length(comm_requests[OUTGOING_REQUESTS][CALL_REQUESTS]))
		current_tab = initial(current_tab)

/datum/computer_file/program/communicator/proc/receive_comm_request(source_address, category)
	PRIVATE_PROC(TRUE)
	if(!is_valid_request_category(category) || !GLOB.active_communicator_apps[source_address])
		return FALSE
	if(source_address in comm_requests[INCOMING_REQUESTS][category])
		return FALSE
	if(category == CALL_REQUESTS)
		if(active_call || length(comm_requests[INCOMING_REQUESTS][CALL_REQUESTS]) || (source_address in comm_requests[OUTGOING_REQUESTS][CALL_REQUESTS]))
			return FALSE

	comm_requests[INCOMING_REQUESTS][category] |= source_address
	var/datum/computer_file/program/communicator/caller_comm = GLOB.active_communicator_apps[source_address]
	var/obj/item/modular_computer/handheld/communicator/communicator_device = computer
	var/had_unread_notification = communicator_device?.unread_notification
	computer.get_notification("New [category] request!", 1, caller_comm?.get_user_name() || "\[UNKNOWN\]")
	// A ringing call is represented by the pending request itself. It must not become a
	// persistent unread alert after the caller cancels, while older text/contact alerts survive.
	if(category == CALL_REQUESTS && communicator_device)
		communicator_device.unread_notification = had_unread_notification
	refresh_icon_state()
	return TRUE

/// Returns whether this device legitimately knows a hidden address and may receive it in UI data.
/datum/computer_file/program/communicator/proc/knows_address(address)
	if((address in friends) || active_chats[address])
		return TRUE
	for(var/direction in comm_requests)
		for(var/category in comm_requests[direction])
			if(address in comm_requests[direction][category])
				return TRUE
	if(active_call)
		for(var/datum/computer_file/program/communicator/other_comm as anything in active_call.connected_comms)
			if(other_comm.get_computer_address() == address)
				return TRUE
	return FALSE

/// Select a retained conversation, including when the other device is offline.
/datum/computer_file/program/communicator/proc/select_chat(address)
	if(address && !active_chats[address])
		return FALSE
	selected_chat_address = address
	current_tab = COMM_MESSAGING_TAB
	return TRUE

/datum/computer_file/program/communicator/proc/get_or_create_chat(datum/computer_file/program/communicator/target_comm)
	RETURN_TYPE(/datum/comm_chat)
	if(!can_reach(target_comm))
		return
	var/target_address = target_comm.get_computer_address()
	var/our_address = get_computer_address()
	if(!target_address || !our_address)
		return
	var/datum/comm_chat/existing_chat = active_chats[target_address]
	if(existing_chat)
		return existing_chat
	existing_chat = target_comm.active_chats[our_address]
	if(existing_chat)
		if(existing_chat.attach_participant(src))
			return existing_chat
	return new /datum/comm_chat(src, target_comm)

/datum/computer_file/program/communicator/proc/send_text_message(target_address, message)
	target_address = lowertext(target_address)
	var/datum/computer_file/program/communicator/target_comm = GLOB.active_communicator_apps[target_address]
	if(!target_comm || target_comm == src)
		return FALSE
	message = sanitize(message, COMMUNICATOR_MAX_TEXT_LENGTH)
	if(!length(message))
		return FALSE
	var/datum/comm_chat/chat = get_or_create_chat(target_comm)
	if(!chat || !chat.send_message(message, src))
		return FALSE
	target_comm.computer.get_notification("New text message!", 1, get_user_name())
	target_comm.refresh_icon_state()
	return TRUE

/datum/computer_file/program/communicator/proc/get_video_targets()
	var/list/video_targets = list()
	if(!active_call || get_device_tier() < COMMUNICATOR_TIER_VIDEO)
		return video_targets
	for(var/datum/computer_file/program/communicator/other_comm as anything in active_call.connected_comms)
		if(other_comm != src && other_comm.get_device_tier() >= COMMUNICATOR_TIER_VIDEO)
			video_targets += other_comm
	return video_targets

/datum/computer_file/program/communicator/proc/get_video_target()
	RETURN_TYPE(/datum/computer_file/program/communicator)
	var/list/video_targets = get_video_targets()
	return length(video_targets) ? video_targets[1] : null

/datum/computer_file/program/communicator/proc/toggle_video_call(mob/user)
	if(video_call_on)
		stop_video_call()
		return TRUE
	if(isobserver(user) || !user?.client)
		return FALSE
	var/list/video_targets = get_video_targets()
	if(!length(video_targets))
		computer.output_error("No video-capable call participant is available.")
		return FALSE
	var/list/target_choices = list()
	for(var/datum/computer_file/program/communicator/available_target as anything in video_targets)
		var/target_label = "[html_decode(available_target.get_user_name())] ([available_target.get_computer_address()])"
		target_choices[target_label] = available_target
	var/selected_label = tgui_input_list(user, "Select the participant's video camera to watch.", "Video Camera", target_choices)
	var/datum/computer_file/program/communicator/target_comm = target_choices[selected_label]
	// The call may have changed while the camera picker was open.
	if(!target_comm || !(target_comm in get_video_targets()))
		return FALSE

	return request_feature(target_comm, VIDEO_REQUESTS, user)

/datum/computer_file/program/communicator/proc/begin_video_call(mob/user, datum/computer_file/program/communicator/target_comm)
	if(isobserver(user) || !user?.client || !(target_comm in get_video_targets()))
		return FALSE
	var/datum/tgui/ui = SStgui.get_open_ui(user, computer)
	if(!ui || ui.status != UI_INTERACTIVE)
		return FALSE
	release_video_feed()
	video_call_on = TRUE
	video_viewer = user
	video_target = target_comm
	video_feed = new
	if(!update_video_view())
		stop_video_call()
		return FALSE
	current_tab = COMM_CALL_TAB
	refresh_icon_state()
	// Mount this feed even when the other participant approved it between UI ticks.
	ui.send_update()
	return TRUE

/datum/computer_file/program/communicator/proc/stop_video_call()
	var/datum/tgui/ui = video_viewer?.client && computer ? SStgui.get_open_ui(video_viewer, computer) : null
	release_video_feed()
	video_call_on = FALSE
	video_viewer = null
	video_target = null
	refresh_icon_state()
	ui?.send_update()

/// Resolves the selected device's physical carrier, regardless of inventory nesting.
/datum/computer_file/program/communicator/proc/get_video_camera_target()
	RETURN_TYPE(/atom/movable)
	var/atom/movable/subject = get_atom_on_turf(video_target?.computer)
	return subject && isturf(subject.loc) ? subject : null

/datum/computer_file/program/communicator/proc/update_video_view(step_glide = 0)
	if(!video_viewer?.client || video_viewer.stat || video_viewer.blinded || !active_call || !(video_target in active_call.connected_comms))
		return FALSE
	var/datum/tgui/ui = SStgui.get_open_ui(video_viewer, computer)
	var/atom/movable/subject = get_video_camera_target()
	var/turf/origin = get_turf(subject)
	if(!origin)
		return FALSE
	if(!ui || ui.closing || ui.status != UI_INTERACTIVE)
		release_video_feed()
		return TRUE
	if(!video_feed)
		video_feed = new
	if(subject != video_subject)
		step_glide = 0
	bind_video_subject(subject)
	video_feed.refresh(ui, origin, step_glide)
	return TRUE

/// Detach movement and emote listeners when the window closes, without revoking approval.
/datum/computer_file/program/communicator/proc/release_video_feed()
	bind_video_subject(null)
	QDEL_NULL(video_feed)

/datum/computer_file/program/communicator/proc/bind_video_subject(atom/movable/subject)
	if(subject == video_subject)
		return
	if(video_subject)
		UnregisterSignal(video_subject, list(COMSIG_MOVABLE_MOVED, COMSIG_MOVABLE_UPDATE_GLIDE_SIZE, COMSIG_MOB_VISIBLE_EMOTE))
		video_feed?.clear_speech()
	video_subject = subject
	if(!subject)
		return
	RegisterSignal(subject, COMSIG_MOVABLE_MOVED, PROC_REF(on_video_subject_moved))
	if(ismob(subject))
		RegisterSignal(subject, COMSIG_MOVABLE_UPDATE_GLIDE_SIZE, PROC_REF(on_video_subject_glide))
		RegisterSignal(subject, COMSIG_MOB_VISIBLE_EMOTE, PROC_REF(on_video_emote))

/datum/computer_file/program/communicator/proc/on_video_subject_moved(atom/movable/subject, atom/old_loc, forced)
	SIGNAL_HANDLER
	if(!video_call_on || !video_feed || subject != video_subject)
		return
	var/step_glide = 0
	if(!forced && subject.animate_movement != NO_STEPS && !HAS_TRAIT(subject, TRAIT_NO_GLIDE))
		if(subject.moving_diagonally == FIRST_DIAG_STEP)
			return
		// client/Move recalculates glide after SelfMove, once both diagonal
		// components have resolved. Other movers already have their speed.
		if(ismob(subject))
			var/mob/walker = subject
			if(walker.client?.moving)
				return
		step_glide = subject.glide_size
	if(!update_video_view(step_glide))
		stop_video_call()

/datum/computer_file/program/communicator/proc/on_video_subject_glide(mob/subject, step_glide)
	SIGNAL_HANDLER
	if(!video_call_on || !video_feed || subject != video_subject || !subject.client?.moving || subject.moving_diagonally)
		return
	if(video_feed.camera_origin == get_turf(subject))
		return
	// set_glide_size sends the new value before assigning subject.glide_size.
	if(!update_video_view(step_glide))
		stop_video_call()

/// Route only the approved viewer's perceived speech to the mounted camera.
/datum/computer_file/program/communicator/proc/show_video_speech(datum/computer_file/program/communicator/sender, mob/speaker, mob/listener, rendered_text)
	if(!video_call_on || !video_feed || video_target != sender || video_viewer != listener || video_subject != speaker)
		return FALSE
	if(speaker != get_video_camera_target() || speaker.is_invisible_to(listener) || listener.is_blind())
		return FALSE
	var/datum/tgui/ui = SStgui.get_open_ui(listener, computer)
	if(ui?.status != UI_INTERACTIVE || ui.closing || !ui.window?.visible || !(video_feed.assigned_map in ui.open_byondui_elements))
		return FALSE
	INVOKE_ASYNC(video_feed, TYPE_PROC_REF(/atom/movable/screen/map_view/communicator, show_speech), listener.client, rendered_text, speaker.langchat_color)
	return TRUE

/datum/computer_file/program/communicator/proc/on_video_emote(mob/subject, bubble_text, list/ignored_mobs, chat_text, list/delivered_mobs)
	SIGNAL_HANDLER
	if(!video_call_on || !video_feed || !video_viewer?.client || video_viewer.stat || video_viewer.is_blind() || (video_viewer in ignored_mobs) || (video_viewer in delivered_mobs))
		return
	if(subject != get_video_camera_target() || subject.is_invisible_to(video_viewer) || !(video_target in active_call?.connected_comms))
		return
	var/datum/tgui/ui = SStgui.get_open_ui(video_viewer, computer)
	if(ui?.status == UI_INTERACTIVE && !ui.closing && ui.window?.visible && (video_feed.assigned_map in ui.open_byondui_elements))
		video_viewer.show_message("[icon2html(computer, video_viewer)] [chat_text]", VISIBLE_MESSAGE)

/datum/computer_file/program/communicator/proc/toggle_hologram(mob/user)
	if(!active_call || get_device_tier() < COMMUNICATOR_TIER_HOLOGRAPHIC)
		return FALSE
	if(hologram_on)
		clear_holograms()
		active_call.refresh_holograms()
		refresh_icon_state()
		return TRUE
	var/requested = FALSE
	for(var/datum/computer_file/program/communicator/other_comm as anything in active_call.connected_comms)
		if(other_comm != src && other_comm.get_device_tier() >= COMMUNICATOR_TIER_HOLOGRAPHIC)
			if(request_feature(other_comm, HOLOGRAM_REQUESTS, user))
				requested = TRUE
	if(!requested && !length(outgoing_feature_requests[HOLOGRAM_REQUESTS]))
		computer.output_error("No holographic call participant is available.")
	return requested

/// Revoke approvals and outstanding requests when projection stops or the call ends.
/datum/computer_file/program/communicator/proc/clear_holograms()
	hologram_on = FALSE
	approved_holograms.Cut()
	for(var/datum/computer_file/program/communicator/peer as anything in active_call?.connected_comms)
		peer.incoming_feature_requests[HOLOGRAM_REQUESTS] -= get_computer_address()
		peer.refresh_icon_state()
	outgoing_feature_requests[HOLOGRAM_REQUESTS].Cut()

/datum/computer_file/program/communicator/proc/refresh_icon_state(update_computer = TRUE)
	if(active_call)
		program_icon_state = video_call_on ? "video" : "active"
	else if(length(comm_requests[INCOMING_REQUESTS][CALL_REQUESTS]) || length(comm_requests[OUTGOING_REQUESTS][CALL_REQUESTS]) || length(incoming_feature_requests[VIDEO_REQUESTS]) || length(incoming_feature_requests[HOLOGRAM_REQUESTS]) || length(outgoing_feature_requests[VIDEO_REQUESTS]) || length(outgoing_feature_requests[HOLOGRAM_REQUESTS]))
		program_icon_state = "called"
	else
		var/obj/item/modular_computer/handheld/communicator/communicator = computer
		program_icon_state = communicator?.unread_notification ? "called" : "comm"
	if(update_computer)
		computer?.update_icon()
