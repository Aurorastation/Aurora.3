#define HUMAN_EATING_NO_ISSUE		0
#define HUMAN_EATING_NO_MOUTH		1
#define HUMAN_EATING_BLOCKED_MOUTH	2

#define add_clothing_protection(A)	\
	var/obj/item/clothing/C = A; \
	flash_protection += C.flash_protection; \
	equipment_tint_total += C.tint;

/mob/living/carbon/human/can_eat(var/food, var/feedback = 1)
	var/list/status = can_eat_status()
	if(status[1] == HUMAN_EATING_NO_ISSUE)
		return 1
	if(feedback)
		if(status[1] == HUMAN_EATING_NO_MOUTH)
			to_chat(src, SPAN_NOTICE("Where do you intend to put \the [food]? You don't have a mouth!"))
		else if(status[1] == HUMAN_EATING_BLOCKED_MOUTH)
			to_chat(src, SPAN_WARNING("\The [status[2]] is in the way!"))
	return 0

/mob/living/carbon/human/can_force_feed(var/feeder, var/food, var/feedback = 1)
	var/list/status = can_eat_status()
	if(status[1] == HUMAN_EATING_NO_ISSUE)
		return 1
	if(feedback)
		if(status[1] == HUMAN_EATING_NO_MOUTH)
			to_chat(feeder, "Where do you intend to put \the [food]? \The [src] doesn't have a mouth!")
		else if(status[1] == HUMAN_EATING_BLOCKED_MOUTH)
			to_chat(feeder, SPAN_WARNING("\The [status[2]] is in the way!"))
	return 0

/mob/living/carbon/human/proc/can_eat_status()
	if(!check_has_mouth())
		return list(HUMAN_EATING_NO_MOUTH)
	var/obj/item/blocked = check_mouth_coverage()
	if(blocked)
		return list(HUMAN_EATING_BLOCKED_MOUTH, blocked)
	return list(HUMAN_EATING_NO_ISSUE)

#undef HUMAN_EATING_NO_ISSUE
#undef HUMAN_EATING_NO_MOUTH
#undef HUMAN_EATING_BLOCKED_MOUTH

/mob/living/carbon/human/set_intent(var/set_intent)
	if(is_pacified() && set_intent == I_HURT && !is_berserk())
		to_chat(src, SPAN_WARNING("You don't want to harm other beings!"))
		return
	..()

/mob/living/carbon/human/proc/update_equipment_vision(var/machine_grants_equipment_vision = FALSE)
	flash_protection = 0
	equipment_tint_total = 0
	equipment_see_invis	= 0
	equipment_vision_flags = 0
	equipment_prescription = 0
	equipment_lighting_cutoff = null
	equipment_color_cutoffs = null
	equipment_overlays.Cut()

	var/binoc_check
	if(client)
		binoc_check = client.view == world.view
	else
		binoc_check = TRUE

	if(((!client || client.eye == src || client.eye == loc || client.eye == z_eye) && binoc_check) || machine_grants_equipment_vision || HAS_TRAIT(src, TRAIT_COMPUTER_VIEW)) // !client is so the unit tests function
		if(istype(src.head, /obj/item/clothing/head))
			add_clothing_protection(head)
		if(istype(src.glasses, /obj/item/clothing/glasses))
			process_glasses(glasses)
		if(istype(src.wear_mask, /obj/item/clothing/mask))
			add_clothing_protection(wear_mask)
		if(istype(back,/obj/item/rig))
			process_rig(back)

	SEND_SIGNAL(src, COMSIG_MOB_UPDATE_VISION)

/mob/living/carbon/human/proc/process_glasses(var/obj/item/clothing/glasses/G)
	if(G && G.active)
		equipment_vision_flags |= G.vision_flags
		equipment_prescription = equipment_prescription || G.prescription
		if(G.overlay)
			equipment_overlays |= G.overlay
		if(!isnull(G.lighting_cutoff))
			var/current_lighting_cutoff = isnull(equipment_lighting_cutoff) ? 0 : equipment_lighting_cutoff
			equipment_lighting_cutoff = max(current_lighting_cutoff, G.lighting_cutoff)
		if(length(G.color_cutoffs))
			if(length(equipment_color_cutoffs))
				equipment_color_cutoffs = blend_cutoff_colors(equipment_color_cutoffs, G.color_cutoffs)
			else
				equipment_color_cutoffs = G.color_cutoffs.Copy()
		if(G.see_invisible >= 0)
			if(equipment_see_invis)
				equipment_see_invis = min(equipment_see_invis, G.see_invisible)
			else
				equipment_see_invis = G.see_invisible

		add_clothing_protection(G)
		G.process_hud(src)

/mob/living/carbon/human/proc/process_rig(var/obj/item/rig/O)
	if(O.visor && O.visor.active && O.visor.vision_mode && O.visor.vision_mode.glasses && (!O.helmet || (head && O.helmet == head)))
		process_glasses(O.visor.vision_mode.glasses)

/// Returns the flash protection physically covering the human's eyes.
/// Unlike the equipment vision cache, this must continue to apply while looking through cameras or zoom optics.
/mob/living/carbon/human/proc/get_equipment_flash_protection()
	. = FLASH_PROTECTION_NONE
	for(var/obj/item/equipment as anything in get_equipped_items())
		. += equipment.get_equipped_flash_protection(src)

/// Applies organ/markings prefs to this mob.
/mob/living/carbon/human/proc/sync_organ_prefs_to_mob(datum/preferences/prefs, apply_prosthetics = TRUE, apply_markings = TRUE)
	if (apply_prosthetics)
		var/list/rlimb_data = prefs.rlimb_data
		var/list/organ_data = prefs.organ_data
		for(var/name in organ_data)
			var/status = organ_data[name]
			var/obj/item/organ/external/O = organs_by_name[name]
			if(O)
				O.status = 0
				switch(status)

					if (ORGAN_PREF_AMPUTATED)
						organs_by_name[O.limb_name] = null
						organs -= O
						if(O.children) // This might need to become recursive.
							for(var/obj/item/organ/external/child in O.children)
								organs_by_name[child.limb_name] = null
								organs -= child

					if (ORGAN_PREF_NYMPH)
						if (organ_data[name])
							O.AddComponent(/datum/component/nymph_limb)
							var/datum/component/nymph_limb/D = O.GetComponent(/datum/component/nymph_limb)
							if(D)
								D.nymphize(src, O.limb_name, TRUE)

					if (ORGAN_PREF_CYBORG)
						if (rlimb_data[name])
							O.force_skintone = FALSE
							for(var/thing in O.children)
								var/obj/item/organ/external/child = thing
								child.force_skintone = FALSE
							O.robotize(rlimb_data[name])
						else
							O.robotize()
			else
				var/obj/item/organ/I = internal_organs_by_name[name]
				if(I)
					if(istype(I, /obj/item/organ/internal/machine))
						var/obj/item/organ/internal/machine/machine_organ = I
						if(length(machine_organ.possible_modifications))
							machine_organ.get_preset_from_pref(status)
						// If you add any more presets here, make sure to update the presets on the organ as well.
						// Remember also that the default pref, but "default pref" is actually "the absence of any pref".
						// We check for unique prefs and if we don't find a unique organ pref, then we default to the base type.
					else
						switch (status)
							if (ORGAN_PREF_ASSISTED)
								I.mechassist()
							if (ORGAN_PREF_MECHANICAL)
								if (rlimb_data[name])
									I.robotize(rlimb_data[name])
								else
									I.robotize()
							if (ORGAN_PREF_REMOVED)
								qdel(I)

	if (apply_markings)
		for(var/N in organs_by_name)
			var/obj/item/organ/external/O = organs_by_name[N]
			if (O)
				O.genetic_markings = null
				O.temporary_markings = null
				O.invalidate_marking_cache()

		var/list/body_markings = prefs.body_markings
		for(var/M in body_markings)
			var/datum/sprite_accessory/marking/mark_datum = GLOB.body_marking_styles_list[M]

			if(!istype(mark_datum))
				to_chat(usr, SPAN_WARNING("Invalid body marking [M] selected! Please re-save your markings, as they may have changed."))
				continue
			var/mark_color = "[body_markings[M]]"

			for(var/BP in mark_datum.body_parts)
				var/obj/item/organ/external/O = organs_by_name[BP]
				if(O)
					if(length(mark_datum.robotize_type_required) && !(O.robotize_type in mark_datum.robotize_type_required))
						continue
					var/list/attr = list("color" = mark_color, "datum" = mark_datum)
					if (mark_datum.is_genetic)
						LAZYINITLIST(O.genetic_markings)
						O.genetic_markings[M] = attr
					else
						LAZYINITLIST(O.temporary_markings)
						O.temporary_markings[M] = attr

/**
 * Helper proc that grabs whatever organ this humantype uses to see.
 * Usually eyes, but can be something else.
 * If `no_synthetic` is TRUE, returns null for mobs that are mechanical, or for mechanical eyes.
 */
/mob/living/carbon/human/proc/get_eyes(no_synthetic = FALSE)
	if (!species.vision_organ || !species.has_organ[species.vision_organ] || (no_synthetic && (species.flags & IS_MECHANICAL)))
		return null

	var/obj/item/organ/eyes = internal_organs_by_name[species.vision_organ]
	if (!istype(eyes, /obj/item/organ/internal/eyes) || (no_synthetic && (eyes.status & ORGAN_ROBOT)))
		return null

	return eyes

/// Returns TRUE when this mob's vision organ has been voluntarily closed.
/mob/living/carbon/human/proc/eyes_are_closed()
	var/obj/item/organ/internal/eyes/eyes = get_eyes()
	return eyes?.eyes_closed

/mob/living/carbon/human/is_blind()
	return ..() || eyes_are_closed()

/mob/living/carbon/human/proc/awaken_psi_basic(var/source)
	var/static/list/psi_operancy_messages = list(
		"There's something in your skull!",
		"Something is eating your thoughts!",
		"You can feel your brain being rewritten!",
		"Something is crawling over your frontal lobe!",
		"Something is drilling through your skull!",
		"Your head feels like it's going to implode!",
		"Thousands of ants are tunneling in your head!"
		)
	to_chat(src, SPAN_DANGER("An indescribable, brain-tearing sound hisses from [source], and you collapse in a seizure!"))
	seizure()
	custom_pain(SPAN_DANGER(FONT_LARGE("[pick(psi_operancy_messages)]")), 25)
	sleep(30)
	addtimer(CALLBACK(psi, TYPE_PROC_REF(/datum/psi_complexus, check_psionic_trigger), 100, source, TRUE), 4.5 SECONDS, TIMER_STOPPABLE|TIMER_DELETE_ME)

/mob/living/carbon/human/get_resist_power()
	return species.mob_strength + species.mob_weight

/// Handle cases where the mob's awareness may reside in another mob, but still cares about how its brain is doing
/mob/living/carbon/human/proc/find_mob_consciousness()
	if(istype(bg) && bg.client)
		return bg

	return src

/mob/living/carbon/human/proc/has_hearing_aid()
	if(istype(l_ear, /obj/item/hearing_aid) || istype(r_ear, /obj/item/hearing_aid))
		return TRUE
	if(has_functioning_augment(BP_AUG_COCHLEAR))
		return TRUE
	return FALSE

/mob/living/carbon/human/proc/has_stethoscope_active()
	var/obj/item/clothing/under/uniform = w_uniform
	var/obj/item/clothing/suit/suit = wear_suit
	if(suit)
		var/obj/item/clothing/accessory/stethoscope/stet = locate() in suit.accessories
		if(stet)
			if(stet.auto_examine)
				return TRUE
	if(uniform)
		var/obj/item/clothing/accessory/stethoscope/stet = locate() in uniform.accessories
		if(stet)
			if(stet.auto_examine)
				return TRUE
	return FALSE

/mob/living/carbon/human/proc/is_submerged()
	if(lying && istype(loc, /turf/simulated/floor/beach/water)) // replace this when we port fluids
		return TRUE
	return FALSE

/mob/living/carbon/human/proc/getCryogenicFactor(var/bodytemperature)
	if(isSynthetic())
		return 0
	if(!species)
		return 0

	if(bodytemperature > species.cold_level_1)
		return 0
	else if(bodytemperature > species.cold_level_2)
		. = 5 * (1 - (bodytemperature - species.cold_level_2) / (species.cold_level_1 - species.cold_level_2))
		. = max(2, .) //stasis factor range: 2 to 5 after rounding
	else if(bodytemperature > species.cold_level_3)
		. = 11 * (1 - (bodytemperature - species.cold_level_3) / (species.cold_level_2 - species.cold_level_3))
		. = max(5, .) //stasis factor range: 5 to 10 after rounding. we still want chemicals to metabolise at a bearable speed for those sick pharmacy beaker mixes.
	else
		. = 80 * (1 - bodytemperature / species.cold_level_3)
		. = max(20, .) //stasis factor range: 20 to 80 after rounding. irl cryonics ''achieves full stasis'' in bodies at 80K.
	if(istype(loc, /obj/structure/machinery/atmospherics/unary/cryo_cell))
		var/obj/structure/machinery/atmospherics/unary/cryo_cell/cryo = loc
		if(cryo.current_stasis_mult)
			var/gcf_stasis_mult = cryo.current_stasis_mult
			. = . * gcf_stasis_mult
	return round(.)

// Martial Art Helpers
/mob/living/carbon/human/proc/check_martial_deflection_chance()
	var/deflection_chance = 0
	if(!length(known_martial_arts))
		return deflection_chance
	for(var/art in known_martial_arts)
		var/datum/martial_art/M = art
		deflection_chance = max(deflection_chance, M.deflection_chance)
	return deflection_chance

/mob/living/carbon/human/proc/check_weapon_affinity(var/obj/O, var/parry_chance)
	if(!length(known_martial_arts))
		return FALSE
	var/parry_bonus = 0
	for(var/art in known_martial_arts)
		var/datum/martial_art/M = art
		for(var/type in M.weapon_affinity)
			if(istype(O, type))
				if(parry_chance)
					parry_bonus = max(parry_bonus, M.parry_multiplier)
					continue
				return TRUE
	if(parry_chance)
		return parry_bonus
	return FALSE

/mob/living/carbon/human/proc/check_no_guns()
	if(!length(known_martial_arts))
		return FALSE
	for(var/art in known_martial_arts)
		var/datum/martial_art/M = art
		if(M.no_guns)
			return M.no_guns_message
	return FALSE

/mob/living/carbon/human/get_standard_pixel_x()
	return species.icon_x_offset

/mob/living/carbon/human/get_standard_pixel_y()
	return species.icon_y_offset

/mob/living/carbon/human/get_hearing_protection()
	. = EAR_PROTECTION_NONE

	if ((l_ear?.item_flags & ITEM_FLAG_SOUND_PROTECTION) || (r_ear?.item_flags & ITEM_FLAG_SOUND_PROTECTION) || (head?.item_flags & ITEM_FLAG_SOUND_PROTECTION))
		return EAR_PROTECTION_MAJOR

	if(istype(head, /obj/item/clothing/head/helmet) || (mutations & HULK))
		. = EAR_PROTECTION_MODERATE

	return max(EAR_PROTECTION_REDUCED, . - (get_hearing_sensitivity() / 2))

/mob/living/carbon/human/noise_act(intensity = EAR_PROTECTION_MODERATE, stun_pwr = 0, damage_pwr = 0, deafen_pwr = 0)
	intensity -= get_hearing_protection()

	if(intensity <= 0)
		return FALSE

	if(stun_pwr)
		Weaken(stun_pwr * intensity)

	if(deafen_pwr || damage_pwr)
		var/ear_damage = damage_pwr * intensity
		var/deaf = deafen_pwr * intensity
		adjustEarDamage(rand(1, ear_damage), deaf, TRUE)
		sound_to(src, sound('sound/weapons/flash_ring.ogg',0,1,0,100))

	return intensity

/mob/living/carbon/human/get_antag_datum(var/antag_role)
	if(!mind)
		return
	var/datum/D = mind.antag_datums[antag_role]
	if(D)
		return D

/mob/living/carbon/human/set_respawn_time()
	if(species?.respawn_type)
		set_death_time(species.respawn_type, world.time)
	else
		set_death_time(CREW, world.time)

/mob/living/carbon/human/get_contained_external_atoms()
	. = ..() - organs

/mob/living/carbon/human/proc/pressure_resistant()
	if((mutations & COLD_RESISTANCE))
		return TRUE
	if(HAS_TRAIT(src, TRAIT_PRESSURE_IMMUNITY))
		return TRUE
	return FALSE

/mob/living/carbon/human/get_cell()
	var/obj/item/organ/internal/machine/power_core/C = internal_organs_by_name[BP_CELL]
	if(C)
		return C.cell

/mob/living/carbon/human/proc/has_functioning_augment(var/aug_tag)
	var/obj/item/organ/internal/augment/aug = internal_organs_by_name[aug_tag]
	if(aug && !aug.is_broken())
		return TRUE
	return FALSE

/mob/living/carbon/human/eyes_protected(var/obj/stab_item, var/stabbed = FALSE) // if stabbed is set to true if we're being stabbed and not just checking
	. = ..()
	if(.)
		return
	for(var/obj/item/protection in list(head, wear_mask, glasses))
		if(protection.protects_eyestab(stab_item, stabbed))
			return TRUE
	return FALSE

/mob/living/carbon/human/get_hearing_sensitivity()
	return species.hearing_sensitivity

/// Distinguishes acquired hearing loss from the permanent deafness disability.
/mob/living/carbon/human/proc/get_hearing_scan_result()
	if(sdisabilities & DEAF)
		return "Permanent, untreatable hearing loss."
	if(ear_damage >= HEARING_DAMAGE_LIMIT)
		return "Persistent hearing loss."
	if(ear_deaf > 0)
		return "Temporary hearing loss."
	return "No issues"

/mob/living/carbon/human/proc/get_hearing_scan_color()
	if((sdisabilities & DEAF) || ear_damage >= HEARING_DAMAGE_LIMIT)
		return "red"
	if(ear_deaf > 0)
		return "orange"
	return "green"

/mob/living/carbon/human/proc/is_listening()
	if(src in GLOB.intent_listener)
		return TRUE
	return FALSE

/mob/living/carbon/human/is_anti_materiel_vulnerable()
	if(isSynthetic())
		return TRUE
	else
		return FALSE

/mob/living/carbon/human/get_floating_chat_x_offset()
	if(!species)
		return ..()
	if(!isnull(species.floating_chat_x_offset))
		return species.floating_chat_x_offset
	return species.icon_x_offset

/mob/living/carbon/human/get_floating_chat_y_offset()
	if(!species)
		return ..()
	if(!isnull(species.floating_chat_y_offset))
		return species.floating_chat_y_offset
	return species.icon_y_offset

/mob/living/carbon/human/get_stutter_verbs()
	return species.stutter_verbs

/mob/living/carbon/human/proc/set_tail_style(var/new_style)
	tail_style = new_style
	if(tail_style)
		add_verb(src, /mob/living/carbon/human/proc/open_tail_storage)
	else
		remove_verb(src, /mob/living/carbon/human/proc/open_tail_storage)

/mob/living/carbon/human/proc/get_tail_accessory()
	var/obj/item/organ/external/groin/G = organs_by_name[BP_GROIN]
	if(!istype(G))
		return
	if(!G.tail_storage)
		return

	if(length(G.tail_storage.contents))
		return G.tail_storage.contents[1]
	return null

/mob/living/carbon/human/adjust_typing_indicator_offsets(var/atom/movable/typing_indicator/indicator)
	indicator.pixel_x = species.typing_indicator_x_offset
	indicator.pixel_y = species.typing_indicator_y_offset

/mob/living/carbon/human/proc/wash()
	for(var/obj/item/held in get_held_items())
		held.clean_blood()
	update_inv_hands(FALSE)
	if(back)
		if(back.clean_blood())
			update_inv_back(0)

	if(touching)
		var/remove_amount = touching.maximum_volume * reagent_permeability() //take off your suit first
		touching.remove_any(remove_amount)

	var/washgloves = TRUE
	var/washshoes = TRUE
	var/washmask = TRUE
	var/washears = TRUE
	var/washglasses = TRUE
	var/washwrists = TRUE

	if(wear_suit)
		washgloves = !(wear_suit.flags_inv & HIDEGLOVES)
		washshoes = !(wear_suit.flags_inv & HIDESHOES)
		washwrists = !(wear_suit.flags_inv & HIDEWRISTS)

	if(head)
		washmask = !(head.flags_inv & HIDEMASK)
		washglasses = !(head.flags_inv & HIDEEYES)
		washears = !(head.flags_inv & HIDEEARS)

	if(wear_mask)
		if (washears)
			washears = !(wear_mask.flags_inv & HIDEEARS)
		if (washglasses)
			washglasses = !(wear_mask.flags_inv & HIDEEYES)

	if(head)
		if(head.clean_blood())
			update_inv_head(0)
	if(wear_suit)
		if(wear_suit.clean_blood())
			update_inv_wear_suit(0)
	else if(w_uniform)
		if(w_uniform.clean_blood())
			update_inv_w_uniform(0)
	if(pants)
		if(pants.clean_blood())
			update_inv_pants(0)
	if(gloves && washgloves)
		if(gloves.clean_blood())
			update_inv_gloves(0)
	if(shoes && washshoes)
		if(shoes.clean_blood())
			update_inv_shoes(0)
	if(wear_mask && washmask)
		if(wear_mask.clean_blood())
			update_inv_wear_mask(0)
	if(glasses && washglasses)
		if(glasses.clean_blood())
			update_inv_glasses(0)
	if(l_ear && washears)
		if(l_ear.clean_blood())
			update_inv_l_ear(0)
	if(r_ear && washears)
		if(r_ear.clean_blood())
			update_inv_r_ear(0)
	if(belt)
		if(belt.clean_blood())
			update_inv_belt(0)
	if(wrists && washwrists)
		if(wrists.clean_blood())
			update_inv_wrists(0)
	clean_blood(washshoes)

/// Handles removing bandages from specific limbs or all of them at once, added conditionally based on whether the limb has any bandages on in the first place
/mob/living/carbon/human/proc/remove_bandages()
	set name = "Remove Bandages"
	set category = "IC"
	set src in view(1)

	// to make this all easier, i'm restricting the verb actioner to humans only
	var/mob/living/carbon/human/remover = usr
	if(!istype(remover))
		to_chat(SPAN_WARNING("You cannot remove bandages!"))
		return

	// get all the body parts covered by thick clothing, so you cant strip bandages from underneath someone's armour / voidsuit
	var/covered_body_parts = get_covered_body_parts(TRUE)

	var/list/possible_limbs = list()
	var/list/all_bandaged_limbs = list()
	for(var/obj/item/organ/external/limb in organs)
		if(covered_body_parts & limb.body_part)
			continue

		if(limb.is_stump())
			continue

		// check if it even has bandages
		var/bandage_level = limb.bandage_level
		if(!bandage_level && !limb.has_bandages())
			continue

		all_bandaged_limbs[capitalize_first_letters(limb.name)] = limb

		// if it has bandages, check whether it's possible to remove some
		var/possible_bandage_level = limb.possible_bandage_level()
		if(possible_bandage_level >= bandage_level)
			continue

		possible_limbs[capitalize_first_letters(limb.name)] = limb

	var/force_unbandage = FALSE
	if(!length(possible_limbs))
		if(!length(all_bandaged_limbs))
			to_chat(remover, SPAN_WARNING("\The [src] has no bandages you can remove!"))
			return
		var/choice = tgui_alert(remover, "\The [src] has no bandages that look ready to remove. Pull them off anyways?", "Bandage Removal", list("Yes", "No"))
		if(choice != "Yes")
			return
		possible_limbs = all_bandaged_limbs
		force_unbandage = TRUE

	possible_limbs["All"] = TRUE

	var/selected_limb = tgui_input_list(remover, "Which limb would you like to remove the bandages from?", "Bandage Removal", possible_limbs, "All")
	if(!selected_limb)
		return

	if(!remover.Adjacent(src))
		to_chat(remover, SPAN_WARNING("You need to stay next to \the [src]!"))
		return

	if(selected_limb == "All")
		remover.visible_message(SPAN_NOTICE("\The [remover] begins removing bandages from all of \the [src]'s damaged limbs..."), SPAN_NOTICE("You begin removing bandages from all of \the [src]'s damaged limbs..."))
		if(!do_after(remover, 3 SECONDS, src))
			return
		possible_limbs -= "All"
		for(var/limb_name in possible_limbs)
			var/obj/item/organ/external/limb = possible_limbs[limb_name]
			if(force_unbandage)
				limb.unbandage()
			else
				limb.bandage_level = limb.possible_bandage_level()
		update_bandages()
		remover.visible_message(SPAN_NOTICE("\The [remover] removed the bandages from all of \the [src]'s damaged limbs!"), SPAN_NOTICE("You removed the bandages from all of \the [src]'s damaged limbs!"))
	else
		var/obj/item/organ/external/limb = possible_limbs[selected_limb]
		remover.visible_message(SPAN_NOTICE("\The [remover] begins removing bandages from \the [src]'s [limb.name]..."), SPAN_NOTICE("You begin removing bandages \the [src]'s [limb.name]..."))
		if(!do_after(remover, 1 SECOND, src))
			return
		if(force_unbandage)
			limb.unbandage()
		else
			limb.bandage_level = limb.possible_bandage_level()
		update_bandages()
		remover.visible_message(SPAN_NOTICE("\The [remover] removed the bandages from \the [src]'s [limb.name]!"), SPAN_NOTICE("You removed the bandages \the [src]'s [limb.name]!"))
