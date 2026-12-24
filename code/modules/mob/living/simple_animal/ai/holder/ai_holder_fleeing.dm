/datum/ai_holder/proc/should_flee(force = FALSE)
	if(holder.AIShouldNeverFlee())
		return FALSE
	if(force)
		return TRUE
	if(!can_flee || !target)
		return FALSE
	if(special_flee_check())
		return TRUE
	if(!hostile && !retaliate)
		return TRUE
	if(flee_when_dying && holder.health / holder.maxhealth <= dying_threshold)
		return TRUE
	return flee_when_outmatched && holder.AIThreatLevel() >= get_outmatched_threshold()

/datum/ai_holder/proc/get_outmatched_threshold()
	return outmatched_threshold

/datum/ai_holder/proc/special_flee_check()
	return holder.AIShouldSpecialFlee(target)

/datum/ai_holder/proc/flee_from_target()
	if(!target || !can_attack(target, FALSE) || (!should_flee() && (hostile || retaliate)))
		remove_target()
		return
	if(world.time < next_movement)
		return
	if(length(say_list?.say_retreat))
		delayed_say(pick(say_list.say_retreat), null)
	var/turf/escape_turf = get_step_away(holder, target, vision_range)
	if(escape_turf && holder.AIMove(escape_turf) == AI_MOVEMENT_SUCCESS)
		next_movement = world.time + holder.AIMovementDelay()
