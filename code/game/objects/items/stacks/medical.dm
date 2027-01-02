/*
Contains:
- Bruise Pack
- Ointment
- Advanced Trauma Kit
- Advanced Burn Kit
*/
/obj/item/stack/medical
	crafting_category = CRAFTING_CATEGORY_MEDICAL
	name = "medical pack"
	singular_name = "medical pack"
	icon = 'icons/obj/item/stacks/medical.dmi'
	drop_sound = 'sound/items/drop/cardboardbox.ogg'
	pickup_sound = 'sound/items/pickup/cardboardbox.ogg'
	amount = 5
	max_amount = 5
	w_class = WEIGHT_CLASS_SMALL
	throw_speed = 4
	throw_range = 20
	surgerysound = 'sound/items/surgery/bonegel.ogg'
	var/heal_brute = 0
	var/heal_burn = 0
	var/automatic_charge_overlays = FALSE	//Do we handle overlays with base update_icon()? | Stolen from TG egun code
	var/charge_sections = 5		// How many indicator blips are there?
	var/charge_x_offset = 2		//The spacing between each charge indicator. Should be 2 to leave a 1px gap between each blip.
	var/apply_sounds
	var/applied_sounds
	/// Whether this medical stack can be applied over a space suit (with a penalty/harder minigame).
	var/can_apply_through_space_suit = FALSE
	/// Flat bleed rate (units/sec) removed on a perfect wrap pass.
	var/bleed_reduction_per_wrap = 0.12
	/// Patch coverage gained on a perfect wrap pass for non-bleeding wounds.
	var/coverage_per_wrap = 0.42
	/// Whether applying this medical stack disinfects treated wounds.
	var/disinfects_wounds = FALSE
	/// Multiplier for ointment/burn-kit healing effectiveness.
	var/treatment_effectiveness = 1.0

/obj/item/stack/medical/proc/is_space_suit_obstructing(mob/living/carbon/human/H, obj/item/organ/external/affecting)
	if(affecting.name == BP_HEAD)
		return istype(H.head, /obj/item/clothing/head/helmet/space) ? H.head : null
	return istype(H.wear_suit, /obj/item/clothing/suit/space) ? H.wear_suit : null

/obj/item/stack/medical/proc/try_open_bandage_minigame(mob/living/carbon/human/H, mob/living/user, obj/item/organ/external/affecting, is_advanced = FALSE)
	var/already_treated = disinfects_wounds ? (affecting.is_bandaged() && affecting.is_disinfected()) : affecting.is_bandaged()
	var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level || 0
	var/obj/item/organ/external/target_limb = affecting
	if(already_treated)
		if(medicine_skill >= SKILL_LEVEL_FAMILIAR)
			target_limb = H.find_bandageable_limb(null, disinfects_wounds, medicine_skill >= SKILL_LEVEL_PROFESSIONAL)
		else
			target_limb = null
	if(!target_limb)
		to_chat(user, SPAN_WARNING(is_advanced ? "The wounds on [H]'s [affecting.name] have already been treated." : "The wounds on [H]'s [affecting.name] have already been bandaged."))
		return TRUE
	user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	var/obstructed = !!is_space_suit_obstructing(H, target_limb)
	user.visible_message(
		SPAN_NOTICE("\The [user] starts [is_advanced ? "treating" : "bandaging"] [H]'s [target_limb.name][obstructed ? " over their suit" : ""]."),
		SPAN_NOTICE("You start [is_advanced ? "treating" : "bandaging"] [H]'s [target_limb.name][obstructed ? " over their bulky suit" : ""].")
	)
	var/datum/tgui_module/bandage_minigame/minigame = new(H, target_limb, src, is_advanced, obstructed)
	minigame.ui_interact(user)
	return TRUE

/obj/item/stack/medical/attack(mob/living/target_mob, mob/living/user, target_zone)
	if (!istype(target_mob) || istype(target_mob, /mob/living/silicon) || istype(target_mob, /mob/living/simple_animal/spiderbot))
		to_chat(user, SPAN_WARNING("\The [src] cannot be applied to [target_mob]!"))
		return 1

	if ( ! (istype(user, /mob/living/carbon/human) || \
			istype(user, /mob/living/silicon)) )
		to_chat(user, SPAN_WARNING("You don't have the dexterity to do this!"))
		return 1

	if (istype(target_mob, /mob/living/carbon/human))
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/external/affecting = H.get_organ(user.zone_sel.selecting)

		if((affecting.status & ORGAN_ASSISTED) || (affecting.status & ORGAN_ROBOT))
			to_chat(user, SPAN_WARNING("This isn't useful at all on a robotic limb."))
			return 1

		var/obj/item/obstructing_suit = is_space_suit_obstructing(H, affecting)
		if(obstructing_suit && !can_apply_through_space_suit)
			to_chat(user, SPAN_WARNING("You can't apply [src] through \the [obstructing_suit]!"))
			return 1

		if(affecting.status & ORGAN_LIFELIKE)
			if(!(LIMB_GET_BRUTE_DAMAGE(affecting) || LIMB_GET_BURN_DAMAGE(affecting)))
				to_chat(user, SPAN_NOTICE("\The [target_mob] seems healthy, there are no wounds to treat! "))
				return 1

			user.visible_message( \
					SPAN_NOTICE("[user] starts applying \the [src] to \the [target_mob]."), \
					SPAN_NOTICE("You start applying \the [src] to \the [target_mob].")
				)
			if (do_mob(user, target_mob, 30))
				user.visible_message( \
					SPAN_NOTICE("[target_mob] has been applied with \the [src] by [user]."), \
					SPAN_NOTICE("You apply \the [src] to [target_mob].")
				)
				use(1)
			return 1

		H.UpdateDamageIcon()

	else
		if (!target_mob.getBruteLoss() && !target_mob.getFireLoss())
			to_chat(user, SPAN_NOTICE("\The [target_mob] seems healthy, there are no wounds to treat! "))
			return 1

		user.visible_message( \
				SPAN_NOTICE("\The [user] starts applying \the [src] to \the [target_mob]."), \
				SPAN_NOTICE("You start applying \the [src] to \the [target_mob].")
			)
		if (do_mob(user, target_mob, 30))
			target_mob.heal_organ_damage((src.heal_brute/2), (src.heal_burn/2))
			user.visible_message( \
				SPAN_NOTICE("\The [target_mob] has been applied with \the [src] by \the [user]."), \
				SPAN_NOTICE("You apply \the [src] to \the [target_mob].")
			)
			use(1)

	target_mob.updatehealth()

/obj/item/stack/medical/use()
	. = ..()
	if(applied_sounds)
		playsound(src, applied_sounds, 25)

/obj/item/stack/medical/update_icon()
	if(QDELETED(src)) //Checks if the item has been deleted
		return	//If it has, do nothing
	..()
	if(!automatic_charge_overlays)	//Checks if the item has this feature enabled
		return	//If it does not, do nothing
	var/ratio = CEILING(clamp(amount / max_amount, 0, 1) * charge_sections, 1)
	ClearOverlays()
	var/overlay_icon_state = "[icon_state]_charge"
	if(!amount)	//Checks if there are still charges left in the item
		return //If it does not, do nothing, as the overlays have been cut before this already.
	else
		for(var/i = ratio, i >= 1, i--)
			AddOverlays(image(icon, overlay_icon_state, pixel_x = charge_x_offset * (i - 1)))

// Bruise Pack.
/obj/item/stack/medical/bruise_pack
	name = "roll of gauze"
	singular_name = "gauze length"
	desc = "Some sterile gauze to wrap around bloody stumps."
	icon_state = "brutepack"
	origin_tech = list(TECH_BIO = 1)
	heal_brute = 4
	can_apply_through_space_suit = TRUE
	bleed_reduction_per_wrap = 0.12
	coverage_per_wrap = 0.42
	disinfects_wounds = FALSE
	icon_has_variants = TRUE
	apply_sounds = SFX_RIP
	drop_sound = SFX_CLOTH_DROP
	pickup_sound = SFX_CLOTH_PICKUP

/obj/item/stack/medical/bruise_pack/full/Initialize()
	. = ..()
	amount = max_amount
	update_icon()

/obj/item/stack/medical/bruise_pack/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(..())
		return 1

	if (!can_use(1, user))
		return 0

	if (istype(target_mob, /mob/living/carbon/human))
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/external/affecting = H.get_organ(user.zone_sel.selecting)

		if(affecting.open == 0)
			if(user.client)
				return try_open_bandage_minigame(H, user, affecting, FALSE)
			else if(affecting.is_bandaged())
				to_chat(user, SPAN_WARNING("The wounds on [target_mob]'s [affecting.name] have already been bandaged."))
				return 1
			else
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
				user.visible_message(SPAN_NOTICE("\The [user] starts treating [target_mob]'s [affecting.name]."), \
										SPAN_NOTICE("You start treating [target_mob]'s [affecting.name]."))
				var/used = 0
				var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level
				for (var/datum/wound/W in affecting.wounds)
					if(W.is_bandaged())
						continue
					if(used == amount)
						break
					if(!do_mob(user, target_mob, W.damage/(5 + (medicine_skill ? medicine_skill - SKILL_LEVEL_TRAINED : 0))))
						to_chat(user, SPAN_NOTICE("You must stand still to bandage wounds."))
						break
					if (W.current_stage <= W.max_bleeding_stage)
						user.visible_message(SPAN_NOTICE("\The [user] bandages \a [W.desc] on [target_mob]'s [affecting.name]."), \
															SPAN_NOTICE("You bandage \a [W.desc] on [target_mob]'s [affecting.name]."))
						//H.add_side_effect("Itch")
					else if (W.damage_type == INJURY_TYPE_BRUISE)
						user.visible_message(SPAN_NOTICE("\The [user] places a bruise patch over \a [W.desc] on [target_mob]'s [affecting.name]."), \
															SPAN_NOTICE("You place a bruise patch over \a [W.desc] on [target_mob]'s [affecting.name]."))
					else
						user.visible_message(SPAN_NOTICE("\The [user] places a bandaid over \a [W.desc] on [target_mob]'s [affecting.name]."), \
															SPAN_NOTICE("You place a bandaid over \a [W.desc] on [target_mob]'s [affecting.name]."))
					W.bandage()
					playsound(src, apply_sounds, 25)
					used++
				affecting.update_damages()
				if(used == amount)
					if(affecting.is_bandaged())
						to_chat(user, SPAN_WARNING("\The [src] is used up."))
					else
						to_chat(user, SPAN_WARNING("\The [src] is used up, but there are more wounds to treat on \the [affecting.name]."))
				use(used)
				affecting.bandage_level = affecting.possible_bandage_level()
				H.update_bandages(TRUE)
		else
			if (can_operate(H))        //Checks if mob is lying down on table for surgery
				if (do_surgery(H,user,src))
					return
			else
				to_chat(user, SPAN_NOTICE("The [affecting.name] is cut open, you'll need more than a bandage!"))

// Ointment.
/obj/item/stack/medical/ointment
	name = "ointment"
	desc = "Used to treat those nasty burns."
	gender = PLURAL
	singular_name = "ointment"
	icon_state = "ointment"
	heal_burn = 4
	origin_tech = list(TECH_BIO = 1)
	icon_has_variants = TRUE
	apply_sounds = SFX_OINTMENT
	drop_sound = 'sound/items/drop/herb.ogg'
	pickup_sound = 'sound/items/pickup/herb.ogg'

/obj/item/stack/medical/ointment/full/Initialize()
	. = ..()
	amount = max_amount
	update_icon()

/obj/item/stack/medical/ointment/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(..())
		return 1

	if (!can_use(1, user))
		return 0

	if (istype(target_mob, /mob/living/carbon/human))
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/external/affecting = H.get_organ(user.zone_sel.selecting)

		if(affecting.open == 0)
			if(affecting.is_salved())
				to_chat(user, SPAN_WARNING("The wounds on [target_mob]'s [affecting.name] have already been salved."))
				return 1
			var/has_unbandaged_unsalved = FALSE
			for(var/datum/wound/W as anything in affecting.wounds)
				if(!W.salved && W.bandage_coverage <= 0)
					has_unbandaged_unsalved = TRUE
					break
			if(!has_unbandaged_unsalved)
				to_chat(user, SPAN_WARNING("You need to remove the bandages on [target_mob]'s [affecting.name] before applying [src]!"))
				return 1
			if(user.client)
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
				user.visible_message(
					SPAN_NOTICE("\The [user] starts applying [src] to [target_mob]'s [affecting.name]."),
					SPAN_NOTICE("You start applying [src] to [target_mob]'s [affecting.name].")
				)
				var/datum/tgui_module/ointment_minigame/minigame = new(H, affecting, src, FALSE)
				minigame.ui_interact(user)
				return 1
			else
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
				user.visible_message(SPAN_NOTICE("\The [user] starts salving wounds on [target_mob]'s [affecting.name]."), \
										SPAN_NOTICE("You start salving the wounds on [target_mob]'s [affecting.name]."))
				playsound(src, pick(apply_sounds), 25)
				var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level
				if(!do_mob(user, target_mob, 10 + (medicine_skill ? 5 * (SKILL_LEVEL_TRAINED - medicine_skill) : 0)))
					to_chat(user, SPAN_NOTICE("You must stand still to salve wounds."))
					return 1
				user.visible_message(SPAN_NOTICE("[user] salved wounds on [target_mob]'s [affecting.name]."), \
										SPAN_NOTICE("You salved wounds on [target_mob]'s [affecting.name]."))
				use(1)
				for(var/datum/wound/W as anything in affecting.wounds)
					if(W.bandage_coverage <= 0)
						W.salve()
		else
			if (can_operate(H))        //Checks if mob is lying down on table for surgery
				if (do_surgery(H,user,src))
					return
			else
				to_chat(user, SPAN_NOTICE("The [affecting.name] is cut open, you'll need more than a bandage!"))

// Advanced Trauma Kit.
/obj/item/stack/medical/advanced/bruise_pack
	name = "advanced trauma kit"
	singular_name = "advanced trauma kit"
	desc = "An advanced trauma kit for severe injuries."
	icon_state = "traumakit"
	heal_brute = 8
	can_apply_through_space_suit = TRUE
	bleed_reduction_per_wrap = 0.18
	coverage_per_wrap = 0.63
	disinfects_wounds = TRUE
	origin_tech = list(TECH_BIO = 1)
	apply_sounds = SFX_RIP
	applied_sounds = 'sound/items/advkit.ogg'
	automatic_charge_overlays = TRUE

/obj/item/stack/medical/advanced/bruise_pack/full/Initialize()
	. = ..()
	amount = max_amount
	update_icon()

/obj/item/stack/medical/advanced/bruise_pack/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(..())
		return 1

	if (!can_use(1, user))
		return 0

	if (ishuman(target_mob))
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/external/affecting = H.get_organ(user.zone_sel.selecting)

		if(affecting.open == 0)
			if(user.client)
				return try_open_bandage_minigame(H, user, affecting, TRUE)
			else if(affecting.is_bandaged() && affecting.is_disinfected())
				to_chat(user, SPAN_WARNING("The wounds on [target_mob]'s [affecting.name] have already been treated."))
				return 1
			else
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
				user.visible_message(SPAN_NOTICE("\The [user] starts treating [target_mob]'s [affecting.name]."), \
										SPAN_NOTICE("You start treating [target_mob]'s [affecting.name]."))
				var/used = 0
				for (var/datum/wound/W in affecting.wounds)
					if (W.is_bandaged() && W.disinfected)
						continue
					if(used == amount)
						break
					var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level
					if(!do_mob(user, target_mob, W.damage/(5 + (medicine_skill ? medicine_skill - SKILL_LEVEL_TRAINED : 0))))
						to_chat(user, SPAN_NOTICE("You must stand still to bandage wounds."))
						break
					if (W.current_stage <= W.max_bleeding_stage)
						user.visible_message(SPAN_NOTICE("\The [user] cleans \a [W.desc] on [target_mob]'s [affecting.name] and seals the edges with bioglue."), \
												SPAN_NOTICE("You clean and seal \a [W.desc] on [target_mob]'s [affecting.name]."))
						//H.add_side_effect("Itch")
					else if (W.damage_type == INJURY_TYPE_BRUISE)
						user.visible_message(SPAN_NOTICE("\The [user] places a medical patch over \a [W.desc] on [target_mob]'s [affecting.name]."), \
												SPAN_NOTICE("You place a medical patch over \a [W.desc] on [target_mob]'s [affecting.name]."))
					else
						user.visible_message(SPAN_NOTICE("\The [user] smears some bioglue over \a [W.desc] on [target_mob]'s [affecting.name]."), \
												SPAN_NOTICE("You smear some bioglue over \a [W.desc] on [target_mob]'s [affecting.name]."))
					playsound(src, pick(apply_sounds), 25)
					W.bandage()
					W.disinfect()
					W.heal_damage(heal_brute)
					used++
				affecting.update_damages()
				if(used == amount)
					if(affecting.is_bandaged())
						to_chat(user, SPAN_WARNING("\The [src] is used up."))
					else
						to_chat(user, SPAN_WARNING("\The [src] is used up, but there are more wounds to treat on \the [affecting.name]."))
				use(used)
				affecting.bandage_level = affecting.possible_bandage_level()
				H.update_bandages(TRUE)
		else
			if (can_operate(H))        //Checks if mob is lying down on table for surgery
				if (do_surgery(H,user,src))
					return
			else
				to_chat(user, SPAN_NOTICE("The [affecting.name] is cut open, you'll need more than a bandage!"))

// Advanced Burn Kit.
/obj/item/stack/medical/advanced/ointment
	name = "advanced burn kit"
	singular_name = "advanced burn kit"
	desc = "An advanced treatment kit for severe burns."
	icon_state = "burnkit"
	heal_burn = 8
	disinfects_wounds = TRUE
	treatment_effectiveness = 1.5
	origin_tech = list(TECH_BIO = 1)
	apply_sounds = SFX_OINTMENT
	applied_sounds = 'sound/items/advkit.ogg'
	automatic_charge_overlays = TRUE
	can_apply_through_space_suit = TRUE

/obj/item/stack/medical/advanced/ointment/full/Initialize()
	. = ..()
	amount = max_amount
	update_icon()

/obj/item/stack/medical/advanced/ointment/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(..())
		return 1

	if (istype(target_mob, /mob/living/carbon/human))
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/external/affecting = H.get_organ(user.zone_sel.selecting)

		if(affecting.open == 0)
			if(affecting.is_salved())
				to_chat(user, SPAN_WARNING("The wounds on [target_mob]'s [affecting.name] have already been salved."))
				return 1
			var/has_unbandaged_unsalved = FALSE
			for(var/datum/wound/W as anything in affecting.wounds)
				if(!W.salved && W.bandage_coverage <= 0)
					has_unbandaged_unsalved = TRUE
					break
			if(!has_unbandaged_unsalved)
				to_chat(user, SPAN_WARNING("You need to remove the bandages on [target_mob]'s [affecting.name] before applying [src]!"))
				return 1
			if(user.client)
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
				user.visible_message(
					SPAN_NOTICE("\The [user] starts treating burns on [target_mob]'s [affecting.name]."),
					SPAN_NOTICE("You start treating burns on [target_mob]'s [affecting.name].")
				)
				var/datum/tgui_module/ointment_minigame/minigame = new(H, affecting, src, TRUE)
				minigame.ui_interact(user)
				return 1
			else
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
				user.visible_message(SPAN_NOTICE("\The [user] starts salving wounds on [target_mob]'s [affecting.name]."), \
										SPAN_NOTICE("You start salving the wounds on [target_mob]'s [affecting.name]."))
				playsound(src, pick(apply_sounds), 25)
				var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level
				if(!do_mob(user, target_mob, 10 + (medicine_skill ? 5 * (SKILL_LEVEL_TRAINED - medicine_skill) : 0)))
					to_chat(user, SPAN_NOTICE("You must stand still to salve wounds."))
					return 1
				user.visible_message(SPAN_NOTICE("[user] covers wounds on [target_mob]'s [affecting.name] with regenerative membrane."), \
										SPAN_NOTICE("You cover wounds on [target_mob]'s [affecting.name] with regenerative membrane."))
				use(1)
				for(var/datum/wound/W as anything in affecting.wounds)
					if(W.bandage_coverage <= 0)
						W.salve()
						W.heal_damage(heal_burn)
		else
			if (can_operate(H))        //Checks if mob is lying down on table for surgery
				if (do_surgery(H,user,src))
					return
			else
				to_chat(user, SPAN_NOTICE("The [affecting.name] is cut open, you'll need more than a bandage!"))

/obj/item/stack/medical/splint
	name = "medical splints"
	desc = "Modular splints capable of supporting and immobilizing bones in both limbs and appendages."
	singular_name = "medical splint"
	icon_state = "splint"
	amount = 5
	max_amount = 5
	drop_sound = 'sound/items/drop/hat.ogg'
	pickup_sound = 'sound/items/pickup/hat.ogg'
	var/list/splintable_organs = list(BP_L_ARM,BP_R_ARM,BP_L_LEG,BP_R_LEG, BP_L_HAND, BP_R_HAND, BP_R_FOOT, BP_L_FOOT)

/obj/item/stack/medical/splint/full/Initialize()
	. = ..()
	amount = max_amount
	update_icon()

/obj/item/stack/medical/splint/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(..())
		return 1

	if (!can_use(1, user))
		return 0

	if (istype(target_mob, /mob/living/carbon/human))
		var/mob/living/carbon/human/H = target_mob
		var/mob/living/carbon/human/human_user = astype(user)
		var/obj/item/organ/external/affecting = H.get_organ(user.zone_sel.selecting)
		var/limb = affecting.name
		if(!(affecting.limb_name in splintable_organs))
			to_chat(user, SPAN_DANGER("You can't apply a splint there!"))
			return
		if(affecting.status & ORGAN_SPLINTED)
			to_chat(user, SPAN_DANGER("[target_mob]'s [limb] is already splinted!"))
			return
		if (target_mob != user)
			user.visible_message(SPAN_DANGER("[user] starts to apply \the [src] to [target_mob]'s [limb]."), SPAN_DANGER("You start to apply \the [src] to [target_mob]'s [limb]."), SPAN_DANGER("You hear something being wrapped."))
		else
			if(affecting == human_user?.get_active_hand_organ())
				to_chat(user, SPAN_DANGER("You can't apply a splint to the arm you're using!"))
				return
			user.visible_message(SPAN_DANGER("[user] starts to apply \the [src] to their [limb]."), SPAN_DANGER("You start to apply \the [src] to your [limb]."), SPAN_DANGER("You hear something being wrapped."))
		var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level
		if(do_after(user, 5 SECONDS + 25 * (medicine_skill ? SKILL_LEVEL_TRAINED - medicine_skill : 0), target_mob))
			if (target_mob != user)
				user.visible_message(SPAN_DANGER("[user] finishes applying \the [src] to [target_mob]'s [limb]."), SPAN_DANGER("You finish applying \the [src] to [target_mob]'s [limb]."), SPAN_DANGER("You hear something being wrapped."))
			else
				if(prob(25))
					user.visible_message(SPAN_DANGER("[user] successfully applies \the [src] to their [limb]."), SPAN_DANGER("You successfully apply \the [src] to your [limb]."), SPAN_DANGER("You hear something being wrapped."))
				else
					user.visible_message(SPAN_DANGER("[user] fumbles \the [src]."), SPAN_DANGER("You fumble \the [src]."), SPAN_DANGER("You hear something being wrapped."))
					return
			affecting.status |= ORGAN_SPLINTED
			use(1)
		return

/obj/item/stack/medical/splint/makeshift
	CRAFTING_RECIPE(splint, list(/obj/item/stack/rods = 1), tool = /obj/item/tape_roll, title = "Makeshift splint", assembly = TRUE)
	name = "makeshift splints"
	singular_name = "makeshift splint"
	desc = "For holding your limbs in place with duct tape and scrap metal."
	icon_state = "tape-splint"
	amount = 1
	splintable_organs = list(BP_L_ARM,BP_R_ARM,BP_L_LEG,BP_R_LEG)
