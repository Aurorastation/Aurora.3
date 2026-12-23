
/*
 *
 *  Mob Unit Tests.
 *
 *  Human suffocation in Space.
 *  Mob damage Template
 *
 */

#define SUCCESS 1
#define FAILURE 0

//
// Tests Life() and mob breathing in space.
//

/mob/living/test
	var/heard = FALSE

// Clientless test mobs still need to reach the output sink to record a hearing.
/mob/living/test/has_chat_sink()
	return TRUE

/mob/living/test/on_hear_message(message)
	..()
	if(message)
		heard = TRUE

/datum/unit_test/mob_hear
	name = "MOB: Living mobs test for mob's speech"
	groups = list("mob")

	var/mob_type = /mob/living/test


/datum/unit_test/mob_hear/start_test()
	var/mobloc = pick(GLOB.tdome1)
	if(!mobloc)
		TEST_FAIL("Unable to find a location to create test mob")
		return 0
	for(var/mob/M in get_turf(mobloc))
		QDEL_NULL(M)
	var/list/test_speaker = create_test_mob_with_mind(mobloc, mob_type, TRUE)
	var/list/test_listener = create_test_mob_with_mind(mobloc, mob_type, TRUE)

	if(isnull(test_speaker) || isnull(test_listener))
		TEST_FAIL("Check Runtimed in Mob creation")
		return 0

	if(test_speaker["result"] == FAILURE )
		TEST_FAIL(test_speaker["msg"])
		return 0
	else if(test_listener ["result"] == FAILURE)
		TEST_FAIL(test_listener["msg"])
		return 0

	var/mob/living/test/test_speaker_mob = locate(test_speaker["mobref"])
	var/mob/living/test/test_listener_mob = locate(test_listener["mobref"])

	if(isnull(test_speaker_mob) || isnull(test_listener_mob))
		TEST_FAIL("Test unable to set test mob from reference")
		return 0

	if(test_speaker_mob.stat)
		TEST_FAIL("Test needs to be re-written, mob has a stat = [test_speaker_mob.stat]")
		return 0
	else if(test_listener_mob.stat)
		TEST_FAIL("Test needs to be re-written, mob has a stat = [test_speaker_mob.stat]")
		return 0

	if(test_speaker_mob.sleeping || test_listener_mob.sleeping)
		TEST_FAIL("Test needs to be re-written, mob is sleeping for some unknown reason")
		return 0

	var/message = "Test, can you hear me?"
	var/said = test_speaker_mob.say(message)

	if(said && test_listener_mob.heard)
		TEST_PASS("speech test complete, speaker said \"[message]\" and listener received it.")
		return 1
	else if(said)
		TEST_FAIL("speaker said the words, but listener did not hear it. The message was \"[message]\", the difference were X: [test_listener_mob.loc.x - test_speaker_mob.loc.x], Y: [test_listener_mob.loc.y - test_speaker_mob.loc.y]")
		return 0
	else
		TEST_FAIL("speaker did not say the words \"[message]\"")
		return 0

/mob/living/test/langchat
	var/list/overhead_listeners
	var/list/overhead_styles
	var/datum/say_message/last_message

/mob/living/test/langchat/langchat_say_message(datum/say_message/msg, list/mob/listeners, override_color, animation_style, list/additional_styles)
	overhead_listeners = listeners.Copy()
	overhead_styles = additional_styles.Copy()
	last_message = msg

/datum/unit_test/megaspeakers
	name = "MOB: Exosuit megaspeakers enlarge pilot speech"
	groups = list("mob", "speech")

/datum/unit_test/megaspeakers/start_test()
	var/turf/location = get_turf(pick(GLOB.tdome1))
	var/mob/living/heavy_vehicle/premade/ripley/mech = new(location)
	var/mob/living/test/langchat/pilot = new(mech)
	pilot.say("Testing speakers.")
	if(pilot.last_message.font_size || ("langchat_announce" in pilot.overhead_styles))
		TEST_FAIL("Disabled megaspeakers enlarged pilot speech.")
	mech.loudening = TRUE
	pilot.say("Testing speakers.")
	if(pilot.last_message.font_size != FONT_SIZE_LARGE || !("langchat_announce" in pilot.overhead_styles))
		TEST_FAIL("Enabled megaspeakers did not enlarge both chat and overhead speech.")
	mech.loudening = FALSE
	pilot.say("Testing speakers.")
	if(pilot.last_message.font_size || ("langchat_announce" in pilot.overhead_styles))
		TEST_FAIL("Disabling megaspeakers did not restore ordinary speech.")
	qdel(pilot)
	qdel(mech)
	if(!reported)
		TEST_PASS("Megaspeakers enlarge pilot speech only while enabled.")
	return TRUE

/datum/unit_test/langchat_hearing
	name = "MOB: Overhead speech respects hearing eligibility"
	groups = list("mob")

/datum/unit_test/langchat_hearing/start_test()
	var/turf/T = locate(/turf/space)
	var/turf/distant = T ? locate(T.x + 2, T.y, T.z) : null
	if(!T || !istype(distant, /turf/space))
		TEST_FAIL("Unable to find space turfs for the speech hearing test.")
		return TRUE

	var/mob/living/test/langchat/speaker = new(T)
	var/mob/living/test/listener = new(distant)
	var/datum/say_message/msg = speaker.build_say_message("Can you hear me?")
	var/list/mob/heard_mobs = speaker.deliver_say_message(msg, list(listener))
	if(listener.heard || (listener in heard_mobs))
		TEST_FAIL("A listener more than one tile away in vacuum was marked as hearing speech.")

	listener.forceMove(T)
	heard_mobs = speaker.deliver_say_message(msg, list(listener))
	if(!listener.heard || !(listener in heard_mobs))
		TEST_FAIL("Contact speech in vacuum was not delivered.")

	listener.heard = FALSE
	listener.ear_deaf = 1
	speaker.say("Can you hear me?")
	if(listener.heard || (listener in speaker.overhead_listeners))
		TEST_FAIL("A deaf listener received spoken text or was included in overhead speech.")
	if(!(speaker in speaker.overhead_listeners))
		TEST_FAIL("The speaker did not receive their own overhead speech.")

	speaker.whisper("Can you hear me?")
	if(listener.heard || (listener in speaker.overhead_listeners))
		TEST_FAIL("A deaf listener received whispered text or was included in overhead speech.")
	if(!(speaker in speaker.overhead_listeners))
		TEST_FAIL("The speaker did not receive their own overhead whisper.")

	qdel(msg)
	qdel(listener)
	qdel(speaker)
	if(!reported)
		TEST_PASS("Vacuum blocks distant speech, contact speech works, and overhead text excludes listeners who cannot hear.")
	return TRUE

/datum/unit_test/human_breath
	name = "MOB: Human Suffocates in Space"
	groups = list("mob")

	var/starting_oxyloss = null
	var/ending_oxyloss = null
	var/mob/living/carbon/human/H
	async = 1


/datum/unit_test/human_breath/start_test()
	var/turf/T = locate(20,20,1) //TODO:  Find better way.

	if(!istype(T, /turf/space))	//If the above isn't a space turf then we force it to find one will most likely pick 1,1,1
		T = locate(/turf/space)

	H = new(T)

	starting_oxyloss = damage_check(H, DAMAGE_OXY)

	return 1

/datum/unit_test/human_breath/check_result()

	if(H.life_tick < 10) 	// Finish Condition
		return 0	// Return 0 to try again later.

	ending_oxyloss = damage_check(H, DAMAGE_OXY)

	if(starting_oxyloss < ending_oxyloss)
		TEST_PASS("Oxyloss = [ending_oxyloss]")
	else
		TEST_FAIL("Mob is not taking oxygen damage.  Damange is [ending_oxyloss]")

	return 1	// return 1 to show we're done and don't want to recheck the result.

/datum/unit_test/organ_night_vision
	name = "MOB: Night eyes brighten darkness and restore normal vision when disabled"
	groups = list("mob")

/datum/unit_test/organ_night_vision/start_test()
	var/turf/site = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(site, "No test turf is available.")
	for(var/species_name in list(SPECIES_TAJARA, SPECIES_VAURCA_WORKER))
		var/mob/living/carbon/human/user = new(site, species_name)
		var/obj/item/organ/internal/eyes/night/eyes = user.get_eyes()
		TEST_ASSERT(istype(eyes), "[species_name] spawned without night eyes.")
		user.update_sight()
		var/original_cutoff = user.lighting_cutoff
		eyes.enable_night_vision()
		user.update_sight()
		TEST_ASSERT_EQUAL(user.lighting_cutoff, LIGHTING_CUTOFF_VERY_HIGH, "[species_name] lost night vision on sight refresh.")
		eyes.disable_night_vision()
		TEST_ASSERT_EQUAL(user.lighting_cutoff, original_cutoff, "[species_name] retained night vision after disabling it.")
		qdel(user)
	TEST_PASS("Both species retain night vision across sight updates and can switch it off.")
	return TRUE

/datum/unit_test/closed_eyes
	name = "MOB: Closing eyes blinds and protects from flashes"
	groups = list("mob")

/datum/unit_test/closed_eyes/start_test()
	var/mob/living/carbon/human/H = new(pick(GLOB.tdome1))
	var/obj/item/organ/internal/eyes/eyes = H.get_eyes()

	if(!eyes)
		TEST_FAIL("Test human spawned without an eye organ.")
		qdel(H)
		return TRUE

	H.resting = TRUE
	if(!eyes.can_toggle_eyes())
		TEST_FAIL("A resting human could not toggle their eyes.")
		qdel(H)
		return TRUE

	H.resting = FALSE
	H.SetWeakened(1)
	if(!eyes.can_toggle_eyes())
		TEST_FAIL("A weakened human could not toggle their eyes.")
		qdel(H)
		return TRUE

	H.SetWeakened(0)
	H.SetStunned(1)
	if(eyes.can_toggle_eyes())
		TEST_FAIL("A stunned human could toggle their eyes.")
		qdel(H)
		return TRUE

	H.SetStunned(0)
	H.set_stat(UNCONSCIOUS)
	if(eyes.can_toggle_eyes())
		TEST_FAIL("An unconscious human could toggle their eyes.")
		qdel(H)
		return TRUE

	H.set_stat(CONSCIOUS)
	H.SetParalysis(1)
	if(eyes.can_toggle_eyes())
		TEST_FAIL("A paralyzed human could toggle their eyes.")
		qdel(H)
		return TRUE

	H.SetParalysis(0)
	H.SetSleeping(1)
	if(eyes.can_toggle_eyes())
		TEST_FAIL("A sleeping human could toggle their eyes.")
		qdel(H)
		return TRUE

	H.SetSleeping(0)
	H.set_stat(DEAD)
	if(eyes.can_toggle_eyes())
		TEST_FAIL("A dead human could toggle their eyes.")
		qdel(H)
		return TRUE

	H.set_stat(CONSCIOUS)

	eyes.eyes_closed = TRUE
	if(!H.is_blind())
		TEST_FAIL("A human with closed eyes was not considered blind.")
		qdel(H)
		return TRUE

	if(H.flash_act(affect_silicon = TRUE, ignore_inherent = TRUE))
		TEST_FAIL("A flash affected a human with closed eyes.")
		qdel(H)
		return TRUE

	eyes.eyes_closed = FALSE
	if(H.is_blind())
		TEST_FAIL("Opening healthy eyes did not restore the human's vision.")
		qdel(H)
		return TRUE

	if(!H.flash_act(ignore_inherent = TRUE))
		TEST_FAIL("A flash did not affect a human with open, unprotected eyes.")
		qdel(H)
		return TRUE

	TEST_PASS("Closed eyes blind their owner and prevent flash effects.")
	qdel(H)
	return TRUE

// ============================================================================

/proc/create_test_mob_with_mind(var/turf/mobloc = null, var/mobtype = /mob/living/carbon/human, var/add_to_playerlist = FALSE)
	var/list/test_result = list("result" = FAILURE, "msg"    = "", "mobref" = null)

	if(isnull(mobloc))
		mobloc = pick(GLOB.tdome1)
	if(!mobloc)
		test_result["msg"] = "Unable to find a location to create test mob"
		return test_result

	var/mob/living/L = new mobtype(mobloc)

	L.mind_initialize("TestKey[rand(0,10000)]")

	test_result["result"] = SUCCESS
	test_result["msg"] = "Mob created"
	test_result["mobref"] = "[REF(L)]"

	if(add_to_playerlist)
		GLOB.player_list |= L
		testing("Adding test subject to the player list")
		world << "Adding test subject to the player list"

	return test_result

//Generic Check
// TODO: Need to make sure I didn't just recreate the wheel here.

/proc/damage_check(var/mob/living/M, var/damage_type)
	var/loss = null

	switch(damage_type)
		if(DAMAGE_BRUTE)
			loss = M.getBruteLoss()
		if(DAMAGE_BURN)
			loss = M.getFireLoss()
		if(DAMAGE_TOXIN)
			loss = M.getToxLoss()
		if(DAMAGE_OXY)
			loss = M.getOxyLoss()
			if(istype(M,/mob/living/carbon/human))
				var/mob/living/carbon/human/H = M
				var/obj/item/organ/internal/lungs/L = H.internal_organs_by_name["lungs"]
				if(L)
					loss = L.oxygen_deprivation
		if(DAMAGE_CLONE)
			loss = M.getCloneLoss()
		if(DAMAGE_PAIN)
			loss = M.getHalLoss()

	if(!loss && istype(M, /mob/living/carbon/human))          // Revert IPC's when?
		var/mob/living/carbon/human/H = M                 // IPC's have robot limbs which don't report damage to getXXXLoss()
		if(istype(H.species, /datum/species/machine))     // So we have ot hard code this check or create a different one for them.
			return H.species.total_health - H.health                     // TODO: Find better way to do this then hardcoding this formula

	return loss

// ==============================================================================================================

//
//DAMAGE EXPECTATIONS
// used with expectected_vunerability

#define STANDARD 0            // Will take standard damage (damage_ratio of 1)
#define ARMORED 1             // Will take less damage than applied
#define EXTRA_VULNERABLE 2    // Will take more dmage than applied
#define IMMUNE 3              // Will take no damage

//==============================================================================================================


/datum/unit_test/mob_damage
	name = "MOB: Template for mob damage"
	groups = list("mob")

	var/mob/living/carbon/human/testmob = null
	var/damagetype = DAMAGE_BRUTE
	var/mob_type = /mob/living/carbon/human
	var/expected_vulnerability = STANDARD
	var/check_health = 0
	var/damage_location = BP_CHEST

/datum/unit_test/mob_damage/start_test()
	var/list/test = create_test_mob_with_mind(null, mob_type)
	var/damage_amount = 5	// Do not raise, if damage >= 10 there is a % chance to reduce damage by half in /obj/item/organ/external/take_damage(), which makes checks impossible.

	if(isnull(test))
		TEST_FAIL("Check Runtimed in Mob creation")
		return 0

	if(test["result"] == FAILURE)
		TEST_FAIL(test["msg"])
		return 0

	var/mob/living/carbon/human/H = locate(test["mobref"])

	if(isnull(H))
		TEST_FAIL("Test unable to set test mob from reference")
		return 0

	if(H.stat)

		TEST_FAIL("Test needs to be re-written, mob has a stat = [H.stat]")
		return 0

	if(H.sleeping)
		TEST_FAIL("Test needs to be re-written, mob is sleeping for some unknown reason")
		return 0

	// Damage the mob

	var/initial_health = H.health

	H.apply_damage(damage_amount, damagetype, damage_location)

	H.updatehealth() // Just in case, though at this time apply_damage does this for us. We operate with the assumption that someone might mess with that proc one day.

	var/ending_damage = damage_check(H, damagetype)

	var/ending_health = H.health

	// Now test this stuff.

	var/failure = 0

	var/damage_ratio = STANDARD

	if (ending_damage == 0)
		damage_ratio = IMMUNE

	else if (ending_damage < damage_amount)
		damage_ratio = ARMORED

	else if (ending_damage > damage_amount)
		damage_ratio = EXTRA_VULNERABLE

	if(damage_ratio != expected_vulnerability)
		failure = 1

	// Now generate the message for this test.

	var/expected_msg = null

	switch(expected_vulnerability)
		if(STANDARD)
			expected_msg = "to take standard damage"
		if(ARMORED)
			expected_msg = "To take less damage"
		if(EXTRA_VULNERABLE)
			expected_msg = "To take extra damage"
		if(IMMUNE)
			expected_msg = "To take no damage"


	var/msg = "Damage taken: [ending_damage] out of [damage_amount] || expected: [expected_msg] \[Overall Health:[ending_health] (Initial: [initial_health])\]"

	if(failure)
		TEST_FAIL(msg)
	else
		TEST_PASS(msg)

	return 1

// =================================================================
// Human damage check.
// =================================================================

/datum/unit_test/mob_damage/brute
	name = "MOB: Human Brute damage check"
	damagetype = DAMAGE_BRUTE

/datum/unit_test/mob_damage/fire
	name = "MOB: Human Fire damage check"
	damagetype = DAMAGE_BURN

/datum/unit_test/mob_damage/tox
	name = "MOB: Human Toxin damage check"
	damagetype = DAMAGE_TOXIN

/datum/unit_test/mob_damage/oxy
	name = "MOB: Human Oxygen damage check"
	damagetype = DAMAGE_OXY

/datum/unit_test/mob_damage/clone
	name = "MOB: Human Clone damage check"
	damagetype = DAMAGE_CLONE

/datum/unit_test/mob_damage/halloss
	name = "MOB: Human Halloss damage check"
	damagetype = DAMAGE_PAIN

// =================================================================
// Unathi
// =================================================================

/datum/unit_test/mob_damage/unathi
	name = "MOB: Unathi damage check template"
	mob_type = /mob/living/carbon/human/unathi

/datum/unit_test/mob_damage/unathi/brute
	name = "MOB: Unathi Brute Damage Check"
	damagetype = DAMAGE_BRUTE
	expected_vulnerability = ARMORED

/datum/unit_test/mob_damage/unathi/fire
	name = "MOB: Unathi Fire Damage Check"
	damagetype = DAMAGE_BURN

/datum/unit_test/mob_damage/unathi/tox
	name = "MOB: Unathi Toxins Damage Check"
	damagetype = DAMAGE_TOXIN

/datum/unit_test/mob_damage/unathi/oxy
	name = "MOB: Unathi Oxygen Damage Check"
	damagetype = DAMAGE_OXY

/datum/unit_test/mob_damage/unathi/clone
	name = "MOB: Unathi Clone Damage Check"
	damagetype = DAMAGE_CLONE

/datum/unit_test/mob_damage/unathi/halloss
	name = "MOB: Unathi Halloss Damage Check"
	damagetype = DAMAGE_PAIN
	expected_vulnerability = ARMORED

// =================================================================
// SpessKahjit aka Tajaran
// =================================================================

/datum/unit_test/mob_damage/tajaran
	name = "MOB: Tajaran damage check template"
	mob_type = /mob/living/carbon/human/tajaran

/datum/unit_test/mob_damage/tajaran/brute
	name = "MOB: Tajaran Brute Damage Check"
	damagetype = DAMAGE_BRUTE
	expected_vulnerability = EXTRA_VULNERABLE

/datum/unit_test/mob_damage/tajaran/fire
	name = "MOB: Tajaran Fire Damage Check"
	damagetype = DAMAGE_BURN

/datum/unit_test/mob_damage/tajaran/tox
	name = "MOB: Tajaran Toxins Damage Check"
	damagetype = DAMAGE_TOXIN

/datum/unit_test/mob_damage/tajaran/oxy
	name = "MOB: Tajaran Oxygen Damage Check"
	damagetype = DAMAGE_OXY

/datum/unit_test/mob_damage/tajaran/clone
	name = "MOB: Tajaran Clone Damage Check"
	damagetype = DAMAGE_CLONE

/datum/unit_test/mob_damage/tajaran/halloss
	name = "MOB: Tajaran Halloss Damage Check"
	damagetype = DAMAGE_PAIN

// =================================================================
// Skrell
// =================================================================

/datum/unit_test/mob_damage/skrell
	name = "MOB: Skrell damage check template"
	mob_type = /mob/living/carbon/human/skrell

/datum/unit_test/mob_damage/skrell/brute
	name = "MOB: Skrell Brute Damage Check"
	damagetype = DAMAGE_BRUTE

/datum/unit_test/mob_damage/skrell/fire
	name = "MOB: Skrell Fire Damage Check"
	damagetype = DAMAGE_BURN

/datum/unit_test/mob_damage/skrell/tox
	name = "MOB: Skrell Toxins Damage Check"
	damagetype = DAMAGE_TOXIN

/datum/unit_test/mob_damage/skrell/oxy
	name = "MOB: Skrell Oxygen Damage Check"
	damagetype = DAMAGE_OXY

/datum/unit_test/mob_damage/skrell/clone
	name = "MOB: Skrell Clone Damage Check"
	damagetype = DAMAGE_CLONE

/datum/unit_test/mob_damage/skrell/halloss
	name = "MOB: Skrell Halloss Damage Check"
	damagetype = DAMAGE_PAIN

// =================================================================
// Diona
// =================================================================

/datum/unit_test/mob_damage/diona
	name = "MOB: Diona damage check template"
	mob_type = /mob/living/carbon/human/diona

/datum/unit_test/mob_damage/diona/brute
	name = "MOB: Diona Brute Damage Check"
	damagetype = DAMAGE_BRUTE
	expected_vulnerability = ARMORED

/datum/unit_test/mob_damage/diona/fire
	name = "MOB: Diona Fire Damage Check"
	damagetype = DAMAGE_BURN

/datum/unit_test/mob_damage/diona/tox
	name = "MOB: Diona Toxins Damage Check"
	damagetype = DAMAGE_TOXIN

/datum/unit_test/mob_damage/diona/oxy
	name = "MOB: Diona Oxygen Damage Check"
	damagetype = DAMAGE_OXY
	expected_vulnerability = IMMUNE

/datum/unit_test/mob_damage/diona/clone
	name = "MOB: Diona Clone Damage Check"
	damagetype = DAMAGE_CLONE
	expected_vulnerability = IMMUNE

/datum/unit_test/mob_damage/diona/halloss
	name = "MOB: Diona Halloss Damage Check"
	damagetype = DAMAGE_PAIN
	expected_vulnerability = ARMORED

// =================================================================
// SPECIAL WHITTLE SNOWFLAKES aka IPC
// =================================================================

/datum/unit_test/mob_damage/machine
	name = "MOB: IPC damage check template"
	mob_type = /mob/living/carbon/human/machine

/datum/unit_test/mob_damage/machine/brute
	name = "MOB: IPC Brute Damage Check"
	damagetype = DAMAGE_BRUTE
	expected_vulnerability = ARMORED

/datum/unit_test/mob_damage/machine/fire
	name = "MOB: IPC Fire Damage Check"
	damagetype = DAMAGE_BURN
	expected_vulnerability = EXTRA_VULNERABLE

/datum/unit_test/mob_damage/machine/tox
	name = "MOB: IPC Toxins Damage Check"
	damagetype = DAMAGE_TOXIN
	expected_vulnerability = IMMUNE

/datum/unit_test/mob_damage/machine/oxy
	name = "MOB: IPC Oxygen Damage Check"
	damagetype = DAMAGE_OXY
	expected_vulnerability = IMMUNE

/datum/unit_test/mob_damage/machine/clone
	name = "MOB: IPC Clone Damage Check"
	damagetype = DAMAGE_CLONE
	expected_vulnerability = IMMUNE

/datum/unit_test/mob_damage/machine/halloss
	name = "MOB: IPC Halloss Damage Check"
	damagetype = DAMAGE_PAIN
	expected_vulnerability = IMMUNE

// =================================================================
// Vaurca Worker
// =================================================================

/datum/unit_test/mob_damage/vaurca
	name = "MOB: Vaurca damage check template"
	mob_type = /mob/living/carbon/human/type_a

/datum/unit_test/mob_damage/vaurca/brute
	name = "MOB: Vaurca Brute Damage Check"
	damagetype = DAMAGE_BRUTE
	expected_vulnerability = ARMORED

/datum/unit_test/mob_damage/vaurca/fire
	name = "MOB: Vaurca Fire Damage Check"
	damagetype = DAMAGE_BURN
	expected_vulnerability = EXTRA_VULNERABLE

/datum/unit_test/mob_damage/vaurca/tox
	name = "MOB: Vaurca Toxins Damage Check"
	damagetype = DAMAGE_TOXIN
	expected_vulnerability = EXTRA_VULNERABLE

/datum/unit_test/mob_damage/vaurca/oxy
	name = "MOB: Vaurca Oxygen Damage Check"
	damagetype = DAMAGE_OXY
	expected_vulnerability = ARMORED

/datum/unit_test/mob_damage/vaurca/clone
	name = "MOB: Vaurca Clone Damage Check"
	damagetype = DAMAGE_CLONE

/datum/unit_test/mob_damage/vaurca/halloss
	name = "MOB: Vaurca Halloss Damage Check"
	damagetype = DAMAGE_PAIN

// ==============================================================================


/datum/unit_test/robot_module_icons
	name = "MOB: Robot module icon check"
	groups = list("mob")

	var/icon_file = 'icons/hud/mob/robot.dmi'

/datum/unit_test/robot_module_icons/start_test()
	var/failed = 0
	if(!isicon(icon_file))
		TEST_FAIL("[icon_file] is not a valid icon file.")
		return 1

	var/list/valid_states = icon_states(icon_file)

	if(!valid_states.len)
		return 1

	for(var/i=1, i<=GLOB.robot_modules.len, i++)
		var/bad_msg = "--------------- [GLOB.robot_modules[i]]"
		if(!(lowertext(GLOB.robot_modules[i]) in valid_states))
			TEST_FAIL(TEST_OUTPUT_RED(("[bad_msg] does not contain a valid icon state in [icon_file]")))
			failed=1

	if(failed)
		TEST_FAIL("Some icon states did not exist")
	else
		TEST_PASS("All modules had valid icon states")

	return 1

/datum/unit_test/brain_traumatic_damage_limits
	name = "ORGANS: Brain traumatic damage limits"
	groups = list("mob")

/datum/unit_test/brain_traumatic_damage_limits/start_test()
	var/obj/item/organ/internal/brain/brain = new(null)
	brain.set_max_damage(200)

	TEST_ASSERT_EQUAL(brain.damage_reduction, 0.5, "The brain did not use the standard internal organ damage reduction.")
	TEST_ASSERT_EQUAL(brain.get_traumatic_damage(100), 20, "A traumatic hit exceeded ten percent of the brain's maximum health.")

	brain.set_damage(90)
	TEST_ASSERT_EQUAL(brain.get_traumatic_damage(20), 10, "Traumatic damage was not limited by the fifty percent total ceiling.")

	brain.set_damage(100)
	TEST_ASSERT_EQUAL(brain.get_traumatic_damage(20), 0, "Traumatic damage exceeded the fifty percent total ceiling.")

	brain.take_internal_damage(20)
	TEST_ASSERT_EQUAL(brain.get_damage(), 120, "Direct internal brain damage was incorrectly limited by the traumatic damage ceiling.")

	qdel(brain)
	TEST_PASS("Brain trauma is reduced, limited per hit, and capped without limiting direct internal damage.")
	return TRUE

#undef IMMUNE
#undef SUCCESS
#undef FAILURE

/datum/unit_test/equipment_menu
	name = "MOB: Equipment menu respects worn layers"
	groups = list("mob")
	var/mob/living/carbon/human/wearer
	var/datum/tgui/menu

/datum/unit_test/equipment_menu/start_test()
	wearer = new(locate(1, 1, 1))
	wearer.hud_used = new(wearer)
	menu = new(wearer, wearer.hud_used, "EquipmentMenu")
	menu.status = UI_INTERACTIVE

	check_inventory_updates()
	check_storage_shortcuts()
	. = check_layers()
	QDEL_NULL(menu)
	QDEL_NULL(wearer)

/datum/unit_test/equipment_menu/proc/check_inventory_updates()
	var/list/packet = list("config" = list("status" = UI_INTERACTIVE), "data" = menu.src_object.ui_data(wearer))
	var/first = menu.inventory_update_message(packet)
	TEST_ASSERT(first == TGUI_CREATE_MESSAGE("update", packet), "Inventory updates must use normal TGUI encoding.")
	TEST_ASSERT(!menu.inventory_update_message(packet), "Unchanged equipment was sent twice.")
	TEST_ASSERT(menu.inventory_update_message(packet, TRUE) == first, "Forced updates must not be suppressed.")
	TEST_ASSERT(menu.inventory_update_message(packet) == first, "A partial update suppressed the next regular poll.")
	packet["config"]["status"] = UI_DISABLED
	TEST_ASSERT(menu.inventory_update_message(packet), "A permission change was suppressed.")
	packet["data"] = list("items" = list(list("sprite" = hud_sprite(wearer))))
	TEST_ASSERT(menu.inventory_update_message(packet), "Changed item data was suppressed.")
	TEST_ASSERT(!menu.inventory_update_message(packet), "Unchanged layers were sent twice.")

/datum/unit_test/equipment_menu/proc/check_storage_shortcuts()
	var/obj/item/storage/backpack/backpack = new(wearer)
	var/obj/item/clothing/under/color/grey/uniform = new(wearer)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(backpack, slot_back_str), "Could not equip the storage backpack.")
	TEST_ASSERT(wearer.equip_to_slot_if_possible(uniform, slot_w_uniform_str), "Could not equip the plain uniform.")
	var/obj/item/price_scanner/scanner = new(get_turf(wearer))
	var/obj/item/grab/grip = new(wearer, scanner, /singleton/grab/simple)
	TEST_ASSERT(wearer.get_active_hand() == grip, "Could not grab the price scanner.")
	var/list/pockets = wearer.pocket_slot_data()
	var/list/pocket = pockets[1]
	var/list/inventory = backpack.ui_data(wearer)
	TEST_ASSERT(pocket["canStow"] && !pocket["tooLarge"], "A grabbed scanner must fit in an empty pocket.")
	TEST_ASSERT(inventory["held"] == scanner.name && !inventory["blocked"] && !inventory["storeWarning"], "The backpack must measure the scanner.")
	TEST_ASSERT(pocket["heldRef"] == REF(grip) && inventory["heldRef"] == REF(grip), "Stale actions must still check the grip.")
	var/obj/item/storage/box/survival/survival_box = new(wearer)
	var/list/survival_data = survival_box.ui_data(wearer)
	TEST_ASSERT(survival_data["blocked"], "A survival box must not preview a scanner outside its allowlist.")
	var/obj/item/stack/medical/bruise_pack/gauze = new(get_turf(wearer))
	var/obj/item/third_supply = survival_box.contents[3]
	var/supply_key = survival_box.storage_ui_group_key(third_supply)
	survival_box.storage_ui_positions[supply_key] = list(5, 2, FALSE)
	TEST_ASSERT(!survival_box.can_be_inserted(gauze, TRUE), "Separated gaps must not advertise nested insertion.")
	TEST_ASSERT(!survival_box.handle_item_insertion(gauze, TRUE, null), "Direct insertion must not create a third row.")
	survival_box.handle_item_insertion_deferred(gauze, null)
	TEST_ASSERT(gauze.loc != survival_box, "Deferred pickup must respect fragmented cells.")
	survival_box.storage_ui_positions[supply_key] = list(4, 2, FALSE)
	TEST_ASSERT(survival_box.handle_item_insertion(gauze, TRUE, null), "Automatic insertion should use the last column.")
	survival_data = survival_box.ui_data(wearer)
	var/list/gauze_position = survival_data["cells"][REF(gauze)]
	TEST_ASSERT(islist(gauze_position) && gauze_position["start"] == 6 && gauze_position["vertical"], "The gauze must occupy cells 6 and 13.")
	gauze.use(1)
	var/obj/item/stack/medical/bruise_pack/spare_gauze = new(get_turf(wearer), 2)
	TEST_ASSERT_EQUAL(survival_box.storage_stack_amount(spare_gauze, gauze), 1, "Only one length should fit in a four-roll stack.")
	TEST_ASSERT_EQUAL(survival_box.storage_stack_amount(scanner, gauze), 0, "Non-stacks must not offer a merge.")
	TEST_ASSERT_EQUAL(spare_gauze.transfer_to(gauze), 1, "Stacking in a full box must consume no extra cells.")
	TEST_ASSERT_EQUAL(spare_gauze.amount, 1, "Excess gauze must stay in the source.")
	TEST_ASSERT_EQUAL(survival_box.storage_stack_amount(spare_gauze, gauze), 0, "Full stacks must not offer a merge.")
	qdel(spare_gauze)
	qdel(survival_box)

	var/obj/item/storage/box/packed_box = new(wearer)
	packed_box.max_storage_space = 10
	for(var/k in 1 to 5)
		new /obj/item/stack/medical/bruise_pack(packed_box)
	var/list/packed_data = packed_box.ui_data(wearer)
	TEST_ASSERT_EQUAL(packed_data["paddingCells"][1], 6, "The first row should end with padding.")
	var/obj/item/last_pack = packed_box.contents[5]
	packed_box.remove_from_storage(last_pack, get_turf(wearer))
	packed_box.ui_data(wearer)
	var/list/returned_run = packed_box.storage_ui_placement(last_pack, null)
	TEST_ASSERT_EQUAL(returned_run[1], 9, "Removing the last pack should reopen adjacent cells 9 and 10.")
	TEST_ASSERT(packed_box.handle_item_insertion(last_pack, TRUE, null), "The removed pack must fit back in the box.")
	packed_data = packed_box.ui_data(wearer)
	TEST_ASSERT_EQUAL(packed_data["cells"][REF(last_pack)], 9, "Reinsertion must restore the original position.")
	qdel(packed_box)

	var/list/stow = list("slot" = pocket["key"], "heldRef" = REF(grip), "pocketOwnerRef" = REF(uniform))
	scanner.w_class = WEIGHT_CLASS_HUGE
	pockets = wearer.pocket_slot_data()
	inventory = backpack.ui_data(wearer)
	TEST_ASSERT(pockets[1]["tooLarge"] && inventory["storeWarning"], "Oversized grabbed items must still be rejected.")
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "pocket", stow, menu))
	TEST_ASSERT(wearer.get_active_hand() == grip, "A failed stow must preserve the grip.")
	scanner.w_class = initial(scanner.w_class)
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "pocket", stow, menu))
	TEST_ASSERT((wearer.l_store == scanner || wearer.r_store == scanner) && !wearer.get_active_hand(), "Pocketing must move the scanner and release the grip.")
	qdel(scanner)

	var/list/targets = wearer.sidebar_storage_targets()
	TEST_ASSERT(length(targets) == 1 && targets[backpack] == "Back", "A plain uniform should not appear among the storage shortcuts.")

	var/obj/item/storage/belt/medical/paramedic/belt = new(wearer)
	TEST_ASSERT(wearer.put_in_active_hand(belt), "Could not hold the paramedic belt.")
	var/list/data = wearer.hud_used.ui_data(wearer)
	var/list/back_slot
	var/list/belt_slot
	for(var/list/entry in data["slots"])
		if(entry["key"] == "back")
			back_slot = entry
	TEST_ASSERT(back_slot && back_slot["storage"], "The body map must open a worn backpack.")
	for(var/list/row in data["slots"])
		if(row["key"] == "belt")
			belt_slot = row
			break
	TEST_ASSERT(belt_slot && belt_slot["equipLabel"] && !belt_slot["blocker"], "The belt slot must offer Equip.")
	var/list/params = list("slot" = "belt", "heldRef" = REF(belt))
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "equip", params, menu))
	TEST_ASSERT(wearer.belt == belt && !wearer.get_active_hand(), "Clicking the belt slot must equip the held belt.")
	params = list("slot" = "belt", "itemRef" = REF(belt))
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "remove", params, menu))
	TEST_ASSERT(!wearer.belt && wearer.get_active_hand() == belt, "The belt must return to the active hand.")
	qdel(belt)

	var/obj/item/auto_cpr/harness = new(wearer)
	var/list/commands = harness.inventory_commands(wearer)
	TEST_ASSERT(("Toggle CPR" in commands) && ("Toggle EPP" in commands), "The harness must expose both inventory actions.")
	TEST_ASSERT(!("Pick Up" in commands), "Ground-only commands should not appear on held items.")
	qdel(harness)

	var/obj/item/storage/pill_bottle/bicaridine/bottle = new(wearer)
	var/list/groups = bottle.storage_ui_groups()
	TEST_ASSERT(length(groups) == 1 && length(groups[groups[1]]) == 7, "The seven stock pills should share one inventory row.")
	var/obj/item/paper/note = new(bottle)
	TEST_ASSERT(length(bottle.storage_ui_groups()) == 2, "A note in the bottle must remain separately accessible.")
	TEST_ASSERT(!length(note.inventory_commands(wearer)), "An item inside a bottle must not expose direct inventory verbs.")
	var/list/bottle_data = bottle.ui_data(wearer)
	TEST_ASSERT(("Switch Gathering Method" in bottle_data["containerCommands"]), "Storage must offer the carried bottle's own verbs.")
	var/list/bottle_cells = bottle_data["cells"]
	var/note_cell = bottle_cells[REF(note)]
	TEST_ASSERT(!isnull(note_cell), "The note must have a storage cell.")
	bottle.tgui_shared_states = list("storageCells" = "{}")
	bottle_data = bottle.ui_data(wearer)
	TEST_ASSERT(bottle_data["cells"][REF(note)] == note_cell, "Client shared state must not rearrange storage.")
	qdel(note)
	qdel(bottle)

	var/obj/item/clothing/accessory/storage/webbing/webbing = new()
	TEST_ASSERT(uniform.can_attach_accessory(webbing), "The uniform must accept webbing.")
	uniform.attach_accessory(null, webbing)
	targets = wearer.sidebar_storage_targets()
	TEST_ASSERT(targets[webbing.hold] == "Uniform", "Attached webbing must open its internal storage from the uniform slot.")
	TEST_ASSERT(webbing.hold in uniform.equipment_storage_targets(), "Equipment must open attached webbing.")
	var/obj/item/storage/internal/garment_pockets = new(uniform)
	var/list/combined = uniform.equipment_storage_targets()
	TEST_ASSERT(length(combined) == 2 && combined[1] == garment_pockets && combined[2] == webbing.hold, "Garment pockets and webbing must both be available, garment first.")
	uniform.remove_accessory(null, webbing)
	combined = uniform.equipment_storage_targets()
	TEST_ASSERT(length(combined) == 1 && combined[1] == garment_pockets, "Removing webbing must leave garment storage intact.")
	qdel(garment_pockets)
	TEST_ASSERT(!length(uniform.equipment_storage_targets()), "An ordinary uniform must return to click-to-remove.")
	targets = wearer.sidebar_storage_targets()
	TEST_ASSERT(!targets[webbing.hold], "Detached webbing must no longer be a valid shortcut.")
	qdel(webbing)

	var/obj/item/clothing/accessory/holster/hip/holster = new()
	TEST_ASSERT(uniform.can_attach_accessory(holster), "The uniform must accept a hip holster.")
	uniform.attach_accessory(null, holster)
	targets = wearer.sidebar_storage_targets()
	TEST_ASSERT(targets[holster] == "Uniform", "An attached hip holster should be a uniform storage shortcut.")
	uniform.remove_accessory(null, holster)
	qdel(holster)
	qdel(uniform)
	qdel(backpack)

/datum/unit_test/equipment_menu/proc/check_layers()
	var/obj/item/clothing/shoes/sneakers/black/shoes = new(wearer)
	var/obj/item/clothing/shoes/magboots/boots = new(wearer)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(shoes, slot_shoes_str), "Could not set up the inner footwear.")
	TEST_ASSERT(wearer.put_in_active_hand(boots), "Could not hold the outer footwear.")
	var/list/data = wearer.hud_used.ui_data(wearer)
	var/list/footwear
	for(var/list/row in data["slots"])
		if(row["key"] == "shoes")
			footwear = row
			break
	TEST_ASSERT(footwear && footwear["equipLabel"] == "Equip", "The menu should offer to wear magboots over shoes.")
	TEST_ASSERT(wearer.shoes == shoes && !boots.shoes, "Reading the menu must not move the inner footwear.")

	var/list/params = list("slot" = "shoes", "itemRef" = footwear["itemRef"], "heldRef" = data["heldRef"])
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "equip", params, menu))
	TEST_ASSERT(wearer.shoes == boots && boots.shoes == shoes && !wearer.get_active_hand(), "Equipping the outer footwear must preserve the inner pair.")
	TEST_ASSERT(!boots.screen_loc, "Worn boots must not reappear on the HUD.")

	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "remove", params, menu))
	TEST_ASSERT(wearer.shoes == boots, "A stale request for the inner footwear must not remove the outer pair.")
	params = list("slot" = "shoes", "itemRef" = REF(boots))
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "remove", params, menu))
	TEST_ASSERT(wearer.get_active_hand() == boots, "Removing the outer footwear must put it in the active hand.")
	TEST_ASSERT(wearer.shoes == shoes, "Removing the outer footwear must restore the inner pair.")
	wearer.drop_item()
	qdel(boots)

	var/obj/item/clothing/ring/material/silver/ring = new(wearer)
	var/obj/item/clothing/gloves/black/gloves = new(wearer)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(ring, slot_gloves_str), "Could not set up the ring.")
	TEST_ASSERT(wearer.put_in_active_hand(gloves), "Could not hold the gloves.")
	params = list("slot" = "gloves", "itemRef" = REF(ring), "heldRef" = REF(gloves))
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "equip", params, menu))
	TEST_ASSERT(wearer.gloves == gloves && gloves.ring == ring, "Equipping gloves must preserve the ring underneath.")
	params = list("slot" = "gloves", "itemRef" = REF(gloves))
	world.push_usr(wearer, CALLBACK(wearer.hud_used, TYPE_PROC_REF(/datum/hud, ui_act), "remove", params, menu))
	TEST_ASSERT(wearer.gloves == ring && wearer.get_active_hand() == gloves, "Removing gloves must leave the ring equipped.")
	return TEST_PASS("Worn layers survive previews and changes in the equipment menu.")

/datum/unit_test/mech_sidebar
	name = "MOB: Cockpit follows its pilot and rejects stale module actions"
	groups = list("mob")

/datum/unit_test/mech_sidebar/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	var/mob/living/heavy_vehicle/premade/ripley/mech = new(T)
	var/mob/living/carbon/human/pilot = new(T)
	mech.hatch_closed = FALSE
	TEST_ASSERT(mech.enter(pilot, TRUE), "Could not enter the power loader.")
	TEST_ASSERT(pilot.piloted_mech() == mech, "The pilot has no cockpit.")
	var/list/data = mech.cockpit_data()
	TEST_ASSERT(!data["sealed"] && length(data["mounts"]) == length(mech.hardpoints), "Incorrect loader controls.")
	var/list/health_sprites = data["healthSprites"]
	for(var/part in list("base", "error", "Head", "Chassis", "Arms", "Legs"))
		TEST_ASSERT(health_sprites[part], "Missing cockpit health sprite for [part].")
	var/obj/item/tool = mech.hardpoints[HARDPOINT_RIGHT_HAND]
	TEST_ASSERT(tool && !tool.screen_loc, "The clamp should be installed without a map HUD slot.")
	var/list/params = list("command" = "mount", "mech" = REF(mech), "tag" = HARDPOINT_RIGHT_HAND, "module" = "stale")
	TEST_ASSERT(!mech.cockpit_action(pilot, params), "A stale module reference was accepted.")
	params["module"] = REF(tool)
	mech.cockpit_action(pilot, params)
	TEST_ASSERT(mech.selected_system == tool, "The clamp was not selected.")
	mech.cockpit_action(pilot, list("command" = "eject", "mech" = REF(mech)))
	TEST_ASSERT(!pilot.piloted_mech() && !(pilot in mech.pilots), "The cockpit remained after ejection.")
	TEST_ASSERT(!mech.cockpit_action(pilot, params), "A former pilot retained control.")
	qdel(pilot)
	qdel(mech)
	return TEST_PASS("Cockpit controls follow the current pilot.")

/datum/unit_test/sidebar_sprite
	name = "MOB: Sidebar caches and invalidates layered thumbnails"
	groups = list("mob")

/datum/unit_test/sidebar_sprite/start_test()
	var/obj/item/pen/item = new
	var/list/plain = hud_sprite(item)
	TEST_ASSERT(length(plain["layers"]) == 1, "Missing base item frame.")
	TEST_ASSERT(hud_sprite(item) == plain, "An unchanged appearance rebuilt its thumbnail.")
	var/image/under = image('icons/hud/mob/screen1_health.dmi', "hardcrit", pixel_x = -2)
	var/image/over = image('icons/hud/mob/screen1_health.dmi', "softcrit", pixel_y = 3)
	item.underlays += under
	item.overlays += over
	var/list/changed = hud_sprite(item)
	var/list/layers = changed["layers"]
	TEST_ASSERT(changed != plain && length(layers) == 3, "Overlay changes did not invalidate the cached thumbnail.")
	TEST_ASSERT(layers[1]["x"] == -2 && layers[3]["y"] == 3, "Thumbnail layer order or offsets changed.")
	TEST_ASSERT(layers[2]["src"] == plain["layers"][1]["src"], "The underlying frame was not reused.")
	item.underlays -= under
	item.overlays -= over
	var/list/restored = hud_sprite(item)
	TEST_ASSERT(json_encode(restored["layers"]) == json_encode(plain["layers"]), "Removed overlays left a stale preview.")
	TEST_ASSERT(hud_sprite(item) == restored, "The restored appearance was not cached.")
	qdel(item)

	var/obj/item/modular_computer/handheld/pda/device = new
	device.enabled = FALSE
	device.update_icon()
	var/list/off = hud_sprite(device)
	TEST_ASSERT(length(off["layers"]) > 1, "The first PDA thumbnail must include its queued screen.")
	device.enabled = TRUE
	device.update_icon()
	var/list/on = hud_sprite(device)
	TEST_ASSERT(on != off && length(on["layers"]) > 1, "Switching the PDA on must replace the cached screen immediately.")
	TEST_ASSERT(hud_sprite(device) == on, "An unchanged PDA must reuse its layered thumbnail.")
	qdel(device)
	TEST_PASS("Layered thumbnails follow appearance changes and reuse unchanged frames.")
	return TRUE

/// Record partial updates without needing a connected DreamSeeker.
/datum/tgui/target_zone_probe
	var/list/zones = list()

/datum/tgui/target_zone_probe/send_update(list/custom_data, force)
	zones += custom_data["zone"]

/datum/unit_test/human_toolbar
	name = "MOB: TGUI toolbar hands off native HUD slots"
	groups = list("mob")

/datum/unit_test/human_toolbar/start_test()
	var/mob/living/carbon/human/H = new(locate(1, 1, 1))
	H.hud_used = new(H)
	H.healths = new
	H.healths.name = "health"
	H.healths.icon = 'icons/hud/mob/screen1_health.dmi'
	H.healths.icon_state = "blank"
	H.healths.overlays += image('icons/hud/mob/screen1_health.dmi', "fullhealth")
	H.hud_used.adding = list()
	H.hud_used.hotkeybuttons = list()
	H.zone_sel = new
	H.hud_used.toolbar = new(H.hud_used)
	. = check_slots(H)
	qdel(H)

/datum/unit_test/human_toolbar/proc/check_slots(mob/living/carbon/human/H)
	var/obj/item/storage/backpack/bag = new(H)
	var/obj/item/pen/pen = new(H)
	TEST_ASSERT(H.equip_to_slot_if_possible(bag, slot_back_str), "Could not equip the test backpack.")
	TEST_ASSERT(H.put_in_active_hand(pen), "Could not equip the test pen.")
	H.hud_used.toolbar.set_active(TRUE)
	TEST_ASSERT(H.healths.invisibility == INVISIBILITY_ABSTRACT, "Vitals still drawn on the map.")
	var/datum/tgui/target_zone_probe/probe = new(H, H.hud_used.toolbar, "HumanToolbar")
	H.hud_used.toolbar.open_uis = list(probe)
	H.zone_sel.set_selected_zone(BP_R_ARM, H)
	H.zone_sel.set_selected_zone(BP_R_ARM, H)
	H.zone_sel.set_selected_zone(BP_R_HAND, H)
	var/atom/movable/screen/zone_sel/mirror = new
	mirror.set_selected_zone(BP_HEAD, H)
	qdel(mirror)
	H.hud_used.toolbar.open_uis = null
	var/list/zones = probe.zones
	qdel(probe)
	TEST_ASSERT(length(zones) == 2 && zones[1] == BP_R_ARM && zones[2] == BP_R_HAND, "The doll should receive each new player target immediately and ignore mirrored selectors.")
	var/list/baseline = H.hud_used.toolbar.health_doll_data(H.healths)
	TEST_ASSERT(H.hud_used.toolbar.health_doll_data(H.healths) == baseline, "Unchanged health doll rebuilt its sprite.")
	H.healths.overlays.Cut()
	H.healths.overlays += image('icons/hud/mob/screen1_health.dmi', "hardcrit")
	var/list/critical = H.hud_used.toolbar.health_doll_data(H.healths)
	TEST_ASSERT(baseline["sprite"] && isnull(baseline["indicator"]) && critical["indicator"] == "hardcrit", "The sidebar should omit the full-health badge and retain the critical indicator.")
	H.healths.icon = 'icons/ss13_32.png'
	H.healths.overlays += image('icons/ss13_32.png')
	var/list/with_window_icon = H.hud_used.toolbar.health_doll_data(H.healths)
	TEST_ASSERT(with_window_icon["sprite"] == critical["sprite"], "The native control's base icon and unrelated overlays must stay out of the sidebar doll.")
	TEST_ASSERT(isnull(pen.screen_loc) && isnull(bag.screen_loc), "Migrated items still drawn on the map HUD.")
	TEST_ASSERT(H.get_active_hand() == pen && H.back == bag, "Switching renderers changed inventory.")
	H.hud_used.toolbar.set_active(FALSE)
	TEST_ASSERT(isnull(pen.screen_loc) && isnull(bag.screen_loc), "Closing the toolbar restored native inventory controls.")
	TEST_ASSERT(H.get_active_hand() == pen && H.back == bag, "Closing the toolbar changed inventory.")
	return TEST_PASS("Toolbar preserves inventory without native slots.")

/datum/unit_test/sidebar_without_buttons
	name = "MOB: Sidebar state and actions work without native buttons"
	groups = list("mob")

/datum/unit_test/sidebar_without_buttons/start_test()
	var/turf/T = locate(1, 1, 1)
	var/mob/living/carbon/human/H = new(T)
	H.hud_used = new(H)
	var/datum/hud/hud = H.hud_used
	hud.vital_states = list("oxygen" = "oxy0")
	hud.adding = list()
	hud.hotkeybuttons = list()
	hud.toolbar = new(hud)
	hud.rebuild_hands()
	TEST_ASSERT(!length(hud.hand_hud_objects), "Sidebar allocated native hand slots.")
	TEST_ASSERT(hud.set_vital("oxygen", "oxy1") && hud.vital_states["oxygen"] == "oxy1", "Oxygen updates require a native indicator.")
	TEST_ASSERT(!hud.set_vital("oxygen", "oxy1") && !hud.set_vital("unknown", "oxy0"), "Unchanged or unsupported indicators triggered an update.")
	H.set_hud_status("bleeding", TRUE, "Test message")
	var/list/statuses = hud.toolbar.status_data(H)
	TEST_ASSERT(length(statuses) && statuses[1]["description"] == "Test message", "Status missing without an overlay.")
	H.set_hud_status("bleeding", FALSE)
	TEST_ASSERT(!length(H.hud_status_messages), "Cleared status still present.")
	H.m_intent = M_WALK
	H.change_movement_intent()
	TEST_ASSERT(H.m_intent == M_RUN && !hud.move_intent, "Could not change movement without a button.")
	H.a_intent_change(I_GRAB)
	TEST_ASSERT(H.a_intent == I_GRAB && !hud.action_intent, "Could not change intent without a button.")

	var/obj/item/organ/internal/augment/phoronic/ftlcast/implant = new(T)
	implant.forceMove(H)
	H.handle_actions()
	TEST_ASSERT(implant.action && !implant.action.button, "Expected a phoronic action without a native HUD button.")
	implant.independent_recharge_until = world.time + 15 SECONDS
	var/list/countdown = implant.action.get_button_status()
	TEST_ASSERT(countdown?["label"] == "0:15" && countdown["dim"], "Missing augment recharge countdown.")
	implant.transmitted = TRUE
	var/list/implant_entry
	for(var/list/entry in hud.toolbar.item_action_data(H))
		if(entry["ref"] == REF(implant.action))
			implant_entry = entry
			break
	TEST_ASSERT(implant_entry && implant_entry["status"]?["label"] == "SPENT", "Spent status must override the recharge countdown.")
	implant.forceMove(T)
	H.handle_actions()
	TEST_ASSERT(!(implant.action in H.actions), "Removed augment action stayed on the sidebar.")
	qdel(implant)
	qdel(H)

	var/mob/living/silicon/robot/R = new(T)
	R.hud_used = new(R)
	var/datum/mob_sidebar/sidebar = new(R.hud_used)
	var/obj/item/gripper/tool = new(R)
	R.module_state_1 = tool
	R.select_module(1)
	TEST_ASSERT(R.module_active == tool, "Robot selection depended on native slots.")
	var/slot_count = 0
	for(var/list/row in sidebar.sidebar_buttons(R))
		if(row["group"] == "Module slots")
			slot_count++
			if(row["name"] == "Slot 1")
				TEST_ASSERT(row["active"] && row["value"] == tool.name, "Sidebar lost the selected module.")
	TEST_ASSERT_EQUAL(slot_count, 3, "Sidebar did not include all module slots.")
	R.deselect_module(1)
	TEST_ASSERT(!R.module_active, "Could not deselect the active module.")
	qdel(sidebar)
	qdel(R)
	return TEST_PASS("Sidebar gameplay works independently of the native buttons.")

/datum/unit_test/sidebar_species_inventory
	name = "MOB: Sidebar shows species grips and chassis storage"
	groups = list("mob")

/datum/unit_test/sidebar_species_inventory/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	for(var/species_name in list(SPECIES_TAJARA, SPECIES_VAURCA_WORKER, SPECIES_VAURCA_BREEDER, SPECIES_IPC_G1))
		var/mob/living/carbon/human/user = new(T, species_name)
		var/expected = species_name == SPECIES_IPC_G1 ? 2 : (species_name == SPECIES_TAJARA ? 3 : 4)
		TEST_ASSERT_EQUAL(length(user.sidebar_hands()), expected, "Wrong sidebar hand count for [species_name].")
		for(var/slot in user.held_item_slots)
			TEST_ASSERT(user.select_held_item_slot(slot), "Could not select [slot] on [species_name].")
			var/list/active = list()
			for(var/list/row in user.sidebar_hands())
				if(row["state"] == "hand_active")
					active += row["key"]
				TEST_ASSERT_EQUAL(row["restricted"], !user.can_fine_manipulate(row["key"]), "Wrong grip restrictions on [species_name].")
			TEST_ASSERT(length(active) == 1 && active[1] == slot, "Wrong selected grip on [species_name].")
		if(species_name == SPECIES_IPC_G1)
			var/obj/item/hatch = user.internal_organs_by_name[BP_INTERNAL_STORAGE]
			TEST_ASSERT(hatch && (hatch in user.sidebar_storage_targets()), "Missing G1 chassis shortcut.")
		qdel(user)
	TEST_PASS("Species inventory appears in the sidebar.")
	return TRUE

/datum/unit_test/hand_slot_lifecycle
	name = "MOB: Hand slots preserve equipment and survive removal"
	groups = list("mob")

/datum/unit_test/hand_slot_lifecycle/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/obj/item/item = new(T)
	TEST_ASSERT(user.put_in_active_hand(item), "Could not equip the test item.")
	var/slot = user.get_active_held_item_slot()
	var/datum/inventory_slot/original_slot = user.held_item_slots[slot]
	user.add_held_item_slot(slot, original_slot.ui_loc, original_slot.overlay_slot, original_slot.ui_label)
	TEST_ASSERT_EQUAL(user.held_item_slots[slot], original_slot, "Registering a hand twice replaced its inventory datum.")
	TEST_ASSERT_EQUAL(user.get_active_hand(), item, "Registering a hand twice lost the held item.")
	TEST_ASSERT_NULL(user.get_bp_holding(null), "An empty hand lookup matched a real hand.")
	TEST_ASSERT_NULL(user.get_inventory_slot(null), "An empty inventory lookup returned a real slot.")

	user.remove_held_item_slot(slot)
	TEST_ASSERT_EQUAL(item.loc, T, "Removing an occupied hand did not drop its item.")
	TEST_ASSERT_NOTEQUAL(user.get_active_held_item_slot(), slot, "The removed hand remained selected.")
	for(var/remaining_slot in user.held_item_slots.Copy())
		user.remove_held_item_slot(remaining_slot)
	user.swap_hand()
	TEST_ASSERT_NULL(user.get_active_held_item_slot(), "A handless mob retained a selected hand.")
	TEST_ASSERT(!length(user.get_held_items()), "A removed hand still held an item.")
	qdel(item)
	qdel(user)
	TEST_PASS("Duplicate registration and removing the final hand preserve inventory invariants.")
	return TRUE

/datum/unit_test/grab_failed_throw
	name = "MOB: Failed grab throws preserve both grips"
	groups = list("mob")

/datum/unit_test/grab_failed_throw/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/mob/living/carbon/human/victim = new(T)
	var/obj/item/other_target = new(T)
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/neck)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the first grip.")
	var/obj/item/grab/other_grip = user.make_grab(other_target, /singleton/grab/simple, defer_hand = TRUE)
	TEST_ASSERT(!QDELETED(other_grip), "An occupied active hand prevented using a free inactive hand.")
	victim.mass = user.get_lift_capacity() * 100
	user.throw_item(T)
	TEST_ASSERT(!QDELETED(grip) && user.is_holding(grip), "A failed throw released the victim.")
	TEST_ASSERT(!QDELETED(other_grip) && user.is_holding(other_grip), "A failed throw released an unrelated grip.")
	qdel(grip)
	qdel(other_grip)
	qdel(other_target)
	qdel(victim)
	qdel(user)
	TEST_PASS("A victim exceeding lift capacity is kept in the original grip.")
	return TRUE

/datum/unit_test/grab_action_ownership
	name = "MOB: Grab actions require ownership and the original target"
	groups = list("mob")

/datum/unit_test/grab_action_ownership/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/mob/living/carbon/human/victim = new(T)
	var/mob/living/carbon/human/bystander = new(T)
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/aggressive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the test grip.")
	var/version = grip.state_version
	var/zone = grip.target_zone
	TEST_ASSERT(grip.action_is_valid(user, victim, version, zone), "The original grip was invalid.")
	TEST_ASSERT(!grip.action_is_valid(bystander, victim, version, zone), "A bystander could use someone else's grip.")
	grip.target_zone = BP_HEAD
	TEST_ASSERT(!grip.action_is_valid(user, victim, version, zone), "Changing body parts did not invalidate the pending action.")
	grip.target_zone = zone
	grip.transfer(/singleton/grab/normal/passive)
	grip.transfer(/singleton/grab/normal/aggressive)
	TEST_ASSERT(!grip.action_is_valid(user, victim, version, zone), "Leaving and returning to a grab state revived a stale action.")
	qdel(grip)
	qdel(bystander)
	qdel(victim)
	qdel(user)
	TEST_PASS("Grab ownership, target changes, and state transitions invalidate stale actions.")
	return TRUE

/datum/unit_test/grab_choking_isolation
	name = "MOB: Choking state is isolated between grabs"
	groups = list("mob")

/datum/unit_test/grab_choking_isolation/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/first_user = new(T)
	var/mob/living/carbon/human/first_victim = new(T)
	var/mob/living/carbon/human/second_user = new(T)
	var/mob/living/carbon/human/second_victim = new(T)
	var/obj/item/grab/first = first_user.make_grab(first_victim, /singleton/grab/normal/kill)
	var/obj/item/grab/second = second_user.make_grab(second_victim, /singleton/grab/normal/kill)
	TEST_ASSERT(!QDELETED(first) && !QDELETED(second), "Could not establish both choking grips.")
	first_victim.set_stat(UNCONSCIOUS)
	second_victim.set_stat(UNCONSCIOUS)
	first.process()
	second.process()
	TEST_ASSERT(first_victim.getOxyLoss() > 0, "The first grip did not apply choking damage.")
	TEST_ASSERT(second_victim.getOxyLoss() > 0, "The first grip prevented the second grip from applying choking damage.")
	TEST_ASSERT(!first.choking && !second.choking, "An unconscious victim permanently locked the choking timer.")
	qdel(first)
	qdel(second)
	qdel(first_victim)
	qdel(second_victim)
	qdel(first_user)
	qdel(second_user)
	TEST_PASS("Concurrent grips and unconscious victims do not share or latch choking state.")
	return TRUE

/datum/unit_test/grab_state_lifecycle
	name = "MOB: Grab transitions refresh movement and restraint immediately"
	groups = list("mob")

/datum/unit_test/grab_state_lifecycle/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/mob/living/carbon/human/victim = new(T)
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the passive grip.")
	victim.weakened = 2
	victim.update_canmove()
	TEST_ASSERT(!victim.canmove && victim.lying, "A passive grip bypassed knockdown and movement restrictions.")
	victim.weakened = 0
	victim.resting = FALSE
	victim.update_canmove()
	TEST_ASSERT(victim.canmove && !victim.lying, "A passive grip preserved stale knockdown effects.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/neck), "Could not enter a chokehold.")
	TEST_ASSERT(victim.restrained() && !victim.canmove, "A chokehold did not immediately restrain the victim.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/passive), "Could not relax the grip.")
	TEST_ASSERT(!victim.restrained() && victim.canmove, "Relaxing the grip left stale restraint or movement restrictions.")
	grip.transfer(/singleton/grab/normal/aggressive)
	TEST_ASSERT(!victim.canmove, "An aggressive grip did not stop movement immediately.")
	qdel(grip)
	TEST_ASSERT(victim.canmove && !victim.restrained(), "Releasing the grip did not immediately restore movement.")
	TEST_ASSERT(!length(victim.grabbed_by), "The released grip remained in the victim's incoming grips.")
	qdel(victim)
	qdel(user)
	TEST_PASS("Passive grips preserve natural posture and restrictive grips update immediately on entry and exit.")
	return TRUE

/datum/unit_test/grab_chain_cycles
	name = "MOB: Grab target traversal handles cycles and explicit empty lists"
	groups = list("mob")

/datum/unit_test/grab_chain_cycles/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/test/first = new(T)
	var/mob/living/test/second = new(T)
	// Construct the malformed cycle directly: normal interaction checks reject reciprocal grappling.
	var/obj/item/grab/first_grip = new(first, second, /singleton/grab/simple)
	var/obj/item/grab/second_grip = new(second, first, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(first_grip) && !QDELETED(second_grip), "Could not construct the cyclic fixture.")
	var/list/targets = first.get_grab_targets()
	TEST_ASSERT_EQUAL(length(targets), 2, "Cyclic traversal failed to return each target exactly once.")
	TEST_ASSERT((first in targets) && (second in targets), "Cyclic traversal missed a target.")
	targets = first.get_grab_targets(grabs = list())
	TEST_ASSERT(!length(targets), "An explicitly empty grip list was replaced with active grips.")
	qdel(first_grip)
	qdel(second_grip)
	qdel(first)
	qdel(second)
	TEST_PASS("Grab target traversal terminates at cycles and respects an explicit empty grip list.")
	return TRUE

/datum/unit_test/grab_participant_deletion
	name = "MOB: Deleting a grabbed participant releases the occupied hand"
	groups = list("mob")

/datum/unit_test/grab_participant_deletion/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/obj/item/target = new(T)
	var/obj/item/grab/grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not grab the test item.")
	qdel(target)
	TEST_ASSERT(QDELETED(grip), "Deleting the target left its grip alive until a later life tick.")
	TEST_ASSERT_NULL(user.get_active_hand(), "Deleting the target left a phantom grip in the hand.")
	TEST_ASSERT(!length(user.get_active_grabs()), "The deleted grip was still reported as active.")
	target = new(T)
	grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the owner-deletion fixture.")
	qdel(user)
	TEST_ASSERT(QDELETED(grip), "Deleting the grabber left the grip alive.")
	TEST_ASSERT(!QDELETED(target) && !length(target.grabbed_by), "Deleting the grabber destroyed its target or left a stale incoming grip.")
	qdel(target)
	TEST_PASS("Participant deletion immediately releases the hand and removes the active grip.")
	return TRUE

/datum/unit_test/grab_stale_resistance
	name = "MOB: Old resistance callbacks cannot break a retargeted grip"
	groups = list("mob")

/datum/unit_test/grab_stale_resistance/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/mob/living/carbon/human/victim = new(T)
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the passive grip.")
	var/version = grip.state_version
	var/zone = grip.target_zone
	grip.on_target_change(null, zone, BP_HEAD)
	grip.on_target_change(null, BP_HEAD, zone)
	victim.mob_strength = 100 // Ensure a current resistance attempt succeeds deterministically.
	grip.handle_resist(version)
	TEST_ASSERT(!QDELETED(grip), "A stale resistance callback affected the retargeted grip.")
	TEST_ASSERT(!grip.action_is_valid(user, victim, version, zone), "Returning to the old body part revived a stale action.")
	grip.handle_resist()
	TEST_ASSERT(QDELETED(grip), "A current resistance attempt did not release the grip.")
	qdel(victim)
	qdel(user)
	TEST_PASS("Retargeting invalidates old callbacks without preventing current resistance attempts.")
	return TRUE

/datum/unit_test/grab_carry_lifecycle
	name = "MOB: Carry entry and exit own both grips and buckle links"
	groups = list("mob")

/datum/unit_test/grab_carry_lifecycle/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/mob/living/carbon/human/victim = new(T)
	victim.mass = 1
	TEST_ASSERT(!user.buckle(victim), "An ordinary mob could buckle a passenger without carry grips.")
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/aggressive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the aggressive grip.")
	TEST_ASSERT(grip.complete_fireman_carry(), "A valid two-hand carry failed its buckle permission check.")
	TEST_ASSERT_EQUAL(victim.buckled_to, user, "The passenger did not buckle to the carrier.")
	TEST_ASSERT_EQUAL(user.buckled, victim, "The carrier did not record the passenger.")
	TEST_ASSERT_EQUAL(length(user.get_held_items()), 2, "The carry did not occupy both hands.")
	TEST_ASSERT_EQUAL(length(user.get_active_grabs()), 1, "The supporting hand was counted as a separate grab.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/passive), "Could not relax the carry grip.")
	TEST_ASSERT_NULL(victim.buckled_to, "Leaving the carry left the passenger buckled.")
	TEST_ASSERT_NULL(user.buckled, "Leaving the carry left a phantom passenger on the carrier.")
	TEST_ASSERT_EQUAL(length(user.get_active_grabs()), 1, "Leaving the carry did not release its support hand.")
	TEST_ASSERT(user.is_holding(grip) && victim.canmove, "Leaving the carry destroyed the main grip or retained movement restrictions.")
	qdel(grip)
	qdel(victim)
	qdel(user)
	TEST_PASS("A carry requires both hand grips and releases its support grip and buckle when relaxed.")
	return TRUE

// Extra slots exist only in this fixture; playable species keep their current hand counts.
/mob/living/carbon/human/reservation_test/has_organ_for_slot(slot)
	if(slot == "test_hand_3" || slot == "test_hand_4")
		return TRUE
	return ..()

/obj/item/reservation_test
	var/support_losses = 0

/obj/item/reservation_test/on_support_lost()
	support_losses++

/datum/unit_test/hand_reservation_isolation
	name = "MOB: Supporting hands release only their own item"
	groups = list("mob")

/datum/unit_test/hand_reservation_isolation/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/reservation_test/user = new(T)
	user.add_held_item_slot("test_hand_3", ui_lhand, BP_L_HAND, "3")
	user.add_held_item_slot("test_hand_4", ui_rhand, BP_R_HAND, "4")
	var/obj/item/reservation_test/first = new(T)
	var/obj/item/reservation_test/second = new(T)
	TEST_ASSERT(user.put_in_active_hand(first), "Could not hold the first item.")
	TEST_ASSERT(first.reserve_support_hand(user), "Could not reserve the first support hand.")
	TEST_ASSERT(user.equip_to_slot_if_possible(second, "test_hand_3"), "Could not hold the second item.")
	TEST_ASSERT(second.reserve_support_hand(user), "Could not reserve the second support hand.")
	var/obj/item/offhand/second_support = second.hand_reservation.support
	user.drop_from_inventory(first.hand_reservation.support)
	TEST_ASSERT_NULL(first.hand_reservation, "Dropping the support left the first reservation active.")
	TEST_ASSERT_EQUAL(first.support_losses, 1, "Support loss did not notify exactly its owning item.")
	TEST_ASSERT(second.hand_reservation && user.is_holding(second_support), "Dropping one support released the other item's hand.")
	TEST_ASSERT_EQUAL(second.support_losses, 0, "The unrelated item was notified about support loss.")
	var/second_support_slot = second.hand_reservation.support_slot
	user.remove_held_item_slot(second_support_slot)
	TEST_ASSERT_NULL(second.hand_reservation, "Losing the supporting hand left its reservation active.")
	TEST_ASSERT_EQUAL(second.support_losses, 1, "Losing the supporting hand did not notify its owner.")
	qdel(first)
	qdel(second)
	qdel(user)
	TEST_PASS("Each support belongs to one item, including when the supporting limb is removed.")
	return TRUE

/datum/unit_test/hand_reservation_failure
	name = "MOB: Failed support reservations preserve inventory"
	groups = list("mob")

/datum/unit_test/hand_reservation_failure/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/obj/item/reservation_test/item = new(T)
	var/obj/item/blocker = new(T)
	TEST_ASSERT(user.put_in_active_hand(item) && user.put_in_inactive_hand(blocker), "Could not fill the hands.")
	TEST_ASSERT(!item.reserve_support_hand(user), "A reservation succeeded without a free hand.")
	TEST_ASSERT_NULL(item.hand_reservation, "A failed reservation left ownership behind.")
	TEST_ASSERT(user.is_holding(item) && user.is_holding(blocker), "A failed reservation changed held items.")
	TEST_ASSERT_EQUAL(item.support_losses, 0, "A failed reservation invoked support-loss behavior.")
	qdel(blocker)
	TEST_ASSERT(item.reserve_support_hand(user), "A reservation failed after freeing the supporting hand.")
	var/obj/item/offhand/support = item.hand_reservation.support
	qdel(item)
	TEST_ASSERT(QDELETED(support), "Deleting the main item left a supporting grip behind.")
	TEST_ASSERT(!length(user.get_held_items()), "Deleting the main item left a phantom held item.")
	var/obj/item/reservation_test/pending = new(T)
	TEST_ASSERT(pending.reserve_support_hand(user, allow_unheld = TRUE), "Could not reserve a pending pickup.")
	TEST_ASSERT(!pending.hand_reservation.validate(), "An abandoned pickup retained its supporting hand.")
	TEST_ASSERT_NULL(pending.hand_reservation, "An abandoned pickup left ownership behind.")
	TEST_ASSERT(!length(user.get_held_items()), "An abandoned pickup left a phantom support item.")
	qdel(pending)
	qdel(user)
	TEST_PASS("Failed reservations preserve inventory, aborted pickups roll back, and primary deletion releases support.")
	return TRUE

/datum/unit_test/package_support_loss
	name = "MOB: Losing package support drops the package"
	groups = list("mob")

/datum/unit_test/package_support_loss/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/obj/item/package/delivery/package = new(T)
	TEST_ASSERT(user.put_in_active_hand(package) && package.wield(user), "Could not wield the held package.")
	user.drop_from_inventory(package.hand_reservation.support)
	TEST_ASSERT_EQUAL(package.loc, T, "An unsupported package remained held in one hand.")
	TEST_ASSERT_NULL(package.hand_reservation, "The dropped package retained a reservation.")
	TEST_ASSERT(!length(user.get_held_items()), "Dropping package support left a phantom hand item.")
	qdel(package)
	qdel(user)
	TEST_PASS("Packages cannot remain held after their supporting grip is lost.")
	return TRUE

/datum/unit_test/carry_reservation_cleanup
	name = "MOB: Carry cleanup releases both hands and the passenger"
	groups = list("mob")

/datum/unit_test/carry_reservation_cleanup/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	for(var/release_mode in list("drop_main", "drop_support", "lose_main_hand", "lose_support_hand", "delete_support", "delete_passenger", "delete_carrier", "unbuckle"))
		var/mob/living/carbon/human/user = new(T)
		var/mob/living/carbon/human/victim = new(T)
		victim.mass = 1
		var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/aggressive)
		TEST_ASSERT(!QDELETED(grip) && grip.complete_fireman_carry(), "Could not establish the [release_mode] carry fixture.")
		var/datum/hand_reservation/R = grip.hand_reservation
		var/obj/item/offhand/support = R.support
		TEST_ASSERT(grip.complete_fireman_carry(), "Rechecking an established carry failed.")
		TEST_ASSERT_EQUAL(grip.hand_reservation, R, "Rechecking the carry replaced its reservation.")
		switch(release_mode)
			if("drop_main")
				user.drop_from_inventory(grip)
			if("drop_support")
				user.drop_from_inventory(support)
			if("lose_main_hand")
				user.remove_held_item_slot(R.primary_slot)
			if("lose_support_hand")
				user.remove_held_item_slot(R.support_slot)
			if("delete_support")
				qdel(support)
			if("delete_passenger")
				qdel(victim)
			if("delete_carrier")
				qdel(user)
			if("unbuckle")
				user.unbuckle()
				grip.process()
		TEST_ASSERT(QDELETED(grip) && QDELETED(support) && QDELETED(R), "[release_mode] left a grip or reservation alive.")
		TEST_ASSERT(isnull(grip?.loc) && isnull(support?.loc), "[release_mode] moved a deleted grip back into the world.")
		if(!QDELETED(user))
			TEST_ASSERT_NULL(user.buckled, "[release_mode] left a phantom passenger.")
			TEST_ASSERT(!length(user.get_held_items()), "[release_mode] left a phantom hand item.")
		if(!QDELETED(victim))
			TEST_ASSERT_NULL(victim.buckled_to, "[release_mode] left the passenger buckled.")
			TEST_ASSERT(!length(victim.grabbed_by) && victim.canmove, "[release_mode] left stale restraint or movement effects.")
		qdel(user)
		qdel(victim)
	TEST_PASS("Carry grips, reservations, and buckle links clean up after drops, limb loss, deletion, or unbuckling.")
	return TRUE

/mob/living/carbon/human/carry_buckle_failure/buckle(atom/movable/buckling_atom, mob/user)
	return FALSE

/datum/unit_test/carry_reservation_rollback
	name = "MOB: Failed carries preserve the previous grip and inventory"
	groups = list("mob")

/datum/unit_test/carry_reservation_rollback/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/carry_buckle_failure/user = new(T)
	var/mob/living/carbon/human/victim = new(T)
	victim.mass = 1
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/aggressive)
	var/obj/item/blocker = new(T)
	TEST_ASSERT(!QDELETED(grip) && user.put_in_inactive_hand(blocker), "Could not establish the blocked carry fixture.")
	var/singleton/grab/original_state = grip.current_grab
	var/version = grip.state_version
	TEST_ASSERT(!grip.complete_fireman_carry(), "A carry succeeded with both hands occupied.")
	TEST_ASSERT_EQUAL(grip.state_version, version, "A failed hand reservation changed the grab state.")
	TEST_ASSERT(user.is_holding(grip) && user.is_holding(blocker), "A failed carry changed the held items.")
	qdel(blocker)
	TEST_ASSERT(!grip.complete_fireman_carry(), "The forced buckle failure unexpectedly succeeded.")
	TEST_ASSERT_EQUAL(grip.current_grab, original_state, "A buckle failure did not restore the original grip.")
	TEST_ASSERT_NULL(grip.hand_reservation, "A buckle failure left the supporting hand reserved.")
	TEST_ASSERT_EQUAL(length(user.get_held_items()), 1, "A buckle failure lost the main grip or left a support item.")
	TEST_ASSERT_NULL(victim.buckled_to, "A failed carry left the passenger buckled.")
	TEST_ASSERT(!victim.lying, "A failed carry left the passenger in a forced carrying pose.")
	qdel(grip)
	qdel(victim)
	qdel(user)
	TEST_PASS("Failed reservations preserve the original grip and failed buckling rolls back the carry state.")
	return TRUE

/datum/unit_test/carry_reservation_isolation
	name = "MOB: Releasing a carry preserves unrelated item reservations"
	groups = list("mob")

/datum/unit_test/carry_reservation_isolation/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/reservation_test/user = new(T)
	user.add_held_item_slot("test_hand_3", ui_lhand, BP_L_HAND, "3")
	user.add_held_item_slot("test_hand_4", ui_rhand, BP_R_HAND, "4")
	var/mob/living/carbon/human/victim = new(T)
	victim.mass = 1
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/aggressive)
	TEST_ASSERT(!QDELETED(grip) && grip.complete_fireman_carry(), "Could not establish the carry fixture.")
	var/obj/item/reservation_test/item = new(T)
	TEST_ASSERT(user.equip_to_slot_if_possible(item, user.get_empty_hand_slot()), "Could not equip the independent item.")
	TEST_ASSERT(item.reserve_support_hand(user), "Could not reserve the independent item's supporting hand.")
	var/obj/item/offhand/other_support = item.hand_reservation.support
	user.drop_from_inventory(grip.hand_reservation.support)
	TEST_ASSERT(QDELETED(grip) && !victim.buckled_to, "Releasing carry support left the passenger carried.")
	TEST_ASSERT(item.hand_reservation && user.is_holding(item) && user.is_holding(other_support), "Releasing the carry changed the unrelated reservation.")
	TEST_ASSERT_EQUAL(item.support_losses, 0, "The unrelated item received a support-loss callback.")
	qdel(item)
	qdel(victim)
	qdel(user)
	TEST_PASS("Carry cleanup releases only the supporting hand owned by that carry.")
	return TRUE

/mob/living/carbon/human/carry_movement_test
	var/carry_moves = 0

/mob/living/carbon/human/carry_movement_test/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(old_loc != loc)
		carry_moves++

/datum/unit_test/carry_scripted_movement
	name = "MOB: Carries follow scripted relocation once and release on container entry"
	groups = list("mob")

/datum/unit_test/carry_scripted_movement/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/turf/destination = get_step(get_step(T, EAST), EAST)
	TEST_ASSERT(destination, "No destination is available.")
	var/mob/living/carbon/human/user = new(T)
	var/mob/living/carbon/human/carry_movement_test/victim = new(T)
	victim.mass = 1
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/aggressive)
	TEST_ASSERT(!QDELETED(grip) && grip.complete_fireman_carry(), "Could not establish the movement fixture.")
	victim.carry_moves = 0
	user.forceMove(destination)
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "A scripted relocation broke the carry.")
	TEST_ASSERT_EQUAL(victim.loc, destination, "The passenger stayed behind after a scripted relocation.")
	TEST_ASSERT_EQUAL(victim.carry_moves, 1, "The passenger was moved more than once.")
	user.handle_grabs_after_move(T, EAST, user.glide_size)
	TEST_ASSERT_EQUAL(victim.carry_moves, 1, "Client follow-up moved an already attached passenger again.")
	var/obj/container = new(destination)
	user.forceMove(container)
	TEST_ASSERT(QDELETED(grip) && !length(user.get_held_items()), "Entering a container left the carry or supporting hand active.")
	TEST_ASSERT_NULL(victim.buckled_to, "Entering a container left the passenger buckled.")
	TEST_ASSERT_EQUAL(victim.loc, destination, "The passenger was moved into the carrier's container.")
	qdel(victim)
	qdel(user)
	qdel(container)
	TEST_PASS("Scripted movement keeps the passenger attached once, and container entry releases both hands.")
	return TRUE

/obj/item/grab_movement_test
	var/follow_moves = 0

/obj/item/grab_movement_test/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(old_loc != loc)
		follow_moves++

/obj/grab_movement_blocker
	density = TRUE
	anchored = TRUE

/datum/unit_test/grab_vertical_movement
	name = "MOB: Vertical grabs follow once, respect obstacles, and handle chains"
	groups = list("mob")
	map_path = list("runtime")
	var/list/movement_test_atoms

/datum/unit_test/grab_vertical_movement/start_test()
	var/turf/lower
	var/turf/upper
	for(var/z_level in 1 to world.maxz)
		lower = locate(world.maxx - 3, world.maxy - 3, z_level)
		upper = GET_TURF_ABOVE(lower)
		if(upper)
			break
	TEST_ASSERT(upper, "No connected decks are available.")
	var/turf/side_lower = get_step(lower, EAST)
	var/turf/side_upper = GET_TURF_ABOVE(side_lower)
	TEST_ASSERT(side_upper, "No neighboring vertical crossing is available.")
	// East-facing stairs also open the tile above their western bound.
	var/turf/west_upper = GET_TURF_ABOVE(get_step(lower, WEST))
	var/list/original_types = list(lower.type, upper.type, side_lower.type, side_upper.type, west_upper.type)
	lower = lower.ChangeTurf(/turf/space)
	upper = upper.ChangeTurf(/turf/space)
	side_lower = side_lower.ChangeTurf(/turf/space)
	side_upper = side_upper.ChangeTurf(/turf/space)
	movement_test_atoms = list()
	// Always clean up and restore the test turfs, even when an assertion fails.
	var/result = check_movement(lower, upper, side_lower, side_upper)
	for(var/atom/movable/AM as anything in movement_test_atoms)
		if(!QDELETED(AM))
			qdel(AM)
	movement_test_atoms = null
	lower.ChangeTurf(original_types[1])
	upper.ChangeTurf(original_types[2])
	side_lower.ChangeTurf(original_types[3])
	side_upper.ChangeTurf(original_types[4])
	west_upper.ChangeTurf(original_types[5])
	if(result)
		TEST_PASS("Vertical following runs once per target, respects both turfs and obstacles, and terminates at cycles.")
	return result

/datum/unit_test/grab_vertical_movement/proc/check_movement(turf/lower, turf/upper, turf/side_lower, turf/side_upper)
	var/mob/living/carbon/human/user = new(lower)
	var/obj/item/grab_movement_test/target = new(side_lower)
	movement_test_atoms += list(user, target)
	var/obj/item/grab/grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the vertical grip.")
	// Raw construction permits two grips on one target to exercise movement deduplication.
	var/obj/item/grab/other_grip = new(user, target, /singleton/grab/simple, TRUE)
	TEST_ASSERT(!QDELETED(other_grip), "Could not construct the duplicate-target fixture.")
	target.follow_moves = 0
	TEST_ASSERT(user.Move(upper, UP), "The ordinary upward Move() failed.")
	TEST_ASSERT_EQUAL(target.loc, side_upper, "The dragged target did not follow upwards.")
	TEST_ASSERT_EQUAL(target.follow_moves, 1, "Two grips moved their shared target twice.")
	TEST_ASSERT(!QDELETED(grip) && !QDELETED(other_grip), "Vertical following released a valid grip before its target arrived.")
	user.forceMove(lower)
	TEST_ASSERT_EQUAL(target.loc, side_lower, "The dragged target did not follow downwards.")
	TEST_ASSERT_EQUAL(target.follow_moves, 2, "The downward crossing moved its target more than once.")
	qdel(other_grip)

	side_upper = side_upper.ChangeTurf(/turf/simulated/floor)
	user.forceMove(upper)
	TEST_ASSERT_EQUAL(target.loc, side_lower, "The target passed through a solid destination floor.")
	TEST_ASSERT(QDELETED(grip) && !length(user.get_held_items()), "A blocked destination did not release the grip.")
	target.forceMove(side_upper)
	grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the blocked-source fixture.")
	user.forceMove(lower)
	TEST_ASSERT_EQUAL(target.loc, side_upper, "The target passed down through its solid source floor.")
	TEST_ASSERT(QDELETED(grip), "A blocked source did not release the grip.")

	side_upper = side_upper.ChangeTurf(/turf/space)
	target.forceMove(side_lower)
	grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the obstacle fixture.")
	var/obj/grab_movement_blocker/blocker = new(side_upper)
	movement_test_atoms += blocker
	user.forceMove(upper)
	TEST_ASSERT_EQUAL(target.loc, side_lower, "The target passed through a destination obstacle.")
	TEST_ASSERT(QDELETED(grip), "A destination obstacle left the blocked grip active.")
	qdel(blocker)
	user.forceMove(lower)
	grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the anchored-target fixture.")
	target.anchored = TRUE
	user.forceMove(upper)
	TEST_ASSERT_EQUAL(target.loc, side_lower, "An anchored target followed the holder.")
	TEST_ASSERT(QDELETED(grip), "Anchoring the target did not release the blocked grip.")
	qdel(target)
	qdel(user)

	var/mob/living/test/first = new(lower)
	var/mob/living/test/second = new(side_lower)
	var/obj/item/grab_movement_test/last = new(side_lower)
	movement_test_atoms += list(first, second, last)
	grip = new(first, second, /singleton/grab/simple)
	other_grip = new(second, last, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip) && !QDELETED(other_grip), "Could not establish the chained grips.")
	last.follow_moves = 0
	first.forceMove(upper)
	TEST_ASSERT_EQUAL(second.loc, side_upper, "The middle of the chain did not follow.")
	TEST_ASSERT_EQUAL(last.loc, side_upper, "The end of the chain did not follow.")
	TEST_ASSERT_EQUAL(last.follow_moves, 1, "The end of the chain moved twice.")
	TEST_ASSERT(!QDELETED(grip) && !QDELETED(other_grip), "Moving a chain released an otherwise valid grip.")
	qdel(other_grip)
	// Construct a reciprocal grip directly; normal interactions prohibit this cycle.
	other_grip = new(second, first, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(other_grip), "Could not establish the cyclic movement fixture.")
	first.forceMove(lower)
	TEST_ASSERT_EQUAL(second.loc, side_lower, "The cyclic target did not follow downwards.")
	TEST_ASSERT_EQUAL(first.loc, lower, "The cyclic target moved its original holder a second time.")
	TEST_ASSERT(!QDELETED(grip) && !QDELETED(other_grip), "Cycle handling released a valid adjacent grip.")
	qdel(first)
	qdel(second)
	qdel(last)

	user = new(lower)
	var/mob/living/carbon/human/carry_movement_test/passenger = new(lower)
	movement_test_atoms += list(user, passenger)
	passenger.mass = 1
	grip = user.make_grab(passenger, /singleton/grab/normal/aggressive)
	TEST_ASSERT(!QDELETED(grip) && grip.complete_fireman_carry(), "Could not establish the vertical carry.")
	passenger.carry_moves = 0
	user.forceMove(upper)
	TEST_ASSERT_EQUAL(passenger.loc, upper, "The carried passenger did not follow upwards.")
	TEST_ASSERT_EQUAL(passenger.carry_moves, 1, "The passenger moved twice during one upward crossing.")
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "An upward crossing broke the carry.")
	user.forceMove(lower)
	TEST_ASSERT_EQUAL(passenger.loc, lower, "The carried passenger did not follow downwards.")
	TEST_ASSERT_EQUAL(passenger.carry_moves, 2, "The passenger moved twice during one downward crossing.")
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "A downward crossing broke the carry.")
	qdel(user)
	qdel(passenger)

	// A stair exits onto the floor beside its opening rather than straight above each target.
	var/obj/structure/stairs/east/staircase = new(lower)
	side_upper = side_upper.ChangeTurf(/turf/simulated/floor)
	user = new(lower)
	target = new(lower)
	movement_test_atoms += list(staircase, user, target)
	grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(staircase) && !QDELETED(grip), "Could not establish the stair fixture.")
	target.follow_moves = 0
	user.set_dir(EAST)
	staircase.CollidedWith(user)
	TEST_ASSERT_EQUAL(user.loc, side_upper, "The holder did not ascend the stairs.")
	TEST_ASSERT_EQUAL(target.loc, side_upper, "The target did not follow through the stair opening to its exit.")
	TEST_ASSERT_EQUAL(target.follow_moves, 1, "The staircase moved its target twice.")
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "The stair ascent broke a valid grip.")
	qdel(user)
	qdel(target)

	user = new(lower)
	passenger = new(lower)
	movement_test_atoms += list(user, passenger)
	passenger.mass = 1
	grip = user.make_grab(passenger, /singleton/grab/normal/aggressive)
	TEST_ASSERT(!QDELETED(grip) && grip.complete_fireman_carry(), "Could not establish the stair carry.")
	passenger.carry_moves = 0
	user.set_dir(EAST)
	staircase.CollidedWith(user)
	TEST_ASSERT_EQUAL(user.loc, side_upper, "The carrier did not ascend the stairs.")
	TEST_ASSERT_EQUAL(passenger.loc, side_upper, "The carried passenger did not reach the stair exit.")
	TEST_ASSERT_EQUAL(passenger.carry_moves, 1, "The staircase moved an attached passenger again.")
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "The stair ascent broke the carry.")
	return TRUE

/datum/unit_test/grab_ladder_object
	name = "MOB: Ladder grip checks use the same lift capacity for objects and mobs"
	groups = list("mob")

/datum/unit_test/grab_ladder_object/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/obj/ladder_marker = new(T)
	var/obj/item/target = new(T)
	var/obj/item/grab/grip = user.make_grab(target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the object grip.")
	target.mass = user.get_lift_capacity() / 2
	TEST_ASSERT(user.may_climb_ladders(ladder_marker), "An object within lift capacity failed the ladder check.")
	target.mass = user.get_lift_capacity() + 1
	TEST_ASSERT(!user.may_climb_ladders(ladder_marker), "An object above lift capacity passed the ladder check.")
	qdel(grip)
	var/mob/living/carbon/human/victim = new(T)
	victim.mass = user.get_lift_capacity() + 1
	grip = user.make_grab(victim, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the heavy-mob grip.")
	TEST_ASSERT(!user.may_climb_ladders(ladder_marker), "A mob above lift capacity passed the ladder check.")
	qdel(user)
	qdel(victim)
	qdel(target)
	qdel(ladder_marker)
	TEST_PASS("Ladder eligibility applies the same mass-based lift capacity to objects and mobs.")
	return TRUE

/obj/item/hand_overlay_test
	item_state = "blank"
	item_icons = list(BP_L_HAND = 'icons/mob/human.dmi', BP_R_HAND = 'icons/mob/human.dmi')

/datum/unit_test/hand_rendering_and_hud
	name = "MOB: Hand HUD rebuilds and extra slots preserve sprites and selection"
	groups = list("mob")

/datum/unit_test/hand_rendering_and_hud/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/reservation_test/user = new(T)
	TEST_ASSERT(user.select_held_item_slot(BP_L_HAND), "Could not select the empty left hand.")
	user.add_held_item_slot("test_hand_3", ui_lhand, BP_L_HAND, "3")
	user.add_held_item_slot("test_hand_4", ui_rhand, BP_R_HAND, "4")
	TEST_ASSERT_EQUAL(user.get_active_held_item_slot(), BP_L_HAND, "Registering extra hands changed an existing empty-hand selection.")
	var/obj/item/hand_overlay_test/first = new(T)
	var/obj/item/hand_overlay_test/second = new(T)
	TEST_ASSERT(user.equip_to_slot_if_possible(first, BP_L_HAND), "Could not equip the ordinary left hand.")
	TEST_ASSERT(user.equip_to_slot_if_possible(second, "test_hand_3"), "Could not equip the additional left hand.")
	user.update_inv_hands(FALSE)
	TEST_ASSERT_EQUAL(length(user.overlays_raw[L_HAND_LAYER]), 2, "Two left hands overwrote each other's sprites.")
	TEST_ASSERT_EQUAL(length(user.overlays_raw[R_HAND_LAYER]), 0, "Empty right hands retained an item sprite.")
	user.drop_from_inventory(second)
	TEST_ASSERT_EQUAL(length(user.overlays_raw[L_HAND_LAYER]), 1, "An empty extra hand erased the ordinary hand sprite.")

	var/datum/hud/HUD = new(user)
	user.hud_used = HUD
	HUD.rebuild_hands()
	TEST_ASSERT(!length(HUD.hand_hud_objects), "Human inventory created map HUD slots.")
	TEST_ASSERT_EQUAL(length(user.sidebar_hands()), 4, "The sidebar did not include all registered hands.")
	for(var/list/row in user.sidebar_hands())
		var/is_left = row["key"] == BP_L_HAND || row["key"] == "test_hand_3"
		TEST_ASSERT_EQUAL(row["side"], is_left ? "left" : "right", "A sidebar hand used the wrong side.")
	TEST_ASSERT(user.select_held_item_slot("test_hand_3"), "Could not select the extra hand.")
	TEST_ASSERT(!user.select_held_item_slot("missing_hand"), "An unregistered hand could be selected.")
	TEST_ASSERT_EQUAL(user.get_active_held_item_slot(), "test_hand_3", "An invalid selection changed the active hand.")
	user.remove_held_item_slot("test_hand_3")
	TEST_ASSERT_EQUAL(length(user.overlays_raw[L_HAND_LAYER]), 1, "Removing the extra hand erased another hand's sprite.")
	TEST_ASSERT_EQUAL(length(user.sidebar_hands()), 3, "The sidebar retained a removed hand.")
	user.hud_used = null
	qdel(HUD)
	user.remove_held_item_slot(BP_L_HAND)
	TEST_ASSERT_EQUAL(length(user.overlays_raw[L_HAND_LAYER]), 0, "Removing the last left hand left a stale sprite.")
	qdel(first)
	qdel(second)
	qdel(user)
	TEST_PASS("Extra hand slots preserve held sprites and selection, and update the sidebar.")
	return TRUE

/datum/unit_test/grab_visual_ownership
	name = "MOB: Multiple grips use one pose and carried passengers follow turns"
	groups = list("mob")

/datum/unit_test/grab_visual_ownership/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/turf/adjacent = get_step(T, EAST)
	TEST_ASSERT(adjacent, "No adjacent turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/mob/living/carbon/human/victim = new(adjacent)
	var/obj/item/grab/first = new(user, victim, /singleton/grab/normal/passive)
	var/obj/item/grab/second = new(user, victim, /singleton/grab/normal/aggressive, TRUE)
	TEST_ASSERT(!QDELETED(first) && !QDELETED(second), "Could not construct the multiple-grip fixture.")
	victim.reset_offsets(0)
	TEST_ASSERT_EQUAL(victim.get_visual_grab(), second, "The stronger grip did not own the pose.")
	TEST_ASSERT_EQUAL(victim.pixel_x, victim.default_pixel_x - second.current_grab.shift, "Multiple grips stacked their offsets.")
	victim.grabbed_by.Swap(1, 2)
	victim.reset_offsets(0)
	TEST_ASSERT_EQUAL(victim.pixel_x, victim.default_pixel_x - second.current_grab.shift, "Changing grip traversal order changed the pose.")
	qdel(second)
	victim.reset_offsets(0)
	TEST_ASSERT_EQUAL(victim.pixel_x, victim.default_pixel_x - first.current_grab.shift, "Releasing the stronger grip did not restore the remaining pose.")
	qdel(first)
	victim.forceMove(T)
	victim.mass = 1
	first = user.make_grab(victim, /singleton/grab/normal/aggressive)
	TEST_ASSERT(!QDELETED(first) && first.complete_fireman_carry(), "Could not establish the carrying pose.")
	for(var/facing in list(NORTH, EAST, SOUTH, WEST))
		user.set_dir(facing)
		victim.reset_offsets(0)
		victim.reset_plane_and_layer()
		TEST_ASSERT_EQUAL(victim.dir, facing, "The carried passenger did not turn with the carrier.")
		TEST_ASSERT_EQUAL(victim.plane, user.plane, "The carried passenger used the wrong plane.")
		TEST_ASSERT_EQUAL(victim.layer, user.layer + 0.1, "Position updates lost the carry's buckle layer.")
		var/expected_y = victim.default_pixel_y + first.current_grab.shift_y
		if(facing == NORTH)
			expected_y -= first.current_grab.shift
		else if(facing == SOUTH)
			expected_y += first.current_grab.shift
		TEST_ASSERT_EQUAL(victim.pixel_y, expected_y, "The carried passenger used a stale directional offset.")
	qdel(first)
	victim.reset_offsets(0)
	TEST_ASSERT_EQUAL(victim.pixel_x, victim.default_pixel_x, "Releasing the carry left a horizontal offset.")
	TEST_ASSERT_EQUAL(victim.pixel_y, victim.default_pixel_y, "Releasing the carry left a vertical offset.")
	TEST_ASSERT_EQUAL(victim.layer, initial(victim.layer), "Releasing the carry left a raised layer.")
	qdel(victim)
	qdel(user)
	TEST_PASS("One grip owns each pose, carried passengers follow turns, and release restores offsets and layers.")
	return TRUE

/datum/unit_test/grab_resistance_arithmetic
	name = "MOB: Resistance safely handles fractional strength and unequal sizes"
	groups = list("mob")

/datum/unit_test/grab_resistance_arithmetic/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/test/user = new(T)
	var/mob/living/test/victim = new(T)
	user.mob_strength = 1.25
	victim.mob_strength = 1.8
	user.mob_size = MOB_MEDIUM
	victim.mob_size = MOB_MEDIUM
	var/obj/item/grab/grip = new(user, victim, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the resistance fixture.")
	var/equal_size = grip.current_grab.get_break_chance(grip)
	TEST_ASSERT_EQUAL(equal_size, grip.current_grab.break_chance_table[2], "Fractional strength did not resolve to a whole table index.")
	victim.mob_size = MOB_MEDIUM * 2
	var/larger = grip.current_grab.get_break_chance(grip)
	victim.mob_size = MOB_SMALL
	var/smaller = grip.current_grab.get_break_chance(grip)
	TEST_ASSERT(larger >= equal_size && smaller <= equal_size, "Victim size advantage was reversed.")
	TEST_ASSERT(larger <= 100 && smaller >= 0, "Resistance escaped its probability bounds.")
	victim.mob_size = MOB_MEDIUM
	victim.confused = 1
	TEST_ASSERT(grip.current_grab.get_break_chance(grip) < equal_size, "Confusion did not reduce resistance.")
	victim.confused = 0
	victim.mob_strength = 100
	TEST_ASSERT_EQUAL(grip.current_grab.get_break_chance(grip), 100, "High strength did not clamp to the final chance entry.")
	qdel(user)
	qdel(victim)
	TEST_PASS("Resistance produces bounded probabilities for fractional strength and signed size differences.")
	return TRUE

/datum/unit_test/grab_load_accounting
	name = "MOB: Several grips count each physical load once"
	groups = list("mob")

/datum/unit_test/grab_load_accounting/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/reservation_test/user = new(T)
	user.add_held_item_slot("test_hand_3", ui_lhand, BP_L_HAND, "3")
	user.add_held_item_slot("test_hand_4", ui_rhand, BP_R_HAND, "4")
	var/obj/item/first_target = new(T)
	var/obj/item/second_target = new(T)
	first_target.mass = user.get_lift_capacity() * 2
	second_target.mass = user.get_lift_capacity() * 3
	var/obj/item/grab/first = new(user, first_target, /singleton/grab/simple)
	var/obj/item/grab/duplicate = new(user, first_target, /singleton/grab/simple, TRUE)
	// Automatic placement stays in the selected pair; fill extra slots explicitly.
	user.select_held_item_slot("test_hand_3")
	var/obj/item/grab/second = new(user, second_target, /singleton/grab/simple)
	user.select_held_item_slot("test_hand_4")
	var/obj/item/grab/self = new(user, user, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(first) && !QDELETED(duplicate) && !QDELETED(second) && !QDELETED(self), "Could not establish the load fixtures.")
	var/expected = user.get_load_movement_delay(first_target) + user.get_load_movement_delay(second_target)
	TEST_ASSERT_EQUAL(user.get_grab_load_movement_delay(), expected, "Multiple grips or a self-grip counted a physical load twice.")
	qdel(duplicate)
	TEST_ASSERT_EQUAL(user.get_grab_load_movement_delay(), expected, "Releasing one duplicate changed the physical load delay.")
	user.mob_strength = 0
	TEST_ASSERT(user.get_load_movement_delay(first_target) > 0, "Zero lift capacity produced an invalid load delay.")
	qdel(user)
	qdel(first_target)
	qdel(second_target)
	TEST_PASS("Mass delay counts distinct targets once, ignores self-grips, and handles zero lift capacity.")
	return TRUE

/datum/unit_test/prosthetic_hand_selection
	name = "MOB: Detaching the selected prosthetic uses a remaining hand"
	groups = list("mob")

/datum/unit_test/prosthetic_hand_selection/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/obj/item/organ/external/hand = user.organs_by_name[BP_L_HAND]
	TEST_ASSERT(hand && user.select_held_item_slot(BP_L_HAND), "Could not select the detachment fixture.")
	hand.robotize()
	TEST_ASSERT(user.manually_detach_prosthetic(hand, 0), "Could not detach the prosthetic hand.")
	TEST_ASSERT_EQUAL(user.get_active_held_item_slot(), BP_R_HAND, "Detachment left the removed hand selected.")
	TEST_ASSERT_EQUAL(user.get_active_hand(), hand, "The detached prosthetic was not placed in the remaining hand.")
	TEST_ASSERT(!LAZYACCESS(user.held_item_slots, BP_L_HAND), "The detached hand retained an inventory slot.")
	qdel(user)
	qdel(hand)
	TEST_PASS("Detaching an active prosthetic updates selection and equips the detached part in a remaining hand.")
	return TRUE

/datum/unit_test/robot_gripper_fallback
	name = "MOB: An occupied robot gripper does not hide another free gripper"
	groups = list("mob")

/datum/unit_test/robot_gripper_fallback/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/silicon/robot/user = new(T)
	var/obj/item/gripper/first = new(user)
	var/obj/item/gripper/second = new(user)
	var/obj/item/cell/held = new(T)
	var/obj/item/cell/offered = new(T)
	user.module_state_1 = first
	user.module_state_2 = second
	TEST_ASSERT(first.grip_item(held, user, FALSE), "Could not fill the first gripper.")
	TEST_ASSERT(user.put_in_hands(offered), "An occupied first gripper prevented using the second gripper.")
	TEST_ASSERT_EQUAL(first.wrapped, held, "Fallback replaced the item in the occupied gripper.")
	TEST_ASSERT_EQUAL(second.wrapped, offered, "Fallback did not use the free gripper.")
	qdel(user)
	qdel(first)
	qdel(second)
	qdel(held)
	qdel(offered)
	TEST_PASS("Robot hand placement checks all distinct grippers and preserves their existing contents.")
	return TRUE

/datum/unit_test/vaurca_extra_hands
	name = "MOB: Gyne Vaurca have four anatomical hands and independent support pairs"
	groups = list("mob")

/datum/unit_test/vaurca_extra_hands/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	for(var/species_name in list(SPECIES_VAURCA_BREEDER))
		var/mob/living/carbon/human/user = new(T, species_name)
		TEST_ASSERT_EQUAL(length(user.held_item_slots), 4, "[species_name] did not create four hand slots.")
		var/list/locations = list()
		for(var/slot in list(BP_L_HAND, BP_R_HAND, BP_L_HAND_UPPER, BP_R_HAND_UPPER))
			var/obj/item/organ/external/hand = user.organs_by_name[slot]
			var/datum/inventory_slot/inv_slot = user.held_item_slots[slot]
			TEST_ASSERT(hand && inv_slot && user.has_organ_for_slot(slot), "[species_name] has no usable anatomical slot for [slot].")
			TEST_ASSERT(icon_exists(user.species.icobase, hand.icon_name), "[slot] refers to missing body artwork.")
			TEST_ASSERT(!(inv_slot.ui_loc in locations), "[species_name] has overlapping hand HUD locations.")
			locations += inv_slot.ui_loc
		TEST_ASSERT_EQUAL(user.get_held_item_slot_side(BP_L_HAND_UPPER), BP_L_HAND, "The upper left grasper is not mapped to left-hand sprites.")
		TEST_ASSERT_EQUAL(user.get_held_item_slot_side(BP_R_HAND_UPPER), BP_R_HAND, "The upper right grasper is not mapped to right-hand sprites.")
		var/obj/item/reagent_containers/food/drinks/drinkingglass/glass = new(T)
		glass.reagents.add_reagent(/singleton/reagent/drink/toothpaste/sedantian_firestorm, 20)
		TEST_ASSERT(user.equip_to_slot_if_possible(glass, BP_L_HAND_UPPER), "Could not hold a glass in the upper hand.")
		glass.update_icon()
		TEST_ASSERT_EQUAL(glass.icon_state, "sedantian_firestorm", "Refreshing a held glass lost its drink sprite.")
		glass.reagents.clear_reagents()
		TEST_ASSERT_EQUAL(glass.icon_state, initial(glass.icon_state), "Emptying the glass retained its drink sprite.")
		user.drop_from_inventory(glass)
		qdel(glass)

		var/obj/item/reservation_test/first = new(T)
		var/obj/item/reservation_test/second = new(T)
		TEST_ASSERT(user.equip_to_slot_if_possible(first, BP_L_HAND) && first.reserve_support_hand(user), "Could not reserve the ordinary pair of hands.")
		TEST_ASSERT(user.equip_to_slot_if_possible(second, BP_L_HAND_UPPER) && second.reserve_support_hand(user), "Could not reserve the upper pair of hands.")
		TEST_ASSERT_EQUAL(length(user.get_held_items()), 4, "Two supported items did not occupy all four hands.")
		user.remove_held_item_slot(BP_R_HAND_UPPER)
		TEST_ASSERT_NULL(second.hand_reservation, "Removing an upper support hand retained its reservation.")
		TEST_ASSERT(first.hand_reservation && first.hand_reservation.validate(), "Losing an upper hand released the ordinary supporting pair.")
		qdel(first)
		qdel(second)
		qdel(user)
	TEST_PASS("Gyne Vaurca anatomy supplies four mapped hands with distinct HUD slots and independent support reservations.")
	return TRUE

/obj/item/grab/processing_test
	var/process_calls = 0

/obj/item/grab/processing_test/process()
	process_calls++
	return ..()

/datum/unit_test/grab_processing_dispatch
	name = "MOB: Grab life processing dispatches the overridden process proc"
	groups = list("mob")

/datum/unit_test/grab_processing_dispatch/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/test/user = new(T)
	var/obj/item/target = new(T)
	var/obj/item/grab/processing_test/grip = new(user, target, /singleton/grab/simple)
	TEST_ASSERT(!QDELETED(grip), "Could not create the processing fixture.")
	user.process_grabs()
	TEST_ASSERT_EQUAL(grip.process_calls, 1, "The process reference did not dispatch to the grab override.")
	qdel(user)
	qdel(target)
	TEST_PASS("The datum process reference dispatches to the grab's overridden implementation.")
	return TRUE

/datum/unit_test/dumbbell_hand_overlay_isolation
	name = "MOB: Dumbbell lifts affect one hand and survive sprite rebuilds"
	groups = list("mob")

/datum/unit_test/dumbbell_hand_overlay_isolation/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/reservation_test/user = new(T)
	user.add_held_item_slot("test_hand_3", ui_lhand, BP_L_HAND, "3")
	var/obj/item/gym_dumbbell/first = new(T)
	var/obj/item/gym_dumbbell/second = new(T)
	TEST_ASSERT(user.equip_to_slot_if_possible(first, BP_L_HAND), "Could not hold the ordinary-hand dumbbell.")
	TEST_ASSERT(user.equip_to_slot_if_possible(second, "test_hand_3"), "Could not hold the additional-hand dumbbell.")
	user.update_inv_hands(FALSE)
	var/image/first_overlay = user.held_item_overlays[BP_L_HAND]
	var/image/second_overlay = user.held_item_overlays["test_hand_3"]
	TEST_ASSERT(first_overlay && second_overlay, "The held items have no individual images.")
	var/first_y = first_overlay.pixel_y
	var/second_y = second_overlay.pixel_y
	TEST_ASSERT(first.set_lift_height(user, 8), "Could not raise the first dumbbell.")
	user.update_inv_hands(FALSE)
	first_overlay = user.held_item_overlays[BP_L_HAND]
	second_overlay = user.held_item_overlays["test_hand_3"]
	TEST_ASSERT_EQUAL(first_overlay.pixel_y, first_y + 8, "A sprite rebuild erased the lift height.")
	TEST_ASSERT_EQUAL(second_overlay.pixel_y, second_y, "Lifting one dumbbell moved another hand's image.")
	first.finish_lift(user)
	first_overlay = user.held_item_overlays[BP_L_HAND]
	TEST_ASSERT_EQUAL(first_overlay.pixel_y, first_y, "Finishing the lift retained its offset.")
	TEST_ASSERT(second.set_lift_height(user, 3), "Could not raise the additional-hand dumbbell.")
	user.drop_from_inventory(second)
	TEST_ASSERT_EQUAL(second.held_lift_height, 0, "Dropping a dumbbell retained its lift offset.")
	TEST_ASSERT(!LAZYACCESS(user.held_item_overlays, "test_hand_3"), "Dropping a dumbbell retained its hand image.")
	qdel(first)
	qdel(second)
	qdel(user)
	TEST_PASS("Dumbbell images animate independently, survive redraws, and reset when lifting ends or the item drops.")
	return TRUE

/obj/item/offhand/deletion_test
	var/destroy_calls = 0

/obj/item/offhand/deletion_test/Destroy()
	destroy_calls++
	return ..()

/datum/unit_test/offhand_deletion_lifecycle
	name = "MOB: Offhand destruction does not re-enter deletion or support-loss callbacks"
	groups = list("mob")

/datum/unit_test/offhand_deletion_lifecycle/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	for(var/release_mode in list("delete_support", "release_reservation", "delete_primary", "delete_holder"))
		var/mob/living/carbon/human/user = new(T)
		var/obj/item/reservation_test/item = new(T)
		TEST_ASSERT(user.put_in_active_hand(item), "Could not equip the [release_mode] fixture.")
		TEST_ASSERT(item.reserve_support_hand(user, support_type = /obj/item/offhand/deletion_test), "Could not reserve the [release_mode] fixture.")
		var/datum/hand_reservation/R = item.hand_reservation
		var/obj/item/offhand/deletion_test/support = R.support
		switch(release_mode)
			if("delete_support")
				qdel(support)
			if("release_reservation")
				R.release()
			if("delete_primary")
				qdel(item)
			if("delete_holder")
				qdel(user)
		TEST_ASSERT(QDELETED(R) && QDELETED(support), "[release_mode] left a reservation or support alive.")
		TEST_ASSERT_EQUAL(support.destroy_calls, 1, "[release_mode] entered the offhand destructor more than once.")
		TEST_ASSERT_NULL(support.reservation, "[release_mode] left ownership on the deleted support.")
		TEST_ASSERT_NULL(R.support, "[release_mode] retained the deleted support on its reservation.")
		TEST_ASSERT_NULL(support.loc, "[release_mode] returned the deleted support to the world.")
		if(!QDELETED(item))
			TEST_ASSERT_NULL(item.hand_reservation, "[release_mode] retained the primary's reservation.")
			var/expected_notifications = (release_mode == "delete_support" || release_mode == "release_reservation") ? 1 : 0
			TEST_ASSERT_EQUAL(item.support_losses, expected_notifications, "[release_mode] notified support loss an unexpected number of times.")
		if(!QDELETED(user))
			TEST_ASSERT(!user.is_holding(support), "[release_mode] left a phantom held support.")
		qdel(item)
		qdel(user)
	TEST_PASS("Deleting either item or its owner releases support exactly once without recursive qdel.")
	return TRUE

/datum/unit_test/wielded_axe_hand_swap
	name = "MOB: Swapping hands while wielding an axe releases its offhand safely"
	groups = list("mob")

/datum/unit_test/wielded_axe_hand_swap/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	var/mob/living/carbon/human/user = new(T)
	var/obj/item/material/twohanded/fireaxe/axe = new(T)
	TEST_ASSERT(user.put_in_active_hand(axe), "Could not hold the axe.")
	axe.attack_self(user)
	TEST_ASSERT(axe.wielded && axe.hand_reservation, "Could not wield the axe.")
	var/datum/hand_reservation/R = axe.hand_reservation
	var/obj/item/offhand/support = R.support
	var/support_slot = R.support_slot
	var/primary_slot = R.primary_slot
	TEST_ASSERT(user.select_held_item_slot(support_slot), "Could not switch away from the wielded axe.")
	TEST_ASSERT(!axe.wielded && !axe.hand_reservation, "Switching hands left the axe wielded.")
	TEST_ASSERT(QDELETED(support) && QDELETED(R), "Switching hands retained the supporting grip.")
	TEST_ASSERT_NULL(support.loc, "Switching hands returned the deleted supporting grip to the world.")
	TEST_ASSERT_EQUAL(user.get_equipped_item(primary_slot), axe, "Switching hands dropped the primary axe.")
	TEST_ASSERT_NULL(user.get_active_hand(), "The selected hand retained a phantom support item.")
	TEST_ASSERT(user.select_held_item_slot(primary_slot), "Could not switch back to the axe.")
	axe.attack_self(user)
	TEST_ASSERT(axe.wielded && axe.hand_reservation.validate(), "The axe could not be wielded again after switching hands.")
	axe.unwield()
	TEST_ASSERT(!axe.hand_reservation && length(user.get_held_items()) == 1, "Explicit unwielding retained a supporting grip.")
	qdel(axe)
	qdel(user)
	TEST_PASS("A wielded axe safely releases support on hand selection and can be wielded again afterward.")
	return TRUE
