/**
 * Component used for the Tenacity skill. Ranks placed in this skill affect how long a character can survive in critical condition before permanently dying.
 * It does not make them any tougher to actual combat damage.
 **/
/datum/component/skill/tenacity
	/**
	 * Bonus to a character's "minimum heart efficiency" per rank in this skill, which determines the floor of how effective a character's blood volume transfers oxygen when the heart isn't beating correctly.
	 * This only has an affect on a character that is both in crit, and not receiving CPR.
	 **/
	var/bonus_min_efficiency_per_rank = 0.1

	/**
	 * A character's "effective blood volume" per crit threshold calculation is increased by this amount per rank in the skill.
	 * It's a rather small amount since Brainmed's balancing is really delicate.
	 **/
	var/bonus_effective_bv_per_rank = 1.25

	/**
	 * Bonus to a character's "heart efficiency" per rank in this skill, which is used to calculate a character's effective blood volume.
	 * This factors into the percentage thresholds of blood loss at which a character's rate of dying changes.
	 * Also a very small amount, since Brainmed balancing is quite delicate.
	 **/
	var/bonus_pulse_mod_per_rank = 0.05

	/// How much of a modifier to a character's bleed resistance is provided by this component.
	var/bonus_bleed_resist_per_rank = 0.075

	/// How much of a modifier to a character's Arterial bleed resistance is provided by this component.
	var/bonus_arterial_resist_per_rank = 0.0375

	/// When TRUE, inverts all Tenacity modifiers into penalties.
	var/inverted = FALSE
	/// Portion of skill_level added or removed by quirks, excluded from the non-quirk baseline.
	var/quirk_skill_modifier = 0
	/// Scalar source signature catches live/admin skill edits without allocating a list on circulation reads.
	var/last_circulation_baseline = -INFINITY
	var/last_circulation_effective = -INFINITY
	var/last_circulation_pulse_bonus
	var/last_circulation_volume_bonus
	var/last_circulation_minimum_bonus

/datum/component/skill/tenacity/Initialize()
	. = ..()
	if (!parent)
		return

	RegisterSignal(parent, COMSIG_HEART_PUMP_EVENT, PROC_REF(stabilize_circulation))
	RegisterSignal(parent, COMSIG_QUIRK_CIRCULATION_EVENT, PROC_REF(modify_quirk_circulation))
	RegisterSignal(parent, COMSIG_HEART_BLEED_EVENT, PROC_REF(reduce_bloodloss))

/datum/component/skill/tenacity/Destroy()
	if (!parent)
		return ..()

	var/mob/living/carbon/human/human = parent
	if(istype(human))
		human.remove_quirk_circulation_source(src)
	UnregisterSignal(parent, COMSIG_HEART_PUMP_EVENT)
	UnregisterSignal(parent, COMSIG_QUIRK_CIRCULATION_EVENT)
	UnregisterSignal(parent, COMSIG_HEART_BLEED_EVENT)
	return ..()

/datum/component/skill/tenacity/proc/stabilize_circulation(owner, obj/item/organ/internal/heart/heart, blood_volume, recent_pump, pulse_mod, min_efficiency)
	SIGNAL_HANDLER
	// Ordinary skill investment stays outside the quirk penalty budget.
	var/offset_skill = skill_level - quirk_skill_modifier - SKILL_LEVEL_UNFAMILIAR
	var/effective_offset = (skill_level - SKILL_LEVEL_UNFAMILIAR) * (inverted ? -1 : 1)
	if(last_circulation_baseline != offset_skill || last_circulation_effective != effective_offset || last_circulation_pulse_bonus != bonus_pulse_mod_per_rank || last_circulation_volume_bonus != bonus_effective_bv_per_rank || last_circulation_minimum_bonus != bonus_min_efficiency_per_rank)
		last_circulation_baseline = offset_skill
		last_circulation_effective = effective_offset
		last_circulation_pulse_bonus = bonus_pulse_mod_per_rank
		last_circulation_volume_bonus = bonus_effective_bv_per_rank
		last_circulation_minimum_bonus = bonus_min_efficiency_per_rank
		var/mob/living/carbon/human/human = parent
		if(istype(human))
			if(effective_offset != offset_skill)
				human.add_quirk_circulation_source(src)
				human.invalidate_quirk_circulation_cache()
			else
				human.remove_quirk_circulation_source(src)
	*min_efficiency *= 1 + (bonus_min_efficiency_per_rank * offset_skill)
	*blood_volume += bonus_effective_bv_per_rank * offset_skill
	*pulse_mod *= 1 + (bonus_pulse_mod_per_rank * offset_skill)

/datum/component/skill/tenacity/proc/modify_quirk_circulation(owner, obj/item/organ/internal/heart/heart, list/modifiers)
	SIGNAL_HANDLER
	var/baseline_offset = skill_level - quirk_skill_modifier - SKILL_LEVEL_UNFAMILIAR
	var/quirk_offset = (skill_level - SKILL_LEVEL_UNFAMILIAR) * (inverted ? -1 : 1)
	modifiers[QUIRK_BLOOD_VOLUME_OFFSET] += bonus_effective_bv_per_rank * (quirk_offset - baseline_offset)
	modifiers[QUIRK_PUMP_MULTIPLIER] *= (1 + bonus_pulse_mod_per_rank * quirk_offset) / (1 + bonus_pulse_mod_per_rank * baseline_offset)
	modifiers[QUIRK_MIN_EFFICIENCY_MULTIPLIER] *= (1 + bonus_min_efficiency_per_rank * quirk_offset) / (1 + bonus_min_efficiency_per_rank * baseline_offset)

/datum/component/skill/tenacity/proc/reduce_bloodloss(owner, blood_volume, cut_bloodloss_modifier, arterial_bloodloss_modifier)
	SIGNAL_HANDLER
	// Bonus per this skill starts at rank 2 rather than 1, they simply won't have this component at rank 1.
	var/offset_skill = (skill_level - 1) * (inverted ? -1 : 1)

	*cut_bloodloss_modifier = *cut_bloodloss_modifier * (1 - (offset_skill * bonus_bleed_resist_per_rank))
	*arterial_bloodloss_modifier = *arterial_bloodloss_modifier * (1 - (offset_skill * bonus_arterial_resist_per_rank))
