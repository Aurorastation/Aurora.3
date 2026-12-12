/// Movement must be backed by a live grip belonging to this driver.
/atom/movable/proc/has_push_grip(mob/living/user)
	for(var/obj/item/grab/grip as anything in user.get_active_grabs())
		if(grip.grabbed == src && grip.validate_grab())
			return TRUE
	return FALSE

/// A blocked push must bump its obstacle before advancing the handlers into this tile.
/atom/movable/proc/can_step_with_grabbers(mob/living/user, direction)
	var/turf/start = get_turf(src)
	var/list/moving_atoms = list(src)
	if(buckled)
		moving_atoms |= buckled
	for(var/obj/item/grab/grip as anything in grabbed_by)
		if(!QDELETED(grip) && !QDELETED(grip.grabber))
			moving_atoms |= grip.grabber
	// Handlers vacate their tiles during a reverse step, so they are not obstacles.
	var/vertical = direction & (NORTH | SOUTH)
	var/horizontal = direction & (EAST | WEST)
	if(vertical && horizontal)
		// A diagonal can still advance by one cardinal step if its second leg is blocked.
		return user.can_follow_swap_path(src, start, get_step(start, vertical), moving_atoms) || user.can_follow_swap_path(src, start, get_step(start, horizontal), moving_atoms)
	return user.can_follow_swap_path(src, start, get_step(start, direction), moving_atoms)

/// Fires when a mob attempts to grab this movable, and passes their own can_grab check. Returns TRUE if this movable is grabbable. If not, it MUST return FALSE,
/// and present a message to the mob/grabber that explains why they cannot grab the object unless it is plainly obvious. (Object deleted, etc.)
/atom/movable/proc/can_be_grabbed(mob/grabber, target_zone)
	if(!istype(grabber) || !isturf(loc) || !isturf(grabber.loc))
		return FALSE
	if(!buckled_grab_check(grabber))
		return FALSE
	if(anchored)
		to_chat(grabber, SPAN_WARNING("\The [src] won't budge!"))
		return FALSE
	return TRUE

/atom/movable/proc/buckled_grab_check(mob/grabber)
	if(grabber.buckled == src && buckled == grabber)
		return TRUE
	if(grabber.anchored)
		to_chat(grabber, SPAN_WARNING("You can't move!"))
		return FALSE
	if(grabber.buckled)
		to_chat(grabber, SPAN_WARNING("You're buckled to \the [buckled]!"))
		return FALSE
	return TRUE

/atom/movable/handle_grab_interaction(mob/user)
	if(isliving(user) && user.a_intent == I_GRAB && !user.lying && !anchored)
		return try_make_grab(user)
	return ..()

/// Attempts to make a grab with USER as the grabber and SRC as the grabbed AM
/atom/movable/proc/try_make_grab(mob/living/user, grab_tag = /singleton/grab/simple, defer_hand = FALSE)
	if(istype(user) && !use_check_and_message(user, USE_ALLOW_NON_ADV_TOOL_USR) && !user.lying)
		if(user == buckled)
			return give_control_grab(buckled)
		return user.make_grab(src, grab_tag, defer_hand)
	return null

/atom/movable/proc/give_control_grab(mob/M)
	return
