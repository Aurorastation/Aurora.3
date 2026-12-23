//Updates the mob's health from organs and mob damage variables
/mob/living/carbon/human/updatehealth()
	SEND_SIGNAL(src, COMSIG_HUMAN_HEALTH_UPDATED)
	if(is_diona())
		return ..()

	if(status_flags & GODMODE)
		health = maxhealth
		set_stat(CONSCIOUS)
		return

	health = maxhealth - getBrainLoss()

	if(stat == DEAD)
		var/genetic_damage = getCloneLoss()
		if(genetic_damage > 100 && !(mutations & SKELETON)) //They need flesh to slough off
			visible_message(SPAN_WARNING("\The [src]'s flesh sloughs off [get_pronoun("his")] body into a puddle of viscera and goop."), SPAN_WARNING("Your flesh sloughs off your body into a puddle of viscera and goop."), vision_distance = 5)
			ChangeToSkeleton(FALSE)
		else
			var/fire_dmg = getFireLoss()
			if(fire_dmg > maxhealth * 3)
				ChangeToSkeleton(FALSE)
			else if(fire_dmg > maxhealth * 1.5)
				ChangeToHusk()

	UpdateDamageIcon() // to fix that darn overlay bug

/mob/living/carbon/human/proc/get_total_health()
	var/amount = maxhealth - getFireLoss() - getBruteLoss() - getOxyLoss() - getToxLoss() - getBrainLoss()
	return amount

/mob/living/carbon/human/adjustBrainLoss(var/amount)
	if(status_flags & GODMODE)
		return 0	//godmode

	if(should_have_organ(BP_BRAIN) && internal_organs_by_name)
		var/obj/item/organ/internal/brain/sponge = internal_organs_by_name[BP_BRAIN]
		if(sponge)
			sponge.take_internal_damage(amount)

/mob/living/carbon/human/setBrainLoss(amount)
	if(status_flags & GODMODE)
		return 0	//godmode

	if(should_have_organ(BP_BRAIN) && internal_organs_by_name)
		var/obj/item/organ/internal/brain/sponge = internal_organs_by_name[BP_BRAIN]
		if(sponge)
			sponge.set_damage(min(max(amount, 0),sponge.species.total_health))
			updatehealth()

/mob/living/carbon/human/getBrainLoss()
	if(status_flags & GODMODE)
		return 0	//godmode


	if(should_have_organ(BP_BRAIN))

		//Get the brain organ, if it's there
		var/obj/item/organ/internal/brain/sponge = null
		if(internal_organs_by_name)
			sponge = internal_organs_by_name[BP_BRAIN]

		if(sponge)
			if(sponge.status & ORGAN_DEAD)
				return sponge.species.total_health
			else
				return sponge.get_damage()
		else
			return species.total_health
	return 0

///This fetches the cumulative total pain from all organs.
/mob/living/carbon/human/getHalLoss()
	var/amount = 0
	for(var/obj/item/organ/external/E in organs)
		amount += LIMB_GET_PAIN(E)
	return amount

///These procs fetch a cumulative total damage from all organs
/mob/living/carbon/human/getBruteLoss()
	var/amount = 0
	for(var/obj/item/organ/external/O in organs)
		if(BP_IS_ROBOTIC(O) && !O.vital)
			continue //robot limbs don't count towards shock and crit
		amount += LIMB_GET_BRUTE_DAMAGE(O)
	return amount

/mob/living/carbon/human/getFireLoss()
	var/amount = 0
	for(var/obj/item/organ/external/O in organs)
		if(BP_IS_ROBOTIC(O) && !O.vital)
			continue //robot limbs don't count towards shock and crit
		amount += LIMB_GET_BURN_DAMAGE(O)
	return amount

/mob/living/carbon/human/adjustBruteLoss(var/amount)
	if(amount > 0)
		take_overall_damage(amount, 0)
	else
		heal_overall_damage(-amount, 0)
	BITSET(hud_updateflag, HEALTH_HUD)

/mob/living/carbon/human/adjustFireLoss(var/amount)
	if(amount > 0)
		take_overall_damage(0, amount)
	else
		heal_overall_damage(0, -amount)
	BITSET(hud_updateflag, HEALTH_HUD)

/mob/living/carbon/human/Stun(amount)
	if((mutations & HULK))
		return
	..()

/mob/living/carbon/human/Weaken(amount)
	if((mutations & HULK))
		return
	..()

/mob/living/carbon/human/Paralyse(amount)
	if((mutations & HULK))
		return
	// Notify our AI if they can now control the suit.
	if(wearing_rig?.ai_override_enabled && !stat && paralysis < amount) //We are passing out right this second.
		wearing_rig.notify_ai(SPAN_DANGER("Warning: user consciousness failure. Mobility control passed to integrated intelligence system."))
	..()

/mob/living/carbon/human/update_canmove()
	if(crawling_under_table)
		if(get_crawlable_table() && mob_size < TABLE_CRAWL_MAX_MOB_SIZE)
			resting = TRUE
		else
			stop_crawling_under_table()
	var/old_lying = lying
	. = ..()
	if(lying && !old_lying && !resting && !buckled_to && isturf(loc)) // fell down
		playsound(loc, species.bodyfall_sound, 50, 1, -1)

/mob/living/carbon/human/getCloneLoss()
	var/amount = 0
	for(var/obj/item/organ/external/E in organs)
		amount += LIMB_GET_GENETIC_DAMAGE(E)
	return amount

/mob/living/carbon/human/setCloneLoss(var/amount)
	adjustCloneLoss(getCloneLoss()-amount)

/mob/living/carbon/human/adjustCloneLoss(var/amount)
	var/heal = amount < 0
	amount = abs(amount)

	var/list/pick_organs = organs.Copy()
	while(amount > 0 && pick_organs.len)
		var/obj/item/organ/external/E = pick(pick_organs)
		pick_organs -= E
		if(heal)
			amount -= E.remove_genetic_damage(amount)
		else
			amount -= E.add_genetic_damage(amount)
	BITSET(hud_updateflag, HEALTH_HUD)

// Defined here solely to take species flags into account without having to recast at mob/living level.
/mob/living/carbon/human/getOxyLoss()
	if(!need_breathe())
		return 0
	else

		//Get the breathe organ, if it's there
		var/obj/item/organ/internal/lungs/breathe_organ = null
		if(internal_organs_by_name)
			breathe_organ = internal_organs_by_name[species.breathing_organ]

		if(!breathe_organ)
			return maxhealth/2
		return breathe_organ.get_oxygen_deprivation()

/mob/living/carbon/human/setOxyLoss(var/amount)
	if(!need_breathe())
		return 0
	else
		adjustOxyLoss(getOxyLoss()-amount)

/mob/living/carbon/human/adjustOxyLoss(var/amount)
	if(!need_breathe())
		return
	var/heal = amount < 0

	var/obj/item/organ/internal/lungs/breathe_organ = null
	if(internal_organs_by_name)
		breathe_organ = internal_organs_by_name[species.breathing_organ]

	if(breathe_organ)
		if(heal)
			breathe_organ.remove_oxygen_deprivation(abs(amount))
		else
			breathe_organ.add_oxygen_deprivation(abs(amount*species.oxy_mod))
	BITSET(hud_updateflag, HEALTH_HUD)

/mob/living/carbon/human/getToxLoss()
	if(species.flags & NO_POISON)
		return 0

	var/amount = 0
	for(var/obj/item/organ/internal/I in internal_organs)
		amount += I.getToxLoss()
	return amount

/mob/living/carbon/human/adjustToxLoss(var/amount)
	if(species && species.toxins_mod && amount > 0)
		amount *= species.toxins_mod
	if(species.flags & NO_POISON)
		return 0

	var/heal = amount < 0
	amount = abs(amount)

	if (!heal)
		if(species?.toxins_mod)
			amount *= species.toxins_mod
		if (CE_ANTITOXIN in chem_effects)
			amount *= 1 - (chem_effects[CE_ANTITOXIN] * 0.25)

	var/list/pick_organs = shuffle(internal_organs.Copy())

	// Prioritize damaging our filtration organs first.
	var/obj/item/organ/internal/kidneys/kidneys = null
	if(internal_organs_by_name)
		kidneys = internal_organs_by_name[BP_KIDNEYS]
		if(kidneys)
			pick_organs -= kidneys
			pick_organs.Insert(1, kidneys)
			if (!heal)
				// Kindly inform the kidneys that there's going to be poison to remove. :)
				START_PROCESSING(SSprocessing, kidneys)


	var/obj/item/organ/internal/liver/liver = null
	if(internal_organs_by_name)
		liver = internal_organs_by_name[BP_LIVER]
		if(liver)
			pick_organs -= liver
			pick_organs.Insert(1, liver)

	// Move the brain to the very end since damage to it is vastly more dangerous
	// (and isn't technically counted as toxloss) than general organ damage.
	var/obj/item/organ/internal/brain/brain = null
	if(internal_organs_by_name)
		brain = internal_organs_by_name[BP_BRAIN]
		if(brain)
			pick_organs -= brain
			pick_organs += brain

	for(var/internal in pick_organs)
		var/obj/item/organ/internal/I = internal
		if(amount <= 0)
			break
		if(BP_IS_ROBOTIC(I))
			continue //Chems won't help, you need surgery to fix robot organs
		var/organ_damage = I.get_damage()
		if(heal)
			if(organ_damage < amount)
				amount -= organ_damage
				I.set_damage(0)
			else
				I.add_damage(-amount)
				amount = 0
		else
			var/cap_dam = I.max_damage - organ_damage
			if(amount >= cap_dam)
				I.take_internal_damage(cap_dam, silent=TRUE)
				amount -= cap_dam
			else
				I.take_internal_damage(amount, silent=TRUE)
				amount = 0

/mob/living/carbon/human/setToxLoss(var/amount)
	if(species.flags & NO_POISON)
		return
	else
		adjustToxLoss(getToxLoss()-amount)

/mob/living/carbon/human/adjustHalLoss(var/amount)
	if (!amount)
		return
	var/heal = (amount < 0)
	amount = abs(amount)
	var/list/pick_organs = organs.Copy()
	while(amount > 0 && pick_organs.len)
		var/obj/item/organ/external/E = pick(pick_organs)
		pick_organs -= E
		if(!istype(E))
			continue

		if(heal)
			if(LIMB_GET_PAIN(E) > 0)
				amount -= E.remove_pain(amount)
		else
			amount -= E.add_pain(amount)
	BITSET(hud_updateflag, HEALTH_HUD)

/mob/living/carbon/human/proc/can_autoheal(dam_type)
	if(!species || !dam_type) return FALSE

	if (dam_type == DAMAGE_BRUTE)
		return(getBruteLoss() < species.total_health * species.autoheal_brute_ratio)
	else if (dam_type == DAMAGE_BURN)
		return(getFireLoss() < species.total_health * species.autoheal_burn_ratio)
	return FALSE

////////////////////////////////////////////

//Returns a list of damaged organs
/mob/living/carbon/human/proc/get_damaged_organs(var/brute, var/burn, var/prosthetic = TRUE)
	var/list/obj/item/organ/external/parts = list()
	for(var/obj/item/organ/external/O in organs)
		if(!prosthetic && BP_IS_ROBOTIC(O))
			continue
		if((brute && LIMB_GET_BRUTE_DAMAGE(O)) || (burn && LIMB_GET_BURN_DAMAGE(O)))
			parts += O
	return parts

//Returns a list of damageable organs
/mob/living/carbon/human/proc/get_damageable_organs()
	var/list/obj/item/organ/external/parts = list()
	for(var/obj/item/organ/external/O in organs)
		if(O.is_damageable())
			parts += O
	return parts

/mob/living/carbon/human/proc/apply_gravity_crush()
	if(resting || buckled_to || (status_flags & GODMODE))
		return
	if(istype(get_turf(src), /turf/space) || !has_gravity())
		return

	to_chat(src, SPAN_DANGER("The sudden surge of gravity crushes you!"))
	stamina = 0
	hud_used?.move_intent?.update_move_icon(src)

	var/list/obj/item/organ/external/limbs = get_damageable_organs()
	var/limb_count = length(limbs)
	if(!limb_count)
		return

	var/brute_remaining = 30
	var/limbs_remaining = limb_count
	var/pain_per_limb = 50 / limb_count
	for(var/obj/item/organ/external/limb in limbs)
		// Limb damage rounds to tenths. Distribute the rounding difference across the remaining limbs.
		var/brute_share = round(brute_remaining / limbs_remaining, 0.1)
		limb.take_damage(brute_share, 0)
		limb.add_pain(pain_per_limb)
		brute_remaining -= brute_share
		limbs_remaining--

	UpdateDamageIcon()
	BITSET(hud_updateflag, HEALTH_HUD)

//Heals ONE external organ, organ gets randomly selected from damaged ones.
//It automatically updates damage overlays if necesary
//It automatically updates health status
/mob/living/carbon/human/heal_organ_damage(var/brute, var/burn, var/prosthetic = FALSE)
	var/list/obj/item/organ/external/parts = get_damaged_organs(brute, burn, prosthetic)
	if(!length(parts))
		return
	var/obj/item/organ/external/picked = pick(parts)
	if(picked.heal_damage(brute, burn, robo_repair = prosthetic))
		UpdateDamageIcon()
		BITSET(hud_updateflag, HEALTH_HUD)
	updatehealth()


/*
In most cases it makes more sense to use apply_damage() instead! And make sure to check armor if applicable.
*/
//Damages ONE external organ, organ gets randomly selected from damagable ones.
//It automatically updates damage overlays if necesary
//It automatically updates health status
/mob/living/carbon/human/take_organ_damage(var/brute, var/burn, var/damage_flags, var/used_weapon = null, var/silent)
	var/list/obj/item/organ/external/parts = get_damageable_organs()
	if(!parts.len)
		return
	var/obj/item/organ/external/picked = pick(parts)
	if(picked.take_damage(brute, burn, damage_flags, used_weapon, silent))
		UpdateDamageIcon()
		BITSET(hud_updateflag, HEALTH_HUD)
	updatehealth()


//Heal MANY external organs, in random order
/mob/living/carbon/human/heal_overall_damage(var/brute, var/burn)
	var/list/obj/item/organ/external/parts = get_damaged_organs(brute,burn)

	var/update = 0
	while(parts.len && (brute>0 || burn>0) )
		var/obj/item/organ/external/picked = pick(parts)

		var/brute_was = LIMB_GET_BRUTE_DAMAGE(picked)
		var/burn_was = LIMB_GET_BURN_DAMAGE(picked)

		update |= picked.heal_damage(brute,burn)

		brute -= (brute_was - LIMB_GET_BRUTE_DAMAGE(picked))
		burn -= (burn_was - LIMB_GET_BURN_DAMAGE(picked))

		parts -= picked
	updatehealth()
	BITSET(hud_updateflag, HEALTH_HUD)
	if(update)
		UpdateDamageIcon()

// damage MANY external organs, in random order
/mob/living/carbon/human/take_overall_damage(var/brute, var/burn, var/damage_flags, var/used_weapon = null)
	if(status_flags & GODMODE)
		return	//godmode
	var/list/obj/item/organ/external/parts = get_damageable_organs()
	var/update
	while(parts.len && (brute>0 || burn>0) )
		var/obj/item/organ/external/picked = pick(parts)

		var/brute_was = LIMB_GET_BRUTE_DAMAGE(picked)
		var/burn_was = LIMB_GET_BURN_DAMAGE(picked)

		update = picked.take_damage(brute, burn, damage_flags, used_weapon) ? TRUE : FALSE
		brute	-= (LIMB_GET_BRUTE_DAMAGE(picked) - brute_was)
		burn	-= (LIMB_GET_BURN_DAMAGE(picked) - burn_was)

		parts -= picked
	updatehealth()
	BITSET(hud_updateflag, HEALTH_HUD)
	if(update)
		UpdateDamageIcon()


////////////////////////////////////////////

/*
This function restores the subjects blood to max.
*/
/mob/living/carbon/human/proc/restore_blood()
	if(!(species.flags & NO_BLOOD))
		var/total_blood = REAGENT_VOLUME(vessel, /singleton/reagent/blood)
		vessel.add_reagent(/singleton/reagent/blood, species.blood_volume - total_blood, temperature = species.body_temperature)


/*
This function restores all organs.
*/
/mob/living/carbon/human/restore_all_organs()
	for(var/obj/item/organ/current_organ in organs)
		current_organ.rejuvenate()

/mob/living/carbon/human/proc/HealDamage(zone, brute, burn)
	var/obj/item/organ/external/E = get_organ(zone)
	if(istype(E, /obj/item/organ/external))
		if (E.heal_damage(brute, burn))
			UpdateDamageIcon()
			BITSET(hud_updateflag, HEALTH_HUD)
	else
		return 0
	return

/**
 * Get an organ depending on the zone
 *
 * * zone - One of the `BP_*` defines
 *
 * Returns an `/obj/item/organ` corresponding to the `zone`, or null if the organ doesn't exist
 */
/mob/living/carbon/human/proc/get_organ(zone, var/expected_type = /obj/item/organ)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_BE_PURE(TRUE)
	RETURN_TYPE(expected_type)

	//This allows us to maintain the proc purity, though it kinda looks stupid
	var/zone_to_get

	if(!zone)
		stack_trace("WARNING: get_organ() called with no zone! Defaulting to BP_CHEST, but it won't be supported anymore in the future!")
		zone_to_get = BP_CHEST

	if(zone in list(BP_EYES, BP_MOUTH))
		zone_to_get = BP_HEAD

	if(!zone_to_get)
		zone_to_get = zone

	if(zone_to_get in organs_by_name)
		var/obj/item/organ = organs_by_name[zone_to_get]
		if (!expected_type || istype(organ, expected_type))
			return organ

/mob/living/carbon/human/apply_damage(damage = 0, damagetype = DAMAGE_BRUTE, def_zone, used_weapon, damage_flags = 0, armor_pen, silent = FALSE, check_armor)
	if (invisibility == INVISIBILITY_LEVEL_TWO && back && (istype(back, /obj/item/rig)))
		if(damage > 0)
			to_chat(src, SPAN_DANGER("You are now visible."))
			set_invisibility(0)

	var/obj/item/organ/external/organ
	if(isorgan(def_zone))
		organ = def_zone
	else if(isnull(def_zone))
		if(damage_flags & DAMAGE_FLAG_DISPERSED)
			organ = null
		else
			organ = get_organ(BP_CHEST) //Default to the chest if there is no zone, and its not dispersed damage.
	else
		organ = get_organ(def_zone)

	if(!organ)
		if(!def_zone)
			if(damage_flags & DAMAGE_FLAG_DISPERSED)
				var/old_damage = damage
				var/tally
				silent = TRUE // Will damage a lot of organs, probably, so avoid spam.
				for(var/zone in GLOB.organ_rel_size)
					tally += GLOB.organ_rel_size[zone]
				for(var/zone in GLOB.organ_rel_size)
					damage = old_damage * GLOB.organ_rel_size[zone]/tally
					def_zone = zone
					. = .() || .
				return
			def_zone = ran_zone(src, def_zone)
		organ = get_organ(check_zone(def_zone, src))

	if(damage_flags & DAMAGE_FLAG_IGNORE_PROSTHETICS)
		if(BP_IS_ROBOTIC(organ))
			return FALSE

	//Handle other types of damage
	if(!(damagetype in list(DAMAGE_BRUTE, DAMAGE_BURN, DAMAGE_PAIN, DAMAGE_CLONE)))
		return ..()

	if(!stat && damagetype == DAMAGE_PAIN)
		if((damage > 25))
			force_say()
		if((damage > 25 && prob(20) || (damage > 50 && prob(60))))
			emote("scream")

	if(!organ)
		return FALSE

	// Direct fire scorches the suit through material exposure.
	if(!(damage_flags & DAMAGE_FLAG_FIRE))
		handle_suit_punctures(damagetype, damage, def_zone)

	var/list/after_armor = modify_damage_by_armor(def_zone, damage, damagetype, damage_flags, src, armor_pen, silent, check_armor)
	damage = after_armor[1]
	damagetype = after_armor[2]
	damage_flags = after_armor[3]
	if(isprojectile(used_weapon)) //Set the flags so that embed and penetration checks can use the modified flags.
		var/obj/projectile/P = used_weapon
		P.damage_flags = damage_flags //If a bullet has gone through one person AND been blocked by armor it should have less chance to and hit embed and hit organs anyway.
	if(!damage)
		return FALSE

	if(damage > 15 && ORGAN_CAN_FEEL_PAIN(organ))
		force_say()
		if(prob(damage*4))
			if(REAGENT_VOLUME(reagents, /singleton/reagent/adrenaline) < 15)
				make_adrenaline(round(damage/10))

	var/datum/wound/created_wound
	switch(damagetype)
		if(DAMAGE_BRUTE)
			damageoverlaytemp = 20
			if(damage > 0)
				damage *= species.brute_mod
			created_wound = organ.take_damage(damage, 0, damage_flags, used_weapon)
			UpdateDamageIcon()
		if(DAMAGE_BURN)
			damageoverlaytemp = 20
			if(damage > 0)
				damage *= species.burn_mod
			created_wound = organ.take_damage(0, damage, damage_flags, used_weapon)
			UpdateDamageIcon()
		if(DAMAGE_PAIN)
			organ.add_pain(damage)
		if(DAMAGE_CLONE)
			organ.add_genetic_damage(damage)

	// Will set our damageoverlay icon to the next level, which will then be set back to the normal level the next mob.Life().
	updatehealth()
	BITSET(hud_updateflag, HEALTH_HUD)
	return created_wound ? created_wound : TRUE

/mob/living/carbon/human/apply_radiation(var/rads)
	if(species && rads > 0)
		rads = rads * species.radiation_mod
	..(rads)

/mob/living/carbon/human/get_shock()
	if(!can_feel_pain())
		return 0

	var/traumatic_shock = getHalLoss()                 // Pain.
	traumatic_shock += chem_effects[CE_PAINGIVER]
	traumatic_shock -= chem_effects[CE_PAINKILLER]

	return max(0,traumatic_shock)

/mob/living/carbon/human/remove_blood_simple(var/blood)
	if(should_have_organ(BP_HEART))
		vessel.remove_reagent(/singleton/reagent/blood, blood)
