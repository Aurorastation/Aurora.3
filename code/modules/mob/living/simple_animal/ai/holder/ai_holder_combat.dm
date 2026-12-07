// Combat decisions, attack hooks, and obstacle handling.

/datum/ai_holder/proc/engage_target()
	if(target && holder.z != target.z && holder.AICanPathAcrossZ() && !stand_ground && can_attack(target, FALSE))
		set_stance(AI_STANCE_APPROACH)
		return
	if(!target || !can_attack(target))
		lose_target()
		return
	if(should_flee())
		set_stance(AI_STANCE_FLEE)
		return

	holder.face_atom(target)
	if(holder.AICheckSpecialAttack(target))
		on_engagement(target)
		if(special_attack(target) == AI_ATTACK_SUCCESS)
			return

	var/distance = get_dist(holder, target)
	if(distance <= holder.AIMeleeRange() && (!pointblank || !holder.AICheckRangedAttack(target)))
		on_engagement(target)
		melee_attack(target)
		return

	if(holder.AICheckRangedAttack(target) && distance <= max_range(target))
		if(!firing_lanes || test_projectile_safety(target))
			on_engagement(target)
			ranged_attack(target)
			return
		reposition_for_firing_lane(target)
		return

	if(!stand_ground)
		set_stance(AI_STANCE_APPROACH)

/datum/ai_holder/proc/test_projectile_safety(atom/the_target)
	return holder.AICheckFire(the_target, conserve_ammo)

/// Adapted from /tg/'s basic ranged AI. Prefer a nearby passable tile with a viable firing lane.
/datum/ai_holder/proc/reposition_for_firing_lane(atom/the_target)
	if(!holder.AICanMove() || world.time < next_movement)
		return FALSE
	var/best_distance = min(get_dist(holder, the_target), max_range(the_target))
	var/turf/best_tile
	for(var/direction in GLOB.alldirs)
		var/turf/candidate = get_step(holder, direction)
		if(!candidate)
			continue
		var/distance = get_dist(candidate, the_target)
		if(distance > best_distance || !holder.AICanStepTo(candidate) || !holder.AICheckFire(the_target, TRUE, candidate))
			continue
		best_distance = distance
		best_tile = candidate
	if(!best_tile || holder.AIMove(best_tile) != AI_MOVEMENT_SUCCESS || QDELETED(holder))
		return FALSE
	next_movement = world.time + holder.AIMovementDelay()
	if(!QDELETED(the_target))
		holder.face_atom(the_target)
	return TRUE

/datum/ai_holder/proc/within_range(atom/the_target)
	if(get_dist(holder, the_target) <= holder.AIMeleeRange())
		return TRUE
	return holder.AICheckRangedAttack(the_target) && get_dist(holder, the_target) <= max_range(the_target)

/datum/ai_holder/proc/closest_distance(atom/the_target)
	if(holder.AICheckRangedAttack(the_target))
		return max(max_range(the_target) - 1, 1)
	return holder.AIMeleeRange()

/datum/ai_holder/proc/max_range(atom/the_target)
	return holder.AIRangedRange(the_target)

/datum/ai_holder/proc/walk_to_target()
	if(target && holder.z != target.z && holder.AICanPathAcrossZ() && !stand_ground && can_attack(target, FALSE))
		if(walk_path(target, closest_distance(target)) == AI_MOVEMENT_FAILED && !length(path))
			lose_target()
		return
	if(target && !stand_ground && z_path_goal?.z == holder.z && can_attack(target, FALSE) && !can_see_target(target))
		// Finish the planned approach before looking for the target on this deck.
		if(length(path) && walk_path(z_path_goal, closest_distance(target)) != AI_MOVEMENT_FAILED)
			return
		remove_target()
		return
	if(!target || !can_attack(target))
		lose_target()
		return
	if(within_range(target) || holder.AICheckSpecialAttack(target))
		forget_path()
		set_stance(AI_STANCE_FIGHT)
		return
	if(!stand_ground)
		walk_path(target, closest_distance(target))

/datum/ai_holder/proc/melee_attack(atom/the_target)
	pre_melee_attack(the_target)
	var/result = holder.AIMeleeAttack(the_target)
	if(result == AI_ATTACK_SUCCESS)
		post_melee_attack(the_target)
	return result

/datum/ai_holder/proc/ranged_attack(atom/the_target)
	pre_ranged_attack(the_target)
	var/result = holder.AIRangedAttack(the_target)
	if(result == AI_ATTACK_SUCCESS)
		post_ranged_attack(the_target)
	return result

/datum/ai_holder/proc/special_attack(atom/the_target)
	pre_special_attack(the_target)
	var/result = holder.AISpecialAttack(the_target)
	if(result == AI_ATTACK_SUCCESS)
		post_special_attack(the_target)
	return result

/datum/ai_holder/proc/on_engagement(atom/the_target)
	return

/datum/ai_holder/proc/pre_melee_attack(atom/the_target)
	return

/datum/ai_holder/proc/post_melee_attack(atom/the_target)
	return

/datum/ai_holder/proc/pre_ranged_attack(atom/the_target)
	return

/datum/ai_holder/proc/post_ranged_attack(atom/the_target)
	return

/datum/ai_holder/proc/pre_special_attack(atom/the_target)
	return

/datum/ai_holder/proc/post_special_attack(atom/the_target)
	return

/datum/ai_holder/proc/breakthrough(atom/towards)
	if(!can_breakthrough || !isturf(holder.loc) || !towards || towards.z != holder.z || get_dist(holder, towards) > 1)
		return AI_ATTACK_FAILED
	var/direction = get_dir(holder, towards)
	if(!direction)
		return AI_ATTACK_FAILED
	var/result = destroy_surroundings(direction, FALSE)
	if(result != AI_ATTACK_FAILED)
		return result
	if(can_violently_breakthrough())
		return destroy_surroundings(direction, TRUE)
	return AI_ATTACK_FAILED

/datum/ai_holder/proc/destroy_surroundings(direction, violent = TRUE)
	if(!direction)
		direction = pick(GLOB.cardinals)
	return holder.AIBreakObstacles(get_step(holder, direction), violent, can_demolish)

/datum/ai_holder/proc/can_violently_breakthrough()
	return violent_breakthrough
