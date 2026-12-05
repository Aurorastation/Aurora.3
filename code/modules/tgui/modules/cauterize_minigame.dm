/obj/item/proc/get_cauterize_stats()
	return list(
		"heat_rate" = 38,
		"sweet_width" = 26,
		"hit_radius" = 16,
		"scar_severity" = 1.0,
		"burn_damage" = 3,
		"pain" = 45,
		"overshoot_pain" = 75,
		"cursor_penalty" = 0,
		"sway" = 0,
		"fuel_cost" = 0,
		"sound" = 'sound/items/surgery/cautery.ogg'
	)

/datum/tgui_module/cauterize_minigame
	var/datum/weakref/target_ref
	var/datum/weakref/limb_ref
	var/datum/weakref/tool_ref
	var/is_welder = FALSE
	var/artery_x = 50
	var/artery_y = 50

/datum/tgui_module/cauterize_minigame/New(mob/living/carbon/human/target, obj/item/organ/external/limb, obj/item/tool, welder_mode = FALSE)
	..()
	target_ref = WEAKREF(target)
	limb_ref = WEAKREF(limb)
	tool_ref = WEAKREF(tool)
	is_welder = welder_mode
	artery_x = rand(36, 64)
	artery_y = rand(28, 72)

/datum/tgui_module/cauterize_minigame/Destroy(force)
	target_ref = null
	limb_ref = null
	tool_ref = null
	return ..()

/datum/tgui_module/cauterize_minigame/ui_state(mob/user)
	return GLOB.physical_state

/datum/tgui_module/cauterize_minigame/ui_status(mob/user, datum/ui_state/state)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/tool = tool_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(tool) || QDELETED(tool))
		return STATUS_CLOSE
	if(tool.loc != user || !user.Adjacent(target) || limb.open != 0)
		return STATUS_CLOSE
	if(is_welder)
		var/obj/item/weldingtool/W = tool
		if(!istype(W) || !W.isOn())
			return STATUS_CLOSE
	return ..()

/datum/tgui_module/cauterize_minigame/ui_close(mob/user)
	. = ..()
	qdel(src)

/datum/tgui_module/cauterize_minigame/ui_interact(mob/user, datum/tgui/ui)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	if(!istype(target) || !istype(limb))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CauterizeMinigame", "Cauterizing [target.name]'s [limb.name]", 540, 560)
		ui.set_autoupdate(TRUE)
		ui.open()

/datum/tgui_module/cauterize_minigame/ui_data(mob/user)
	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/tool = tool_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(tool))
		return list()

	var/medicine_skill = user.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level || 0
	var/surgery_skill = user.GetComponent(SURGERY_SKILL_COMPONENT)?.skill_level || 0
	var/user_pain = ishuman(user) ? round(user:get_shock(), 1) : 0
	var/list/stats = tool.get_cauterize_stats()

	return list(
		"patientName" = target.name,
		"limbName" = limb.name,
		"arteryName" = limb.artery_name || "artery",
		"toolName" = tool.name,
		"isWelder" = is_welder,
		"hasArteryCut" = !!(limb.status & ORGAN_ARTERY_CUT),
		"arteryX" = artery_x,
		"arteryY" = artery_y,
		"burnDamage" = round(LIMB_GET_BURN_DAMAGE(limb), 0.1),
		"medicineSkill" = medicine_skill,
		"surgerySkill" = surgery_skill,
		"userPain" = user_pain,
		"heatRate" = stats["heat_rate"],
		"sweetWidth" = stats["sweet_width"],
		"hitRadius" = stats["hit_radius"],
		"cursorPenalty" = stats["cursor_penalty"],
		"sway" = stats["sway"]
	)

/datum/tgui_module/cauterize_minigame/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE

	var/mob/living/carbon/human/target = target_ref?.resolve()
	var/obj/item/organ/external/limb = limb_ref?.resolve()
	var/obj/item/tool = tool_ref?.resolve()
	if(!istype(target) || !istype(limb) || !istype(tool) || QDELETED(tool))
		return FALSE

	switch(action)
		if("cauterize")
			if(!(limb.status & ORGAN_ARTERY_CUT))
				return TRUE

			var/accuracy = clamp(text2num(params["accuracy"]) || 0, 0, 1)
			var/temp_quality = clamp(text2num(params["tempQuality"]) || 0, 0, 1)
			var/overheated = !!params["overheated"]
			var/medicine_skill = usr.GetComponent(MEDICINE_SKILL_COMPONENT)?.skill_level || SKILL_LEVEL_UNFAMILIAR
			var/consequence_mult = clamp(1.0 - (max(0, medicine_skill - SKILL_LEVEL_UNFAMILIAR) * 0.15), 0.55, 1.0)
			var/list/stats = tool.get_cauterize_stats()
			var/burn_dmg = max(1, round((stats["burn_damage"] || 3) * consequence_mult, 0.1))
			var/pain_amt = max(10, round((stats["pain"] || 45) * consequence_mult))
			var/overshoot_pain_amt = max(15, round((stats["overshoot_pain"] || round((stats["pain"] || 45) * 1.5)) * consequence_mult))
			var/scar_sev = max(0.25, (stats["scar_severity"] || 1.0) * consequence_mult)
			var/fuel_cost = stats["fuel_cost"] || 0

			if(is_welder && fuel_cost > 0)
				var/obj/item/weldingtool/W = tool
				if(!istype(W) || !W.isOn() || !W.use(fuel_cost))
					ui.close()
					return TRUE

			playsound(target, stats["sound"] || 'sound/items/surgery/cautery.ogg', 35)

			if(overheated)
				limb.take_damage(0, burn_dmg + 2, used_weapon = tool)
				limb.add_pain(overshoot_pain_amt)
				if(target.stat == CONSCIOUS && target.can_feel_pain())
					target.emote("scream")
				if(target == usr)
					to_chat(usr, SPAN_DANGER("You overheat \the [tool] against your [limb.name], scorching the tissue!"))
				else
					to_chat(usr, SPAN_WARNING("You overheat \the [tool] against [target]'s [limb.name], scorching the tissue!"))
					to_chat(target, SPAN_DANGER("Agony shoots through your [limb.name] as \the [usr] scorches it with \the [tool]!"))
				limb.update_damages()
				return TRUE

			if(accuracy >= 0.65 && temp_quality >= 0.75)
				limb.status &= ~ORGAN_ARTERY_CUT
				limb.take_damage(0, burn_dmg, used_weapon = tool)
				limb.add_pain(pain_amt)
				if(target.stat == CONSCIOUS && target.can_feel_pain())
					target.emote("scream")
				var/datum/component/limb_scarred/scar = limb.LoadComponent(/datum/component/limb_scarred)
				scar.add_scarring(scar_sev)
				limb.update_damages()
				usr.visible_message(
					SPAN_WARNING("\The [usr] field-cauterizes the severed [limb.artery_name] in [target]'s [limb.name] with \the [tool], leaving a deep scar!"),
					SPAN_NOTICE("You field-cauterize the severed [limb.artery_name] in [target]'s [limb.name], leaving a permanent scar.")
				)
				if(target != usr)
					to_chat(target, SPAN_DANGER("A searing pain flashes through your [limb.name] as your [limb.artery_name] is cauterized shut!"))
			else
				limb.take_damage(0, max(1, round(burn_dmg * 0.65)), used_weapon = tool)
				limb.add_pain(max(15, round(pain_amt * 0.5)))
				if(target.stat == CONSCIOUS && target.can_feel_pain())
					target.emote("scream")
				limb.update_damages()
				to_chat(usr, SPAN_WARNING("You fail to hold steady heat over the severed [limb.artery_name]!"))
			return TRUE

		if("finish")
			ui.close()
			return TRUE
