/// Dwarfism reduces effective mass and resistance to being overpowered.
/datum/element/dwarfism
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY
	/// Percentage points added to opposing push/disarm rolls and removed from grab resistance.
	var/overpower_penalty = 3

/datum/element/dwarfism/Attach(datum/target)
	. = ..()
	RegisterSignal(target, COMSIG_GET_EFFECTIVE_MASS, PROC_REF(modify_effective_mass))
	RegisterSignal(target, COMSIG_UNARMED_DISARM_DEFENDER, PROC_REF(handle_disarm_defend))
	RegisterSignal(target, COMSIG_GRAB_RESIST_CHANCE, PROC_REF(modify_grab_resist_chance))

/datum/element/dwarfism/Detach(datum/target)
	UnregisterSignal(target, COMSIG_GET_EFFECTIVE_MASS)
	UnregisterSignal(target, COMSIG_UNARMED_DISARM_DEFENDER)
	UnregisterSignal(target, COMSIG_GRAB_RESIST_CHANCE)
	return ..()

/datum/element/dwarfism/proc/modify_effective_mass(atom/movable/owner, effective_mass)
	SIGNAL_HANDLER
	*effective_mass *= 0.95

/datum/element/dwarfism/proc/handle_disarm_defend(mob/defender, mob/attacker, defender_skill_level, disarm_cost, push_chance, disarm_chance)
	SIGNAL_HANDLER
	*push_chance += overpower_penalty
	*disarm_chance += overpower_penalty

/datum/element/dwarfism/proc/modify_grab_resist_chance(mob/living/owner, break_chance)
	SIGNAL_HANDLER
	// Preserve a chance of escape wherever the original grab allowed it.
	if(*break_chance > 0)
		*break_chance = max(1, *break_chance - overpower_penalty)
