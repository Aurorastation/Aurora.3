/obj/item/grab
	name = "grab"
	canremove = FALSE
	item_flags = ITEM_FLAG_NO_BLUDGEON
	pickup_sound = null
	drop_sound = null
	equip_sound = null
	w_class = INFINITY
	throw_range = 5

	var/icon_hand = BP_L_HAND

	var/atom/movable/grabbed = null
	var/mob/grabber = null
	var/singleton/grab/current_grab
	var/last_action = 0
	var/last_upgrade = 0
	var/special_target_functional
	var/resolving_hit
	var/target_zone
	var/choking = FALSE
	var/state_version = 0
	var/bench_pressing = FALSE
	var/mob/living/organ_signal_target
	var/done_struggle

/obj/item/grab/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	if(user != grabber || !validate_grab())
		return
	if(istype(current_grab, /singleton/grab/fireman))
		return
	if(!check_upgrade_cooldown())
		to_chat(user, SPAN_WARNING("You can't start carrying them just yet!"))
		return
	var/mob/living/carbon/human/grabber_human = astype(over)
	if(!grabber_human || grabber_human != grabber)
		return
	var/mob/living/carbon/human/grabbed_human = astype(grabbed)
	if(!grabbed_human)
		to_chat(grabber_human, SPAN_WARNING("You can only fireman carry humanoids!"))
		return
	if(grabber_human.get_lift_capacity() < grabbed_human.get_effective_mass())
		to_chat(grabber_human, SPAN_WARNING("\The [grabbed_human] weighs too much for you to fireman carry!"))
		return
	if(!has_grab_flags(GRAB_STOP_MOVE))
		to_chat(grabber_human, SPAN_WARNING("You need a stronger grip on \the [grabbed_human] to fireman carry them!"))
		return
	if(!grabber_human.get_empty_hand_slot())
		to_chat(grabber_human, SPAN_WARNING("You need a free hand to fireman carry \the [grabbed_human]!"))
		return

	grabber_human.visible_message(
		SPAN_NOTICE("[SPAN_BOLD("[grabber_human]")] starts lifting \the [grabbed] onto their shoulders..."),
		SPAN_NOTICE("You start lifting \the [grabbed] onto your shoulders...")
	)

	var/version = state_version
	var/zone = target_zone
	if(do_mob(grabber_human, grabbed_human, 3 SECONDS, TRUE))
		if(QDELETED(src) || !action_is_valid(grabber_human, grabbed_human, version, zone))
			return
		complete_fireman_carry()

/// Reserve the supporting hand before changing posture or buckling the passenger.
/obj/item/grab/proc/complete_fireman_carry()
	if(!validate_grab() || !ishuman(grabber) || !ishuman(grabbed) || grabbed == grabber || !has_grab_flags(GRAB_STOP_MOVE))
		return FALSE
	var/mob/living/carbon/human/carrier = grabber
	var/mob/living/carbon/human/passenger = grabbed
	if(istype(current_grab, /singleton/grab/fireman))
		return hand_reservation && hand_reservation.validate() && passenger.buckled_to == carrier
	if(carrier.incapacitated() || carrier.buckled || passenger.buckled_to || !passenger.can_be_buckled || length(passenger.pinned) || carrier.get_lift_capacity() < passenger.get_effective_mass())
		return FALSE
	if(!reserve_support_hand(carrier, support_type = /obj/item/offhand/carry))
		return FALSE
	var/singleton/grab/original_tag = current_grab
	if(!transfer(/singleton/grab/fireman))
		release_support_hand()
		return FALSE
	if(!carrier.buckle(passenger))
		if(!QDELETED(src))
			transfer(original_tag)
		return FALSE
	if(QDELETED(src) || !validate_grab())
		return FALSE
	hand_reservation.support.name = "supporting carry grip (\the [passenger])"
	hand_reservation.support.desc = "Your second grip on \the [passenger]. Releasing it puts them down."
	playsound(passenger.loc, 'sound/weapons/thudswoosh.ogg', 50, 1, -1)
	carrier.visible_message(SPAN_NOTICE("\The [carrier] lifts \the [passenger] onto [carrier.get_pronoun("his")] shoulders!"), SPAN_NOTICE("You lift \the [passenger] onto your shoulders!"))
	return TRUE

/obj/item/grab/on_support_lost()
	// Primary-hand removal has already started its own drop operation; do not re-enter it.
	if(!QDELETED(src) && istype(current_grab, /singleton/grab/fireman) && grabber?.is_holding(src))
		force_drop()

/obj/item/grab/proc/setup_grab(atom/movable/target, use_grab_state, defer_hand)
	current_grab = GET_SINGLETON(use_grab_state)
	if(!istype(current_grab))
		return INITIALIZE_HINT_QDEL
	grabber = loc
	if(!ismob(grabber) || !grabber.add_grab(src, defer_hand = defer_hand))
		return INITIALIZE_HINT_QDEL
	grabbed = target
	if(!ismovable(grabbed))
		return INITIALIZE_HINT_QDEL
	grabber.reset_pixel_shift()
	target_zone = grabber.get_target_zone()
	special_target_functional = current_grab.check_special_target(src)

	var/mob/living/grabbed_mob = get_grabbed_mob()
	if(grabbed_mob)
		grabbed_mob.reset_pixel_shift()
		grabbed_mob.update_icon()
		var/mob/living/carbon/human/H = grabbed_mob
		if(istype(H))
			var/obj/item/uniform = H.get_equipped_item(slot_w_uniform_str)
			if(uniform)
				uniform.add_fingerprint(grabber)

	LAZYADD(grabbed.grabbed_by, src)
	adjust_position()
	if(QDELETED(src))
		return INITIALIZE_HINT_QDEL
	action_used()
	INVOKE_ASYNC(grabber, TYPE_PROC_REF(/atom/movable, do_attack_animation), grabbed)
	playsound(grabbed.loc, 'sound/weapons/thudswoosh.ogg', 50, 1, -1)

	RegisterSignal(grabbed, COMSIG_MOVABLE_MOVED, PROC_REF(on_grabbed_move))
	RegisterSignal(grabbed, COMSIG_MOVABLE_SPACEMOVE, PROC_REF(on_grabbed_spacemove))
	RegisterSignal(grabbed, COMSIG_QDELETING, PROC_REF(on_participant_deleted))
	if(grabber != grabbed)
		// Catching a drifting target must stop its loop before it can pull away.
		qdel(grabbed.GetComponent(/datum/component/drift))
		RegisterSignal(grabber, COMSIG_QDELETING, PROC_REF(on_participant_deleted))
	var/atom/movable/screen/zone_sel/zone_sel = grabber.zone_sel
	if(istype(zone_sel))
		RegisterSignal(grabber, COMSIG_MOB_ZONE_SEL_CHANGE, PROC_REF(on_target_change))

	var/obj/item/organ/O = get_targeted_organ()
	if(grabbed_mob && O)
		name = "[name] (\the [grabbed_mob]'s [O.name])"
		organ_signal_target = grabbed_mob
		RegisterSignal(organ_signal_target, COMSIG_ORGAN_DISMEMBERED, PROC_REF(on_organ_loss))
		if(grabbed_mob != grabber)
			visible_message(SPAN_DANGER("\The [grabber] grabs [grabbed_mob]'s [O.name]!"))
		else
			visible_message(SPAN_NOTICE("\The [grabber] grabs [grabber.get_pronoun("his")] [O.name]."))
	else
		name = "[name] (\the [grabbed])"
		if(grabbed != grabber)
			visible_message(SPAN_NOTICE("\The [grabber] grabs \the [grabbed]."))
		else
			visible_message(SPAN_NOTICE("\The [grabber] grabs [grabber.get_pronoun("himself")]."))

	if(grabbed_mob && grabber?.a_intent == I_HURT)
		upgrade(TRUE)

	update_icon()
	refresh_grab_effects()
	if(!QDELETED(src) && !state_version)
		current_grab.enter_as_up(src)

/obj/item/grab/Initialize(mapload, atom/movable/target, use_grab_state, defer_hand)
	. = ..(mapload)
	if (. == INITIALIZE_HINT_QDEL)
		return

	return setup_grab(target, use_grab_state, defer_hand)

/obj/item/grab/get_examine_text(mob/user, distance, is_adjacent, infix, suffix, get_extended)
	SHOULD_CALL_PARENT(FALSE)
	var/grab_descriptor = current_grab.action_verb
	var/is_passive = !has_grab_flags(GRAB_FORCE_HARM|GRAB_RESTRAINS)
	var/line = "[user == grabber ? "You are" : "[grabber] is"] [grab_descriptor] [user == grabbed ? "you" : "this"][is_passive ? "." : "!"]"
	. = grabbed?.get_examine_text(user, distance, is_adjacent, infix, suffix, get_extended) + (is_passive ? FONT_SMALL(line) : SPAN_DANGER(line))
	if(user == grabber && current_grab.desc)
		. += SPAN_NOTICE("[current_grab.name]: [current_grab.desc]")

/obj/item/grab/mob_can_unequip(mob/M, slot, disable_warning = FALSE, dropping = FALSE)
	return dropping

/obj/item/grab/can_swap_hands(mob/user)
	return FALSE

/// Check ownership and range before processing a grab or executing an action.
/obj/item/grab/proc/validate_grab(check_carry = TRUE, check_range = TRUE)
	if(QDELETED(src))
		return FALSE
	if(!current_grab || QDELETED(grabber) || QDELETED(grabbed) || loc != grabber || !isturf(grabber.loc) || !isturf(grabbed.loc) || (check_range && !grabber.IsMultiZAdjacent(grabbed)))
		qdel(src)
		return FALSE
	var/mob/living/living_grabber = astype(grabber)
	if(living_grabber?.has_had_gripper && !living_grabber.is_holding(src))
		qdel(src)
		return FALSE
	var/mob/living/carbon/human/human_grabber = astype(grabber)
	if(human_grabber)
		var/slot = human_grabber.get_bp_holding(src)
		var/obj/item/organ/external/gripper = human_grabber.get_organ(slot)
		if(!gripper || !gripper.is_usable() || ORGAN_IS_DISLOCATED(gripper) || !human_grabber.can_fine_manipulate(slot))
			qdel(src)
			return FALSE
	if(check_carry && istype(current_grab, /singleton/grab/fireman))
		if(!hand_reservation || !hand_reservation.validate())
			if(!QDELETED(src))
				qdel(src)
			return FALSE
		if(grabbed.buckled_to != grabber || grabber.buckled != grabbed)
			qdel(src)
			return FALSE
	return TRUE

/obj/item/grab/process()
	if(validate_grab())
		current_grab.do_process(src)

/obj/item/grab/attack_self()
	if(!validate_grab())
		return TRUE
	if(current_grab.upgrade)
		upgrade()
		return TRUE
	current_grab.hit_with_grab(src, grabbed, TRUE)

/obj/item/grab/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(QDELETED(src) || !current_grab || !grabber || proximity_flag) // Close-range is handled in resolve_attackby().
		return
	if(current_grab.hit_with_grab(src, target, proximity_flag))
		return
	. = ..()

/obj/item/grab/resolve_attackby(atom/A, mob/user, click_parameters)
	if(!user.can_use_held_item(src))
		return TRUE
	if(user != grabber || !validate_grab())
		return TRUE
	if(isturf(A) && shift_grabbed_item(A, user, click_parameters))
		return TRUE
	var/version = state_version
	if(A.grab_attack(src, user))
		return TRUE
	// Target-specific interactions can yield and release or retarget this grip.
	if(!validate_grab() || state_version != version || QDELETED(A))
		return TRUE
	current_grab.hit_with_grab(src, A, get_dist(user, A) <= 1)
	return TRUE

/// After grab validation, clicking a loose item's own turf aligns it to the table grid.
/obj/item/grab/proc/shift_grabbed_item(turf/target, mob/user, click_parameters)
	var/obj/item/item = astype(grabbed)
	if(!item || item.loc != target || item.anchored || item.buckled_to || item.buckled)
		return FALSE
	if(user != grabber || !user.Adjacent(target))
		return FALSE
	if(!item.align_to_grid(click_parameters, animate = TRUE))
		return FALSE
	item.add_fingerprint(user)
	user.setClickCooldown(DEFAULT_QUICK_COOLDOWN)
	return TRUE

/// Preview the item without releasing the grip. Keep the grip ref for stale UI checks.
/proc/storage_candidate(obj/item/held)
	if(!istype(held, /obj/item/grab))
		return held
	var/obj/item/grab/grip = held
	if(isitem(grip.grabbed) && !QDELETED(grip.grabbed))
		return grip.grabbed

/// Only after the destination accepts the item, convert a loose grip to a normal pickup.
/mob/proc/prepare_storage_item(obj/item/held)
	if(!held || held != get_active_hand())
		return
	var/obj/item/item = storage_candidate(held)
	if(item == held)
		return held
	var/obj/item/grab/grip = held
	if(!item || grip.grabber != src || !grip.validate_grab() || !canClick() || incapacitated() || restrained())
		return
	if(item.anchored || item.buckled || item.buckled_to || (item.item_flags & ITEM_FLAG_NO_MOVE) || !item.Adjacent(src))
		return
	if(!drop_item())
		return
	item.try_pickup(src)
	if(!QDELETED(item) && get_active_hand() == item)
		return item

/obj/item/grab/dropped()
	. = ..()
	if(!QDELETED(src))
		qdel(src)

/obj/item/grab/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(!QDELETED(src) && grabbed)
		validate_grab()

/obj/item/grab/forceMove(atom/destination)
	if(QDELETED(src))
		return FALSE
	return ..()

/obj/item/grab/Destroy()
	var/atom/movable/old_grabbed = grabbed
	var/mob/old_grabber = grabber
	var/mob/living/old_victim = get_grabbed_mob()
	state_version++
	choking = FALSE
	resolving_hit = FALSE
	if(current_grab)
		current_grab.on_exit(src, null)
	if(organ_signal_target)
		UnregisterSignal(organ_signal_target, COMSIG_ORGAN_DISMEMBERED)
		organ_signal_target = null
	if(grabbed)
		UnregisterSignal(grabbed, COMSIG_QDELETING)
		UnregisterSignal(grabbed, COMSIG_MOVABLE_MOVED)
		UnregisterSignal(grabbed, COMSIG_MOVABLE_SPACEMOVE)
		LAZYREMOVE(grabbed.grabbed_by, src)
		if(!QDELETED(grabbed) && grabber && grabbed.buckled_to == grabber)
			grabber.unbuckle()
		grabbed = null
	if(grabber)
		if(grabber != old_grabbed)
			UnregisterSignal(grabber, COMSIG_QDELETING)
		UnregisterSignal(grabber, COMSIG_MOB_ZONE_SEL_CHANGE)
		grabber = null
	current_grab = null
	if(old_grabber)
		old_grabber.u_equip(src)
		if(old_grabber.client)
			old_grabber.client.screen -= src
	screen_loc = null
	. = ..()
	if(!QDELETED(old_grabbed))
		if(ismob(old_grabbed))
			old_grabbed.reset_offsets(5)
		old_grabbed.reset_plane_and_layer()
	if(!QDELETED(old_victim))
		old_victim.update_canmove()
	if(!QDELETED(old_grabber))
		old_grabber.update_equipment_speed_mods()

/obj/item/grab/proc/on_participant_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/obj/item/grab/proc/on_target_change(atom/movable/screen/zone_sel/zone, old_sel, new_sel)
	if(target_zone == new_sel)
		return
	var/old_zone = target_zone
	state_version++
	choking = FALSE
	resolving_hit = FALSE
	target_zone = new_sel
	if(ishuman(get_grabbed_mob()) && !istype(get_targeted_organ(), /obj/item/organ))
		current_grab.let_go(src)
		return
	current_grab.on_target_change(src, old_zone, new_sel)

/obj/item/grab/proc/on_organ_loss(mob/victim, obj/item/organ/lost)
	if(organ_signal_target != victim)
		stack_trace("A grab switched affecting targets without re-registering properly.")
		return
	var/obj/item/organ/O = get_targeted_organ()
	if(!istype(O))
		current_grab.let_go(src)
		return
	if(lost != O)
		return
	current_grab.let_go(src)

/obj/item/grab/proc/is_passive_grab()
	return istype(current_grab, /singleton/grab/normal/passive) || current_grab?.type == /singleton/grab/simple

/// Object steering and mutual holds face the target; one-way mob dragging does not.
/obj/item/grab/proc/should_face_grabbed()
	if(!ismob(grabbed))
		return TRUE
	for(var/obj/item/grab/reciprocal as anything in grabber.grabbed_by)
		if(!QDELETED(reciprocal) && reciprocal.current_grab && reciprocal.grabber == grabbed && reciprocal.grabbed == grabber && reciprocal.loc == grabbed)
			return TRUE
	return FALSE

/obj/item/grab/proc/on_grabbed_spacemove(datum/source, movement_dir, continuous_move)
	SIGNAL_HANDLER
	if(QDELETED(src) || QDELETED(grabber) || QDELETED(grabbed) || grabbed == grabber || loc != grabber || !isturf(grabber.loc) || !isturf(grabbed.loc))
		return
	var/mob/living/holder = astype(grabber)
	if(holder?.has_had_gripper && !holder.is_holding(src))
		return
	// Following and swaps can temporarily separate the participants mid-step.
	// Their movement hooks check range once both have arrived.
	return COMSIG_MOVABLE_STOP_SPACEMOVE

/obj/item/grab/proc/on_grabbed_move()
	if(QDELETED(grabbed) || !isturf(grabbed.loc))
		force_drop()
		return
	if(get_dist_3d(grabber, grabbed) <= 1 || grabbed.moving_diagonally == FIRST_DIAG_STEP)
		return
	var/mob/living/moving_holder = astype(grabbed)
	if(is_passive_grab() && moving_holder)
		for(var/obj/item/grab/reciprocal as anything in moving_holder.get_active_grabs())
			if(!QDELETED(reciprocal) && reciprocal.grabbed == grabber && reciprocal.is_passive_grab())
				// The moving holder's follow hook runs after Moved(). Let both people arrive
				// before checking the reverse grip's range, including diagonal and vertical steps.
				addtimer(CALLBACK(src, PROC_REF(validate_grab)), 1, TIMER_UNIQUE | TIMER_OVERRIDE)
				return
	force_drop()

/obj/item/grab/proc/force_drop()
	if(grabber)
		grabber.drop_from_inventory(src)
	else
		qdel(src)

/// This actually returns only if the mob is mob/living. I hate life
/obj/item/grab/proc/get_grabbed_mob()
	var/mob/living/potential_mob = astype(grabbed, /obj)?.buckled || grabbed
	return astype(potential_mob)

/obj/item/grab/proc/get_targeted_organ()
	var/mob/living/carbon/human/H = get_grabbed_mob()
	if(istype(H))
		. = GET_EXTERNAL_ORGAN(H, check_zone(target_zone, H))

/obj/item/grab/proc/resolve_item_attack(mob/living/M, obj/item/I, target_zone)
	if(M == grabber && ishuman(M) && I && M.a_intent == I_HURT && has_grab_flags(GRAB_FORCE_HARM))
		var/mob/living/victim = get_grabbed_mob()
		if(check_zone(target_zone, victim) == check_zone(src.target_zone, victim))
			return current_grab.resolve_item_attack(src, M, I, target_zone)
	return 0

/obj/item/grab/proc/action_is_valid(mob/user, mob/victim, version, zone)
	return !QDELETED(src) && !QDELETED(victim) && !QDELETED(user) && loc == user && grabber == user && grabbed == victim && state_version == version && target_zone == zone && user.Adjacent(victim)

/obj/item/grab/proc/action_used()
	last_action = world.time
	leave_forensic_traces()

/obj/item/grab/proc/check_action_cooldown()
	var/mob/living/carbon/human/grabbed_human = astype(grabbed)
	var/grab_mod = grabbed_human ? grabbed_human.species?.grab_mod : 1
	return (world.time >= last_action + (current_grab.action_cooldown * grab_mod))

/obj/item/grab/proc/check_upgrade_cooldown()
	var/mob/living/carbon/human/grabbed_human = astype(grabbed)
	var/grab_mod = grabbed_human ? grabbed_human.species?.grab_mod : 1
	return (world.time >= last_upgrade + (current_grab.upgrade_cooldown * grab_mod))

/obj/item/grab/proc/leave_forensic_traces()
	if(ishuman(grabbed))
		var/mob/living/carbon/human/grabbed_mob = grabbed
		var/obj/item/organ/O = GET_EXTERNAL_ORGAN(grabbed_mob, target_zone)
		if(istype(O))
			var/obj/item/I = grabbed_mob.get_covering_equipped_item(O.body_parts_covered)
			if(istype(I))
				I.add_fingerprint(grabber)

/// One transition path owns invalidation, state hooks, positioning, and movement effects.
/obj/item/grab/proc/change_grab_state(singleton/grab/new_grab, enter_as_up = FALSE)
	if(!istype(new_grab) || !validate_grab(check_carry = FALSE))
		return FALSE
	if(istype(new_grab, /singleton/grab/fireman))
		if(!hand_reservation || !istype(hand_reservation.support, /obj/item/offhand/carry) || !hand_reservation.validate())
			return FALSE
	var/singleton/grab/old_grab = current_grab
	state_version++
	choking = FALSE
	resolving_hit = FALSE
	done_struggle = FALSE
	old_grab.on_exit(src, new_grab)
	if(QDELETED(src))
		return FALSE
	current_grab = new_grab
	last_upgrade = world.time
	special_target_functional = current_grab.check_special_target(src)
	adjust_position()
	if(QDELETED(src))
		return FALSE
	update_icon()
	leave_forensic_traces()
	refresh_grab_effects()
	if(QDELETED(src))
		return FALSE
	if(enter_as_up)
		current_grab.enter_as_up(src)
	return !QDELETED(src)

/obj/item/grab/proc/refresh_grab_effects()
	var/mob/living/victim = get_grabbed_mob()
	if(!QDELETED(victim))
		victim.update_canmove()
	if(!QDELETED(grabber))
		grabber.update_equipment_speed_mods()

/obj/item/grab/proc/upgrade(bypass_cooldown = FALSE)
	if(!validate_grab())
		return FALSE
	if(!bypass_cooldown && !check_upgrade_cooldown())
		to_chat(grabber, SPAN_WARNING("You need to wait before tightening your grip again."))
		return FALSE
	var/singleton/grab/new_grab = current_grab.upgrade(src)
	return new_grab && change_grab_state(new_grab, TRUE)

/obj/item/grab/proc/transfer(grab_tag)
	var/singleton/grab/new_grab = GET_SINGLETON(grab_tag)
	return change_grab_state(new_grab, TRUE)

/obj/item/grab/proc/downgrade()
	if(!validate_grab())
		return FALSE
	var/singleton/grab/new_grab = current_grab.downgrade(src)
	return !QDELETED(src) && new_grab && change_grab_state(new_grab)

/obj/item/grab/update_icon()
	. = ..()
	if(!current_grab || QDELETED(grabbed))
		return
	var/mob/living/holder = astype(grabber)
	if(holder)
		icon_hand = holder.get_held_item_slot_side(holder.get_bp_holding(src)) || BP_L_HAND
	if(current_grab.grab_icon)
		icon = current_grab.grab_icon
	if(current_grab.grab_icon_state)
		icon_state = "[current_grab.grab_icon_state]_base"
	if(current_grab.grab_color)
		color = current_grab.grab_color
	ClearOverlays()
	QDEL_LIST(vis_contents)
	remove_filter("grab_effect")
	var/mutable_appearance/item_overlay = new(grabbed.appearance)
	item_overlay.alpha = 170
	item_overlay.plane = plane
	item_overlay.layer = layer
	item_overlay.reset_offsets()

	var/icon/grab_icon = icon(icon, icon_state)

	item_overlay.add_filter("grab_mask", 0, alpha_mask_filter(icon = grab_icon))

	var/list/overlays_to_add = list(item_overlay)

	overlays_to_add += image(icon, loc, "[current_grab.grab_hand_state]_[icon_hand]", layer + 0.1)

	if(current_grab.grab_text_state)
		var/image/text_overlay = image(icon, loc, "[current_grab.grab_text_state]_text", layer + 0.2)
		text_overlay.add_filter("text_effect", 1, drop_shadow_filter(x = 0, y = 0, size = 4))
		overlays_to_add += text_overlay

	var/is_special_anim = ispath(current_grab.grab_special_state)
	if(!is_special_anim && istext(current_grab.grab_special_state))
		overlays_to_add += image(icon, loc, "[current_grab.grab_special_state]", layer + 0.3)

	for(var/mutable_appearance/OV as anything in overlays_to_add) // todo replace this with atom coloring
		OV.color = color
		for(var/overlay_index in 1 to length(OV.overlays))
			var/mutable_appearance/child_overlay = new(OV.overlays[overlay_index])
			child_overlay.color = color
			child_overlay.add_filter("grab_mask", 0, alpha_mask_filter(icon = grab_icon))
			OV.overlays[overlay_index] = child_overlay

		for(var/underlay_index in 1 to length(OV.underlays))
			var/mutable_appearance/child_underlay = new(OV.underlays[underlay_index])
			child_underlay.color = color
			child_underlay.add_filter("grab_mask", 0, alpha_mask_filter(icon = grab_icon))
			OV.underlays[underlay_index] = child_underlay

	AddOverlays(overlays_to_add)

	if(is_special_anim)
		var/mob/living/carbon/human/grabbed_human = astype(grabbed)
		var/grab_mod = grabbed_human ? grabbed_human.species?.grab_mod : 1
		var/obj/effect/overlay/temp/grab_special_animation/grab_effect = new current_grab.grab_special_state(loc, grab_mod * (current_grab.upgrade_cooldown / 40), "[REF(src)]")
		add_filter("grab_effect", 1, layering_filter(render_source = grab_effect.render_target, blend_mode = BLEND_INSET_OVERLAY))
		vis_contents += grab_effect
		grab_effect.do_animate()

/obj/item/grab/proc/throw_held()
	if(!validate_grab())
		return
	return current_grab.throw_held(src)

/obj/item/grab/proc/handle_resist(expected_version = null)
	if(!isnull(expected_version) && expected_version != state_version)
		return
	if(validate_grab())
		current_grab.handle_resist(src)

/obj/item/grab/proc/adjust_position(force = FALSE)
	if(QDELETED(src))
		return FALSE
	if(QDELETED(grabber) || QDELETED(grabbed) || !current_grab || !isturf(grabber.loc) || !isturf(grabbed.loc))
		qdel(src)
		return FALSE
	if(force && grabbed.loc != grabber.loc)
		grabbed.forceMove(grabber.loc)
	if(QDELETED(src))
		return FALSE
	if(QDELETED(grabber) || QDELETED(grabbed) || !grabber.IsMultiZAdjacent(grabbed))
		qdel(src)
		return FALSE

	if(grabber.loc != grabbed.loc && !(current_grab.grab_flags & GRAB_WALK_FORWARD) && should_face_grabbed())
		grabber.set_dir(get_dir(grabber, grabbed))
	if(current_grab.grab_flags & GRAB_SHARE_TILE)
		if(grabbed.loc != grabber.loc)
			grabbed.forceMove(grabber.loc)
		if(QDELETED(src) || QDELETED(grabbed))
			return FALSE
		grabbed.set_dir(grabber.dir)
	// Grabs control mob poses; dragged objects keep their existing pixel offsets.
	if(ismob(grabbed) && !bench_pressing)
		grabbed.reset_offsets(5)
	grabbed.reset_plane_and_layer()
	return TRUE

/obj/item/grab/attackby(obj/item/attacking_item, mob/user, params)
	if(user == grabber)
		return current_grab.item_attack(src, attacking_item)
	return FALSE

/obj/item/grab/proc/point_blank_mult()
	return current_grab.point_blank_mult

/obj/item/grab/proc/damage_stage()
	return current_grab.damage_stage

/obj/item/grab/proc/grab_slowdown()
	// Medical beds roll freely; do not impose the generic minimum dragging delay.
	var/obj/structure/bed/roller/roller = astype(grabbed)
	if(roller)
		return roller.slowdown
	. = ceil(grabbed?.get_object_size() * current_grab.grab_slowdown)
	. /= (grabbed?.movable_flags & MOVABLE_FLAG_WHEELED) ? 2 : 1
	. = max(., 1)

/obj/item/grab/proc/grabber_moved()
	if(QDELETED(grabbed) || QDELETED(grabber) || !current_grab)
		return
	grabbed.glide_size = grabber.glide_size
	current_grab.grabber_moved(src)

/obj/item/grab/proc/resolve_openhand_attack()
	return current_grab.resolve_openhand_attack(src)

/obj/item/grab/proc/has_grab_flags(var/flags)
	return current_grab && (current_grab.grab_flags & flags)

/obj/item/grab/proc/bench_press_carried_person(mob/living/carbon/human/user)
	if(bench_pressing || !has_grab_flags(GRAB_WIELDED) || !grabbed || grabber != user || grabbed.buckled_to != user)
		return FALSE
	if(user.incapacitated())
		return FALSE
	if(!user.isSynthetic() && user.nutrition < 50)
		to_chat(user, SPAN_WARNING("You need more energy before you can bench press someone."))
		return FALSE

	var/lift_capacity = user.get_lift_capacity()
	var/carried_mass = grabbed.mass
	var/starting_pixel_y = grabbed.pixel_y
	var/lift_height = lift_capacity >= carried_mass ? 10 : 3
	bench_pressing = TRUE

	user.visible_message(
		SPAN_NOTICE("\The [user] braces and starts bench pressing \the [grabbed]!"),
		SPAN_NOTICE("You brace and start bench pressing \the [grabbed]!")
	)
	animate(grabbed, pixel_y = starting_pixel_y + lift_height, time = 0.5 SECONDS, easing = QUAD_EASING | EASE_OUT)
	if(!do_after(user, 0.5 SECONDS, grabbed, DO_EXERCISE))
		if(!QDELETED(src))
			bench_pressing = FALSE
			adjust_position()
		return FALSE
	if(QDELETED(src) || !grabbed || grabbed.buckled_to != user)
		if(!QDELETED(src))
			bench_pressing = FALSE
			adjust_position()
		return FALSE

	animate(grabbed, pixel_y = starting_pixel_y, time = 0.5 SECONDS, easing = QUAD_EASING | EASE_IN)
	if(!do_after(user, 0.5 SECONDS, grabbed, DO_EXERCISE))
		if(!QDELETED(src))
			bench_pressing = FALSE
			adjust_position()
		return FALSE

	if(QDELETED(src) || !grabbed || grabbed.buckled_to != user)
		if(!QDELETED(src))
			bench_pressing = FALSE
			adjust_position()
		return FALSE
	bench_pressing = FALSE
	adjust_position()

	if(lift_capacity < carried_mass)
		user.visible_message(
			SPAN_NOTICE("\The [user] only manages to lift \the [grabbed] part of the way before lowering them again."),
			SPAN_NOTICE("You only manage to lift \the [grabbed] part of the way before lowering them again.")
		)
		return FALSE

	var/effort_ratio = carried_mass / lift_capacity
	var/effort_message
	if(effort_ratio >= 0.9)
		effort_message = "with great effort"
	else if(effort_ratio >= 0.7)
		effort_message = "while straining"
	else if(effort_ratio >= 0.5)
		effort_message = "without much trouble"
	else
		effort_message = "with ease"

	if(!user.isSynthetic())
		var/exertion_level = clamp(ceil(carried_mass / 40), 1, 5)
		user.adjustNutritionLoss(exertion_level * 5 * HUNGER_FACTOR)
		user.adjustHydrationLoss(exertion_level * 5 * THIRST_FACTOR)
	user.visible_message(
		SPAN_NOTICE("\The [user] bench presses \the [grabbed] [effort_message]!"),
		SPAN_NOTICE("You bench press \the [grabbed] [effort_message]!")
	)
	return TRUE
