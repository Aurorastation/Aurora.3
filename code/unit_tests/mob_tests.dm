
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

/mob/living/test/langchat/langchat_say_message(datum/say_message/msg, list/mob/listeners, override_color, animation_style, list/additional_styles)
	overhead_listeners = listeners.Copy()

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
