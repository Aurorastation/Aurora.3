/datum/ai_holder/proc/give_destination(turf/new_destination, min_distance = 1, combat = FALSE)
	if(!istype(new_destination))
		return FALSE
	destination = new_destination
	min_distance_to_destination = min_distance
	set_stance(combat ? AI_STANCE_REPOSITION : AI_STANCE_MOVE)
	return TRUE

/datum/ai_holder/proc/walk_to_destination()
	if(!destination)
		set_stance(stance == AI_STANCE_REPOSITION ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return
	if(holder.z != destination.z || get_dist(holder, destination) <= min_distance_to_destination)
		check_use_ladder()
		destination = null
		forget_path()
		set_stance(stance == AI_STANCE_REPOSITION ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return
	walk_path(destination, min_distance_to_destination)

/datum/ai_holder/proc/walk_path(atom/goal, get_to = 1)
	if(!holder.AICanMove() || world.time < next_movement)
		return AI_MOVEMENT_ON_COOLDOWN

	var/turf/next_step
	if(uses_astar())
		if(!length(path))
			calculate_path(goal, get_to)
		if(length(path))
			next_step = path[1]
		else
			next_step = get_step_to(holder, goal, get_to)
	else
		next_step = get_step_to(holder, goal, get_to)

	if(!next_step)
		return AI_MOVEMENT_FAILED

	var/result = holder.AIMove(next_step)
	if(result == AI_MOVEMENT_SUCCESS)
		next_movement = world.time + holder.AIMovementDelay()
		if(length(path) && get_turf(holder) == next_step)
			path.Cut(1, 2)
		failed_steps = 0
		return result

	if(result == AI_MOVEMENT_FAILED)
		failed_steps++
		if(can_breakthrough)
			if(!breakthrough(next_step))
				failed_breakthroughs++
			else
				failed_breakthroughs = 0
		if(failed_breakthroughs >= 5)
			give_up_movement()
			failed_breakthroughs = 0
		if(failed_steps >= 3)
			forget_path()
			failed_steps = 0
	return result

/datum/ai_holder/proc/should_go_home()
	if(commanding_spell || !returns_home || !home_turf || stance != AI_STANCE_IDLE)
		return FALSE
	if(get_dist(holder, home_turf) <= max_home_distance)
		return FALSE
	return !home_low_priority || (!leader && !target)

/datum/ai_holder/proc/go_home()
	lose_follow()
	give_destination(home_turf, max_home_distance)

/datum/ai_holder/proc/should_wander()
	return wander && !commanding_spell && stance == AI_STANCE_IDLE && !leader

/datum/ai_holder/proc/handle_wander_movement()
	if(!holder.AICanMove() || (!wander_when_pulled && (holder.pulledby || length(holder.grabbed_by))))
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

/datum/ai_holder/proc/check_use_ladder()
	if(!target || can_see_target(target) || intelligence_level < AI_INTELLIGENCE_SMART)
		return FALSE
	var/obj/structure/ladder/ladder = locate() in get_turf(holder)
	if(!ladder || !holder.may_climb_ladders(ladder))
		return FALSE
	var/obj/structure/ladder/target_ladder
	if(target.z > holder.z)
		target_ladder = ladder.target_up
	else if(target.z < holder.z)
		target_ladder = ladder.target_down
	else
		target_ladder = pick(ladder.target_up, ladder.target_down)
	if(!target_ladder)
		return FALSE
	ladder.climbLadder(holder, target_ladder)
	return TRUE
