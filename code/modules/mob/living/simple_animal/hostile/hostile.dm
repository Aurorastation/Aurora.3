ABSTRACT_TYPE(/mob/living/simple_animal/hostile)
	faction = "hostile"
	ai_holder_type = /datum/ai_holder/simple_animal/hostile
	var/stance = HOSTILE_STANCE_IDLE	//Used to determine behavior

	/**
	 * This is (generally?) set by `/FindTarget()` when a target to attack is found
	 *
	 * **The only way you should ever set this is by calling `set_last_found_target()`**,
	 * **and the only way you should ever clear this is by calling `unset_last_found_target()`**
	 *
	 * Despite being typed as an atom, this can ever be only a /mob, /turf or /obj
	 */
	var/atom/last_found_target

	var/belongs_to_station = FALSE
	var/attack_same = 0
	var/ranged = 0
	var/rapid = 0
	var/ranged_attack_range = 6
	var/projectiletype
	var/projectilesound
	var/casingtype
	/// Optional carried gun. When configured, the mob uses its actual ammunition.
	var/obj/item/gun/projectile/npc_firearm_type
	var/npc_starting_spare_magazines = 0
	/// Replenish the gun's default magazine after carried spares run out.
	var/npc_unlimited_ammo = FALSE
	var/npc_reload_delay = 2 SECONDS
	var/obj/item/gun/projectile/npc_firearm
	var/npc_reloading = FALSE
	var/attack_delay = DEFAULT_ATTACK_COOLDOWN
	var/list/friends = list()
	var/break_stuff_probability = 10
	stop_automated_movement_when_pulled = 0
	attacktext = "hits"
	var/destroy_surroundings = 1
	a_intent = I_HURT
	hunger_enabled = 0//Until automated eating mechanics are enabled, disable hunger for hostile mobs
	var/obj/effect/landmark/mob_waypoint/target_waypoint = null // The waypoint mobs that are spawned by mapped in spawners move to

	// Vars to help find targets
	var/list/targets = list()
	var/attacked_times = 0
	var/list/target_type_validator_map = list()
	var/list/tolerated_types = list()
	var/attack_emote = "stares menacingly at"

	var/smart_ranged = FALSE // This makes ranged mob check for friendly fire and obstacles
	var/hostile_nameable = FALSE //If we can rename this hostile mob. Mostly to prevent repeat checks with guard dogs and hostile/retaliate farm animals

	// actions measured in deciseconds
	var/hostile_time_between_attacks = 10
	var/hostile_last_attack = 0

/mob/living/simple_animal/hostile/proc/get_hostile_attack_delay()
	return hostile_time_between_attacks

/mob/living/simple_animal/hostile/Initialize()
	. = ..()
	setup_target_type_validators()
	if(npc_firearm_type)
		npc_firearm = new npc_firearm_type(src)
		var/magazine_type = npc_firearm.magazine_type
		if(ispath(magazine_type, /obj/item/ammo_magazine))
			for(var/index in 1 to npc_starting_spare_magazines)
				new magazine_type(src)

/mob/living/simple_animal/hostile/IsAdvancedToolUser()
	return !!npc_firearm_type || ..()

/mob/living/simple_animal/hostile/death(gibbed, deathmessage = "dies!")
	var/turf/drop_turf = get_turf(src)
	if(npc_firearm_type && drop_turf)
		if(npc_firearm?.loc == src)
			npc_firearm.forceMove(drop_turf)
		for(var/obj/item/ammo_magazine/magazine in contents)
			magazine.forceMove(drop_turf)
		for(var/obj/item/ammo_casing/casing in contents)
			casing.forceMove(drop_turf)
	return ..()

/mob/living/simple_animal/hostile/Destroy()
	npc_firearm = null
	GLOB.move_manager.stop_looping(src)
	unset_last_found_target()
	friends.Cut()
	target_waypoint = null
	targets.Cut()
	target_type_validator_map.Cut()
	tolerated_types.Cut()
	return ..()

/mob/living/simple_animal/hostile/proc/setup_target_type_validators()
	target_type_validator_map[/mob/living] = CALLBACK(src, PROC_REF(validator_living))
	target_type_validator_map[/obj/structure/machinery/bot] = CALLBACK(src, PROC_REF(validator_bot))
	target_type_validator_map[/obj/structure/machinery/porta_turret] = CALLBACK(src, PROC_REF(validator_turret))

/mob/living/simple_animal/hostile/can_name(var/mob/living/M)
	if(!hostile_nameable)
		to_chat(M, SPAN_WARNING("\The [src] cannot be renamed."))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/proc/FindTarget()
	if(!faction) //No faction, no reason to attack anybody.
		return null

	// Reduce spam for when you put 20 rogue maint drones in a box.
	if(!isturf(loc) && prob(33))
		return null

	var/atom/T = null
	var/target_range = INFINITY
	for (var/atom/A in targets)
		if(A == src || QDELING(A)) //Avoid targeting ourself, and targets that are being GC'd
			continue
		if(ismob(A)) //Don't target mobs with keys that have logged out.
			var/mob/M = A
			if(M.key && !M.client)
				continue
		if(isliving(A))
			var/mob/living/M = A
			if(M.paralysis)
				continue
		if(!isturf(A.loc))
			A = A.loc
		var/datum/callback/cb = null
		for (var/type in target_type_validator_map)
			if (istype(A, type))
				cb = target_type_validator_map[type]
				break

		if (!cb)
			continue
		else if (!istype(cb) || cb.Invoke(A, T))
			var/range_to_atom = get_dist(src, A)
			if(range_to_atom < target_range)
				T = A
				target_range = range_to_atom

	stop_automated_movement = 0

	if (T != last_found_target)
		set_last_found_target(T)
		FoundTarget()
		if(isliving(T))
			visible_message(SPAN_WARNING("\The [src] [attack_emote] [T]."))
			if(istype(T, /mob/living/simple_animal/hostile))
				var/mob/living/simple_animal/hostile/H = T
				H.being_targeted(src)
	if(!isnull(T))
		change_stance(HOSTILE_STANCE_ATTACK)
	return T

// This proc is used when one hostile mob targets another hostile mob.
/mob/living/simple_animal/hostile/proc/being_targeted(var/mob/living/simple_animal/hostile/H)
	if(has_AI())
		ai_holder.give_target(H, TRUE)
		return
	if(!H || last_found_target == H)
		return
	set_last_found_target(H)
	FoundTarget()
	change_stance(HOSTILE_STANCE_ATTACKING)
	visible_message(SPAN_WARNING("\The [src] gets taunted by \the [H] and begins to retaliate!"))

/mob/living/simple_animal/hostile/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(ai_holder && ismob(hitting_projectile.firer))
		ai_holder.react_to_attack(hitting_projectile.firer)
		ai_holder?.seek_combat_cover(hitting_projectile)
		return .

	if (ismob(hitting_projectile.firer) && last_found_target != hitting_projectile.firer)
		set_last_found_target(hitting_projectile.firer)
		change_stance(HOSTILE_STANCE_ATTACK)

/mob/living/simple_animal/hostile/handle_attack_by(var/mob/user)
	..()
	if(ai_holder)
		return
	if(last_found_target != user)
		set_last_found_target(user)
		change_stance(HOSTILE_STANCE_ATTACK)

/mob/living/simple_animal/hostile/hitby(atom/movable/hitting_atom, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	..()
	if(ai_holder && ismob(throwingdatum?.thrower?.resolve()))
		ai_holder.react_to_attack(throwingdatum.thrower.resolve())
		return
	if(isobj(hitting_atom))
		if((last_found_target != throwingdatum?.thrower?.resolve()) && ismob(throwingdatum?.thrower?.resolve()))
			var/atom/tmp_target_mob = throwingdatum.thrower.resolve()
			if(!QDELETED(tmp_target_mob))
				set_last_found_target(tmp_target_mob)
			change_stance(HOSTILE_STANCE_ATTACK)

/mob/living/simple_animal/hostile/attack_generic(mob/user, damage, attack_message, environment_smash, armor_penetration, attack_flags, damage_type)
	. = ..()
	if(ai_holder)
		ai_holder.react_to_attack(user)
		return
	if(last_found_target != user)
		set_last_found_target(user)
		change_stance(HOSTILE_STANCE_ATTACK)

/mob/living/simple_animal/hostile/attack_hand(mob/living/carbon/human/M as mob)
	..()
	if(ai_holder)
		return
	if(last_found_target != M)
		set_last_found_target(M)
		change_stance(HOSTILE_STANCE_ATTACK)

//This proc is called after a target is acquired
/mob/living/simple_animal/hostile/proc/FoundTarget()
	return

/mob/living/simple_animal/hostile/proc/see_target(atom/target)
	SHOULD_NOT_SLEEP(TRUE)

	if(!target)
		stack_trace("see_target() called with null target!")
		return FALSE

	return is_in_sight(src, target)

/mob/living/simple_animal/hostile/proc/MoveToTarget()
	stop_automated_movement = 1

	//If the target doesn't exist, is not attackable or we can't see it, lose it and bail
	if(QDELETED(last_found_target) || SA_attackable(last_found_target) || !see_target(last_found_target))
		LoseTarget()
		return

	if(last_found_target in targets)
		if(ranged)
			if(get_dist(src, last_found_target) <= ranged_attack_range)
				GLOB.move_manager.stop_looping(src)
				OpenFire(last_found_target)
			else
				GLOB.move_manager.move_to(src, last_found_target, 6, speed)
		else
			change_stance(HOSTILE_STANCE_ATTACKING)
			GLOB.move_manager.move_to(src, last_found_target, 1, speed)

/**
 * Attack the mob set in `target_mob`
 *
 * If the attack cannot be performed, return FALSE, otherwise return TRUE
 *
 * "Cannot be performed" means that the mob isn't attackable, not that eg. it parried the attack, whatever
 * happens to the attack itself isn't our concern, if we can reach and wack it is
 */
/mob/living/simple_animal/hostile/proc/AttackTarget()
	. = FALSE //We return FALSE by default
	stop_automated_movement = 1
	if(QDELETED(last_found_target) || SA_attackable(last_found_target) || !see_target(last_found_target))
		LoseTarget()
		return

	if(ismob(last_found_target)) //target_mob is not in fact always a mob
		var/mob/mob_target = last_found_target
		if(mob_target.key && !mob_target.client)
			LoseTarget()
			return

	if(!(last_found_target in targets))
		LoseTarget()
		return

	if(ON_ATTACK_COOLDOWN(src))
		return

	if(get_dist(src, last_found_target) <= 1)	//Attacking
		AttackingTarget()
		attacked_times += 1
		hostile_last_attack = world.time
		return TRUE //We have attacked, so return TRUE

/mob/living/simple_animal/hostile/proc/on_attack_mob(var/mob/hit_mob, var/obj/item/organ/external/limb)
	if(isliving(hit_mob) && istype(limb))
		limb.add_autopsy_data("Mauling by [src.name]")

/mob/living/simple_animal/hostile/proc/AttackingTarget()
	if(QDELETED(last_found_target) || !see_target(last_found_target) || last_found_target.IsObscured())
		LoseTarget()
		return
	var/distance = get_dist(src, last_found_target)
	if(distance > melee_reach || (distance <= 1 && !Adjacent(last_found_target)))
		LoseTarget()
		return

	if(!canmove)
		return

	setClickCooldown(attack_delay)

	for(var/obj/item/grab/G as anything in grabbed_by)
		if(G.has_grab_flags(GRAB_RESTRAINS))
			visible_message(SPAN_WARNING("\The [G.grabber] restrains \the [src] from attacking!"))
			resist_grab()
			return
	var/atom/target
	if(isliving(last_found_target))
		var/mob/living/L = last_found_target
		if(L.paralysis && !ai_holder?.mauling)
			return
		on_attack_mob(L, L.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, environment_smash, armor_penetration, attack_flags, damage_type))
		target = L
	else if(istype(last_found_target, /obj/structure/machinery/bot))
		var/obj/structure/machinery/bot/B = last_found_target
		B.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext)
		target = B
	else if(istype(last_found_target, /obj/structure/machinery/porta_turret))
		var/obj/structure/machinery/porta_turret/T = last_found_target
		if(!T.raising && !T.raised)
			return
		face_atom(T)
		src.do_attack_animation(T)
		T.add_damage(max(melee_damage_lower, melee_damage_upper) / 2, armor_penetration = armor_penetration)
		visible_message(SPAN_DANGER("\The [src] [attacktext] \the [T]!"))
		return T // no need to take a step back here
	if(loc && attack_sound)
		playsound(loc, attack_sound, 50, 1, 1)
	if(target)
		face_atom(target)
		return target

/mob/living/simple_animal/hostile/proc/PostAttack(var/atom/target)
	if(QDELETED(target))
		return

	if(stat)
		return
	if(!isturf(loc)) // no teleporting out of lockers
		return
	for(var/obj/item/grab/G as anything in grabbed_by)
		if(G.has_grab_flags(GRAB_STOP_MOVE))
			return
	facing_dir = get_dir(src, target)
	if(ishuman(target))
		step_away(src, pick(RANGE_TURFS(2, target)))
	else
		step_away(src, target, 2)
	facing_dir = null

/mob/living/simple_animal/hostile/proc/LoseTarget()
	if(has_AI())
		return ai_holder.remove_target(FALSE)
	change_stance(HOSTILE_STANCE_IDLE)
	unset_last_found_target()
	GLOB.move_manager.stop_looping(src)
	LostTarget()

/mob/living/simple_animal/hostile/proc/LostTarget()
	return

/mob/living/simple_animal/hostile/proc/get_targets(dist = world.view)
	return get_hearers_in_LOS(dist, src)

/mob/living/simple_animal/hostile/think()
	..()

	if(ai_holder)
		return

	if(stop_thinking)
		return

	switch(stance)
		if(HOSTILE_STANCE_IDLE)
			targets = get_targets(10)
			FindTarget()
			if(destroy_surroundings && !last_found_target)
				DestroySurroundings()

		if(HOSTILE_STANCE_ATTACK)
			if(destroy_surroundings)
				DestroySurroundings(TRUE)
			MoveToTarget()

		if(HOSTILE_STANCE_ATTACKING)
			if(!AttackTarget() && destroy_surroundings)	//hit a window OR a mob, not both at once
				DestroySurroundings(TRUE)
			if(attacked_times >= rand(0, 4))
				targets = get_targets(10)
				FindTarget()
				attacked_times = 0

/mob/living/simple_animal/hostile/proc/change_stance(var/new_stance)
	if(has_AI())
		switch(new_stance)
			if(HOSTILE_STANCE_IDLE)
				if(ai_holder.target)
					ai_holder.remove_target(FALSE)
				else
					ai_holder.set_stance(AI_STANCE_IDLE)
			if(HOSTILE_STANCE_ALERT)
				if(last_found_target && ai_holder.target != last_found_target)
					ai_holder.give_target(last_found_target)
				ai_holder.set_stance(AI_STANCE_ALERT)
			if(HOSTILE_STANCE_ATTACK)
				if(last_found_target && ai_holder.target != last_found_target)
					ai_holder.give_target(last_found_target, TRUE)
				ai_holder.set_stance(AI_STANCE_APPROACH)
			if(HOSTILE_STANCE_ATTACKING)
				if(last_found_target && ai_holder.target != last_found_target)
					ai_holder.give_target(last_found_target, TRUE)
				ai_holder.set_stance(AI_STANCE_FIGHT)
			if(HOSTILE_STANCE_TIRED)
				ai_holder.set_stance(AI_STANCE_SPECIAL)
		return TRUE

	if(new_stance == stance)
		return FALSE

	stance = new_stance
	switch(stance)
		if(HOSTILE_STANCE_IDLE)
			MOB_SHIFT_TO_NORMAL_THINKING(src)
		if(HOSTILE_STANCE_ALERT)
			MOB_SHIFT_TO_FAST_THINKING(src)
		if(HOSTILE_STANCE_ATTACK)
			MOB_SHIFT_TO_FAST_THINKING(src)
		if(HOSTILE_STANCE_ATTACKING)
			MOB_SHIFT_TO_FAST_THINKING(src)
		if(HOSTILE_STANCE_TIRED)
			MOB_SHIFT_TO_NORMAL_THINKING(src)

	return TRUE

/**
 * Handles the logic of firing at a target for the hostile mob
 *
 * * target - The atom to fire at
 * * ignore_visibility - Whether or not to ignore the visibility check
 */
/mob/living/simple_animal/hostile/proc/OpenFire(atom/target, ignore_visibility = FALSE)
	set waitfor = FALSE

	if(!isturf(loc) || captured)
		return
	if(npc_firearm_type)
		return AIRangedAttack(target)

	if(QDELETED(target))
		LoseTarget()
		return

	if(!ignore_visibility && !see_target(target))
		LoseTarget()
		return

	// This code checks if we are not going to hit our target
	if(smart_ranged && !check_fire(target))
		return
	if(ON_ATTACK_COOLDOWN(src))
		return
	visible_message(SPAN_DANGER("[capitalize_first_letters(src.name)] fires at \the [target]!"))
	hostile_last_attack = world.time

	if(rapid)
		var/datum/callback/shoot_cb = CALLBACK(src, PROC_REF(shoot_wrapper), target, loc, src)
		addtimer(shoot_cb, 1, TIMER_STOPPABLE|TIMER_DELETE_ME)
		addtimer(shoot_cb, 4, TIMER_STOPPABLE|TIMER_DELETE_ME)
		addtimer(shoot_cb, 6, TIMER_STOPPABLE|TIMER_DELETE_ME)
	else
		shoot_wrapper(target, loc, src)

	change_stance(HOSTILE_STANCE_IDLE)
	unset_last_found_target()

/mob/living/simple_animal/hostile/proc/check_fire(atom/target, turf/firing_turf, extra_spread = 0)
	var/turf/origin = firing_turf || get_turf(src)
	var/turf/aim = get_turf(target)
	if(QDELETED(target) || !origin || !aim || origin.z != aim.z || (origin == aim && isturf(target)))
		return FALSE
	if(AIIsAlly(target))
		return FALSE
	if(origin == aim)
		return !firing_lane_has_ally(aim)

	var/obj/projectile/round = npc_firearm?.peek_next_projectile()
	var/obj/projectile/round_type = projectiletype
	var/pass_flags_for_shot = round ? round.pass_flags : (round_type ? initial(round_type.pass_flags) : NONE)
	var/phasing_for_shot = round ? round.projectile_phasing : (round_type ? initial(round_type.projectile_phasing) : NONE)
	var/piercing_for_shot = round ? round.projectile_piercing : (round_type ? initial(round_type.projectile_piercing) : NONE)
	var/shot_penetration = round ? round.penetrating : (round_type ? initial(round_type.penetrating) : NONE)
	var/shot_spread = abs(round ? round.spread : (round_type ? initial(round_type.spread) : 0)) + extra_spread
	if(shot_spread && firing_cone_has_ally(origin, aim, shot_spread / 2))
		return FALSE
	var/turf/previous = origin
	var/list/lane = get_line(origin, aim)
	for(var/index in 2 to length(lane))
		var/turf/tile = lane[index]
		if(firing_lane_has_ally(tile) || firing_lane_blocked(previous, tile, target, origin, pass_flags_for_shot, phasing_for_shot, piercing_for_shot, shot_penetration))
			return FALSE
		// /tg/ checks both shoulders of a diagonal to account for shots clipping a corner.
		var/direction = get_dir(previous, tile)
		if(ISDIAGONALDIR(direction))
			for(var/cardinal in GLOB.cardinals)
				if((direction & cardinal) && firing_lane_has_ally(get_step(previous, cardinal)))
					return FALSE
		previous = tile
	return TRUE

/mob/living/simple_animal/hostile/proc/firing_lane_has_ally(turf/tile)
	for(var/mob/other in tile)
		if(other != src && (AIIsAlly(other) || (other in friends)))
			return TRUE
	return FALSE

/mob/living/simple_animal/hostile/proc/firing_cone_has_ally(turf/origin, turf/aim, half_spread)
	var/aim_angle = get_angle(origin, aim)
	for(var/mob/other in range(get_dist(origin, aim) + 1, origin))
		if(other == src || !AIIsAlly(other) || get_turf(other) == origin)
			continue
		var/delta = abs(get_angle(origin, other) - aim_angle) % 360
		delta = min(delta, 360 - delta)
		// Include the ally's tile edges, not just its centre.
		if(delta <= half_spread + 45 / max(1, get_dist(origin, other)))
			return TRUE
	return FALSE

/mob/living/simple_animal/hostile/proc/firing_lane_blocked(turf/previous_turf, turf/next_turf, atom/target, turf/origin, shot_pass_flags, shot_phasing, shot_piercing_flags, shot_penetration)
	if(next_turf.density && next_turf != target && !(shot_phasing & next_turf.pass_flags_self))
		return TRUE
	for(var/turf/side as anything in list(previous_turf, next_turf))
		var/crossing_dir = get_dir(side, side == previous_turf ? next_turf : previous_turf)
		var/obstacles_to_pierce = 0
		var/obstacles_total_health = 0
		for(var/obj/obstacle in side)
			if(obstacle == target || (shot_phasing & obstacle.pass_flags_self))
				continue
			if(obstacle.pass_flags_self & shot_pass_flags) //If our shots ignore the obstacle.
				continue
			if(istype(obstacle, /obj/structure/barricade))
				var/obj/structure/barricade/barricade = obstacle
				if(side == next_turf && barricade.get_coverage() >= 100 && get_dist(origin, barricade) > 1)
					return TRUE
				continue
			if(!obstacle.density)
				continue
			if(istype(obstacle, /obj/structure/table))
				continue
			if(istype(obstacle, /obj/structure/window))
				var/obj/structure/window/window = obstacle
				if(!(shot_pass_flags & PASSGLASS) && (window.is_full_window() || (window.dir & crossing_dir)))
					return TRUE
				continue
			if(istype(obstacle, /obj/structure/grille) && (shot_pass_flags & PASSGRILLE))
				continue
			if(istype(obstacle, /obj/structure/machinery/door) && !obstacle.opacity && (shot_pass_flags & PASSGLASS) && !istype(obstacle, /obj/structure/machinery/door/window))
				continue
			if(obstacle.pass_flags_self & shot_piercing_flags) //If our shots can penetrate, and there aren't too many things in the way.
				if(obstacles_to_pierce < shot_penetration)
					obstacles_to_pierce++
					continue
			if(istype(obstacle, /obj/structure)) //If we can quickly destroy the things in our way, we don't need to try and path around.
				if(obstacle.should_use_health && obstacle.health) //If the obstacle should use health, and if it actually has health.
					obstacles_total_health += obstacle.health //Add up the total health of all the things in the way.
					if(obstacles_total_health <= 100)
						continue
			if((obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) ? (obstacle.dir & crossing_dir) : (side == next_turf))
				return TRUE
	return FALSE

/mob/living/simple_animal/hostile/proc/can_fire_queued_shot(atom/target, datum/ai_cover_fire_order/order)
	if(!isturf(loc) || QDELETED(target) || stat != CONSCIOUS || incapacitated(INCAPACITATION_ALL))
		return FALSE
	if(order && !order.can_fire(ai_holder, target))
		return FALSE
	if(rapid || npc_firearm_type || smart_ranged || ai_holder?.firing_lanes || order)
		return get_dist(src, target) <= AIRangedRange(target) && see_target(target) && check_fire(target)
	return TRUE

/mob/living/simple_animal/hostile/proc/shoot_wrapper(atom/target, location, user, datum/ai_cover_fire_order/order, obj/item/gun/expected_gun)
	if(npc_firearm_type && npc_firearm != expected_gun)
		return
	if(!can_fire_queued_shot(target, order))
		return
	if(npc_firearm_type)
		if(!npc_reloading && npc_firearm?.loc == src && !npc_firearm.jam_num && npc_firearm.get_ammo())
			npc_firearm.fire_gun(target, src)
		return
	Shoot(target, location, user)
	if(casingtype)
		new casingtype(loc)
		playsound(src, SFX_CASING_DROP, 50, TRUE)

/mob/living/simple_animal/hostile/proc/begin_npc_reload()
	if(npc_reloading || npc_firearm?.loc != src)
		return
	npc_reloading = TRUE
	visible_message(SPAN_NOTICE("\The [src] starts reloading \the [npc_firearm]."))
	addtimer(CALLBACK(src, PROC_REF(finish_npc_reload)), npc_reload_delay)

/mob/living/simple_animal/hostile/proc/finish_npc_reload()
	npc_reloading = FALSE
	if(stat != CONSCIOUS || incapacitated(INCAPACITATION_ALL) || !isturf(loc) || npc_firearm?.loc != src || npc_firearm.get_ammo())
		return
	var/obj/item/ammo = find_npc_reload_ammo()
	if(!ammo)
		var/magazine_type = npc_unlimited_ammo ? npc_firearm.get_default_reload_magazine_type() : null
		if(!magazine_type)
			return
		ammo = new magazine_type(src)
		// A virtual reserve replaces the empty magazine without issuing extra loot.
		QDEL_NULL(npc_firearm.ammo_magazine)
	if(istype(ammo, /obj/item/ammo_casing) && !npc_firearm.accepts_loose_rounds())
		var/obj/item/ammo_magazine/refill = find_npc_casing_magazine(ammo)
		if(!refill)
			return
		refill.attackby(ammo, src)
		if(QDELETED(src) || ammo.loc != refill || npc_firearm?.loc != src)
			return
		ammo = refill == npc_firearm.ammo_magazine ? null : refill
	var/obj/item/ammo_magazine/magazine = ammo
	if(istype(magazine) && magazine.is_detachable_magazine() && npc_firearm.ammo_magazine)
		npc_firearm.unload_ammo(src, drop_mag = TRUE)
	if(ammo)
		npc_firearm.load_ammo(ammo, src)
	if(npc_firearm.persistent_chamber && QDELETED(npc_firearm.peek_next_projectile()))
		npc_firearm.chamber_locked_open = FALSE
		npc_firearm.feed_chamber()
		npc_firearm.update_icon()
		npc_firearm.update_maptext()

/// Use the gun's own compatibility rules, while ignoring spent casings.
/mob/living/simple_animal/hostile/proc/can_npc_load_ammo(obj/item/ammo)
	if(npc_firearm?.loc != src || QDELETED(ammo))
		return FALSE
	if(istype(ammo, /obj/item/ammo_magazine))
		var/obj/item/ammo_magazine/magazine = ammo
		if(!npc_firearm.accepts_ammo_magazine(magazine))
			return FALSE
		for(var/obj/item/ammo_casing/casing in magazine.stored_ammo)
			if(!QDELETED(casing.BB) && casing.caliber == npc_firearm.caliber)
				return TRUE
		return FALSE
	if(istype(ammo, /obj/item/ammo_casing))
		var/obj/item/ammo_casing/casing = ammo
		if(casing.caliber != npc_firearm.caliber || QDELETED(casing.BB))
			return FALSE
		return npc_firearm.accepts_loose_rounds() || find_npc_casing_magazine(casing)
	return FALSE

/// A magazine-fed gun can reuse its empty magazine if the NPC finds a loose round.
/mob/living/simple_animal/hostile/proc/find_npc_casing_magazine(obj/item/ammo_casing/casing)
	var/obj/item/ammo_magazine/seated = npc_firearm.ammo_magazine
	if(seated && seated.caliber == casing.caliber && length(seated.stored_ammo) < seated.max_ammo && npc_firearm.accepts_ammo_magazine(seated))
		return seated
	for(var/obj/item/ammo_magazine/magazine in contents)
		if(magazine.caliber == casing.caliber && length(magazine.stored_ammo) < magazine.max_ammo && npc_firearm.accepts_ammo_magazine(magazine))
			return magazine
	return null

/mob/living/simple_animal/hostile/proc/find_npc_reload_ammo()
	for(var/obj/item/ammo_magazine/magazine in contents)
		if(can_npc_load_ammo(magazine))
			return magazine
	for(var/obj/item/ammo_casing/casing in contents)
		if(can_npc_load_ammo(casing))
			return casing
	return null

/mob/living/simple_animal/hostile/AINeedsWeaponSupplies()
	return npc_firearm_type && !npc_unlimited_ammo && !npc_reloading && (npc_firearm?.loc != src || (!npc_firearm.get_ammo() && !find_npc_reload_ammo()))

/mob/living/simple_animal/hostile/AIWeaponSupplyPriority(obj/item/supply)
	if(QDELETED(supply) || !isturf(supply.loc) || supply.anchored || supply.throwing)
		return 0
	if(can_npc_load_ammo(supply))
		return 2
	var/obj/item/gun/projectile/replacement = supply
	if(!istype(replacement) || replacement == npc_firearm || replacement.jam_num || QDELETED(replacement.peek_next_projectile()))
		return 0
	if(replacement.needspin && (!replacement.pin || (!replacement.pin.emagged && !replacement.pin.pin_auth(src))))
		return 0
	return 1

/mob/living/simple_animal/hostile/AIRecoverWeaponSupply(obj/item/supply)
	if(!AINeedsWeaponSupplies() || !AICanMove() || !Adjacent(supply))
		return FALSE
	var/priority = AIWeaponSupplyPriority(supply)
	if(!priority || !supply.forceMove(src) || supply.loc != src || QDELETED(src))
		return FALSE
	if(priority == 2)
		begin_npc_reload()
		return TRUE
	var/obj/item/gun/projectile/old_gun = npc_firearm
	npc_firearm = supply
	if(old_gun?.loc == src)
		old_gun.forceMove(get_turf(src))
	visible_message(SPAN_NOTICE("\The [src] picks up \the [npc_firearm]."))
	return TRUE

/mob/living/simple_animal/hostile/proc/Shoot(var/target, var/start, var/mob/user, var/bullet = 0)
	if(target == start)
		return

	// var/def_zone = get_exposed_defense_zone(target)

	fire_projectile(projectiletype, target, projectilesound, firer = user)

/mob/living/simple_animal/hostile/proc/DestroySurroundings(var/bypass_prob = FALSE)
	if(ON_ATTACK_COOLDOWN(src))
		return FALSE

	// Can't break shit from inside crates and whatnot.
	if(!isturf(loc))
		return

	if(prob(break_stuff_probability) || bypass_prob) //bypass_prob is used to make mob destroy things in the way to our target
		for(var/card_dir in GLOB.cardinals) // North, South, East, West
			var/turf/target_turf = get_step(src, card_dir)
			var/obj/found_obj = null

			found_obj = locate(/obj/effect/energy_field) in target_turf
			if(found_obj && !found_obj.invisibility && found_obj.density && !found_obj.IsObscured())
				var/obj/effect/energy_field/e = found_obj
				e.damage_field(rand(0.5, 1.5))
				visible_message(SPAN_DANGER("[capitalize_first_letters(src.name)] [attacktext] \the [e]!"))
				src.do_attack_animation(e)
				set_last_found_target(e)
				change_stance(HOSTILE_STANCE_ATTACKING)
				hostile_last_attack = world.time
				return TRUE

			for(var/obj/structure/machinery/door/blast/shutters/shutter in target_turf)
				if(!shutter.density || shutter.IsObscured())
					continue
				shutter.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE

			found_obj = locate(/obj/structure/window) in target_turf
			if(found_obj && !found_obj.IsObscured())
				if((found_obj.atom_flags & ATOM_FLAG_CHECKS_BORDER) && found_obj.dir != REVERSE_DIR(card_dir))
					continue
				found_obj.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE

			found_obj = locate(/obj/structure/window_frame) in target_turf
			if(found_obj && !found_obj.IsObscured())
				found_obj.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE

			found_obj = locate(/obj/structure/closet) in target_turf
			if(found_obj && !found_obj.IsObscured())
				found_obj.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE

			found_obj = locate(/obj/structure/table) in target_turf
			if(found_obj && !found_obj.IsObscured())
				var/obj/structure/table/table = found_obj
				if(!table.maxhealth)
					continue
				found_obj.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE

			found_obj = locate(/obj/structure/grille) in target_turf
			if(found_obj && !found_obj.IsObscured())
				found_obj.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE

			found_obj = locate(/obj/structure/girder) in target_turf
			if(found_obj && !found_obj.IsObscured())
				found_obj.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE

			found_obj = null
			for (var/obj/structure/barricade/B in target_turf)
				if(B.IsObscured())
					continue
				found_obj = B
				break
			if(found_obj)
				found_obj.attack_generic(src, rand(melee_damage_lower, melee_damage_upper), attacktext, TRUE)
				hostile_last_attack = world.time
				return TRUE
		return FALSE

/mob/living/simple_animal/hostile/RangedAttack(atom/A, params) //Player firing
	if(ranged)
		setClickCooldown(attack_delay)
		set_last_found_target(A)
		OpenFire(A)
		return
	else
		var/turf/turf_attacking = get_step(src, get_compass_dir(src, A))
		if(turf_attacking)
			var/mob/living/target = locate() in turf_attacking
			if(target && Adjacent(target))
				return UnarmedAttack(target, TRUE)
	return ..()

//////////////////////////////
///////VALIDATOR PROCS////////
//////////////////////////////

/mob/living/simple_animal/hostile/proc/validator_living(var/mob/living/L, var/atom/current)
	if(ismech(L))
		var/mob/living/heavy_vehicle/M = L
		if(!M.pilots?.len)
			return FALSE

	if((L.faction == src.faction) && !attack_same)
		return FALSE
	if(L in friends)
		return FALSE
	if(L.stat == CONSCIOUS || (L.stat == UNCONSCIOUS && ai_holder?.mauling))
		var/current_health = INFINITY
		if (isliving(current))
			var/mob/living/M = current
			current_health = M.health
		if(L.health < current_health)
			return TRUE
	if(tolerated_types[L.type] == TRUE)
		return FALSE
	return FALSE

/mob/living/simple_animal/hostile/proc/validator_bot(var/obj/structure/machinery/bot/B, var/atom/current)
	if(isliving(current)) // We prefer mobs over anything else
		return FALSE
	if (B.health > 0)
		return TRUE
	else
		return FALSE

/mob/living/simple_animal/hostile/proc/validator_turret(var/obj/structure/machinery/porta_turret/T, var/atom/current)
	if(isliving(current)) // We prefer mobs over anything else
		return FALSE
	return !(T.health <= 0)

/mob/living/simple_animal/hostile/proc/validator_e_field(var/obj/effect/energy_field/E, var/atom/current)
	if(isliving(current)) // We prefer mobs over anything else
		return FALSE
	if(get_dist(src, E) < get_dist(src, current))
		return TRUE
	else
		return FALSE


/*######################################
	START LAST_FOUND_TARGET HANDLING
######################################*/

/**
 * Sets the last found target for this hostile mob
 *
 * * target - The atom to set as the last found target, only a turf object or mob is allowed
 *
 * Returns TRUE if the target was set successfully, FALSE otherwise
 */
/mob/living/simple_animal/hostile/proc/set_last_found_target(atom/target)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_NOT_OVERRIDE(TRUE)

	if(QDELETED(target))
		return FALSE

	if(!is_type_in_list(target, list(/turf, /mob, /obj)))
		stack_trace("WARNING: set_last_found_target() was called with an invalid target!")
		return FALSE

	//No need to do anything if the target is the same as the last one
	if(target == last_found_target)
		return FALSE

	//Clean up the previous target if it wasn't done already
	if(last_found_target)
		unset_last_found_target()

	last_found_target = target
	RegisterSignal(last_found_target, COMSIG_QDELETING, PROC_REF(on_last_found_target_deleted))
	return TRUE

/**
 * Unsets the last found target for this hostile mob
 *
 * Basically, the reverse of `set_last_found_target()`
 *
 * Returns TRUE if the last found target was unset successfully, FALSE otherwise
 */
/mob/living/simple_animal/hostile/proc/unset_last_found_target()
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_NOT_OVERRIDE(TRUE)

	if(!last_found_target)
		return FALSE

	UnregisterSignal(last_found_target, COMSIG_QDELETING)

	last_found_target = null
	return TRUE


/mob/living/simple_animal/hostile/proc/on_last_found_target_deleted()
	SIGNAL_HANDLER
	SHOULD_CALL_PARENT(TRUE)
	last_found_target = null
	if(ai_holder?.target)
		ai_holder.clear_target()

/*######################################
	END LAST_FOUND_TARGET HANDLING
######################################*/
