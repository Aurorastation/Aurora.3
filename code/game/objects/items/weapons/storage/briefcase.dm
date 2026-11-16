/obj/item/storage/briefcase
	name = "briefcase"
	desc = "It's made of AUTHENTIC faux-leather and has a price-tag still attached. Its owner must be a real professional."
	icon = 'icons/obj/storage/briefcase.dmi'
	icon_state = "briefcase"
	item_state = "briefcase"
	contained_sprite = TRUE
	obj_flags = OBJ_FLAG_CONDUCTABLE
	force = 18
	throw_speed = 1
	throw_range = 4
	w_class = WEIGHT_CLASS_BULKY
	max_w_class = WEIGHT_CLASS_NORMAL
	max_storage_space = DEFAULT_LARGEBOX_STORAGE
	use_sound = 'sound/items/storage/briefcase.ogg'
	drop_sound = 'sound/items/drop/backpack.ogg'
	pickup_sound = 'sound/items/pickup/backpack.ogg'
	var/obj/item/handcuffs/tether_cuffs
	var/obj/structure/tether_target
	var/mob/living/carbon/human/tether_wearer
	var/tether_hand_slot
	var/tether_previous_canremove = TRUE
	var/tether_added_no_move = FALSE
	var/restoring_wrist_tether = FALSE

/obj/item/storage/briefcase/Destroy()
	clear_tether()
	return ..()

/obj/item/storage/briefcase/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Set the briefcase down and use handcuffs on it to tether it to an anchored structure, yourself, or an adjacent person you are aggressively grabbing."
	. += "A briefcase tethered to a person occupies one of their hands and cannot be dropped. Another person can unlock it, and severing the occupied hand releases it."

/obj/item/storage/briefcase/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance <= 1 && tether_target)
		. += "It is tethered to \the [tether_target] with [tether_cuffs]."
	else if(distance <= 1 && tether_wearer)
		. += "It is cuffed to [tether_wearer]'s [tether_hand_slot == slot_l_hand ? "left" : "right"] wrist with [tether_cuffs]."

/obj/item/storage/briefcase/attack_hand(mob/user)
	if(tether_target && loc != user)
		user.visible_message(SPAN_NOTICE("\The [user] begins removing [tether_cuffs] securing \the [src] to \the [tether_target]."), SPAN_NOTICE("You begin removing [tether_cuffs] securing \the [src] to \the [tether_target]."))
		if(do_after(user, 5 SECONDS, src) && tether_target && user.Adjacent(src))
			user.visible_message(SPAN_NOTICE("\The [user] removes [tether_cuffs] from \the [src]."), SPAN_NOTICE("You remove [tether_cuffs] from \the [src]."))
			clear_tether(user)
		return
	if(tether_wearer && user != tether_wearer)
		unlock_wrist_tether(user)
		return
	return ..()

/obj/item/storage/briefcase/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/handcuffs))
		if(tether_target || tether_wearer)
			to_chat(user, SPAN_WARNING("\The [src] is already tethered."))
			return TRUE
		if(!isturf(loc))
			to_chat(user, SPAN_WARNING("You must set \the [src] down before tethering it."))
			return TRUE

		var/list/possible_targets = list()
		for(var/obj/structure/possible_target in loc)
			if(possible_target != src && possible_target.anchored)
				possible_targets += possible_target
		for(var/mob/living/carbon/human/possible_wearer in range(1, src))
			if(can_tether_to_person(possible_wearer, user))
				possible_targets += possible_wearer
		if(!length(possible_targets))
			to_chat(user, SPAN_WARNING("There is nothing here that you can tether \the [src] to."))
			return TRUE

		var/atom/movable/selected_target
		if(length(possible_targets) == 1)
			selected_target = possible_targets[1]
		else
			selected_target = tgui_input_list(user, "What do you want to tether the briefcase to?", "Tether Briefcase", possible_targets)
		if(!selected_target)
			return TRUE

		var/selected_hand_slot
		var/mob/living/carbon/human/selected_wearer
		if(istype(selected_target, /mob/living/carbon/human))
			selected_wearer = selected_target
			var/list/free_hands = get_tetherable_hands(selected_wearer)
			if(!can_tether_to_person(selected_wearer, user) || !length(free_hands) || attacking_item.loc != user)
				to_chat(user, SPAN_WARNING("You can no longer tether \the [src] to \the [selected_wearer]."))
				return TRUE
			if(length(free_hands) == 1)
				selected_hand_slot = free_hands[1]
			else
				var/hand_choice = tgui_input_list(user, "Which wrist do you want to tether the briefcase to?", "Tether Briefcase", list("Left wrist", "Right wrist"))
				if(!hand_choice)
					return TRUE
				selected_hand_slot = hand_choice == "Left wrist" ? slot_l_hand : slot_r_hand
		else
			var/obj/structure/selected_structure = selected_target
			if(!selected_structure.anchored || selected_structure.loc != loc || attacking_item.loc != user)
				to_chat(user, SPAN_WARNING("You can no longer tether \the [src] to \the [selected_structure]."))
				return TRUE

		user.visible_message(SPAN_NOTICE("\The [user] begins securing \the [src] to \the [selected_target] with [attacking_item]."), SPAN_NOTICE("You begin securing \the [src] to \the [selected_target] with [attacking_item]."))
		var/obj/item/handcuffs/cuffs = attacking_item
		playsound(src, cuffs.cuff_sound, 30, TRUE, -2)
		if(!do_after(user, 3 SECONDS, src) || attacking_item.loc != user)
			return TRUE
		if(selected_wearer)
			if(!can_tether_to_person(selected_wearer, user) || !(selected_hand_slot in get_tetherable_hands(selected_wearer)))
				to_chat(user, SPAN_WARNING("You can no longer tether \the [src] to \the [selected_wearer]."))
				return TRUE
			if(!selected_wearer.equip_to_slot_if_possible(src, selected_hand_slot, disable_warning = TRUE))
				to_chat(user, SPAN_WARNING("You cannot secure \the [src] to [selected_wearer]'s wrist."))
				return TRUE
		else
			var/obj/structure/revalidated_structure = selected_target
			if(!revalidated_structure.anchored || revalidated_structure.loc != loc)
				to_chat(user, SPAN_WARNING("You can no longer tether \the [src] to \the [revalidated_structure]."))
				return TRUE

		user.drop_from_inventory(cuffs, get_turf(user))
		cuffs.moveToNullspace()
		tether_cuffs = cuffs
		if(selected_wearer)
			tether_wearer = selected_wearer
			tether_hand_slot = selected_hand_slot
			tether_previous_canremove = canremove
			canremove = FALSE
			if(!(item_flags & ITEM_FLAG_NO_MOVE))
				item_flags |= ITEM_FLAG_NO_MOVE
				tether_added_no_move = TRUE
			RegisterSignal(src, COMSIG_MOVABLE_MOVED, PROC_REF(wrist_tether_moved))
			RegisterSignal(tether_wearer, COMSIG_LIMB_LOSS, PROC_REF(wrist_tether_limb_lost))
			RegisterSignal(tether_wearer, COMSIG_QDELETING, PROC_REF(tether_broken))
			if(user != tether_wearer)
				admin_attack_log(user, tether_wearer, "Cuffed a briefcase to", "Had a briefcase cuffed to their wrist by", "cuffed a briefcase to the wrist of")
		else
			tether_target = selected_target
			anchored = TRUE
			RegisterSignal(tether_target, COMSIG_QDELETING, PROC_REF(tether_broken))
			RegisterSignal(tether_target, COMSIG_MOVABLE_MOVED, PROC_REF(tether_broken))
		user.visible_message(SPAN_NOTICE("\The [user] secures \the [src] to \the [selected_target] with [tether_cuffs]."), SPAN_NOTICE("You secure \the [src] to \the [selected_target] with [tether_cuffs]."))
		return TRUE

	if((tether_target || tether_wearer) && istype(tether_cuffs, /obj/item/handcuffs/cable) && attacking_item.tool_behaviour == TOOL_WIRECUTTER)
		user.visible_message(SPAN_NOTICE("\The [user] begins cutting [tether_cuffs] securing \the [src]."), SPAN_NOTICE("You begin cutting [tether_cuffs] securing \the [src]."))
		playsound(src, 'sound/items/Wirecutter.ogg', 50, TRUE)
		if(do_after(user, 3 SECONDS, src) && (tether_target || tether_wearer) && user.Adjacent(src))
			var/obj/item/handcuffs/cut_cuffs = tether_cuffs
			user.visible_message(SPAN_NOTICE("\The [user] cuts [cut_cuffs] from \the [src]."), SPAN_NOTICE("You cut [cut_cuffs] from \the [src]."))
			clear_tether()
			qdel(cut_cuffs)
		return TRUE

	return ..()

/obj/item/storage/briefcase/do_additional_pickup_checks(mob/user)
	if(tether_target)
		to_chat(user, SPAN_WARNING("\The [src] is tethered to \the [tether_target]."))
		return FALSE
	return ..()

/obj/item/storage/briefcase/proc/clear_tether(mob/user)
	if(tether_target)
		UnregisterSignal(tether_target, list(COMSIG_QDELETING, COMSIG_MOVABLE_MOVED))
	if(tether_wearer)
		UnregisterSignal(tether_wearer, list(COMSIG_LIMB_LOSS, COMSIG_QDELETING))
		UnregisterSignal(src, COMSIG_MOVABLE_MOVED)
	tether_target = null
	tether_wearer = null
	tether_hand_slot = null
	restoring_wrist_tether = FALSE
	anchored = initial(anchored)
	canremove = tether_previous_canremove
	if(tether_added_no_move)
		item_flags &= ~ITEM_FLAG_NO_MOVE
		tether_added_no_move = FALSE
	if(tether_cuffs)
		tether_cuffs.forceMove(get_turf(src))
		if(user)
			user.put_in_hands(tether_cuffs)
		tether_cuffs = null

/obj/item/storage/briefcase/proc/tether_broken(atom/movable/source)
	SIGNAL_HANDLER
	clear_tether()

/obj/item/storage/briefcase/proc/can_tether_to_person(mob/living/carbon/human/target, mob/user)
	if(!istype(target) || target == tether_wearer || !user.Adjacent(target) || !Adjacent(target) || !length(get_tetherable_hands(target)))
		return FALSE
	if(target == user || isrobot(user))
		return TRUE
	for(var/obj/item/grab/G in target.grabbed_by)
		if(G.assailant == user && G.state >= GRAB_AGGRESSIVE)
			return TRUE
	return FALSE

/obj/item/storage/briefcase/proc/get_tetherable_hands(mob/living/carbon/human/target)
	var/list/free_hands = list()
	if(target.has_organ_for_slot(slot_l_hand) && !target.l_hand)
		free_hands += slot_l_hand
	if(target.has_organ_for_slot(slot_r_hand) && !target.r_hand)
		free_hands += slot_r_hand
	return free_hands

/obj/item/storage/briefcase/proc/unlock_wrist_tether(mob/user)
	if(!tether_wearer || user == tether_wearer || !user.Adjacent(tether_wearer))
		if(user == tether_wearer)
			to_chat(user, SPAN_WARNING("You cannot unlock the cuff securing \the [src] to your own wrist."))
		return FALSE
	var/mob/living/carbon/human/secured_wearer = tether_wearer
	user.visible_message(SPAN_NOTICE("\The [user] begins unlocking [tether_cuffs] securing \the [src] to [secured_wearer]'s wrist."), SPAN_NOTICE("You begin unlocking [tether_cuffs] securing \the [src] to [secured_wearer]'s wrist."))
	if(!do_after(user, 5 SECONDS, secured_wearer) || tether_wearer != secured_wearer || !user.Adjacent(secured_wearer))
		return FALSE
	user.visible_message(SPAN_NOTICE("\The [user] unlocks [tether_cuffs] securing \the [src] to [secured_wearer]'s wrist."), SPAN_NOTICE("You unlock [tether_cuffs] securing \the [src] to [secured_wearer]'s wrist."))
	clear_tether(user)
	return TRUE

/obj/item/storage/briefcase/proc/wrist_tether_moved(atom/movable/source, atom/old_loc)
	SIGNAL_HANDLER
	if(restoring_wrist_tether || !tether_wearer || (loc == tether_wearer && tether_wearer.get_equipped_item(tether_hand_slot) == src))
		return
	if(tether_wearer.has_organ_for_slot(tether_hand_slot))
		restoring_wrist_tether = TRUE
		var/obj/item/displaced_item = tether_wearer.get_equipped_item(tether_hand_slot)
		if(displaced_item && displaced_item != src)
			tether_wearer.drop_from_inventory(displaced_item)
		tether_wearer.equip_to_slot(src, tether_hand_slot)
		restoring_wrist_tether = FALSE
		if(loc == tether_wearer && tether_wearer.get_equipped_item(tether_hand_slot) == src)
			return
	clear_tether()

/obj/item/storage/briefcase/proc/wrist_tether_limb_lost(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	if(!tether_wearer || tether_wearer.has_organ_for_slot(tether_hand_slot))
		return
	var/mob/living/carbon/human/secured_wearer = tether_wearer
	secured_wearer.visible_message(SPAN_DANGER("The cuff securing \the [src] comes free with [secured_wearer]'s severed hand!"), SPAN_DANGER("The cuff securing \the [src] comes free with your severed hand!"))
	clear_tether()
	if(loc == secured_wearer)
		secured_wearer.drop_from_inventory(src)

/obj/item/storage/briefcase/real
	desc = "A leather briefcase, made of real leather. Looks fancy, owner must be real proud."

/obj/item/storage/briefcase/black
	name = "black briefcase"
	icon_state = "briefcase_black"
	item_state = "briefcase_black"
	desc = "Named for lawyers carrying briefs in a case. It's about time they had something named for them, isn't it?"

/obj/item/storage/briefcase/aluminium
	name = "metal briefcase"
	desc = "A heavy-duty briefcase for your most important documents."
	icon_state = "briefcase_alum"
	item_state = "briefcase_alum"
	use_sound = 'sound/items/storage/toolbox.ogg'
	drop_sound = 'sound/items/drop/toolbox.ogg'
	pickup_sound = 'sound/items/pickup/toolbox.ogg'
	rustle_sound = 'sound/items/rustle/toolbox.ogg'

/obj/item/storage/briefcase/nt
	name = "\improper NT briefcase"
	desc = "The NanoTrasen-branded briefcase is an elegant, yet functional upgrade to the traditional black briefcase. The logo is the only difference, though."
	icon_state = "briefcase_corpnt"
	item_state = "briefcase_corpnt"

/obj/item/storage/briefcase/drawing
	name = "document case"
	desc = "A portable case for keeping documents and investigative materials organized and secure."
	icon = 'icons/obj/library.dmi'
	icon_state = "case_closed"
	item_state = "case_empty"
	contained_sprite = TRUE
	obj_flags = OBJ_FLAG_CONDUCTABLE
	force = 6
	throw_speed = 1
	throw_range = 4
	w_class = WEIGHT_CLASS_NORMAL
	max_w_class = WEIGHT_CLASS_NORMAL
	// Equal to a crime scene kit
	max_storage_space = DEFAULT_DUFFELBAG_STORAGE
	use_sound = 'sound/items/storage/briefcase.ogg'
	drop_sound = 'sound/items/drop/backpack.ogg'
	pickup_sound = 'sound/items/pickup/backpack.ogg'
	var/is_open = FALSE
	var/legs_extended = FALSE
	var/datum/lock/case_lock

/obj/item/storage/briefcase/drawing/Initialize()
	. = ..()
	case_lock = new(src, 3)
	case_lock.status = 0
	new /obj/item/key/document_case(src, case_lock.lock_data)
	update_icon()

/obj/item/storage/briefcase/drawing/Destroy()
	QDEL_NULL(case_lock)
	return ..()

/obj/item/storage/briefcase/drawing/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(legs_extended && !isturf(loc))
		legs_extended = FALSE
		update_icon()

/obj/item/storage/briefcase/drawing/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use the case in your active hand, or Alt-click it while adjacent, to physically open or close it."
	. += "Ctrl-click the case while it is on the floor to extend or fold its legs."
	. += "Middle-click an open case to access its contents while it is tethered."
	. += "Use its matching key on the closed case to lock or unlock it. The case cannot be locked while its key is inside."
	. += "A suitable improvised tool can be used to pick the lock without damaging it."

/obj/item/storage/briefcase/drawing/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance <= 1)
		if(case_lock?.isLocked())
			. += "It is closed and locked."
		else
			. += "It is [is_open ? "open" : "closed and unlocked"]."
		. += "Its folding legs are [legs_extended ? "extended" : "folded"]."

/obj/item/storage/briefcase/drawing/attack_self(mob/user)
	if(user.get_active_hand() != src)
		return ..()
	return toggle_case(user)

/obj/item/storage/briefcase/drawing/AltClick(mob/user)
	if(!use_check_and_message(user))
		add_fingerprint(user)
		return toggle_case(user)
	return TRUE

/obj/item/storage/briefcase/drawing/CtrlClick(mob/user)
	if(!isturf(loc))
		return ..()
	if(use_check_and_message(user))
		return TRUE
	add_fingerprint(user)
	return toggle_legs(user)

/obj/item/storage/briefcase/drawing/proc/toggle_legs(mob/user)
	if(!isturf(loc))
		to_chat(user, SPAN_WARNING("You must set \the [src] down before adjusting its legs."))
		return TRUE
	legs_extended = !legs_extended
	user.visible_message(SPAN_NOTICE("\The [user] [legs_extended ? "extends" : "folds"] the legs beneath \the [src]."), SPAN_NOTICE("You [legs_extended ? "extend" : "fold"] the legs beneath \the [src]."))
	playsound(src, 'sound/items/Ratchet.ogg', 30, TRUE)
	update_icon()
	return TRUE

/obj/item/storage/briefcase/drawing/proc/toggle_case(mob/user)
	if(is_open)
		close_all()
		is_open = FALSE
	else
		if(case_lock?.isLocked())
			to_chat(user, SPAN_WARNING("\The [src] is locked."))
			return TRUE
		is_open = TRUE
	user.visible_message(SPAN_NOTICE("\The [user] [is_open ? "opens" : "closes"] \the [src]."), SPAN_NOTICE("You [is_open ? "open" : "close"] \the [src]."))
	playsound(src, use_sound, 50, FALSE)
	update_icon()
	return TRUE

/obj/item/storage/briefcase/drawing/open(mob/user)
	if(!is_open)
		to_chat(user, SPAN_WARNING("You must open \the [src] first."))
		return
	if(case_lock?.isLocked())
		to_chat(user, SPAN_WARNING("\The [src] is locked."))
		return
	return ..()

/obj/item/storage/briefcase/drawing/can_be_inserted(obj/item/item_to_check, stop_messages = FALSE)
	if(!is_open)
		if(!stop_messages && usr)
			to_chat(usr, SPAN_WARNING("You must open \the [src] first."))
		return FALSE
	return ..()

/obj/item/storage/briefcase/drawing/do_additional_pickup_checks(mob/user)
	if(legs_extended)
		to_chat(user, SPAN_WARNING("You must fold the legs beneath \the [src] before picking it up."))
		return FALSE
	return ..()

/obj/item/storage/briefcase/drawing/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/handcuffs) || (istype(tether_cuffs, /obj/item/handcuffs/cable) && attacking_item.tool_behaviour == TOOL_WIRECUTTER))
		return ..()
	if(istype(attacking_item, /obj/item/key) && !is_open)
		if(!case_lock.isLocked() && has_matching_key_inside())
			to_chat(user, SPAN_WARNING("You cannot lock \the [src] while its key is inside."))
			return TRUE
		if(!case_lock.toggle(attacking_item, user))
			to_chat(user, SPAN_WARNING("\The [attacking_item] does not fit \the [src]."))
		return TRUE
	if(!is_open && case_lock?.isLocked() && attacking_item.lock_picking_level)
		case_lock.pick_lock(attacking_item, user, FALSE, 15 SECONDS)
		return TRUE
	if(!is_open)
		to_chat(user, SPAN_WARNING("You must open \the [src] first."))
		return TRUE
	return ..()

/obj/item/storage/briefcase/drawing/update_icon()
	ClearOverlays()
	underlays.Cut()
	if(legs_extended)
		underlays += mutable_appearance(icon, "case_legs")
	if(!is_open)
		icon_state = "case_closed"
		return ..()
	icon_state = "case_empty"
	var/list/added_overlays = list()
	for(var/obj/item/I in contents)
		var/overlay_state = get_case_overlay_state(I)
		if(overlay_state && !(overlay_state in added_overlays))
			AddOverlays(mutable_appearance(icon, overlay_state))
			added_overlays += overlay_state
	..()

/obj/item/storage/briefcase/drawing/proc/get_case_overlay_state(var/obj/item/I)
	if(istype(I, /obj/item/stamp/investigations))
		return "case_stamp-investigator"
	if(istype(I, /obj/item/pen) && !istype(I, /obj/item/pen/crayon))
		return "case_pen"
	if(istype(I, /obj/item/paper))
		return "case_paper"
	if(istype(I, /obj/item/journal/fluff/kathira))
		return "case_kath_journal_closed"
	if(istype(I, /obj/item/journal/notepad))
		return "case_notepad"

/obj/item/storage/briefcase/drawing/proc/has_matching_key_inside()
	for(var/obj/item/key/stored_key in contents)
		if(cmptext(case_lock.lock_data, stored_key.key_data))
			return TRUE
	return FALSE
