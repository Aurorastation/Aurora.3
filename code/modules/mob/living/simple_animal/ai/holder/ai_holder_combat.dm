// Combat decisions, attack hooks, and obstacle handling.

/datum/ai_holder/proc/engage_target()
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

/// Finite-ammo profiles get a short chance to recover equipment before falling back to melee.
/datum/ai_holder/proc/find_weapon_supply()
	set waitfor = FALSE
	if(QDELETED(holder) || !target || commanding_spell || stand_ground || cover_fire_order || combat_cover || weapon_supply || world.time < next_weapon_supply_search)
		return
	if((stance != AI_STANCE_APPROACH && stance != AI_STANCE_FIGHT) || !holder.AICanMove() || !holder.AINeedsWeaponSupplies() || should_flee())
		return

	next_weapon_supply_search = world.time + 3 SECONDS
	var/turf/origin = get_turf(holder)
	var/atom/search_target = target
	var/turf/previous_destination = destination
	var/obj/item/best_supply
	var/turf/best_supply_turf
	var/best_priority = 0
	var/best_steps = INFINITY
	var/list/best_path
	for(var/obj/item/supply in view(5, holder))
		if(supply.z != holder.z)
			continue
		var/priority = holder.AIWeaponSupplyPriority(supply)
		if(!priority || priority < best_priority)
			continue
		var/turf/supply_turf = supply.loc
		var/list/route
		if(!holder.Adjacent(supply))
			if(!uses_pathfinding())
				continue
			route = get_path(supply_turf, 1, 7)
			if(QDELETED(src) || QDELETED(holder) || get_turf(holder) != origin || target != search_target || destination != previous_destination || commanding_spell || cover_fire_order || combat_cover || weapon_supply || !holder.AINeedsWeaponSupplies() || should_flee())
				return
			if(QDELETED(supply) || supply.loc != supply_turf || !holder.AIWeaponSupplyPriority(supply))
				continue
			if(!length(route))
				continue
			for(var/turf/step_turf as anything in route)
				if(!step_turf.AIPathSafe(holder))
					route = null
					break
			if(!route)
				continue
		if(priority == best_priority && length(route) >= best_steps)
			continue
		best_supply = supply
		best_supply_turf = supply_turf
		best_priority = priority
		best_steps = length(route)
		best_path = route

	if(QDELETED(best_supply) || best_supply.loc != best_supply_turf || !holder.AIWeaponSupplyPriority(best_supply))
		return
	if(holder.Adjacent(best_supply))
		holder.AIRecoverWeaponSupply(best_supply)
		return
	if(give_destination(best_supply_turf, 1, TRUE))
		weapon_supply = WEAKREF(best_supply)
		weapon_supply_timeout = world.time + 6 SECONDS
		path = best_path

/datum/ai_holder/proc/handle_weapon_supply()
	if(!weapon_supply)
		return FALSE
	if(stance != AI_STANCE_REPOSITION || commanding_spell)
		weapon_supply = null
		return FALSE

	var/obj/item/supply = weapon_supply.resolve()
	if(!QDELETED(supply) && supply.loc == destination && world.time < weapon_supply_timeout && target && holder.AINeedsWeaponSupplies() && holder.AIWeaponSupplyPriority(supply) && !should_flee())
		if(holder.Adjacent(supply))
			holder.AIRecoverWeaponSupply(supply)
			if(QDELETED(holder))
				return TRUE
		else if(walk_path(destination, 1) != AI_MOVEMENT_FAILED)
			return TRUE
	weapon_supply = null
	give_up_movement()
	set_stance(target ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
	return TRUE
