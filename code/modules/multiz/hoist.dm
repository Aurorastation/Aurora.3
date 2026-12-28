///////////////////////////
// Dost thou even hoist? //
///////////////////////////

/obj/item/hoist_kit
	name = "hoist kit"
	desc = "A setup kit for a hoist that can be used to lift things. The hoist will deploy in the direction you're facing."
	icon = 'icons/obj/hoists.dmi'
	icon_state = "hoist_case"

/obj/item/hoist_kit/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use in hand to deploy the hoist in the direction you're facing."

/obj/item/hoist_kit/attack_self(mob/user)
	new /obj/structure/hoist (get_turf(user), user.dir)
	user.visible_message(SPAN_NOTICE("[visual_actor(user)] deploys the hoist kit!"), SPAN_NOTICE("You deploy the hoist kit!"), SPAN_NOTICE("You hear the sound of parts snapping into place."))
	qdel(src)

/obj/effect/hoist_hook
	name = "hoist clamp"
	desc = "A clamp used to safely lift (or lower) people or things."
	icon = 'icons/obj/hoists.dmi'
	icon_state = "hoist_hook"
	mouse_opacity = MOUSE_OPACITY_ICON
	var/obj/structure/hoist/source_hoist
	can_buckle = list(/mob/living)
	anchored = TRUE

/obj/effect/hoist_hook/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "To load something onto the hook, click-drag the object you want to it to attach it."
	. += "To remove something from the hook, click-drag the hook to a nearby turf."

/obj/effect/hoist_hook/attack_hand(mob/living/user)
	if (use_check_and_message(user, USE_DISALLOW_SILICONS))
		return
	if(source_hoist && source_hoist.hoistee)
		source_hoist.check_consistency()
		if(!source_hoist.hoistee)
			return
		var/atom/movable/load = source_hoist.hoistee
		load.forceMove(get_turf(src))
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] detaches \the [visual_actor(load)] from the hoist clamp."), SPAN_NOTICE("You detach \the [visual_actor(load)] from the hoist clamp."), SPAN_NOTICE("You hear something unclamp."))
		source_hoist.release_hoistee()

/obj/effect/hoist_hook/mouse_drop_receive(atom/dropped, mob/user, params)
	var/atom/movable/AM = dropped
	if(!istype(AM))
		return

	if (use_check_and_message(user, USE_DISALLOW_SILICONS))
		return

	if (!AM.simulated || AM.anchored)
		to_chat(user, SPAN_NOTICE("You can't do that."))
		return
	if (source_hoist.hoistee)
		to_chat(user, SPAN_NOTICE("\The [source_hoist.hoistee] is already attached to \the [src]!"))
		return
	if(!source_hoist.attach_hoistee(AM, user))
		return
	user.visible_message(SPAN_NOTICE("[visual_actor(user)] attaches \the [visual_actor(AM)] to \the [src]."), SPAN_NOTICE("You attach \the [visual_actor(AM)] to \the [src]."), SPAN_NOTICE("You hear something clamp into place."))

/obj/structure/hoist/proc/attach_hoistee(atom/movable/AM, mob/user)
	if(QDELETED(AM) || QDELETED(source_hook) || broken || loading || hoistee || AM.anchored || AM.buckled_to)
		return FALSE
	var/obj/effect/hoist_hook/hook = source_hook
	if (user && AM.loc == user)
		if(!user.unEquip(AM))
			return FALSE
	if(QDELETED(AM))
		return FALSE
	if (get_turf(AM) != get_turf(source_hook))
		AM.forceMove(get_turf(source_hook))
	if(QDELETED(AM) || AM.loc != source_hook.loc)
		return FALSE
	if(ismob(AM))
		loading = TRUE
		var/buckled_successfully = hook.buckle(AM, user)
		loading = FALSE
		if(!buckled_successfully)
			return FALSE
	if(QDELETED(src) || QDELETED(hook) || source_hook != hook || QDELETED(AM) || hoistee || AM.loc != hook.loc)
		if(AM?.buckled_to == hook)
			hook.unbuckle()
		return FALSE
	hoistee = AM
	hoistee_was_anchored = AM.anchored
	AM.anchored = TRUE
	RegisterSignal(AM, COMSIG_MOVABLE_MOVED, PROC_REF(on_hoistee_moved))
	RegisterSignal(AM, COMSIG_QDELETING, PROC_REF(on_hoistee_deleted))
	source_hook.layer = AM.layer + 0.1
	return TRUE

/obj/effect/hoist_hook/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	..()
	if(!over.Adjacent(user))
		return // carried over from the default proc

	if(use_check_and_message(user, USE_DISALLOW_SILICONS))
		return

	if (!source_hoist.hoistee)
		return
	if(!isturf(over) && !istype(over, /obj/structure/lattice/catwalk))
		return
	var/turf/desturf = get_turf(over)
	if(!desturf || !desturf.Adjacent(source_hoist.hoistee))
		return

	source_hoist.check_consistency()
	if(!source_hoist.hoistee)
		return

	var/atom/movable/load = source_hoist.hoistee
	load.forceMove(desturf)
	user.visible_message(SPAN_NOTICE("[visual_actor(user)] detaches \the [visual_actor(load)] from the hoist clamp."), SPAN_NOTICE("You detach \the [visual_actor(load)] from the hoist clamp."), SPAN_NOTICE("You hear something unclamp."))
	source_hoist.release_hoistee()

/// This will handle mobs unbuckling themselves.
/obj/effect/hoist_hook/unbuckle()
	. = ..()
	if(. && !QDELETED(source_hoist) && source_hoist.hoistee == .)
		source_hoist.release_hoistee()

/obj/structure/hoist
	icon = 'icons/obj/hoists.dmi'
	icon_state = "hoist_base"
	var/broken = 0
	density = TRUE
	anchored = TRUE
	name = "hoist"
	desc = "A manual hoist, uses a clamp and pulley to hoist things."
	var/atom/movable/hoistee
	var/hoistee_was_anchored = FALSE
	var/loading = FALSE
	var/movedir = UP
	var/obj/effect/hoist_hook/source_hook

/obj/structure/hoist/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "To load something onto the hook, click-drag the object you want to it to attach it."
	. += "Use an empty hand on the hoist to start the pulley lifting or lowering."
	. += "To remove something from the hook, click-drag the hook to a nearby turf."

/obj/structure/hoist/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(broken)
		. += "It looks broken, and the clamp has retracted back into the hoist. Seems like you'd have to re-deploy it to get it to work again."

/obj/structure/hoist/Initialize(mapload, ndir)
	. = ..()
	dir = ndir
	var/turf/newloc = get_step(src, dir)
	source_hook = new(newloc)
	source_hook.source_hoist = src

/obj/structure/hoist/Destroy()
	if(hoistee)
		release_hoistee()
	QDEL_NULL(src.source_hook)
	return ..()

/obj/effect/hoist_hook/Destroy()
	var/obj/structure/hoist/owner = source_hoist
	source_hoist = null
	if(!QDELETED(owner) && owner.source_hook == src)
		owner.release_hoistee()
		owner.source_hook = null
		owner.broken = TRUE
	if(buckled)
		unbuckle()
	return ..()

/// A load remains clamped only while it occupies the hook's turf.
/obj/structure/hoist/proc/check_consistency()
	if(hoistee && (QDELETED(hoistee) || QDELETED(source_hook) || hoistee.loc != source_hook.loc))
		release_hoistee()

/obj/structure/hoist/proc/on_hoistee_moved()
	SIGNAL_HANDLER
	check_consistency()

/obj/structure/hoist/proc/on_hoistee_deleted()
	SIGNAL_HANDLER
	release_hoistee()

/obj/structure/hoist/proc/release_hoistee()
	var/atom/movable/released = hoistee
	if(!released)
		return
	hoistee = null
	UnregisterSignal(released, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	if(source_hook?.buckled == released)
		source_hook.unbuckle()
	if(!QDELETED(released))
		released.anchored = hoistee_was_anchored
		if(isopenturf(released.loc))
			ADD_FALLING_ATOM(released)
	if(source_hook)
		source_hook.layer = initial(source_hook.layer)

/obj/structure/hoist/proc/break_hoist()
	if(broken)
		return
	broken = TRUE
	if(hoistee)
		release_hoistee()
	QDEL_NULL(source_hook)

/obj/structure/hoist/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
			return
		if(2.0)
			if(prob(50))
				qdel(src)
			else
				collapse_kit()
			return
		if(3.0)
			if(prob(50) && !broken)
				break_hoist()
			return

/obj/effect/hoist_hook/ex_act(severity)
	switch(severity)
		if(1.0)
			source_hoist.break_hoist()
			return
		if(2.0)
			if(prob(50))
				source_hoist.break_hoist()
			return
		if(3.0)
			if(prob(25))
				source_hoist.break_hoist()
			return


/obj/structure/hoist/attack_hand(mob/living/user)
	. = ..()
	if (!ishuman(user) || use_check_and_message(user, USE_DISALLOW_SILICONS))
		return

	if(broken)
		to_chat(user, SPAN_WARNING("The hoist is broken!"))
		return

	if (!can_move_dir(movedir)) // If you can't...
		movedir = movedir == UP ? DOWN : UP // switch directions!
		to_chat(user, SPAN_NOTICE("You switch the direction of the pulley."))
		return

	var/movtext = movedir == UP ? "raise" : "lower"
	var/load_mass

	if(hoistee)
		check_consistency()
		if(hoistee)
			load_mass = hoistee.get_effective_mass()

	if(load_mass) // A defined load means we're hoisting and it'll take time.
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] begins to [movtext] \the [visual_actor(hoistee)]!"), SPAN_NOTICE("You begin to [movtext] \the [visual_actor(hoistee)]!"), SPAN_NOTICE("You hear the sound of a crank."))

	// The pulley permits loads above the user's normal capacity, but the
	// relative strain determines how long the crank takes to operate.
	var/operation_time = load_mass ? clamp(2 SECONDS * (load_mass / user.get_lift_capacity()), 0.5 SECONDS, 10 SECONDS) : 0.5 SECONDS
	if (do_after(user, operation_time, src))
		. = move_dir(movedir)

	if(.)
		if(hoistee)
			user.visible_message(SPAN_NOTICE("[visual_actor(user)] [movtext]s \the [visual_actor(hoistee)]!"), SPAN_NOTICE("You [movtext] \the [visual_actor(hoistee)]!"), SPAN_NOTICE("You hear the sound of a crank."))
		else
			user.visible_message(SPAN_NOTICE("[visual_actor(user)] [movtext]s the clamp."), SPAN_NOTICE("You [movtext] the clamp."), SPAN_NOTICE("You hear the sound of a crank."))

/obj/structure/hoist/proc/collapse_kit()
	new /obj/item/hoist_kit(get_turf(src))
	qdel(src)

/obj/structure/hoist/verb/collapse_hoist()
	set name = "Collapse Hoist"
	set category = "Object"
	set src in range(1)

	if(use_check_and_message(usr, USE_DISALLOW_SILICONS))
		return

	if (hoistee)
		to_chat(usr, SPAN_NOTICE("You cannot collapse the hoist with \the [hoistee] attached!"))
		return

	collapse_kit()

/obj/structure/hoist/proc/can_move_dir(direction)
	if(broken || QDELETED(source_hook))
		return FALSE
	var/turf/T = get_turf(source_hook)
	var/turf/dest = direction == UP ? GET_TURF_ABOVE(T) : GET_TURF_BELOW(T)
	switch(direction)
		if (UP)
			if (!isopenturf(dest)) // can't move into a solid tile
				return FALSE
			if (source_hook in get_step(src, dir)) // you don't get to move above the hoist
				return FALSE
		if (DOWN)
			if (!isopenturf(get_turf(source_hook))) // can't move down through a solid tile
				return FALSE
			var/obj/structure/lattice/L = locate(/obj/structure/lattice, get_turf(source_hook))
			if(istype(L) && L.anchored) // if there's a lattice anchored to our turf, we can't go down
				return FALSE
	return !!dest

/obj/structure/hoist/proc/move_dir(direction)
	if (!can_move_dir(direction))
		return FALSE
	var/turf/T = get_turf(source_hook)
	var/turf/move_dest = direction == UP ? GET_TURF_ABOVE(T) : GET_TURF_BELOW(T)
	source_hook.forceMove(move_dest)
	if (hoistee)
		hoistee.hoist_act(move_dest)
	return TRUE

/atom/movable/proc/hoist_act(turf/dest)
	forceMove(dest)
	return TRUE
