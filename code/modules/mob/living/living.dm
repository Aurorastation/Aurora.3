/mob/living/_pointed(atom/pointing_at)
	if(src.stat || src.restrained())
		return FALSE
	if(src.status_flags & FAKEDEATH)
		return FALSE

	. = ..()

	if(.)
		visible_message("<b>\The [src]</b> points to \the [pointing_at].")

/mob/living/drop_from_inventory(var/obj/item/item, var/atom/target, update_icons = TRUE, force = FALSE)
	. = ..()
	if(isobj(item) && item.GetID())
		BITSET(hud_updateflag, ID_HUD) //If we drop our ID, update ID HUD

/mob/living/carbon/drop_from_inventory(obj/item/W, atom/target, update_icons = TRUE, force = FALSE)
	if(!force && (W in internal_organs))
		return
	return ..()

/*one proc, four uses
swapping: if it's 1, the mobs are trying to switch, if 0, non-passive is pushing passive
default behaviour is:
	- non-passive mob passes the passive version
	- passive mob checks to see if its mob_bump_flag is in the non-passive's mob_bump_flags
	- if si, the proc returns
*/
/mob/living/proc/can_move_mob(var/mob/living/swapped, swapping = 0, passive = 0)
	if(!swapped)
		return TRUE
	if(!passive)
		return swapped.can_move_mob(src, swapping, 1)
	else
		var/context_flags = 0
		if(swapping)
			context_flags = swapped.mob_swap_flags
		else
			context_flags = swapped.mob_push_flags
		if(!mob_bump_flag) //nothing defined, go wild
			return TRUE
		if(mob_bump_flag & context_flags)
			return TRUE
		return FALSE

/mob/living/Collide(atom/movable/target_movable_atom)
	// Resolve thrown impacts before normal swapping and pushing can consume the collision.
	if(throwing)
		return ..()

	if(now_pushing || !loc)
		return

	now_pushing = TRUE
	if(istype(target_movable_atom, /mob/living))
		var/mob/living/target_mob = target_movable_atom

		for(var/mob/living/M in range(target_mob, 1))
			if(target_mob.pinned.len || locate(/obj/item/grab, LAZYLEN(target_mob.grabbed_by)))
				if (last_push_notif + 0.5 SECONDS <= world.time)
					to_chat(src, SPAN_WARNING("[target_mob] is restrained, you cannot push past."))
					last_push_notif = world.time

				now_pushing = FALSE
				return

		//Leaping mobs just land on the tile, no pushing, no anything.
		if(status_flags & LEAPING)
			forceMove(target_mob.loc)
			status_flags &= ~LEAPING
			now_pushing = FALSE
			return

		if(can_swap_with(target_mob) && swap_with_grabs(target_mob)) // mutual brohugs all around!
			now_pushing = FALSE
			for(var/mob/living/carbon/slime/slime in view(2, target_mob))
				if(slime.victim == target_mob)
					slime.UpdateFeed()
			return

		if(!can_move_mob(target_mob, 0, 0))
			now_pushing = FALSE
			return

		if(a_intent == I_HELP || src.restrained())
			now_pushing = FALSE
			return

		if(target_mob.get_held_type(/obj/item/shield/riot))
			if(prob(99))
				now_pushing = FALSE
				return

		if(!(target_mob.status_flags & CANPUSH))
			now_pushing = FALSE
			return

		if(!istype(src, /mob/living/carbon/human/monkey) && !istype(src, /mob/living/carbon/slime)) //The slime should not set the LAssailant if it bumps into the monkey while trying to eat it.
			target_mob.LAssailant = WEAKREF(src)

	now_pushing = FALSE
	. = ..()
	if(!istype(target_movable_atom, /atom/movable))
		return
	if(!now_pushing)
		now_pushing = TRUE

		if(!target_movable_atom.anchored)
			var/obj/pushed_object
			if(isobj(target_movable_atom))
				pushed_object = target_movable_atom
				// Humanoids are limited by mass-based movement delay rather than item size.
				if((can_pull_size == 0) || (!ishuman(src) && can_pull_size < pushed_object.w_class))
					now_pushing = FALSE
					return

			var/target_direction = get_dir(src, target_movable_atom)
			if(istype(target_movable_atom, /obj/structure/window))
				for(var/obj/structure/window/win in get_step(target_movable_atom,target_direction))
					now_pushing = FALSE
					return

			var/atom/old_location = target_movable_atom.loc
			step(target_movable_atom, target_direction)
			if(!QDELETED(target_movable_atom) && target_movable_atom.loc != old_location)
				// Spread the load cost across the step instead of spending a separate turn bumping.
				if(client)
					client.move_delay = max(client.move_delay, world.time) + get_push_movement_delay(target_movable_atom)
					set_glide_size(DELAY_TO_GLIDE_SIZE(client.move_delay - world.time))
				target_movable_atom.set_glide_size(glide_size)
				if(isturf(old_location))
					push_follow_target = old_location
			if(ishuman(target_movable_atom))
				var/mob/living/carbon/human/target_human = target_movable_atom
				for(var/obj/item/grab/G as anything in target_human.grabbed_by)
					step(G.grabber, get_dir(G.grabber, target_human))
					G.adjust_position()

		now_pushing = FALSE

/**
 * Checks if two mobs can swap with each other based on the density
 *
 * Returns `TRUE` if the density allows them to swap, `FALSE` otherwise
 *
 * swapper - A `/mob`, the one trying to perform the swap
 * swapee - A `/mob`, the one the `swapper` is trying to swap with
 */
/proc/swap_density_check(var/mob/swapper, var/mob/swapee)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_BE_PURE(TRUE)

	var/turf/T = get_turf(swapper)

	if(!T)
		return FALSE

	if(T.density)
		return TRUE

	for(var/atom/movable/A in T)

		if(A == swapper)
			continue

		if(!A.CanPass(swapee, T, 1))
			return TRUE

/mob/living/proc/can_swap_with(var/mob/living/target_mob)
	if(target_mob.buckled_to || buckled_to)
		return FALSE

	//BubbleWrap: people in handcuffs are always switched around as if they were on 'help' intent to prevent a person being pulled from being seperated from their puller
	if(!(target_mob.mob_always_swap || (target_mob.a_intent == I_HELP || target_mob.restrained()) && (a_intent == I_HELP || src.restrained())))
		return FALSE

	if(!target_mob.canmove || !canmove)
		return FALSE

	if(swap_density_check(src, target_mob))
		return FALSE

	if(swap_density_check(target_mob, src))
		return FALSE

	return can_move_mob(target_mob, TRUE, FALSE)

/// Check a local swap path without treating the participants or their moving loads as obstacles.
/mob/living/proc/can_follow_swap_path(atom/movable/mover, turf/start, turf/destination, list/moving_atoms)
	if(!start || !destination || start.z != destination.z || get_dist(start, destination) > 1)
		return FALSE
	if(start == destination)
		return TRUE
	if(start.x != destination.x && start.y != destination.y)
		// Match ordinary diagonal movement: at least one pair of cardinal steps must be clear.
		var/turf/horizontal = locate(destination.x, start.y, start.z)
		var/turf/vertical = locate(start.x, destination.y, start.z)
		return (can_follow_swap_path(mover, start, horizontal, moving_atoms) && can_follow_swap_path(mover, horizontal, destination, moving_atoms)) || (can_follow_swap_path(mover, start, vertical, moving_atoms) && can_follow_swap_path(mover, vertical, destination, moving_atoms))
	if(!destination.CanPass(mover, start))
		return FALSE
	for(var/atom/blocker in destination)
		if(!(blocker in moving_atoms) && !blocker.CanPass(mover, start))
			return FALSE
	for(var/obj/blocker in start)
		if(blocker.atom_flags & ATOM_FLAG_CHECKS_BORDER && !blocker.CheckExit(mover, destination))
			return FALSE
	return TRUE

/// Advance loads before swapping holders so forced movement never sees a transient broken grip.
/mob/living/proc/swap_with_grabs(mob/living/other)
	var/list/holders = list(src, other)
	var/list/moves = list()
	moves[src] = get_turf(other)
	moves[other] = get_turf(src)
	var/list/loads = list()
	var/list/grips = list()
	var/list/waypoints = list()
	var/list/moving_atoms = holders.Copy()
	var/atom/movable/dense_load
	var/mob/living/dense_holder
	for(var/mob/living/holder as anything in holders)
		for(var/obj/item/grab/G as anything in holder.get_active_grabs())
			if(!G.validate_grab())
				continue
			grips |= G
			var/atom/movable/load = G.grabbed
			// Carries follow their holder through Moved(); the other participant moves separately.
			if(load in holders)
				continue
			if(load.buckled_to == holder)
				moving_atoms |= load
				continue
			if(load.anchored || load.buckled_to || load.z != holder.z)
				return FALSE
			if(load in loads)
				continue
			loads += load
			moves[load] = get_turf(holder)
			moving_atoms |= load
			if(load.buckled)
				moving_atoms |= load.buckled
			if(load.density)
				// A dense load needs the vacated tile; the passer steps into its old tile.
				if(dense_load)
					return FALSE
				dense_load = load
				dense_holder = holder

	if(dense_load)
		var/mob/living/passer = dense_holder == src ? other : src
		moves[passer] = get_turf(dense_load)
		waypoints[passer] = get_turf(dense_holder)
		for(var/atom/movable/load as anything in loads)
			moves[load] = get_turf(dense_holder)

	// Check the complete arrangement before moving anything. Unrelated obstacles still block it.
	for(var/atom/movable/mover as anything in moves)
		var/turf/destination = moves[mover]
		var/turf/start = get_turf(mover)
		var/turf/waypoint = waypoints[mover]
		if(waypoint)
			if(!can_follow_swap_path(mover, start, waypoint, moving_atoms))
				return FALSE
			start = waypoint
		if(!can_follow_swap_path(mover, start, destination, moving_atoms))
			return FALSE
	for(var/obj/item/grab/G as anything in grips)
		if(G.grabbed.buckled_to == G.grabber)
			continue
		var/turf/load_destination = moves[G.grabbed]
		if(!load_destination)
			load_destination = get_turf(G.grabbed)
		if(get_dist(moves[G.grabber], load_destination) > 1)
			return FALSE

	for(var/atom/movable/load as anything in loads)
		if(load.loc != moves[load])
			load.forceMove(moves[load])
	forceMove(moves[src])
	other.forceMove(moves[other])
	// The initiating client's normal movement hook handles its grab effects once.
	for(var/obj/item/grab/G as anything in grips)
		if(!QDELETED(G) && !(G.grabber == src && client?.moving) && G.validate_grab())
			G.grabber_moved()
	return TRUE

/mob/living/verb/succumb()
	set hidden = 1
	if(health < maxhealth / 3)
		adjustBrainLoss(health + maxhealth * 2) // Deal 2x health in BrainLoss damage, as before but variable.
		to_chat(src, SPAN_NOTICE("You have given up life and succumbed to death."))
	else
		to_chat(src, SPAN_WARNING("You are not injured enough to succumb to death!"))


/mob/living/proc/set_stamina(amount, maximum = max_stamina)
	if(stamina == amount && max_stamina == maximum)
		return
	stamina = amount
	max_stamina = maximum
	SEND_SIGNAL(src, COMSIG_MOB_STAMINA_CHANGED)

/mob/living/proc/updatehealth()
	if(status_flags & GODMODE)
		health = maxhealth
		set_stat(CONSCIOUS)
	else
		health = maxhealth - getOxyLoss() - getToxLoss() - getFireLoss() - getBruteLoss() - getCloneLoss()

//This proc is used for mobs which are affected by pressure to calculate the amount of pressure that actually
//affects them once clothing is factored in. ~Errorage
/mob/living/proc/calculate_affecting_pressure(var/pressure)
	return


//sort of a legacy burn method for /electrocute, /shock
/mob/living/proc/burn_skin(burn_amount)
	take_overall_damage(0, burn_amount)
	return TRUE

/mob/living/carbon/human/burn_skin(burn_amount)
	if((mutations & mShock)) //shockproof
		return FALSE
	if((mutations & COLD_RESISTANCE)) //fireproof
		return FALSE
	. = ..()
	updatehealth()

/mob/living/proc/adjustBodyTemp(actual, desired, incrementboost)
	var/temperature = actual
	var/difference = abs(actual-desired)	//get difference
	var/increments = difference/10 //find how many increments apart they are
	var/change = increments*incrementboost	// Get the amount to change by (x per increment)

	// Too cold
	if(actual < desired)
		temperature += change
		if(actual > desired)
			temperature = desired
	// Too hot
	if(actual > desired)
		temperature -= change
		if(actual < desired)
			temperature = desired
	return temperature


// ++++ROCKDTBEN++++ MOB PROCS -- Ask me before touching.
// Stop! ... Hammertime! ~Carn
// I touched them without asking... I'm soooo edgy ~Erro (added nodamage checks)

/mob/living/proc/getBruteLoss()
	return maxhealth - health

/mob/living/proc/adjustBruteLoss(var/amount)
	if(status_flags & GODMODE)
		return
	health = clamp(health - amount, 0, maxhealth)

/mob/living/proc/getOxyLoss()
	return 0

/mob/living/proc/adjustOxyLoss(var/amount)
	return

/mob/living/proc/setOxyLoss(var/amount)
	return

/mob/living/proc/getToxLoss()
	return 0

/mob/living/proc/adjustToxLoss(var/amount)
	adjustBruteLoss(amount * 0.5)

/mob/living/proc/setToxLoss(var/amount)
	adjustBruteLoss((amount * 0.5)-getBruteLoss())

/mob/living/proc/getFireLoss()
	return

/mob/living/proc/adjustFireLoss(var/amount)
	adjustBruteLoss(amount * 0.5)

/mob/living/proc/setFireLoss(var/amount)
	adjustBruteLoss((amount * 0.5)-getBruteLoss())

/mob/living/proc/getHalLoss()
	return 0

/mob/living/proc/get_shock()
	return getHalLoss()

/mob/living/proc/getCloneLoss()
	return 0

/mob/living/proc/adjustCloneLoss(var/amount)
	return

/mob/living/proc/setCloneLoss(var/amount)
	return

/mob/living/proc/getBrainLoss()
	return 0

/mob/living/proc/adjustBrainLoss(var/amount, var/maximum)
	return

/mob/living/proc/setBrainLoss(var/amount)
	return

/mob/living/proc/adjustHalLoss(var/amount)
	adjustBruteLoss(amount * 0.5)

/mob/living/proc/setHalLoss(var/amount)
	adjustBruteLoss((amount * 0.5)-getBruteLoss())

/mob/living/proc/getMaxHealth()
	return maxhealth

/mob/living/proc/setMaxHealth(var/newMaxHealth)
	maxhealth = newMaxHealth

// ++++ROCKDTBEN++++ MOB PROCS //END

/mob/proc/get_contents()
	return list()

//Recursive function to find everything a mob is holding.
/mob/living/get_contents(var/obj/item/storage/Storage = null)
	var/list/L = list()

	if(Storage) //If it called itself
		L += Storage.return_inv()

		//Leave this commented out, it will cause storage items to exponentially add duplicate to the list
		//for(var/obj/item/storage/S in Storage.return_inv()) //Check for storage items
		//	L += get_contents(S)

		for(var/obj/item/gift/G in Storage.return_inv()) //Check for gift-wrapped items
			L += G.gift
			if(istype(G.gift, /obj/item/storage))
				L += get_contents(G.gift)

		for(var/obj/item/smallDelivery/D in Storage.return_inv()) //Check for package wrapped items
			L += D.wrapped
			if(istype(D.wrapped, /obj/item/storage)) //this should never happen
				L += get_contents(D.wrapped)
		return L

	else

		L += src.contents
		for(var/obj/item/storage/S in src.contents)	//Check for storage items
			L += get_contents(S)

		for(var/obj/item/gift/G in src.contents) //Check for gift-wrapped items
			L += G.gift
			if(istype(G.gift, /obj/item/storage))
				L += get_contents(G.gift)

		for(var/obj/item/smallDelivery/D in src.contents) //Check for package wrapped items
			L += D.wrapped
			if(istype(D.wrapped, /obj/item/storage)) //this should never happen
				L += get_contents(D.wrapped)
		return L

/// Returns TRUE if mob has obj of A type anywhere in its contents.
/mob/living/proc/check_contents_for(A)
	var/list/L = src.get_contents()

	for(var/obj/B in L)
		if(B.type == A)
			return 1
	return 0

// Returns injection time modifier, if 0 then injection fails
/mob/living/proc/can_inject()
	return 1

/mob/living/proc/get_organ_target()
	var/mob/shooter = src
	var/t = shooter.zone_sel?.selecting
	if((t in list( BP_EYES, BP_MOUTH )))
		t = BP_HEAD
	var/obj/item/organ/external/def_zone = ran_zone(src, t)
	return def_zone


// heal ONE external organ, organ gets randomly selected from damaged ones.
/mob/living/proc/heal_organ_damage(var/brute, var/burn)
	adjustBruteLoss(-brute)
	adjustFireLoss(-burn)
	src.updatehealth()

// damage ONE external organ, organ gets randomly selected from damaged ones.
/mob/living/proc/take_organ_damage(var/brute, var/burn, var/emp=0, var/used_weapon = null, var/damage_flags, var/silent)
	if(status_flags & GODMODE)	return 0	//godmode
	adjustBruteLoss(brute)
	adjustFireLoss(burn)
	src.updatehealth()

// heal MANY external organs, in random order
/mob/living/proc/heal_overall_damage(var/brute, var/burn)
	adjustBruteLoss(-brute)
	adjustFireLoss(-burn)
	src.updatehealth()

// damage MANY external organs, in random order
/mob/living/proc/take_overall_damage(var/brute, var/burn, var/used_weapon = null)
	if(status_flags & GODMODE)	return 0	//godmode
	adjustBruteLoss(brute)
	adjustFireLoss(burn)
	src.updatehealth()

/mob/living/proc/restore_all_organs()
	return

/mob/living/update_gravity(has_gravity)
	if(!ROUND_IS_STARTED)
		return
	if(has_gravity)
		stop_floating()
	else
		start_floating()

/mob/living/proc/revive(reset_to_roundstart = TRUE)	// this param is only used in human regen.
	// Stop killing yourself. Please.
//	if(suiciding)
//		suiciding = 0

	rejuvenate()
	if(buckled_to)
		buckled_to.unbuckle()
	if(iscarbon(src))
		var/mob/living/carbon/C = src

		if(C.handcuffed && !initial(C.handcuffed))
			C.drop_from_inventory(C.handcuffed)
		C.handcuffed = initial(C.handcuffed)

		if(C.legcuffed && !initial(C.legcuffed))
			C.drop_from_inventory(C.legcuffed)
		C.legcuffed = initial(C.legcuffed)
	BITSET(hud_updateflag, HEALTH_HUD)
	BITSET(hud_updateflag, STATUS_HUD)
	BITSET(hud_updateflag, LIFE_HUD)
	ExtinguishMobCompletely()

/// Apply personal action-cost modifiers for both stamina checks and expenditure.
/mob/living/proc/get_stamina_cost(base_cost)
	return HAS_TRAIT(src, TRAIT_GIGANTISM) ? base_cost * 1.05 : base_cost

/mob/living/proc/rejuvenate()
	if(!isnull(reagents))
		reagents.clear_reagents()

	// shut down various types of badness
	setToxLoss(0)
	setOxyLoss(0)
	setCloneLoss(0)
	setBrainLoss(0)
	SetParalysis(0)
	SetStunned(0)
	SetWeakened(0)

	// shut down ongoing problems
	set_stamina(max_stamina)
	total_radiation = 0
	nutrition = 400
	hydration = 400
	bodytemperature = T20C
	sdisabilities = 0
	disabilities = 0
	hallucination = 0
	silent = 0
	dizziness = 0
	drowsiness = 0
	stuttering = 0
	confused = 0
	jitteriness = 0

	// fix blindness and deafness
	blinded = 0
	eye_blind = 0
	eye_blurry = 0
	ear_deaf = 0
	ear_damage = 0
	heal_overall_damage(getBruteLoss(), getFireLoss())

	// fix all of our organs
	restore_all_organs()

	for(var/obj/item/equipment as anything in get_equipped_items(INCLUDE_POCKETS | INCLUDE_HELD))
		var/obj/item/clothing/garment = equipment
		if(istype(garment))
			garment.rejuvenate()
		var/obj/item/rig/hardsuit = equipment
		if(istype(hardsuit))
			for(var/obj/item/clothing/piece in list(hardsuit.chest, hardsuit.helmet, hardsuit.boots, hardsuit.gloves))
				if(piece.loc == hardsuit)
					piece.rejuvenate()

	// remove the character from the list of the dead
	if(stat == DEAD)
		GLOB.dead_mob_list -= src
		GLOB.living_mob_list += src
		tod = null
		timeofdeath = 0

	// restore us to conciousness
	set_stat(CONSCIOUS)

	// make the icons look correct
	regenerate_icons()

	BITSET(hud_updateflag, HEALTH_HUD)
	BITSET(hud_updateflag, STATUS_HUD)
	BITSET(hud_updateflag, LIFE_HUD)

	failed_last_breath = 0 //So mobs that died of oxyloss don't revive and have perpetual out of breath.

	return

/mob/living/proc/basic_revival(var/repair_brain = TRUE)

	if(repair_brain && getBrainLoss() > 50)
		repair_brain = FALSE
		setBrainLoss(50)

	if(stat == DEAD)
		switch_from_dead_to_living_mob_list()
		timeofdeath = 0

	set_stat(CONSCIOUS)
	regenerate_icons()

	BITSET(hud_updateflag, HEALTH_HUD)
	BITSET(hud_updateflag, STATUS_HUD)
	BITSET(hud_updateflag, LIFE_HUD)

	failed_last_breath = 0 //So mobs that died of oxyloss don't revive and have perpetual out of breath.

/mob/living/carbon/basic_revival(var/repair_brain = TRUE)
	if(repair_brain && should_have_organ(BP_BRAIN))
		repair_brain = FALSE
		var/obj/item/organ/internal/brain/brain = internal_organs_by_name[BP_BRAIN]
		if(brain.get_damage() > (brain.max_damage/2))
			brain.set_damage(brain.max_damage/2)
		if(brain.status & ORGAN_DEAD)
			brain.status &= ~ORGAN_DEAD
			START_PROCESSING(SSprocessing, brain)
		brain.update_icon()
	..(repair_brain)

/mob/living/proc/UpdateDamageIcon()
	return

/// Carries follow every movement path, including zMove(), falls, and scripted relocations.
/mob/living/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(QDELETED(src) || old_loc == loc)
		return
	var/adjacent_step = isturf(old_loc) && isturf(loc) && old_loc.z == z && get_dist(old_loc, loc) == 1
	update_surface_elevation(adjacent_step)
	for(var/obj/item/grab/G as anything in get_active_grabs())
		if(istype(G.current_grab, /singleton/grab/fireman) && G.validate_grab(check_range = FALSE))
			G.adjust_position(TRUE)

	if(isturf(old_loc) && isturf(loc) && old_loc.z != z && abs(old_loc.z - z) == 1 && abs(old_loc.x - x) <= 1 && abs(old_loc.y - y) <= 1)
		handle_grabs_after_move(old_loc, z > old_loc.z ? UP : DOWN, glide_size)
	else if(forced)
		// Ordinary grips do not teleport their targets with the holder.
		for(var/obj/item/grab/G as anything in get_active_grabs())
			G.validate_grab()

/// Check both sides of a vertical crossing before bypassing ordinary Move().
/mob/living/proc/move_grab_target_z(atom/movable/target, direction, turf/destination = null, turf/crossing = null)
	if(QDELETED(target) || target.anchored || target.buckled_to || !isturf(target.loc))
		return FALSE
	var/turf/start = target.loc
	if(!destination)
		destination = direction == UP ? GET_TURF_ABOVE(start) : GET_TURF_BELOW(start)
	if(!destination)
		return FALSE
	if(!start.CanZPass(target, direction))
		to_chat(src, SPAN_WARNING("\The [start.GetZPassBlocker()] blocks you from pulling [target]!"))
		return FALSE
	if(!crossing)
		crossing = destination
	if(!crossing.CanZPass(target, direction) || !crossing.CanMoveOnto(target, start, 1.5, direction) || !destination.CanMoveOnto(target, start, 1.5, direction))
		to_chat(src, SPAN_WARNING("\The [crossing.GetZPassBlocker()] blocks you from pulling [target]!"))
		return FALSE
	var/list/path = list(crossing)
	path |= destination
	for(var/turf/path_turf as anything in path)
		for(var/atom/A in path_turf)
			// A stair exit shares the holder's tile, just as a same-tile grip does.
			if(A != target && A != src && !A.CanMoveOnto(target, start, 1.5, direction))
				to_chat(src, SPAN_WARNING("\The [A] blocks you from pulling [target]!"))
				return FALSE
	target.forceMove(destination)
	return !QDELETED(target) && target.loc == destination

/mob/living/handle_grabs_after_move(turf/old_loc, direction, new_glide_size)
	var/list/my_grabs = get_active_grabs()
	if(!isturf(loc))
		QDEL_LIST(my_grabs)
		return

	var/moving_z = isturf(old_loc) && old_loc.z != z
	var/turf/stair_crossing
	var/turf/stair_destination
	if(moving_z && direction == UP)
		var/obj/structure/stairs/staircase = locate() in old_loc
		if(staircase && get_step(GET_TURF_ABOVE(old_loc), staircase.dir) == loc)
			// Stairs cross above their lower step, then exit sideways onto a floor.
			stair_crossing = GET_TURF_ABOVE(old_loc)
			stair_destination = loc
	var/list/my_grabs_tgts = list()
	if(moving_z)
		// A moved living target follows its own grips from Moved(). Each level moves once.
		for(var/obj/item/grab/G as anything in my_grabs)
			if(!QDELETED(G.grabbed))
				my_grabs_tgts |= G.grabbed
	else
		my_grabs_tgts = get_grab_targets(null, my_grabs)

	if(isturf(old_loc))
		for(var/atom/movable/AM as anything in my_grabs_tgts)
			if(QDELETED(AM) || AM == src || AM.loc == loc)
				continue
			AM.set_glide_size(new_glide_size)
			if(moving_z)
				// Carries and targets shared by several grips may already have arrived.
				if(AM.z == z)
					continue
				if(AM.z != old_loc.z || !old_loc.Adjacent(AM) || !move_grab_target_z(AM, direction, stair_destination, stair_crossing))
					for(var/obj/item/grab/G as anything in my_grabs)
						if(!QDELETED(G) && G.grabbed == AM)
							qdel(G)
			else if(!AM.anchored && !AM.buckled_to && old_loc.Adjacent(AM))
				if(AM.z > z)
					move_grab_target_z(AM, DOWN)
				// Match old pulling: directly adjacent targets stay put until offset or out of reach.
				else if(AM.z == z && (get_dist(src, AM) > 1 || ISDIAGONALDIR(get_dir(src, AM))))
					step(AM, get_dir(get_turf(AM), old_loc))

	// Range and state effects are checked only after targets have finished following.
	for(var/obj/item/grab/G as anything in my_grabs)
		if(QDELETED(G) || !G.validate_grab())
			continue
		if(HAS_GRAB_FLAGS(G, GRAB_REVERSE_FACING) && G.should_face_grabbed())
			set_dir(REVERSE_DIR(direction))
		G.grabbed.set_glide_size(new_glide_size)
		G.grabber_moved()

	if(LAZYLEN(grabbed_by))
		for(var/obj/item/grab/G as anything in grabbed_by.Copy())
			if(QDELETED(G) || QDELETED(G.grabbed))
				continue
			G.grabbed.set_glide_size(new_glide_size)
			G.adjust_position()
		reset_offsets()
		reset_plane_and_layer()

/mob/living/Move(atom/newloc, direct)
	if(buckled_to && !moving_with_buckle)
		return

	var/atom/old_loc = loc
	push_follow_target = null
	. = ..()
	var/turf/follow_target = push_follow_target
	push_follow_target = null
	if(!. && follow_target && loc == old_loc && newloc == follow_target && (!buckled_to || moving_with_buckle))
		// Recheck the vacated tile normally, without pushing a second obstacle during this step.
		var/was_pushing = now_pushing
		now_pushing = TRUE
		. = ..()
		now_pushing = was_pushing
	if(.)
		if(update_slimes)
			for(var/mob/living/carbon/slime/M in view(1,src))
				M.UpdateFeed(src)

/mob/living/verb/resist()
	set name = "Resist"
	set category = "IC"

	DEFAULT_QUEUE_OR_CALL_VERB(VERB_CALLBACK(src, PROC_REF(execute_resist)))

///proc extender of [/mob/living/verb/resist] meant to make the process queable if the server is overloaded when the verb is called
/mob/living/proc/execute_resist()

	if(!incapacitated(INCAPACITATION_KNOCKOUT) && canClick())
		SEND_SIGNAL(src, COMSIG_MOB_RESISTED)
		resist_grab()
		if(!weakened)
			process_resist()

/mob/living/proc/process_resist()
	// Safety fallback for mobs that were incorrectly moved inside a crate shelf.
	if(istype(loc, /obj/structure/crate_shelf))
		var/obj/structure/crate_shelf/shelf = loc
		shelf.eject_trapped_mob(src)
		return

	//Getting out of someone's inventory.
	if(istype(src.loc, /obj/item/holder))
		escape_inventory(src.loc)
		return

	//unbuckling yourself
	if(buckled_to)
		spawn() escape_buckle()

	//Breaking out of a locker?
	if( src.loc && istype(src.loc, /obj/structure/closet) )
		var/obj/structure/closet/C = loc
		spawn() C.mob_breakout(src)

/mob/living/proc/escape_inventory(obj/item/holder/H)
	if(H != src.loc)
		return
	if(health < maxhealth * 0.6)
		to_chat(src, SPAN_WARNING("You're too injured to escape..."))
		return

	var/mob/M = H.loc //Get our mob holder (if any).

	if(istype(M))
		M.drop_from_inventory(H)
		to_chat(M, SPAN_WARNING("\The [H] wriggles out of your grip!"))
		to_chat(src, SPAN_WARNING("You wriggle out of \the [M]'s grip!"))

		// Update whether or not this mob needs to pass emotes to contents.
		for(var/atom/A in M.contents)
			if(istype(A,/mob/living/simple_animal/borer) || istype(A,/obj/item/holder))
				return
		M.status_flags &= ~PASSEMOTES

	else if(istype(H.loc,/obj/item/clothing/accessory/holster))
		var/obj/item/clothing/accessory/holster/holster = H.loc
		if(holster.holstered == H)
			holster.clear_holster()
		to_chat(src, SPAN_WARNING("You extricate yourself from \the [holster]."))
		H.forceMove(get_turf(H))
	else if(istype(H.loc,/obj/item))
		to_chat(src, SPAN_WARNING("You struggle free of \the [H.loc]."))
		H.forceMove(get_turf(H))

/mob/living/proc/escape_buckle()
	if(buckled_to)
		buckled_to.user_unbuckle(src)

/mob/living/proc/resist_grab()
	var/resisting = FALSE
	for(var/obj/item/grab/G as anything in grabbed_by)
		resisting = TRUE
		G.handle_resist()
	if(resisting)
		visible_message(SPAN_WARNING("[src] resists!"))
		setClickCooldown(2.5 SECONDS)

/mob/living/verb/lay_down()
	set name = "Rest"
	set category = "IC.Maneuver"

	if(last_special + 1 SECOND > world.time)
		to_chat(src, SPAN_WARNING("You're too tired to do this now!"))
		return
	for(var/obj/item/grab/grip as anything in grabbed_by)
		if(!QDELETED(grip) && grip.current_grab && grip.grabber != src && HAS_GRAB_FLAGS(grip, GRAB_RESTRAINS))
			to_chat(src, SPAN_WARNING("You are being restrained!"))
			return
	last_special = world.time
	resting = !resting
	to_chat(src, SPAN_NOTICE("You are now [resting ? "resting" : "getting up"]."))
	SEND_SIGNAL(src, COMSIG_MOB_RESTED)
	update_canmove()
	update_icon()

/mob/living/proc/cannot_use_vents()
	return "You can't fit into that vent."

/mob/living/proc/has_brain()
	return 1

/mob/living/proc/has_eyes()
	return 1

/mob/living/proc/eyes_protected(var/obj/stab_item, var/stabbed = FALSE) // if stabbed is set to true if we're being stabbed and not just checking
	if(!has_eyes())
		return TRUE
	return FALSE

/mob/living/proc/slip(var/slipped_on,stun_duration=8)
	return 0

/mob/living/proc/under_door()
	//This function puts a silicon on a layer that makes it draw under doors, then periodically checks if its still standing on a door
	if(layer > UNDERDOOR)//Don't toggle it if we're hiding
		layer = UNDERDOOR
		underdoor = 1

/mob/living/touch_map_edge()

	//check for nuke disks
	if(client && stat != DEAD) //if they are clientless and dead don't bother, the parent will treat them as any other container
		if(istype(SSticker.mode, /datum/game_mode/nuclear)) //only really care if the game mode is nuclear
			var/datum/game_mode/nuclear/G = SSticker.mode
			if(G.check_mob(src))
				if(x <= TRANSITIONEDGE)
					inertia_dir = 4
				else if(x >= world.maxx -TRANSITIONEDGE)
					inertia_dir = 8
				else if(y <= TRANSITIONEDGE)
					inertia_dir = 1
				else if(y >= world.maxy -TRANSITIONEDGE)
					inertia_dir = 2
				to_chat(src, SPAN_WARNING("Something you are carrying is preventing you from leaving."))
				return

	..()

//damage/heal the mob ears and adjust the deaf amount
/mob/living/adjustEarDamage(var/damage, var/deaf, var/ringing = FALSE)
	var/alreadydeaf = FALSE
	if(ear_deaf)
		alreadydeaf = TRUE

	ear_damage = max(0, ear_damage + damage)
	ear_deaf = max(0, ear_deaf + deaf)

	if(ringing && !alreadydeaf)
		if(ear_damage >= 5)
			if(ear_damage >= 15)
				to_chat(src, SPAN_DANGER("Your ears start to ring badly!"))
			else
				to_chat(src, SPAN_DANGER("Your ears start to ring!"))


//pass a negative argument to skip one of the variable

/mob/living/setEarDamage(var/damage, var/deaf)
	if(damage >= 0)
		ear_damage = damage
	if(deaf >= 0)
		ear_deaf = deaf

/mob/proc/can_be_possessed_by(var/mob/abstract/ghost/observer/possessor)
	return istype(possessor) && possessor.client

/mob/living/can_be_possessed_by(var/mob/abstract/ghost/observer/possessor)
	if(!..())
		return 0
	if(!possession_candidate)
		to_chat(possessor, SPAN_WARNING("That animal cannot be possessed."))
		return 0
	if(jobban_isbanned(possessor, "Animal"))
		to_chat(possessor, SPAN_WARNING("You are banned from animal roles."))
		return 0
	if(!possessor.MayRespawn(1,ANIMAL))
		return 0
	return 1

/mob/living/proc/do_possession(var/mob/abstract/ghost/observer/possessor)

	if(!(istype(possessor) && possessor.ckey))
		return 0

	if(src.ckey || src.client)
		to_chat(possessor, SPAN_WARNING("\The [src] already has a player."))
		return 0

	message_admins("<span class='adminnotice'>[key_name_admin(possessor)] has taken control of \the [src].</span>")
	log_admin("[key_name(possessor)] took control of \the [src].")
	src.ckey = possessor.ckey
	qdel(possessor)

	if(round_is_spooky(6)) // Six or more active cultists.
		to_chat(src, SPAN_NOTICE("You reach out with tendrils of ectoplasm and invade the mind of \the [src]..."))
		to_chat(src, "<b>You have assumed direct control of \the [src].</b>")
		to_chat(src, SPAN_NOTICE("Due to the spookiness of the round, you have taken control of the poor animal as an invading, possessing spirit - roleplay accordingly."))
		src.universal_speak = 1
		src.universal_understand = 1
		//src.cultify() // Maybe another time.
		return

	to_chat(src, "<b>You are now \the [src]!</b>")
	to_chat(src, SPAN_NOTICE("Remember to stay in character for a mob of this type!"))
	return 1

/mob/living/Initialize()
	. = ..()
	add_to_target_grid()
	ability_master = new /atom/movable/screen/movable/ability_master(FALSE, src)

	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)

	register_init_signals()
	RegisterSignals(src, list(
		SIGNAL_ADDTRAIT(TRAIT_IGNORE_ELEVATION),
		SIGNAL_REMOVETRAIT(TRAIT_IGNORE_ELEVATION),
	), PROC_REF(on_surface_elevation_state_changed))

	AddElement(/datum/element/connect_loc, loc_connections)
	load_footstep_component()
	if(footstep_sound)
		SEND_SIGNAL(src, COMSIG_MOB_ADD_FOOTSTEP_SOUND, src, footstep_sound)

/mob/living/Destroy()
	for(var/slot in held_item_slots)
		var/datum/inventory_slot/inv_slot = held_item_slots[slot]
		inv_slot.holding = null // Contents are cleaned up by the mob deletion path.
	QDEL_LIST_ASSOC_VAL(held_item_slots)
	cameraFollow = null
	if(camera_view_cancel_action)
		camera_view_cancel_action.Remove(src)
		QDEL_NULL(camera_view_cancel_action)
	if (length(actions))
		for (var/datum/action/action in actions)
			action.Remove(src)
			actions -= action

	QDEL_NULL(stamina_bar)
	QDEL_LIST(auras)
	QDEL_NULL(psi)
	QDEL_NULL(aiming)
	aimed_at_by?.Cut()
	//Remove contained mobs
	if(loc)
		for(var/mob/M in contents)
			M.dropInto(loc)
	else
		for(var/mob/M in contents)
			qdel(M)

	prepared_maneuver = null
	available_maneuvers?.Cut()
	default_language = null
	QDEL_NULL(z_eye)
	last_weather = null
	return ..()

/mob/living/proc/nervous_system_failure()
	return FALSE

/mob/living/proc/get_digestion_product()
	return null

/proc/is_valid_for_devour(var/mob/living/test, var/eat_types)
	//eat_types must contain all types that the mob has. For example we need both humanoid and synthetic to eat an IPC.
	var/test_types = test.find_type()
	. = (eat_types & test_types) == test_types

/mob/living/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER

	if(istype(arrived, /mob/living/heavy_vehicle))
		var/mob/living/heavy_vehicle/MB = arrived
		MB.trample(src)

#define PPM 9	//Protein per meat, used for calculating the quantity of protein in an animal
/mob/living/proc/calculate_composition()
	if(!composition_reagent)//if no reagent has been set, then we'll set one
		var/type = find_type(src)
		if(type & TYPE_SYNTHETIC)
			src.composition_reagent = /singleton/reagent/iron
		else
			src.composition_reagent = /singleton/reagent/nutriment/protein

	//if the mob is a simple animal with a defined meat quantity
	if(istype(src, /mob/living/simple_animal))
		var/mob/living/simple_animal/SA = src
		if(SA.meat_amount)
			src.composition_reagent_quantity = SA.meat_amount*2*PPM

		//The quantity of protein is based on the meat_amount, but multiplied by 2

	var/size_reagent = (src.mob_size * src.mob_size) * 3//The quantity of protein is set to 3x mob size squared
	if(size_reagent > src.composition_reagent_quantity)//We take the larger of the two
		src.composition_reagent_quantity = size_reagent
#undef PPM

/mob/living/proc/get_resist_power()
	return 1

/mob/living/proc/seizure(var/severity_multiplier = 1)
	if(!paralysis && stat == CONSCIOUS)
		visible_message(SPAN_HIGHDANGER("\The [src] starts having a seizure!"))
		Paralyse(24*severity_multiplier)
		make_jittery(200*severity_multiplier)
		adjustHalLoss(60*severity_multiplier)

/mob/living/proc/InStasis()
	return FALSE

/mob/living/update_icon()
	for(var/aura in auras)
		var/obj/aura/A = aura
		var/icon/aura_overlay = icon(A.icon, icon_state = A.icon_state)
		AddOverlays(aura_overlay)

/mob/living/proc/add_aura(var/obj/aura/aura)
	LAZYDISTINCTADD(auras, aura)
	update_icon()
	return TRUE

/mob/living/proc/remove_aura(var/obj/aura/aura)
	LAZYREMOVE(auras, aura)
	update_icon()
	return TRUE

/mob/living/proc/needs_wheelchair()
	return FALSE

/mob/living/proc/change_movement_intent(adjust_speed = FALSE, lie_down = FALSE)
	if(iscarbon(src))
		var/mob/living/carbon/C = src
		if(adjust_speed)
			C.set_walk_speed()
			return
		if(C.legcuffed)
			to_chat(C, SPAN_NOTICE("You are legcuffed! You cannot run until you get [C.legcuffed] removed!"))
			m_intent = M_WALK
		else
			m_intent = m_intent == M_RUN ? M_WALK : M_RUN
			if(lie_down)
				C.lay_down()
			C.update_canmove()
			C.update_icon()
	else if(istype(src, /mob/living/simple_animal/hostile/morph))
		var/mob/living/simple_animal/hostile/morph/M = src
		m_intent = m_intent == M_RUN ? M_WALK : M_RUN
		M.update_speed()
	hud_used?.move_intent?.update_move_icon(src)
	hud_used?.toolbar?.queue_update()

/mob/living/verb/toggle_run_intent()
	set hidden = 1
	set name = "mov_intent"
	change_movement_intent()

/mob/living/verb/toggle_intentionally_lying()
	set hidden = 1
	set name = "lie_down"
	change_movement_intent(FALSE, TRUE)

/**
 * Used by a macro in skin.dmf to toggle the throw
 */
/mob/living/verb/throw_intent_keyDown()
	set hidden = 1
	set name = "throw_intent"
	if(!(src.in_throw_mode))
		toggle_throw_mode()

/mob/living/verb/throw_intent_keyUp()
	set hidden = 1
	set name = "throw_intent_up"
	if(src.in_throw_mode)
		toggle_throw_mode()

/mob/living/verb/throw_intent_toggle()
	set hidden = 1
	set name = "throw_intent_toggle"
	toggle_throw_mode()

/mob/living/proc/add_hallucinate(var/amount)
	hallucination += amount
	hallucination += amount

/mob/living/set_respawn_time()
	set_death_time(CREW, world.time)
//Used by simple animals and monkey species for renaming. M is the one doing the renaming
/mob/living/proc/can_name(var/mob/living/M)
	return FALSE

/mob/living/proc/is_anti_materiel_vulnerable()
	return FALSE

/mob/living/get_speech_bubble_state_modifier()
	return isSynthetic() ? "robot" : ..()

///Performs the aftereffects of blocking a projectile.
/mob/living/proc/block_projectile_effects()
	return

/// Uses presence of [TRAIT_UNDENSE] to figure out what is the correct density state for the mob. Triggered by trait signal.
/mob/living/proc/update_density()
	if(HAS_TRAIT(src, TRAIT_UNDENSE))
		set_density(FALSE)
	else
		set_density(TRUE)

/**
 * Used to override if a mob should have footsteps or not.
 */
/mob/living/proc/load_footstep_component()
	if(anchored)
		return

	LoadComponent(footstep_component_type)

/**
 * Returns whether this mob's current movement can produce a footfall.
 * Subtypes without usable feet should override this proc.
 */
/mob/living/proc/can_make_footfall()
	if(buckled_to || lying || incorporeal_move || HAS_TRAIT(src, TRAIT_NO_FOOTFALL))
		return FALSE

	var/turf/current_turf = get_turf(src)
	return !isspaceturf(current_turf) && check_solid_ground() && !CanAvoidGravity()

/mob/living/proc/check_above(list/modifiers)
	var/client/viewer_client = client
	if(!viewer_client)
		return
	if(modifiers["alt"])
		look_down_open_space(get_turf(src))
		return
	if(modifiers["shift"])
		if(ishuman(src))
			var/mob/living/carbon/human/H = src
			if(H.last_special + 50 > world.time)
				to_chat(src, "You cannot do that again so quickly.")
				return
			H.last_special = world.time
		to_chat(src, SPAN_NOTICE("You look around for openings in the ceiling."))
		for(var/turf/T in view(viewer_client.view, src))
			if(T.density)
				continue
			var/turf/above_turf = GET_TURF_ABOVE(T)
			if(!above_turf?.can_look_through())
				continue
			var/image/point_up = image(icon = 'icons/hud/mob/generic.dmi', icon_state = "arrow_up", loc = T)
			SET_PLANE_EXPLICIT(point_up, ABOVE_LIGHTING_PLANE, T)
			point_up.layer = POINTER_LAYER
			viewer_client?.images += point_up
			addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(remove_image_from_client), point_up, viewer_client), 3 SECONDS)
		return

	var/turf/T1 = get_turf(src)
	var/turf/T = GET_TURF_ABOVE(T1)
	if (!T)
		to_chat(src, SPAN_NOTICE("There is nothing above you!"))
	else if(T.can_look_through())
		src.look_up_open_space(T1)
	else
		to_chat(src, SPAN_NOTICE("You see a ceiling staring back at you."))
