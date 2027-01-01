/*
 *  Unit Tests for various recipes.
 *
 */

ABSTRACT_TYPE(/datum/unit_test/modular_computers)
	name = "MOD COMP: Template"
	groups = list("generic")

/datum/unit_test/modular_computers/modular_computer_app_presets_contain_programs_only_once
	name = "MOD COMP: Preset contain programs only once"

/datum/unit_test/modular_computers/modular_computer_app_presets_contain_programs_only_once/start_test()
	var/test_result = UNIT_TEST_PASSED

	var/obj/item/modular_computer/test_computer = new()

	for(var/preset_typepath in subtypesof(/datum/modular_computer_app_presets))
		TEST_DEBUG("Testing preset [preset_typepath]")

		//Instance the preset
		var/datum/modular_computer_app_presets/preset = new preset_typepath()

		//Get installed programs
		var/list/datum/computer_file/program/installed_programs = preset.return_install_programs(test_computer)

		//Second list to see if we're finding the same programs twice
		//A list of types
		var/list/programs_present = list()

		for(var/datum/computer_file/program/program in installed_programs)
			if(program.type in programs_present)
				test_result = TEST_FAIL("Found multiple instances of program [program.type] in preset [preset_typepath]!")
			else
				programs_present += program.type
				TEST_DEBUG("Found one instance of program [program.type] in preset [preset_typepath]")

	if(test_result == UNIT_TEST_PASSED)
		TEST_PASS("All programs in modular computer presets are only present once.")

	return test_result


/datum/unit_test/modular_computers/presets_contain_only_compatible_programs
	name = "MOD COMP: Presets contain only compatible programs"
	disabled = TRUE //There's 400+ fuckups and i'm not fixing all that shit myself
	why_disabled = "There's over 400 programs that cannot run where they are installed, a large effort is required to fix them all."

/datum/unit_test/modular_computers/presets_contain_only_compatible_programs/start_test()
	var/test_result = UNIT_TEST_PASSED

	for(var/modular_computer_typepath in subtypesof(/obj/item/modular_computer))
		//We don't care about abstracts
		if(is_abstract(modular_computer_typepath))
			continue

		var/obj/item/modular_computer/sample_modular_computer = new modular_computer_typepath()

		//No need for nulls
		if(isnull(sample_modular_computer._app_preset_type))
			TEST_DEBUG("[modular_computer_typepath] _app_preset_type is null and won't be tested")
			continue

		if(!ispath(sample_modular_computer._app_preset_type, /datum/modular_computer_app_presets))
			test_result = TEST_FAIL("Modular computer typepath '[modular_computer_typepath]' has an invalid _app_preset_type! - [sample_modular_computer._app_preset_type]")
			continue

		//Check that all the programs are supported by the hardwares that use those presets
		var/list/programs = sample_modular_computer.get_preset_programs(sample_modular_computer._app_preset_type)
		for(var/datum/computer_file/program/prog in programs)
			TEST_DEBUG("Will now test [prog.type] in preset [sample_modular_computer._app_preset_type] used by [modular_computer_typepath]")
			if(!prog.is_supported_by_hardware(sample_modular_computer.hardware_flag, FALSE))
				test_result = TEST_FAIL("Found program [prog.type] in preset [sample_modular_computer._app_preset_type] that is used by [modular_computer_typepath], \
										but is not supported by its hardware!")

	if(test_result == UNIT_TEST_PASSED)
		TEST_PASS("All modular computers supports all the programs referenced in their _app_preset_type.")

	return test_result


/// The generic test map has no overmap sector for the test devices.
/obj/structure/machinery/ntnet_relay/communicator_test
	use_power = POWER_USE_OFF

/obj/structure/machinery/ntnet_relay/communicator_test/powered(chan = -1, area/check_area = null)
	SHOULD_CALL_PARENT(FALSE)
	return TRUE

/obj/structure/machinery/ntnet_relay/communicator_test/is_valid_core_location()
	SHOULD_CALL_PARENT(FALSE)
	return TRUE

/obj/structure/machinery/ntnet_relay/communicator_test/get_covered_z_levels()
	SHOULD_CALL_PARENT(FALSE)
	return list(z)

/datum/unit_test/modular_computers/communicator_end_to_end
	name = "MOD COMP: Communicator calls, texts, tiers, and sealed software"
	groups = list("generic", "communicator")

/datum/unit_test/modular_computers/communicator_end_to_end/start_test()
	// Keep the camera target away from the map edge so all nine PiP cells have a
	// real source turf. Edge clipping is not part of this renderer test.
	var/turf/test_turf = locate(5, 5, 1)
	TEST_ASSERT_NOTNULL(test_turf, "Unable to locate a turf for communicator tests.")

	var/obj/structure/machinery/ntnet_relay/communicator_test/test_relay = new(test_turf)
	test_relay.power_change()
	TEST_ASSERT(test_relay.provides_core_service(), "The test relay was not operational.")
	TEST_ASSERT(GLOB.ntnet_global.get_signal_for_endpoint(test_turf, NTNET_COMMUNICATION), "The test relay did not cover the test turf.")
	var/datum/gear/computer/handheld/communicator/communicator_gear = GLOB.gear_datums["communicator"]
	TEST_ASSERT_NOTNULL(communicator_gear, "The communicator was missing from the loadout.")
	var/obj/item/modular_computer/handheld/communicator/first_device = communicator_gear.spawn_item(test_turf, list(), null)
	var/list/custom_loadout = list(
		"[/datum/gear_tweak/communicator_display_name]" = "  Research & <Science>  ",
		"[/datum/gear_tweak/communicator_visibility]" = "Unlisted",
	)
	var/obj/item/modular_computer/handheld/communicator/second_device = communicator_gear.spawn_item(test_turf, custom_loadout, null)
	var/obj/item/card/id/first_id = new(test_turf)
	var/obj/item/card/id/second_id = new(test_turf)
	first_id.registered_name = "Communicator Tester One"
	second_id.registered_name = "Communicator Tester Two"
	first_device.register_account(null, first_id, TRUE)
	second_device.register_account(null, second_id, TRUE)

	var/datum/computer_file/program/communicator/first_app = first_device.get_communicator_program()
	var/datum/computer_file/program/communicator/second_app = second_device.get_communicator_program()
	TEST_ASSERT_NOTNULL(first_app, "The first communicator did not install its application.")
	TEST_ASSERT_NOTNULL(second_app, "The second communicator did not install its application.")
	TEST_ASSERT(first_device.get_ntnet_status(NTNET_COMMUNICATION), "The test relay did not provide NTNet communication.")
	TEST_ASSERT(istype(first_device.hard_drive, /obj/item/computer_hardware/hard_drive/micro/communicator), "The communicator did not install its proprietary drive.")
	TEST_ASSERT_EQUAL(first_app.usage_flags, PROGRAM_COMMUNICATOR, "The communicator app must not run on general modular computers.")
	first_device.active_program = null
	first_app.program_state = PROGRAM_STATE_KILLED
	TEST_ASSERT(first_device.ensure_communicator_program(null), "A communicator stranded at the NTOS menu could not recover its application.")
	TEST_ASSERT_EQUAL(first_device.active_program, first_app, "Recovering a communicator did not restore its application as the active program.")
	var/list/header_data = first_device.get_header_data()
	TEST_ASSERT(!header_data["PC_showexitprogram"], "A communicator exposed the generic NTOS close and minimize controls.")
	TEST_ASSERT(!first_device.kill_program(), "A normal close action was allowed to terminate the communicator application.")
	TEST_ASSERT_EQUAL(first_device.active_program, first_app, "A normal close action stranded the communicator at the NTOS menu.")
	first_device.minimize_program(null)
	TEST_ASSERT_EQUAL(first_device.active_program, first_app, "A minimize action stranded the communicator at the NTOS menu.")
	TEST_ASSERT(validate_ntnet_address("fc00:call:home:z9z9"), "Alphanumeric communicator numbers were rejected.")
	TEST_ASSERT(!validate_ntnet_address("fc00:bad!:0000:0000"), "Punctuation was accepted in a communicator number.")

	var/datum/computer_file/program/manifest/incompatible_program = new(first_device)
	TEST_ASSERT(!first_device.hard_drive.store_file(incompatible_program), "The proprietary communicator drive accepted unrelated software.")
	qdel(incompatible_program)

	var/first_address = first_app.get_computer_address()
	var/second_address = second_app.get_computer_address()
	var/custom_address = "fc00:test:numb:0001"
	var/datum/gear_tweak/communicator_address/address_tweak = new()
	address_tweak.tweak_item(first_device, custom_address, null)
	qdel(address_tweak)
	first_address = first_app.get_computer_address()
	TEST_ASSERT_EQUAL(first_address, custom_address, "The loadout number customization did not update the communicator number.")
	TEST_ASSERT_EQUAL(GLOB.active_communicator_apps[first_address], first_app, "The first registered communicator was not in the active directory.")

	TEST_ASSERT_EQUAL(first_app.get_user_name(), first_id.registered_name, "An existing loadout did not default to the ID name.")
	TEST_ASSERT(first_app.visible_on_network, "An existing loadout did not default to listed.")
	TEST_ASSERT_EQUAL(second_app.get_user_name(), html_encode("Research & <Science>"), "The sanitized display name did not survive registration.")
	TEST_ASSERT_EQUAL(second_device.name, initial(second_device.name), "The display name renamed the physical communicator.")
	TEST_ASSERT(!second_app.visible_on_network, "Registration exposed an unlisted communicator.")
	var/list/private_directory_data = first_app.ui_data(null)["allUsers"]
	var/private_address_was_leaked = FALSE
	for(var/list/user_data as anything in private_directory_data)
		if(user_data["address"] == second_address)
			private_address_was_leaked = TRUE
	TEST_ASSERT(!private_address_was_leaked, "A hidden communicator number leaked into an unrelated public directory response.")
	first_app.friends[second_address] = second_app.get_user_name()
	private_directory_data = first_app.ui_data(null)["allUsers"]
	var/known_private_address_found = FALSE
	for(var/list/user_data as anything in private_directory_data)
		if(user_data["address"] == second_address)
			known_private_address_found = TRUE
	TEST_ASSERT(known_private_address_found, "A saved hidden communicator could not be resolved by number.")
	second_app.set_display_name("__reset")
	TEST_ASSERT_EQUAL(second_app.get_user_name(), second_id.registered_name, "Resetting the display name did not restore the ID name.")
	second_app.visible_on_network = TRUE

	var/mob/living/carbon/human/call_holder = new(test_turf)
	TEST_ASSERT(call_holder.put_in_hands(first_device), "The caller could not hold the communicator.")
	TEST_ASSERT(first_app.request_voice_call(second_app, second_address), "The first communicator could not place a call.")
	TEST_ASSERT_NULL(first_app.call_indicator, "The caller showed a connected call while still dialing.")
	TEST_ASSERT(first_address in second_app.comm_requests[INCOMING_REQUESTS][CALL_REQUESTS], "The receiver did not get an incoming call request.")
	TEST_ASSERT_EQUAL(second_app.program_icon_state, "called", "The receiver did not show its alert icon while ringing.")
	TEST_ASSERT(!second_device.unread_notification, "An incoming call incorrectly created a persistent unread notification.")
	first_app.cancel_voice_call(second_app, second_address)
	TEST_ASSERT(!(first_address in second_app.comm_requests[INCOMING_REQUESTS][CALL_REQUESTS]), "Cancelling an outgoing call left a request on the receiver.")
	TEST_ASSERT_EQUAL(second_app.program_icon_state, "comm", "Cancelling an outgoing call left the receiver's alert icon active.")
	TEST_ASSERT(first_app.request_voice_call(second_app, second_address), "The first communicator could not place a second call after cancelling.")
	TEST_ASSERT(second_app.accept_call(first_app), "The receiver could not accept the call.")
	TEST_ASSERT_NOTNULL(first_app.active_call, "The caller was not connected after call acceptance.")
	TEST_ASSERT_EQUAL(first_app.active_call, second_app.active_call, "The two communicators joined different call datums.")
	TEST_ASSERT_EQUAL(length(first_app.active_call.connected_comms), 2, "The call did not contain both communicators.")
	TEST_ASSERT_EQUAL(first_app.call_indicator?.master, call_holder, "The connected caller did not show the call indicator.")
	TEST_ASSERT_NULL(second_app.call_indicator, "A communicator on the ground showed a call indicator.")
	call_holder.drop_from_inventory(first_device, test_turf)
	TEST_ASSERT_NULL(first_app.call_indicator, "Dropping the communicator left the caller marked as on a call.")
	TEST_ASSERT(call_holder.put_in_hands(second_device), "The receiver could not pick up the connected communicator.")
	TEST_ASSERT_EQUAL(second_app.call_indicator?.master, call_holder, "Picking up a connected device did not mark its holder.")

	first_app.end_call("Unit test ended the call.")
	TEST_ASSERT_NULL(first_app.active_call, "The caller remained in an ended call.")
	TEST_ASSERT_NULL(second_app.active_call, "The receiver remained in an ended call.")
	TEST_ASSERT_NULL(second_app.call_indicator, "The receiver kept the indicator after the caller hung up.")
	call_holder.drop_from_inventory(second_device, test_turf)
	qdel(call_holder)

	var/message_text = "Hello <friend> &amp; \"test\""
	TEST_ASSERT(first_app.send_text_message(second_address, message_text), "The communicator failed to send a text message.")
	var/datum/comm_chat/first_chat = first_app.active_chats[second_address]
	var/datum/comm_chat/second_chat = second_app.active_chats[first_address]
	TEST_ASSERT_NOTNULL(first_chat, "The sender did not retain its conversation.")
	TEST_ASSERT_EQUAL(first_chat, second_chat, "Texting did not create one conversation shared by both devices.")
	TEST_ASSERT_EQUAL(length(first_chat.messages), 1, "The shared conversation did not contain the sent message.")
	var/datum/comm_text_message/sent_message = first_chat.messages[1]
	TEST_ASSERT_EQUAL(sent_message.sender_address, first_address, "The text message recorded the wrong sender.")
	TEST_ASSERT(first_app.select_chat(second_address), "The sender could not select its retained conversation.")
	TEST_ASSERT(!first_app.select_chat("unknown"), "The sender could select a nonexistent conversation.")
	first_device.ui_close(null)
	var/alist/reopened_data = first_app.ui_data(null)
	TEST_ASSERT_EQUAL(reopened_data["selectedChatAddress"], second_address, "Closing the communicator lost the selected conversation.")
	var/list/reopened_chats = reopened_data["activeChats"]
	var/alist/reopened_chat = reopened_chats[1]
	var/list/reopened_messages = reopened_chat["messages"]
	var/alist/reopened_message = reopened_messages[1]
	TEST_ASSERT_EQUAL(reopened_message["content"], message_text, "The message was not passed to TGUI as literal text.")
	first_app.select_chat(null)
	TEST_ASSERT_NULL(first_app.selected_chat_address, "Returning to the conversation list retained a selected chat.")
	first_app.select_chat(second_address)
	first_app.clean_variables(clear_chats = TRUE)
	TEST_ASSERT_NULL(first_app.selected_chat_address, "Clearing history retained a selected chat.")
	TEST_ASSERT(!length(first_app.active_chats), "Clearing one communicator did not remove its local conversation history.")
	TEST_ASSERT_EQUAL(second_app.active_chats[first_address], first_chat, "Clearing one communicator erased the other participant's conversation history.")
	TEST_ASSERT_EQUAL(first_app.get_or_create_chat(second_app), first_chat, "A communicator could not reattach to history retained by the other endpoint.")
	TEST_ASSERT_EQUAL(length(first_chat.messages), 1, "Reattaching to a retained conversation erased its messages.")

	TEST_ASSERT(first_app.request_voice_call(second_app, second_address) && second_app.accept_call(first_app), "Could not connect the outage test call.")
	first_app.select_chat(second_address)
	first_device.network_card.disable()
	TEST_ASSERT(!first_app.send_text_message(second_address, "No signal"), "A stale window sent a text before the next device tick.")
	first_device.process()
	TEST_ASSERT_EQUAL(first_device.active_program, first_app, "Losing NTNet sent the communicator back to the NTOS menu.")
	TEST_ASSERT(!first_app.active_call && !second_app.active_call, "A call survived loss of NTNet communication.")
	TEST_ASSERT_NULL(GLOB.active_communicator_apps[first_address], "An offline communicator remained in the directory.")
	var/alist/offline_data = first_app.ui_data(null)
	TEST_ASSERT(offline_data["offline"] && !length(offline_data["allUsers"]), "An offline device still showed the live directory.")
	TEST_ASSERT_EQUAL(offline_data["currentTab"], COMM_MESSAGING_TAB, "The outage changed the selected tab.")
	TEST_ASSERT_EQUAL(offline_data["selectedChatAddress"], second_address, "The outage closed the selected chat.")
	TEST_ASSERT(length(offline_data["activeChats"]) && length(offline_data["friendsList"]["missing"]), "The outage hid saved messages or contacts.")
	TEST_ASSERT(!first_app.request_voice_call(second_app, second_address), "An offline device could place a call.")
	TEST_ASSERT(!second_app.request_voice_call(first_app, first_address), "An offline device could receive a call.")
	TEST_ASSERT(!first_app.send_text_message(second_address, "Offline"), "An offline sender could send a text.")
	TEST_ASSERT(!second_app.send_text_message(first_address, "Offline"), "An offline receiver could receive a text.")
	TEST_ASSERT_EQUAL(length(first_chat.messages), 1, "An undelivered text was recorded.")
	first_device.update_icon()
	first_device.process()
	TEST_ASSERT_EQUAL(first_device.active_program, first_app, "The communicator closed during a prolonged outage.")
	first_device.network_card.enable()
	first_device.process()
	TEST_ASSERT(!first_app.ui_data(null)["offline"], "The communicator still reported an outage after recovery.")
	TEST_ASSERT_EQUAL(first_app.selected_chat_address, second_address, "Reconnecting closed the selected chat.")
	TEST_ASSERT_EQUAL(first_device.active_program, first_app, "The communicator did not reconnect without an open window.")
	TEST_ASSERT_EQUAL(GLOB.active_communicator_apps[first_address], first_app, "The reconnected communicator was missing from the directory.")
	TEST_ASSERT_EQUAL(first_app.active_chats[second_address], first_chat, "Reconnecting lost the conversation history.")
	TEST_ASSERT(first_app.send_text_message(second_address, "Back online."), "The reconnected communicator could not send a message.")
	TEST_ASSERT(second_app.request_voice_call(first_app, first_address), "The reconnected communicator could not receive a call.")
	first_device.network_card.disable()
	first_device.process()
	TEST_ASSERT(!length(first_app.comm_requests[INCOMING_REQUESTS][CALL_REQUESTS]) && !length(second_app.comm_requests[OUTGOING_REQUESTS][CALL_REQUESTS]), "The outage left a call ringing.")
	TEST_ASSERT(second_app.current_tab != COMM_CALL_TAB, "The caller was stranded on an empty call screen.")
	first_device.shutdown_computer(FALSE)
	first_device.enable_computer(null)
	TEST_ASSERT_EQUAL(first_device.active_program, first_app, "A communicator could not start offline.")
	TEST_ASSERT_NULL(GLOB.active_communicator_apps[first_address], "Booting offline advertised a disconnected communicator.")
	first_device.shutdown_computer(FALSE)
	first_device.network_card.enable()
	first_device.process()
	TEST_ASSERT_NULL(first_device.active_program, "A powered-off communicator restarted itself.")
	TEST_ASSERT_NULL(GLOB.active_communicator_apps[first_address], "A powered-off communicator returned to the directory.")

	var/obj/item/modular_computer/handheld/communicator/video/video_device = new(test_turf)
	var/obj/item/modular_computer/handheld/communicator/holographic/holographic_device = new(test_turf)
	var/obj/item/modular_computer/handheld/communicator/holographic/holographic_peer = new(test_turf)
	var/obj/item/modular_computer/handheld/communicator/holographic/holographic_third = new(test_turf)
	var/obj/item/communicator_landline/landline = new(test_turf)
	var/obj/item/modular_computer/handheld/communicator/landline/landline_handpiece = landline.handpiece
	var/turf/distant_video_turf = locate(test_turf.x + 10, test_turf.y, test_turf.z)
	TEST_ASSERT_NOTNULL(distant_video_turf, "The communicator test could not locate a distant turf for its remote ground camera.")
	landline.forceMove(distant_video_turf)
	TEST_ASSERT_NOTNULL(landline_handpiece, "The department landline did not create a tethered handpiece.")
	TEST_ASSERT_EQUAL(landline_handpiece.loc, landline, "The department landline did not start with its handpiece on the hook.")
	TEST_ASSERT_EQUAL(landline.icon_state, "communicator_landline", "The department landline did not use its on-hook sprite.")
	var/mob/living/carbon/human/landline_user = new(distant_video_turf)
	TEST_ASSERT(landline.take_handpiece(landline_user), "The department landline could not hand its receiver to a user.")
	TEST_ASSERT_EQUAL(landline_handpiece.loc, landline_user, "Taking the department landline receiver did not put it in the user's hand.")
	TEST_ASSERT_NOTNULL(landline_handpiece.cord, "Taking the department landline receiver did not create its tether line.")
	TEST_ASSERT_EQUAL(landline.icon_state, "communicator_landline_raised", "The department landline did not use its off-hook sprite.")
	landline.return_handpiece(landline_handpiece)
	TEST_ASSERT_EQUAL(landline_handpiece.loc, landline, "Returning the department landline receiver did not place it back on the hook.")
	TEST_ASSERT(landline.take_handpiece(landline_user), "The department landline could not be picked up for its tether-range test.")
	landline_user.forceMove(test_turf)
	landline_handpiece.check_tether_range()
	TEST_ASSERT_EQUAL(landline_handpiece.loc, landline, "The department landline receiver did not return after its holder moved beyond two tiles.")
	var/obj/item/card/id/video_id = new(test_turf)
	var/obj/item/card/id/holographic_id = new(test_turf)
	var/obj/item/card/id/holographic_peer_id = new(test_turf)
	var/obj/item/card/id/holographic_third_id = new(test_turf)
	video_id.registered_name = "Video Communicator Tester"
	holographic_id.registered_name = "Holographic Communicator Tester"
	holographic_peer_id.registered_name = "Holographic Peer Tester"
	holographic_third_id.registered_name = "Holographic Third Tester"
	video_device.register_account(null, video_id, TRUE)
	TEST_ASSERT_EQUAL(video_device.name, initial(video_device.name), "Registering an ID card should not rename a communicator.")
	video_device.unregister_account(TRUE)
	TEST_ASSERT_EQUAL(video_device.name, initial(video_device.name), "Unregistering an ID card should not rename a communicator.")
	video_device.register_account(null, video_id, TRUE)
	holographic_device.register_account(null, holographic_id, TRUE)
	holographic_peer.register_account(null, holographic_peer_id, TRUE)
	holographic_third.register_account(null, holographic_third_id, TRUE)
	var/datum/computer_file/program/communicator/video_app = video_device.get_communicator_program()
	var/datum/computer_file/program/communicator/landline_app = landline_handpiece.get_communicator_program()
	var/datum/computer_file/program/communicator/holographic_app = holographic_device.get_communicator_program()
	var/datum/computer_file/program/communicator/holographic_peer_app = holographic_peer.get_communicator_program()
	var/datum/computer_file/program/communicator/holographic_third_app = holographic_third.get_communicator_program()
	var/mob/living/carbon/human/video_camera_carrier = new(test_turf)
	var/obj/item/storage/backpack/video_camera_bag = new(video_camera_carrier)
	var/obj/item/storage/box/video_camera_box = new(video_camera_bag)
	holographic_device.forceMove(video_camera_box)
	TEST_ASSERT_EQUAL(holographic_app.get_projection_subject(), video_camera_carrier, "A communicator nested two inventory levels deep did not resolve its carrying mob.")
	TEST_ASSERT_EQUAL(video_device.communicator_tier, COMMUNICATOR_TIER_VIDEO, "The video communicator has the wrong feature tier.")
	TEST_ASSERT_EQUAL(holographic_device.communicator_tier, COMMUNICATOR_TIER_HOLOGRAPHIC, "The holographic communicator has the wrong feature tier.")
	TEST_ASSERT_EQUAL(landline_handpiece.communicator_tier, COMMUNICATOR_TIER_BASIC, "The department landline should only support calls and messaging.")
	TEST_ASSERT_NOTNULL(landline_handpiece.registered_id, "The department landline did not register its directory identity.")
	TEST_ASSERT(!landline_handpiece.battery_module && istype(landline_handpiece.tesla_link, /obj/item/computer_hardware/tesla_link), "The department landline is not APC-powered.")
	TEST_ASSERT(video_app.request_voice_call(landline_app, landline_app.get_computer_address()), "A video communicator could not call a department landline.")
	TEST_ASSERT(landline_app.accept_call(video_app), "The department landline could not accept a video-tier call.")
	TEST_ASSERT_NULL(video_app.get_video_target(), "A basic-tier call participant was exposed as a video target.")
	TEST_ASSERT(video_app.active_call.add_device(holographic_app), "A second video-capable participant could not join the camera picker test call.")
	var/list/available_video_targets = video_app.get_video_targets()
	TEST_ASSERT_EQUAL(length(available_video_targets), 1, "The video camera picker exposed the wrong number of compatible call participants.")
	TEST_ASSERT(!(landline_app in available_video_targets), "The video camera picker exposed a basic-tier call participant.")
	TEST_ASSERT(holographic_app in available_video_targets, "The video camera picker did not expose an additional connected participant.")
	video_app.video_target = holographic_app
	TEST_ASSERT_EQUAL(video_app.get_video_camera_target(), video_camera_carrier, "The remote video eye did not resolve a communicator nested inside its carrier's inventory.")
	TEST_ASSERT(video_app.request_feature(holographic_app, VIDEO_REQUESTS, video_camera_carrier), "The video request could not be sent.")
	TEST_ASSERT(video_app.active_call.remove_device(holographic_app), "The additional camera picker test participant could not leave the call.")
	TEST_ASSERT(!length(video_app.outgoing_feature_requests[VIDEO_REQUESTS]), "A departing participant left a pending video request.")
	TEST_ASSERT(!length(holographic_app.incoming_feature_requests[VIDEO_REQUESTS]), "Leaving the call retained a video approval prompt.")
	TEST_ASSERT_NULL(video_app.pending_video_viewer, "A departed video target retained the requesting viewer.")
	video_app.video_target = landline_app
	TEST_ASSERT_EQUAL(video_app.get_video_camera_target(), landline, "The video view did not resolve a distant communicator resting directly on the ground.")
	video_app.video_call_on = TRUE
	video_app.video_viewer = video_camera_carrier
	video_app.video_feed = new
	var/atom/movable/video_subject = video_app.get_video_camera_target()
	TEST_ASSERT_EQUAL(video_subject, landline, "The remote video feed did not resolve the topmost atom containing the target communicator.")
	video_app.bind_video_subject(video_subject)
	TEST_ASSERT_NOTNULL(video_app.video_feed.assigned_map, "The video feed did not allocate a native map control.")
	TEST_ASSERT_NULL(video_app.video_feed.icon, "The video feed drew a HUD sprite over its southwest tile.")
	var/turf/video_step = get_step(test_turf, EAST)
	var/atom/movable/screen/map_view/communicator/test_feed = video_app.video_feed
	var/obj/item/wrench/lower_tool = new(video_step)
	var/obj/item/screwdriver/upper_tool = new(video_step)
	test_feed.update_scene(test_turf)
	var/image/tool_overlay
	for(var/image/item_overlay as anything in test_feed.scene.overlays)
		if(item_overlay.icon_state == upper_tool.icon_state)
			tool_overlay = item_overlay
	TEST_ASSERT_NOTNULL(tool_overlay, "The video feed did not restore the top item on a stacked tile.")
	TEST_ASSERT(tool_overlay.layer > lower_tool.layer && tool_overlay.layer < ABOVE_OBJ_LAYER, "The video stack escaped its item layer.")
	TEST_ASSERT_EQUAL(upper_tool.layer, OBJ_LAYER, "The camera changed the real tool's layer.")
	TEST_ASSERT_EQUAL(tool_overlay.pixel_x, 2 * ICON_SIZE_X + upper_tool.pixel_x, "The stacked tool was not aligned with the east tile.")
	var/list/initial_tiles = test_feed.scene.vis_contents.Copy()
	test_feed.update_scene(video_step, 8)
	TEST_ASSERT(tool_overlay in test_feed.scene.overlays, "The stack shifted relative to the trailing column during the pan.")
	TEST_ASSERT(test_feed.glide_timer, "A step did not start a camera glide.")
	TEST_ASSERT_EQUAL(test_feed.screen_loc, "[test_feed.assigned_map]:1:0,1:0", "The camera moved the viewport instead of its scene.")
	var/matrix/pan = test_feed.scene.transform
	TEST_ASSERT_EQUAL(pan.c, -ICON_SIZE_X, "The trailing column was not offset by one tile.")
	TEST_ASSERT_EQUAL(test_feed.scene.pixel_x, 0, "The eastward pan applied a second horizontal offset.")
	TEST_ASSERT(!length(initial_tiles - test_feed.scene.vis_contents), "The camera dropped the trailing edge mid-glide.")
	test_feed.update_scene(video_step)
	TEST_ASSERT(!length(initial_tiles - test_feed.scene.vis_contents), "A regular refresh interrupted the camera glide.")
	deltimer(test_feed.glide_timer)
	test_feed.finish_glide()
	pan = test_feed.scene.transform
	TEST_ASSERT_EQUAL(pan.c, 0, "Removing the trailing column left the camera off-center.")
	upper_tool.forceMove(video_camera_bag)
	test_feed.update_scene(video_step)
	for(var/image/item_overlay as anything in test_feed.scene.overlays)
		TEST_ASSERT(item_overlay.icon_state != upper_tool.icon_state, "Picking up the top item left its sprite on a stationary feed.")
	qdel(upper_tool)
	qdel(lower_tool)
	test_feed.update_scene(test_turf)
	test_feed.update_scene(get_step(test_turf, NORTH), 8)
	pan = test_feed.scene.transform
	TEST_ASSERT_EQUAL(pan.f, -ICON_SIZE_Y, "The trailing row was not offset by one tile.")
	TEST_ASSERT_EQUAL(test_feed.scene.pixel_y, 0, "The northward pan applied a second vertical offset.")
	deltimer(test_feed.glide_timer)
	test_feed.finish_glide()
	pan = test_feed.scene.transform
	TEST_ASSERT_EQUAL(pan.f, 0, "Removing the trailing row left the camera off-center.")
	test_feed.update_scene(test_turf)
	test_feed.update_scene(video_step, 7)
	TEST_ASSERT(timeleft(test_feed.glide_timer) >= (ICON_SIZE_ALL / 7 + 1) * world.tick_lag, "The camera removed the trailing edge before the client settled.")
	var/old_cleanup = test_feed.glide_timer
	test_feed.update_scene(get_step(video_step, EAST), 7)
	TEST_ASSERT(test_feed.glide_timer != old_cleanup, "The next step did not replace the pending camera cleanup.")
	TEST_ASSERT(video_step in test_feed.scene.vis_contents, "The camera lost the previous position during continuous movement.")
	test_feed.update_scene(distant_video_turf)
	TEST_ASSERT_NULL(test_feed.glide_timer, "A teleport did not cancel the camera glide.")
	TEST_ASSERT(!length(initial_tiles & test_feed.scene.vis_contents), "A teleport retained the old camera scene.")
	TEST_ASSERT_EQUAL(video_app.check_eye(video_camera_carrier), -1, "The communicator should not take control of the viewer's eye.")
	video_device.ui_close(video_camera_carrier)
	TEST_ASSERT(video_app.video_call_on && video_app.video_target == landline_app && video_app.video_viewer == video_camera_carrier, "Closing the communicator UI discarded the approved video session.")
	TEST_ASSERT_NULL(video_app.video_feed, "Closing the communicator UI did not release the map feed.")
	TEST_ASSERT_NULL(video_app.video_subject, "Closing the communicator UI did not detach the camera subject.")
	video_app.end_call("Unit test ended the video call.")
	TEST_ASSERT(!video_app.video_call_on && !video_app.video_target && !video_app.video_viewer, "Ending the call did not clear the approved video session.")

	TEST_ASSERT(holographic_app.request_voice_call(holographic_peer_app, holographic_peer_app.get_computer_address()), "A holographic communicator could not call its peer.")
	TEST_ASSERT(holographic_peer_app.accept_call(holographic_app), "A holographic communicator could not accept its peer's call.")
	var/mob/living/carbon/human/hologram_caller = new(test_turf)
	holographic_device.forceMove(hologram_caller)
	var/datum/comm_call/projection_call = holographic_app.active_call
	TEST_ASSERT_EQUAL(projection_call.get_speech_source(holographic_peer_app, holographic_app, hologram_caller), holographic_peer, "Ordinary calls should display speech at the receiving communicator.")
	hologram_caller.set_dir(NORTH)
	var/turf/hologram_north_turf = get_step(test_turf, NORTH)
	TEST_ASSERT_NOTNULL(hologram_north_turf, "The hologram test could not locate the tile in front of its caller.")
	TEST_ASSERT(holographic_app.toggle_hologram(), "The holographic projection request could not be sent.")
	TEST_ASSERT(holographic_peer_app.respond_feature_request(holographic_app, HOLOGRAM_REQUESTS, TRUE), "The holographic projection request could not be approved.")
	TEST_ASSERT_EQUAL(length(holographic_app.active_call.holograms), 1, "A two-person call did not initially create one remote projection.")
	TEST_ASSERT(holographic_app.request_voice_call(holographic_third_app, holographic_third_app.get_computer_address()), "A holographic communicator could not add a third participant.")
	TEST_ASSERT(holographic_third_app.accept_call(holographic_app), "A third holographic communicator could not join the existing call.")
	TEST_ASSERT_EQUAL(length(holographic_app.active_call.holograms), 1, "A new participant was projected without approval.")
	TEST_ASSERT_EQUAL(projection_call.get_speech_source(holographic_app, holographic_third_app, video_camera_carrier), holographic_device, "An unapproved participant's speech should stay on the receiving communicator.")
	TEST_ASSERT(holographic_third_app.respond_feature_request(holographic_app, HOLOGRAM_REQUESTS, TRUE), "The new participant could not approve projection.")
	TEST_ASSERT_EQUAL(length(holographic_app.active_call.holograms), 2, "Joining an active holographic call did not rebuild one projection per remote participant.")
	var/obj/effect/overlay/hologram/communicator/test_hologram = holographic_app.active_call.holograms[1]
	var/obj/effect/overlay/hologram/communicator/second_test_hologram = holographic_app.active_call.holograms[2]
	TEST_ASSERT_NOTNULL(test_hologram.projection_cone, "The receiver hologram did not create a projection cone.")
	TEST_ASSERT_EQUAL(test_hologram.projection_cone.dir, NORTH, "The projection cone did not point from the caller toward the hologram.")
	TEST_ASSERT_EQUAL(get_turf(test_hologram), get_turf(hologram_caller), "The receiver's hologram did not share its caller's movement anchor.")
	TEST_ASSERT_EQUAL(get_turf(second_test_hologram), get_turf(hologram_caller), "Multiple receiver holograms did not share the caller's movement anchor.")
	TEST_ASSERT_EQUAL(test_hologram.pixel_y, ICON_SIZE_Y, "The receiver's hologram was not rendered one tile in front of its north-facing caller.")
	TEST_ASSERT(test_hologram.pixel_x < second_test_hologram.pixel_x, "Multiple receiver holograms were not offset side by side.")
	TEST_ASSERT_EQUAL(test_hologram.slot_count, 2, "The first receiver hologram was assigned the wrong group size.")
	TEST_ASSERT_EQUAL(second_test_hologram.slot_count, 2, "The second receiver hologram was assigned the wrong group size.")
	TEST_ASSERT_EQUAL(test_hologram.alpha, 100, "The receiver hologram did not apply transparency after flattening its appearance.")
	TEST_ASSERT_EQUAL(test_hologram.color, rgb(125, 180, 225), "The receiver hologram did not apply the standard blue hologram tint.")
	TEST_ASSERT(!length(test_hologram.overlays), "The receiver hologram retained separate visual layers instead of flattening them.")
	TEST_ASSERT_EQUAL(test_hologram.dir, SOUTH, "The receiver's hologram did not face the caller.")
	TEST_ASSERT_EQUAL(test_hologram.name, "hologram of [holographic_peer_app.get_user_name()]", "The projection did not represent the receiving participant.")
	var/initial_projection_x = test_hologram.pixel_x
	hologram_caller.shift_pixels(EAST)
	TEST_ASSERT(test_hologram.pixel_x > initial_projection_x, "The projection did not follow its caller's pixel shift.")
	hologram_caller.reset_pixel_shift()
	TEST_ASSERT_EQUAL(test_hologram.pixel_x, initial_projection_x, "The projection did not reset with its caller.")
	holographic_peer.forceMove(video_camera_carrier)
	test_hologram.update_projection()
	TEST_ASSERT_EQUAL(projection_call.get_speech_source(holographic_app, holographic_peer_app, video_camera_carrier), test_hologram, "Speech did not follow the correct participant's hologram.")
	TEST_ASSERT_EQUAL(projection_call.get_speech_source(holographic_app, holographic_peer_app, landline_user), holographic_device, "A bystander's voice was attributed to the projected caller.")
	var/initial_projection_y = test_hologram.pixel_y
	video_camera_carrier.shift_pixels(NORTH)
	TEST_ASSERT(test_hologram.pixel_y > initial_projection_y, "The projection did not mirror the remote subject's pixel shift.")
	video_camera_carrier.reset_pixel_shift()
	TEST_ASSERT_EQUAL(test_hologram.pixel_y, initial_projection_y, "The projection did not reset with the remote subject.")
	hologram_caller.set_dir(EAST)
	TEST_ASSERT_EQUAL(get_turf(test_hologram), get_turf(hologram_caller), "Turning moved the receiver's hologram away from its caller's movement anchor.")
	TEST_ASSERT(test_hologram.pixel_x > 0, "The receiver's hologram was not rendered in front of its east-facing caller.")
	TEST_ASSERT_EQUAL(test_hologram.dir, WEST, "The receiver's hologram did not keep facing the caller after an update.")
	TEST_ASSERT_EQUAL(test_hologram.glide_size, 0, "A caller direction change tried to glide the hologram around the caller instead of repositioning it first.")
	hologram_caller.glide_size = 13
	hologram_caller.forceMove(hologram_north_turf)
	TEST_ASSERT_EQUAL(get_turf(test_hologram), hologram_north_turf, "The receiver's hologram did not move across the same turfs as its caller.")
	TEST_ASSERT_EQUAL(test_hologram.glide_size, hologram_caller.glide_size, "The receiver's hologram did not inherit its caller's movement glide.")
	var/turf/pre_turn_caller_turf = get_turf(hologram_caller)
	hologram_caller.set_dir(NORTH)
	var/turf/east_destination = get_step(pre_turn_caller_turf, EAST)
	SEND_SIGNAL(hologram_caller, COMSIG_MOVABLE_PRE_MOVE_DIRECTION, east_destination, EAST, TRUE)
	TEST_ASSERT_EQUAL(get_turf(test_hologram), pre_turn_caller_turf, "Preparing a direction-changing move detached the hologram from its caller's movement anchor.")
	TEST_ASSERT(test_hologram.pixel_x > 0, "A direction-changing move did not render the hologram in its new direction before turning its caller.")
	TEST_ASSERT_EQUAL(test_hologram.glide_size, 0, "The hologram tried to glide while preparing for its caller's direction change.")
	TEST_ASSERT(hologram_caller.Move(east_destination, EAST), "The hologram caller could not perform the direction-changing regression-test move.")
	TEST_ASSERT_EQUAL(get_turf(test_hologram), east_destination, "A direction-changing move did not glide the hologram across the same destination turf as its caller.")
	TEST_ASSERT_EQUAL(test_hologram.glide_size, hologram_caller.glide_size, "A direction-changing move did not glide the hologram with its caller.")
	holographic_app.end_call("Unit test ended the holographic call.")
	TEST_ASSERT(!length(holographic_app.approved_holograms), "Ending the call retained hologram approvals.")

	qdel(first_device)
	qdel(second_device)
	qdel(video_device)
	qdel(holographic_device)
	qdel(holographic_peer)
	qdel(holographic_third)
	qdel(landline)
	qdel(first_id)
	qdel(second_id)
	qdel(video_id)
	qdel(holographic_id)
	qdel(holographic_peer_id)
	qdel(holographic_third_id)
	qdel(video_camera_box)
	qdel(video_camera_bag)
	qdel(video_camera_carrier)
	qdel(landline_user)
	qdel(hologram_caller)
	qdel(test_relay)
	return TEST_PASS("Communicator calls, shared texting, software restrictions, and bonus tiers work end-to-end.")

/datum/unit_test/modular_computers/departmental_ringers
	name = "MOD COMP: Job ringer registry survives rotation and deletion"
	groups = list("generic", "departmental ringers")

/datum/unit_test/modular_computers/departmental_ringers/start_test()
	. = UNIT_TEST_PASSED
	var/obj/structure/machinery/ringer/north/medical/medical = new(locate(1, 1, 1))
	var/obj/structure/machinery/ringer/south/pharmacy/pharmacy = new(locate(1, 1, 1))
	var/obj/item/modular_computer/medical_pda = new()
	var/obj/item/modular_computer/pharmacy_pda = new()
	var/obj/item/modular_computer/unrelated_pda = new()
	var/datum/weakref/medical_ref = WEAKREF(medical)
	if(!(medical_ref in GLOB.ringers_by_job[/datum/job/doctor]))
		. = TEST_FAIL("Medical ringer did not register a weak reference for its jobs.")

	medical.set_dir(WEST)
	medical_pda.connect_departmental_ringers(/datum/job/doctor)
	medical_pda.connect_departmental_ringers(/datum/job/doctor)
	pharmacy_pda.connect_departmental_ringers(/datum/job/pharmacist)
	unrelated_pda.connect_departmental_ringers(/datum/job/scientist)
	if(length(medical.rings_pdas) != 1 || !(medical_pda in medical.rings_pdas))
		. = TEST_FAIL("A rotated medical ringer did not link its job type exactly once.")
	if(length(pharmacy.rings_pdas) != 1 || !(pharmacy_pda in pharmacy.rings_pdas))
		. = TEST_FAIL("The pharmacist job type was not linked exclusively to the pharmacy ringer.")

	qdel(medical_pda)
	if(length(medical.rings_pdas))
		. = TEST_FAIL("Deleting an automatically linked PDA did not unlink it.")
	qdel(medical)
	if(medical_ref.resolve() || (medical_ref in GLOB.ringers_by_job[/datum/job/doctor]))
		. = TEST_FAIL("Deleting a ringer left its reference in the job registry.")

	// A stale entry must also be safe if it survives until the next lookup.
	LAZYADD(GLOB.ringers_by_job[/datum/job/scientist], medical_ref)
	unrelated_pda.connect_departmental_ringers(/datum/job/scientist)
	if(/datum/job/scientist in GLOB.ringers_by_job)
		. = TEST_FAIL("Looking up a deleted ringer did not prune its empty registry entry.")
	GLOB.ringers_by_job -= /datum/job/scientist
	qdel(pharmacy_pda)
	qdel(unrelated_pda)
	qdel(pharmacy)
	if(. == UNIT_TEST_PASSED)
		return TEST_PASS("Ringers link by job type after rotation and clean up deleted devices and weak references.")
