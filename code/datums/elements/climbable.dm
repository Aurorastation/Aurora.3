/datum/element/climbable
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY

/datum/element/climbable/Attach(datum/target)
	if(!istype(target, /obj/structure))
		return ELEMENT_INCOMPATIBLE
	. = ..()
	var/obj/structure/structure = target
	structure.verbs |= /obj/structure/proc/climb_on
	RegisterSignal(target, COMSIG_MOUSEDROPPED_ONTO, PROC_REF(on_mouse_drop))
	RegisterSignal(target, COMSIG_ATOM_EXAMINE_TAGS, PROC_REF(on_examine_tags))
	RegisterSignal(target, COMSIG_ATOM_MECHANICS_HINTS, PROC_REF(on_mechanics_hints))
	RegisterSignal(target, COMSIG_ATOM_ATTACK_HAND, PROC_REF(on_attack_hand))
	RegisterSignal(target, COMSIG_ATOM_CHECK_CLIMBABLE, PROC_REF(on_check_climb))
	RegisterSignal(target, COMSIG_ATOM_TRY_CLIMBABLE, PROC_REF(on_try_climb))

/datum/element/climbable/Detach(datum/source)
	var/obj/structure/structure = source
	structure.verbs -= /obj/structure/proc/climb_on
	UnregisterSignal(source, list(
		COMSIG_MOUSEDROPPED_ONTO,
		COMSIG_ATOM_EXAMINE_TAGS,
		COMSIG_ATOM_MECHANICS_HINTS,
		COMSIG_ATOM_ATTACK_HAND,
		COMSIG_ATOM_CHECK_CLIMBABLE,
		COMSIG_ATOM_TRY_CLIMBABLE,
	))
	return ..()

/datum/element/climbable/proc/on_examine_tags(obj/structure/source, mob/user, list/examine_list)
	SIGNAL_HANDLER
	examine_list["climbable"] += "This can be climbed on by mobs."

/datum/element/climbable/proc/on_mechanics_hints(obj/structure/source, mob/user, distance, is_adjacent, list/hints)
	SIGNAL_HANDLER
	hints += "Drag yourself onto it or middle-click it to climb."
	hints += "Drag someone your size or smaller onto it to help them climb."

/datum/element/climbable/proc/on_attack_hand(obj/structure/source, mob/user)
	SIGNAL_HANDLER
	if(LAZYLEN(source.climbers) && !(user in source.climbers))
		user.visible_message(SPAN_WARNING("[visual_actor(user)] shakes \the [source]."), SPAN_NOTICE("You shake \the [source]."))
		source.structure_shaken()

///Checks if user can climb parent
/datum/element/climbable/proc/on_check_climb(obj/structure/source, mob/living/climber)
	SIGNAL_HANDLER
	if(source.can_climb(climber) && can_traverse_climb(source, climber, source.get_climb_destination(climber)))
		return COMPONENT_MOVABLE_CAN_CLIMB

/datum/element/climbable/proc/on_try_climb(obj/structure/source, mob/living/climber)
	SIGNAL_HANDLER
	INVOKE_ASYNC(source, TYPE_PROC_REF(/obj/structure, do_climb), climber)

///Returns true if user can climb src
/atom/proc/check_climb(mob/climber)
	return isliving(climber) && (SEND_SIGNAL(src, COMSIG_ATOM_CHECK_CLIMBABLE, climber) & COMPONENT_MOVABLE_CAN_CLIMB)

///Tries to climb src, if the component is attached
/atom/proc/try_climb(mob/climber)
	if(!check_climb(climber))
		return FALSE
	SEND_SIGNAL(src, COMSIG_ATOM_TRY_CLIMBABLE, climber)
	return TRUE

///Handles climbing on click drag
/datum/element/climbable/proc/on_mouse_drop(obj/structure/source, atom/dropped, mob/user)
	SIGNAL_HANDLER
	if(!isliving(dropped) || !isliving(user))
		return
	var/mob/living/climber = dropped
	var/mob/living/helper = dropped == user ? null : user
	if(!source.can_climb(climber) || (helper && !can_assist(source, climber, helper)))
		return
	INVOKE_ASYNC(source, TYPE_PROC_REF(/obj/structure, do_climb), climber, helper)
	return COMPONENT_CANCEL_MOUSEDROPPED_ONTO

/datum/element/climbable/proc/can_assist(obj/structure/source, mob/living/climber, mob/living/helper)
	return !QDELETED(helper) && helper.mob_size >= climber.mob_size && helper.Adjacent(climber) && source.can_touch(helper)

///Performs the climb, if able
///helper is the one triggering the climb, if the climber is not doing it themselves
/datum/element/climbable/proc/climb(obj/structure/source, mob/living/user, mob/living/helper)
	if(!source.can_climb(user) || (helper && !can_assist(source, user, helper)))
		return FALSE

	var/turf/destination = source.get_climb_destination(user)
	if(!can_traverse_climb(source, user, destination))
		return FALSE

	var/crossing_border = source.atom_flags & ATOM_FLAG_CHECKS_BORDER
	var/mob/living/actor = helper ? helper : user
	var/turf/start_turf = user.loc
	source.add_fingerprint(actor)
	if(helper)
		user.visible_message(SPAN_NOTICE("[visual_actor(helper)] starts helping [visual_actor(user)] climb [crossing_border ? "over" : "onto"] \the [source]."))
	else
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] starts climbing [crossing_border ? "over" : "onto"] \the [source]."), SPAN_NOTICE("You start climbing [crossing_border ? "over" : "onto"] \the [source]."))
	LAZYADD(source.climbers, user)
	// Conditioning decreases time to climb
	var/climb_delay = actor.get_conditioning_action_delay(source.get_climb_action_time())
	// Doubles climb delay if your hands are full
	if(length(actor.held_item_slots) && !actor.get_empty_hand_slot())
		climb_delay *= 2
	var/datum/callback/assist_check
	if(helper)
		//help your buddies over faster than climbing yourself
		climb_delay *= 0.5
		assist_check = CALLBACK(src, PROC_REF(assist_still_valid), source, user, helper, start_turf)
	var/list/climb_data = list("climb_delay" = climb_delay)
	SEND_SIGNAL(user, COMSIG_LIVING_CLIMB_STRUCTURE, climb_data)
	var/modified_delay = climb_data["climb_delay"]
	if(isnum(modified_delay) && modified_delay >= 0)
		climb_delay = modified_delay
	var/completed = do_after(actor, climb_delay, source, DO_DEFAULT | DO_USER_UNIQUE_ACT, extra_checks = assist_check)
	if(QDELETED(source))
		return FALSE
	var/still_climbing = (user in source.climbers)
	LAZYREMOVE(source.climbers, user)
	if(!completed || !still_climbing || QDELETED(user) || !source.can_climb(user, post_climb_check = TRUE))
		return FALSE
	if(helper && !assist_still_valid(source, user, helper, start_turf))
		return FALSE

	destination = source.get_climb_destination(user)
	if(!can_traverse_climb(source, user, destination))
		return FALSE

	var/turf/origin = user.loc
	var/list/grabs
	if(origin != destination && origin.z == destination.z)
		// Bring grabbed mobs to the takeoff tile before moving, then carry them across.
		grabs = user.get_active_grabs()
		for(var/obj/item/grab/grab in grabs)
			var/mob/living/held = astype(grab.grabbed)
			if(held && !QDELETED(held) && !held.anchored && !held.buckled_to && held.loc != origin && user.Adjacent(held))
				held.forceMove(origin)

	if(!user.forceMove(destination) || user.loc != destination)
		return FALSE
	for(var/obj/item/grab/grab in grabs)
		if(QDELETED(grab) || grab.grabber != user)
			continue
		var/mob/living/held = astype(grab.grabbed)
		if(held && !QDELETED(held) && !held.anchored && !held.buckled_to && held.loc == origin)
			held.forceMove(destination)
	if(helper)
		user.visible_message(SPAN_NOTICE("[visual_actor(helper)] helps [visual_actor(user)] climb [crossing_border ? "over" : "onto"] \the [source]."))
	else
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] climbs [crossing_border ? "over" : "onto"] \the [source]."), SPAN_NOTICE("You climb [crossing_border ? "over" : "onto"] \the [source]."))
	if(!QDELETED(source))
		log_combat(user, source, "climbed")
		if(source.climb_landing_stun)
			user.Stun(source.climb_landing_stun)
		source.on_climbed(user)
	return TRUE

///Checks if the climber has moved during the do_after
/datum/element/climbable/proc/assist_still_valid(obj/structure/source, mob/living/climber, mob/living/helper, turf/start_turf)
	return !QDELETED(source) && !QDELETED(climber) && climber.loc == start_turf && can_assist(source, climber, helper)

/// Checks the exit edge and landing tile while ignoring the structure being climbed.
/datum/element/climbable/proc/can_traverse_climb(obj/structure/source, mob/living/user, turf/destination)
	var/turf/origin = user.loc
	if(!isturf(origin) || !destination || origin.z != destination.z || get_dist(origin, destination) > 1)
		return FALSE
	if(!destination.CanPass(user, origin, 1, 0))
		to_chat(user, SPAN_WARNING("You can't climb into \the [destination]."))
		return FALSE

	if(origin != destination && origin.z == destination.z)
		for(var/obj/obstacle in origin)
			if(obstacle != source && !istype(obstacle, /obj/structure/platform/ledge) && !obstacle.CheckExit(user, destination))
				to_chat(user, SPAN_WARNING("\The [obstacle] blocks your climb."))
				return FALSE

	for(var/obj/obstacle in destination)
		if(obstacle == source || istype(obstacle, /obj/structure/platform/ledge))
			continue
		var/obj/structure/surface = obstacle
		if(istype(surface) && surface.climbable && !(surface.atom_flags & ATOM_FLAG_CHECKS_BORDER))
			continue
		if(!obstacle.CanPass(user, origin, 1, 0))
			to_chat(user, SPAN_WARNING("\The [obstacle] blocks your climb."))
			return FALSE
	return TRUE

/// Allows walking from one climbable surface onto another.
/datum/element/climb_walkable
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY

/datum/element/climb_walkable/Attach(datum/target)
	var/obj/structure/structure = target
	if(!istype(structure))
		return ELEMENT_INCOMPATIBLE
	. = ..()
	structure.climb_walkable = TRUE

/datum/element/climb_walkable/Detach(datum/source)
	var/obj/structure/structure = source
	structure.climb_walkable = FALSE
	return ..()

/turf/proc/has_climb_walkable_surface()
	for(var/obj/structure/structure in src)
		if(structure.climb_walkable)
			return TRUE
	return FALSE

/obj/structure/proc/can_walk_onto_surface(atom/movable/mover)
	if(!climb_walkable || !isliving(mover) || !mover.density || mover.z != z)
		return FALSE
	var/turf/origin = mover.loc
	return isturf(origin) && origin != loc && origin.has_climb_walkable_surface()
