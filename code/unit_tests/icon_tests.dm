/datum/unit_test/icon_test
	name = "ICON STATE template"
	groups = list("graphic")

/datum/unit_test/icon_test/deck_transition
	name = "Rendering: Depth blur stays on the lower-deck preview across repeated crossings"

/datum/unit_test/icon_test/deck_transition/start_test()
	var/datum/plane_master_group/hudless/group = new("deck_transition")
	// Exercise two depths even on the two-deck Runtime map.
	var/atom/movable/screen/plane_master/rendering_plate/master/plate = group.get_plane(GET_NEW_PLANE(RENDER_PLANE_MASTER, 2))
	if(!plate)
		plate = new(null, null, group, 2)
	var/preview_plane = GET_NEW_PLANE(RENDER_PLANE_TRANSPARENT, 1)
	var/atom/movable/render_plane_relay/preview = plate.get_relay_to(preview_plane)
	TEST_ASSERT_NOTNULL(preview, "The lower deck needs a relay to the floor above.")

	for(var/eye_offset in list(0, 1, 2, 1, 2, 0))
		plate.offset_change(eye_offset)
		TEST_ASSERT(!plate.get_filter("multizblur"), "Depth blur reached the main view.")
		TEST_ASSERT(plate.get_relay_to(preview_plane) == preview && length(plate.relays) == 1, "Crossing decks replaced or duplicated the preview.")
		if(eye_offset == plate.offset)
			TEST_ASSERT(!plate.render_target && !preview.alpha && !(plate.appearance_flags & NO_CLIENT_COLOR), "The current deck must draw directly with client colors applied and its preview hidden.")
			continue
		TEST_ASSERT(preview.alpha == 255 && plate.render_target && preview.render_source == plate.render_target && (plate.appearance_flags & NO_CLIENT_COLOR), "The lower deck must render through the floor with client colors deferred to the current deck.")
		TEST_ASSERT(preview.get_filter("multizblur"), "The lower deck lost its depth blur.")
		var/expected_size = eye_offset == 0 ? 0.375 : 0.5
		TEST_ASSERT_EQUAL(preview.filter_data["multizblur"]["size"], expected_size, "The blur contribution changed.")

	qdel(plate)
	qdel(group)
	TEST_PASS("Crossing decks preserves the preview and keeps the active view sharp.")
	return TRUE

/datum/unit_test/icon_test/skybox
	name = "Skybox: Oversized imagery stays out of map overlays"

/datum/unit_test/icon_test/skybox/start_test()
	var/atom/movable/screen/parallax_layer/skybox/events/effects = new
	var/list/data = list()
	data[effects.type] = list(image('icons/skybox/ionbox.dmi', "ions"), image('icons/skybox/radbox.dmi', "beam"))
	effects.apply_skybox_layer_data(TRUE, data)
	TEST_ASSERT(!length(effects.overlays), "An oversized storm was placed directly on the map.")
	TEST_ASSERT(length(effects.vis_contents) == 5, "Expected all four ion frames and one radiation frame.")
	effects.update_for_view(7)
	effects.position_effect(48, 54)
	TEST_ASSERT(effects.base_pixel_w + effects.offset_x == -48 && effects.base_pixel_z + effects.offset_y == -54, "Storms must track the eye independently of the planet offset.")
	effects.position_effect(1, 512)
	TEST_ASSERT(effects.base_pixel_w + effects.offset_x == -1 && effects.base_pixel_z + effects.offset_y == -256, "The storm must cover both map edges.")
	effects.update_for_view("19x17")
	effects.position_effect(512, 1)
	TEST_ASSERT(effects.base_pixel_w + effects.offset_x == -192 && effects.base_pixel_z + effects.offset_y == -32, "A wider view must reserve texture on each side.")
	for(var/atom/movable/screen/skybox_frame/frame in effects.vis_contents)
		TEST_ASSERT(!frame.icon && length(frame.filters) == 1, "Skybox frame should sample the original texture through a layer filter.")

	data[effects.type] = list(image('icons/skybox/electrobox.dmi', "lightning"))
	effects.apply_skybox_layer_data(TRUE, data)
	effects.position_effect(48, 54)
	TEST_ASSERT(!effects.base_pixel_w && !effects.base_pixel_z && !effects.offset_x && !effects.offset_y, "View-sized effects must remain centred.")
	TEST_ASSERT(!length(effects.vis_contents) && length(effects.overlays) == 1, "A normal-sized effect should replace every previous frame.")
	effects.apply_skybox_layer_data(TRUE, list())
	TEST_ASSERT(!length(effects.overlays) && effects.invisibility == INVISIBILITY_ABSTRACT, "Expired effects must clear and hide the layer.")
	qdel(effects)

	var/atom/movable/screen/parallax_home/skybox = new
	var/turf/origin = locate(1, 1, 1)
	TEST_ASSERT(skybox.sync_map_view(origin, 7, TRUE), "A camera without a client eye must load its own skybox.")
	var/atom/movable/screen/parallax_layer/skybox/events/storm = locate() in skybox.parallax_layers
	TEST_ASSERT(skybox.current_sector_z == origin.z && skybox.has_valid_layers(), "The popup needs the complete skybox for the camera's deck.")
	TEST_ASSERT(storm.working_view == 7 && storm.pixel_w == -origin.x && storm.pixel_z == -origin.y, "A popup storm must use the camera's position and range.")
	skybox.sync_map_view(origin, 2, FALSE)
	TEST_ASSERT((storm in skybox.parallax_layers) && storm.working_view == 2, "Short-range cameras should resize and reuse the same skybox layers.")
	qdel(skybox)
	TEST_PASS("Skybox layers handle storm changes and independent camera views.")
	return TRUE

/datum/unit_test/icon_test/tradeshelves
	name = "ICON STATES: Trade shelves have base, unpowered and stock sprites"

/datum/unit_test/icon_test/tradeshelves/start_test()
	for(var/obj/structure/machinery/smartfridge/tradeshelf/shelf as anything in typesof(/obj/structure/machinery/smartfridge/tradeshelf))
		var/list/states = icon_states(initial(shelf.icon))
		var/base_state = initial(shelf.icon_state)
		var/list/required_states = list(base_state, "[base_state]-off")
		if(initial(shelf.has_emissive))
			required_states += "[base_state]-light-mask"
		if(initial(shelf.contents_path))
			for(var/tier in 1 to initial(shelf.display_tiers))
				required_states += "[base_state][initial(shelf.contents_path)]-[tier]"
		for(var/state in required_states)
			TEST_ASSERT(state in states, "[shelf] is missing [state] in [initial(shelf.icon)]")

	TEST_PASS("All trade shelf sprites are present.")
	return TRUE

/datum/unit_test/icon_test/closets
	name = "CLOSET template"
	// Matches logic in /obj/structure/closet/update_icons()
	var/list/closet_state_suffixes = list(
		"nothing" = "",
		"opened" = "_open",
		"broken" = "_broken",
		"door" = "_door",
		"back" = "_back",
		"locked" = "locked",
		"unlocked" = "unlocked",
		"off" = "off",
		"emag" = "emag"
	)
/datum/unit_test/icon_test/closets/closets_shall_have_valid_icons_for_each_state
	name = "ICON STATES: Closets shall have valid icons for each state"

/datum/unit_test/icon_test/closets/closets_shall_have_valid_icons_for_each_state/start_test()
	var/missing_states = 0
	var/list/closet_paths = typesof(/obj/structure/closet)

	// If any closet types and their subtypes should be excluded from this test, include them here. Make sure they are covered by their own test.
	var/list/exclude_closets = list(
		/obj/structure/closet/airbubble,
		/obj/structure/closet/body_bag,
		/obj/structure/closet/secure_closet/guncabinet,
		/obj/structure/closet/statue
	)

	for(var/exclude in exclude_closets)
		for(var/exclude_type in typesof(exclude))
			closet_paths -= exclude_type

	var/list/closet_dmis = list()
	for(var/path in closet_paths)
		var/obj/structure/closet/closet_path = path
		closet_dmis |= initial(closet_path.icon)

	var/list/closet_states = list()
	for(var/dmi in closet_dmis)
		closet_states += icon_states(dmi)

	var/state
	for(var/path in closet_paths)
		var/obj/structure/closet/closet_path = path
		state = initial(closet_path.icon_state)
		// Base icon state
		if(!(state in closet_states))
			missing_states += 1
			TEST_FAIL("icon_state [state] missing for [initial(closet_path.name)] -- ([closet_path])")
		// Non-animated door states
		if(!initial(closet_path.is_animating_door))
			// Door icon
			if(initial(closet_path.icon_door))
				state = "[initial(closet_path.icon_door)][closet_state_suffixes["door"]]"
				if(!(state in closet_states))
					missing_states += 1
					TEST_FAIL("Door icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
			else
				state = "[initial(closet_path.icon_state)][closet_state_suffixes["door"]]"
				if(!(state in closet_states))
					missing_states += 1
					TEST_FAIL("Door icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
			// Secure closet icon overlays
			if(initial(closet_path.secure))
				// Emagged
				state = "[initial(closet_path.icon_door_overlay)][closet_state_suffixes["emag"]]"
				if(!(state in closet_states))
					missing_states += 1
					TEST_FAIL("Emag'd icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
				// Locked
				state = "[initial(closet_path.icon_door_overlay)][closet_state_suffixes["locked"]]"
				if(!(state in closet_states))
					missing_states += 1
					TEST_FAIL("Locked icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
				// Unlocked
				state = "[initial(closet_path.icon_door_overlay)][closet_state_suffixes["unlocked"]]"
				if(!(state in closet_states))
					missing_states += 1
					TEST_FAIL("Unlocked icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
			// Opened
			if(initial(closet_path.icon_door_override))
				state = "[initial(closet_path.icon_door)][closet_state_suffixes["opened"]]"
				if(!(state in closet_states))
					missing_states += 1
					TEST_FAIL("Opened icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
			else
				state = "[initial(closet_path.icon_state)][closet_state_suffixes["opened"]]"
				if(!(state in closet_states))
					missing_states += 1
					TEST_FAIL("Opened icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
		// Animated Door
		else
			state = "[initial(closet_path.icon_door) || initial(closet_path.icon_state)][closet_state_suffixes["door"]]"
			if(!(state in closet_states))
				missing_states += 1
				TEST_FAIL("Animated door icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")
			state = "[initial(closet_path.icon_door) || initial(closet_path.icon_state)][closet_state_suffixes["back"]]"
			if(!(state in closet_states))
				missing_states += 1
				TEST_FAIL("Animated door icon [state] missing for [initial(closet_path.name)] -- ([closet_path])")

	if(missing_states)
		TEST_FAIL("[missing_states] closet icon state\s [missing_states == 1 ? "is" : "are"] missing.")
	else
		TEST_PASS("All related closet icon states exist.")
	return TRUE

/datum/unit_test/icon_test/closets/mapped_closets_shall_have_invalid_icon_states
	name = "ICON STATES: Mapped closets shall not have altered icon states"

/datum/unit_test/icon_test/closets/mapped_closets_shall_have_invalid_icon_states/start_test()
	var/invalid_states = 0
	var/checked_closets = 0
	for(var/obj/structure/closet/C in world)
		checked_closets++
		var/list/valid_icon_states = list()
		for(var/closet_suffix in closet_state_suffixes)
			valid_icon_states |= "[initial(C.icon_state)][closet_state_suffixes[closet_suffix]]"
		if(C.icon_state in valid_icon_states)
			continue

		invalid_states++
		TEST_FAIL("Mapped closet [C] at [C.x], [C.y], [C.z] had an invalid icon_state defined: [C.icon_state]!")

	if(invalid_states)
		TEST_FAIL("Found [invalid_states] / [checked_closets] mapped closets with invalid mapped icon states!")
	else
		TEST_PASS("All mapped closets had valid icon states.")

	return TRUE

#define UNDERSCORE_OR_NULL(target) "[target ? "[target]_" : ""]"
/datum/unit_test/icon_test/hardsuit_sprite_test
	name = "ICON STATES: Hardsuit Sprite Test"

/datum/unit_test/icon_test/hardsuit_sprite_test/start_test()
	for(var/rig_path in subtypesof(/obj/item/rig))
		var/obj/item/rig/R = new rig_path
		var/list/rig_states = icon_states(R.icon)

		if(!(R.icon_state in rig_states))
			TEST_FAIL("[R.name]'s module icon_state isn't in its icon file.")
		if(!("[R.icon_state]_ba" in rig_states))
			TEST_FAIL("[R.name]'s on-back module icon_state isn't in its icon file.")

		var/list/species_to_check = list("") // blank means default, human
		if(length(R.icon_supported_species_tags))
			species_to_check += R.icon_supported_species_tags

		if(R.helm_type)
			if(!("[R.icon_state]_helmet" in rig_states))
				TEST_FAIL("[R.name]'s helmet icon_state isn't in its icon file.")
			if(!("[R.icon_state]_sealed_helmet" in rig_states))
				TEST_FAIL("[R.name]'s sealed helmet icon_state isn't in its icon file.")
		if(R.suit_type)
			if(!("[R.icon_state]_suit" in rig_states))
				TEST_FAIL("[R.name]'s suit icon_state isn't in its icon file.")
			if(!("[R.icon_state]_sealed_suit" in rig_states))
				TEST_FAIL("[R.name]'s sealed suit icon_state isn't in its icon file.")
		if(R.glove_type)
			if(!("[R.icon_state]_gloves" in rig_states))
				TEST_FAIL("[R.name]'s gloves icon_state isn't in its icon file.")
			if(!("[R.icon_state]_sealed_gloves" in rig_states))
				TEST_FAIL("[R.name]'s sealed gloves icon_state isn't in its icon file.")
		if(R.boot_type)
			if(!("[R.icon_state]_shoes" in rig_states))
				TEST_FAIL("[R.name]'s shoes icon_state isn't in its icon file.")
			if(!("[R.icon_state]_sealed_shoes" in rig_states))
				TEST_FAIL("[R.name]'s sealed shoes icon_state isn't in its icon file.")

		for(var/short in species_to_check)
			short = UNDERSCORE_OR_NULL(short)
			if(R.helm_type)
				if(!("[short][R.icon_state]_he" in rig_states))
					TEST_FAIL("[short] [R.name]'s helmet item_state isn't in its icon file.")
				if(!("[short][R.icon_state]_sealed_he" in rig_states))
					TEST_FAIL("[short] [R.name]'s sealed helmet item_state isn't in its icon file.")
			if(R.suit_type)
				if(!("[short][R.icon_state]_su" in rig_states))
					TEST_FAIL("[short] [R.name]'s suit item_state isn't in its icon file.")
				if(!("[short][R.icon_state]_sealed_su" in rig_states))
					TEST_FAIL("[short] [R.name]'s sealed suit item_state isn't in its icon file.")
			if(R.glove_type)
				if(!("[short][R.icon_state]_gl" in rig_states))
					TEST_FAIL("[short] [R.name]'s gloves item_state isn't in its icon file.")
				if(!("[short][R.icon_state]_sealed_gl" in rig_states))
					TEST_FAIL("[short] [R.name]'s sealed gloves item_state isn't in its icon file.")
			if(R.boot_type)
				if(!("[short][R.icon_state]_sh" in rig_states))
					TEST_FAIL("[short] [R.name]'s shoes item_state isn't in its icon file.")
				if(!("[short][R.icon_state]_sealed_sh" in rig_states))
					TEST_FAIL("[short] [R.name]'s sealed shoes item_state isn't in its icon file.")

	if(!reported)
		TEST_PASS("All hardsuits have their correct sprites.")

	return TRUE

#undef UNDERSCORE_OR_NULL
