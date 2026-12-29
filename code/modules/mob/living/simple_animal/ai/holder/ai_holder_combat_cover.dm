// Adapted from the CM-SS13 PvE human AI cover scan and take-cover action.
// https://github.com/cmss13-devs/cmss13-pve/blob/bd1277f17e78a284adf926b293069159ce29ebdb/code/modules/mob/living/carbon/human/ai/brain/ai_brain_cover.dm

/datum/ai_holder/proc/can_seek_combat_cover(atom/attacker)
	if(!seeks_cover || QDELETED(holder) || QDELETED(attacker) || !uses_pathfinding() || get_intelligence_level() < min_cover_intelligence)
		return FALSE
	if(target != attacker || stand_ground || commanding_spell || combat_cover || cover_fire_order || world.time < next_cover_search || (holder.client && !autopilot))
		return FALSE
	return holder.AICanMove() && holder.AICheckRangedAttack(attacker)

/datum/ai_holder/proc/seek_combat_cover(obj/projectile/shot)
	set waitfor = FALSE
	if(QDELETED(shot) || QDELETED(holder))
		return
	if(combat_cover && holder.loc == combat_cover && shot.firer == target)
		cover_until = world.time
		return
	if(!can_seek_combat_cover(shot.firer))
		return
	var/turf/origin = holder.loc
	var/turf/shot_origin = shot.starting
	if(!istype(origin) || !shot_origin || shot_origin.z != origin.z || get_dist(origin, shot_origin) > vision_range * 2)
		return

	var/list/tanks = list()
	for(var/obj/structure/reagent_dispensers/fueltank/tank in range(10, origin))
		if(tank.reagents?.total_volume > 50)
			tanks += tank

	var/atom/attacker = shot.firer
	var/pierce_flags = shot.projectile_phasing
	if(shot.penetrating > shot.pierces)
		pierce_flags |= shot.projectile_piercing
	var/projectile_pass_flags = shot.pass_flags
	var/list/cover_scores = list()
	select_combat_cover(attacker, shot_origin, pierce_flags, projectile_pass_flags, tanks, cover_scores)
	if(QDELETED(src) || QDELETED(holder) || QDELETED(attacker))
		return
	for(var/mob/living/ally in range(2, origin))
		if(!QDELETED(holder) && ally != holder && holder.AIIsAlly(ally) && ally.ai_holder?.can_seek_combat_cover(attacker))
			ally.ai_holder.select_combat_cover(attacker, shot_origin, pierce_flags, projectile_pass_flags, tanks, cover_scores)

/datum/ai_holder/proc/select_combat_cover(atom/attacker, turf/shot_origin, pierce_flags, projectile_pass_flags, list/tanks, list/cover_scores)
	next_cover_search = world.time + 10 SECONDS
	var/turf/origin = holder.loc
	var/turf/previous_destination = destination
	if(!istype(origin) || should_flee())
		return
	var/best_score = combat_cover_score(origin, shot_origin, pierce_flags, projectile_pass_flags, tanks, cover_scores)
	var/turf/best_tile
	var/list/best_path
	for(var/turf/candidate in range(4, origin))
		if(candidate == origin || !candidate.AIPathSafe(holder))
			continue
		if(locate(/mob/living) in candidate)
			continue
		var/score = combat_cover_score(candidate, shot_origin, pierce_flags, projectile_pass_flags, tanks, cover_scores)
		if(score - get_dist(origin, candidate) <= best_score)
			continue
		var/list/route = get_path(candidate, 0, 6)
		if(QDELETED(src) || QDELETED(holder) || QDELETED(attacker) || holder.loc != origin || target != attacker || destination != previous_destination || commanding_spell || stand_ground || combat_cover || cover_fire_order || (holder.client && !autopilot) || !holder.AICanMove() || !holder.AICheckRangedAttack(attacker) || should_flee())
			return
		if(!length(route) || score - length(route) <= best_score)
			continue
		for(var/turf/step_turf as anything in route)
			if(!step_turf.AIPathSafe(holder))
				route = null
				break
		if(!route)
			continue
		best_score = score - length(route)
		best_tile = candidate
		best_path = route

	if(best_tile && give_destination(best_tile, 0, TRUE))
		combat_cover = best_tile
		cover_until = world.time + 6 SECONDS
		path = best_path
		// Reserve this tile for this search so responding allies spread out.
		cover_scores[best_tile] = -INFINITY
		request_covering_fire()

/datum/ai_holder/proc/combat_cover_score(turf/candidate, turf/shot_origin, pierce_flags, projectile_pass_flags, list/tanks, list/cover_scores)
	if(candidate in cover_scores)
		return cover_scores[candidate]

	// Projectile collision procs can damage scenery. Estimate interception without firing a test shot.
	var/protection = 0
	var/turf/previous
	for(var/turf/tile as anything in get_line(shot_origin, candidate))
		if(!previous)
			previous = tile
			continue
		if(tile.density && !(pierce_flags & tile.pass_flags_self))
			protection = 90
			break
		for(var/obj/structure/obstacle in tile)
			if(pierce_flags & obstacle.pass_flags_self)
				continue
			if(istype(obstacle, /obj/structure/barricade) && get_dist(shot_origin, tile) > 1)
				var/obj/structure/barricade/barricade = obstacle
				protection = max(protection, barricade.get_coverage() / 2)
			else if(istype(obstacle, /obj/structure/table))
				var/obj/structure/table/table = obstacle
				protection = max(protection, table.projectile_cover_chance(shot_origin, previous, candidate))
			else if(istype(obstacle, /obj/structure/machinery/door) && !istype(obstacle, /obj/structure/machinery/door/window) && obstacle.density)
				if(obstacle.opacity || !(projectile_pass_flags & PASSGLASS))
					protection = 90
			else if(istype(obstacle, /obj/structure/reagent_dispensers/fueltank) && obstacle.density)
				protection = max(protection, 60)
		previous = tile

	var/score = protection
	for(var/obj/structure/reagent_dispensers/fueltank/tank as anything in tanks)
		var/volume = tank.reagents.total_volume
		var/hazard_radius = volume > 500 ? 4 : (volume > 100 ? 3 : 2)
		if(get_dist(candidate, tank) <= hazard_radius)
			// A full tank's blast risk alone outweighs even solid cover.
			score -= volume > 500 ? 120 : (volume > 100 ? 80 : 45)

	cover_scores[candidate] = score
	return score

/datum/ai_holder/proc/handle_combat_cover()
	if(!combat_cover)
		return FALSE
	if(stance != AI_STANCE_REPOSITION || destination != combat_cover || commanding_spell)
		combat_cover = null
		return FALSE
	if(!target || world.time >= cover_until || should_flee())
		combat_cover = null
		give_up_movement()
		set_stance(target ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return TRUE
	if(holder.loc != combat_cover)
		if(walk_path(combat_cover, 0) == AI_MOVEMENT_FAILED)
			cover_until = world.time
		return TRUE

	cover_until = min(cover_until, world.time + 2 SECONDS)
	if(can_attack(target) && holder.AICheckRangedAttack(target) && get_dist(holder, target) <= max_range(target) && (!firing_lanes || test_projectile_safety(target)))
		ranged_attack(target)
	return TRUE

/// Short-lived order to hold a firing position while one ally moves into cover.
/datum/ai_cover_fire_order
	var/datum/weakref/moving_ally
	var/turf/landing
	var/expires_at

/datum/ai_cover_fire_order/New(datum/ai_holder/mover, turf/destination)
	moving_ally = WEAKREF(mover)
	landing = destination
	expires_at = world.time + 3 SECONDS
	return ..()

/datum/ai_cover_fire_order/proc/can_fire(datum/ai_holder/shooter, atom/target)
	if(QDELETED(shooter?.holder) || shooter.cover_fire_order != src || world.time >= expires_at || QDELETED(target))
		return FALSE
	var/datum/ai_holder/mover = moving_ally?.resolve()
	if(QDELETED(mover?.holder) || mover.stance != AI_STANCE_REPOSITION || mover.destination != landing || mover.combat_cover != landing)
		return FALSE
	return mover.holder.loc != landing && mover.target == target && shooter.target == target && shooter.can_attack(target) && !shooter.commanding_spell && shooter.holder.AICanCoverFire(target) && get_dist(shooter.holder, target) <= shooter.max_range(target)

/datum/ai_holder/proc/request_covering_fire()
	if(QDELETED(holder) || QDELETED(target))
		return
	for(var/mob/living/ally in view(vision_range, holder))
		if(ally == holder || ally.client || !holder.AIIsAlly(ally))
			continue
		var/datum/ai_holder/shooter = ally.ai_holder
aw		if(!shooter?.seeks_cover || shooter.target != target || shooter.cover_fire_order || shooter.combat_cover || shooter.commanding_spell)
			continue
		if(shooter.stance != AI_STANCE_FIGHT && shooter.stance != AI_STANCE_APPROACH)
			continue
		if(!shooter.can_act() || !shooter.can_attack(target) || !ally.AICanCoverFire(target) || get_dist(ally, target) > shooter.max_range(target) || !ally.AICheckFire(target, TRUE))
			continue
		shooter.cover_fire_order = new(src, combat_cover)
		return

/datum/ai_holder/proc/handle_covering_fire()
	if(!cover_fire_order)
		return FALSE
	if(!cover_fire_order.can_fire(src, target) || is_disabled() || should_flee() || !holder.AICheckFire(target, TRUE))
		cover_fire_order = null
		return FALSE
	ranged_attack(target)
	return TRUE
