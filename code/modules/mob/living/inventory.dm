/datum/inventory_slot
	var/slot_id
	var/ui_loc
	var/ui_label
	var/display_name
	var/overlay_slot
	var/obj/item/holding

/datum/inventory_slot/New(var/new_slot, var/new_ui_loc, var/new_overlay_slot, var/new_label)
	slot_id = new_slot
	ui_loc = new_ui_loc
	ui_label = new_label
	overlay_slot = new_overlay_slot || new_slot

/datum/inventory_slot/Destroy(force)
	if(holding)
		if(!isturf(holding.loc))
			holding.forceMove(get_turf(holding))
		holding = null
	. = ..()

/mob/living
	var/held_item_slot_selected
	var/list/held_item_slots

/mob/living/has_held_item_slot()
	. = LAZYLEN(held_item_slots) >= 1

/* *
 * You can have more than two hands on a species. Define the extra hands with unique slot, ui_loc, overlay_slot, and label, and add them to has_limbs on the species.
 * Then map the extra limbs to the limbs they should be able to act as in limb_mapping. Extra left hands should map to BP_L_HAND, extra right hands to BP_R_HAND, for example.
 * Middle hands can probably map to both? Not tested.
 * Wielding reserves an explicit primary/support pair. Additional playable hands still require sprite assets, limb definitions, and gameplay validation before enabling them.
 * */

/mob/living/proc/add_held_item_slot(var/slot, var/new_ui_loc, var/new_overlay_slot, var/new_label)
	if(LAZYACCESS(held_item_slots, slot))
		return
	has_had_gripper = TRUE
	LAZYSET(held_item_slots, slot, new /datum/inventory_slot(slot, new_ui_loc, new_overlay_slot, new_label))
	hud_used?.rebuild_hands(list(slot), FALSE)
	queue_hand_ui_update()
	if(!LAZYACCESS(held_item_slots, get_active_held_item_slot()))
		select_held_item_slot(slot)

/mob/living/proc/remove_held_item_slot(var/slot)
	var/datum/inventory_slot/inv_slot = LAZYACCESS(held_item_slots, slot)
	if(inv_slot)
		if(inv_slot.holding)
			drop_from_inventory(inv_slot.holding)
		held_item_slots -= slot
		qdel(inv_slot)
		hud_used?.rebuild_hands(FALSE, list(slot))
		if(get_active_held_item_slot() == slot)
			held_item_slot_selected = null
			if(length(held_item_slots))
				select_held_item_slot(held_item_slots[1])
		update_inv_hands()

/// Resolve sprite/HUD handedness independently of a slot's unique organ identifier.
/mob/living/proc/get_held_item_slot_side(slot)
	var/datum/inventory_slot/inv_slot = LAZYACCESS(held_item_slots, slot)
	if(!inv_slot)
		return null
	if(slot == BP_L_HAND || inv_slot.overlay_slot == BP_L_HAND)
		return BP_L_HAND
	return BP_R_HAND

/mob/living/carbon/human/get_held_item_slot_side(slot)
	if(LAZYACCESS(held_item_slots, slot) && (slot in LAZYACCESS(species?.limb_mapping, BP_L_HAND)))
		return BP_L_HAND
	return ..()

/mob/living/proc/select_held_item_slot(var/slot)
	if(!LAZYACCESS(held_item_slots, slot))
		return FALSE
	if(slot == get_active_held_item_slot())
		return TRUE
	var/obj/item/held = get_active_hand()
	if(held && !istype(held, /obj/item/grab))
		var/datum/hand_reservation/reservation = held.hand_reservation
		// Selecting another limb leaves the reserved primary/support pair untouched.
		var/keep_support = reservation && reservation.holder == src && slot != reservation.support_slot && reservation.validate()
		if(!keep_support && !QDELETED(held) && !held.can_swap_hands(src))
			return FALSE
	// Enforce the same support-hand policy when returning from a tail or another pair.
	var/obj/item/offhand/destination_grip = astype(get_equipped_item(slot))
	var/datum/hand_reservation/destination_reservation = destination_grip?.reservation
	if(destination_reservation && destination_reservation.holder == src && destination_reservation.validate())
		var/obj/item/primary = destination_reservation.primary
		if(primary != held && !istype(primary, /obj/item/grab) && !primary.can_swap_hands(src))
			return FALSE
	held_item_slot_selected = slot
	SEND_SIGNAL(src, COMSIG_MOB_ACTIVE_HAND_CHANGED)
	queue_hand_ui_update()
	if(client)
		SEND_SIGNAL(client, COMSIG_CLIENT_CURSOR_UPDATE)
	for(var/atom/movable/screen/inventory/hand in hud_used?.hand_hud_objects)
		hand.update_icon()
	hud_used?.update_gun_actions()
	return TRUE

/mob/living/get_active_hand()
	var/datum/inventory_slot/inv_slot = LAZYACCESS(held_item_slots, get_active_held_item_slot())
	. = inv_slot?.holding

/mob/living/get_active_held_item_slot()
	. = held_item_slot_selected

/mob/living/get_inactive_held_items()
	for(var/bp in (held_item_slots - get_active_held_item_slot()))
		var/datum/inventory_slot/inv_slot = held_item_slots[bp]
		if(inv_slot?.holding)
			LAZYADD(., inv_slot.holding)

/mob/living/is_holding(var/thing)
	. = (thing in get_held_items())

/mob/living/is_holding_offhand(var/thing)
	. = (thing in get_inactive_held_items())

/mob/living/get_bp_holding(var/thing)
	if(!thing)
		return
	for(var/bp in held_item_slots)
		var/datum/inventory_slot/inv_slot = held_item_slots[bp]
		if(inv_slot && inv_slot.holding == thing)
			return bp

/// Species may define any number of independent pairs, using arbitrary registered slot IDs.
/mob/living/proc/get_held_item_slot_pairs()
	return list(list(BP_L_HAND, BP_R_HAND))

/mob/living/carbon/human/get_held_item_slot_pairs()
	return species?.held_item_slot_pairs || ..()

/mob/living/proc/get_primary_held_item_slots()
	var/list/pairs = get_held_item_slot_pairs()
	return length(pairs) ? pairs[1] : list()

/// Automatic hand placement stays in the selected pair; an unpaired grip stands alone.
/mob/living/proc/get_active_held_item_slots()
	var/active_slot = get_active_held_item_slot()
	if(!LAZYACCESS(held_item_slots, active_slot))
		return list()
	for(var/list/pair in get_held_item_slot_pairs())
		if(active_slot in pair)
			return pair & held_item_slots
	return list(active_slot)

/mob/living/swap_hand()
	. = ..()
	if(!length(held_item_slots))
		return
	var/active_slot = get_active_held_item_slot()
	for(var/list/pair in get_held_item_slot_pairs())
		if(length(pair) != 2 || !(active_slot in pair))
			continue
		var/paired_slot = pair[1] == active_slot ? pair[2] : pair[1]
		if(LAZYACCESS(held_item_slots, paired_slot))
			return select_held_item_slot(paired_slot)
		break
	// Missing partners and unpaired grips return to the primary pair, never another extra pair.
	for(var/slot in get_primary_held_item_slots())
		if(LAZYACCESS(held_item_slots, slot))
			return select_held_item_slot(slot)

/mob/living/get_empty_hand_slot(active_pair_only = FALSE)
	for(var/slot in get_empty_hand_slots(active_pair_only))
		return slot

/mob/living/get_empty_hand_slots(active_pair_only = FALSE)
	var/list/slots = active_pair_only ? get_active_held_item_slots() : held_item_slots
	for(var/bp in slots)
		var/datum/inventory_slot/inv_slot = held_item_slots[bp]
		if(inv_slot && !inv_slot.holding)
			LAZYADD(., bp)

/mob/living/get_inventory_slot(obj/item/I)
	if(!I)
		return
	return get_bp_holding(I) || ..()

/mob/living/get_equipped_item(var/slot)
	. = ..()
	if(!.)
		var/datum/inventory_slot/inv_slot = LAZYACCESS(held_item_slots, slot)
		. = inv_slot?.holding

/mob/living/drop_from_hand(var/slot, var/atom/Target)
	var/datum/inventory_slot/inv_slot = LAZYACCESS(held_item_slots, slot)
	if(inv_slot?.holding)
		return drop_from_inventory(inv_slot.holding, Target)
	. = ..()

/mob/living/drop_all_held_items(atom/target)
	. = TRUE
	for(var/bp in held_item_slots)
		var/datum/inventory_slot/inv_slot = held_item_slots[bp]
		if(inv_slot?.holding)
			. &= drop_from_inventory(inv_slot.holding, target)
	return .

/mob/living/carbon/human/proc/slot_to_organ(var/slot)
	return GET_EXTERNAL_ORGAN(src, slot)

/mob/living/carbon/human/proc/get_active_hand_organ()
	return GET_EXTERNAL_ORGAN(src, get_active_held_item_slot())

/mob/living/carbon/human/proc/get_inactive_hand_organs()
	. = list()
	for(var/bp in held_item_slots - get_active_held_item_slot())
		var/obj/item/organ/external/E = GET_EXTERNAL_ORGAN(src, bp)
		if(istype(E))
			. |= E

/mob/living/carbon/human/proc/get_organ_holding(var/thing)
	return GET_EXTERNAL_ORGAN(src, get_bp_holding(thing))

/mob/living/u_equip(obj/W)
	. = ..()
	if(!.)
		for(var/bp in held_item_slots)
			var/datum/inventory_slot/inv_slot = held_item_slots[bp]
			if(inv_slot?.holding == W)
				inv_slot.holding = null
				. = TRUE
				break
		if(.)
			var/obj/item/item = W
			if(istype(item))
				item.hand_reservation?.release()
				var/obj/item/offhand/support = astype(item)
				support?.reservation?.release()
			update_inv_hands()

/// Ownership of a primary hand and its supporting hand. Stored on the primary item.
/datum/hand_reservation
	var/mob/living/holder
	var/obj/item/primary
	var/primary_slot
	var/support_slot
	var/obj/item/offhand/support
	var/pending_pickup = FALSE

/datum/hand_reservation/proc/validate()
	if(QDELETED(holder) || QDELETED(primary) || QDELETED(support))
		release()
		return FALSE
	if(primary.loc != holder || support.loc != holder || holder.get_equipped_item(primary_slot) != primary || holder.get_equipped_item(support_slot) != support)
		release()
		return FALSE
	pending_pickup = FALSE
	return TRUE

/datum/hand_reservation/proc/on_primary_moved()
	SIGNAL_HANDLER
	if(primary.loc == holder)
		pending_pickup = FALSE
	else if(!pending_pickup)
		release()

/datum/hand_reservation/proc/on_support_moved()
	SIGNAL_HANDLER
	if(support.loc != holder || holder.get_equipped_item(support_slot) != support)
		release()
		return
	addtimer(CALLBACK(src, PROC_REF(validate)), 1)

/datum/hand_reservation/proc/on_participant_deleted()
	SIGNAL_HANDLER
	release(FALSE)

/datum/hand_reservation/proc/release(notify = TRUE)
	if(QDELETED(src))
		return
	var/obj/item/item = primary
	qdel(src)
	if(notify && !QDELETED(item))
		item.on_support_lost()

/datum/hand_reservation/Destroy()
	if(primary)
		UnregisterSignal(primary, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
		if(primary.hand_reservation == src)
			primary.hand_reservation = null
	if(holder)
		UnregisterSignal(holder, COMSIG_QDELETING)
	// Detach ownership before callbacks, and never delete a support already in Destroy().
	var/obj/item/offhand/old_support = support
	support = null
	if(old_support)
		UnregisterSignal(old_support, COMSIG_MOVABLE_MOVED)
		old_support.reservation = null
		if(holder)
			holder.u_equip(old_support)
			if(holder.client)
				holder.client.screen -= old_support
		old_support.screen_loc = null
		if(!QDELETED(old_support))
			qdel(old_support)
	primary = null
	holder = null
	return ..()

/obj/item
	var/datum/hand_reservation/hand_reservation

/// Reserve a specific free hand; pending pickup must subsequently occupy the active hand.
/obj/item/proc/reserve_support_hand(mob/living/user, allow_unheld = FALSE, support_type = /obj/item/offhand)
	if(!ishuman(user) || !user.can_fine_manipulate() || QDELETED(src) || !ispath(support_type, /obj/item/offhand))
		return FALSE
	if(hand_reservation)
		return hand_reservation.holder == user && istype(hand_reservation.support, support_type) && hand_reservation.validate()
	var/main_slot = user.get_bp_holding(src)
	var/pending = !main_slot
	if(pending)
		main_slot = user.get_active_held_item_slot()
		if(!allow_unheld || !user.Adjacent(src) || !main_slot || user.get_equipped_item(main_slot))
			return FALSE
	if(!user.can_fine_manipulate(main_slot))
		return FALSE
	var/free_slot
	for(var/slot in user.get_empty_hand_slots())
		if(slot != main_slot && user.can_fine_manipulate(slot))
			free_slot = slot
			break
	if(!free_slot)
		return FALSE
	var/datum/hand_reservation/R = new
	R.holder = user
	R.primary = src
	R.primary_slot = main_slot
	R.support_slot = free_slot
	R.pending_pickup = pending
	hand_reservation = R
	var/obj/item/offhand/O = new support_type(get_turf(user))
	R.support = O
	O.reservation = R
	O.name = "[initial(name)] - offhand"
	O.desc = "Your supporting grip on \the [src]."
	if(!user.equip_to_slot_if_possible(O, free_slot, disable_warning = TRUE) || user.get_equipped_item(free_slot) != O)
		R.release(FALSE)
		return FALSE
	R.RegisterSignal(O, COMSIG_MOVABLE_MOVED, TYPE_PROC_REF(/datum/hand_reservation, on_support_moved))
	R.RegisterSignal(src, COMSIG_MOVABLE_MOVED, TYPE_PROC_REF(/datum/hand_reservation, on_primary_moved))
	R.RegisterSignal(src, COMSIG_QDELETING, TYPE_PROC_REF(/datum/hand_reservation, on_participant_deleted))
	R.RegisterSignal(user, COMSIG_QDELETING, TYPE_PROC_REF(/datum/hand_reservation, on_participant_deleted))
	addtimer(CALLBACK(R, TYPE_PROC_REF(/datum/hand_reservation, validate)), 1)
	return TRUE

/obj/item/proc/release_support_hand()
	hand_reservation?.release(FALSE)

/obj/item/proc/on_support_lost()
	return

/// Slot selection and carrying remain available when a gripper lacks dexterity.
/mob/proc/can_fine_manipulate(slot)
	return TRUE

/mob/living/carbon/human/can_fine_manipulate(slot)
	if(isnull(slot))
		slot = get_active_held_item_slot()
	return !(slot in species?.restricted_grasp_slots)

/// Check the actual grip as well as the selected one, including HUD actions.
/// Worn and implanted items do not use a carrying slot.
/mob/proc/can_use_held_item(obj/item/item)
	var/slot = get_bp_holding(item)
	return !slot || (can_fine_manipulate() && can_fine_manipulate(slot))

/mob/proc/restricted_hand_click(atom/target, params)
	return

/mob/living/carbon/human/restricted_hand_click(atom/target, params)
	if(!target || !target.Adjacent(src))
		return
	var/obj/item/organ/external/gripper = get_active_hand_organ()
	if(!gripper || !gripper.is_usable())
		return
	var/obj/item/held = get_active_hand()
	if(held)
		if(isturf(loc) && istype(target, /obj/structure/table))
			var/obj/structure/table/surface = target
			surface.place_item(held, src, params)
		return
	if(isitem(target))
		if(ismob(target.loc) && target.loc != src)
			return
		var/personal_depth = target.storage_depth(src)
		var/personal_item = personal_depth != -1 && personal_depth <= 1
		var/obj/item/storage/container = target.loc
		var/open_storage_item = istype(container) && container.is_open_for(src) && container.storage_ui_accessible(src)
		var/turf_depth = target.storage_depth_turf()
		if(!personal_item && !open_storage_item && (!isturf(loc) || turf_depth == -1 || turf_depth > 1))
			return
		var/obj/item/item = target
		// Use pickup directly: attack_hand overrides can operate devices or split stacks.
		item.try_pickup(src)
	else if(isturf(loc) && target.allow_restricted_hand_interaction)
		target.attack_hand(src)

/// Propulsion needs an empty, working hand capable of fine manipulation.
/mob/living/proc/has_usable_empty_hand()
	for(var/slot in get_empty_hand_slots())
		if(!can_fine_manipulate(slot))
			continue
		if(ishuman(src))
			var/mob/living/carbon/human/human = src
			var/obj/item/organ/external/gripper = human.get_organ(slot)
			if(!gripper || !gripper.is_usable() || ORGAN_IS_DISLOCATED(gripper))
				continue
		return TRUE
	return FALSE

/// Move every additional row together to clear visible gun controls and open storage.
/mob/living/proc/get_held_item_hud_offset()
	var/list/primary_slots = get_primary_held_item_slots()
	var/lowest_extra_y
	var/current_view = client?.view || world.view
	for(var/slot in held_item_slots)
		if(slot in primary_slots)
			continue
		var/datum/inventory_slot/hand_slot = held_item_slots[slot]
		if(length(splittext(hand_slot.ui_loc, ",")) != 2)
			continue
		var/list/offsets = screen_loc_to_offset(hand_slot.ui_loc, current_view)
		lowest_extra_y = isnull(lowest_extra_y) ? offsets[2] : min(lowest_extra_y, offsets[2])
	if(isnull(lowest_extra_y))
		return 0

	var/clearance_y = 0
	for(var/atom/movable/screen/gun_action/button in hud_used?.gun_actions)
		if(!button.master || button.master != get_active_hand() || !button.screen_loc)
			continue
		var/list/offsets = screen_loc_to_offset(button.screen_loc, current_view)
		var/list/bounds = button.get_sprite_bounds()
		clearance_y = max(clearance_y, offsets[2] + bounds[2] + bounds[4] + 2)
	return max(0, clearance_y - lowest_extra_y)

/// Keep the saved hand layout unchanged so closing storage or hiding gun controls restores it.
/mob/living/proc/get_held_item_screen_loc(slot, hud_offset)
	if(hud_used?.uses_human_sidebar())
		return null
	var/datum/inventory_slot/hand_slot = LAZYACCESS(held_item_slots, slot)
	if(!hand_slot)
		return
	if(slot in get_primary_held_item_slots())
		return hand_slot.ui_loc
	if(isnull(hud_offset))
		hud_offset = get_held_item_hud_offset()
	if(!hud_offset)
		return hand_slot.ui_loc
	var/list/coordinates = splittext(hand_slot.ui_loc, ",")
	if(length(coordinates) != 2)
		return hand_slot.ui_loc
	var/list/offsets = screen_loc_to_offset(hand_slot.ui_loc, client?.view || world.view)
	var/height = offsets[2] + hud_offset
	return "[coordinates[1]],[round(height / ICON_SIZE_Y)]:[height % ICON_SIZE_Y]"

/mob/proc/update_held_item_screen_locs()
	return

/// Move the buttons and their items together, without rebuilding selection or sprites.
/mob/living/update_held_item_screen_locs()
	var/hud_offset = get_held_item_hud_offset()
	for(var/atom/movable/screen/inventory/hand/button in hud_used?.hand_hud_objects)
		button.screen_loc = get_held_item_screen_loc(button.slot_id, hud_offset)
	for(var/slot in held_item_slots)
		var/datum/inventory_slot/hand_slot = held_item_slots[slot]
		if(hand_slot?.holding)
			hand_slot.holding.screen_loc = get_held_item_screen_loc(slot, hud_offset)

/mob/living/proc/press_hand_slot(slot, list/modifiers)
	if(!canClick() || !LAZYACCESS(held_item_slots, slot))
		return TRUE
	var/obj/item/item = get_equipped_item(slot)
	if(item && LAZYACCESS(modifiers, ALT_CLICK))
		if(LAZYACCESS(modifiers, SHIFT_CLICK))
			item.AltShiftClick(src)
		else
			item.AltClick(src)
		return TRUE
	if(item && LAZYACCESS(modifiers, SHIFT_CLICK))
		item.ShiftClick(src)
		return TRUE
	if(!use_check_and_message(src, USE_ALLOW_NON_ADJACENT|USE_ALLOW_NON_ADV_TOOL_USR))
		select_held_item_slot(slot)
	return TRUE
