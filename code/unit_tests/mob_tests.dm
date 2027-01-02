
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

/datum/unit_test/thermal_vision
	name = "MOB: Thermal optics respect sight and release their rendering filters"
	groups = list("mob")

/datum/unit_test/thermal_vision/start_test()
	var/turf/site = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	TEST_ASSERT(site, "No test turf is available.")
	var/mob/living/carbon/human/user = new(site)
	user.hud_used = new /datum/hud(user)
	var/atom/movable/screen/plane_master/rendering_plate/game_plate/plate = user.hud_used.get_plane_master(MUTATE_PLANE(RENDER_PLANE_GAME, user))
	var/atom/movable/screen/plane_master/thermal/heat = user.hud_used.get_plane_master(MUTATE_PLANE(THERMAL_PLANE, user))
	TEST_ASSERT(plate && heat, "Missing game or thermal plane on the viewer's deck.")
	user.update_sight()
	var/original_sight = user.sight
	var/original_cutoff = user.lighting_cutoff
	var/obj/item/clothing/glasses/thermal/glasses = new(site)
	TEST_ASSERT(user.equip_to_slot_if_possible(glasses, slot_glasses_str), "Could not equip thermal glasses.")
	user.update_sight()
	TEST_ASSERT(user.thermal_vision, "Equipped glasses did not activate thermal vision.")
	TEST_ASSERT_EQUAL(user.sight, original_sight, "Thermal vision must not grant sight through walls.")
	var/datum/thermal_occlusion/mask = new(user)
	var/turf/adjacent = get_step(site, EAST) || get_step(site, WEST)
	var/list/edges = list()
	edges[site] = get_dir(site, adjacent)
	var/list/blocked = list()
	mask.project_shadows(site, 1, 1, edges, blocked)
	TEST_ASSERT(blocked[adjacent], "A window on the viewer's tile did not block heat.")
	blocked.Cut()
	mask.project_shadows(adjacent, 1, 1, edges, blocked)
	TEST_ASSERT(blocked[site], "Directional glass did not block the reverse approach.")
	edges[site] = turn(edges[site], 90)
	blocked.Cut()
	mask.project_shadows(site, 1, 1, edges, blocked)
	TEST_ASSERT(!blocked[adjacent], "A window parallel to the sightline blocked heat.")
	qdel(mask)
	TEST_ASSERT(plate.get_filter("thermal_scene") && plate.get_filter("thermal_overlay"), "The wearer's game plate did not activate.")
	TEST_ASSERT(heat.get_filter("thermal_visibility") && heat.get_filter("thermal_foreground"), "Missing thermal visibility masks.")
	TEST_ASSERT(heat.get_filter("thermal_glass") && heat.get_filter("thermal_glass_clip") && heat.get_filter("thermal_saturation"), "Missing glass or saturation filters.")
	var/list/glow = heat.filter_data["thermal_glow"]
	TEST_ASSERT(glow && glow["offset"] == 0 && glow["size"] <= 1 && glow["alpha"] <= 24, "Ordinary thermal signatures should only have a faint edge.")
	TEST_ASSERT_EQUAL(heat.filter_data["thermal_saturation"]["threshold"], THERMAL_BLOOM_THRESHOLD, "Wide bloom used the wrong threshold.")
	glasses.attack_self(user)
	TEST_ASSERT(!heat.get_filter("thermal_glass") && !heat.get_filter("thermal_saturation") && !heat.get_filter("thermal_glow"), "Glass or bloom filters survived deactivation.")
	TEST_ASSERT(!user.thermal_vision, "Disabled glasses still show heat.")
	TEST_ASSERT(!plate.get_filter("thermal_overlay") && !plate.get_filter("thermal_scene") && !heat.get_filter("thermal_visibility"), "Thermal filters survived deactivation.")
	TEST_ASSERT_EQUAL(user.lighting_cutoff, original_cutoff, "Thermal lighting persisted after deactivation.")
	glasses.attack_self(user)
	TEST_ASSERT(user.thermal_vision, "Reactivating the glasses failed.")
	user.drop_from_inventory(glasses)
	user.update_sight()
	TEST_ASSERT(!user.thermal_vision, "Removed glasses still show heat.")
	qdel(glasses)
	qdel(user)

	var/toggle_pits = /mob/living/carbon/human/proc/toggle_heat_pits
	for(var/species_name in list(SPECIES_UNATHI, SPECIES_UNATHI_URAWANI, SPECIES_UNATHI_ZIRALIXI))
		var/mob/living/carbon/human/sinta = new(site, species_name)
		sinta.update_sight()
		TEST_ASSERT(toggle_pits in sinta.verbs, "[species_name] lacks the heat pit ability.")
		TEST_ASSERT(!sinta.thermal_vision, "[species_name] spawned with heat pits enabled.")
		var/base_sight = sinta.sight
		var/base_cutoff = sinta.lighting_cutoff
		sinta.toggle_heat_pits()
		sinta.update_sight()
		TEST_ASSERT(sinta.thermal_vision && !sinta.equipment_thermal_vision, "[species_name] lost heat sensing on sight refresh.")
		TEST_ASSERT_EQUAL(sinta.sight, base_sight, "Heat pits changed sight flags.")
		TEST_ASSERT_EQUAL(sinta.lighting_cutoff, LIGHTING_CUTOFF_MEDIUM, "Heat pits did not brighten the scene.")
		sinta.toggle_heat_pits()
		TEST_ASSERT(!sinta.thermal_vision && sinta.lighting_cutoff == base_cutoff, "Disabling heat pits did not restore sight.")
		qdel(sinta)

	var/mob/living/carbon/human/wearer = new(site, SPECIES_UNATHI)
	wearer.toggle_heat_pits()
	var/obj/item/clothing/mask/breath/cover = new(site)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(cover, slot_wear_mask_str), "Could not cover the snout.")
	wearer.update_sight()
	TEST_ASSERT(!wearer.thermal_vision, "Covered heat pits still sensed heat.")
	glasses = new(site)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(glasses, slot_glasses_str), "Could not equip goggles over the mask.")
	wearer.update_sight()
	TEST_ASSERT(wearer.thermal_vision, "Covering heat pits disabled thermal goggles.")
	wearer.drop_from_inventory(glasses)
	wearer.update_sight()
	TEST_ASSERT(!wearer.thermal_vision, "Removing goggles exposed covered heat pits.")
	wearer.drop_from_inventory(cover)
	wearer.update_sight()
	TEST_ASSERT(wearer.thermal_vision, "Uncovering heat pits did not restore thermal vision.")
	wearer.set_species(SPECIES_HUMAN)
	TEST_ASSERT(!(toggle_pits in wearer.verbs) && !wearer.heat_pits_active && !wearer.thermal_vision, "Changing species retained heat pits.")
	wearer.toggle_heat_pits()
	TEST_ASSERT(!wearer.thermal_vision, "A human activated heat pits.")
	qdel(cover)
	qdel(glasses)
	qdel(wearer)
	TEST_PASS("Thermal goggles and Unathi heat pits work independently and respect sight flags.")
	return TRUE

/datum/unit_test/thermal_signatures
	name = "MOB: Thermal signatures follow body state, cloaking and generator temperature"
	groups = list("mob")

/datum/unit_test/thermal_signatures/start_test()
	var/turf/site = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	TEST_ASSERT(site, "No test turf is available.")
	var/mob/living/carbon/human/user = new(site)
	var/atom/movable/render_step/thermal/body = locate() in user.vis_contents
	TEST_ASSERT(body, "Missing initial body temperature.")
	user.bodytemperature = T0C + 32
	user.update_thermal_signature()
	var/list/cold_body = body.color
	user.bodytemperature = T0C + 37
	user.update_thermal_signature()
	var/list/normal_body = body.color
	user.bodytemperature = T0C + 41
	user.update_thermal_signature()
	var/list/fever = body.color
	TEST_ASSERT(body in user.vis_contents, "Temperature changes replaced the live signature.")
	TEST_ASSERT(cold_body[18] < normal_body[18] && normal_body[18] < fever[18], "Body heat did not progress from red to amber with temperature.")
	var/list/threshold = rgb2num(THERMAL_BLOOM_THRESHOLD)
	TEST_ASSERT(threshold[2] == 255 && threshold[3] == 255, "Cold sources can trigger wide bloom through green or blue.")
	// White pixels contribute all three texture coefficients to the red channel.
	for(var/list/reading in list(cold_body, normal_body, fever))
		var/peak_red = reading[1] + reading[5] + reading[9] + reading[17]
		TEST_ASSERT(peak_red * 255 < threshold[1], "Bright clothing triggered wide bloom at body temperature.")
	user.IgniteMob(2)
	TEST_ASSERT(body.sampled_temperature >= THERMAL_FLAME_TEMPERATURE, "Flames did not override body heat.")
	var/list/flames = body.color
	TEST_ASSERT(flames[17] * 255 > threshold[1], "Fire on a dark surface lost its wide bloom.")
	user.ExtinguishMobCompletely()
	TEST_ASSERT_EQUAL(body.sampled_temperature, round(user.bodytemperature, 0.25), "Extinguishing flames did not restore body heat.")

	var/obj/item/cloaking_device/cloak = new(site)
	user.put_in_hands(cloak)
	TEST_ASSERT(!user.cloaked && (body in user.vis_contents), "An inactive cloak hid the wearer when picked up.")
	cloak.attack_self(user)
	TEST_ASSERT(user.cloaked && !(locate(/atom/movable/render_step/thermal) in user.vis_contents), "Cloaking did not hide body heat.")
	cloak.attack_self(user)
	TEST_ASSERT(locate(/atom/movable/render_step/thermal) in user.vis_contents, "Missing body heat after uncloaking.")
	qdel(cloak)
	TEST_ASSERT_NULL(cloak?.cell, "The deleted cloaking device retained its power cell.")
	qdel(user)

	var/mob/living/carbon/human/synthetic = new(site, SPECIES_IPC)
	synthetic.bodytemperature = T20C
	synthetic.update_thermal_signature()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in synthetic.vis_contents), "An ambient-temperature IPC emitted heat.")
	synthetic.bodytemperature = T0C + 60
	synthetic.update_thermal_signature()
	var/atom/movable/render_step/thermal/casing = locate() in synthetic.vis_contents
	TEST_ASSERT(casing && casing.sampled_temperature < synthetic.bodytemperature, "IPC heat reached the casing without attenuation.")
	var/warm = casing.sampled_temperature
	synthetic.bodytemperature += 60
	synthetic.update_thermal_signature()
	TEST_ASSERT(casing.sampled_temperature > warm, "An overheating IPC did not get brighter.")
	synthetic.set_stat(DEAD)
	TEST_ASSERT_NULL(synthetic.corpse_temperature, "A dead synthetic acquired residual body heat.")
	qdel(synthetic)

	var/mob/living/simple_animal/corgi/pet = new(site)
	pet.set_stat(UNCONSCIOUS)
	TEST_ASSERT(locate(/atom/movable/render_step/thermal) in pet.vis_contents, "Unconscious animal lost its heat signature.")
	pet.set_stat(DEAD)
	TEST_ASSERT(locate(/atom/movable/render_step/thermal) in pet.vis_contents, "A freshly dead animal lost its heat signature.")
	pet.set_stat(CONSCIOUS)
	TEST_ASSERT_NULL(pet.corpse_temperature, "A revived animal retained its corpse temperature.")
	TEST_ASSERT(locate(/atom/movable/render_step/thermal) in pet.vis_contents, "Revived animal lost its heat signature.")
	qdel(pet)

	var/obj/structure/machinery/power/portgen/basic/advanced/generator = new(site)
	generator.process()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in generator.vis_contents), "Idle generator registered as cold.")
	generator.temperature = 300
	generator.process()
	var/atom/movable/render_step/thermal/engine = locate() in generator.vis_contents
	TEST_ASSERT(engine, "A hot generator should retain residual heat.")
	var/list/hot_engine = engine.color
	generator.temperature = 60
	generator.process()
	var/list/warm_engine = engine.color
	TEST_ASSERT(hot_engine[19] > warm_engine[19], "Hot and warm generators were the same color.")
	TEST_ASSERT(hot_engine[17] * 255 > threshold[1], "A hot generator did not bloom.")
	TEST_ASSERT((warm_engine[1] + warm_engine[5] + warm_engine[9] + warm_engine[17]) * 255 < threshold[1], "A cooling generator retained wide bloom.")
	TEST_ASSERT(abs(engine.sampled_temperature - (T0C + generator.temperature)) <= 1, "Generator reading did not convert Celsius to kelvin.")
	generator.temperature = 20
	generator.process()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in generator.vis_contents), "A cold generator should not glow.")
	qdel(generator)
	TEST_PASS("Organic bodies and hot generators produce signatures only while eligible.")
	return TRUE

/datum/unit_test/thermal_contrast
	name = "MOB: Thermal contrast follows clothing, air and containment"
	groups = list("mob")

/datum/unit_test/thermal_contrast/start_test()
	var/turf/site = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	TEST_ASSERT(site, "No test turf is available.")
	var/mob/living/carbon/human/user = new(site)
	var/datum/gas_mixture/air = new(CELL_VOLUME, T20C)
	TEST_ASSERT(!air.thermal_air_tint(), "Empty air retained a thermal tint.")
	air.adjust_gas(GAS_OXYGEN, MOLES_CELLSTANDARD)
	TEST_ASSERT(!air.thermal_air_tint(), "Room temperature air obscured the view.")
	air.temperature = T20C - THERMAL_NEUTRAL_RANGE
	TEST_ASSERT(!air.thermal_air_tint(), "Small temperature changes should stay invisible.")
	air.temperature = T0C
	var/list/cold = rgb2num(air.thermal_air_tint())
	air.temperature = T0C + 40
	var/list/warm = rgb2num(air.thermal_air_tint())
	air.temperature = THERMAL_FLAME_TEMPERATURE
	var/list/hot = rgb2num(air.thermal_air_tint())
	var/list/threshold = rgb2num(THERMAL_BLOOM_THRESHOLD)
	TEST_ASSERT(cold[3] > cold[1] && warm[1] > warm[3], "Hot and cold air should have distinct colours.")
	TEST_ASSERT(hot[4] > warm[4] && warm[4] > 0 && hot[4] < 128, "Air temperature should control a translucent tint.")
	TEST_ASSERT(hot[1] < threshold[1], "Hot air triggered wide bloom.")
	air.adjust_gas(GAS_OXYGEN, -MOLES_CELLSTANDARD / 2)
	var/list/thin = rgb2num(air.thermal_air_tint())
	TEST_ASSERT(thin[4] < hot[4], "Venting the room did not dim its heat.")
	air.adjust_gas(GAS_OXYGEN, -MOLES_CELLSTANDARD / 2)
	TEST_ASSERT(!air.thermal_air_tint(), "Vacuum retained a hot gas reading.")
	air.adjust_gas(GAS_OXYGEN, MOLES_CELLSTANDARD)
	air.temperature = T20C
	user.bodytemperature = T0C + 37
	user.update_thermal_signature(air)
	var/atom/movable/render_step/thermal/body = locate() in user.vis_contents
	var/uncovered = body.sampled_contrast
	TEST_ASSERT_NULL(body.clothing_mask, "An unclothed body has an insulation mask.")
	var/obj/item/clothing/under/rank/engineer/heph/uniform = new(site)
	TEST_ASSERT(user.equip_to_slot_if_possible(uniform, slot_w_uniform_str), "Could not equip uniform.")
	user.update_thermal_signature(air)
	TEST_ASSERT_EQUAL(body.sampled_contrast, uncovered, "A uniform dimmed exposed skin.")
	var/atom/movable/render_step/thermal_clothing/mask = body.clothing_mask
	TEST_ASSERT(mask && (mask in user.vis_contents) && body.get_filter("thermal_clothing"), "Missing worn clothing mask.")
	TEST_ASSERT_EQUAL(length(mask.overlays), 1, "Uniform should mask only its own shape.")
	var/image/fabric = mask.overlays[1]
	var/image/worn = user.overlays_raw[UNIFORM_LAYER]
	TEST_ASSERT(fabric.icon == worn.icon && fabric.icon_state == worn.icon_state, "Insulation did not use the worn uniform.")
	TEST_ASSERT(fabric.alpha > 0 && fabric.alpha < 128 && worn.alpha == 255, "Uniform must partially mask heat without changing the visible garment.")
	var/obj/item/clothing/suit/armor/vest/vest = new(site)
	TEST_ASSERT(user.equip_to_slot_if_possible(vest, slot_wear_suit_str), "Could not equip armour.")
	user.update_thermal_signature(air)
	TEST_ASSERT_EQUAL(body.sampled_contrast, uncovered, "Armour dimmed the exposed head.")
	TEST_ASSERT_EQUAL(length(mask.overlays), 2, "A vest must add a separate mask over the uniform.")
	var/image/armour = mask.overlays[2]
	worn = user.overlays_raw[SUIT_LAYER]
	TEST_ASSERT(armour.icon_state == worn.icon_state && armour.alpha > fabric.alpha, "Armour must block more heat than fabric where worn.")
	var/obj/item/clothing/head/helmet/helmet = new(site)
	TEST_ASSERT(user.equip_to_slot_if_possible(helmet, slot_head_str), "Could not equip helmet.")
	TEST_ASSERT_EQUAL(length(mask.overlays), 3, "A helmet did not add its own insulation.")
	var/image/shell = mask.overlays[3]
	worn = user.overlays_raw[HEAD_LAYER]
	TEST_ASSERT(shell.icon_state == worn.icon_state && shell.alpha > fabric.alpha, "Helmet did not mask the covered part of the head.")
	user.drop_from_inventory(helmet)
	TEST_ASSERT_EQUAL(length(mask.overlays), 2, "Removed helmet continued to mask the head.")
	qdel(helmet)
	user.drop_from_inventory(vest)
	TEST_ASSERT_EQUAL(length(mask.overlays), 1, "Removed armour continued to mask heat.")
	qdel(vest)
	var/obj/item/clothing/suit/space/softsuit = new(site)
	TEST_ASSERT(user.equip_to_slot_if_possible(softsuit, slot_wear_suit_str), "Could not equip softsuit.")
	TEST_ASSERT_EQUAL(length(mask.overlays), 1, "A uniform hidden by the softsuit should not mask the suit twice.")
	var/image/insulated = mask.overlays[1]
	TEST_ASSERT(insulated.alpha > fabric.alpha, "A softsuit did not replace the uniform's insulation.")
	TEST_ASSERT_EQUAL(body.sampled_contrast, uncovered, "A softsuit without a helmet dimmed the head.")
	user.drop_from_inventory(softsuit)
	qdel(softsuit)
	user.drop_from_inventory(uniform)
	TEST_ASSERT(!body.clothing_mask && !body.get_filter("thermal_clothing") && !(mask in user.vis_contents), "Removing the last garment left a mask.")
	TEST_ASSERT(user.equip_to_slot_if_possible(uniform, slot_w_uniform_str), "Could not put the uniform back on.")
	user.IgniteMob(2)
	TEST_ASSERT(!body.clothing_mask && !body.get_filter("thermal_clothing"), "Clothing masked flames.")
	user.ExtinguishMobCompletely()
	TEST_ASSERT(body.clothing_mask, "Extinguishing flames failed to restore clothing insulation.")

	air.temperature = T0C + 33
	user.update_thermal_signature(air)
	TEST_ASSERT(body.sampled_contrast < uncovered, "Warm surroundings did not reduce contrast.")
	air.temperature = user.bodytemperature
	user.update_thermal_signature(air)
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in user.vis_contents), "A body matching its surroundings retained a signature.")
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal_clothing) in user.vis_contents), "An ambient body retained its clothing mask.")
	air.temperature = T20C
	user.update_thermal_signature(air)
	body = locate() in user.vis_contents
	TEST_ASSERT(body?.clothing_mask, "A returning signature did not restore clothing insulation.")
	var/obj/structure/closet/locker = new(site)
	user.forceMove(locker)
	TEST_ASSERT(body.vis_flags & VIS_HIDE, "Contained occupant projects a thermal signature.")
	user.forceMove(site)
	TEST_ASSERT(!(body.vis_flags & VIS_HIDE), "Exiting a container did not restore the thermal signature.")
	qdel(locker)
	qdel(user)
	TEST_PASS("Insulation, ambient temperature and containment control thermal contrast.")
	return TRUE

/datum/unit_test/thermal_traces
	name = "MOB: Heat traces cool, discharge and stay out of inventory slots"
	groups = list("mob")

/datum/unit_test/thermal_traces/start_test()
	var/turf/site = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	TEST_ASSERT(site, "No test turf is available.")
	var/obj/item/reagent_containers/glass/beaker/vessel = new(site)
	vessel.reagents.add_reagent(/singleton/reagent/water, 10)
	vessel.reagents.set_temperature(T0C + 80)
	var/atom/movable/render_step/thermal/liquid = locate() in vessel.vis_contents
	TEST_ASSERT(liquid && liquid.sampled_temperature > T0C + 75, "Hot contents did not heat the beaker.")
	vessel.reagents.clear_reagents()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in vessel.vis_contents), "An empty beaker retained heat.")
	qdel(vessel)

	var/mob/living/carbon/human/user = new(site)
	var/obj/item/gun/projectile/pistol/gun = new(site)
	user.put_in_hands(gun)
	gun.leave_thermal_trace(T0C + 60, 20 SECONDS)
	var/atom/movable/render_step/thermal/barrel = locate() in gun.vis_contents
	TEST_ASSERT(barrel && (barrel.vis_flags & VIS_HIDE), "Inventory sprite was projected onto the thermal plane.")
	user.drop_from_inventory(gun)
	TEST_ASSERT(!(barrel.vis_flags & VIS_HIDE) && !barrel.held_heat, "Dropped gun retained its hand signature.")
	barrel.cooling_until = world.time + 10 SECONDS
	barrel.process()
	TEST_ASSERT(barrel.sampled_temperature < T0C + 60, "A hot gun did not cool.")
	barrel.cooling_until = world.time
	barrel.process()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in gun.vis_contents), "A cold gun still glows.")
	qdel(gun)
	qdel(user)

	var/obj/item/clothing/shoes/sneakers/black/shoes = new(site)
	var/obj/item/clothing/shoes/winter/boots = new(site)
	var/shoe_transfer = shoes.footprint_heat_transfer(T0C)
	var/boot_transfer = boots.footprint_heat_transfer(T0C)
	TEST_ASSERT(boot_transfer > 0 && boot_transfer < shoe_transfer && shoe_transfer < 1, "Footwear insulation did not reduce heat transfer.")
	TEST_ASSERT(shoes.footprint_heat_transfer(SHOE_MIN_COLD_PROTECTION_TEMPERATURE - 1) > shoe_transfer, "Shoes insulated below their cold rating.")

	var/obj/effect/temp_visual/thermal_footprint/bare = new(site, EAST, T0C + 37, T0C)
	var/obj/effect/temp_visual/thermal_footprint/shod = new(site, EAST, T0C + 37, T0C, shoe_transfer)
	var/obj/effect/temp_visual/thermal_footprint/insulated = new(site, EAST, T0C + 37, T0C, boot_transfer)
	TEST_ASSERT(shod.dir == EAST && PLANE_TO_TRUE(shod.plane) == THERMAL_PLANE && length(shod.filters), "A footprint lost its direction or thermal filter.")
	TEST_ASSERT(bare.duration > shod.duration && shod.duration > insulated.duration, "Insulated footprints should fade sooner.")
	TEST_ASSERT(bare.alpha > shod.alpha && shod.alpha > insulated.alpha && insulated.alpha > 0, "Footprint strength did not follow heat transfer.")
	var/list/fresh = thermal_color_matrix(T0C + 37 * shoe_transfer, 1)
	var/list/cooling = thermal_color_matrix(T0C + 37 * shoe_transfer / 2, 0.5)
	TEST_ASSERT(fresh[17] > cooling[17] && fresh[19] < cooling[19] && fresh[16] > cooling[16], "Cooling footprints should lose red, gain blue and fade.")
	qdel(bare)
	qdel(shod)
	qdel(insulated)
	qdel(shoes)
	qdel(boots)
	TEST_PASS("Residual heat expires, footwear insulates tracks, and hidden or empty items do not glow.")
	return TRUE

/datum/unit_test/thermal_cooling
	name = "MOB: Residual body heat follows clothing and local atmospheric conditions"
	groups = list("mob")

/datum/unit_test/thermal_cooling/start_test()
	var/turf/site = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	TEST_ASSERT(site, "No test turf is available.")
	var/datum/gas_mixture/air = new(CELL_VOLUME, T20C)
	air.adjust_gas(GAS_OXYGEN, MOLES_CELLSTANDARD)

	var/mob/living/carbon/human/user = new(site)
	user.bodytemperature = T0C + 37
	user.set_stat(DEAD)
	var/atom/movable/render_step/thermal/body = locate() in user.vis_contents
	TEST_ASSERT(body && body.sampled_temperature == round(user.bodytemperature, 0.25), "Death did not preserve the body's temperature.")
	user.adjust_corpse_temperature(air, 120)
	user.update_thermal_signature()
	var/uncovered = user.corpse_temperature
	TEST_ASSERT(uncovered > T20C && uncovered < user.bodytemperature, "Exposed body did not cool gradually.")
	TEST_ASSERT_EQUAL(body.sampled_temperature, round(uncovered, 0.25), "Thermal signature did not track cooling.")
	TEST_ASSERT_EQUAL(user.bodytemperature, T0C + 37, "Thermal vision changed medical body temperature.")
	user.adjust_corpse_temperature(air, 600)
	user.update_thermal_signature()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in user.vis_contents), "A room-temperature corpse retained a signature.")

	user.set_stat(CONSCIOUS)
	TEST_ASSERT(locate(/atom/movable/render_step/thermal) in user.vis_contents, "Revival did not restore living body heat.")
	var/obj/item/clothing/suit/storage/hooded/wintercoat/coat = new(site)
	TEST_ASSERT(user.equip_to_slot_if_possible(coat, slot_wear_suit_str), "Could not equip a winter coat.")
	user.set_stat(DEAD)
	user.adjust_corpse_temperature(air, 120)
	TEST_ASSERT(user.corpse_temperature > uncovered && user.corpse_temperature < user.bodytemperature, "A winter coat should slow cooling.")
	qdel(coat)

	user.reset_corpse_temperature()
	air.adjust_gas(GAS_OXYGEN, -MOLES_CELLSTANDARD / 2)
	user.adjust_corpse_temperature(air, 120)
	var/thin_air = user.corpse_temperature
	TEST_ASSERT(thin_air > uncovered && thin_air < user.bodytemperature, "Lower pressure should reduce heat loss.")
	user.reset_corpse_temperature()
	air.remove(air.total_moles)
	air.temperature = 0
	user.adjust_corpse_temperature(air, 120)
	TEST_ASSERT(user.corpse_temperature > thin_air && user.corpse_temperature < user.bodytemperature, "A vacuum should allow slow radiative heat loss.")

	air.temperature = T0C - 20
	air.adjust_gas(GAS_OXYGEN, MOLES_CELLSTANDARD)
	user.adjust_corpse_temperature(air, 600)
	user.update_thermal_signature()
	body = locate() in user.vis_contents
	TEST_ASSERT(body && body.sampled_temperature < T0C, "A frozen body should register as cold.")
	qdel(user)
	TEST_PASS("Residual heat fades with exposure, without changing medical temperature.")
	return TRUE

/datum/unit_test/thermal_sources
	name = "MOB: Thermal vision distinguishes cold gas, open flames and chemical lights"
	groups = list("mob")

/datum/unit_test/thermal_sources/start_test()
	var/turf/site = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	TEST_ASSERT(site, "No test turf is available.")
	var/obj/structure/machinery/portable_atmospherics/canister/oxygen/prechilled/tank = new(site)
	tank.update_icon()
	var/atom/movable/render_step/thermal/gas = locate() in tank.vis_contents
	TEST_ASSERT(gas, "A prechilled oxygen canister should be visible on thermals.")
	var/list/cold_gas = gas.color
	TEST_ASSERT(cold_gas[19] > cold_gas[17], "Cold gas should be bluer than it is red.")
	tank.air_contents.temperature = T20C
	tank.update_icon()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in tank.vis_contents), "Room temperature gas retained a cold signature.")
	tank.air_contents.temperature = T0C + 100
	tank.update_icon()
	TEST_ASSERT(locate(/atom/movable/render_step/thermal) in tank.vis_contents, "Canister failed to register hot gas.")
	tank.air_contents.remove(tank.air_contents.total_moles)
	tank.update_icon()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in tank.vis_contents), "Empty canister retained heat.")
	qdel(tank)

	for(var/machine_type in list(/obj/structure/machinery/atmospherics/unary/temperature/heater, /obj/structure/machinery/atmospherics/unary/temperature/freezer))
		var/obj/structure/machinery/atmospherics/unary/temperature/machine = new machine_type(site)
		machine.air_contents.adjust_gas(GAS_OXYGEN, MOLES_CELLSTANDARD)
		machine.air_contents.temperature = istype(machine, /obj/structure/machinery/atmospherics/unary/temperature/heater) ? T0C + 40 : T0C - 30
		machine.update_icon()
		var/atom/movable/render_step/thermal/reading = locate() in machine.vis_contents
		TEST_ASSERT(reading && abs(reading.sampled_temperature - machine.air_contents.temperature) < 1, "[machine_type] did not show its gas temperature.")
		machine.air_contents.remove(machine.air_contents.total_moles)
		machine.update_icon()
		TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in machine.vis_contents), "[machine_type] retained a thermal signature after venting.")
		qdel(machine)

	var/mob/living/carbon/human/user = new(site)
	var/obj/item/flashlight/flare/flare = new(site)
	user.put_in_hands(flare)
	flare.attack_self(user)
	var/atom/movable/render_step/thermal/flame = locate() in flare.vis_contents
	TEST_ASSERT(flame && (flame.vis_flags & VIS_HIDE), "A lit flare should not project heat from an inventory icon.")
	user.drop_from_inventory(flare)
	TEST_ASSERT(!(flame.vis_flags & VIS_HIDE), "Dropped flare did not expose its heat.")
	user.put_in_hands(flare)
	TEST_ASSERT(flame.vis_flags & VIS_HIDE, "Picking up a lit flare did not hide the inventory signature.")
	user.drop_from_inventory(flare)
	flare.turn_off()
	TEST_ASSERT(!(locate(/atom/movable/render_step/thermal) in flare.vis_contents), "Extinguished flare retained heat.")
	qdel(flare)

	var/obj/item/flashlight/flare/glowstick/stick = new(site)
	user.put_in_hands(stick)
	stick.attack_self(user)
	user.drop_from_inventory(stick)
	TEST_ASSERT(stick.on && !(locate(/atom/movable/render_step/thermal) in stick.vis_contents), "Chemical light should not register as fire.")
	qdel(stick)
	qdel(user)
	TEST_PASS("Thermal optics distinguish gas temperatures and exposed flames from chemical lights.")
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

/datum/unit_test/eye_emissive_blockers
	name = "MOB: Hair, worn items and tables block eye glow in visible layer order"
	groups = list("mob")

/datum/unit_test/eye_emissive_blockers/start_test()
	var/turf/site = get_turf(pick(GLOB.tdome1))
	var/mob/living/carbon/human/wearer = new(site)
	// This fringe covers one eye and has partially transparent pixels in profile.
	wearer.h_style = "80's Ponytail"
	wearer.f_style = "Full Beard"
	wearer.update_hair()
	var/image/hair = wearer.overlays_raw[HAIR_LAYER]
	TEST_ASSERT_EQUAL(length(hair.plane_overlay_siblings), 1, "The composed hairstyle needs one blocker.")
	var/mutable_appearance/hair_blocker = hair.plane_overlay_siblings[1]
	TEST_ASSERT(hair_blocker.icon == hair.icon && hair_blocker.icon_state == hair.icon_state, "The blocker must use the finished hair sprite.")

	var/obj/item/clothing/glasses/sunglasses/glasses = new(site)
	glasses.alpha = 128
	var/obj/item/clothing/head/hardhat/atmos/helmet = new(site)
	helmet.flags_inv = BLOCKHEADHAIR
	TEST_ASSERT(wearer.equip_to_slot_if_possible(glasses, slot_glasses_str), "Could not equip glasses.")
	TEST_ASSERT(wearer.equip_to_slot_if_possible(helmet, slot_head_str), "Could not equip helmet.")
	wearer.update_icon()

	hair = wearer.overlays_raw[HAIR_LAYER]
	TEST_ASSERT_EQUAL(length(hair.plane_overlay_siblings), 1, "Facial hair alone must still block glow.")
	hair_blocker = hair.plane_overlay_siblings[1]
	var/image/lenses = wearer.overlays_raw[GLASSES_LAYER]
	TEST_ASSERT_EQUAL(length(lenses.plane_overlay_siblings), 1, "Glasses need one blocker after rebuilding.")
	var/mutable_appearance/lens_blocker = lenses.plane_overlay_siblings[1]
	// BYOND folds the blocker matrix into the overlay's alpha when it is attached.
	var/image/worn_blocker
	for(var/image/overlay as anything in wearer.overlays)
		if(overlay.plane == lens_blocker.plane && overlay.layer == lens_blocker.layer && overlay.icon == lens_blocker.icon && overlay.icon_state == lens_blocker.icon_state)
			worn_blocker = overlay
			break
	TEST_ASSERT_NOTNULL(worn_blocker, "The glasses' blocker must be on the wearer.")
	TEST_ASSERT_EQUAL(worn_blocker.alpha, glasses.alpha, "The blocker must retain the glasses' opacity.")
	TEST_ASSERT(color_to_full_rgba_matrix(worn_blocker.color) ~= GLOB.em_block_color, "The attached blocker must not scale alpha twice.")
	TEST_ASSERT(lens_blocker.layer > MOB_EMISSIVE_LAYER && hair_blocker.layer > lens_blocker.layer, "Glasses and facial hair must cover the eyes in draw order.")

	var/image/headgear = wearer.overlays_raw[HEAD_LAYER]
	TEST_ASSERT_EQUAL(length(headgear.plane_overlay_siblings), 2, "Rebuilding must preserve one helmet blocker and one light.")
	var/mutable_appearance/helmet_blocker
	var/mutable_appearance/helmet_light
	for(var/mutable_appearance/part in headgear.plane_overlay_siblings)
		TEST_ASSERT_EQUAL(part.plane, MUTATE_PLANE(EMISSIVE_PLANE, wearer), "Helmet and eyes must use the same plane.")
		if(part.icon_state == helmet.emissive_state)
			helmet_light = part
		else if(part.icon_state == headgear.icon_state)
			helmet_blocker = part
	TEST_ASSERT(helmet_blocker && helmet_light, "Missing helmet silhouette or light.")
	TEST_ASSERT(helmet_blocker.layer > hair_blocker.layer && helmet_light.layer > helmet_blocker.layer, "The helmet must cover facial hair and leave its own light visible.")

	wearer.drop_from_inventory(glasses)
	qdel(glasses)
	var/obj/item/clothing/glasses/eyepatch/hud/patch = new(site)
	TEST_ASSERT(wearer.equip_to_slot_if_possible(patch, slot_glasses_str), "Could not equip the HUD patch.")
	wearer.update_icon()
	var/image/patch_image = wearer.overlays_raw[GLASSES_LAYER]
	var/mutable_appearance/patch_glow
	var/mutable_appearance/patch_blocker
	for(var/mutable_appearance/part in patch_image.plane_overlay_siblings)
		if(patch_image.plane_overlay_siblings[part] == "emissive")
			patch_glow = part
		else if(patch_image.plane_overlay_siblings[part] == "blocker")
			patch_blocker = part
	TEST_ASSERT(patch_blocker && patch_glow, "The HUD patch needs both a light and a blocker.")
	TEST_ASSERT(patch_blocker.layer < patch_glow.layer && patch_glow.layer < helmet_blocker.layer, "The patch must light up under the helmet without blocking itself.")

	wearer.mob_size = TABLE_CRAWL_MAX_MOB_SIZE - 1
	var/obj/structure/table/crawl_table = new(site)
	TEST_ASSERT_EQUAL(wearer.surface_elevation, site.get_surface_elevation(), "A mob on top of a table did not inherit its elevation.")
	// Moved() updates elevation before Move() finishes entering the crawl state.
	wearer.attempting_table_crawl = TRUE
	wearer.update_surface_elevation()
	TEST_ASSERT_EQUAL(wearer.surface_elevation, 0, "The crawl entry step applied the tabletop's elevation.")
	wearer.attempting_table_crawl = FALSE
	wearer.update_surface_elevation()
	wearer.start_crawling_under_table()
	TEST_ASSERT_EQUAL(wearer.surface_elevation, 0, "Crawling underneath a table applied the tabletop's elevation.")
	TEST_ASSERT_EQUAL(wearer.pixel_z, wearer.default_pixel_z, "The crawler retained the tabletop's pixel offset.")
	site.refresh_elevation()
	TEST_ASSERT_EQUAL(wearer.surface_elevation, 0, "A surface refresh raised the crawler onto the tabletop.")
	TEST_ASSERT(patch_glow.layer < TABLE_LAYER && helmet_light.layer < TABLE_LAYER, "The table must cover both worn lights.")
	wearer.stop_crawling_under_table()
	TEST_ASSERT_EQUAL(wearer.surface_elevation, site.get_surface_elevation(), "Leaving the crawl state did not restore normal surface elevation.")
	qdel(crawl_table)
	TEST_ASSERT(patch_glow.layer > MOB_EMISSIVE_LAYER && helmet_light.layer > patch_glow.layer, "Leaving the table must restore the worn layers.")
	patch.attack_self(wearer)
	patch_image = wearer.overlays_raw[GLASSES_LAYER]
	TEST_ASSERT_EQUAL(length(patch_image.plane_overlay_siblings), 1, "Switching off the patch must leave only its blocker.")
	qdel(wearer)
	return TEST_PASS("Eye glow and worn lights follow hair, clothing and table layers.")

/datum/unit_test/emissive_blocker_transitions
	name = "OBJECTS: Blockers follow initialization and door transitions"
	groups = list("mob", "machinery")

/datum/unit_test/emissive_blocker_transitions/start_test()
	var/turf/site = get_turf(pick(GLOB.tdome1))
	// Other test mobs on the spawn tiles can trigger the airlock's safety sensor.
	var/turf/door_site
	for(var/turf/simulated/floor/candidate in range(5, site))
		if((candidate in GLOB.tdome1) || candidate.contains_dense_objects() || (locate(/mob/living) in candidate))
			continue
		door_site = candidate
		break
	TEST_ASSERT_NOTNULL(door_site, "No clear floor for the airlock test.")
	var/obj/structure/machinery/door/airlock/glass/airlock = new(door_site)
	airlock.autoclose = FALSE
	// Force the motor so the test does not depend on area power. Let both animations finish.
	airlock.open(forced = TRUE)
	var/timeout = world.time + 2 SECONDS
	UNTIL(!airlock.operating || world.time >= timeout)
	var/mutable_appearance/open_blocker = airlock.generic_emissive_blocker
	var/open_ok = !airlock.operating && !airlock.density && open_blocker && open_blocker.icon_state == airlock.icon_state && open_blocker.layer < MOB_EMISSIVE_LAYER

	airlock.close(forced = TRUE)
	timeout = world.time + 2 SECONDS
	UNTIL(!airlock.operating || world.time >= timeout)
	var/mutable_appearance/closed_blocker = airlock.generic_emissive_blocker
	var/closed_ok = !airlock.operating && airlock.density && closed_blocker && closed_blocker.icon_state == airlock.icon_state && closed_blocker.layer > MOB_EMISSIVE_LAYER
	qdel(airlock)

	TEST_ASSERT(open_ok, "An open airlock must leave eye glow visible.")
	TEST_ASSERT(closed_ok, "Closing the airlock must restore the closed blocker above the eyes.")

	var/obj/structure/machinery/door/blast/shutters/open/shutter = new(door_site)
	TEST_ASSERT_EQUAL(shutter.generic_emissive_blocker?.layer, OPEN_DOOR_LAYER, "An initially open shutter must not block eyes.")
	shutter.force_close()
	TEST_ASSERT_EQUAL(shutter.generic_emissive_blocker?.icon_state, shutter.icon_state_closed, "A closed shutter needs its closed silhouette.")
	TEST_ASSERT_EQUAL(shutter.generic_emissive_blocker?.layer, shutter.closed_layer, "The shutter must use its own closed layer.")
	shutter.force_open()
	TEST_ASSERT_EQUAL(shutter.generic_emissive_blocker?.layer, OPEN_DOOR_LAYER, "Reopening the shutter must lower its blocker.")
	qdel(shutter)

	var/obj/structure/machinery/light/floor/fixture = new(door_site)
	fixture.UpdateOverlays()
	TEST_ASSERT_EQUAL(fixture.blocks_emissive, EMISSIVE_BLOCK_NONE, "The floor fixture should disable blocking.")
	TEST_ASSERT(!fixture.generic_emissive_blocker, "The fixture must not retain a map-preview blocker after initialization.")
	for(var/image/overlay as anything in fixture.overlays)
		if(overlay.plane == MUTATE_PLANE(EMISSIVE_PLANE, fixture))
			TEST_ASSERT(overlay.icon_state != "floortube_example", "The map-preview blocker must also be absent from the attached overlays.")
	qdel(fixture)
	return TEST_PASS("Door blockers follow their owners and floor lights do not block themselves.")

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

/datum/unit_test/item_offer
	name = "MOB: Item offers require an available hand in the selected pair"
	groups = list("mob")

/datum/unit_test/item_offer/proc/click_offer(atom/movable/screen/item_offer/offer, params = "left=1")
	offer.Click(null, null, params)

/datum/unit_test/item_offer/start_test()
	var/turf/origin = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(origin, "No test turf is available.")
	var/mob/living/carbon/human/giver = new(origin)
	var/mob/living/carbon/human/recipient = new(origin, SPECIES_VAURCA_BREEDER)
	var/obj/item/stack/material/steel/full/item = new(origin)
	var/obj/item/first = new(origin)
	var/obj/item/second = new(origin)
	TEST_ASSERT(giver.put_in_active_hand(item), "Could not hold the stack.")
	TEST_ASSERT(recipient.select_held_item_slot(BP_R_HAND), "Could not select the primary pair.")
	TEST_ASSERT(recipient.put_in_active_hand(first) && recipient.put_in_inactive_hand(second), "Could not fill the selected hands.")

	giver.give(recipient)
	var/atom/movable/screen/item_offer/offer = giver.item_offer
	TEST_ASSERT(offer && (offer in giver.vis_contents), "Give did not display an offer.")
	TEST_ASSERT(length(offer.filters) > length(item.filters), "The clickable offer lacked a highlight separate from the held stack.")
	world.push_usr(recipient, CALLBACK(src, PROC_REF(click_offer), offer))
	TEST_ASSERT(giver.is_holding(item) && giver.item_offer == offer, "An empty hand outside the selected pair allowed a transfer.")

	recipient.drop_from_inventory(second)
	item.canremove = FALSE
	world.push_usr(recipient, CALLBACK(src, PROC_REF(click_offer), offer))
	TEST_ASSERT(giver.is_holding(item), "An item that became non-removable was transferred.")
	item.canremove = TRUE
	giver.swap_hand()
	world.push_usr(recipient, CALLBACK(src, PROC_REF(click_offer), offer))
	TEST_ASSERT(recipient.is_holding(item) && !giver.is_holding(item), "Clicking did not transfer the original stack.")
	TEST_ASSERT_EQUAL(recipient.get_active_hand(), first, "The recipient's held item was displaced.")
	TEST_ASSERT_EQUAL(item.amount, item.max_amount, "Giving split the stack.")
	TEST_ASSERT(!giver.item_offer && !(offer in giver.vis_contents), "Accepting left a visible or pending offer.")

	qdel(item)
	qdel(first)
	qdel(second)
	qdel(giver)
	qdel(recipient)
	TEST_PASS("The recipient can take the original stack into a free hand of the selected pair.")
	return TRUE

/datum/unit_test/item_offer/snatch
	name = "MOB: Hovering and snatching a public item offer"

/datum/unit_test/item_offer/snatch/start_test()
	var/turf/origin = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(origin, "No test turf is available.")
	var/mob/living/carbon/human/giver = new(origin)
	var/mob/living/carbon/human/recipient = new(origin)
	var/mob/living/carbon/human/bystander = new(get_step(get_step(origin, EAST), EAST))
	var/obj/item/storage/toolbox/item = new(origin)
	TEST_ASSERT(giver.put_in_active_hand(item), "Could not hold the toolbox.")
	giver.give(recipient)
	var/atom/movable/screen/item_offer/offer = giver.item_offer
	TEST_ASSERT(offer, "The toolbox offer did not appear.")
	TEST_ASSERT_EQUAL(offer.plane, MUTATE_PLANE(GAME_PLANE, giver), "The offer was on the wrong plane for the giver's deck.")
	for(var/mob/viewer in list(giver, recipient, bystander))
		TEST_ASSERT(offer.available_to(viewer), "[viewer] could not hover over the offer.")
	var/image/highlight = offer.create_highlight()
	TEST_ASSERT_EQUAL(highlight.plane, offer.plane, "The hover glow was on a different plane from the offer.")
	TEST_ASSERT(!highlight.maptext && length(highlight.filters) > length(item.filters), "Hovering should show a glow without text.")
	TEST_ASSERT_EQUAL(highlight.loc, offer, "The hover redirected clicks to the giver instead of the offer.")
	TEST_ASSERT_EQUAL(highlight.pixel_x, 0, "The hover applied the offer's horizontal offset twice.")
	TEST_ASSERT_EQUAL(highlight.pixel_y, 0, "The hover applied the offer's vertical offset twice.")
	var/offer_glow = offer.filters[length(offer.filters)]
	var/hover_glow = highlight.filters[length(highlight.filters)]
	TEST_ASSERT_EQUAL(offer_glow:color, "[COLOR_RED]cc", "The offer lost its soft red glow.")
	TEST_ASSERT_EQUAL(hover_glow:color, COLOR_RED, "Hovering changed the glow away from red.")
	qdel(highlight)
	TEST_ASSERT(!offer.maptext && offer.mouse_opacity == MOUSE_OPACITY_ICON, "Hovering changed the shared offer.")

	world.push_usr(bystander, CALLBACK(src, PROC_REF(click_offer), offer))
	TEST_ASSERT(giver.is_holding(item) && giver.item_offer == offer, "A distant bystander took or cancelled the offer.")
	bystander.forceMove(origin)
	var/obj/item/first = new(origin)
	var/obj/item/second = new(origin)
	TEST_ASSERT(bystander.put_in_active_hand(first) && bystander.put_in_inactive_hand(second), "Could not fill the bystander's hands.")
	world.push_usr(bystander, CALLBACK(src, PROC_REF(click_offer), offer))
	TEST_ASSERT(giver.is_holding(item) && giver.item_offer == offer, "A bystander with full hands interrupted the offer.")
	bystander.drop_from_inventory(second)
	world.push_usr(bystander, CALLBACK(src, PROC_REF(click_offer), offer, "left=1;ctrl=1"))
	TEST_ASSERT(giver.item_offer == offer, "A bystander could decline someone else's offer.")
	world.push_usr(bystander, CALLBACK(src, PROC_REF(click_offer), offer))
	TEST_ASSERT(bystander.is_holding(item) && !giver.is_holding(item) && !recipient.is_holding(item), "A bystander could not snatch the original toolbox.")
	TEST_ASSERT(!giver.item_offer && !(offer in giver.vis_contents), "Snatching left the offer open.")

	qdel(item)
	qdel(first)
	qdel(second)
	qdel(giver)
	qdel(recipient)
	qdel(bystander)
	TEST_PASS("Public offers glow without labels and can be snatched in reach with a free hand.")
	return TRUE

/datum/unit_test/item_offer/cleanup
	name = "MOB: Help throws, cancelling offers and breaking reach"

/datum/unit_test/item_offer/cleanup/start_test()
	var/turf/origin = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(origin, "No test turf is available.")
	var/mob/living/carbon/human/giver = new(origin)
	var/mob/living/carbon/human/recipient = new(origin)
	var/obj/item/pen/item = new(origin)
	TEST_ASSERT(giver.put_in_active_hand(item), "Could not hold the pen.")
	giver.a_intent = I_HELP
	recipient.a_intent = I_HELP
	giver.throw_item(recipient)
	TEST_ASSERT(giver.item_offer && giver.is_holding(item), "A Help throw bypassed the offer.")
	world.push_usr(giver, CALLBACK(src, PROC_REF(click_offer), giver.item_offer))
	TEST_ASSERT(!giver.item_offer && giver.is_holding(item), "Clicking did not withdraw the offer.")

	COOLDOWN_RESET(giver, item_offer_cooldown)
	giver.give(recipient)
	TEST_ASSERT(giver.item_offer, "Could not create the decline test offer.")
	world.push_usr(recipient, CALLBACK(src, PROC_REF(click_offer), giver.item_offer, "left=1;ctrl=1"))
	TEST_ASSERT(!giver.item_offer && giver.is_holding(item), "Declining failed to leave the pen with its owner.")

	COOLDOWN_RESET(giver, item_offer_cooldown)
	giver.give(recipient)
	TEST_ASSERT(giver.item_offer, "Could not create the movement test offer.")
	recipient.forceMove(get_step(get_step(origin, EAST), EAST))
	TEST_ASSERT(!giver.item_offer && giver.is_holding(item), "An offer survived separation.")
	recipient.forceMove(origin)
	COOLDOWN_RESET(giver, item_offer_cooldown)
	giver.give(recipient)
	TEST_ASSERT(giver.item_offer, "Could not create the drop test offer.")
	giver.drop_from_inventory(item)
	TEST_ASSERT_NULL(giver.item_offer, "Dropping the item left the offer open.")
	TEST_ASSERT(giver.put_in_active_hand(item), "Could not recover the pen.")
	COOLDOWN_RESET(giver, item_offer_cooldown)
	giver.give(recipient)
	TEST_ASSERT(giver.item_offer, "Could not create the stow test offer.")
	TEST_ASSERT(giver.transfer_to_slot(item, slot_l_ear_str), "Could not tuck the pen behind the ear.")
	TEST_ASSERT_NULL(giver.item_offer, "Stowing the item on the same mob left the offer open.")
	TEST_ASSERT(giver.transfer_to_slot(item, giver.get_active_held_item_slot()), "Could not retrieve the pen.")
	recipient.throw_mode_on()
	giver.throw_item(recipient)
	TEST_ASSERT(!giver.item_offer && recipient.is_holding(item), "The mutual Help handoff failed.")

	qdel(item)
	qdel(giver)
	qdel(recipient)
	TEST_PASS("Withdrawing, declining, separating, dropping and stowing cancel offers. A ready recipient still catches a Help throw.")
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
	var/datum/component/drift/old_drift = victim.AddComponent(/datum/component/drift, EAST)
	TEST_ASSERT(!QDELETED(old_drift), "Could not establish an existing drift loop.")
	var/obj/item/grab/grip = user.make_grab(victim, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the passive grip.")
	TEST_ASSERT(QDELETED(old_drift) && !victim.GetComponent(/datum/component/drift), "Catching a drifting victim did not stop its loop.")
	TEST_ASSERT(SEND_SIGNAL(victim, COMSIG_MOVABLE_SPACEMOVE, NORTHEAST, TRUE) & COMSIG_MOVABLE_STOP_SPACEMOVE, "A held victim was allowed to drift independently.")
	var/obj/item/grab/reciprocal = victim.make_grab(user, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(reciprocal) && !QDELETED(grip), "Mutual passive holds were not preserved.")
	victim.weakened = 2
	victim.update_canmove()
	TEST_ASSERT(!victim.canmove && victim.lying, "A passive grip bypassed knockdown and movement restrictions.")
	TEST_ASSERT(QDELETED(reciprocal), "Knockdown did not release the victim's outgoing grip.")
	victim.weakened = 0
	victim.resting = FALSE
	victim.update_canmove()
	TEST_ASSERT(victim.canmove && !victim.lying, "A passive grip preserved stale knockdown effects.")
	reciprocal = victim.make_grab(user, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(reciprocal) && !QDELETED(grip), "Could not reestablish mutual passive holds after knockdown.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/struggle), "Could not tighten the mutual passive hold.")
	TEST_ASSERT(!QDELETED(reciprocal) && victim.is_holding(reciprocal), "An earlier grab stage forcibly released the victim's grip.")
	var/obj/item/non_removable_item = new(T)
	non_removable_item.canremove = FALSE
	TEST_ASSERT(victim.put_in_inactive_hand(non_removable_item), "Could not equip the non-removable item.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/neck), "Could not enter a chokehold.")
	TEST_ASSERT(victim.restrained() && !victim.canmove, "A chokehold did not immediately restrain the victim.")
	grip.current_grab.process_effect(grip)
	TEST_ASSERT(QDELETED(reciprocal) && !length(victim.get_active_grabs()), "A chokehold did not release the victim's outgoing grab.")
	TEST_ASSERT(victim.is_holding(non_removable_item), "A chokehold bypassed an ordinary item's unequip restriction.")
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "Dropping the victim's outgoing grip released the incoming chokehold.")
	// Bypass creation checks to simulate acquiring another grip during strangling.
	reciprocal = new(victim, user, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(reciprocal), "Could not construct the stranglehold fixture.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/kill), "Could not enter a stranglehold.")
	grip.choking = TRUE
	grip.current_grab.process_effect(grip)
	TEST_ASSERT(QDELETED(reciprocal) && !length(victim.get_active_grabs()), "An active stranglehold did not release a newly acquired grab.")
	TEST_ASSERT(victim.is_holding(non_removable_item), "An active stranglehold bypassed an ordinary item's unequip restriction.")
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "Releasing the victim's grab released the incoming stranglehold.")
	qdel(non_removable_item)
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/passive), "Could not relax the grip.")
	TEST_ASSERT(!victim.restrained() && victim.canmove, "Relaxing the grip left stale restraint or movement restrictions.")
	grip.transfer(/singleton/grab/normal/aggressive)
	TEST_ASSERT(!victim.canmove, "An aggressive grip did not stop movement immediately.")
	qdel(grip)
	TEST_ASSERT(victim.canmove && !victim.restrained(), "Releasing the grip did not immediately restore movement.")
	TEST_ASSERT(!length(victim.grabbed_by), "The released grip remained in the victim's incoming grips.")
	TEST_ASSERT(!(SEND_SIGNAL(victim, COMSIG_MOVABLE_SPACEMOVE, EAST, TRUE) & COMSIG_MOVABLE_STOP_SPACEMOVE), "Releasing the grab left its drift blocker registered.")
	var/datum/component/drift/self_drift = user.AddComponent(/datum/component/drift, EAST)
	grip = user.make_grab(user, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the self-grab fixture.")
	TEST_ASSERT(!QDELETED(self_drift), "A self-grab stopped its owner's drift loop.")
	TEST_ASSERT(!(SEND_SIGNAL(user, COMSIG_MOVABLE_SPACEMOVE, EAST, TRUE) & COMSIG_MOVABLE_STOP_SPACEMOVE), "A self-grab could be used to brake in space.")
	qdel(grip)
	qdel(self_drift)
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
	name = "MOB: Grab cleanup releases hands on participant deletion or invalid movement"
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
	var/obj/structure/machinery/disposal/small/bin = new(T)
	for(var/release_mode in list("move_to_floor", "move_to_disposal", "drop_into_disposal", "move_without_slot", "equip_other_holder"))
		user = new(T)
		target = new(T)
		grip = user.make_grab(target, /singleton/grab/simple)
		TEST_ASSERT(!QDELETED(grip), "Could not establish the [release_mode] fixture.")
		switch(release_mode)
			if("move_to_floor")
				grip.forceMove(T)
			if("move_to_disposal")
				TEST_ASSERT(bin.attackby(grip, user), "Direct disposal attackby did not consume the grab interaction.")
				TEST_ASSERT(!QDELETED(grip) && user.is_holding(grip), "Direct disposal attackby inserted an object grab token.")
				grip.forceMove(bin)
			if("drop_into_disposal")
				user.drop_from_inventory(grip, bin)
			if("move_without_slot")
				user.u_equip(grip)
				grip.forceMove(user)
			if("equip_other_holder")
				var/mob/living/carbon/human/recipient = new(T)
				TEST_ASSERT(!recipient.put_in_active_hand(grip), "Equipping a grab onto another holder reported success.")
				TEST_ASSERT_NULL(recipient.get_active_hand(), "Equipping a grab onto another holder left a deleted token in their hand.")
				qdel(recipient)
		TEST_ASSERT(QDELETED(grip), "[release_mode] left its grip alive until a later life tick.")
		TEST_ASSERT_NULL(grip.loc, "[release_mode] left a grab token in the world.")
		TEST_ASSERT_NULL(user.get_active_hand(), "[release_mode] left a phantom grip in the hand.")
		TEST_ASSERT(!length(target.grabbed_by) && !length(user.get_active_grabs()), "[release_mode] left stale grab references.")
		TEST_ASSERT_EQUAL(target.loc, T, "[release_mode] moved the grabbed target unexpectedly.")
		TEST_ASSERT(!grip.forceMove(bin), "A stale movement reference resurrected a deleted grab.")
		TEST_ASSERT(!user.put_in_active_hand(grip), "A deleted grab could be equipped again.")
		TEST_ASSERT_NULL(grip.loc, "A stale movement or equip reference returned a grab to the world.")
		qdel(target)
		qdel(user)
	user = new(T)
	var/mob/living/carbon/human/victim = new(T)
	grip = user.make_grab(victim, /singleton/grab/normal/passive)
	TEST_ASSERT(!QDELETED(grip), "Could not establish the rejected disposal fixture.")
	TEST_ASSERT(grip.resolve_attackby(bin, user), "A rejected disposal insertion fell through to ordinary item insertion.")
	TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "A rejected disposal insertion released the held grip.")
	TEST_ASSERT_EQUAL(victim.loc, T, "An oversized victim was placed in the small disposal.")
	TEST_ASSERT(!(grip in bin.contents), "A rejected disposal insertion placed the grab token in the bin.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/neck), "Could not establish a throwable grip.")
	TEST_ASSERT_EQUAL(grip.throw_held(), victim, "A valid throw did not resolve to the grabbed mob.")
	user.u_equip(grip)
	TEST_ASSERT_NULL(grip.throw_held(), "An unheld grab still returned a victim to throw.")
	TEST_ASSERT(QDELETED(grip) && isnull(grip.loc), "Throw validation left an unheld grab alive.")
	TEST_ASSERT(!length(victim.grabbed_by) && victim.canmove, "Throw validation left stale restraints.")
	qdel(victim)
	qdel(user)
	qdel(bin)
	TEST_PASS("Deletion and invalid movement clean up grabs immediately, and disposal insertion never inserts grab tokens.")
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
	TEST_ASSERT(istype(victim.alerts[ALERT_BUCKLED], /atom/movable/screen/alert/buckled), "Carrying did not show the buckle alert.")
	user.set_surface_elevation(user.surface_elevation + 8)
	TEST_ASSERT_EQUAL(victim.surface_elevation, user.surface_elevation, "The passenger did not inherit the carrier's height.")
	TEST_ASSERT_EQUAL(length(user.get_held_items()), 2, "The carry did not occupy both hands.")
	TEST_ASSERT_EQUAL(length(user.get_active_grabs()), 1, "The supporting hand was counted as a separate grab.")
	TEST_ASSERT(grip.transfer(/singleton/grab/normal/passive), "Could not relax the carry grip.")
	TEST_ASSERT_NULL(victim.buckled_to, "Leaving the carry left the passenger buckled.")
	TEST_ASSERT_NULL(user.buckled, "Leaving the carry left a phantom passenger on the carrier.")
	TEST_ASSERT_NULL(victim.alerts[ALERT_BUCKLED], "Leaving the carry retained the buckle alert.")
	TEST_ASSERT_EQUAL(victim.surface_elevation, T.get_surface_elevation(), "Leaving the carry did not restore walking elevation.")
	TEST_ASSERT_EQUAL(length(user.get_active_grabs()), 1, "Leaving the carry did not release its support hand.")
	TEST_ASSERT(user.is_holding(grip) && victim.canmove, "Leaving the carry destroyed the main grip or retained movement restrictions.")
	qdel(grip)
	qdel(victim)
	qdel(user)
	TEST_PASS("A carry requires both hand grips and releases its support grip and buckle when relaxed.")
	return TRUE

/datum/unit_test/buckle_support_elevation
	name = "MOB: Buckled patients use their support's elevation"
	groups = list("mob")

/datum/unit_test/buckle_support_elevation/start_test()
	var/turf/test_turf = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(test_turf, "No test turf is available.")
	var/mob/living/carbon/human/patient = new(test_turf)
	var/obj/structure/machinery/optable/robotics/chair = new(test_turf)
	TEST_ASSERT_NULL(chair.find_patient(), "The machinery chair recognized an unbuckled passerby as a patient.")
	var/obj/structure/machinery/optable/table = new(test_turf)
	var/obj/structure/bed/roller/roller = new(test_turf)
	var/obj/structure/closet/body_bag/bag = new(test_turf)
	var/walking_height = test_turf.get_surface_elevation()
	var/original_table_height = table.surface_height

	patient.resting = TRUE
	patient.update_canmove()
	table.suppressing = TRUE
	table.check_occupant(1)
	TEST_ASSERT_NULL(table.get_valid_occupant(), "The operating table accepted an unbuckled patient who was lying down.")
	TEST_ASSERT(!table.suppressing, "The neural suppressor remained active without a buckled patient.")

	patient.resting = FALSE
	patient.update_canmove()
	patient.anchored = TRUE
	TEST_ASSERT(!table.take_occupant(patient, patient), "The operating table accepted a patient it could not buckle.")
	TEST_ASSERT(!patient.lying, "The operating table laid the patient down before buckling succeeded.")
	patient.anchored = FALSE

	TEST_ASSERT(table.take_occupant(patient, patient), "The operating table rejected the patient.")
	TEST_ASSERT_EQUAL(patient.buckled_to, table, "Placing the patient did not buckle them to the operating table.")
	TEST_ASSERT(patient.lying, "The operating table did not lay the patient down after buckling.")
	TEST_ASSERT_EQUAL(table.get_valid_occupant(), patient, "The operating table did not register the secured patient.")
	TEST_ASSERT_EQUAL(patient.surface_elevation, table.surface_height, "The table did not retain its surface height when buckled.")
	TEST_ASSERT(table.vv_edit_var(NAMEOF(table, surface_height), 16), "View Variables rejected a valid table height.")
	TEST_ASSERT_EQUAL(patient.surface_elevation, 16, "Editing the table height did not update its buckled patient.")
	TEST_ASSERT(table.vv_edit_var(NAMEOF(table, surface_height), original_table_height), "View Variables could not restore the table height.")
	table.suppressing = TRUE
	table.unbuckle()
	TEST_ASSERT_NULL(table.get_valid_occupant(), "The operating table kept its released patient registered.")
	TEST_ASSERT(!table.suppressing, "The neural suppressor stayed on after unbuckling.")
	TEST_ASSERT(chair.buckle(patient, patient), "The machinery chair rejected the patient.")
	TEST_ASSERT_EQUAL(chair.get_valid_occupant(), patient, "The machinery chair did not register its buckled patient.")
	TEST_ASSERT_EQUAL(patient.surface_elevation, 0, "The machinery chair lifted its patient to the neighboring table.")
	chair.unbuckle()
	TEST_ASSERT_NULL(chair.get_valid_occupant(), "The machinery chair retained a released patient.")

	TEST_ASSERT(roller.buckle(bag), "The roller bed rejected a body bag.")
	TEST_ASSERT_EQUAL(bag.surface_elevation, 9, "The roller bed did not lift its occupant.")
	TEST_ASSERT_EQUAL(patient.surface_elevation, walking_height, "The roller bed's lift changed the walking surface.")
	roller.unbuckle()
	TEST_ASSERT_EQUAL(bag.surface_elevation, 0, "The roller bed left its unloaded body bag elevated.")

	qdel(bag)
	qdel(roller)
	qdel(table)
	qdel(chair)
	qdel(patient)
	TEST_PASS("Buckled height follows the support and the roller bed lifts only its occupant.")
	return TRUE

/obj/vehicle/buckle_rollback_test
	var/reject_rider = TRUE

/obj/vehicle/buckle_rollback_test/buckle(atom/movable/buckling_atom, mob/user)
	. = ..()
	if(reject_rider)
		return FALSE

/datum/unit_test/vehicle_load_buckle_rollback
	name = "MOB: Failed vehicle buckling restores the rider"
	groups = list("mob")

/datum/unit_test/vehicle_load_buckle_rollback/start_test()
	var/turf/vehicle_turf = get_turf(pick(GLOB.tdome1))
	var/turf/rider_turf = get_step(vehicle_turf, NORTH)
	TEST_ASSERT(vehicle_turf && rider_turf, "Adjacent test turfs are required.")
	var/obj/vehicle/buckle_rollback_test/vehicle = new(vehicle_turf)
	var/mob/living/carbon/human/rider = new(rider_turf)
	rider.set_dir(WEST)
	rider.facing_dir = WEST
	rider.pixel_x = 3
	rider.pixel_y = -2
	rider.layer = MOB_LAYER + 0.1
	var/original_layer = rider.layer

	TEST_ASSERT(!vehicle.load(rider), "The vehicle reported that a rejected rider loaded.")
	TEST_ASSERT_NULL(vehicle.load, "The vehicle retained the rejected load.")
	TEST_ASSERT_NULL(vehicle.buckled, "The vehicle retained a buckle after the failed load.")
	TEST_ASSERT_NULL(rider.buckled_to, "The rejected rider remained buckled.")
	TEST_ASSERT_NULL(rider.alerts[ALERT_BUCKLED], "The rejected rider retained the buckle alert.")
	TEST_ASSERT_EQUAL(rider.loc, rider_turf, "The rejected rider was not returned to their starting turf.")
	TEST_ASSERT(!rider.anchored, "The rejected rider remained anchored.")
	TEST_ASSERT_EQUAL(rider.dir, WEST, "The rejected rider did not regain their original direction.")
	TEST_ASSERT_EQUAL(rider.facing_dir, WEST, "The rejected rider lost their facing lock.")
	TEST_ASSERT_EQUAL(rider.layer, original_layer, "The rejected rider's original layer was lost.")
	TEST_ASSERT_EQUAL(rider.pixel_x, 3, "The rejected rider's horizontal offset was lost.")
	TEST_ASSERT_EQUAL(rider.pixel_y, -2, "The rejected rider's vertical offset was lost.")

	vehicle.reject_rider = FALSE
	TEST_ASSERT(vehicle.load(rider), "The vehicle could not load the rider after rollback.")
	TEST_ASSERT_EQUAL(rider.buckled_to, vehicle, "The successful retry did not buckle the rider.")
	qdel(vehicle)
	qdel(rider)
	TEST_PASS("A failed rider buckle rolls back the load and allows a successful retry.")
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
	name = "MOB: Hoists, anchored restraints, vertical grabs, and space swaps"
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
	var/turf/north_lower = get_step(lower, NORTH)
	var/turf/diagonal_lower = get_step(side_lower, NORTH)
	var/turf/side_upper = GET_TURF_ABOVE(side_lower)
	TEST_ASSERT(side_upper, "No neighboring vertical crossing is available.")
	// East-facing stairs also open the tile above their western bound.
	var/turf/west_upper = GET_TURF_ABOVE(get_step(lower, WEST))
	var/list/original_types = list(lower.type, upper.type, side_lower.type, side_upper.type, west_upper.type, north_lower.type, diagonal_lower.type)
	lower = lower.ChangeTurf(/turf/space)
	upper = upper.ChangeTurf(/turf/space)
	side_lower = side_lower.ChangeTurf(/turf/space)
	side_upper = side_upper.ChangeTurf(/turf/space)
	north_lower = north_lower.ChangeTurf(/turf/space)
	diagonal_lower = diagonal_lower.ChangeTurf(/turf/space)
	movement_test_atoms = list()
	// Always clean up and restore the test turfs, even when an assertion fails.
	var/result = check_space_swap(lower, side_lower, diagonal_lower) && check_movement(lower, upper, side_lower, side_upper)
	for(var/atom/movable/AM as anything in movement_test_atoms)
		if(!QDELETED(AM))
			qdel(AM)
	movement_test_atoms = null
	lower.ChangeTurf(original_types[1])
	upper.ChangeTurf(original_types[2])
	side_lower.ChangeTurf(original_types[3])
	side_upper.ChangeTurf(original_types[4])
	west_upper.ChangeTurf(original_types[5])
	north_lower.ChangeTurf(original_types[6])
	diagonal_lower.ChangeTurf(original_types[7])
	if(result)
		TEST_PASS("Hoists and anchored restraints suspend and release loads correctly, while grabs follow across decks and preserve space swaps without drifting.")
	return result

/datum/unit_test/grab_vertical_movement/proc/check_space_swap(turf/start, turf/destination, turf/diagonal)
	for(var/prone in list(FALSE, TRUE))
		var/mob/living/carbon/human/holder = new(start)
		var/mob/living/carbon/human/passer = new(destination)
		var/mob/living/carbon/human/victim = new(diagonal)
		movement_test_atoms += list(holder, passer, victim)
		holder.a_intent = I_HELP
		passer.a_intent = I_HELP
		victim.handcuffed = new /obj/item/handcuffs(victim)
		if(prone)
			victim.Weaken(10)
		victim.density = !prone
		var/obj/item/grab/grip = holder.make_grab(victim, /singleton/grab/normal/passive)
		TEST_ASSERT(!QDELETED(grip), "Could not establish the diagonal space grip.")
		TEST_ASSERT(!victim.has_gravity(), "The swap fixture requires zero gravity.")
		TEST_ASSERT(!victim.newtonian_move(NORTHEAST), "A held victim started drifting before the swap.")
		TEST_ASSERT(holder.can_swap_with(passer) && holder.swap_with_grabs(passer), "Could not swap past another person while holding a diagonal victim.")
		holder.handle_grabs_after_move(start, EAST, holder.glide_size)
		TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "The space swap broke the victim's grab.")
		if(prone)
			TEST_ASSERT(step(victim, NORTHEAST), "The prone victim's diagonal follow step failed.")
			TEST_ASSERT(!QDELETED(grip) && grip.validate_grab(), "The diagonal follow step broke the grab.")
		TEST_ASSERT_NULL(victim.GetComponent(/datum/component/drift), "The space swap or diagonal follow started an independent drift loop.")
		qdel(holder)
		qdel(passer)
		qdel(victim)
	var/obj/item/grab_movement_test/free_target = new(start)
	movement_test_atoms += free_target
	for(var/list/route in list(
		list(start, NORTHEAST),
		list(diagonal, SOUTHWEST),
		list(destination, NORTHWEST),
		list(get_step(start, NORTH), SOUTHEAST),
	))
		free_target.forceMove(route[1])
		TEST_ASSERT(step(free_target, route[2]), "An unheld target's diagonal step failed.")
		var/datum/component/drift/free_drift = free_target.GetComponent(/datum/component/drift)
		TEST_ASSERT(free_drift?.drifting_loop?.direction == route[2], "A diagonal step passed an angle instead of a direction to space drift.")
		qdel(free_drift)
	qdel(free_target)
	return TRUE

/datum/unit_test/grab_vertical_movement/proc/check_movement(turf/lower, turf/upper, turf/side_lower, turf/side_upper)
	upper = upper.ChangeTurf(/turf/simulated/open)
	side_upper = side_upper.ChangeTurf(/turf/simulated/open)
	for(var/load_type in list(/obj/item, /mob/living/carbon/human, /mob/living/silicon/robot))
		var/obj/structure/hoist/hoist = new(upper, EAST)
		var/atom/movable/load = new load_type(side_lower)
		movement_test_atoms += list(hoist, load)
		hoist.source_hook.forceMove(side_lower)
		TEST_ASSERT(hoist.attach_hoistee(load, null), "Could not clamp the [load_type] load.")
		TEST_ASSERT(hoist.move_dir(UP), "Could not raise the [load_type] load.")
		TEST_ASSERT_EQUAL(load.loc, side_upper, "The hoist left its load below the raised clamp.")
		TEST_ASSERT(!load.can_fall(side_lower), "The clamped [load_type] load could fall immediately after being raised.")
		// Model the falling subsystem removing a supported load from its queue.
		SSfalling.falling -= load
		load.multiz_falling = FALSE
		hoist.release_hoistee()
		TEST_ASSERT(!load.anchored && !load.buckled_to && load.can_fall(side_lower), "Detaching the [load_type] load left it suspended.")
		TEST_ASSERT(load in SSfalling.falling, "Detaching the [load_type] load did not resume falling checks.")
		if(ismob(load))
			TEST_ASSERT(hoist.attach_hoistee(load, null), "Could not reclamp the [load_type] load.")
			hoist.source_hook.unbuckle()
			TEST_ASSERT(!hoist.hoistee && !load.anchored && !load.buckled_to, "Self-unbuckling left a load clamped or anchored.")
		qdel(hoist)
		qdel(load)
	for(var/release_mode in list("detach", "move_load", "delete_hook", "delete_hoist", "break_hoist", "delete_load"))
		var/obj/structure/hoist/hoist = new(upper, EAST)
		// This type starts anchored, but this particular load was unanchored before use.
		var/obj/grab_movement_blocker/load = new(side_lower)
		load.anchored = FALSE
		movement_test_atoms += list(hoist, load)
		hoist.source_hook.forceMove(side_lower)
		TEST_ASSERT(hoist.attach_hoistee(load, null) && hoist.move_dir(UP), "Could not raise the [release_mode] fixture.")
		SSfalling.falling -= load
		load.multiz_falling = FALSE
		switch(release_mode)
			if("detach")
				hoist.release_hoistee()
			if("move_load")
				load.forceMove(upper)
			if("delete_hook")
				qdel(hoist.source_hook)
			if("delete_hoist")
				qdel(hoist)
			if("break_hoist")
				hoist.break_hoist()
			if("delete_load")
				qdel(load)
		if(!QDELETED(hoist))
			TEST_ASSERT_NULL(hoist.hoistee, "[release_mode] left a stale hoist load.")
		if(!QDELETED(load))
			TEST_ASSERT(!load.anchored && load.can_fall(GET_TURF_BELOW(get_turf(load))), "[release_mode] restored the type's anchoring instead of the load's previous state.")
			TEST_ASSERT(load in SSfalling.falling, "[release_mode] left an unsupported load outside falling checks.")
		qdel(hoist)
		qdel(load)
	var/obj/structure/bed/stool/chair/restraint = new(side_upper)
	var/mob/living/carbon/human/occupant = new(side_upper)
	movement_test_atoms += list(restraint, occupant)
	TEST_ASSERT(restraint.buckle(occupant), "Could not buckle the anchored-restraint fixture.")
	TEST_ASSERT(!occupant.anchored && !occupant.can_fall(side_lower), "A buckled occupant could fall away from an anchored restraint.")
	restraint.anchored = FALSE
	TEST_ASSERT(occupant.can_fall(side_lower), "An unanchored restraint provided false support.")
	restraint.anchored = TRUE
	SSfalling.falling -= occupant
	occupant.multiz_falling = FALSE
	restraint.unbuckle()
	TEST_ASSERT(occupant.can_fall(side_lower) && (occupant in SSfalling.falling), "Unbuckling from an anchored restraint did not resume falling.")
	qdel(restraint)
	qdel(occupant)
	upper = upper.ChangeTurf(/turf/space)
	side_upper = side_upper.ChangeTurf(/turf/space)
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

/datum/unit_test/mech_stair_ascent
	name = "MOB: Piloted mechs climb stairs onto clear landings"
	groups = list("map", "mob")
	map_path = list("runtime")

/datum/unit_test/mech_stair_ascent/start_test()
	var/area/hall = locate(/area/runtime/floor_one/main)
	var/obj/structure/stairs/staircase = locate() in hall
	TEST_ASSERT(staircase, "No staircase found in the lower hallway.")
	var/turf/top_step = get_turf(staircase)
	var/turf/landing = get_step(GET_TURF_ABOVE(top_step), staircase.dir)
	TEST_ASSERT(istype(landing, /turf/simulated/floor), "The stairs need a solid upper landing.")

	var/mob/living/heavy_vehicle/premade/ripley/loader/mech = new(get_step(top_step, REVERSE_DIR(staircase.dir)))
	var/mob/living/carbon/human/pilot = new(mech.loc)
	mech.hatch_closed = FALSE
	mech.power = MECH_POWER_ON
	mech.set_dir(staircase.dir)
	var/boarded = mech.enter(pilot, instant = TRUE)

	// Forward throttle follows the mech's facing, regardless of the stair direction.
	mech.relaymove(pilot, NORTH)
	var/reached_top = mech.loc == top_step
	var/obj/grab_movement_blocker/blocker = new(landing)
	mech.next_mecha_move = 0
	mech.relaymove(pilot, NORTH)
	var/stayed_on_stairs = mech.loc == top_step
	qdel(blocker)

	mech.next_mecha_move = 0
	mech.relaymove(pilot, NORTH)
	var/ascended = mech.loc == landing
	var/pilot_aboard = pilot.loc == mech && (pilot in mech.pilots)
	qdel(mech)
	qdel(pilot)

	var/obj/vehicle/unicycle/cycle = new(top_step)
	cycle.set_dir(staircase.dir)
	var/cycle_ascended = staircase.stair_ascend(cycle) && cycle.loc == landing
	var/turf/opening = GET_TURF_ABOVE(top_step)
	var/cycle_can_fall = cycle.can_fall(top_step, opening)
	cycle.flying = TRUE
	var/flying_can_fall = cycle.can_fall(top_step, opening)
	qdel(cycle)

	TEST_ASSERT(cycle_ascended, "An ordinary vehicle could not ascend onto a solid landing.")
	TEST_ASSERT(cycle_can_fall && !flying_can_fall, "An ordinary vehicle ignored the opening or its flight state.")
	TEST_ASSERT(boarded, "The pilot could not enter the loader.")
	TEST_ASSERT(reached_top, "The loader could not drive onto the top step.")
	TEST_ASSERT(stayed_on_stairs, "The loader moved through a blocked landing.")
	TEST_ASSERT(ascended, "The loader could not ascend onto the cleared landing.")
	TEST_ASSERT(pilot_aboard, "The pilot was lost during the ascent.")
	return TEST_PASS("The loader and its pilot ascended once the landing was clear.")

/datum/unit_test/mech_controls
	name = "MOB: Mech controls respect thrusters, charge, turn delays and damage types"
	groups = list("map", "mob")
	map_path = list("runtime")
	priority = 1100 // Run timed interactions after the checks of the initial map layout.

/datum/unit_test/mech_controls/start_test()
	var/area/hall = locate(/area/runtime/floor_one/main)
	var/obj/structure/stairs/staircase = locate() in hall
	TEST_ASSERT(staircase, "No staircase found in the lower hallway.")
	var/turf/below = get_turf(staircase)
	var/turf/simulated/open/opening = GET_TURF_ABOVE(below)
	TEST_ASSERT(istype(opening) && opening.is_hole, "No opening above the staircase.")
	var/mob/living/heavy_vehicle/premade/light/salvage/mech = new(get_step(opening, staircase.dir))
	var/mob/living/carbon/human/pilot = new(mech.loc)
	pilot.disconnect_time = world.realtime
	var/result = check_controls(mech, pilot, below, opening)
	qdel(mech)
	qdel(pilot)
	if(result)
		TEST_PASS("The salvage mech respected power, turning, hover and damage checks.")
	return result

/datum/unit_test/mech_controls/proc/check_controls(mob/living/heavy_vehicle/mech, mob/living/carbon/human/pilot, turf/below, turf/simulated/open/opening)
	mech.hatch_closed = FALSE
	TEST_ASSERT(mech.enter(pilot, instant = TRUE), "The pilot could not board the salvage mech.")
	var/obj/item/cell/cell = mech.body.cell
	mech.body.cell = null
	mech.toggle_power(pilot)
	mech.body.cell = cell
	TEST_ASSERT_EQUAL(mech.power, MECH_POWER_OFF, "The mech started without a cell.")
	cell.charge = 1
	mech.toggle_power(pilot)
	TEST_ASSERT(!mech.hud_power_control.toggled && mech.power == MECH_POWER_OFF, "Low charge indicated a successful startup.")
	TEST_ASSERT(mech.can_fall(below, opening), "The powered-off thrusters stopped a fall.")

	cell.charge = cell.maxcharge
	mech.toggle_power(pilot)
	TEST_ASSERT(mech.hud_power_control.toggled && mech.power == MECH_POWER_ON, "The charged mech failed to start.")
	cell.charge = 1
	TEST_ASSERT(mech.can_fall(below, opening), "Undercharged thrusters stopped a fall.")
	var/arm_cost = mech.arms.power_use * CELLRATE
	TEST_ASSERT(!mech.checked_use_cell(arm_cost), "Undercharged manipulators could operate.")
	cell.charge = cell.maxcharge
	TEST_ASSERT(mech.checked_use_cell(arm_cost), "Charged manipulators could not operate.")
	TEST_ASSERT_EQUAL(cell.charge, cell.maxcharge - arm_cost, "The manipulators drew the wrong charge.")
	var/before_hover = cell.charge
	TEST_ASSERT(!mech.can_fall(below, opening), "Working thrusters failed to arrest a fall.")
	TEST_ASSERT_EQUAL(cell.charge, before_hover - (mech.legs.power_use * CELLRATE) / 2, "Hovering drew the wrong charge.")

	mech.set_dir(EAST)
	var/turf/start = get_turf(mech)
	pilot.facedir(NORTH)
	TEST_ASSERT(mech.dir == NORTH && mech.loc == start, "Facing north applied throttle or failed to turn.")
	TEST_ASSERT_EQUAL(mech.next_mecha_turn, world.time + mech.legs.turn_delay, "Movement delay overrode the faster turn delay.")
	mech.next_mecha_turn = 0
	pilot.facedir(SOUTH)
	TEST_ASSERT(mech.dir == SOUTH && mech.loc == start, "Facing south applied reverse throttle or failed to turn.")

	mech.adjustFireLoss(5, mech.arms)
	mech.adjustBruteLoss(3)
	TEST_ASSERT_EQUAL(mech.arms.burn_damage, 5, "Targeted burns did not damage the wiring.")
	TEST_ASSERT_EQUAL(mech.getBruteLoss(), 3, "Untargeted impacts did not inflict brute damage.")
	mech.forceMove(opening)
	var/deadline = world.time + 5 SECONDS
	UNTIL(!mech.multiz_falling || world.time >= deadline)
	TEST_ASSERT(mech.loc == opening && !mech.multiz_falling, "The powered mech did not stabilize over the opening.")
	QDEL_NULL(mech.legs.motivator)
	TEST_ASSERT(mech.can_fall(below, opening), "Thrusters without an actuator stopped a fall.")
	deadline = world.time + 5 SECONDS
	UNTIL(mech.loc != opening || world.time >= deadline)
	TEST_ASSERT_EQUAL(mech.loc, below, "The stationary mech remained suspended after losing its actuator.")
	return TRUE

/datum/unit_test/mech_hardpoints
	name = "MOB: Mech hardpoints preserve equipment on rejected or interrupted changes"
	groups = list("map", "mob")
	map_path = list("runtime")
	priority = 1100 // Run timed interactions after the checks of the initial map layout.
	var/mob/living/heavy_vehicle/premade/ripley/loader/sol/damaged/mech
	var/mob/living/carbon/human/technician
	var/obj/item/mecha_equipment/clamp/clamp
	var/obj/item/mecha_equipment/mounted_system/combat/gauss/weapon

/datum/unit_test/mech_hardpoints/start_test()
	var/area/hall = locate(/area/runtime/floor_one/main)
	var/turf/site = locate(/turf/simulated/floor) in hall
	TEST_ASSERT(site, "No floor for the hardpoint test.")
	mech = new(site)
	technician = new(site)
	// A clientless human otherwise falls asleep during the timed interactions.
	technician.disconnect_time = world.realtime
	clamp = new(site)
	weapon = new(site)
	var/result = check_hardpoints()
	qdel(weapon)
	qdel(clamp)
	qdel(mech)
	qdel(technician)
	return result

/datum/unit_test/mech_hardpoints/proc/lock_hardpoints()
	SIGNAL_HANDLER
	mech.hardpoints_locked = TRUE

/datum/unit_test/mech_hardpoints/proc/check_hardpoints()
	TEST_ASSERT(technician.put_in_active_hand(weapon), "The technician could not hold the weapon.")
	TEST_ASSERT(!mech.install_system(weapon, HARDPOINT_LEFT_HAND, technician), "The Ripley accepted a weapon without combat software.")
	TEST_ASSERT_EQUAL(technician.get_active_hand(), weapon, "The failed installation dropped the weapon.")
	technician.drop_from_inventory(weapon, get_turf(technician))
	TEST_ASSERT(technician.put_in_active_hand(clamp), "The technician could not hold the clamp.")
	TEST_ASSERT(!mech.install_system(clamp, HARDPOINT_BACK, technician), "A clamp fit in the back slot.")
	RegisterSignal(technician, COMSIG_DO_AFTER_BEGAN, PROC_REF(lock_hardpoints))
	TEST_ASSERT(!mech.install_system(clamp, HARDPOINT_LEFT_HAND, technician), "A lock applied during installation was ignored.")
	UnregisterSignal(technician, COMSIG_DO_AFTER_BEGAN)
	TEST_ASSERT(mech.hardpoints_locked, "Installation did not reach the timed action.")
	TEST_ASSERT_EQUAL(technician.get_active_hand(), clamp, "The interrupted installation lost the clamp.")
	mech.hardpoints_locked = FALSE
	TEST_ASSERT(mech.install_system(clamp, HARDPOINT_LEFT_HAND, technician), "The compatible clamp failed to install.")

	RegisterSignal(technician, COMSIG_DO_AFTER_BEGAN, PROC_REF(lock_hardpoints))
	TEST_ASSERT(!mech.remove_system_interact(HARDPOINT_LEFT_HAND, technician), "A lock applied during removal was ignored.")
	UnregisterSignal(technician, COMSIG_DO_AFTER_BEGAN)
	TEST_ASSERT(clamp.loc == mech && clamp.owner == mech && mech.hardpoints[HARDPOINT_LEFT_HAND] == clamp && mech.hardpoints_locked, "A locked clamp left its hardpoint.")
	mech.hardpoints_locked = FALSE
	TEST_ASSERT(mech.remove_system_interact(HARDPOINT_LEFT_HAND, technician), "The unlocked removal reported failure.")
	TEST_ASSERT(!clamp.owner && !mech.hardpoints[HARDPOINT_LEFT_HAND] && clamp.loc == technician, "The removed clamp was not handed back.")
	return TEST_PASS("The Ripley rejected unsupported equipment and respected a mid-removal lock.")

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
	TEST_ASSERT_EQUAL(length(HUD.hand_hud_objects), 4, "The HUD did not create one button for each hand.")
	HUD.rebuild_hands(list("test_hand_3"), list())
	TEST_ASSERT_EQUAL(length(HUD.hand_hud_objects), 4, "Rebuilding a registered hand duplicated its button.")
	var/atom/movable/screen/inventory/hand/extra_button
	for(var/atom/movable/screen/inventory/hand/button in HUD.hand_hud_objects)
		var/is_left = button.slot_id == BP_L_HAND || button.slot_id == "test_hand_3"
		TEST_ASSERT_EQUAL(button.disabled_hand_overlay.icon_state, is_left ? "l_hand_disabled" : "r_hand_disabled", "A HUD button used the wrong hand's status overlay.")
		if(button.slot_id == "test_hand_3")
			extra_button = button
	TEST_ASSERT(user.select_held_item_slot("test_hand_3"), "Could not select the extra hand.")
	TEST_ASSERT(!user.select_held_item_slot("missing_hand"), "An unregistered hand could be selected.")
	TEST_ASSERT_EQUAL(user.get_active_held_item_slot(), "test_hand_3", "An invalid selection changed the active hand.")
	user.remove_held_item_slot("test_hand_3")
	TEST_ASSERT(QDELETED(extra_button), "Removing a hand left its HUD button alive.")
	TEST_ASSERT_EQUAL(length(HUD.hand_hud_objects), 3, "Removing a hand left a duplicate or missing HUD button.")
	TEST_ASSERT_EQUAL(length(user.overlays_raw[L_HAND_LAYER]), 1, "Removing the extra hand erased another hand's sprite.")
	var/list/buttons = HUD.hand_hud_objects.Copy()
	user.hud_used = null
	qdel(HUD)
	for(var/atom/movable/screen/inventory/hand/button as anything in buttons)
		TEST_ASSERT(QDELETED(button), "Deleting the HUD left an orphaned hand button.")
	user.remove_held_item_slot(BP_L_HAND)
	TEST_ASSERT_EQUAL(length(user.overlays_raw[L_HAND_LAYER]), 0, "Removing the last left hand left a stale sprite.")
	qdel(first)
	qdel(second)
	qdel(user)
	TEST_PASS("Extra hand slots preserve held sprites and selection, use correct status overlays, and clean up HUD buttons.")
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
	victim.AddElement(/datum/element/dwarfism)
	TEST_ASSERT_EQUAL(grip.current_grab.get_break_chance(grip), 97, "Dwarfism did not reduce the final escape chance by 3%.")
	victim.mob_strength = 1.8
	TEST_ASSERT_EQUAL(grip.current_grab.get_break_chance(grip), equal_size - 3, "Dwarfism did not modify the ordinary resistance chance.")
	victim.mob_strength = 0
	TEST_ASSERT_EQUAL(grip.current_grab.get_break_chance(grip), 0, "Dwarfism allowed escape from an otherwise inescapable grab.")
	victim.RemoveElement(/datum/element/dwarfism)
	victim.mob_strength = 1.8
	TEST_ASSERT_EQUAL(grip.current_grab.get_break_chance(grip), equal_size, "Removing Dwarfism left its resistance penalty behind.")
	qdel(user)
	qdel(victim)
	TEST_PASS("Resistance produces bounded probabilities for fractional strength and signed size differences.")
	return TRUE

/datum/unit_test/grab_load_accounting
	name = "MOB: Physical loads count once and successful pushes allow following"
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
	if(!check_push_following(T))
		return FALSE
	TEST_PASS("Mass delay counts distinct loads once and successful pushes let the pusher follow safely.")
	return TRUE

/datum/unit_test/grab_load_accounting/proc/check_push_following(turf/site)
	var/list/lane
	for(var/turf/simulated/floor/candidate in range(5, site))
		var/list/candidate_lane = list(candidate)
		var/turf/next_tile = candidate
		for(var/step_index in 1 to 3)
			next_tile = get_step(next_tile, EAST)
			if(!next_tile)
				break
			candidate_lane += next_tile
		if(length(candidate_lane) != 4)
			continue
		var/clear = TRUE
		for(var/turf/tile as anything in candidate_lane)
			if(!istype(tile, /turf/simulated/floor) || tile.density || tile.contains_dense_objects() || (locate(/mob) in tile))
				clear = FALSE
				break
		if(clear)
			lane = candidate_lane
			break
	TEST_ASSERT(lane, "No clear four-tile lane is available for pushing.")
	var/mob/living/carbon/human/pusher = new(lane[1])
	var/obj/item/pushed = new(lane[2])
	pushed.density = TRUE
	pushed.mass = pusher.get_lift_capacity() / 2
	var/light_push_delay = pusher.get_push_movement_delay(pushed)
	TEST_ASSERT(light_push_delay > 0, "Pushing a light object did not impose any movement penalty.")
	TEST_ASSERT_EQUAL(pusher.get_load_movement_delay(pushed), 0, "The pushing penalty changed ordinary carrying rules.")
	pushed.mass = pusher.get_lift_capacity() * 3
	var/heavy_push_delay = pusher.get_push_movement_delay(pushed)
	TEST_ASSERT(heavy_push_delay > light_push_delay, "A heavy object was no slower to push than a light one.")
	pusher.mob_strength *= 2
	TEST_ASSERT(pusher.get_push_movement_delay(pushed) < heavy_push_delay, "Greater strength did not reduce the heavy object's pushing penalty.")
	pusher.mob_strength /= 2
	pushed.mass = pusher.get_lift_capacity() * 2
	pusher.set_glide_size(initial(pusher.glide_size) / 2)
	TEST_ASSERT(pusher.Move(lane[2], EAST), "A successful object push still blocked the walking step.")
	TEST_ASSERT(pusher.loc == lane[2] && pushed.loc == lane[3], "The pusher did not follow into the vacated tile.")
	TEST_ASSERT_EQUAL(pushed.glide_size, pusher.glide_size, "The pushed object did not share the pusher's glide speed.")
	TEST_ASSERT(pusher.Move(lane[3], EAST), "A second push required a separate walking step.")
	TEST_ASSERT(pusher.loc == lane[3] && pushed.loc == lane[4], "Continuous pushing did not advance both objects once per step.")

	pusher.forceMove(lane[1])
	pushed.forceMove(lane[2])
	var/obj/grab_movement_blocker/blocker = new(lane[3])
	TEST_ASSERT(!pusher.Move(lane[2], EAST), "The pusher advanced through an object that could not move.")
	TEST_ASSERT(pusher.loc == lane[1] && pushed.loc == lane[2], "A blocked push moved the pusher or object.")
	qdel(blocker)
	pushed.anchored = TRUE
	TEST_ASSERT(!pusher.Move(lane[2], EAST), "The pusher advanced through an anchored object.")
	pushed.anchored = FALSE
	blocker = new(lane[2])
	blocker.layer = BELOW_OBJ_LAYER
	TEST_ASSERT(!pusher.Move(lane[2], EAST), "Following a push bypassed a second obstacle on the tile.")
	TEST_ASSERT(pusher.loc == lane[1] && pushed.loc == lane[3], "The blocked follow-up did not leave the successful push intact.")
	TEST_ASSERT(!pusher.now_pushing && !pusher.push_follow_target, "A failed follow-up left stale pushing state.")
	qdel(blocker)
	TEST_ASSERT(pusher.Move(lane[2], EAST), "A blocked follow-up prevented the next ordinary walking step.")
	qdel(pushed)

	pusher.forceMove(lane[1])
	pusher.set_intent(I_HURT)
	var/mob/living/carbon/human/pushed_person = new(lane[2])
	pushed_person.set_intent(I_HURT)
	TEST_ASSERT(!pusher.can_swap_with(pushed_person), "The shove fixture would swap instead of pushing.")
	TEST_ASSERT(pusher.get_push_movement_delay(pushed_person) >= MINIMUM_PUSH_DELAY, "Pushing a person did not impose the minimum movement penalty.")
	TEST_ASSERT(pusher.Move(lane[2], EAST), "A successful shove did not let the pusher follow.")
	TEST_ASSERT(pusher.loc == lane[2] && pushed_person.loc == lane[3], "The pusher did not follow into the person's vacated tile.")
	TEST_ASSERT_EQUAL(pushed_person.glide_size, pusher.glide_size, "The pushed person did not share the pusher's glide speed.")
	TEST_ASSERT(pusher.Move(lane[3], EAST), "A second shove required a separate walking step.")
	TEST_ASSERT(pusher.loc == lane[3] && pushed_person.loc == lane[4], "Continuous shoving did not advance both people once per step.")

	pusher.forceMove(lane[1])
	pushed_person.forceMove(lane[2])
	blocker = new(lane[3])
	TEST_ASSERT(!pusher.Move(lane[2], EAST), "The pusher advanced through a person whose movement was blocked.")
	TEST_ASSERT(pusher.loc == lane[1] && pushed_person.loc == lane[2], "A blocked shove moved either person.")
	qdel(blocker)
	pushed_person.status_flags &= ~CANPUSH
	TEST_ASSERT(!pusher.Move(lane[2], EAST), "The follow-up movement bypassed the target's push immunity.")
	TEST_ASSERT(pusher.loc == lane[1] && pushed_person.loc == lane[2], "An immune target or its pusher changed tiles.")
	pushed_person.status_flags |= CANPUSH
	pusher.set_intent(I_HELP)
	TEST_ASSERT(!pusher.Move(lane[2], EAST), "Help intent shoved a person who was not willing to swap.")
	pushed_person.set_intent(I_HELP)
	pusher.Move(lane[2], EAST)
	TEST_ASSERT(pusher.loc == lane[2] && pushed_person.loc == lane[1], "An ordinary help-intent swap became a shove.")
	TEST_ASSERT(!pusher.now_pushing && !pusher.push_follow_target, "Shoving or swapping left stale pushing state.")
	qdel(pushed_person)
	qdel(pusher)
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
	name = "MOB: Offhand cleanup handles deletion, bulk dropping, and movement safely"
	groups = list("mob")

/datum/unit_test/offhand_deletion_lifecycle/start_test()
	var/turf/T = get_turf(pick(GLOB.tdome1))
	TEST_ASSERT(T, "No test turf is available.")
	for(var/release_mode in list("delete_support", "release_reservation", "delete_primary", "delete_holder", "drop_held_items", "drop_support_first", "move_to_floor", "move_to_container", "move_without_slot", "prepare_support", "throw_support", "equip_other_holder"))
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
			if("drop_held_items")
				user.drop_held_items()
			if("drop_support_first")
				user.held_item_slots = reverseList(user.held_item_slots)
				user.drop_held_items()
			if("move_to_floor")
				support.forceMove(T)
			if("move_to_container")
				var/obj/item/storage/backpack/container = new(T)
				TEST_ASSERT(support.resolve_attackby(container, user), "An offhand interaction fell through to ordinary item handling.")
				TEST_ASSERT(!QDELETED(support) && R.validate(), "An offhand interaction damaged its reservation.")
				support.forceMove(container)
				TEST_ASSERT_NULL(support.loc, "Moving support into a container did not delete it immediately.")
				qdel(container)
			if("move_without_slot")
				user.u_equip(support)
				support.forceMove(user)
			if("prepare_support")
				TEST_ASSERT(!user.prepare_for_slotmove(support), "Slot preparation reported success after deleting the support.")
			if("throw_support")
				TEST_ASSERT(user.select_held_item_slot(R.support_slot), "Could not select the supporting hand.")
				user.a_intent = I_DISARM
				TEST_ASSERT(user.throw_item(T), "Throwing the support did not consume the action.")
			if("equip_other_holder")
				var/mob/living/carbon/human/recipient = new(T)
				TEST_ASSERT(!recipient.equip_to_slot(support, recipient.get_active_held_item_slot()), "Equipping support onto another holder reported success.")
				TEST_ASSERT_NULL(recipient.get_active_hand(), "Equipping support onto another holder left a deleted token in their hand.")
				qdel(recipient)
		TEST_ASSERT(QDELETED(R) && QDELETED(support), "[release_mode] left a reservation or support alive.")
		TEST_ASSERT_EQUAL(support.destroy_calls, 1, "[release_mode] entered the offhand destructor more than once.")
		TEST_ASSERT_NULL(support.reservation, "[release_mode] left ownership on the deleted support.")
		TEST_ASSERT_NULL(R.support, "[release_mode] retained the deleted support on its reservation.")
		TEST_ASSERT_NULL(support.loc, "[release_mode] returned the deleted support to the world.")
		if(!QDELETED(item))
			TEST_ASSERT_NULL(item.hand_reservation, "[release_mode] retained the primary's reservation.")
			var/expected_notifications = (release_mode == "delete_primary" || release_mode == "delete_holder") ? 0 : 1
			TEST_ASSERT_EQUAL(item.support_losses, expected_notifications, "[release_mode] notified support loss an unexpected number of times.")
		if(!QDELETED(user))
			TEST_ASSERT(!user.is_holding(support), "[release_mode] left a phantom held support.")
			user.drop_from_inventory(support, T)
			TEST_ASSERT_NULL(support.loc, "Dropping a stale support reference returned it to the world.")
			TEST_ASSERT(!user.put_in_active_hand(support), "A deleted support could be equipped again.")
		TEST_ASSERT(!support.forceMove(T), "A stale movement reference resurrected a deleted support.")
		TEST_ASSERT_NULL(support.loc, "A stale movement reference returned support to the world.")
		qdel(item)
		qdel(user)
	var/obj/item/offhand/orphan = new(T)
	orphan.forceMove(T)
	TEST_ASSERT(QDELETED(orphan), "An unowned offhand survived movement.")
	TEST_ASSERT_NULL(orphan.loc, "An unowned offhand remained in the world after movement.")
	TEST_PASS("Deletion, bulk dropping, and invalid movement release support exactly once without returning it to the world.")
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
