/**
 * Capstone action granted at Professional Xenobiology to bond with and command one tameable xenofauna companion.
 */
/datum/action/bond_xenofauna
	name = "Bond / Command Xenofauna"
	action_type = 6
	procname = "use_bond_ability"
	button_icon = 'icons/hud/action_buttons/organs.dmi'
	button_icon_state = "hunterseye"

/datum/action/bond_xenofauna/proc/use_bond_ability()
	if(!owner)
		return
	if(owner.stat || owner.stunned || owner.incapacitated())
		to_chat(owner, SPAN_WARNING("You are in no condition to command or bond with xenofauna."))
		return

	var/datum/component/skill/xenobiology/xenobio = owner.GetComponent(XENOBIOLOGY_SKILL_COMPONENT)
	if(!xenobio || xenobio.skill_level < SKILL_LEVEL_PROFESSIONAL)
		return

	var/mob/living/simple_animal/pet = xenobio.get_bonded_pet()
	if(pet)
		var/datum/component/tamed_xenofauna/tamed = pet.GetComponent(/datum/component/tamed_xenofauna)
		var/choice = input(owner, "Command your bonded companion (\the [pet]):", "Xenofauna Companion") as null|anything in list(
			tamed?.following ? "Stay Here" : "Follow Me",
			"Rename Companion",
			"Release Bond"
		)
		if(!choice || !owner || owner.incapacitated() || QDELETED(pet))
			return
		switch(choice)
			if("Follow Me")
				tamed?.set_following(TRUE)
				to_chat(owner, SPAN_NOTICE("You signal \the [pet] to follow you."))
			if("Stay Here")
				tamed?.set_following(FALSE)
				to_chat(owner, SPAN_NOTICE("You signal \the [pet] to stay put."))
			if("Rename Companion")
				var/new_name = sanitizeSafe(input(owner, "Choose a name for \the [pet]:", "Rename Companion", pet.name) as null|text, MAX_NAME_LEN)
				if(new_name && !QDELETED(pet))
					pet.real_name = new_name
					pet.name = new_name
			if("Release Bond")
				xenobio.clear_bonded_pet()
				to_chat(owner, SPAN_NOTICE("You release your bond with \the [pet]."))
		return

	var/list/candidates = list()
	for(var/mob/living/simple_animal/M in orange(1, owner))
		if(M.stat == DEAD || M.ckey)
			continue
		if(!HAS_TRAIT(M, TRAIT_MC_SPACE_FAUNA) || !M.tameable)
			continue
		candidates += M

	if(!length(candidates))
		to_chat(owner, SPAN_WARNING("There is no eligible tameable xenofauna adjacent to you."))
		return

	var/mob/living/simple_animal/target = length(candidates) == 1 ? candidates[1] : input(owner, "Select a xenofauna creature to bond with:", "Bond Xenofauna") as null|mob in candidates
	if(!target || !owner.Adjacent(target) || target.stat == DEAD)
		return

	var/mob/living/simple_animal/hostile/H = astype(target)
	if(H && H.faction)
		var/is_subdued = target.captured || target.stunned || target.weakened || target.paralysis || (target.health <= target.maxhealth * 0.6)
		if(!is_subdued)
			to_chat(owner, SPAN_WARNING("You must subdue, net, or docile \the [target] before you can safely bond with it!"))
			return

	owner.visible_message(SPAN_NOTICE("\The [owner] begins calming and bonding with \the [target]..."), SPAN_NOTICE("You begin calming and bonding with \the [target]..."))
	if(!do_after(owner, 4 SECONDS, target))
		return
	if(QDELETED(target) || target.stat == DEAD || xenobio.get_bonded_pet())
		return

	target.AddComponent(/datum/component/tamed_xenofauna, owner)
	xenobio.set_bonded_pet(target)
	owner.visible_message(SPAN_NOTICE("\The [target] settles down, bonding with \the [owner]!"), SPAN_NOTICE("\The [target] bonds with you as a defensive companion! Point at threats on harm intent or use your ability to command it."))

/**
 * Component attached to a xenofauna mob bonded to a Professional Xenobiologist.
 * Keeps the mob non-hostile to crew, lets it follow/stay, and defends its master.
 */
/datum/component/tamed_xenofauna
	var/datum/weakref/master_ref
	var/following = TRUE
	var/original_faction

/datum/component/tamed_xenofauna/Initialize(mob/living/master)
	. = ..()
	var/mob/living/simple_animal/pet = parent
	if(!istype(pet) || !istype(master))
		return COMPONENT_INCOMPATIBLE

	master_ref = WEAKREF(master)
	original_faction = pet.faction
	pet.faction = null
	pet.stop_automated_movement = TRUE

	var/mob/living/simple_animal/hostile/H = astype(pet)
	if(H)
		H.LoseTarget()
		H.attack_same = 0
		H.friends |= master
		H.hostile_nameable = TRUE

	RegisterSignal(master, COMSIG_MOB_POINT, PROC_REF(on_master_point), override = TRUE)
	START_PROCESSING(SSprocessing, src)

/datum/component/tamed_xenofauna/Destroy(force)
	STOP_PROCESSING(SSprocessing, src)
	var/mob/living/master = master_ref?.resolve()
	if(master)
		UnregisterSignal(master, COMSIG_MOB_POINT)

	var/mob/living/simple_animal/pet = parent
	if(istype(pet))
		GLOB.move_manager.stop_looping(pet)
		pet.stop_automated_movement = initial(pet.stop_automated_movement)
		pet.faction = original_faction
		var/mob/living/simple_animal/hostile/H = astype(pet)
		if(H && master)
			H.friends -= master
			if(!QDELETED(H))
				if(H.has_AI())
					H.ai_holder.clear_target()
				else
					INVOKE_ASYNC(H, TYPE_PROC_REF(/mob/living/simple_animal/hostile, LoseTarget))
	return ..()

/datum/component/tamed_xenofauna/proc/set_following(should_follow)
	following = should_follow
	var/mob/living/simple_animal/pet = parent
	if(!following && istype(pet))
		GLOB.move_manager.stop_looping(pet)

/datum/component/tamed_xenofauna/proc/on_master_point(mob/pointer, atom/pointed_at)
	SIGNAL_HANDLER
	var/mob/living/simple_animal/pet = parent
	if(!istype(pet) || pet.stat == DEAD)
		return
	if(pointer.a_intent == I_HURT && isliving(pointed_at) && pointed_at != pet && pointed_at != pointer)
		var/mob/living/L = pointed_at
		if(L.stat == DEAD)
			return
		var/mob/living/simple_animal/hostile/H = astype(pet)
		if(H && !(L in H.friends))
			H.set_last_found_target(L)
			// Acquiring a target can trigger AI dialogue.
			INVOKE_ASYNC(H, TYPE_PROC_REF(/mob/living/simple_animal/hostile, change_stance), HOSTILE_STANCE_ATTACK)
			pet.visible_message(SPAN_WARNING("\The [pet] turns defensively toward [L]!"))

/datum/component/tamed_xenofauna/process()
	var/mob/living/simple_animal/pet = parent
	var/mob/living/master = master_ref?.resolve()
	if(!istype(pet) || QDELETED(pet) || pet.stat == DEAD || !master || QDELETED(master))
		if(master && pet?.stat == DEAD)
			to_chat(master, SPAN_WARNING("Your bonded companion \the [pet] has perished!"))
		qdel(src)
		return

	var/mob/living/simple_animal/hostile/H = astype(pet)
	if(H)
		if(H.last_found_target == master || QDELETED(H.last_found_target))
			H.LoseTarget()
		else if(isliving(H.last_found_target))
			var/mob/living/T = H.last_found_target
			if(T.stat == DEAD)
				H.LoseTarget()

		// Defend master if a hostile mob is actively targeting them nearby
		if(!H.last_found_target)
			for(var/mob/living/simple_animal/hostile/threat in view(5, pet))
				if(threat == pet || threat.stat == DEAD)
					continue
				if(threat.last_found_target == master)
					H.set_last_found_target(threat)
					H.change_stance(HOSTILE_STANCE_ATTACK)
					break

	if(following && (!H || !H.last_found_target) && pet.z == master.z)
		var/dist = get_dist(pet, master)
		if(dist > 1 && dist <= 10)
			walk_to(pet, master, 1, pet.speed)
		else if(dist <= 1)
			GLOB.move_manager.stop_looping(pet)

/**
 * Component used for the Xenobiology skill.
 * Governs cross-species surgery efficiency, xenofauna combat and butchering,
 * slime husbandry/handling/extraction, xenofauna containment and sampling,
 * and the Professional-rank Xenofauna Bonding companion capstone.
 */
/datum/component/skill/xenobiology

	/// Bonus surgery success rate, to be applied only when performing surgeries on a creature of a different species.
	var/success_rate_bonus_per_level = 2.5

	/// Bonus surgery speed (as a percent increase) per skill level, to be applied only when performing surgeries on a creature of a different species.
	var/surgery_speed_mod_per_level = 0.05

	/// +%bonus damage versus Space Fauna (EG: Space Carp, Space Bears, Asteroid Worms, Gnats, Etc.)
	var/bonus_damage_per_rank = 0.05

	/// Cooldown duration between weak-spot chat notifications when attacking space fauna.
	var/weak_spot_message_delay = 10 SECONDS
	/// Tracks when the player can next be notified of their bonus damage against space fauna.
	COOLDOWN_DECLARE(weak_spot_message_cooldown)

	/// Action button granted at Professional (maximum rank) to bond with or command a xenofauna companion.
	var/datum/action/bond_xenofauna/bond_action
	/// Weakref to the currently bonded xenofauna companion (capped at 1).
	var/datum/weakref/bonded_pet_ref

/datum/component/skill/xenobiology/Initialize(level)
	. = ..()
	if(!parent)
		return

	RegisterSignal(parent, COMSIG_GET_SURGERY_SUCCESS_MODIFIERS, PROC_REF(handle_surgery_modifiers))
	RegisterSignal(parent, COMSIG_APPLY_HIT_EFFECT, PROC_REF(modify_hit_effect), override = TRUE)
	RegisterSignal(parent, COMSIG_GET_BUTCHERING_MODIFIERS, PROC_REF(modify_butchering), override = TRUE)
	RegisterSignal(parent, COMSIG_XENOBIO_SLIME_HANDLING, PROC_REF(handle_slime_handling), override = TRUE)
	RegisterSignal(parent, COMSIG_XENOBIO_SLIME_EXTRACT, PROC_REF(handle_slime_extract), override = TRUE)
	RegisterSignal(parent, COMSIG_XENOBIO_FAUNA_CONTAINMENT, PROC_REF(handle_fauna_containment), override = TRUE)
	RegisterSignal(parent, COMSIG_XENOBIO_FAUNA_HARVEST, PROC_REF(handle_fauna_harvest), override = TRUE)

	if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
		bond_action = new /datum/action/bond_xenofauna()
		bond_action.SetTarget(bond_action)
		bond_action.Grant(parent)
		RegisterSignal(parent, COMSIG_MOB_AFTER_LOGIN, PROC_REF(setup_action_button), override = TRUE)

/datum/component/skill/xenobiology/Destroy(force)
	if(!parent)
		return ..()

	UnregisterSignal(parent, COMSIG_GET_SURGERY_SUCCESS_MODIFIERS)
	UnregisterSignal(parent, COMSIG_APPLY_HIT_EFFECT)
	UnregisterSignal(parent, COMSIG_GET_BUTCHERING_MODIFIERS)
	UnregisterSignal(parent, COMSIG_XENOBIO_SLIME_HANDLING)
	UnregisterSignal(parent, COMSIG_XENOBIO_SLIME_EXTRACT)
	UnregisterSignal(parent, COMSIG_XENOBIO_FAUNA_CONTAINMENT)
	UnregisterSignal(parent, COMSIG_XENOBIO_FAUNA_HARVEST)
	UnregisterSignal(parent, COMSIG_MOB_AFTER_LOGIN)

	clear_bonded_pet()
	bond_action?.Remove(parent)
	QDEL_NULL(bond_action)
	return ..()

/datum/component/skill/xenobiology/proc/setup_action_button()
	SIGNAL_HANDLER
	astype(parent, /mob)?.update_action_buttons()

/// Returns the currently bonded living pet if still valid, or null.
/datum/component/skill/xenobiology/proc/get_bonded_pet()
	var/mob/living/simple_animal/pet = bonded_pet_ref?.resolve()
	if(!pet || QDELETED(pet) || pet.stat == DEAD)
		bonded_pet_ref = null
		return null
	return pet

/// Assigns a new bonded pet, clearing any previous bond.
/datum/component/skill/xenobiology/proc/set_bonded_pet(mob/living/simple_animal/pet)
	clear_bonded_pet()
	if(!istype(pet))
		return
	bonded_pet_ref = WEAKREF(pet)

/// Releases any currently bonded pet and clears the reference.
/datum/component/skill/xenobiology/proc/clear_bonded_pet()
	var/mob/living/simple_animal/pet = bonded_pet_ref?.resolve()
	if(pet)
		var/datum/component/tamed_xenofauna/tamed = pet.GetComponent(/datum/component/tamed_xenofauna)
		if(tamed)
			qdel(tamed)
	bonded_pet_ref = null

/datum/component/skill/xenobiology/proc/handle_surgery_modifiers(mob/living/user, mob/living/carbon/target, success_rate, duration)
	SIGNAL_HANDLER
	// This component only applies to surgeries where our species does not match the target species.
	if(isipc(target) || astype(user, /mob/living/carbon/human)?.species == astype(target, /mob/living/carbon/human)?.species)
		return

	var/effective_skill = max(0, skill_level - SKILL_LEVEL_UNFAMILIAR)
	*success_rate = *success_rate + success_rate_bonus_per_level * effective_skill
	*duration = *duration * (1 - surgery_speed_mod_per_level * effective_skill)

/datum/component/skill/xenobiology/proc/modify_hit_effect(owner, mob/living/target, obj/item/weapon, power, hit_zone)
	SIGNAL_HANDLER
	if(skill_level <= SKILL_LEVEL_UNFAMILIAR)
		return
	if(!istype(target) || target.ckey || !HAS_TRAIT(target, TRAIT_MC_SPACE_FAUNA))
		return

	if(COOLDOWN_FINISHED(src, weak_spot_message_cooldown))
		COOLDOWN_START(src, weak_spot_message_cooldown, weak_spot_message_delay)
		to_chat(owner, SPAN_NOTICE("Your attack exploits a weak spot on \the [target]!"))

	*power = *power * (1 + bonus_damage_per_rank * skill_level)

/datum/component/skill/xenobiology/proc/modify_butchering(owner, mob/living/simple_animal/target, base_meat_amount, butchering_bonus)
	SIGNAL_HANDLER
	if(!HAS_TRAIT(target, TRAIT_MC_SPACE_FAUNA) || skill_level <= SKILL_LEVEL_UNFAMILIAR)
		return

	to_chat(owner, SPAN_NOTICE("Your familiarity with \the [target] lets you harvest more parts."))
	var/skill_difference = skill_level - SKILL_LEVEL_UNFAMILIAR
	*base_meat_amount = *base_meat_amount + skill_difference
	if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
		*butchering_bonus = *butchering_bonus + skill_difference

/// Modifies slime friendship gain, wrestling success, and calming reliability.
/datum/component/skill/xenobiology/proc/handle_slime_handling(mob/user, mob/living/carbon/slime/slime, friendship_bonus, wrestle_bonus, calm_bonus)
	SIGNAL_HANDLER
	if(skill_level <= SKILL_LEVEL_UNFAMILIAR)
		return

	var/effective_skill = skill_level - SKILL_LEVEL_UNFAMILIAR
	if(!isnull(friendship_bonus))
		*friendship_bonus = *friendship_bonus + (skill_level >= SKILL_LEVEL_PROFESSIONAL ? 2 : 1)
	if(!isnull(wrestle_bonus))
		*wrestle_bonus = *wrestle_bonus + (15 * effective_skill)
	if(!isnull(calm_bonus))
		*calm_bonus = *calm_bonus + (25 * effective_skill)

/// Modifies slime core extractor speed, bonus core recovery chance, and extract enhancer bonus uses.
/datum/component/skill/xenobiology/proc/handle_slime_extract(mob/user, atom/source, speed_mult, bonus_core_chance, extra_enhancer_uses)
	SIGNAL_HANDLER
	if(skill_level <= SKILL_LEVEL_UNFAMILIAR)
		return

	var/effective_skill = skill_level - SKILL_LEVEL_UNFAMILIAR
	if(!isnull(speed_mult))
		*speed_mult = *speed_mult * max(0.55, 1 - (0.15 * effective_skill))
	if(!isnull(bonus_core_chance))
		if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
			*bonus_core_chance = *bonus_core_chance + 25
		else if(skill_level >= SKILL_LEVEL_TRAINED)
			*bonus_core_chance = *bonus_core_chance + 10
	if(!isnull(extra_enhancer_uses) && skill_level >= SKILL_LEVEL_TRAINED)
		*extra_enhancer_uses = *extra_enhancer_uses + (skill_level >= SKILL_LEVEL_PROFESSIONAL ? 2 : 1)

/// Modifies stasis cage operation speed and dociler recharge cooldowns.
/datum/component/skill/xenobiology/proc/handle_fauna_containment(mob/user, atom/target, delay_mult, recharge_mult)
	SIGNAL_HANDLER
	if(skill_level <= SKILL_LEVEL_UNFAMILIAR)
		return

	var/effective_skill = skill_level - SKILL_LEVEL_UNFAMILIAR
	if(!isnull(delay_mult))
		*delay_mult = *delay_mult * max(0.55, 1 - (0.15 * effective_skill))
	if(!isnull(recharge_mult))
		*recharge_mult = *recharge_mult * max(0.50, 1 - (0.15 * effective_skill) - (skill_level >= SKILL_LEVEL_PROFESSIONAL ? 0.05 : 0))

/// Modifies xenofauna milking yield and science sampler biological tissue volume.
/datum/component/skill/xenobiology/proc/handle_fauna_harvest(mob/user, atom/target, yield_bonus, sample_bonus)
	SIGNAL_HANDLER
	if(skill_level <= SKILL_LEVEL_UNFAMILIAR)
		return

	var/effective_skill = skill_level - SKILL_LEVEL_UNFAMILIAR
	if(!isnull(yield_bonus))
		*yield_bonus = *yield_bonus + effective_skill
	if(!isnull(sample_bonus))
		*sample_bonus = *sample_bonus + (5 * effective_skill)
