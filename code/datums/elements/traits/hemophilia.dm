/// Modifies blood loss and heart efficiency for clotting quirks.
/datum/element/hemophilia
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY

	/// Multiplier applied to standard cut bloodloss.
	var/cut_bloodloss_mult = 1.5
	/// Multiplier applied to arterial bloodloss.
	var/arterial_bloodloss_mult = 1.35
	/// Multiplier applied to heart pulse efficiency.
	var/pulse_mod_mult = 0.9
	/// Multiplier applied to minimum heart efficiency in critical condition.
	var/min_efficiency_mult = 0.9

/datum/element/hemophilia/Attach(datum/target)
	. = ..()
	RegisterSignal(target, COMSIG_HEART_BLEED_EVENT, PROC_REF(handle_bleed))
	RegisterSignal(target, COMSIG_QUIRK_CIRCULATION_EVENT, PROC_REF(handle_pump))
	var/mob/living/carbon/human/human = target
	if(istype(human))
		human.add_quirk_circulation_source(src)

/datum/element/hemophilia/Detach(datum/target)
	UnregisterSignal(target, COMSIG_HEART_BLEED_EVENT)
	UnregisterSignal(target, COMSIG_QUIRK_CIRCULATION_EVENT)
	var/mob/living/carbon/human/human = target
	if(istype(human))
		human.remove_quirk_circulation_source(src)
	return ..()

/datum/element/hemophilia/proc/handle_bleed(owner, blood_volume, cut_bloodloss_modifier, arterial_bloodloss_modifier)
	SIGNAL_HANDLER
	*cut_bloodloss_modifier = *cut_bloodloss_modifier * cut_bloodloss_mult
	*arterial_bloodloss_modifier = *arterial_bloodloss_modifier * arterial_bloodloss_mult

/datum/element/hemophilia/proc/handle_pump(owner, obj/item/organ/internal/heart/heart, list/modifiers)
	SIGNAL_HANDLER
	modifiers[QUIRK_PUMP_MULTIPLIER] *= pulse_mod_mult
	modifiers[QUIRK_MIN_EFFICIENCY_MULTIPLIER] *= min_efficiency_mult

/// Stronger variant used by Major Hemophilia.
/datum/element/hemophilia/major
	cut_bloodloss_mult = 2.0
	arterial_bloodloss_mult = 1.75
	// Leaves an otherwise healthy character at 86% circulation, above BLOOD_VOLUME_SAFE (85%).
	pulse_mod_mult = 0.86
	min_efficiency_mult = 0.8

/// Beneficial variant used by Quick Clotting.
/datum/element/hemophilia/quick_clotting
	cut_bloodloss_mult = 0.75
	arterial_bloodloss_mult = 0.75
	pulse_mod_mult = 1.05
	min_efficiency_mult = 1.1
