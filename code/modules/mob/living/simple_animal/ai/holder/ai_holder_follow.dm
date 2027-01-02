/datum/ai_holder/proc/set_leader(mob/living/new_leader)
	return set_follow(new_leader)

/datum/ai_holder/proc/set_follow(mob/living/new_leader, follow_for = 0)
	if(!new_leader)
		lose_follow()
		return FALSE
	if(new_leader != leader)
		forget_path()
	leader = new_leader
	follow_until_time = follow_for ? world.time + follow_for : 0
	set_stance(AI_STANCE_FOLLOW)
	return TRUE

/datum/ai_holder/proc/lose_follow()
	leader = null
	follow_until_time = 0
	give_up_movement()
	if(stance == AI_STANCE_FOLLOW)
		set_stance(AI_STANCE_IDLE)

/datum/ai_holder/proc/should_follow_leader()
	if(QDELETED(leader) || target)
		return FALSE
	if(follow_until_time && world.time > follow_until_time)
		lose_follow()
		return FALSE
	return holder.z != leader.z || get_dist(holder, leader) > follow_distance

/datum/ai_holder/proc/walk_to_leader()
	if(QDELETED(leader) || holder.z != leader.z)
		lose_follow()
		return
	if(follow_until_time && world.time > follow_until_time)
		lose_follow()
		return
	if(holder.z == leader.z && get_dist(holder, leader) <= follow_distance)
		give_up_movement()
		set_stance(AI_STANCE_IDLE)
		return
	if(!walk_order_path(leader, follow_distance))
		walk_path(leader, follow_distance)
