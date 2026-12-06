/// Capstone active action for Professional Resolve: Center Yourself.
/datum/action/resolve_center
	name = "Center Yourself"
	action_type = 6 // AB_CALL_SELF (defined later in _onclick/hud/action.dm)
	procname = "trigger_center"
	check_flags = 8 // AB_CHECK_ALIVE
	button_icon = 'icons/hud/action_buttons/actions.dmi'
	button_icon_state = "default"

/datum/action/resolve_center/proc/trigger_center()
	if (!owner)
		return

	var/datum/component/skill/resolve/resolve_comp = owner.GetComponent(RESOLVE_SKILL_COMPONENT)
	if (!resolve_comp)
		return

	resolve_comp.activate_center_yourself()

/**
 * Component used for the Resolve skill.
 * Provides passive morale, psychic damage resistance, psi-panic dampening,
 * faster negative moodlet recovery, and the Professional capstone "Center Yourself".
 */
/datum/component/skill/resolve
	/// Permanent morale phi bonus per rank above Unfamiliar.
	var/phi_bonus_per_rank = 3.0

	/// Chance (%) per rank above Unfamiliar to completely shrug off incoming psychic damage.
	var/psi_shrug_chance_per_rank = 15

	/// Flat fractional reduction to incoming psychic damage and ADPI chance per rank above Unfamiliar when not shrugged off.
	var/psi_damage_reduction_per_rank = 0.1

	/// Reduction to morale_component.psi_panic_effect_modifier per rank above Unfamiliar.
	var/panic_effect_reduction_per_rank = 0.4

	/// Reduction to morale_component.panic_chance_ceiling per rank above Unfamiliar.
	var/panic_ceiling_reduction_per_rank = 5.0

	/// Shift to morale_component.panic_morale_threshold (negative) per rank above Unfamiliar.
	var/panic_threshold_shift_per_rank = 0.12

	/// Fractional reduction to negative moodlet duration per rank above Unfamiliar.
	var/negative_duration_reduction_per_rank = 0.15

	/// Rank offset applied to the owner's morale component, tracked so Destroy() cleanly reverts it.
	var/applied_morale_offset = 0

	/// Capstone action granted at Professional rank.
	var/datum/action/resolve_center/center_action

	/// Cooldown between uses of Center Yourself.
	var/center_cooldown = 10 MINUTES

	/// Duration of the Center Yourself composure buff.
	var/center_duration = 45 SECONDS

	/// Shock stage threshold offset granted while Center Yourself is active.
	var/center_shock_threshold_bonus = 35

	/// Total negative morale points shaved off active negative moodlets when Center Yourself is activated.
	var/center_negative_morale_shave = 15.0

	/// Multiplier to psychic damage shrug-off chance while Center Yourself is active.
	var/center_shrug_multiplier = 2.0

	/// Earliest world.time when Center Yourself can next be activated.
	var/next_center_time = 0

/datum/component/skill/resolve/Initialize(level)
	. = ..()
	if (!parent)
		return

	var/mob/living/carbon/character = astype(parent)
	var/offset_skill = max(skill_level - SKILL_LEVEL_UNFAMILIAR, 0)
	if (offset_skill && character?.species?.has_morale)
		var/datum/component/morale/morale_comp = character.LoadComponent(MORALE_COMPONENT)
		if (morale_comp)
			morale_comp.set_phi_value(morale_comp.get_phi_value() + (phi_bonus_per_rank * offset_skill))
			morale_comp.psi_panic_effect_modifier -= panic_effect_reduction_per_rank * offset_skill
			morale_comp.panic_chance_ceiling -= panic_ceiling_reduction_per_rank * offset_skill
			morale_comp.panic_morale_threshold -= panic_threshold_shift_per_rank * offset_skill
			morale_comp.negative_moodlet_duration_mod -= negative_duration_reduction_per_rank * offset_skill
			applied_morale_offset = offset_skill

	RegisterSignal(parent, COMSIG_PSI_DAMAGE_INCOMING, PROC_REF(handle_incoming_psi_damage), override = TRUE)

	if (skill_level >= SKILL_LEVEL_PROFESSIONAL)
		center_action = new /datum/action/resolve_center()
		center_action.SetTarget(center_action)
		center_action.Grant(parent)
		RegisterSignal(parent, COMSIG_MOB_AFTER_LOGIN, PROC_REF(setup_action_button), override = TRUE)

/datum/component/skill/resolve/Destroy(force)
	if (!parent)
		return ..()

	if (applied_morale_offset)
		var/mob/living/carbon/character = astype(parent)
		var/datum/component/morale/morale_comp = character?.GetComponent(MORALE_COMPONENT)
		if (morale_comp)
			morale_comp.set_phi_value(morale_comp.get_phi_value() - (phi_bonus_per_rank * applied_morale_offset))
			morale_comp.psi_panic_effect_modifier += panic_effect_reduction_per_rank * applied_morale_offset
			morale_comp.panic_chance_ceiling += panic_ceiling_reduction_per_rank * applied_morale_offset
			morale_comp.panic_morale_threshold += panic_threshold_shift_per_rank * applied_morale_offset
			morale_comp.negative_moodlet_duration_mod += negative_duration_reduction_per_rank * applied_morale_offset
		applied_morale_offset = 0

	UnregisterSignal(parent, COMSIG_PSI_DAMAGE_INCOMING)
	UnregisterSignal(parent, COMSIG_MOB_AFTER_LOGIN)

	center_action?.Remove(parent)
	QDEL_NULL(center_action)
	return ..()

/datum/component/skill/resolve/proc/setup_action_button()
	SIGNAL_HANDLER
	astype(parent, /mob)?.update_action_buttons()

/datum/component/skill/resolve/proc/handle_incoming_psi_damage(mob/living/victim, mob/attacker, psi_damage, psi_sensitivity_multiplier, adpi_chance, cancelled)
	SIGNAL_HANDLER
	var/offset_skill = max(skill_level - SKILL_LEVEL_UNFAMILIAR, 0)
	if (!offset_skill)
		return

	var/shrug_chance = psi_shrug_chance_per_rank * offset_skill
	if (victim.GetComponent(/datum/component/resolve_centered))
		shrug_chance = min(100, shrug_chance * center_shrug_multiplier)

	if (prob(shrug_chance))
		*cancelled = TRUE
		to_chat(victim, SPAN_NOTICE("You steel your mind and shrug off the psychic pressure."))
		return

	var/damage_scale = max(0, 1 - (psi_damage_reduction_per_rank * offset_skill))
	*psi_damage = *psi_damage * damage_scale
	*psi_sensitivity_multiplier = *psi_sensitivity_multiplier * damage_scale
	*adpi_chance = *adpi_chance * damage_scale
	if (prob(20))
		to_chat(victim, SPAN_NOTICE("Your mental discipline blunts the psychic assault."))

/datum/component/skill/resolve/proc/activate_center_yourself()
	var/mob/living/owner = astype(parent)
	if (!owner || owner.stat != CONSCIOUS)
		return

	if (world.time < next_center_time)
		var/remaining_seconds = ceil((next_center_time - world.time) / 10)
		to_chat(owner, SPAN_WARNING("You need another [remaining_seconds] second\s before you can center yourself again."))
		return

	next_center_time = world.time + center_cooldown
	owner.LoadComponent(/datum/component/resolve_centered, center_duration, center_shock_threshold_bonus)

	var/datum/component/morale/morale_comp = owner.GetComponent(MORALE_COMPONENT)
	if (morale_comp)
		var/remaining_shave = center_negative_morale_shave
		for (var/datum/moodlet/moodlet as anything in morale_comp.moodlets.Copy())
			if (remaining_shave <= 0)
				break
			var/mod = moodlet.get_morale_modifier()
			if (mod >= 0)
				continue
			var/shave = min(-mod, remaining_shave)
			remaining_shave -= shave
			if (mod + shave >= 0)
				qdel(moodlet)
			else
				moodlet.set_moodlet(mod + shave)

	owner.visible_message(
		SPAN_NOTICE("\The [owner] takes a slow, steadying breath, visibly composing themselves."),
		SPAN_NOTICE("You take a slow, steadying breath and center your mind, bracing against pain and psychic pressure.")
	)

/**
 * Timed buff component applied by the Resolve capstone "Center Yourself".
 * Registers for COMSIG_HUMAN_GET_SHOCK_THRESHOLD_OFFSET only while active so Life()
 * incurs zero signal-dispatch overhead for characters not currently centered.
 */
/datum/component/resolve_centered
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS
	var/shock_threshold_bonus = 35
	var/expire_timer_id = null

/datum/component/resolve_centered/Initialize(duration = 45 SECONDS, threshold_bonus = 35)
	. = ..()
	if (!parent)
		return

	shock_threshold_bonus = threshold_bonus
	RegisterSignal(parent, COMSIG_HUMAN_GET_SHOCK_THRESHOLD_OFFSET, PROC_REF(get_shock_threshold_offset), override = TRUE)
	expire_timer_id = addtimer(CALLBACK(src, PROC_REF(expire)), duration, TIMER_STOPPABLE)

/datum/component/resolve_centered/InheritComponent(datum/component/C, i_am_original, duration = 45 SECONDS, threshold_bonus = 35)
	if (expire_timer_id)
		deltimer(expire_timer_id)
	shock_threshold_bonus = threshold_bonus
	expire_timer_id = addtimer(CALLBACK(src, PROC_REF(expire)), duration, TIMER_STOPPABLE)

/datum/component/resolve_centered/Destroy(force)
	if (expire_timer_id)
		deltimer(expire_timer_id)
		expire_timer_id = null
	if (parent)
		UnregisterSignal(parent, COMSIG_HUMAN_GET_SHOCK_THRESHOLD_OFFSET)
	return ..()

/datum/component/resolve_centered/proc/get_shock_threshold_offset(mob/living/carbon/human/owner, threshold_offset)
	SIGNAL_HANDLER
	*threshold_offset = *threshold_offset + shock_threshold_bonus

/datum/component/resolve_centered/proc/expire()
	expire_timer_id = null
	var/mob/living/owner = astype(parent)
	if (owner && !QDELING(owner) && owner.stat != DEAD)
		to_chat(owner, SPAN_NOTICE("Your heightened mental focus fades."))
	qdel(src)
