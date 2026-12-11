/datum/tgui_module/bandage_minigame
	var/datum/weakref/target_ref
	var/datum/weakref/limb_ref
	var/datum/weakref/stack_ref
	var/is_advanced = FALSE
	var/space_suit_obstructed = FALSE
	var/wraps_left_in_charge = 3
	var/list/wound_positions = list()

/datum/tgui_module/bandage_minigame/New(mob/living/carbon/human/target, obj/item/organ/external/limb, obj/item/stack/medical/stack, advanced = FALSE, obstructed = FALSE)
	..()
	target_ref = WEAKREF(target)
	limb_ref = WEAKREF(limb)
	stack_ref = WEAKREF(stack)
	is_advanced = advanced
	space_suit_obstructed = obstructed
	if(istype(limb))
		for(var/datum/wound/W as anything in limb.wounds)
			var/id = REF(W)
			wound_positions[id] = list(
				"x" = rand(28, 72),
				"y" = rand(20, 80),
				"angle" = rand(-38, 38)
			)

/datum/tgui_module/bandage_minigame/Destroy(force)
	target_ref = null
	limb_ref = null
	stack_ref = null
	wound_positions.Cut()
	return ..()

/datum/tgui_module/bandage_minigame/ui_state(mob/user)
	return GLOB.physical_state

/datum/tgui_module/bandage_minigame/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(stack) || QDELETED(stack))
		return STATUS_CLOSE
	if(stack.loc != user || !user.Adjacent(target) || limb.open != 0)
		return STATUS_CLOSE
	return ..()

/datum/tgui_module/bandage_minigame/ui_close(mob/user)
	. = ..()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(istype(stack) && !QDELETED(stack) && wraps_left_in_charge > 0 && wraps_left_in_charge < 3 && stack.amount > 0)
		stack.use(1)
	qdel(src)

/datum/tgui_module/bandage_minigame/ui_interact(mob/user, datum/tgui/ui)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	if(!istype(target) || !istype(limb))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "BandageMinigame", "Bandaging [target.name]'s [limb.name]", 540, 560)
		ui.set_autoupdate(TRUE)
		ui.open()

/datum/tgui_module/bandage_minigame/ui_data(mob/user)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(stack))
		return list()

	var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level || 0
	var/anatomy_skill = user.GetComponent(ANATOMY_SKILL_COMPONENT)?.skill_level || SKILL_LEVEL_UNFAMILIAR
	var/user_pain = ishuman(user) ? round(user:get_shock(), 1) : 0
	var/list/wound_list = list()
	for(var/datum/wound/W as anything in limb.wounds)
		var/id = REF(W)
		if(!wound_positions[id])
			wound_positions[id] = list("x" = rand(28, 72), "y" = rand(20, 80), "angle" = rand(-38, 38))
		wound_list += list(list(
			"id" = id,
			"desc" = W.desc,
			"damageType" = W.damage_type,
			"damage" = round(W.damage, 0.1),
			"bleedRate" = round(W.bleed_rate, 0.01),
			"bleedEstimate" = get_bleed_estimate(W.get_bleed_rate_ml(), anatomy_skill),
			"baseBleedRate" = round(W.base_bleed_rate, 0.01),
			"coverage" = round(W.bandage_coverage * 100),
			"isBandaged" = W.is_bandaged(),
			"disinfected" = W.disinfected,
			"x" = wound_positions[id]["x"],
			"y" = wound_positions[id]["y"],
			"angle" = wound_positions[id]["angle"] || 0
		))

	var/next_limb_name
	var/obj/item/organ/external/next_limb = find_next_wounded_limb(target, limb, medicine_skill)
	if(next_limb)
		next_limb_name = next_limb.name

	return list(
		"patientName" = target.name,
		"limbName" = limb.name,
		"nextLimbName" = next_limb_name,
		"totalBleedRate" = round(limb.get_bleed_rate(), 0.01),
		"totalBleedEstimate" = get_bleed_estimate(limb.get_bleed_rate_ml(), anatomy_skill),
		"chargesLeft" = stack.amount,
		"wrapsInCharge" = wraps_left_in_charge,
		"isAdvanced" = is_advanced,
		"disinfects" = stack.disinfects_wounds,
		"spaceSuitObstructed" = space_suit_obstructed,
		"arteryCut" = !!(limb.status & ORGAN_ARTERY_CUT),
		"skinColor" = get_limb_skin_color(target, limb),
		"bloodColor" = target.get_blood_color() || "#a10808",
		"limbBurnDamage" = round(LIMB_GET_BURN_DAMAGE(limb), 0.1),
		"medicineSkill" = medicine_skill,
		"userPain" = user_pain,
		"allBandaged" = stack.disinfects_wounds ? (limb.is_bandaged() && limb.is_disinfected()) : limb.is_bandaged(),
		"wounds" = wound_list
	)

/mob/living/carbon/human/proc/find_bandageable_limb(obj/item/organ/external/exclude_limb = null, is_advanced = FALSE, prioritize_severe = FALSE)
	var/obj/item/organ/external/best_limb
	var/best_score = -1
	for(var/obj/item/organ/external/O as anything in organs)
		if(O == exclude_limb || O.is_stump() || O.open != 0)
			continue
		if((O.status & ORGAN_ASSISTED) || (O.status & ORGAN_ROBOT))
			continue
		if(!LAZYLEN(O.wounds))
			continue
		var/done = is_advanced ? (O.is_bandaged() && O.is_disinfected()) : O.is_bandaged()
		if(done)
			continue
		if(!prioritize_severe)
			return O
		var/score = (O.get_bleed_rate() * 100) + LIMB_GET_BRUTE_DAMAGE(O) + LIMB_GET_BURN_DAMAGE(O) + ((O.status & ORGAN_ARTERY_CUT) ? 50 : 0)
		if(score > best_score)
			best_score = score
			best_limb = O
	return best_limb

/datum/tgui_module/bandage_minigame/proc/find_next_wounded_limb(mob/living/carbon/human/target, obj/item/organ/external/current_limb, medicine_skill = 0)
	var/prioritize_severe = (medicine_skill >= SKILL_LEVEL_PROFESSIONAL)
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	return target.find_bandageable_limb(current_limb, stack ? stack.disinfects_wounds : is_advanced, prioritize_severe)

/datum/tgui_module/bandage_minigame/proc/get_bleed_estimate(ml_per_sec, anatomy_skill)
	if(ml_per_sec <= 0)
		return "None"
	switch(anatomy_skill)
		if(SKILL_LEVEL_PROFESSIONAL)
			return "~[round(ml_per_sec, 0.1)] mL/s"
		if(SKILL_LEVEL_TRAINED)
			var/rounded = max(0.5, round(ml_per_sec * 2) / 2)
			return "~[rounded] mL/s"
		if(SKILL_LEVEL_FAMILIAR)
			if(ml_per_sec < 1.5)
				return "~1–2 mL/s"
			if(ml_per_sec < 3.5)
				return "~2–4 mL/s"
			if(ml_per_sec < 6.5)
				return "~4–7 mL/s"
			return "~7+ mL/s"
	if(ml_per_sec < 1.5)
		return "Light"
	if(ml_per_sec < 3.5)
		return "Moderate"
	if(ml_per_sec < 6.5)
		return "Heavy"
	return "Severe"

/datum/tgui_module/bandage_minigame/proc/get_limb_skin_color(mob/living/carbon/human/target, obj/item/organ/external/limb)
	var/obj/item/organ/external/chest = target.get_organ(BP_CHEST)
	var/icon/sample = (chest && chest.species == limb.species && istype(chest.mob_icon)) ? chest.mob_icon : (istype(limb.mob_icon) ? limb.mob_icon : null)
	if(istype(sample))
		var/px = sample.GetPixel(16, 16)
		if(px && length(px) >= 7)
			var/hex = copytext(px, 1, 8)
			if(hex != "#000000")
				return hex
	if(limb.skin_color && limb.skin_color != "#000000")
		return limb.skin_color
	if(!isnull(limb.s_tone))
		var/r = clamp(252 + limb.s_tone, 55, 255)
		var/g = clamp(220 + limb.s_tone, 38, 240)
		var/b = clamp(192 + limb.s_tone, 26, 220)
		return rgb(r, g, b)
	if(limb.species?.flesh_color)
		return limb.species.flesh_color
	return "#f2d4ba"

/datum/tgui_module/bandage_minigame/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE

	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(stack) || QDELETED(stack))
		return FALSE

	switch(action)
		if("wrap")
			if(stack.amount <= 0 || wraps_left_in_charge <= 0)
				return TRUE
			var/overtight = !!params["overtight"]
			var/list/wrap_targets = params["wraps"]
			if(!islist(wrap_targets) || !length(wrap_targets))
				wrap_targets = list(list(
					"woundId" = params["woundId"],
					"quality" = params["quality"]
				))

			var/medicine_skill = usr.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level || 0
			var/skill_level_bonus = max(0, medicine_skill - SKILL_LEVEL_TRAINED)
			var/suit_penalty = space_suit_obstructed ? 0.55 : 1.0
			var/base_reduction = stack.bleed_reduction_per_wrap + (skill_level_bonus * 0.025)
			var/base_coverage = stack.coverage_per_wrap + (skill_level_bonus * 0.08)

			var/hit_any = FALSE
			for(var/list/entry in wrap_targets)
				if(!islist(entry))
					continue
				var/wound_id = entry["woundId"]
				var/quality = clamp(text2num(entry["quality"]) || 0.5, 0.15, 1.0)
				var/datum/wound/target_wound
				for(var/datum/wound/W as anything in limb.wounds)
					if(REF(W) == wound_id)
						target_wound = W
						break
				if(!target_wound)
					continue
				hit_any = TRUE
				var/bleed_reduction = max(0.015, base_reduction * quality * suit_penalty)
				var/patch_coverage = clamp(base_coverage * quality * suit_penalty, 0.08, 1.0)
				target_wound.bandage(patch_coverage, bleed_reduction)
				if(stack.disinfects_wounds)
					target_wound.disinfect()
				if(stack.heal_brute > 0)
					target_wound.heal_damage(stack.heal_brute * quality)

			if(!hit_any)
				return TRUE

			if(overtight)
				limb.add_pain(4)
				if(target == usr)
					to_chat(usr, SPAN_DANGER("Ouch! You pull the bandage too tightly and pinch your [limb.name]!"))
				else
					to_chat(usr, SPAN_WARNING("You pull the bandage too tightly around [target]'s [limb.name]!"))
					to_chat(target, SPAN_DANGER("Ouch! \The [usr] pulls the bandage too tightly, pinching your [limb.name]!"))

			if(stack.apply_sounds)
				playsound(stack, islist(stack.apply_sounds) ? pick(stack.apply_sounds) : stack.apply_sounds, 25)

			wraps_left_in_charge--
			if(wraps_left_in_charge <= 0)
				stack.use(1)
				if(stack && !QDELETED(stack) && stack.amount > 0)
					wraps_left_in_charge = 3
				else
					wraps_left_in_charge = 0

			limb.update_damages()
			limb.bandage_level = limb.possible_bandage_level()
			target.update_bandages(TRUE)

			var/done_treating = stack.disinfects_wounds ? (limb.is_bandaged() && limb.is_disinfected()) : limb.is_bandaged()
			if(done_treating)
				usr.visible_message(
					SPAN_NOTICE("\The [usr] finishes bandaging [target]'s [limb.name]."),
					SPAN_NOTICE("You finish bandaging [target]'s [limb.name].")
				)
			return TRUE

		if("next_limb")
			var/medicine_skill = usr.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level || 0
			var/obj/item/organ/external/next_limb = find_next_wounded_limb(target, limb, medicine_skill)
			if(next_limb && stack.amount > 0)
				limb_ref = WEAKREF(next_limb)
				space_suit_obstructed = !!stack:is_space_suit_obstructing(target, next_limb)
				wound_positions.Cut()
				for(var/datum/wound/W as anything in next_limb.wounds)
					wound_positions[REF(W)] = list(
						"x" = rand(28, 72),
						"y" = rand(20, 80),
						"angle" = rand(-38, 38)
					)
				usr.visible_message(
					SPAN_NOTICE("\The [usr] moves on to bandaging [target]'s [next_limb.name]."),
					SPAN_NOTICE("You move on to bandaging [target]'s [next_limb.name].")
				)
			return TRUE

		if("finish")
			ui.close()
			return TRUE
