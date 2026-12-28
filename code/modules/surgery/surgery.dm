/* SURGERY STEPS */

/singleton/surgery_step
	var/name
	/// Player-facing summary of what this step does and any special tool requirements.
	var/description
	var/surgery_candidate_flags = 0
	var/strict_access_requirement = TRUE
	var/shock_level = 0
	/// Verb displayed before each organ name in the selection radial.
	var/organ_radial_action
	var/priority = 0	//steps with higher priority would be attempted first

	/// type path referencing tools that can be used for this step, and how well are they suited for it
	var/list/allowed_tools = null
	/// type paths referencing races that this step applies to.
	var/list/allowed_species = null
	var/list/disallowed_species = list("Nymph")

	/// The amount of time (in seconds) required to perform this surgery, before any modifiers are applied.
	var/base_surgery_time = 5 SECONDS

	/// evil infection stuff that will make everyone hate me
	var/can_infect = FALSE
	/// How much blood this step can get on surgeon. 1 - hands, 2 - full body.
	var/blood_level = 0

	var/requires_surgery_compatibility = TRUE
	/// Whether this step may be performed on oneself while standing and away from an operating surface.
	var/standing_self_surgery = FALSE
	///If this step can be performed with a keyhole incision, it will be set to TRUE. This is used by the surgery planner to determine if a step can be performed with a keyhole incision.
	var/possible_with_keyhole = FALSE

	/**
	 * The associative list of skills and their paired requirement levels to be able to perform a given surgery.
	 * These are considered soft requirements, so if a surgery requires skill level 3 in something, and you're at level 1
	 * Then the surgery will take a penalty of twice the skill_diff_fail_modifier (30% by default).
	 * Exceeding the skill requirement can also offset having lower success rates from things like tools.
	 */
	var/alist/skill_requirements

	/// The bonus (or penalty) fail rate to a surgery per point of skill diff. As a percent chance.
	var/skill_diff_fail_modifier = SURGERY_DIFFICULTY_EASY

/// Returns how well tool is suited for this step.
/singleton/surgery_step/proc/tool_quality(obj/item/tool)
	for(var/T in allowed_tools)
		var/return_value = check_tool_quality(tool, T, allowed_tools[T], requires_surgery_compatibility)
		if(return_value)
			return return_value
		if(istype(tool,T))
			return allowed_tools[T]
	return FALSE

/** Returns the skills used for this step after user- and target-specific modifiers. */
/singleton/surgery_step/proc/get_skill_requirements(mob/living/user, mob/living/carbon/human/target)
	return skill_requirements

/**
 * Returns the skills used for this particular operation. Most steps use their
 * static requirements, but procedures that can cross organic and mechanical
 * anatomy may select a requirement from the patient state.
 *
 * preferred_skill_component is used by specialized planners to ask whether a
 * step can be performed using their skill. Live surgery leaves it unset.
 * tool is the actual item used in live surgery, including donor organs and limbs.
 */
/singleton/surgery_step/proc/get_surgery_skill_requirements(mob/living/user, mob/living/carbon/human/target, target_zone, preferred_skill_component, obj/item/tool)
	var/list/effective_skill_requirements = get_skill_requirements(user, target)
	if(preferred_skill_component && (!effective_skill_requirements || isnull(effective_skill_requirements[preferred_skill_component])))
		return null
	return effective_skill_requirements

/** Selects one permitted skill, preferring the surgeon's strongest skill live. */
/singleton/surgery_step/proc/get_alternative_surgery_skill_requirements(mob/living/user, list/permitted_skills, required_level, preferred_skill_component)
	if(!length(permitted_skills))
		return null

	var/selected_skill
	if(preferred_skill_component)
		if(!(preferred_skill_component in permitted_skills))
			return null
		selected_skill = preferred_skill_component
	else
		var/best_level = -1
		for(var/skill_component in permitted_skills)
			var/skill_level = GET_SKILL_LEVEL(user, skill_component)
			if(isnull(skill_level))
				continue
			if(!selected_skill || skill_level > best_level)
				selected_skill = skill_component
				best_level = skill_level
		if(!selected_skill)
			selected_skill = permitted_skills[1]

	var/list/requirements = list()
	requirements[selected_skill] = required_level
	return requirements

/** Selects skills from the organ being handled, independently of its owner's species. */
/singleton/surgery_step/proc/get_organ_surgery_skill_requirements(mob/living/user, obj/item/organ/organ, required_level, preferred_skill_component)
	if(!istype(organ))
		return null
	var/list/permitted_skills = list()
	add_organ_surgery_skills(organ, permitted_skills)
	return get_alternative_surgery_skill_requirements(user, permitted_skills, required_level, preferred_skill_component)

/singleton/surgery_step/proc/add_organ_surgery_skills(obj/item/organ/organ, list/permitted_skills)
	if(BP_IS_ROBOTIC(organ) || organ.robotic >= ROBOTIC_MECHANICAL)
		permitted_skills |= ROBOTICS_SKILL_COMPONENT
	else if(organ.organ_tag == BP_BRAIN \
		|| (organ.status & ORGAN_ASSISTED) \
		|| organ.robotic >= ROBOTIC_ASSISTED)
		permitted_skills |= list(SURGERY_SKILL_COMPONENT, ROBOTICS_SKILL_COMPONENT)
	else
		permitted_skills |= SURGERY_SKILL_COMPONENT

/// Returns the time required to perform this step after step-specific user and target modifiers.
/singleton/surgery_step/proc/get_surgery_time(mob/living/user, mob/living/carbon/human/target)
	return base_surgery_time

/// Checks if this step applies to the user mob at all
/singleton/surgery_step/proc/is_valid_target(mob/living/carbon/human/target)
	if(!ishuman(target))
		return FALSE

	if(allowed_species)
		for(var/species in allowed_species)
			if(target.species.get_bodytype() == species)
				return TRUE

	if(disallowed_species)
		for(var/species in disallowed_species)
			if(target.species.get_bodytype() == species)
				return FALSE

	return TRUE


/// Checks whether this step can be applied with the given user and target
/singleton/surgery_step/proc/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!ishuman(target))
		return FALSE

	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	var/canceled = FALSE
	SEND_SIGNAL(target, COMSIG_BEGIN_SURGERY, &canceled, affected, user, src)
	if(canceled)
		return FALSE

	if(affected)
		if(BP_IS_ROBOTIC(affected))
			if((surgery_candidate_flags & (SURGERY_NEEDS_INCISION | SURGERY_NEEDS_RETRACTED | SURGERY_NEEDS_ENCASEMENT)) && affected.open != ORGAN_ENCASED_RETRACTED)
				return FALSE
		else
			var/open_threshold = ORGAN_CLOSED
			if(surgery_candidate_flags & SURGERY_NEEDS_INCISION)
				open_threshold = ORGAN_OPEN_INCISION
			else if(surgery_candidate_flags & SURGERY_NEEDS_RETRACTED)
				open_threshold = ORGAN_OPEN_RETRACTED
			else if(surgery_candidate_flags & SURGERY_NEEDS_ENCASEMENT)
				open_threshold = affected.encased ? ORGAN_ENCASED_RETRACTED : ORGAN_OPEN_RETRACTED
			if(open_threshold)
				var/access = affected.get_surgical_access()
				if(!(possible_with_keyhole && access == ORGAN_OPEN_KEYHOLE) && (access < open_threshold || (strict_access_requirement && access != open_threshold)))
					return FALSE

		for(var/obj/item/covering_item in target.get_covering_equipped_items(affected.body_part))
			if(covering_item.item_flags & ITEM_FLAG_THICK_MATERIAL)
				FEEDBACK_FAILURE(user, "The [covering_item.name] covering [target]'s [parse_zone(target_zone)] is too thick for you to do surgery through!")
				return FALSE

	var/list/choices = get_organ_choices(target, target_zone)
	return isnull(choices) || length(choices)

/// Returns the deepest unbandaged cut large enough to substitute for an incision.
/obj/item/organ/external/proc/get_traumatic_incision()
	// A flesh wound starts at 25 damage per cut. Merged cuts are measured individually.
	var/deepest_cut = 25
	for(var/datum/wound/cut/wound in wounds)
		if(wound.bandaged || wound.current_stage > wound.max_bleeding_stage)
			continue
		var/depth = wound.wound_damage()
		if(depth >= deepest_cut)
			. = wound
			deepest_cut = depth

/// Traumatic cuts can provide an initial opening. Deeper access requires explicit surgery stages.
/obj/item/organ/external/proc/get_surgical_access()
	if(open == ORGAN_CLOSED && !BP_IS_ROBOTIC(src) && get_traumatic_incision())
		return ORGAN_OPEN_INCISION
	return open

/// Returns eligible internal organs keyed by organ tag, or null for steps without organ selection.
/singleton/surgery_step/proc/get_organ_choices(mob/living/carbon/human/target, target_zone)
	return null

/singleton/surgery_step/proc/has_active_organ_selection_tool(mob/living/user, obj/item/tool)
	if(QDELETED(user) || QDELETED(tool))
		return FALSE
	var/obj/item/active_item = user.get_active_hand()
	if(active_item == tool)
		return TRUE
	var/obj/item/gripper/active_gripper = astype(active_item)
	return active_gripper?.wrapped == tool && tool.loc == active_gripper

/singleton/surgery_step/proc/prepare_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/list/choices = get_organ_choices(target, target_zone)
	if(isnull(choices))
		return TRUE
	if(!length(choices))
		return FALSE
	if(!has_active_organ_selection_tool(user, tool))
		FEEDBACK_FAILURE(user, "Keep the surgery tool in your active hand.")
		return FALSE

	var/obj/item/organ/selected_organ = choices[choices[1]]
	if(user.client && length(choices) > 1)
		var/list/radial_choices = list()
		for(var/organ_tag in choices)
			var/obj/item/organ/organ = choices[organ_tag]
			var/image/radial_button = image(icon = organ.icon, icon_state = organ.icon_state)
			radial_button.name = "[organ_radial_action] \the [organ.name]"
			radial_choices[organ] = radial_button
		selected_organ = show_radial_menu(user, tool, radial_choices, radius = 42, require_near = TRUE, tooltips = TRUE, use_labels = TRUE, check_locs = list(tool))
		if(!has_active_organ_selection_tool(user, tool))
			FEEDBACK_FAILURE(user, "Keep the surgery tool in your active hand.")
			return FALSE
	if(QDELETED(target) || QDELETED(selected_organ))
		return FALSE

	target.op_stage.selected_organs[target_zone] = selected_organ
	return TRUE

/singleton/surgery_step/proc/can_finish(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool, standing_self_surgery_only = FALSE)
	if(QDELETED(user) || QDELETED(target) || QDELETED(tool) || user.a_intent == I_HURT)
		return FALSE
	if(!can_reach_surgery_patient(user, target))
		return FALSE
	if((standing_self_surgery_only && !standing_self_surgery) || !tool_quality(tool) || !is_valid_target(target))
		return FALSE
	var/eligibility = can_use(user, target, target_zone, tool)
	if(!eligibility || eligibility == SURGERY_FAILURE)
		return FALSE
	if(!can_reach_surgery_patient(user, target))
		return FALSE
	var/list/choices = get_organ_choices(target, target_zone)
	if(isnull(choices))
		return TRUE
	var/obj/item/organ/selected_organ = target.op_stage.selected_organs[target_zone]
	return !QDELETED(selected_organ) && choices[selected_organ.organ_tag] == selected_organ

/// Recheck proximity when a surgery or organ selection menu returns control.
/singleton/surgery_step/proc/can_reach_surgery_patient(mob/living/user, mob/living/carbon/patient)
	return !QDELETED(user) && !QDELETED(patient) && (user == patient || user.Adjacent(patient))

/// Keeps the patient within reach and the original active item, including grippers, in use.
/singleton/surgery_step/proc/can_continue_surgery(mob/living/user, mob/living/carbon/patient, obj/item/held_item)
	return can_reach_surgery_patient(user, patient) && user.get_active_hand() == held_item

/singleton/surgery_step/proc/wait_for_surgery(mob/living/user, mob/living/carbon/patient, duration)
	var/obj/item/held_item = user.get_active_hand()
	var/interruption = do_after_detailed(user, duration, patient, DO_SURGERY, INCAPACITATION_DISABLED, extra_checks = CALLBACK(src, PROC_REF(can_continue_surgery), user, patient, held_item))
	if(QDELETED(user))
		return FALSE

	switch(interruption)
		if(FALSE)
			return TRUE
		if(DO_MISSING_TARGET)
			FEEDBACK_FAILURE(user, "Your patient is no longer available for surgery.")
		if(DO_INCAPACITATED)
			FEEDBACK_FAILURE(user, "You became incapacitated and could not continue the surgery.")
		if(DO_USER_CAN_MOVE)
			FEEDBACK_FAILURE(user, "You moved and interrupted the surgery.")
		if(DO_TARGET_CAN_MOVE)
			FEEDBACK_FAILURE(user, "Your patient moved and interrupted the surgery.")
		if(DO_USER_SAME_HAND)
			FEEDBACK_FAILURE(user, "You switched hands and interrupted the surgery.")
		if(DO_USER_SAME_ZONE)
			FEEDBACK_FAILURE(user, "You changed your target zone and interrupted the surgery.")
		if(DO_USER_UNIQUE_ACT)
			FEEDBACK_FAILURE(user, "You started doing something else and interrupted the surgery.")
		if(DO_EXTRA_CHECKS)
			if(!can_reach_surgery_patient(user, patient))
				FEEDBACK_FAILURE(user, "You can no longer reach your patient.")
			else
				FEEDBACK_FAILURE(user, "You changed your active item and interrupted the surgery.")
		else
			FEEDBACK_FAILURE(user, "The surgery was interrupted.")
	return FALSE

/// Does stuff to begin the step, usually just printing messages. Moved germs transfering and bloodying here too
/singleton/surgery_step/proc/begin_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	if(can_infect && affected)
		spread_germs_to_organ(affected, user)
	if(ishuman(user) && prob(60))
		var/mob/living/carbon/human/H = user
		if(blood_level)
			H.bloody_hands(target,0)
		if(blood_level > 1)
			H.bloody_body(target,0)
	if(shock_level && ishuman(target))
		target.shock_stage = max(target.shock_stage, shock_level)
	playsound(target.loc, tool.surgerysound, 50, TRUE)
	return TRUE

/// Does stuff to end the step, which is normally print a message + do whatever this step changes
/singleton/surgery_step/proc/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	return FALSE

/// Stuff that happens when the step fails
/singleton/surgery_step/proc/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	return null

/proc/spread_germs_to_organ(var/obj/item/organ/external/E, var/mob/living/carbon/human/user)
	if(!istype(user) || !istype(E))
		return FALSE

	var/germ_level = user.germ_level
	if(user.gloves)
		germ_level = user.gloves.germ_level

	E.germ_level = max(germ_level,E.germ_level) //as funny as scrubbing microbes out with clean gloves is - no.

/proc/do_surgery(mob/living/carbon/M, mob/living/user, obj/item/tool, var/standing_self_surgery_only = FALSE)
	// Check for the Hippocratic oath.
	if(!istype(M) || user.a_intent == I_HURT)
		return FALSE

	// Check for multi-surgery drifting.
	var/zone = user.zone_sel.selecting

	if(ishuman(M))
		var/mob/living/carbon/human/H = M
		if(length(LAZYACCESS(H.species.limb_mapping, zone)) > 1)
			zone = tgui_input_list(user, "Which bodypart do you wish to operate on?", "Non-standard surgery", H.species.limb_mapping[zone])
			if(!zone)
				return FALSE

	if(zone in M.op_stage.in_progress)
		to_chat(user, SPAN_WARNING("You can't operate on this area while surgery is already in progress."))
		return TRUE

	//Check that one surgeon is not doing multiple surgeries at once
	for(var/surg in M.op_stage.in_progress)
		var/current_surgeon = M.op_stage.in_progress[surg]
		if(user == current_surgeon)
			to_chat(user, SPAN_WARNING("You can only focus on one surgery at a time!"))
			return TRUE

	// What surgeries does our tool/target enable?
	var/list/possible_surgeries
	var/is_surgery_tool = FALSE
	var/list/all_surgeries = GET_SINGLETON_SUBTYPE_MAP(/singleton/surgery_step)
	for(var/decl in all_surgeries)
		var/singleton/surgery_step/S = all_surgeries[decl]
		if(standing_self_surgery_only && !S.standing_self_surgery)
			continue
		if(!S.tool_quality(tool))
			continue
		is_surgery_tool = TRUE
		var/can_use = S.can_use(user, M, zone, tool)
		// SURGERY_FAILURE is negative and must not be treated as permission to operate.
		if(can_use && can_use != SURGERY_FAILURE)
			LAZYADD(possible_surgeries, S)

	// Which surgery, if any, do we actually want to do?
	var/singleton/surgery_step/S
	if(LAZYLEN(possible_surgeries))
		S = possible_surgeries[1]
		if(user.client && length(possible_surgeries) > 1)
			var/list/radial_choices = list()
			for(var/singleton/surgery_step/step as anything in possible_surgeries)
				var/datum/radial_menu_choice/choice = new
				choice.image = image(icon = tool.icon, icon_state = tool.icon_state)
				choice.name = step.name
				choice.info = step.description
				radial_choices[step] = choice
			S = show_radial_menu(user, M, radial_choices, radius = 42, tooltips = TRUE, require_near = TRUE, use_labels = TRUE)
			QDEL_LIST_ASSOC_VAL(radial_choices)
			if(!S)
				return TRUE

	// We didn't find a surgery, or decided not to perform one.
	if(!istype(S))
		if(standing_self_surgery_only)
			return FALSE
		var/can_repair_externally = FALSE
		if(user.a_intent == I_HELP && istype(tool, /obj/item/weldingtool) && ishuman(M))
			var/mob/living/carbon/human/human_target = M
			var/obj/item/organ/external/affected = human_target.get_organ(zone)
			can_repair_externally = affected?.status & ORGAN_ASSISTED
		var/normal_attack_is_harmful = tool.force && !(tool.item_flags & ITEM_FLAG_NO_BLUDGEON) && !can_repair_externally
		if((is_surgery_tool && normal_attack_is_harmful) || (tool.item_flags & ITEM_FLAG_SURGERY)) //Is this supposed to be used for surgery?
			to_chat(user, SPAN_WARNING("You aren't sure what you could do to \the [M] with \the [tool]."))
			return TRUE
		return FALSE //Just do the normal use for the tool instead
	// Otherwise we can make a start on surgery!
	if(!S.can_reach_surgery_patient(user, M))
		FEEDBACK_FAILURE(user, "You must be next to your patient to conduct surgery.")
		return TRUE
	if(istype(M) && !QDELETED(M) && tool)
		// Double-check this in case it changed between initial check and now.
		if(zone in M.op_stage.in_progress)
			to_chat(user, SPAN_WARNING("You can't operate on this area while surgery is already in progress."))
		else if(S.is_valid_target(M))
			var/mob/living/carbon/human/patient = M
			var/obj/item/organ/external/operated_limb = ishuman(patient) ? patient.get_organ(zone) : null
			M.op_stage.in_progress[zone] = user
			if(!S.prepare_step(user, M, zone, tool) || !S.can_finish(user, M, zone, tool, standing_self_surgery_only) || (ishuman(patient) && patient.get_organ(zone) != operated_limb))
				if(!S.can_reach_surgery_patient(user, M))
					FEEDBACK_FAILURE(user, "You can no longer reach your patient.")
				if(!QDELETED(M))
					M.op_stage.selected_organs -= zone
					M.op_stage.in_progress -= zone
				return TRUE
			S.begin_step(user, M, zone, tool)

			// Get the base surgery time before modifiers.
			var/duration = S.get_surgery_time(user, M)

			// Get the base surgery success rate based on tools.
			// This should eventually be reworked to use ToolQualityComponents when we add that.
			var/success_rate = S.tool_quality(tool)
			if(ishuman(user))
				var/mob/living/carbon/human/human_surgeon = user
				success_rate -= round(human_surgeon.shock_stage * 0.5)
				if(human_surgeon.eye_blurry)
					success_rate -= 20
				if(human_surgeon.eye_blind)
					success_rate -= 60

			// Apply any modifier from the surgical surface being used.
			if(!standing_self_surgery_only)
				var/obj/structure/surface = get_surgery_surface(M)
				if(surface)
					success_rate += surface.surgery_odds_modifier

			// Apply self-surgery penalties when the surgeon is also the patient.
			if(user == M && !S.standing_self_surgery)
				success_rate -= SELF_SURGERY_SUCCESS_PENALTY
				duration *= SELF_SURGERY_TIME_MULTIPLIER
				to_chat(user, SPAN_WARNING("Operating on yourself is awkward and difficult, slowing you down and making mistakes more likely!"))

			// Apply pain penalties if the surgeon is in pain.
			var/surgeon_pain = user.get_shock()
			if(surgeon_pain > 0)
				success_rate -= surgeon_pain
				duration *= 1 + (surgeon_pain * SURGERY_PAIN_TIME_MODIFIER)
				to_chat(user, SPAN_WARNING("Your pain makes it hard to focus on the surgery..."))

			// Query the surgeon if they have any components that would like to modify the success chance.
			SEND_SIGNAL(user, COMSIG_GET_SURGERY_SUCCESS_MODIFIERS, M, &success_rate, &duration)

			// Skill modifier checks
			var/list/effective_skill_requirements = S.get_surgery_skill_requirements(user, M, zone, null, tool)
			for (var/skill_comp, required_level in effective_skill_requirements)
				var/skill_level = GET_SKILL_LEVEL(user, skill_comp)
				// Null condition handles NPCs and Antags that won't have the skill setup.
				if (!isnull(skill_level))
					success_rate += (skill_level - required_level) * S.skill_diff_fail_modifier
			// End of skill modifier checks

			var/passed_success_roll = prob(success_rate)
			var/interrupted = passed_success_roll && !S.wait_for_surgery(user, M, duration)
			if(passed_success_roll && !interrupted)
				if((!ishuman(patient) || patient.get_organ(zone) == operated_limb) && S.can_finish(user, M, zone, tool, standing_self_surgery_only))
					S.end_step(user, M, zone, tool)
				else
					FEEDBACK_FAILURE(user, "You can no longer perform that surgical step.")
			else if(!QDELETED(user) && !QDELETED(M) && (tool in user.contents) && user.Adjacent(M))
				S.fail_step(user, M, zone, tool)
			else if(!interrupted)
				FEEDBACK_FAILURE(user, "You must remain close to your patient to conduct surgery.")
			if(!QDELETED(M))
				M.op_stage.selected_organs -= zone
				M.op_stage.in_progress -= zone
				if(ishuman(M))
					var/mob/living/carbon/human/H = M
					H.update_surgery()
		return TRUE
	return TRUE

/datum/surgery_status
	var/eyes = 0
	var/face = 0
	var/head_reattach = 0
	/// Internal organ chosen for each occupied surgery zone.
	var/list/selected_organs = list()
	var/list/in_progress = list()

/datum/surgery_status/Destroy(force)
	in_progress?.Cut()
	selected_organs?.Cut()
	return ..()
