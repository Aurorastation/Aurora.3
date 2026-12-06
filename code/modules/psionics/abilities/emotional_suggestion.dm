/datum/moodlet/emotional_suggestion
	moodlet_descriptor = SPAN_GOOD("Experienced a soothing emotional suggestion.")
	initial_descriptor = null
	duration = 15 MINUTES

/singleton/psionic_power/emotional_suggestion
	name = "Emotional Suggestion"
	desc = "Allows you to psionically commune with the target."
	icon_state = "tech_gambit"
	ability_flags = PSI_FLAG_EVENT|PSI_FLAG_CANON
	spell_path = /obj/item/spell/emotional_suggestion

/obj/item/spell/emotional_suggestion
	name = "emotional suggestion"
	desc = "Suggest an emotion to someone."
	icon_state = "generic"
	item_icons = null
	cast_methods = CAST_RANGED|CAST_MELEE
	aspect = ASPECT_PSIONIC
	cooldown = 10
	psi_cost = 15

/obj/item/spell/emotional_suggestion/on_melee_cast(atom/hit_atom, mob/living/user, def_zone)
	. = ..()
	if(!.)
		return
	emotional_suggestion(hit_atom, user)

/obj/item/spell/emotional_suggestion/on_ranged_cast(atom/hit_atom, mob/user)
	. = ..()
	if(!.)
		return
	emotional_suggestion(hit_atom, user)

/obj/item/spell/emotional_suggestion/proc/emotional_suggestion(atom/hit_atom, mob/user)
	if(!isliving(hit_atom))
		return

	var/mob/living/target = hit_atom
	if(target.stat == DEAD)
		to_chat(user, SPAN_WARNING("Not even a psion of your level can suggest to the dead."))
		return

	var/psi_blocked = target.is_psi_blocked(user, FALSE)
	if(psi_blocked)
		to_chat(user, psi_blocked)
		return

	var/text = tgui_input_list(user, "Which emotion would you like to suggest?", "Emotional Suggestion", list("Calm", "Happiness", "Sadness", "Fear", "Anger", "Stress", "Confusion"))
	if(!text)
		return

	text = lowertext(text)

	if(target.stat == DEAD)
		to_chat(user, SPAN_WARNING("Not even a psion of your level can suggest to the dead."))
		return

	log_say("[key_name(user)] suggested an emotion to [key_name(target)]: [text]")

	to_chat(user, SPAN_CULT("You psionically suggest an emotion to [target]: [text]"))

	for (var/mob/M in GLOB.player_list)
		if (istype(M, /mob/abstract/new_player))
			continue
		else if(M.stat == DEAD && (M.client.prefs.toggles & CHAT_GHOSTEARS))
			to_chat(M, "<span class='notice'>[user] psionically suggests an emotion to [target]:</span> [text]")

	var/mob/living/carbon/human/H = target
	var/target_sensitivity = H.check_psi_sensitivity()
	if(target_sensitivity >= 1)
		// Augmented case for anyone with enhancements to their psi-sensitivity
		to_chat(H, SPAN_NOTICE("<i>[user] blinks, their eyes briefly developing an unnatural shine.</i>"))
		to_chat(H, SPAN_NOTICE("You sense [user]'s psyche link with your own, and an emotion of <b>[text]</b> washes through your mind."))
	else if (target_sensitivity >= 0)
		// Standard case for most characters.
		to_chat(H, SPAN_NOTICE("An emotion from outside your consciousness slips into your mind: <b>[text]</b>."))
	else
		// Negative sensitivity case, message arrives scrambled.
		// 25% of the message is scrambled per negative point of psi-sensitivity. Allowing fractional points.
		var/scrambled_message = stars(text, (abs(target_sensitivity) * 25))
		to_chat(H, SPAN_NOTICE("A half-formed emotion passes through your mind: <b>[scrambled_message]</b>."))

	switch(text)
		if("calm", "happiness")
			var/datum/component/morale/morale_comp = H.GetComponent(MORALE_COMPONENT)
			if(morale_comp)
				var/datum/moodlet/suggestion = morale_comp.load_moodlet(/datum/moodlet/emotional_suggestion, 5)
				suggestion.refresh_moodlet()
				suggestion.moodlet_descriptor = SPAN_GOOD("Felt a wave of [text] from an outside mind.")
		if("fear", "stress")
			try_deal_psychic_damage(H, user, psi_damage = -6, psi_sensitivity_multiplier = -1, adpi_chance = 5, moodlet_type = /datum/moodlet/psiren_psi_damage/psionic_assault)
		if("sadness", "anger", "confusion")
			try_deal_psychic_damage(H, user, psi_damage = -4, psi_sensitivity_multiplier = -0.5, adpi_chance = 0, moodlet_type = /datum/moodlet/psiren_psi_damage/psionic_assault)
