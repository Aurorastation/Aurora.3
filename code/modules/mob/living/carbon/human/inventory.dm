/*
Add fingerprints to items when we put them in our hands.
This saves us from having to call add_fingerprint() any time something is put in a human's hands programmatically.
*/

/mob/living/carbon/human/verb/quick_equip()
	set name = "quick-equip"
	set hidden = 1

	if(!can_fine_manipulate())
		return

	var/cancelled = FALSE
	SEND_SIGNAL(src, COMSIG_INPUT_KEY_QUICK_EQUIP, &cancelled)
	if (cancelled)
		return

	if(ishuman(src))
		var/mob/living/carbon/human/H = src
		var/obj/item/I = H.get_active_hand()
		if(!I)
			if(istype(s_store) && s_store.should_equip())
				var/obj/item/S = s_store
				H.remove_from_mob(S)
				H.put_in_active_hand(S)
				return
			if(istype(back) && back.should_equip())
				var/obj/item/B = back
				H.remove_from_mob(B)
				H.put_in_active_hand(B)
				return
			return
		if(!H.equip_to_appropriate_slot(I))
			to_chat(H, SPAN_WARNING("You are unable to equip that."))

/mob/living/carbon/human/proc/equip_in_one_of_slots(obj/item/W, list/slots, del_on_fail = FALSE, disable_warning = FALSE, redraw_mob = TRUE, ignore_blocked = FALSE)
	for(var/slot in slots)
		if(equip_to_slot_if_possible(W, slot, del_on_fail, disable_warning, redraw_mob, ignore_blocked))
			return slot
	if(del_on_fail)
		qdel(W)
	return null


/mob/living/carbon/human/proc/has_organ(name)
	var/obj/item/organ/external/O = organs_by_name?[name]

	return (O && !O.is_stump())

/mob/living/carbon/human/proc/has_organ_for_slot(slot)
	switch(slot)
		if(slot_back_str)
			return has_organ(BP_CHEST)
		if(slot_wear_mask_str)
			return has_organ(BP_HEAD)
		if(slot_handcuffed_str)
			return has_organ(BP_L_HAND) && has_organ(BP_R_HAND)
		if(slot_legcuffed_str)
			return has_organ(BP_L_LEG) && has_organ(BP_R_LEG)
		if(slot_belt_str)
			return has_organ(BP_CHEST)
		if(slot_wear_id_str)
			// the only relevant check for this is the uniform check
			return 1
		if(slot_l_ear_str)
			return has_organ(BP_HEAD)
		if(slot_r_ear_str)
			return has_organ(BP_HEAD)
		if(slot_glasses_str)
			return has_organ(BP_HEAD)
		if(slot_gloves_str)
			return has_organ(BP_L_HAND) || has_organ(BP_R_HAND)
		if(slot_head_str)
			return has_organ(BP_HEAD)
		if(slot_shoes_str)
			return has_organ(BP_R_FOOT) || has_organ(BP_L_FOOT)
		if(slot_wear_suit_str)
			return has_organ(BP_CHEST)
		if(slot_w_uniform_str)
			return has_organ(BP_CHEST)
		if(slot_l_store_str)
			return has_organ(BP_CHEST)
		if(slot_r_store_str)
			return has_organ(BP_CHEST)
		if(slot_s_store_str)
			return has_organ(BP_CHEST)
		if(slot_in_backpack_str)
			return 1
		if(slot_tie_str)
			return 1
		if(slot_in_belt_str)
			return 1
		if(slot_wrists_str)
			return has_organ(BP_L_ARM) || has_organ(BP_R_ARM)
		if(slot_pants_str)
			return has_organ(BP_GROIN) || has_organ(BP_L_LEG) || has_organ(BP_R_LEG)
		else
			return has_organ(slot)

/// Uniforms and pants share the wearer's reversible left and right pocket slots.
/mob/living/carbon/human/proc/has_pocket_storage()
	return w_uniform || pants || !(slot_w_uniform_str in species.hud.equip_slots)

/// Drop waist equipment only after its last supporting garment is removed.
/mob/living/carbon/human/proc/drop_waist_items()
	for(var/obj/item/item in list(r_store, l_store, wear_id, belt))
		if(item)
			drop_from_inventory(item)

/mob/living/carbon/human/u_equip(obj/W)
	if(!W)
		return FALSE
	. = ..()

	if(!.)
		. = TRUE

		if (W == wear_suit)
			if(s_store && !(s_store.slot_flags & SLOT_S_STORE) && !(species.can_hold_s_store(s_store)))
				drop_from_inventory(s_store)
			var/update_uniform = wear_suit.flags_inv & HIDEJUMPSUIT
			wear_suit = null
			if(istype(W, /obj/item))
				var/obj/item/I = W
				if(I.flags_inv & (HIDEMASK|BLOCKHAIR|BLOCKHEADHAIR))
					update_hair(0)	// testing region
					update_inv_l_ear(0)
					update_inv_r_ear(0)
					update_inv_wear_mask(0)
			update_inv_wear_suit()
			if (update_uniform)
				update_inv_w_uniform(0)
		else if (W == w_uniform)
			if(!pants)
				drop_waist_items()
			w_uniform = null
			update_inv_w_uniform()
		else if (W == gloves)
			gloves = null
			update_inv_gloves()
		else if (W == wrists)
			wrists = null
			update_inv_wrists()
		else if (W == pants)
			if(!w_uniform)
				drop_waist_items()
			pants = null
			update_inv_pants()
		else if (W == glasses)
			glasses = null
			update_inv_glasses()
		else if (W == head)
			head = null
			if(istype(W, /obj/item))
				var/obj/item/I = W
				if(I.flags_inv & (HIDEMASK|BLOCKHAIR|BLOCKHEADHAIR))
					update_hair(0)	//rebuild hair
					update_inv_l_ear(0)
					update_inv_r_ear(0)
					update_inv_wear_mask(0)
			if(internal && internals && !internals.has_internals_mask(src))
				internals.lose_internals(src)
			update_inv_head()
		else if (W == l_ear)
			l_ear = null
			if(istype(W, /obj/item))
				var/obj/item/I = W
				if(I.flags_inv & (HIDEMASK|BLOCKHAIR|BLOCKHEADHAIR))
					update_hair(0)	//rebuild hair
					update_inv_r_ear(0)
					update_inv_wear_mask(0)
			update_inv_l_ear()
		else if (W == r_ear)
			r_ear = null
			if(istype(W, /obj/item))
				var/obj/item/I = W
				if(I.flags_inv & (HIDEMASK|BLOCKHAIR|BLOCKHEADHAIR))
					update_hair(0)	//rebuild hair
					update_inv_l_ear(0)
					update_inv_wear_mask(0)
			update_inv_r_ear()
		else if (W == shoes)
			shoes = null
			update_inv_shoes()
			update_noise_level()
		else if (W == belt)
			belt = null
			update_inv_belt()
		else if (W == wear_mask)
			wear_mask = null
			if(istype(W, /obj/item))
				var/obj/item/I = W
				if(I.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR))
					update_hair(0)	//rebuild hair
					update_inv_l_ear(0)
					update_inv_r_ear(0)
			if(internal && internals && !internals.has_internals_mask(src))
				internals.lose_internals(src)
			update_inv_wear_mask()
		else if (W == wear_id)
			wear_id = null
			update_inv_wear_id()
		else if (W == r_store)
			r_store = null
			update_inv_pockets()
		else if (W == l_store)
			l_store = null
			update_inv_pockets()
		else if (W == s_store)
			s_store = null
			update_inv_s_store()
		else if (W == back)
			back = null
			update_inv_back()
		else if (W == handcuffed)
			handcuffed = null
			if(buckled_to && buckled_to.buckle_require_restraints)
				buckled_to.unbuckle()
			update_inv_handcuffed()
		else if (W == legcuffed)
			legcuffed = null
			update_inv_legcuffed()
		else
			. = FALSE

	if (.)
		update_action_buttons()

//This is an UNSAFE proc. Use mob_can_equip() before calling this one! Or rather use equip_to_slot_if_possible() or advanced_equip_to_slot_if_possible()
//set redraw_mob to 0 if you don't wish the hud to be updated - if you're doing it manually in your own proc.

/mob/living/carbon/human/equip_to_slot(obj/item/W, slot, redraw_mob = TRUE, assisted_equip)
	. = ..()
	if (!. || !has_organ_for_slot(slot))
		return

	if(!W.check_equipped(src, slot, assisted_equip))
		return

	// Attachment handles removing the item from the hand and its HUD itself.
	// Keep the hand populated until then, and do not restore a HUD slot afterwards.
	if(slot == slot_tie_str)
		var/obj/item/clothing/under/uniform = w_uniform
		if(!uniform)
			return FALSE
		uniform.attackby(W, src)
		return W.loc == uniform

	// TODO: unify this block with below when inventory rewrite is done
	u_equip(W)
	var/obj/item/old_item = get_equipped_item(slot)
	var/datum/inventory_slot/inv_slot = LAZYACCESS(held_item_slots, slot)
	if(inv_slot && !inv_slot.holding)
		W.forceMove(src)
		inv_slot.holding = W
		W.screen_loc = get_held_item_screen_loc(slot)
		W.hud_layerise()
		W.on_equipped(src, slot)
		if(redraw_mob)
			W.update_held_icon()
		if(W.action_button_name)
			update_action_buttons()
		if(old_item)
			qdel(old_item)
		return TRUE
	// end boilerplate

	if (!species || !species.hud || !(slot in species.hud.equip_slots))
		return

	W.forceMove(src)

	switch(slot)
		if(slot_back_str)
			src.back = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_back(redraw_mob)
		if(slot_wear_mask_str)
			src.wear_mask = W
			if(wear_mask.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR))
				update_hair(redraw_mob)	//rebuild hair
				update_inv_l_ear(0)
				update_inv_r_ear(0)
			W.on_equipped(src, slot, assisted_equip)
			update_inv_wear_mask(redraw_mob)
		if(slot_handcuffed_str)
			src.handcuffed = W
			update_inv_handcuffed(redraw_mob)
		if(slot_legcuffed_str)
			src.legcuffed = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_legcuffed(redraw_mob)
		if(slot_belt_str)
			src.belt = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_belt(redraw_mob)
		if(slot_wear_id_str)
			src.wear_id = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_wear_id(redraw_mob)
		if(slot_l_ear_str)
			src.l_ear = W
			if(l_ear.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR|HIDEMASK))
				update_hair(redraw_mob)	//rebuild hair
				update_inv_r_ear(0)
				update_inv_wear_mask(0)
			if(l_ear.slot_flags & SLOT_TWOEARS)
				var/obj/item/clothing/ears/offear/O = new /obj/item/clothing/ears/offear(src)
				O.copy_ear(W)
				src.r_ear = O
			W.on_equipped(src, slot, assisted_equip)
			update_inv_l_ear(redraw_mob)
		if(slot_r_ear_str)
			src.r_ear = W
			if(r_ear.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR|HIDEMASK))
				update_hair(redraw_mob)	//rebuild hair
				update_inv_l_ear(0)
				update_inv_wear_mask(0)
			if(r_ear.slot_flags & SLOT_TWOEARS)
				var/obj/item/clothing/ears/offear/O = new /obj/item/clothing/ears/offear(src)
				O.copy_ear(W)
				src.l_ear = O
			W.on_equipped(src, slot, assisted_equip)
			update_inv_r_ear(redraw_mob)
		if(slot_glasses_str)
			src.glasses = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_glasses(redraw_mob)
		if(slot_gloves_str)
			src.gloves = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_gloves(redraw_mob)
		if(slot_wrists_str)
			src.wrists = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_wrists(redraw_mob)
		if(slot_pants_str)
			src.pants = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_pants(redraw_mob)
		if(slot_head_str)
			src.head = W
			if(head.flags_inv & (BLOCKHAIR|BLOCKHEADHAIR|HIDEMASK))
				update_hair(redraw_mob)	//rebuild hair
				update_inv_l_ear(0)
				update_inv_r_ear(0)
				update_inv_wear_mask(0)
			W.on_equipped(src, slot, assisted_equip)
			update_inv_head(redraw_mob)
		if(slot_shoes_str)
			src.shoes = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_shoes(redraw_mob)
			update_noise_level()
		if(slot_wear_suit_str)
			src.wear_suit = W
			if(wear_suit.flags_inv & HIDESHOES)
				update_inv_shoes(0)
			W.on_equipped(src, slot, assisted_equip)
			update_inv_wear_suit(redraw_mob)
		if(slot_w_uniform_str)
			src.w_uniform = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_w_uniform(redraw_mob)
		if(slot_l_store_str)
			src.l_store = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_pockets(redraw_mob)
		if(slot_r_store_str)
			src.r_store = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_pockets(redraw_mob)
		if(slot_s_store_str)
			src.s_store = W
			W.on_equipped(src, slot, assisted_equip)
			update_inv_s_store(redraw_mob)
		if(slot_in_backpack_str)
			if(src.get_active_hand() == W)
				src.remove_from_mob(W)
			W.forceMove(src.back)
		if(slot_in_belt_str)
			if(src.get_active_hand() == W)
				src.remove_from_mob(W)
			W.forceMove(src.belt)
		else
			to_chat(src, SPAN_DANGER("You are trying to equip this item to an unsupported inventory slot. If possible, please write a ticket with steps to reproduce. Slot was: [slot]"))
			return

	W.hud_layerise()
	W.screen_loc = null
	hud_used?.update_equipment_shortcuts()

	if(W.action_button_name)
		update_action_buttons()

	return 1

//Checks if a given slot can be accessed at this time, either to equip or unequip I
/mob/living/carbon/human/slot_is_accessible(var/slot, var/obj/item/I, mob/user=null)
	var/obj/item/covering = get_slot_covering(slot, I)
	if(covering)
		to_chat(user, SPAN_WARNING("\The [covering] is in the way."))
		return FALSE
	return TRUE

/mob/living/carbon/human/proc/get_slot_covering(slot, obj/item/I)
	var/obj/item/covering = null
	var/check_flags = 0

	switch(slot)
		if(slot_wear_mask_str)
			covering = src.head
			check_flags = FACE
		if(slot_glasses_str)
			covering = src.head
			check_flags = EYES
		if(slot_gloves_str, slot_wrists_str, slot_w_uniform_str)
			covering = src.wear_suit
		if(slot_l_ear_str, slot_r_ear_str)
			covering = src.head
			check_flags = FACE //this is to stop regular hats from stopping you from changing your ears stuff, but this should work for closed ones, like space helmets

	if(covering && (covering.body_parts_covered & (I?.body_parts_covered|check_flags)))
		return covering
	return null

/mob/living/carbon/human/get_equipped_item(var/slot)
	switch(slot)
		if(slot_back_str)       return back
		if(slot_legcuffed_str)  return legcuffed
		if(slot_handcuffed_str) return handcuffed
		if(slot_l_store_str)    return l_store
		if(slot_r_store_str)    return r_store
		if(slot_wear_mask_str)  return wear_mask
		if(slot_wear_id_str)    return wear_id
		if(slot_glasses_str)    return glasses
		if(slot_gloves_str)     return gloves
		if(slot_head_str)       return head
		if(slot_shoes_str)      return shoes
		if(slot_belt_str)       return belt
		if(slot_wear_suit_str)  return wear_suit
		if(slot_w_uniform_str)  return w_uniform
		if(slot_s_store_str)    return s_store
		if(slot_l_ear_str)      return l_ear
		if(slot_r_ear_str)      return r_ear
		if(slot_wrists_str)		return wrists
		if(slot_pants_str)		return pants
	return ..()

/mob/living/carbon/human/get_equipped_items(include_flags = NONE)
	. = ..()

	if(belt)
		. += belt
	if(l_ear)
		. += l_ear
	if(r_ear)
		. += r_ear
	if(glasses)
		. += glasses
	if(gloves)
		. += gloves
	if(head)
		. += head
	if(shoes)
		. += shoes
	if(wear_id)
		. += wear_id
	if(wear_suit)
		. += wear_suit
	if(w_uniform)
		. += w_uniform
	if(wrists)
		. += wrists
	if(pants)
		. += pants
	if(legcuffed)
		. += legcuffed
	if(handcuffed)
		. += handcuffed

	if((include_flags & INCLUDE_HELD) && s_store)
		. += s_store

	if(include_flags & INCLUDE_POCKETS)
		if(l_store)    . += l_store
		if(r_store)    . += r_store

/mob/living/carbon/human/put_in_hands(obj/item/item_to_equip)
	if(QDELETED(item_to_equip) || !istype(item_to_equip))
		return FALSE

	if(put_in_active_hand(item_to_equip) || put_in_inactive_hand(item_to_equip))
		return TRUE

	return ..()

/mob/living/carbon/human/proc/update_noise_level()
	is_noisy = FALSE
	if (lying || !shoes || !istype(shoes, /obj/item/clothing/shoes))
		return

	var/obj/item/clothing/shoes/clothing_shoes = shoes

	if (clothing_shoes.silent)
		return

	is_noisy = TRUE

/mob/living/carbon/human/proc/get_covering_equipped_item_by_zone(var/zone)
	var/obj/item/organ/external/O = get_organ(zone)
	if(O)
		return get_covering_equipped_item(O.body_part)

/mob/living/carbon/human/has_held_item_slot()
	for(var/bp in held_item_slots)
		var/obj/item/organ/external/E = organs_by_name[bp]
		if(E && !E.is_stump())
			return TRUE
	return FALSE
