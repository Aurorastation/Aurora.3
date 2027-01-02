/datum/ai_holder/proc/give_destination(turf/new_destination, min_distance = 1, combat = FALSE)
	if(!istype(new_destination))
		return FALSE
	if(destination != new_destination)
		forget_path()
	destination = new_destination
	min_distance_to_destination = min_distance
	set_stance(combat ? AI_STANCE_REPOSITION : AI_STANCE_MOVE)
	return TRUE

/datum/ai_holder/proc/walk_to_destination()
	if(QDELETED(holder))
		return
	if(!destination)
		set_stance(stance == AI_STANCE_REPOSITION ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return
	if(holder.z == destination.z && get_dist(holder, destination) <= min_distance_to_destination)
		destination = null
		forget_path()
		set_stance(stance == AI_STANCE_REPOSITION ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return
	if(walk_order_path(destination, min_distance_to_destination))
		return
	if(walk_path(destination, min_distance_to_destination) == AI_MOVEMENT_FAILED && !QDELETED(holder) && holder.z != destination?.z && !length(path))
		give_up_movement()

/// Gives the JPS loop exclusive ownership of pathfinding movement for this order.
/datum/ai_holder/proc/walk_order_path(atom/goal, get_to)
	var/turf/goal_turf = get_turf(goal)
	if(!uses_pathfinding() || !goal_turf || goal_turf.z != holder.z)
		QDEL_NULL(order_move_loop)
		return FALSE
	if(!QDELETED(order_move_loop))
		return TRUE
	if(!holder.AICanMove())
		return TRUE

	var/obj/item/card/id/id_card = holder.AIGetID()
	var/list/initial_path = path?.Copy()
	forget_path()
	order_move_loop = GLOB.move_manager.add_to_loop(holder, SSmovement, /datum/move_loop/has_target/jps/ai_order, MOVEMENT_DEFAULT_PRIORITY, NONE, src,
		holder.AIMovementDelay(), INFINITY, goal_turf, strategic_interval, vision_range * 6, get_to,
		id_card?.access, !holder.Allow_Spacemove(), null, TRUE, DIAGONAL_REMOVE_CLUNKY, initial_path)
	return TRUE

/datum/ai_holder/proc/walk_path(atom/goal, get_to = 1, direct_only = FALSE)
	if(QDELETED(holder))
		return AI_MOVEMENT_FAILED
	if(!holder.AICanMove() || world.time < next_movement)
		return AI_MOVEMENT_ON_COOLDOWN

	var/turf/goal_turf = get_turf(goal)
	if(!goal_turf || goal_turf.z != holder.z)
		return AI_MOVEMENT_FAILED
	var/turf/next_step
	if(!direct_only && uses_pathfinding())
		if(!length(path))
			calculate_path(goal, get_to)
		if(length(path))
			next_step = path[1]
		else if(path_request_goal)
			return AI_MOVEMENT_ON_COOLDOWN
	if(!next_step)
		if(get_dist(holder, goal_turf) <= get_to)
			return AI_MOVEMENT_FAILED
		next_step = get_step_towards(holder, goal_turf)

	if(!next_step)
		if(!can_breakthrough || get_dist(holder, goal_turf) <= get_to)
			return AI_MOVEMENT_FAILED
		// A blocked route can leave get_step_to without even a first step.
		next_step = get_step(holder, get_dir(holder, goal_turf))
		if(!next_step)
			return AI_MOVEMENT_FAILED

	return attempt_path_step(next_step)

/datum/ai_holder/proc/attempt_path_step(turf/next_step)
	var/result = holder.AIMove(next_step)
	if(QDELETED(holder))
		return AI_MOVEMENT_FAILED
	if(result == AI_MOVEMENT_SUCCESS)
		next_movement = world.time + holder.AIMovementDelay()
		if(length(path) && get_turf(holder) == next_step)
			path.Cut(1, 2)
		failed_steps = 0
		failed_breakthroughs = 0
		return result

	if(result == AI_MOVEMENT_FAILED)
		if(can_breakthrough)
			var/breakthrough_result = breakthrough(next_step)
			if(QDELETED(holder))
				return AI_MOVEMENT_FAILED
			if(breakthrough_result == AI_ATTACK_SUCCESS)
				failed_steps = 0
				failed_breakthroughs = 0
			if(breakthrough_result != AI_ATTACK_FAILED)
				next_movement = world.time + holder.AIMovementDelay()
				return AI_MOVEMENT_ON_COOLDOWN
			failed_breakthroughs++
		failed_steps++
		if(failed_breakthroughs >= 5)
			give_up_movement()
			failed_breakthroughs = 0
		if(failed_steps >= 3)
			forget_path()
			failed_steps = 0
	return result

/datum/move_loop/has_target/jps/ai_order
	var/datum/pathfind/jps/path_request
	var/turf/path_origin
	var/turf/path_goal
	var/path_minimum_distance

/datum/move_loop/has_target/jps/ai_order/loop_stopped()
	cancel_pathfinding()
	return ..()

/datum/move_loop/has_target/jps/ai_order/Destroy()
	cancel_pathfinding()
	return ..()

/datum/move_loop/has_target/jps/ai_order/proc/cancel_pathfinding()
	if(path_request)
		path_request.on_finish = null
		QDEL_NULL(path_request)
	is_pathing = FALSE

/datum/move_loop/has_target/jps/ai_order/recalculate_path()
	if(is_pathing || !COOLDOWN_FINISHED(src, repath_cooldown))
		return
	path_origin = get_turf(moving)
	path_goal = get_turf(target)
	path_minimum_distance = minimum_distance
	if(!path_origin || !path_goal || path_origin.z != path_goal.z)
		return
	COOLDOWN_START(src, repath_cooldown, repath_delay)
	path_request = SSpathfinder.queue_jps_pathfind(moving, target, max_path_length, minimum_distance, access, simulated_only, avoid, skip_first, diagonal_handling, on_finish_callbacks)
	is_pathing = !!path_request
	if(is_pathing)
		SEND_SIGNAL(src, COMSIG_MOVELOOP_JPS_REPATH)

/datum/move_loop/has_target/jps/ai_order/on_finish_pathing(list/path)
	path_request = null
	return ..(get_turf(moving) == path_origin ? path : null)

/datum/move_loop/has_target/jps/ai_order/move()
	var/datum/ai_holder/ai = extra_info
	if(QDELETED(ai))
		qdel(src)
		return MOVELOOP_NOT_READY
	if(ai.admin_paused || ai.busy || !ai.holder?.thinking_enabled || (ai.holder.client && !ai.autopilot) || !ai.can_act() || !ai.holder.AICanThink() || !ai.holder.AICanMove() || !ai.uses_pathfinding())
		return MOVELOOP_NOT_READY
	if(ai.combat_cover || ai.cover_fire_order || ai.weapon_supply)
		return MOVELOOP_NOT_READY
	var/is_following = ai.stance == AI_STANCE_FOLLOW
	var/turf/goal = get_turf(is_following ? ai.leader : ai.destination)
	minimum_distance = is_following ? ai.follow_distance : ai.min_distance_to_destination
	if(!goal || goal.z != moving.z || get_dist(moving, goal) <= minimum_distance)
		return MOVELOOP_NOT_READY
	// Use the latest goal when the current search and cooldown finish.
	target = goal
	if(is_pathing)
		return MOVELOOP_NOT_READY
	if(!length(movement_path) || goal != path_goal || minimum_distance != path_minimum_distance)
		recalculate_path()
		if(is_pathing)
			return MOVELOOP_NOT_READY
	if(world.time < ai.next_movement)
		return MOVELOOP_NOT_READY
	if(!length(movement_path))
		return ai.walk_path(goal, minimum_distance, direct_only = TRUE) == AI_MOVEMENT_SUCCESS ? MOVELOOP_SUCCESS : MOVELOOP_NOT_READY
	var/turf/next_step = movement_path[1]
	if(!next_step.AIPathSafe(ai.holder))
		movement_path = null
		return MOVELOOP_FAILURE
	var/result = ai.attempt_path_step(next_step)
	if(QDELETED(src))
		return MOVELOOP_NOT_READY
	if(result == AI_MOVEMENT_SUCCESS)
		if(get_turf(moving) == next_step)
			movement_path.Cut(1, 2)
		else
			movement_path = null
		set_delay(ai.holder.AIMovementDelay())
		return MOVELOOP_SUCCESS
	if(result == AI_MOVEMENT_ON_COOLDOWN)
		return MOVELOOP_NOT_READY
	movement_path = null
	return MOVELOOP_FAILURE

/datum/ai_holder/proc/should_go_home()
	if(commanding_spell || !returns_home || !home_turf || stance != AI_STANCE_IDLE)
		return FALSE
	if(holder.z == home_turf.z && get_dist(holder, home_turf) <= max_home_distance)
		return FALSE
	return !home_low_priority || (!leader && !target)

/datum/ai_holder/proc/go_home()
	lose_follow()
	give_destination(home_turf, max_home_distance)

/datum/ai_holder/proc/should_wander()
	return wander && !commanding_spell && stance == AI_STANCE_IDLE && !leader

/datum/ai_holder/proc/handle_wander_movement()
	if(QDELETED(holder) || !holder.AICanMove() || (!wander_when_pulled && length(holder.grabbed_by)))
		return
	if(wander_delay-- > 0)
		return
	wander_delay = base_wander_delay
	var/list/candidates = list()
	for(var/direction in GLOB.cardinals)
		var/turf/step_turf = get_step(holder, direction)
		if(holder.AICanStepTo(step_turf))
			candidates += step_turf
	if(!length(candidates))
		return
	var/turf/chosen_step = pick(candidates)
	holder.face_atom(chosen_step)
	holder.AIMove(chosen_step)
