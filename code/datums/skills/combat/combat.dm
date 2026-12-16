/*
	All of the combat skills in this file are meant to be presented to the players as a "Bonus" to certain aspects of combat. However,
	factually they are actually a penalty to combat skills for anyone not in Security. This lets us have better balancing levers against antags,
	giving non-security leeway in being allowed to fight antags since they will be mechanically far weaker than actual security. Players can then be encouraged,
	rather than discouraged from picking a rifle up off the floor to fight mercs, since they get hit with a huge accuracy penalty when using it for not being security.

	Players are much happier anyways if you tell them something provides a bonus if they invest in it, even if the baseline before the bonus was less than what they had before.
	A lot like the "Rested Experience Effect" in video game design.

	As a general rule of thumb, having rank 3 in a combat skill is equivalent to "Vanilla" stats. No penalties, no bonuses.
	Rank 1 and 2 give penalties to combat characteristics. Rank 4; which isn't accessible to crew and will come in a later PR via implants/modifiers,
	instead provides a bonus to combat characteristics. All 3 combat skills and their relevant checks are also influenced by the Morale component,
	which provides up to an equivalent +/- 0.5 ranks in combat skills depending on how much positive or negative morale has been accumulated.
																																				*/
/singleton/skill/unarmed_combat
	name = "Unarmed Combat"
	description = "\[PHYSICAL SKILL\] Unarmed combat represents your training in hand-to-hand combat, or without a weapon. It also influences your ability to resist actions like disarms or martial arts. " \
		+ "Higher ranks in Unarmed Combat provide bonuses when attacking with your fists, as well as bonuses to defending against others unarmed attacks and disarms."
	maximum_level = SKILL_LEVEL_TRAINED
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have rarely, if ever, fought someone in your life.<br>" \
			+ " - You are 4% more likely to miss when attempting to punch anywhere not the torso.<br>" \
			+ " - You are 4% less likely to block unarmed attacks that you are aware of.<br>" \
			+ " - Enemies are 4% more likely to block your unarmed attacks.",
		SKILL_LEVEL_FAMILIAR = "You have some experience throwing punches. You are no stranger to a close-quarters fight, though anyone with real training is likely to overwhelm you.<br>" \
			+ " - You are 2% more likely to miss when attempting to punch anywhere not the torso.<br>" \
			+ " - You are 2% less likely to block unarmed attacks that you are aware of.<br>" \
			+ " - Enemies are 2% more likely to block your unarmed attacks.",
		SKILL_LEVEL_TRAINED = "You have been trained, whether by being in the military, taking close-quarters-combat classes or simply through experience, to both keep calm in a close-quarters fight and also fight well.<br>" \
			+ " - You suffer no maluses to your close-quarters combat. <br>" \
			+ " - You have no bonuses to unarmed fighting either."
	)
	category = /singleton/skill_category/combat
	subcategory = SKILL_SUBCATEGORY_MELEE
	required = TRUE
	skill_flags = SKILL_FLAG_PHYSICAL // Unarmed combat experience is based on your form and physical capability in close quarters
	component_type = UNARMED_COMBAT_SKILL_COMPONENT

/// Currently just a simple percent modifier to melee weapon damage. -20% at rank 1, -10% at rank 2, 0% at rank 3, +10% at rank 4.
/singleton/skill/armed_combat
	name = "Armed Combat"
	description = "\[PHYSICAL SKILL\] Armed Combat influences your effectiveness when fighting with any melee weapon. Having low ranks in this skill slightly decreases damage dealt with melee weapons, while higher ranks can slightly increase it."
	maximum_level = SKILL_LEVEL_TRAINED
	category = /singleton/skill_category/combat
	subcategory = SKILL_SUBCATEGORY_MELEE
	skill_flags = SKILL_FLAG_PHYSICAL // Armed combat experience also based on form and physical capability
	component_type = ARMED_COMBAT_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have no training or experience with armed combat.<br>" \
			+ " - Your melee attacks deal 20% less damage.",
		SKILL_LEVEL_FAMILIAR = "You some experience with armed fighting.<br>" \
			+ " - Your melee attacks deal 10% less damage.",
		SKILL_LEVEL_TRAINED = "You have both training and actual experience with armed combat, equivalent to several years of armed martial arts instruction.<br>" \
			+ " - Your melee attacks have no damage modifier from this skill." \
	)

/singleton/skill/firearms
	name = "Firearms"
	description = "\[PHYSICAL SKILL\] Firearms represents your training in using all forms of ranged weapons. Having a high rank in in this skill provides bonuses to accuracy when shooting."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	category = /singleton/skill_category/combat
	subcategory = SKILL_SUBCATEGORY_RANGED
	required = TRUE
	skill_flags = SKILL_FLAG_PHYSICAL // Steadiness and accuracy are mostly about your physical form handling a gun
	component_type = FIREARMS_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little-to-no knowledge of how firearms work at all, getting unsteadied and inaccurate quickly.<br>" \
			+ " - Firearms you shoot have a 30-degree spread-angle increase when unsteadied, making them less accurate. Non-energy firearms have an extra 15-degrees when unsteadied.<br>" \
			+ " - Firearms you shoot count as <b>1 tile further</b> from the target when unsteadied.<br>" \
			+ " - You staying still for 1 second after entering a tile with a gun in your active hand stabilizes it for two penalty-free shots.<br>" \
			+ " - You can fire <b>three normal shots</b> before becoming unsteadied for <b>4.5 seconds</b>, where non-stabilized shots all have penalties.<br>" \
			+ " - You have a <b>30% chance</b> of fumbling to find and switch the safety, toggle firing mode, or use a scope (<b>which can also hurt your eye</b>).<br>" \
			+ " - You're warmed up for <b>10 minutes</b> after firing 18 shots, gaining a 55% chance of firing penalty-free and +3 morale points. This can stack a second time for no fumbling, a 65% chance, double the duration, and <b>+4</b> morale points.<br>",
		SKILL_LEVEL_FAMILIAR = "You have fired a gun once or twice in your life, but are by no means fully trained. At least you know how to not shoot yourself in the foot or get scope-eye.<br>" \
			+ " - Firearms you shoot have a 30-degree spread-angle increase when unsteadied, making them less accurate. Non-energy firearms have an extra 15-degrees when unsteadied.<br>" \
			+ " - Firearms you shoot count as <b>0.5 tiles further</b> from the target when unsteadied.<br>" \
			+ " - You staying still for 1 second after entering a tile with a gun in your active hand stabilizes it for two penalty-free shots.<br>" \
			+ " - You can fire <b>five normal shots</b> before becoming unsteadied for <b>2.5 seconds</b>, where non-stabilized shots all have penalties.<br>" \
			+ " - You have a <b>15% chance</b> of fumbling to find and switch the safety, toggle firing mode, or use a scope.<br>" \
			+ " - You're warmed up for <b>15 minutes</b> after firing 18 shots, gaining a <b>55% chance</b> of firing penalty-free and +3 morale points. This can stack a second time for no fumbling, a <b>65% chance</b>, double the duration, and <b>+5</b> morale points.<br>",
		SKILL_LEVEL_TRAINED = "You have both training and actual experience with firearms. Equivalent to a few years of experience in roles such as military, police, or armed security.<br>" \
			+ " - You suffer no skill penalties to firearms use and cannot get unsteadied.<br>" \
			+ " - You're warmed up for <b>20 minutes</b> after firing 18 shots, gaining +3 morale points. This can stack a second time for double the duration and <b>+6</b> morale points.",
		SKILL_LEVEL_PROFESSIONAL = "You have many years of experience with firearms, potentially even in actual combat. Retired special forces, police marksmen, and hardened mercenaries fall under this category.<br>" \
			+ " - Firearms you shoot count as <b>0.5 tiles closer</b> to the target.<br>" \
			+ " - You staying still for 1 second after entering a tile with a gun in your active hand stabilizes it for two shots with <i>boosted accuracy</i>, equivalent to being <b>1 tile closer</b> and having a <b>30-degree</b> spread angle <i>decrease</i>.<br>" \
			+ " - You're warmed up for <b>25 minutes</b> after firing 18 shots, gaining a <b>55% chance</b> of firing with <i>boosted accuracy</i> and +3 morale points. This can stack a second time for a <b>65% chance</b>, double the duration, and <b>+7</b> morale points."
	)

/singleton/skill/leadership
	name = "Leadership"
	description = "\[MENTAL SKILL\] Leadership represents a characters skill with inspiring others. Having ranks in this skill grants access to the \"Deliver Speech\" action. Which can be used to give a morale modifier either in an area, or to a single person. " \
		+ "Additional ranks increase the morale modifier provided."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	category = /singleton/skill_category/combat
	subcategory = SKILL_SUBCATEGORY_SUPPORT
	component_type = LEADERSHIP_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have no skill with motivational speeches.",
		SKILL_LEVEL_FAMILIAR = "You gain the \"Deliver Speech\" ability, which provides a bonus of +3.333 morale points to recipients that lasts for 15 minutes.",
		SKILL_LEVEL_TRAINED = "You gain the \"Deliver Speech\" ability, which provides a bonus of +6.666 morale points to recipients that lasts for 15 minutes.",
		SKILL_LEVEL_PROFESSIONAL = "You gain the \"Deliver Speech\" ability, which provides a bonus of +10 morale points to recipients that lasts for 15 minutes."
	)
	skill_cost_map = alist(
		SKILL_LEVEL_UNFAMILIAR = 0,
		SKILL_LEVEL_FAMILIAR = 1,
		SKILL_LEVEL_TRAINED = 2,
		SKILL_LEVEL_PROFESSIONAL = 4
	)

/singleton/skill/tenacity
	name = "Tenacity"
	/// Alternate displayed name when configuring an IPC character.
	var/ipc_name = "Fault-Tolerant Architecture"
	description = "\[PHYSICAL SKILL\] Tenacity represents a character's \"Will to Live\". It affects a character's ability to cling to life when in critical condition, effectively allowing them to live for a little bit longer before medics can reach them. " \
		+ "It does not affect a character's overall toughness and difficulty to take down in a fight, only how much time they have to be saved when they do go down.<br>" \
		+ "This skill does nothing for organic characters that do not have a heart."
	/// Alternate general description displayed when configuring an IPC character.
	var/ipc_description = "\[PHYSICAL SKILL\] Fault-Tolerant Architecture represents a synthetic's fault-tolerance and redundancy protocols. It affects a chassis's ability to resist cascading internal failures when critically damaged, effectively allowing it to remain recoverable for a little bit longer before machinists can reach it. " \
		+ "It does not affect a character's external armor or difficulty to take down in a fight, only how resilient their internal components are to cascading failure."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	category = /singleton/skill_category/combat
	subcategory = SKILL_SUBCATEGORY_SUPPORT
	skill_flags = SKILL_FLAG_PHYSICAL // Described as "will to live", but really is physical endurance
	component_type = TENACITY_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have no modifiers from Tenacity.",
		SKILL_LEVEL_FAMILIAR = "You take slightly longer to die while in critical condition.<br>" \
			+ " - Your 'minimum heart efficiency' when in asystole is increased by 10%.<br>" \
			+ " - Your blood volume is counted as being +1.25% higher for the purpose of dying thresholds.<br>" \
			+ " - Your heart is 5% more effective at pumping blood.<br>" \
			+ " - You bleed out 7.5% slower from (non-arterial) wounds.<br>" \
			+ " - You bleed out 3.75% slower from severed arteries.",
		SKILL_LEVEL_TRAINED = "You take a little bit longer to die while in critical condition. <br>" \
			+ " - Your 'minimum heart efficiency' when in asystole is increased by 20%.<br>" \
			+ " - Your blood volume is counted as being +2.5% higher for the purpose of dying thresholds.<br>" \
			+ " - Your heart is 10% more effective at pumping blood.<br>" \
			+ " - You bleed out 15% slower from (non-arterial) wounds.<br>" \
			+ " - You bleed out 7.5% slower from severed arteries.",
		SKILL_LEVEL_PROFESSIONAL = "You take longer to die while in critical condition.<br>"\
			+ " - Your 'minimum heart efficiency' when in asystole is increased by 30%.<br>" \
			+ " - Your blood volume is counted as being +3.75% higher for the purpose of dying thresholds.<br>" \
			+ " - Your heart is 15% more effective at pumping blood.<br>" \
			+ " - You bleed out 22.5% slower from (non-arterial) wounds.<br>" \
			+ " - You bleed out 11.25% slower from severed arteries.",
	)
	/// Alternate skill level descriptions displayed when configuring an IPC character.
	var/alist/ipc_skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have no modifiers from Fault-Tolerant Architecture.",
		SKILL_LEVEL_FAMILIAR = "Your internal components are slightly more resistant to cascading failure.<br>" \
			+ " - The cooldown between low-integrity organ failure events is increased by 10 seconds.<br>" \
			+ " - Your positronic brain's automatic neural pathway patching cooldown is reduced by 3 seconds.<br>" \
			+ " - Your internal organs have +10% maximum wiring and electronics integrity.",
		SKILL_LEVEL_TRAINED = "Your internal components are a little bit more resistant to cascading failure.<br>" \
			+ " - The cooldown between low-integrity organ failure events is increased by 20 seconds.<br>" \
			+ " - Your positronic brain's automatic neural pathway patching cooldown is reduced by 6 seconds.<br>" \
			+ " - Your internal organs have +20% maximum wiring and electronics integrity.",
		SKILL_LEVEL_PROFESSIONAL = "Your internal components are more resistant to cascading failure.<br>" \
			+ " - The cooldown between low-integrity organ failure events is increased by 30 seconds.<br>" \
			+ " - Your positronic brain's automatic neural pathway patching cooldown is reduced by 9 seconds.<br>" \
			+ " - Your internal organs have +30% maximum wiring and electronics integrity.",
	)
	skill_cost_map = alist(
		SKILL_LEVEL_UNFAMILIAR = 0,
		SKILL_LEVEL_FAMILIAR = 1,
		SKILL_LEVEL_TRAINED = 2,
		SKILL_LEVEL_PROFESSIONAL = 4
	)
	/// Bonus to an IPC's internal organ integrity event cooldown per rank above Unfamiliar.
	var/ipc_bonus_integrity_cooldown_per_rank = 10 SECONDS
	/// Reduction to an IPC's positronic brain self-patching cooldown per rank above Unfamiliar.
	var/ipc_bonus_patching_cooldown_per_rank = 3 SECONDS
	/// Multiplier bonus to an IPC's internal organ wiring and electronics health pools per rank above Unfamiliar.
	var/ipc_bonus_internals_health_per_rank = 0.1

/singleton/skill/tenacity/get_name(datum/preferences/pref, datum/species/species_override)
	var/datum/species/species = species_override || GLOB.all_species[pref?.species]
	if(species && (species.flags & IS_MECHANICAL))
		return ipc_name
	return ..()

/singleton/skill/tenacity/get_description(datum/preferences/pref, datum/species/species_override)
	var/datum/species/species = species_override || GLOB.all_species[pref?.species]
	if(species && (species.flags & IS_MECHANICAL))
		return ipc_description
	return ..()

/singleton/skill/tenacity/get_skill_level_descriptions(datum/preferences/pref, datum/species/species_override)
	var/datum/species/species = species_override || GLOB.all_species[pref?.species]
	if(species && (species.flags & IS_MECHANICAL))
		return ipc_skill_level_descriptions
	return ..()

/singleton/skill/tenacity/on_spawn(mob/owner, skill_level)
	if(!isipc(owner))
		return ..()

	var/mob/living/carbon/human/character = owner
	if(!istype(character))
		return

	var/offset_skill = max(skill_level - 1, 0)
	for(var/obj/item/organ/internal/machine/organ in character.internal_organs)
		organ.integrity_event_cooldown = initial(organ.integrity_event_cooldown) + (ipc_bonus_integrity_cooldown_per_rank * offset_skill)
		if(organ.wiring)
			organ.wiring.replace_health(round(initial(organ.wiring.max_wires) * (1 + (ipc_bonus_internals_health_per_rank * offset_skill)), 1))
		if(organ.electronics)
			organ.electronics.replace_health(round(initial(organ.electronics.max_integrity) * (1 + (ipc_bonus_internals_health_per_rank * offset_skill)), 1))

	var/obj/item/organ/internal/machine/posibrain/posibrain = character.internal_organs_by_name[BP_BRAIN]
	if(istype(posibrain))
		posibrain.patching_cooldown = initial(posibrain.patching_cooldown) - (ipc_bonus_patching_cooldown_per_rank * offset_skill)

