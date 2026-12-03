/**
 * Permanent scarring component applied to a limb when an arterial bleed is
 * field-cauterized instead of repaired surgically. Cannot be removed and
 * inflicts skill penalties on the limb's owner scaled by `scar_severity`.
 */
/datum/component/limb_scarred
	/// Cumulative severity of scarring on this limb (starts at 0, minimum 0)
	var/scar_severity = 0

/datum/component/limb_scarred/Initialize()
	if(!istype(parent, /obj/item/organ/external))
		return COMPONENT_INCOMPATIBLE
	scar_severity = 0

/datum/component/limb_scarred/proc/add_scarring(amount)
	if(amount <= 0)
		return
	scar_severity = max(0, min(3.0, scar_severity + amount))

/datum/component/limb_scarred/RegisterWithParent()
	var/obj/item/organ/external/limb = parent
	if(limb?.owner)
		RegisterSignal(limb.owner, COMSIG_GET_SURGERY_SUCCESS_MODIFIERS, PROC_REF(on_surgery_modifiers), override = TRUE)
		RegisterSignal(limb.owner, COMSIG_BEFORE_GUN_FIRE, PROC_REF(on_before_gun_fire), override = TRUE)
		RegisterSignal(limb.owner, COMSIG_APPLY_HIT_EFFECT, PROC_REF(on_apply_hit_effect), override = TRUE)
		RegisterSignal(limb.owner, COMSIG_UNARMED_HARM_ATTACKER, PROC_REF(on_unarmed_attack), override = TRUE)
		RegisterSignal(limb.owner, COMSIG_GET_MECH_WELD_MODIFIERS, PROC_REF(on_mech_weld_modifiers), override = TRUE)
		RegisterSignal(limb.owner, COMSIG_GET_BUTCHERING_MODIFIERS, PROC_REF(on_butchering_modifiers), override = TRUE)

/datum/component/limb_scarred/UnregisterFromParent()
	var/obj/item/organ/external/limb = parent
	if(limb?.owner)
		UnregisterSignal(limb.owner, list(
			COMSIG_GET_SURGERY_SUCCESS_MODIFIERS,
			COMSIG_BEFORE_GUN_FIRE,
			COMSIG_APPLY_HIT_EFFECT,
			COMSIG_UNARMED_HARM_ATTACKER,
			COMSIG_GET_MECH_WELD_MODIFIERS,
			COMSIG_GET_BUTCHERING_MODIFIERS,
		))

/datum/component/limb_scarred/proc/on_surgery_modifiers(mob/living/user, mob/living/carbon/target, success_rate, duration)
	SIGNAL_HANDLER
	*success_rate -= round(8 * scar_severity)
	*duration *= (1 + 0.15 * scar_severity)

/datum/component/limb_scarred/proc/on_before_gun_fire(mob/living/user, accuracy_decrease, dispersion_increase, obj/item/gun/G)
	SIGNAL_HANDLER
	*accuracy_decrease += round(0.2 * scar_severity)
	*dispersion_increase += round(5 * scar_severity)

/datum/component/limb_scarred/proc/on_apply_hit_effect(mob/living/user, mob/living/target, obj/item/I, power, hit_zone)
	SIGNAL_HANDLER
	*power *= max(0.5, 1 - 0.1 * scar_severity)

/datum/component/limb_scarred/proc/on_unarmed_attack(mob/living/user, mob/living/target, attacker_skill_level, miss_chance, rand_damage, block_chance)
	SIGNAL_HANDLER
	*miss_chance += round(8 * scar_severity)

/datum/component/limb_scarred/proc/on_mech_weld_modifiers(mob/living/user, obj/target, do_after_time, repair_value)
	SIGNAL_HANDLER
	*do_after_time *= (1 + 0.2 * scar_severity)
	*repair_value *= max(0.5, 1 - 0.15 * scar_severity)

/datum/component/limb_scarred/proc/on_butchering_modifiers(mob/living/user, mob/living/target, base_meat_amount, butchering_bonus)
	SIGNAL_HANDLER
	*butchering_bonus -= max(1, round(scar_severity))
