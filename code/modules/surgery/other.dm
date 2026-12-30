//Procedures in this file: Inernal wound patching, Implant removal.
//////////////////////////////////////////////////////////////////
//					INTERNAL WOUND PATCHING						//
//////////////////////////////////////////////////////////////////


/singleton/surgery_step/fix_vein
	shock_level = 40
	surgery_candidate_flags = SURGERY_NEEDS_RETRACTED
	strict_access_requirement = FALSE
	name = "Repair Arterial Bleeding"
	description = "Repair a severed artery to stop internal bleeding."
	priority = 3
	allowed_tools = list(
	/obj/item/surgery/fix_o_vein = 100, \
	TOOL_CABLECOIL = 75
	)
	can_infect = TRUE
	blood_level = 1
	base_surgery_time = 6 SECONDS
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR)
	skill_diff_fail_modifier = SURGERY_DIFFICULTY_HARD

/singleton/surgery_step/fix_vein/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE

	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	if(!affected)
		return

	return affected.open >= ORGAN_OPEN_RETRACTED && (affected.status & ORGAN_ARTERY_CUT)

/singleton/surgery_step/fix_vein/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message("[user] starts patching the damaged vein in [target]'s [affected.name] with \the [tool]." , \
		"You start patching the damaged [affected.artery_name] in [target]'s [affected.name] with \the [tool].")
	target.custom_pain("The pain in your [affected.name] is unbearable!", 100)
	..()

/singleton/surgery_step/fix_vein/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_NOTICE("[user] has patched the damaged [affected.artery_name] in [target]'s [affected.name] with \the [tool]."), \
		SPAN_NOTICE("You have patched the damaged [affected.artery_name] in [target]'s [affected.name] with \the [tool]."))

	affected.status &= ~ORGAN_ARTERY_CUT
	affected.update_damages()
	if(ishuman(user) && prob(40))
		var/mob/living/carbon/human/H = user
		H.bloody_hands(target, 0)

/singleton/surgery_step/fix_vein/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_WARNING("[user]'s hand slips, smearing [tool] in the incision in [target]'s [affected.name]!") , \
		SPAN_WARNING("Your hand slips, smearing [tool] in the incision in [target]'s [affected.name]!"))
	affected.take_damage(5, 0)

/singleton/surgery_step/sterilize
	name = "Sterilize Wound"
	description = "Disinfect contaminated wounds. The selected reagent container must contain sterilizine or ethanol."
	allowed_tools = list(
		/obj/item/reagent_containers/spray = 100,
		/obj/item/reagent_containers/dropper = 100,
		/obj/item/reagent_containers/glass/bottle = 90,
		/obj/item/reagent_containers/food/drinks/flask = 90,
		/obj/item/reagent_containers/glass/beaker = 75,
		/obj/item/reagent_containers/glass/bucket = 50
	)
	base_surgery_time = 5.5 SECONDS
	skill_requirements = alist(MEDICINE_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR)

/singleton/surgery_step/sterilize/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	return affected && !BP_IS_ROBOTIC(affected) && !affected.is_disinfected() && get_antiseptic(tool)

/singleton/surgery_step/sterilize/proc/get_antiseptic(obj/item/reagent_containers/container)
	if(!istype(container) || (!istype(container, /obj/item/reagent_containers/dropper) && !container.is_open_container() && !container.is_pour_container()))
		return null
	if(container.reagents?.has_reagent(/singleton/reagent/sterilizine, 1))
		return /singleton/reagent/sterilizine
	if(container.reagents?.has_reagent(/singleton/reagent/alcohol/ethanol, 1))
		return /singleton/reagent/alcohol/ethanol
	return null

/singleton/surgery_step/sterilize/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_NOTICE("[user] starts cleaning the wounds on [target]'s [affected.name]."), \
		SPAN_NOTICE("You start cleaning the wounds on [target]'s [affected.name]."))
	..()

/singleton/surgery_step/sterilize/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/antiseptic = get_antiseptic(tool)
	if(!antiseptic || !tool.reagents.remove_reagent(antiseptic, 1))
		return
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	affected.disinfect()
	user.visible_message(SPAN_NOTICE("[user] sterilizes the wounds on [target]'s [affected.name]."), \
		SPAN_NOTICE("You sterilize the wounds on [target]'s [affected.name]."))

/singleton/surgery_step/sterilize/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/antiseptic = get_antiseptic(tool)
	if(antiseptic && tool.reagents.remove_reagent(antiseptic, 1))
		FEEDBACK_FAILURE(user, "Your hand slips and you spill the antiseptic.")

ABSTRACT_TYPE(/singleton/surgery_step/necrotic)
	surgery_candidate_flags = SURGERY_NEEDS_ENCASEMENT
	blood_level = 1
	shock_level = 30
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_PROFESSIONAL)
	skill_diff_fail_modifier = SURGERY_DIFFICULTY_EXTREME

/singleton/surgery_step/necrotic/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	return target_zone != BP_MOUTH && ..()

/singleton/surgery_step/necrotic/get_organ_choices(mob/living/carbon/human/target, target_zone)
	. = list()
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	if(!affected || BP_IS_ROBOTIC(affected) || affected.is_stump())
		return
	if(can_treat_organ(affected))
		.[affected.organ_tag] = affected
	for(var/obj/item/organ/internal/organ in affected.internal_organs)
		if(organ.parent_organ == target_zone && can_treat_organ(organ))
			.[organ.organ_tag] = organ

/singleton/surgery_step/necrotic/proc/can_treat_organ(obj/item/organ/organ)
	return !QDELETED(organ) && !BP_IS_ROBOTIC(organ) && (organ.status & ORGAN_DEAD) && !(organ.status & ORGAN_CUT_AWAY)

/singleton/surgery_step/necrotic/debride
	organ_radial_action = "Debride"
	name = "Remove Necrotic Tissue"
	description = "Remove dead tissue to prepare the affected body part for regeneration."
	allowed_tools = list(
		TOOL_SCALPEL = 90,
		TOOL_KNIFE = 75,
		/obj/item/material/shard = 50
	)
	base_surgery_time = 16 SECONDS

/singleton/surgery_step/necrotic/debride/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/organ = target.op_stage.selected_organs[target_zone]
	user.visible_message(SPAN_NOTICE("[user] starts removing necrotic tissue from [target]'s [organ.name]."), \
		SPAN_NOTICE("You start removing necrotic tissue from [target]'s [organ.name]."))
	..()

/singleton/surgery_step/necrotic/debride/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/organ = target.op_stage.selected_organs[target_zone]
	organ.germ_level = min(INFECTION_LEVEL_ONE, organ.germ_level * 0.4)
	var/obj/item/organ/external/limb = astype(organ)
	limb?.disinfect()
	user.visible_message(SPAN_NOTICE("[user] removes necrotic tissue from [target]'s [organ.name]."), \
		SPAN_NOTICE("You remove necrotic tissue from [target]'s [organ.name]."))

/singleton/surgery_step/necrotic/debride/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	FEEDBACK_FAILURE(user, "Your hand slips and cuts healthy tissue.")
	target.apply_damage(10, DAMAGE_BRUTE, target_zone, damage_flags = DAMAGE_FLAG_EDGE | DAMAGE_FLAG_SHARP)

/singleton/surgery_step/necrotic/regenerate
	organ_radial_action = "Regenerate"
	name = "Regenerate Tissue"
	description = "Regenerate necrotic tissue by applying peridaxon directly. The container must hold at least 5 units of peridaxon, and the applied dose must contain more than 1 unit. Larger doses heal more damage."
	allowed_tools = list(
		/obj/item/reagent_containers/spray = 100,
		/obj/item/reagent_containers/dropper = 100,
		/obj/item/reagent_containers/glass/bottle = 90,
		/obj/item/reagent_containers/glass/beaker = 75,
		/obj/item/reagent_containers/glass/bucket = 50
	)
	base_surgery_time = 9.5 SECONDS

/singleton/surgery_step/necrotic/regenerate/can_treat_organ(obj/item/organ/organ)
	return ..() && (istype(organ, /obj/item/organ/external) || organ.can_recover())

/singleton/surgery_step/necrotic/regenerate/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/reagent_containers/container = astype(tool)
	return container && (istype(container, /obj/item/reagent_containers/dropper) || container.is_open_container() || container.is_pour_container()) \
		&& container.reagents?.has_reagent(/singleton/reagent/peridaxon, 5) && ..()

/singleton/surgery_step/necrotic/regenerate/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/organ = target.op_stage.selected_organs[target_zone]
	user.visible_message(SPAN_NOTICE("[user] starts applying peridaxon to [target]'s [organ.name]."), \
		SPAN_NOTICE("You start applying peridaxon to [target]'s [organ.name]."))
	..()

/singleton/surgery_step/necrotic/regenerate/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/reagent_containers/tool)
	var/datum/reagents/dose = new(tool.amount_per_transfer_from_this)
	tool.reagents.trans_to_holder(dose, tool.amount_per_transfer_from_this)
	var/peridaxon_amount = REAGENT_VOLUME(dose, /singleton/reagent/peridaxon)
	// The peridaxon acts on the selected tissue. The rest of the dose enters the bloodstream.
	if(peridaxon_amount)
		dose.del_reagent(/singleton/reagent/peridaxon)
	if(dose.total_volume)
		dose.trans_to_mob(target, dose.total_volume, CHEM_BLOOD)
	qdel(dose)
	if(peridaxon_amount <= 1)
		FEEDBACK_FAILURE(user, "The dose contained too little peridaxon to regenerate the tissue.")
		return
	var/obj/item/organ/organ = target.op_stage.selected_organs[target_zone]
	organ.status &= ~ORGAN_DEAD
	organ.heal_damage(organ.max_damage * 0.75 * (peridaxon_amount / 5))
	target.update_body()
	target.updatehealth()
	target.UpdateDamageIcon()
	user.visible_message(SPAN_NOTICE("[user] finishes treating [target]'s [organ.name] with peridaxon."), \
		SPAN_NOTICE("You finish treating [target]'s [organ.name] with peridaxon."))

/singleton/surgery_step/necrotic/regenerate/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/reagent_containers/tool)
	if(!tool.reagents)
		return
	tool.reagents.trans_to_mob(target, tool.amount_per_transfer_from_this, CHEM_BLOOD)
	FEEDBACK_FAILURE(user, "Your hand slips and you apply the solution to the wrong place.")

/singleton/surgery_step/fix_tendon
	shock_level = 40
	surgery_candidate_flags = SURGERY_NEEDS_RETRACTED
	name = "Repair Tendons"
	description = "Repair severed tendons in the affected body part."
	priority = 2
	allowed_tools = list(
		/obj/item/surgery/fix_o_vein = 100, \
		TOOL_CABLECOIL = 75
	)
	can_infect = TRUE
	blood_level = 1
	base_surgery_time = 7 SECONDS
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)
	skill_diff_fail_modifier = SURGERY_DIFFICULTY_MEDIUM

/singleton/surgery_step/fix_tendon/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE

	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	return affected && (affected.tendon_status() & TENDON_CUT) && affected.open >= ORGAN_OPEN_RETRACTED

/singleton/surgery_step/fix_tendon/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message("[user] starts reattaching the damaged [affected.tendon_name] in [target]'s [affected.name] with \the [tool]." , \
		"You start reattaching the damaged [affected.tendon_name] in [target]'s [affected.name] with \the [tool].")
	target.custom_pain("The pain in your [affected.name] is unbearable!", 100)
	..()

/singleton/surgery_step/fix_tendon/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_NOTICE("[user] has reattached the [affected.tendon_name] in [target]'s [affected.name] with \the [tool]."), \
		SPAN_NOTICE("You have reattached the [affected.tendon_name] in [target]'s [affected.name] with \the [tool]."))
	affected.tendon.rejuvenate()
	affected.update_damages()

/singleton/surgery_step/fix_tendon/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_WARNING("[user]'s hand slips, smearing [tool] in the incision in [target]'s [affected.name]!") , \
		SPAN_WARNING("Your hand slips, smearing [tool] in the incision in [target]'s [affected.name]!"))
	target.apply_damage(15, DAMAGE_PAIN)

/singleton/surgery_step/hardsuit
	name = "Remove Hardsuit"
	description = "Cut through the hardsuit's support systems to release it from the patient."
	allowed_tools = list(
		TOOL_WELDER = 80,
		TOOL_SAW = 60,
		/obj/item/gun/energy/plasmacutter = 100
	)
	can_infect = FALSE
	blood_level = 0
	base_surgery_time = 16 SECONDS
	skill_requirements = alist(ROBOTICS_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)
	skill_diff_fail_modifier = SURGERY_DIFFICULTY_TRIVIAL

/singleton/surgery_step/hardsuit/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE

	if(!istype(target))
		return FALSE
	if(tool.tool_behaviour == TOOL_WELDER)
		var/obj/item/weldingtool/welder = tool
		if(!welder.isOn() || !welder.use(1,user))
			return FALSE
	return (target_zone == BP_CHEST) && istype(target.back, /obj/item/rig) && !(target.back.canremove)

/singleton/surgery_step/hardsuit/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	user.visible_message("[user] starts cutting through the support systems of [target]'s [target.back] with \the [tool]." , \
		"You start cutting through the support systems of [target]'s [target.back] with \the [tool].")
	..()

/singleton/surgery_step/hardsuit/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/rig/rig = target.back
	if(!istype(rig))
		return
	rig.reset()
	user.visible_message(SPAN_NOTICE("[user] has cut through the support systems of [target]'s [rig] with \the [tool]."), \
		SPAN_NOTICE("You have cut through the support systems of [target]'s [rig] with \the [tool]."))

/singleton/surgery_step/amputate
	name = "Amputate Limb"
	description = "Sever a limb from a patient's body."
	allowed_tools = list(
	TOOL_SAW = 100,
	/obj/item/melee/energy = 100,
	/obj/item/melee/chainsword = 100,
	/obj/item/material/hatchet = 55
	)
	base_surgery_time = 14 SECONDS
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR)

/singleton/surgery_step/amputate/get_surgery_skill_requirements(mob/living/user, mob/living/carbon/human/target, target_zone, preferred_skill_component, obj/item/tool)
	return get_organ_surgery_skill_requirements(user, target.get_organ(target_zone), SKILL_LEVEL_FAMILIAR, preferred_skill_component)

/singleton/surgery_step/amputate/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE

	if(target_zone == BP_EYES)	//there are specific steps for eye surgery
		return FALSE
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	if(affected == null)
		return FALSE

	if(istype(tool, /obj/item/melee/energy))
		var/obj/item/melee/energy/E = tool
		if(!E.active)
			to_chat(user, SPAN_WARNING("The energy blade is not turned on!"))
			return FALSE

	if(istype(tool, /obj/item/melee/chainsword))
		var/obj/item/melee/chainsword/E = tool
		if(!E.active)
			to_chat(user, SPAN_WARNING("The blades aren't spinning, you can't cut anything!"))
			return FALSE

	return (affected.limb_flags & ORGAN_CAN_AMPUTATE) != 0

/singleton/surgery_step/amputate/prepare_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..() || !can_use(user, target, target_zone, tool))
		return FALSE
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	return tgui_alert(user, "You are about to amputate [target]'s [affected.name]! Are you sure you want to do that?", "Amputation confirmation", list("Yes", "No")) == "Yes"

/singleton/surgery_step/amputate/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_DANGER("[user] is beginning to amputate [target]'s [affected.name] with \the [tool].") , \
		SPAN_DANGER("You begin to cut through [target]'s [affected.amputation_point] with \the [tool]."))
	target.custom_pain("Your [affected.amputation_point] is being ripped apart!", 75, affecting = affected)
	..()

/singleton/surgery_step/amputate/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_DANGER("[user] amputates [target]'s [affected.name] at the [affected.amputation_point] with \the [tool]."), \
		SPAN_DANGER("You amputate [target]'s [affected.name] with \the [tool]."))

	var/clean = TRUE
	if(istype(tool, /obj/item/melee/chainsword))//Chainswords rip and tear, so the limb removal is not clean
		clean = FALSE

	var/obj/item/organ/external/parent = affected.parent//Cache the parent organ of the limb before we sever it
	affected.droplimb(clean,DROPLIMB_EDGE)

	if(istype(tool, /obj/item/melee/energy))//Code for energy weapons cauterising the cut
		affected = parent
		affected.open = ORGAN_CLOSED//Close open wounds
		for(var/datum/wound/lost_limb/W in affected.wounds)
			W.disinfected = TRUE//Cleanse the wound of any germs
			W.autoheal_cutoff = INFINITY//Allow the wound to auto-heal, regardless of damage
			W.max_bleeding_stage = 0//Stop bleeding

/singleton/surgery_step/amputate/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_WARNING("[user]'s hand slips, sawing through the bone in [target]'s [affected.name] with \the [tool]!"), \
		SPAN_WARNING("Your hand slips, sawwing through the bone in [target]'s [affected.name] with \the [tool]!"))
	target.apply_damage(30, DAMAGE_BRUTE, target_zone, 0, tool, damage_flags = tool.damage_flags())
	affected.fracture()
