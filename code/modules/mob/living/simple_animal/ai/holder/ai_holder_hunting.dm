// Adapted from Nebula's passive hunter controller.
/datum/ai_holder/simple_animal/passive/hunter
	use_pathfinding = TRUE
	can_breakthrough = FALSE
	flee_when_outmatched = TRUE
	/// Mob types this predator considers prey.
	var/list/prey_types
	/// The prey list takes precedence over size and faction checks for this predator.
	var/prey_types_override_size_and_faction = FALSE
	var/datum/weakref/hunt_target
	var/turf/hunt_path_goal
	var/next_hunt = 0
	var/hunt_range = 7
	/// Enables nearby members with the same hunter profile and faction to join a hunt.
	var/hunts_in_pack = FALSE
	/// Allows feeding on found prey carcasses and defeated combat targets.
	var/scavenges = FALSE
	/// Radius from home in which this predator warns off intruders. Zero disables territorial defense.
	var/territory_radius = 0
	var/datum/weakref/territorial_target

/datum/ai_holder/simple_animal/passive/hunter/proc/can_hunt(mob/living/simple_animal/prey)
	if(!istype(prey) || QDELETED(prey) || prey == holder || !isturf(prey.loc) || !prey_types || !is_type_in_list(prey, prey_types))
		return FALSE
	if(prey.isSynthetic() || (prey.key && !prey.client && prey.stat != DEAD))
		return FALSE
	if(!prey_types_override_size_and_faction && (holder.AIIsAlly(prey) || prey.mob_size >= holder.mob_size))
		return FALSE
	return can_see_target(prey, hunt_range)

/datum/ai_holder/simple_animal/passive/hunter/proc/can_start_hunt()
	if(QDELETED(holder) || stance != AI_STANCE_IDLE || target || leader || destination || hunt_target || commanding_spell || world.time < next_hunt)
		return FALSE
	return (!holder.client || autopilot) && isturf(holder.loc) && can_act() && holder.AICanMove()

/datum/ai_holder/simple_animal/passive/hunter/proc/start_hunt(mob/living/simple_animal/prey)
	hunt_target = WEAKREF(prey)
	forget_path()

/datum/ai_holder/simple_animal/passive/hunter/proc/end_hunt(delay = 3 SECONDS)
	if(!hunt_target)
		return
	var/atom/prey = hunt_target.resolve()
	hunt_target = null
	hunt_path_goal = null
	next_hunt = world.time + delay
	forget_path()
	if(!target)
		holder?.AITargetChanged(prey, null, FALSE)

/datum/ai_holder/simple_animal/passive/hunter/should_wander()
	return !hunt_target && ..()

/datum/ai_holder/simple_animal/passive/hunter/should_go_home()
	return !hunt_target && ..()

/datum/ai_holder/simple_animal/passive/hunter/special_flee_check()
	// A conscious opponent alone doesn't make a hunter retreat.
	return FALSE

/datum/ai_holder/simple_animal/passive/hunter/handle_alert()
	if(target && territorial_target?.resolve() == target && can_attack(target) && should_flee())
		stand_down()
		set_stance(AI_STANCE_FLEE)
		flee_from_target()
		return
	return ..()

/datum/ai_holder/simple_animal/passive/hunter/get_outmatched_threshold()
	if(!hunts_in_pack || !target)
		return ..()

	var/pack_size = 1
	for(var/mob/living/ally in view(4, holder))
		if(ally == holder || !holder.AIIsAlly(ally) || !ally.AICanThink() || !ally.AICanMove())
			continue
		var/datum/ai_holder/simple_animal/passive/hunter/packmate = ally.ai_holder
		if(!istype(packmate) || packmate.type != type || !packmate.hunts_in_pack || packmate.target != target)
			continue
		if(packmate.stance in list(AI_STANCE_ALERT, AI_STANCE_APPROACH, AI_STANCE_FIGHT))
			pack_size++
	return ..() * pack_size

/datum/ai_holder/simple_animal/passive/hunter/on_attacked(atom/attacker)
	end_hunt()
	if(stance == AI_STANCE_ALERT && target == attacker && territorial_target?.resolve() == attacker)
		threatening = FALSE
		set_stance(within_range(attacker) ? AI_STANCE_FIGHT : AI_STANCE_APPROACH)
	return ..()

/datum/ai_holder/simple_animal/passive/hunter/request_help(atom/attacker = target)
	if(stance == AI_STANCE_ALERT && territorial_target)
		return
	return ..()

/datum/ai_holder/simple_animal/passive/hunter/handle_special_strategical()
	if(QDELETED(holder) || stance != AI_STANCE_IDLE || target || commanding_spell || is_disabled() || !isturf(holder.loc))
		return
	if(territory_radius && home_turf)
		for(var/mob/living/carbon/human/intruder in view(vision_range, holder))
			if(intruder.z != home_turf.z || get_dist(intruder, home_turf) > territory_radius || !can_attack(intruder))
				continue
			end_hunt()
			if(give_target(intruder))
				territorial_target = WEAKREF(intruder)
			return
	if(!can_start_hunt())
		return
	next_hunt = world.time + 3 SECONDS
	var/mob/living/simple_animal/nearest_prey
	var/mob/living/simple_animal/nearest_carcass
	var/nearest_distance = INFINITY
	var/nearest_carcass_distance = INFINITY
	for(var/mob/living/simple_animal/prey in view(hunt_range, holder))
		if(!can_hunt(prey))
			continue
		var/distance = get_dist(holder, prey)
		if(prey.stat == DEAD)
			if(scavenges && !prey.mind && !prey.key && distance < nearest_carcass_distance)
				nearest_carcass = prey
				nearest_carcass_distance = distance
		else if(distance < nearest_distance)
			nearest_prey = prey
			nearest_distance = distance
	if(nearest_carcass)
		start_hunt(nearest_carcass)
		return
	if(!nearest_prey)
		return
	start_hunt(nearest_prey)
	if(hunts_in_pack)
		for(var/mob/living/ally in view(4, holder))
			if(ally == holder || !holder.faction || ally.faction != holder.faction)
				continue
			var/datum/ai_holder/simple_animal/passive/hunter/packmate = ally.ai_holder
			if(istype(packmate) && packmate.type == type && packmate.hunts_in_pack && packmate.can_start_hunt() && packmate.can_hunt(nearest_prey))
				packmate.start_hunt(nearest_prey)

/datum/ai_holder/simple_animal/passive/hunter/handle_special_tactic()
	if(QDELETED(holder))
		return
	var/mob/living/defeated_target = target
	if(scavenges && istype(defeated_target) && !QDELETED(defeated_target) && defeated_target.stat == DEAD && (stance == AI_STANCE_FIGHT || stance == AI_STANCE_APPROACH) && holder.AICanMove() && isturf(defeated_target.loc) && holder.Adjacent(defeated_target) && !defeated_target.isSynthetic())
		next_hunt = max(next_hunt, world.time + rand(15 MINUTES, 30 MINUTES))
		feed_on_corpse(defeated_target)
		remove_target(FALSE)
		return
	if(territorial_target)
		var/atom/intruder = territorial_target.resolve()
		if(!target || target != intruder)
			territorial_target = null
		else if(!home_turf || target.z != home_turf.z || get_dist(target, home_turf) > territory_radius || !can_see_target(target))
			territorial_target = null
			remove_target(FALSE)
			return
	if(!hunt_target)
		return
	var/mob/living/simple_animal/prey = hunt_target.resolve()
	if(stance != AI_STANCE_IDLE || target || leader || destination || commanding_spell || !holder.AICanMove() || !can_hunt(prey))
		end_hunt()
		return
	if(prey.stat != DEAD && get_dist(holder, prey) <= 2)
		var/datum/ai_holder/simple_animal/passive/prey/prey_ai = prey.ai_holder
		if(istype(prey_ai))
			prey_ai.notice_predator(holder)
			if(QDELETED(holder))
				return
	if(!holder.Adjacent(prey))
		var/turf/prey_turf = get_turf(prey)
		if(hunt_path_goal != prey_turf)
			forget_path()
			hunt_path_goal = prey_turf
		if(walk_path(prey, 1) == AI_MOVEMENT_FAILED && !QDELETED(holder))
			end_hunt()
		return
	if(prey.stat != DEAD)
		attack_prey(prey)
	if(QDELETED(holder))
		return
	if(QDELETED(prey))
		end_hunt()
	else if(prey.stat == DEAD)
		finish_hunt(prey)

/datum/ai_holder/simple_animal/passive/hunter/proc/attack_prey(mob/living/simple_animal/prey)
	holder.AIMeleeAttack(prey)

/datum/ai_holder/simple_animal/passive/hunter/proc/finish_hunt(mob/living/simple_animal/prey)
	end_hunt(rand(15 MINUTES, 30 MINUTES))
	if(prey.mind || prey.key)
		return
	feed_on_corpse(prey)
	qdel(prey)

/datum/ai_holder/simple_animal/passive/hunter/proc/feed_on_corpse(mob/living/corpse)
	holder.visible_message(SPAN_WARNING("\The [holder] feeds on \the [corpse]."))
	holder.adjustNutritionLoss(-5 * corpse.maxhealth)

/datum/ai_holder/simple_animal/passive/prey/proc/notice_predator(mob/living/predator)
	if(QDELETED(holder) || holder.client || target || stance != AI_STANCE_IDLE || commanding_spell || !can_act() || !can_attack(predator))
		return
	if(give_target(predator, TRUE))
		feared_predator = WEAKREF(predator)
		set_stance(AI_STANCE_FLEE)

/datum/ai_holder/simple_animal/passive/prey/flee_from_target()
	if(feared_predator)
		var/mob/living/predator = feared_predator.resolve()
		if(target == predator && !can_see_target(predator))
			feared_predator = null
			remove_target(FALSE)
			return
		if(target != predator)
			feared_predator = null
	return ..()
