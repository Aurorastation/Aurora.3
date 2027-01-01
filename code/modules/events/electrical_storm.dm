/datum/event/electrical_storm
	announceWhen = 0		// Warn them shortly before it begins.
	startWhen = 30
	endWhen = 60			// Set in start()
	ic_name = "an electrical storm"
	has_skybox_image = TRUE
	var/list/valid_apcs
	var/global/lightning_color
	var/storm_damage

/datum/event/electrical_storm/Destroy(force)
	valid_apcs = null
	. = ..()

/datum/event/electrical_storm/get_skybox_image()
	if(!lightning_color)
		lightning_color = pick("#ffd98c", "#ebc7ff", "#bdfcff", "#bdd2ff", "#b0ffca", "#ff8178", "#ad74cc")
	var/image/res = overlay_image('icons/skybox/electrobox.dmi', "lightning", lightning_color, RESET_COLOR)
	res.blend_mode = BLEND_ADD
	return res

/datum/event/electrical_storm/announce()
	switch(severity)
		if(EVENT_LEVEL_MUNDANE)
			command_announcement.Announce("A minor electrical storm has been detected near the [location_name()]. Please watch out for possible electrical discharges.", "[location_name()] Sensor Array", new_sound = 'sound/AI/electrical_storm.ogg', zlevels = affecting_z)
		if(EVENT_LEVEL_MODERATE)
			command_announcement.Announce("The [location_name()] is about to pass through an electrical storm. Please secure sensitive electrical equipment until the storm passes.", "[location_name()] Sensor Array", new_sound = 'sound/AI/electrical_storm.ogg', zlevels = affecting_z)
		if(EVENT_LEVEL_MAJOR)
			command_announcement.Announce("Alert. A catastrophic electrical storm has been detected in proximity of the [location_name()]. It is recommended to immediately secure sensitive electrical equipment until the storm passes.", "[location_name()] Sensor Array", new_sound = 'sound/AI/electrical_storm.ogg', zlevels = affecting_z)

/datum/event/electrical_storm/start()
	..()
	valid_apcs = list()
	for(var/obj/structure/machinery/power/apc/valid_apc in SSmachinery.apc_units)
		if((valid_apc.z in affecting_z) && !valid_apc.is_critical)
			valid_apcs += valid_apc
	for(var/mob/living/carbon/human/victim in GLOB.human_mob_list)
		if(victim.stat == DEAD)
			continue
		var/turf/victim_turf = get_turf(victim)
		if(!victim_turf || !(victim_turf.z in affecting_z))
			continue
		affect_victim(victim)
	endWhen = (severity * 35) + startWhen

/// Applies electrical storm interference to synthetic brains or a capped number of cybernetic systems.
/datum/event/electrical_storm/proc/affect_victim(mob/living/carbon/human/victim)
	var/obj/item/organ/internal/brain = victim.internal_organs_by_name[BP_BRAIN]
	if(isipc(victim) && istype(brain, /obj/item/organ/internal/machine/posibrain))
		var/obj/item/organ/internal/machine/posibrain/posibrain = brain
		to_chat(victim, SPAN_MACHINE_WARNING("A jolt of ambient electricity rumbles through your circuitry! Your processors go to work putting the bits back together..."))
		posibrain.brain_scrambling += rand(severity * 35, severity * 45)
		return // IPCs ONLY do this. They would otherwise get spammed even more.

	var/list/possible_effects = list()

	if(istype(brain, /obj/item/organ/internal/brain) && (brain.status & ORGAN_ASSISTED))
		possible_effects += "brain"

	var/obj/item/organ/internal/eyes/eyes = victim.internal_organs_by_name[BP_EYES]
	if(istype(eyes) && BP_IS_ROBOTIC(eyes))
		possible_effects += "eyes"

	var/obj/item/organ/internal/heart/heart = victim.internal_organs_by_name[BP_HEART]
	if(istype(heart) && BP_IS_ROBOTIC(heart))
		possible_effects += "heart"

	var/list/affected_arms = list()
	for(var/hand_slot in victim.held_item_slots)
		var/datum/inventory_slot/inv_slot = victim.held_item_slots[hand_slot]
		var/obj/item/held_item = inv_slot?.holding
		if(!held_item || istype(held_item, /obj/item/offhand))
			continue
		var/obj/item/organ/external/hand = victim.get_organ(hand_slot)
		if(!hand)
			continue
		var/obj/item/organ/external/parent_arm = victim.get_organ(hand.parent_organ)
		if(parent_arm && BP_IS_ROBOTIC(parent_arm))
			affected_arms += list(list(held_item, parent_arm))
		else if(BP_IS_ROBOTIC(hand))
			affected_arms += list(list(held_item, hand))
	if(length(affected_arms))
		possible_effects += "arm"

	var/obj/item/organ/external/affected_leg
	for(var/leg_tag in list(BP_L_LEG, BP_R_LEG, BP_L_FOOT, BP_R_FOOT))
		var/obj/item/organ/external/leg = victim.get_organ(leg_tag)
		if(leg && BP_IS_ROBOTIC(leg))
			affected_leg = leg
			possible_effects += "leg"
			break

	var/effects_to_trigger = min(length(possible_effects), severity >= EVENT_LEVEL_MAJOR ? 2 : 1)
	for(var/i = 1, i <= effects_to_trigger, i++)
		switch(pick_n_take(possible_effects))
			if("brain")
				to_chat(victim, SPAN_WARNING("A jolt of ambient electricity surges through your [brain.name], scrambling your thoughts!"))
				victim.confused += rand(severity * 6, severity * 12)
				victim.make_dizzy(rand(severity * 110, severity * 160))
				victim.make_jittery(rand(severity * 110, severity * 160))
				victim.hallucination += rand(severity * 8, severity * 15)
			if("eyes")
				to_chat(victim, SPAN_WARNING("Static crackles across your vision as ambient electricity interferes with your [eyes.name]!"))
				eyes.take_surge_damage(rand(severity * 8, severity * 15) * eyes.emp_coeff)
			if("heart")
				to_chat(victim, SPAN_DANGER("Your [heart.name] skips a beat and sputters as ambient electricity surges through your chest!"))
				heart.take_surge_damage(rand(severity * 10, severity * 20) * heart.emp_coeff)
			if("arm")
				var/list/arm_entry = pick(affected_arms)
				var/obj/item/held_item = arm_entry[1]
				var/obj/item/organ/external/arm = arm_entry[2]
				victim.visible_message(
					SPAN_DANGER("[visual_actor(victim)] drops \the [held_item] as their [arm.name] spasms from the electrical surge!"),
					SPAN_DANGER("Your [arm.name] spasms from the electrical surge, making you drop \the [held_item]!")
				)
				victim.drop_from_inventory(held_item)
			if("leg")
				victim.visible_message(
					SPAN_DANGER("[visual_actor(victim)]'s [affected_leg.name] gives out, sending them crashing to the floor!"),
					SPAN_DANGER("Your [affected_leg.name] locks up from the electrical surge, sending you crashing to the floor!")
				)
				victim.Weaken(rand(severity * 2, severity * 4))

/datum/event/electrical_storm/end(faked)
	..()

	valid_apcs = null

/datum/event/electrical_storm/tick()
	..()

	/*
		While we want this event to keep Engineers on their toes and provide openings for people to break regs if they so wished,
		most of this should be theater: the biggest show should be lights flickering all over the place and a few APCs temporarily
		disabled (and able to be immediately re-enabled by anyone) rather than creating excessive work for Engineering/Janitors.

		The damage and effect will add up very quickly when multiple APCs are targeted though. While Mundane and Moderate events are mostly
		flavorful and will just give Engineers a few excuses to visit different departments and RP with people. Major events will be your
		'all hands on deck' affairs (as Major events are ought) and in very rare circumstances could even cascade into more serious issues
		(battery detonates somewhere that pokes a hole in the hull and enough rooms are depowered once to start venting a portion of the ship.)
	*/

	if(!length(valid_apcs))
		return

	var/list/picked_apcs = list()
	// Up to 2/4/6 APCs per tick depending on severity
	for(var/i = 0, i < (severity * 2), i++)
		picked_apcs |= pick(valid_apcs)

	for(var/obj/structure/machinery/power/apc/victim_apc in picked_apcs)
		// Determine what each APC does. Depending on how bad they roll, might be nothing or might blow out the entire thing.
		// Mundane storm:  0-55 nothing, 56+ lights flicker, 86+ damage (2 APC at a time)
		// Moderate storm: 0-30 nothing, 31+ lights flicker, 81+ damage (3 APCs at a time)
		// Severe storm:   0-5 nothing,  6+ lights flicker, 76+ damage (4 APCs at a time)
		// Once storm damage exceeds a threshold, there is a random chance of certain secondary effects.
		storm_damage = rand(0,100)

		// We don't want to obliterate small offships (lucky 7 APCs or fewer).
		if(LAZYLEN(valid_apcs) < 8)
			LAZYREMOVE(valid_apcs, victim_apc)

		// Main breaker is turned off, or we rolled lucky. Consider this APC protected.
		if(!victim_apc.operating || storm_damage <= (80 - (severity * 25)))
			continue

		// If the APC wasn't protected or we didn't roll lucky, flicker the lights for dramatic effect.
		// Just, you know. Not all of them. Lag sucks.
		if(prob(90 - (severity * 20)))
			victim_apc.flicker_lights()

		// Now all the things that can happen if we roll high on damage.
		if(storm_damage > (90 - (severity * 5)))
			// Very tiny chance to completely break the APC. Has a check to ensure we don't break critical APCs such as the Engine room, or AI core. Does not occur on Mundane severity.
			if(prob((1 * severity) - 1))
				LOG_DEBUG("[victim_apc.name]: storm destroyed")
				victim_apc.set_broken()
				continue

			// Very high chance to shutdown the APC for a short time; this can be reversed immediately by interacting with it.
			if(prob(80 + (severity * 5)))
				victim_apc.energy_fail(4 * severity * rand(severity * 2, severity * 4))

			// Medium chance to overload lighting circuit.
			if(prob(15 * severity))
				victim_apc.overload_lighting((range(15 * severity, 100)))
				// Tiny chance to corrupt the cell (could potentially cause minor explosions!)
				if(!QDELETED(victim_apc.cell) && prob(8 * severity))
					victim_apc.cell.corrupt()

			// Small chance to emag the apc as apc_damage event does.
			if(prob(8 * severity))
				victim_apc.emagged = 1
				victim_apc.update_icon()

/datum/event/electrical_storm/announce_end()
	. = ..()
	if(.)
		command_announcement.Announce("The [location_name()] has cleared the electrical storm. Please repair any electrical overloads.", "Electrical Storm Alert", zlevels = affecting_z)
