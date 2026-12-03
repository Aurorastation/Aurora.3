/datum/tgui_module/ointment_minigame
	var/datum/weakref/target_ref
	var/datum/weakref/limb_ref
	var/datum/weakref/stack_ref
	var/is_advanced = FALSE
	var/sprays_left_in_charge = 2
	var/list/wound_positions = list()

/datum/tgui_module/ointment_minigame/New(mob/living/carbon/human/target, obj/item/organ/external/limb, obj/item/stack/medical/stack, advanced = FALSE)
	..()
	target_ref = WEAKREF(target)
	limb_ref = WEAKREF(limb)
	stack_ref = WEAKREF(stack)
	is_advanced = advanced
	if(istype(limb))
		for(var/datum/wound/W as anything in limb.wounds)
			var/id = REF(W)
			wound_positions[id] = list(
				"x" = rand(28, 72),
				"y" = rand(20, 80),
				"angle" = rand(-38, 38)
			)

/datum/tgui_module/ointment_minigame/Destroy(force)
	target_ref = null
	limb_ref = null
	stack_ref = null
	wound_positions.Cut()
	return ..()

/datum/tgui_module/ointment_minigame/ui_state(mob/user)
	return GLOB.physical_state

/datum/tgui_module/ointment_minigame/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(stack) || QDELETED(stack))
		return STATUS_CLOSE
	if(stack.loc != user || !user.Adjacent(target) || limb.open != 0)
		return STATUS_CLOSE
	return ..()

/datum/tgui_module/ointment_minigame/ui_close(mob/user)
	. = ..()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(istype(stack) && !QDELETED(stack) && sprays_left_in_charge > 0 && sprays_left_in_charge < 2 && stack.amount > 0)
		stack.use(1)
	qdel(src)

/datum/tgui_module/ointment_minigame/ui_interact(mob/user, datum/tgui/ui)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	if(!istype(target) || !istype(limb))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OintmentMinigame", "Treating Burns on [target.name]'s [limb.name]", 540, 575)
		ui.set_autoupdate(TRUE)
		ui.open()

/datum/tgui_module/ointment_minigame/ui_data(mob/user)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(stack))
		return list()

	var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level || 0
	var/user_pain = ishuman(user) ? round(user:get_shock(), 1) : 0
	var/list/wound_list = list()
	var/any_treatable = FALSE

	for(var/datum/wound/W as anything in limb.wounds)
		var/id = REF(W)
		if(!wound_positions[id])
			wound_positions[id] = list("x" = rand(28, 72), "y" = rand(20, 80), "angle" = rand(-38, 38))
		var/is_bandaged = W.bandage_coverage > 0
		if(!W.salved && !is_bandaged)
			any_treatable = TRUE
		wound_list += list(list(
			"id" = id,
			"desc" = W.desc,
			"damageType" = W.damage_type,
			"damage" = round(W.damage, 0.1),
			"salved" = W.salved,
			"isBandaged" = is_bandaged,
			"x" = wound_positions[id]["x"],
			"y" = wound_positions[id]["y"],
			"angle" = wound_positions[id]["angle"] || 0
		))

	var/next_limb_name
	var/obj/item/organ/external/next_limb = find_next_burn_limb(target, limb)
	if(next_limb)
		next_limb_name = next_limb.name

	return list(
		"patientName" = target.name,
		"limbName" = limb.name,
		"nextLimbName" = next_limb_name,
		"chargesLeft" = stack.amount,
		"spraysInCharge" = sprays_left_in_charge,
		"isAdvanced" = is_advanced,
		"skinColor" = get_limb_skin_color(target, limb),
		"bloodColor" = target.get_blood_color() || "#a10808",
		"limbBurnDamage" = round(LIMB_GET_BURN_DAMAGE(limb), 0.1),
		"medicineSkill" = medicine_skill,
		"userPain" = user_pain,
		"allSalved" = !any_treatable,
		"wounds" = wound_list
	)

/datum/tgui_module/ointment_minigame/proc/find_next_burn_limb(mob/living/carbon/human/target, obj/item/organ/external/current_limb)
	for(var/obj/item/organ/external/O as anything in target.organs)
		if(O == current_limb || O.is_stump() || O.open != 0)
			continue
		if((O.status & ORGAN_ASSISTED) || (O.status & ORGAN_ROBOT))
			continue
		if(target.head && O.name == BP_HEAD && istype(target.head, /obj/item/clothing/head/helmet/space))
			continue
		if(target.wear_suit && O.name != BP_HEAD && istype(target.wear_suit, /obj/item/clothing/suit/space))
			continue
		for(var/datum/wound/W as anything in O.wounds)
			if(!W.salved && W.bandage_coverage <= 0)
				return O
	return null

/datum/tgui_module/ointment_minigame/proc/get_limb_skin_color(mob/living/carbon/human/target, obj/item/organ/external/limb)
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

/datum/tgui_module/ointment_minigame/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE

	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/stack/medical/stack = stack_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(stack) || QDELETED(stack))
		return FALSE

	switch(action)
		if("spray")
			if(stack.amount <= 0 || sprays_left_in_charge <= 0)
				return TRUE
			var/wound_id = params["woundId"]
			var/effectiveness = clamp(text2num(params["effectiveness"]) || 0.4, 0.2, 1.0)
			var/overshot = !!params["overshot"]

			var/datum/wound/target_wound
			for(var/datum/wound/W as anything in limb.wounds)
				if(REF(W) == wound_id)
					target_wound = W
					break
			if(!target_wound)
				return TRUE

			if(target_wound.bandage_coverage > 0)
				to_chat(usr, SPAN_WARNING("You can't apply [stack] to \a [target_wound.desc] while it is bandaged!"))
				return TRUE

			if(overshot)
				limb.add_pain(4)
				if(target == usr)
					to_chat(usr, SPAN_DANGER("Ouch! You oversaturate the burn on your [limb.name] with [stack], stinging the raw tissue!"))
				else
					to_chat(usr, SPAN_WARNING("You oversaturate the burn on [target]'s [limb.name] with [stack]!"))
					to_chat(target, SPAN_DANGER("Ouch! \The [usr] oversaturates the burn on your [limb.name] with [stack], stinging the raw tissue!"))

			if(!target_wound.salved)
				target_wound.salve()
				if(stack.heal_burn > 0)
					target_wound.heal_damage(stack.heal_burn * effectiveness * stack.treatment_effectiveness)
				if(stack.disinfects_wounds && effectiveness >= 0.75)
					target_wound.disinfect()

			if(stack.apply_sounds)
				playsound(stack, islist(stack.apply_sounds) ? pick(stack.apply_sounds) : stack.apply_sounds, 25)

			sprays_left_in_charge--
			if(sprays_left_in_charge <= 0)
				stack.use(1)
				if(stack && !QDELETED(stack) && stack.amount > 0)
					sprays_left_in_charge = 2
				else
					sprays_left_in_charge = 0

			limb.update_damages()

			var/any_left = FALSE
			for(var/datum/wound/W as anything in limb.wounds)
				if(!W.salved && W.bandage_coverage <= 0)
					any_left = TRUE
					break
			if(!any_left)
				usr.visible_message(
					SPAN_NOTICE("\The [usr] finishes salving [target]'s [limb.name]."),
					SPAN_NOTICE("You finish salving [target]'s [limb.name].")
				)
			return TRUE

		if("next_limb")
			var/obj/item/organ/external/next_limb = find_next_burn_limb(target, limb)
			if(next_limb && stack.amount > 0)
				limb_ref = WEAKREF(next_limb)
				wound_positions.Cut()
				for(var/datum/wound/W as anything in next_limb.wounds)
					wound_positions[REF(W)] = list(
						"x" = rand(28, 72),
						"y" = rand(20, 80),
						"angle" = rand(-38, 38)
					)
				usr.visible_message(
					SPAN_NOTICE("\The [usr] moves on to treating burns on [target]'s [next_limb.name]."),
					SPAN_NOTICE("You move on to treating burns on [target]'s [next_limb.name].")
				)
			return TRUE

		if("finish")
			ui.close()
			return TRUE
