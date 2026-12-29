/datum/ai_holder/proc/list_targets()
	var/list/possible_targets = holder.AIListTargets(vision_range, ignore_opacity)
	for(var/atom/movable/machine in range(vision_range, holder))
		if(!istype(machine, /obj/structure/machinery/porta_turret) && !istype(machine, /obj/effect/blob))
			continue
		if(ignore_opacity || can_see_target(machine))
			possible_targets |= machine
	return possible_targets

/datum/ai_holder/proc/find_target(list/possible_targets)
	if(!hostile || commanding_spell)
		return
	if(!islist(possible_targets))
		possible_targets = list_targets()

	var/list/valid_targets = list()
	for(var/atom/candidate as anything in possible_targets)
		if(can_attack(candidate))
			valid_targets += candidate

	var/atom/new_target = pick_target(valid_targets)
	if(new_target)
		give_target(new_target)
	return new_target

/datum/ai_holder/proc/pick_target(list/targets)
	return holder.AIPickTarget(targets, target, preferred_target)

/datum/ai_holder/proc/target_filter_distance(list/targets)
	if(!target)
		return targets
	var/target_distance = get_dist(holder, target)
	var/list/better_targets = list()
	for(var/atom/candidate as anything in targets)
		if(get_dist(holder, candidate) < target_distance)
			better_targets += candidate
	return better_targets

/datum/ai_holder/proc/target_filter_closest(list/targets)
	var/closest_distance = INFINITY
	var/list/closest_targets = list()
	for(var/atom/candidate as anything in targets)
		var/candidate_distance = get_dist(holder, candidate)
		if(candidate_distance < closest_distance)
			closest_distance = candidate_distance
			closest_targets = list(candidate)
		else if(candidate_distance == closest_distance)
			closest_targets += candidate
	return closest_targets

/datum/ai_holder/proc/force_attack(atom/order_target)
	if(admin_paused || QDELETED(holder) || QDELETED(order_target) || holder == order_target || holder.z != order_target.z)
		return FALSE
	if(!ismob(order_target) && !isobj(order_target) && !isturf(order_target))
		return FALSE
	if(order_target.IsObscured())
		return FALSE
	forget_everything()
	if(!give_target(order_target) || target != order_target)
		return FALSE
	forced_attack_order = TRUE
	return TRUE

/datum/ai_holder/proc/give_target(atom/new_target, urgent = FALSE)
	if(admin_paused || QDELETED(new_target) || new_target == holder)
		return FALSE
	if(target == new_target)
		return TRUE

	var/atom/old_target = target
	forced_attack_order = FALSE
	target = new_target
	lose_target_time = 0
	track_target_position()
	holder.AITargetChanged(old_target, new_target)
	if(target != new_target)
		return FALSE
	last_target_time = world.time
	on_target_acquired(new_target, old_target)
	if(target != new_target)
		return TRUE
	if(!urgent && should_threaten(new_target))
		set_stance(AI_STANCE_ALERT)
	else
		emit_context(say_list?.say_got_target, new_target)
		set_stance(within_range(target) ? AI_STANCE_FIGHT : AI_STANCE_APPROACH)
	return TRUE

/datum/ai_holder/proc/lose_target()
	if(!target)
		return remove_target()
	if(can_attack(target, FALSE) && target_last_seen_turf && get_intelligence_level() >= AI_INTELLIGENCE_NORMAL)
		var/atom/old_target = target
		target = null
		forced_attack_order = FALSE
		lose_target_time = world.time
		holder.AITargetChanged(old_target, null, FALSE)
		set_stance(AI_STANCE_BLINDFIGHT)
		return TRUE
	return remove_target()

/datum/ai_holder/proc/remove_target(find_replacement = TRUE)
	stand_down()
	clear_target()
	if(find_replacement && hostile)
		return find_target()
	return TRUE

/// Clears target state without dialogue or replacement acquisition. Safe for
/// lifecycle paths such as Life() and Initialize() which must never sleep.
/datum/ai_holder/proc/clear_target()
	var/atom/old_target = target
	threatening = FALSE
	forced_attack_order = FALSE
	target = null
	lose_target_time = 0
	lose_target_position()
	forget_path()
	destination = null
	if(holder)
		holder.AITargetChanged(old_target, null)
		if(old_target)
			on_target_lost(old_target)
		set_stance(AI_STANCE_IDLE)
	return TRUE

/// Special-profile callbacks for final target acquisition and loss.
/datum/ai_holder/proc/on_target_acquired(atom/new_target, atom/old_target)
	return

/datum/ai_holder/proc/on_target_lost(atom/old_target)
	return

/datum/ai_holder/proc/can_attack(atom/the_target, vision_required = TRUE)
	return target_status(the_target, vision_required) == AI_TARGET_VALID

/datum/ai_holder/proc/target_status(atom/the_target, vision_required = TRUE)
	if(QDELETED(the_target) || the_target == holder)
		return AI_TARGET_DEAD
	var/forced_target = forced_attack_order && the_target == target
	if(holder.AIIsAlly(the_target))
		return AI_TARGET_ALLY
	if(isliving(the_target))
		var/mob/living/living_target = the_target
		if(living_target.stat == DEAD && !handle_corpse)
			return AI_TARGET_DEAD
		if(living_target.stat == UNCONSCIOUS && !mauling)
			return AI_TARGET_INVINCIBLE
		if(living_target.incapacitated(INCAPACITATION_DISRUPTED) && ignore_incapacitated)
			return AI_TARGET_INVINCIBLE //Disrupted checks stun and weaken, but not resting, so you can't crawl up to melee in safety
	if(vision_required && !can_see_target(the_target))
		if(holder.see_invisible < the_target.invisibility || (respect_alpha && the_target.alpha <= alpha_vision_threshold))
			return AI_TARGET_INVISIBLE
		return AI_TARGET_NO_SIGHT
	if(forced_target)
		if(the_target.z != holder.z || the_target.IsObscured())
			return AI_TARGET_NO_SIGHT
		if(!ismob(the_target) && !istype(the_target, /obj/structure/machinery/porta_turret) && !istype(the_target, /obj/structure/machinery/bot))
			if(the_target.should_use_health && the_target.maxhealth > 0 && the_target.health <= 0)
				return AI_TARGET_DEAD
			return AI_TARGET_VALID
	if(!holder.AICanAttack(the_target))
		return AI_TARGET_INVINCIBLE
	return AI_TARGET_VALID

/datum/ai_holder/proc/can_see_target(atom/the_target, view_range = 0)
	if(QDELETED(the_target))
		return FALSE
	if(!view_range)
		view_range = vision_range
	if(holder.see_invisible < the_target.invisibility)
		return FALSE
	if(respect_alpha && the_target.alpha <= alpha_vision_threshold)
		return FALSE
	if(get_dist(holder, the_target) > view_range || holder.z != the_target.z)
		return FALSE
	if(ignore_opacity)
		return TRUE
	// A staff-ordered turf can itself be opaque. Intervening tiles still block sight.
	return is_in_sight(holder, the_target, forced_attack_order && the_target == target && isturf(the_target))

/datum/ai_holder/proc/track_target_position()
	if(target)
		if(last_turf_display && target_last_seen_turf)
			target_last_seen_turf.CutOverlays(last_turf_overlay)
		target_last_seen_turf = get_turf(target)
		if(last_turf_display && target_last_seen_turf)
			target_last_seen_turf.AddOverlays(last_turf_overlay)

/datum/ai_holder/proc/lose_target_position()
	if(last_turf_display && target_last_seen_turf)
		target_last_seen_turf.CutOverlays(last_turf_overlay)
	target_last_seen_turf = null

/datum/ai_holder/proc/react_to_attack(atom/attacker)
	if(admin_paused || commanding_spell)
		return
	if(QDELETED(attacker) || holder.stat == DEAD || (holder.client && !autopilot))
		return FALSE
	if(holder.AIIsAlly(attacker))
		return FALSE

	on_attacked(attacker)
	if(stance == AI_STANCE_SLEEP)
		go_wake()
	if(!hostile && !retaliate)
		if(!can_flee)
			return FALSE
		if(!give_target(attacker, TRUE))
			return FALSE
		set_stance(AI_STANCE_FLEE)
		return TRUE
	if(target && target != attacker)
		if(!retaliate || world.time < last_target_time + 3 SECONDS)
			return FALSE
	if(cooperative)
		request_help(attacker)
	return give_target(attacker, TRUE)

/datum/ai_holder/proc/on_attacked(atom/attacker)
	last_conflict_time = world.time
	add_attacker(attacker)

/datum/ai_holder/proc/check_attacker(atom/attacker)
	return attacker?.name in attackers

/datum/ai_holder/proc/add_attacker(atom/attacker)
	if(attacker)
		attackers |= attacker.name

/datum/ai_holder/proc/remove_attacker(atom/attacker)
	if(attacker)
		attackers -= attacker.name

/datum/ai_holder/proc/receive_taunt(atom/taunter, force_target_switch = FALSE)
	preferred_target = taunter
	if(force_target_switch)
		give_target(taunter, TRUE)

/datum/ai_holder/proc/lose_taunt()
	preferred_target = null
