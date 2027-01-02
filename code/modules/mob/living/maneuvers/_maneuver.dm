/singleton/maneuver
	var/name = "unnamed"
	var/delay = 2 SECONDS
	var/cooldown = 5 SECONDS
	var/stamina_cost = 10
	var/reflexive_modifier = 1
	var/charge_cost = 0 //Charge cost for robot species.
	var/required_intent = I_GRAB

/// Maneuvers normally come from the mob's maneuver list, but an ability can grant one directly.
/singleton/maneuver/proc/is_granted_to(mob/living/user)
	return type in user.available_maneuvers

/singleton/maneuver/proc/can_be_used_by(var/mob/living/user, var/atom/target, var/silent = FALSE)
	if(!istype(user) || !user.can_do_maneuver(src, silent))
		return FALSE
	if(user.buckled_to)
		if(!silent)
			to_chat(user, SPAN_WARNING("You are buckled down and cannot maneuver!"))
		return FALSE
	if(!user.has_gravity())
		if(!silent)
			to_chat(user, SPAN_WARNING("You cannot maneuver in zero gravity!"))
		return FALSE
	if(user.incapacitated(INCAPACITATION_DISABLED) || user.lying || !isturf(user.loc))
		if(!silent)
			to_chat(user, SPAN_WARNING("You are not in position for maneuvering."))
		return FALSE
	if(world.time < user.last_special)
		if(!silent)
			to_chat(user, SPAN_WARNING("You cannot maneuver again for another [FLOOR((user.last_special - world.time)*0.1, 1)] second\s."))
		return FALSE
	if(!isipc(user))
		if(user.stamina < user.get_stamina_cost(round(user.get_conditioning_action_delay(stamina_cost))))
			if(!silent)
				to_chat(user, SPAN_WARNING("You are too exhausted to maneuver right now."))
			return FALSE
	if (target && user.z != target.z)
		if (!silent)
			to_chat(user, SPAN_WARNING("You cannot maneuver to a different z-level!"))
		return FALSE
	return TRUE

/singleton/maneuver/proc/can_activate_with_intent(var/intent)
	return !required_intent || intent == required_intent

/// Maneuvers opt in to autonomous use and decide when to try it.
/singleton/maneuver/proc/ai_should_use(mob/living/user, atom/target)
	return FALSE

/singleton/maneuver/proc/show_initial_message(var/mob/user, var/atom/target)
	return

/singleton/maneuver/proc/perform(var/mob/living/user, var/atom/target, var/strength, var/reflexively = FALSE)
	if(can_be_used_by(user, target))
		if(!reflexively)
			show_initial_message(user, target)
		user.face_atom(target, !reflexively)
		. = (!delay || reflexively || (do_after(user, delay, target) && can_be_used_by(user, target)))
		if(cooldown)
			user.last_special = world.time + cooldown
		if(stamina_cost)
			user.stamina -= user.get_stamina_cost(round(user.get_conditioning_action_delay(stamina_cost)))
		if(isipc(user))
			var/mob/living/carbon/human/H = user
			var/obj/item/cell/C = H.internal_organs_by_name[BP_CELL]
			if(C)
				C.use(round(user.get_conditioning_action_delay(charge_cost)))
