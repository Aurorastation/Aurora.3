/datum/ai_holder/proc/build_faction_friends()
	faction_friends.Cut()
	for(var/mob/living/candidate in GLOB.living_mob_list)
		if(candidate != holder && candidate.ai_holder && holder.AIIsAlly(candidate))
			faction_friends |= candidate

/datum/ai_holder/proc/request_help(atom/attacker = target)
	if(commanding_spell)
		return
	if(!cooperative || !attacker || world.time < last_help_request + help_cooldown)
		return
	last_help_request = world.time
	build_faction_friends()
	for(var/mob/living/friend as anything in faction_friends)
		if(QDELETED(friend) || friend.z != holder.z || get_dist(holder, friend) > call_distance)
			continue
		if(friend.client && call_players)
			to_chat(friend, SPAN_DANGER("\The [holder] [called_player_message]"))
		else
			friend.ai_holder?.help_requested(holder, attacker)

/datum/ai_holder/proc/help_requested(mob/living/friend, atom/attacker)
	if(commanding_spell)
		return
	if(!cooperative || stance == AI_STANCE_SLEEP || (stance in AI_STANCES_COMBAT) || !can_act())
		return
	if(target || !holder.AIIsAlly(friend))
		return
	if(!attacker)
		attacker = friend.ai_holder?.target
	if(attacker && !can_attack(attacker, FALSE))
		return
	if(attacker && get_dist(holder, friend) <= vision_range && can_see_target(attacker))
		last_conflict_time = world.time
		give_target(attacker, TRUE)
		return
	if(attacker)
		add_attacker(attacker)
	set_follow(friend, 10 SECONDS)
