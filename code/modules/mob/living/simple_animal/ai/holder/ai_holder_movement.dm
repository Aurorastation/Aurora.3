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
		if(!z_path_goal)
			check_use_ladder()
		if(QDELETED(holder))
			return
		destination = null
		forget_path()
		set_stance(stance == AI_STANCE_REPOSITION ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return
	if(walk_path(destination, min_distance_to_destination) == AI_MOVEMENT_FAILED && !QDELETED(holder) && holder.z != destination?.z && !length(path))
		give_up_movement()

/datum/ai_holder/proc/walk_path(atom/goal, get_to = 1)
	if(QDELETED(holder))
		return AI_MOVEMENT_FAILED
	if(!holder.AICanMove() || world.time < next_movement)
		return AI_MOVEMENT_ON_COOLDOWN

	var/turf/goal_turf = get_turf(goal)
	if(!goal_turf)
		return AI_MOVEMENT_FAILED
	var/cross_deck = holder.z != goal_turf.z
	if(cross_deck && !holder.AICanPathAcrossZ())
		return AI_MOVEMENT_FAILED
	if((cross_deck && z_path_goal?.z != goal_turf.z) || (!cross_deck && z_path_goal && z_path_goal != goal_turf))
		forget_path()

	var/turf/next_step
	if(uses_astar() || cross_deck || z_path_goal)
		if(!length(path))
			calculate_path(goal, get_to)
		if(length(path))
			next_step = path[1]
		else if(cross_deck)
			next_movement = world.time + strategic_interval
			return AI_MOVEMENT_FAILED
	if(!next_step)
		next_step = get_step_to(holder, goal, get_to)

	if(!next_step)
		if(!can_breakthrough || holder.z != goal_turf.z || get_dist(holder, goal_turf) <= get_to)
			return AI_MOVEMENT_FAILED
		// A blocked route can leave get_step_to without even a first step.
		next_step = get_step(holder, get_dir(holder, goal_turf))
		if(!next_step)
			return AI_MOVEMENT_FAILED

	var/vertical_step = holder.z != next_step.z
	var/result = vertical_step ? move_between_decks(next_step) : holder.AIMove(next_step)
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
		if(vertical_step)
			forget_path()
			z_path_avoid = next_step
			next_movement = world.time + strategic_interval
			return AI_MOVEMENT_ON_COOLDOWN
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

/datum/ai_holder/proc/move_between_decks(turf/landing)
	var/turf/origin = holder.loc
	if(!istype(origin) || !landing.AIPathSafe(holder))
		return AI_MOVEMENT_FAILED
	var/obj/structure/ladder/ladder = origin.AIPathLadderTo(landing)
	if(ladder && holder.may_climb_ladders(ladder))
		var/obj/structure/ladder/other = landing.z > origin.z ? ladder.target_up : ladder.target_down
		ladder.climbLadder(holder, other)
	else
		var/obj/structure/stairs/stairs = origin.AIPathStairsTo(landing)
		if(stairs && landing.Enter(holder, origin))
			stairs.move_on_stairs(holder, landing)
	return holder?.loc == landing ? AI_MOVEMENT_SUCCESS : AI_MOVEMENT_FAILED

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
	if(QDELETED(holder) || !holder.AICanMove() || (!wander_when_pulled && (holder.pulledby || length(holder.grabbed_by))))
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
	if(QDELETED(holder) || !holder.AICanMove() || !target || can_see_target(target) || get_intelligence_level() < AI_INTELLIGENCE_SMART)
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
