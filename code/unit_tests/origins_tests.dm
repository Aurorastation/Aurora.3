/datum/unit_test/cultures
	name = "Cultures Test - All cultures shall be filled out"
	groups = list("generic", "origins")

/datum/unit_test/cultures/start_test()
	var/failures = 0
	var/list/singleton/origin_item/culture/all_cultures = GET_SINGLETON_SUBTYPE_MAP(/singleton/origin_item/culture)
	for(var/singleton/origin_item/culture/OC in all_cultures)
		if(!istext(OC.name))
			TEST_FAIL("Culture [OC.name] does not have a name!")
			failures++
		if(!islist(OC.free_quirks) || !islist(OC.mandatory_quirks))
			TEST_FAIL("Background [OC.name] has invalid quirk lists!")
			failures++
		else
			for(var/quirk_type in OC.free_quirks | OC.mandatory_quirks)
				if(!ispath(quirk_type, /singleton/quirk) || quirk_type == /singleton/quirk)
					TEST_FAIL("Background [OC.name] lists an invalid quirk: [quirk_type]!")
					failures++
					continue
				var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
				if((quirk_type in OC.mandatory_quirks) && ((!quirk.background_trait && !quirk.track_sources) || length(quirk.selections)))
					TEST_FAIL("Background [OC.name] requires quirk [quirk_type] without a reversible, selection-free background effect!")
					failures++
		if(!istext(OC.desc))
			TEST_FAIL("Culture [OC.name] does not have a description!")
			failures++
		if(!islist(OC.possible_origins))
			TEST_FAIL("Culture [OC.name]'s possible_origins list is not a list!")
			failures++
		if(!length(OC.possible_origins))
			TEST_FAIL("Culture [OC.name] does not have any possible origins!")
			failures++
	if(failures)
		TEST_FAIL("[failures] error(s) found.")
	else
		TEST_PASS("All cultures are filled out properly.")
	return TRUE

/datum/unit_test/origins
	name = "Origins Test - All origins shall be filled out"
	groups = list("generic", "origins")

/datum/unit_test/origins/start_test()
	var/failures = 0
	var/list/singleton/origin_item/origin/all_origins = GET_SINGLETON_SUBTYPE_MAP(/singleton/origin_item/origin)
	for(var/singleton/origin_item/origin/OI in all_origins)
		if(!istext(OI.name))
			TEST_FAIL("Origin [OI.name] does not have a name!")
			failures++
		if(!islist(OI.free_quirks) || !islist(OI.mandatory_quirks))
			TEST_FAIL("Background [OI.name] has invalid quirk lists!")
			failures++
		else
			for(var/quirk_type in OI.free_quirks | OI.mandatory_quirks)
				if(!ispath(quirk_type, /singleton/quirk) || quirk_type == /singleton/quirk)
					TEST_FAIL("Background [OI.name] lists an invalid quirk: [quirk_type]!")
					failures++
					continue
				var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
				if((quirk_type in OI.mandatory_quirks) && ((!quirk.background_trait && !quirk.track_sources) || length(quirk.selections)))
					TEST_FAIL("Background [OI.name] requires quirk [quirk_type] without a reversible, selection-free background effect!")
					failures++
		if(!istext(OI.desc))
			TEST_FAIL("Origin [OI.name] does not have a description!")
			failures++
		if(!islist(OI.possible_accents) || !islist(OI.possible_citizenships) || !islist(OI.possible_religions))
			TEST_FAIL("Origin [OI.name] is missing at least one list in the possible accents, citizenships or religions!")
			failures++
		if(!length(OI.possible_accents) || !length(OI.possible_citizenships) || !length(OI.possible_religions))
			TEST_FAIL("Origin [OI.name] is missing at least one entry in the possible accents, citizenships or religions lists!")
			failures++
	if(failures)
		TEST_FAIL("[failures] error(s) found.")
	else
		TEST_PASS("All origins are filled out properly.")
	return TRUE

/datum/unit_test/origin_dark_vision
	name = "Origins - Caria and Himeo grant Dark Vision through background quirks"
	groups = list("generic", "origins")

/datum/unit_test/origin_dark_vision/start_test()
	var/datum/preferences/preferences = new(null)
	var/mob/living/carbon/human/character = new(locate(1, 1, 1), SPECIES_HUMAN)
	var/singleton/origin_item/origin/xanu = GET_SINGLETON(/singleton/origin_item/origin/xanu_prime)
	var/list/origin_cultures = list(
		/singleton/origin_item/origin/caria = /singleton/origin_item/culture/dominia,
		/singleton/origin_item/origin/himeo = /singleton/origin_item/culture/coalition
	)
	for(var/origin_type in origin_cultures)
		var/singleton/origin_item/origin/origin = GET_SINGLETON(origin_type)
		preferences.culture = "[origin_cultures[origin_type]]"
		preferences.origin = "[origin_type]"
		var/list/quirks = preferences.get_effective_quirks()
		TEST_ASSERT(/singleton/quirk/dark_vision in quirks, "[origin.name] does not grant Dark Vision.")
		TEST_ASSERT(/singleton/quirk/photosensitivity in quirks, "[origin.name] lost Photosensitivity.")
		character.set_origin(origin)
		character.update_sight()
		TEST_ASSERT_EQUAL(character.lighting_cutoff, LIGHTING_CUTOFF_VERY_HIGH, "[origin.name] lost its low-light vision bonus.")
		character.set_origin(xanu)
		character.update_sight()
		TEST_ASSERT_EQUAL(character.lighting_cutoff, character.species.default_lighting_cutoff, "Leaving [origin.name] did not restore normal vision.")
	qdel(character)
	qdel(preferences)
	return TEST_PASS("Caria and Himeo grant and remove Dark Vision.")

/datum/unit_test/scarab_fleet
	name = "Scarab Fleet - Offworlder origin, vision and equipment"
	groups = list("generic", "origins")

/datum/unit_test/scarab_fleet/start_test()
	var/singleton/origin_item/culture/coalition = GET_SINGLETON(/singleton/origin_item/culture/coalition)
	var/singleton/origin_item/origin/scarab = GET_SINGLETON(/singleton/origin_item/origin/coa_spacer/scarab)
	var/singleton/origin_item/origin/spacer = GET_SINGLETON(/singleton/origin_item/origin/coa_spacer)
	TEST_ASSERT(scarab.type in coalition.get_possible_origins(SPECIES_HUMAN_OFFWORLD), "Offworlders cannot select the Scarab Fleet.")
	TEST_ASSERT(!(scarab.type in coalition.get_possible_origins(SPECIES_HUMAN)), "Baseline humans can select the Scarab Fleet.")

	var/summary = scarab.get_description(for_confirmation = TRUE)
	TEST_ASSERT(findtext(summary, "good.\n\nMany Scarabs"), "Scarab confirmation lost the lore paragraph break.")
	TEST_ASSERT(findtext(summary, "\n\nMandatory quirks") && !findtext(summary, "/div"), "Scarab confirmation shows quirk markup.")
	TEST_ASSERT(findtext(summary, "\n\nImportant: Scarabs") && findtext(summary, "\[Shipname\]\n\nAll Scarabs"), "Scarab confirmation lost the warning or its line break.")

	var/mob/living/carbon/human/character = new(locate(1, 1, 1), SPECIES_HUMAN_OFFWORLD)
	character.set_culture(coalition)
	character.set_origin(spacer)
	var/normal_protection = character.get_flash_protection()

	for(var/role_type in list(/datum/ghostspawner/human/coc_scarab, /datum/ghostspawner/human/sadar_crew))
		var/datum/ghostspawner/human/role = new role_type
		character.set_origin(spacer)
		TEST_ASSERT(role.apply_background(character), "[role.name] did not assign a background.")
		TEST_ASSERT_EQUAL(character.origin, scarab, "[role.name] did not assign the Scarab Fleet.")
		character.update_sight()
		TEST_ASSERT_EQUAL(character.lighting_cutoff, LIGHTING_CUTOFF_VERY_HIGH, "Scarabs have no low-light vision bonus.")
		TEST_ASSERT(character.get_flash_protection() < normal_protection, "Directly assigned Scarabs lack photosensitivity.")
		var/datum/tgui_module/appearance_changer/editor = new(
			character,
			culture_restriction = role.culture_restriction,
			origin_restriction = role.origin_restriction
		)
		TEST_ASSERT_EQUAL(length(editor.valid_origins), 1, "[role.name] can select another origin.")
		TEST_ASSERT(scarab.name in editor.valid_origins, "[role.name] cannot select the Scarab Fleet.")
		qdel(editor)
		qdel(role)

	var/datum/ghostspawner/human/incompatible_role = new
	incompatible_role.culture_restriction = list(/singleton/origin_item/culture/ipc_coalition)
	TEST_ASSERT(!incompatible_role.apply_background(character), "An incompatible role replaced the character's background.")
	TEST_ASSERT_EQUAL(character.origin, scarab, "An incompatible role changed the origin.")
	qdel(incompatible_role)

	var/datum/preferences/preferences = new(null)
	preferences.species = SPECIES_HUMAN_OFFWORLD
	preferences.culture = "[coalition.type]"
	preferences.origin = "[scarab.type]"
	var/singleton/quirk/dark_vision = GET_SINGLETON(/singleton/quirk/dark_vision)
	var/list/effective_quirks = preferences.get_effective_quirks()
	TEST_ASSERT(/singleton/quirk/photosensitivity in effective_quirks, "Scarab photosensitivity is optional.")
	TEST_ASSERT(dark_vision.type in effective_quirks, "Scarab dark vision is missing from the required quirks.")
	TEST_ASSERT(dark_vision.is_eligible(preferences), "Dark Vision is hidden from Scarabs.")
	preferences.apply_spawn_quirks(character)
	TEST_ASSERT_EQUAL(character.get_flash_protection(), normal_protection - 1, "Scarab photosensitivity should apply exactly once.")

	var/list/scarab_gear = list(
		/datum/gear/mask/offworlder/overmask/scarf::display_name,
		/datum/gear/offworlder_rig_scarab::display_name,
		/datum/gear/accessory/offworlder_card::display_name
	)
	for(var/gear_name in scarab_gear)
		var/datum/gear/gear = GLOB.gear_datums[gear_name]
		TEST_ASSERT_NULL(gear.cant_spawn_item_reason(character, list(), character, null, preferences), "Scarabs cannot spawn with [gear_name].")
		TEST_ASSERT(!gear.check_origin(spacer.type), "Other Coalition Offworlders can spawn with [gear_name].")

	preferences.origin = "[spacer.type]"
	character.set_origin(spacer)
	character.update_sight()
	TEST_ASSERT_EQUAL(character.lighting_cutoff, character.species.default_lighting_cutoff, "Removing the origin left the low-light bonus.")
	TEST_ASSERT_EQUAL(character.get_flash_protection(), normal_protection, "Removing the origin left photosensitivity.")
	TEST_ASSERT(!(/singleton/quirk/photosensitivity in preferences.get_effective_quirks()), "Photosensitivity persisted in preferences.")
	TEST_ASSERT(!(dark_vision.type in preferences.get_effective_quirks()), "Dark Vision persisted in preferences.")
	TEST_ASSERT(!dark_vision.is_eligible(preferences), "Dark Vision is visible to other Coalition Offworlders.")
	var/datum/category_group/player_setup_category/quirk_preferences/quirk_category = locate() in preferences.player_setup.categories
	var/datum/category_item/player_setup_item/quirks/quirk_setup = locate() in quirk_category.items
	TEST_ASSERT_EQUAL(quirk_setup.OnTopic(null, list("toggle" = "[dark_vision.type]"), character), TOPIC_NOACTION, "Other Coalition Offworlders can select Dark Vision.")
	qdel(preferences)
	qdel(character)
	return TEST_PASS("Scarab Fleet eligibility, vision and equipment checks passed.")

/datum/unit_test/accent_tags
	name = "All accent tags shall have a text tag"
	groups = list("generic", "origins")

/datum/unit_test/accent_tags/start_test()
	var/failures = 0
	for(var/datum/accent/A in subtypesof(/datum/accent))
		A = new()
		if(!istext(A.text_tag))
			TEST_FAIL("Accent tag [A.name] did not have a text tag or the type was inappropriate!")
			failures++
	if(failures)
		TEST_FAIL("[failures] errors found.")
	else
		TEST_PASS("All accents have a text tag.")
	return TRUE
