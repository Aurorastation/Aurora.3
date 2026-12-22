/mob/living/carbon
	/// The pending offer, cleared when the offer ends or the item leaves our hands.
	var/atom/movable/screen/item_offer/item_offer
	COOLDOWN_DECLARE(item_offer_cooldown)

/mob/living/carbon/verb/give(mob/living/carbon/human/target in view(1) - usr)
	set category = "IC"
	set name = "Give"
	set desc = "Offer the item in your active hand. Click the offered item to withdraw it."

	do_give(target)

/mob/living/carbon/verb/give_discreetly(mob/living/carbon/human/target in view(1) - usr)
	set category = "IC"
	set name = "Give Discreetly"
	set desc = "Make an item offer that only you and the recipient can see."

	do_give(target, discreet = TRUE)

/// Both starting and accepting an offer require two capable participants and a transferable held item.
/mob/living/carbon/proc/can_give_item(mob/living/carbon/human/target, obj/item/item)
	if(!istype(target) || QDELETED(target) || target == src || target.use_check_and_message(src))
		return FALSE
	if(use_check(target))
		to_chat(src, SPAN_WARNING("\The [target] is in no condition to handle items!"))
		return FALSE

	if(QDELETED(item) || item.loc != src || !is_holding(item))
		to_chat(src, SPAN_WARNING("You need to hold the item you want to give."))
		return FALSE
	if(!can_use_held_item(item) || istype(item, /obj/item/offhand) || (item.item_flags & ITEM_FLAG_NO_MOVE) || !canUnEquip(item))
		to_chat(src, SPAN_WARNING("You can't hand over \the [item]."))
		return FALSE
	if(item.too_heavy_to_throw(src))
		to_chat(src, SPAN_WARNING("\The [item] is too heavy for you to hand over."))
		return FALSE
	return TRUE

/// A recipient already catching on Help intent has opted in to an immediate Help throw.
/mob/living/carbon/proc/do_give(mob/living/carbon/human/target, discreet = FALSE, from_throw = FALSE)
	var/obj/item/item = get_active_hand()
	if(!can_give_item(target, item))
		return

	if(from_throw && target.in_throw_mode && target.a_intent == I_HELP)
		hand_over_item(target, item)
		return

	if(item_offer)
		to_chat(src, SPAN_NOTICE("Click your current offer to withdraw it first."))
		return
	if(!COOLDOWN_FINISHED(src, item_offer_cooldown))
		return

	COOLDOWN_START(src, item_offer_cooldown, 1 SECOND)
	face_atom(target, TRUE)
	item_offer = new(null, src, target, item, discreet)

/// Choose a usable destination in the selected pair before releasing the giver's grip.
/mob/living/carbon/proc/hand_over_item(mob/living/carbon/human/target, obj/item/item, discreet = FALSE)
	var/receiving_slot
	for(var/slot in target.get_empty_hand_slots(active_pair_only = TRUE))
		var/obj/item/organ/external/hand = target.get_organ(slot)
		if(!hand?.is_usable() || !item.mob_can_equip(target, slot, disable_warning = TRUE))
			continue
		receiving_slot = slot
		if(slot == target.get_active_held_item_slot())
			break
	if(!receiving_slot)
		to_chat(src, SPAN_NOTICE("\The [target] needs a free hand to take \the [item]."))
		to_chat(target, SPAN_WARNING("You need a free hand to take \the [item]."))
		return

	// Unequipping also closes any pending offer for this item.
	if(!unEquip(item) || QDELETED(item))
		return
	item.on_give(src, target)
	if(QDELETED(item))
		return

	// Hand equipment plays a pickup sound to everyone nearby. Only silence this non-sleeping equip.
	var/normal_pickup_sound = item.pickup_sound
	if(discreet)
		item.pickup_sound = null
	target.equip_to_slot_if_possible(item, receiving_slot)
	if(QDELETED(item))
		return
	if(discreet)
		item.pickup_sound = normal_pickup_sound

	if(!target.is_holding(item))
		if(isturf(item.loc))
			put_in_hands(item)
		to_chat(target, SPAN_WARNING("You couldn't take \the [item]."))
		return

	if(discreet)
		to_chat(src, SPAN_NOTICE("You discreetly pass \the [item] to \the [target]."))
		to_chat(target, SPAN_NOTICE("\The [src] discreetly passes you \the [item]."))
	else
		visible_message(SPAN_NOTICE("\The [src] hands \the [target] \a [item]."), SPAN_NOTICE("You give \the [target] \a [item]."))

/// Adapted from Azure Peak's offered_item_effect. The real item stays in the giver's hand.
/atom/movable/screen/item_offer
	name = "item offer"
	layer = ABOVE_HUMAN_LAYER
	plane = GAME_PLANE
	mouse_opacity = MOUSE_OPACITY_ICON
	var/mob/living/carbon/giver
	var/mob/living/carbon/human/recipient
	var/obj/item/offered_item
	/// Private offers attach to this image instead of the giver's public appearance.
	var/image/private_display
	/// Expiry in world time. Also distinguishes old chat links if BYOND reuses the reference.
	var/expires_at

/atom/movable/screen/item_offer/Initialize(mapload, mob/living/carbon/giver, mob/living/carbon/human/recipient, obj/item/offered_item, discreet)
	. = ..()
	if(!giver || !recipient || !offered_item)
		return INITIALIZE_HINT_QDEL
	src.giver = giver
	src.recipient = recipient
	src.offered_item = offered_item
	expires_at = world.time + 11 SECONDS
	QDEL_IN(src, expires_at - world.time)

	appearance = offered_item.appearance
	reset_plane_and_layer()
	mouse_opacity = MOUSE_OPACITY_ICON
	maptext = null
	alpha = 210
	filters += filter(type = "drop_shadow", x = 0, y = 0, size = 2, offset = 1, color = COLOR_LIGHT_CYAN)
	if(discreet)
		private_display = image(icon = 'icons/effects/effects.dmi', loc = giver, icon_state = "nothing")
		private_display.add_vis_contents(src)
		if(giver.client)
			giver.client.images += private_display
		if(recipient.client)
			recipient.client.images += private_display
	else
		giver.add_vis_contents(src)
		giver.visible_message(SPAN_NOTICE("\The [giver] holds out \the [offered_item] to \the [recipient]."), ignored_mobs = list(giver, recipient))

	for(var/mob/living/participant in list(giver, recipient))
		RegisterSignal(participant, COMSIG_MOVABLE_MOVED, PROC_REF(update_position))
		RegisterSignals(participant, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH), PROC_REF(end_offer))
	RegisterSignals(offered_item, list(COMSIG_MOVABLE_MOVED, COMSIG_ITEM_REMOVE, COMSIG_ITEM_DROPPED, COMSIG_QDELETING), PROC_REF(end_offer))
	update_position()

	var/link = "byond://?src=[REF(src)];offer=[expires_at]"
	var/adverb = discreet ? "discreetly " : ""
	to_chat(giver, SPAN_NOTICE("You [adverb]offer \the [offered_item] to \the [recipient]. <a href='[link];action=withdraw'>Withdraw</a>"))
	to_chat(recipient, SPAN_NOTICE("\The [giver] [adverb]offers you \a [offered_item]. Click the item to take it. \
		<a href='[link];action=accept'>Accept</a> or <a href='[link];action=decline'>Decline</a>."))

/atom/movable/screen/item_offer/Destroy()
	if(private_display)
		if(giver?.client)
			giver.client.images -= private_display
		if(recipient?.client)
			recipient.client.images -= private_display
		private_display.clear_vis_contents()
		QDEL_NULL(private_display)
	else
		giver?.remove_vis_contents(src)
	if(giver?.item_offer == src)
		giver.item_offer = null
	giver = null
	recipient = null
	offered_item = null
	return ..()

/atom/movable/screen/item_offer/proc/end_offer()
	SIGNAL_HANDLER
	qdel(src)

/// Keep the item halfway between the participants while they remain in reach.
/atom/movable/screen/item_offer/proc/update_position()
	SIGNAL_HANDLER
	if(!giver.Adjacent(recipient) || !recipient.Adjacent(giver))
		qdel(src)
		return
	var/half_tile = world.icon_size / 2
	var/offset_y = giver.loc == recipient.loc ? half_tile : (recipient.y - giver.y) * half_tile + 4
	animate(src, pixel_x = (recipient.x - giver.x) * half_tile, pixel_y = offset_y, time = 0.2 SECONDS)

/atom/movable/screen/item_offer/Click(location, control, params)
	var/list/modifiers = params2list(params)
	if((!modifiers[LEFT_CLICK] && modifiers[BUTTON] != LEFT_CLICK) || modifiers[SHIFT_CLICK] || modifiers[CTRL_CLICK] || modifiers[ALT_CLICK])
		return
	respond(usr, usr == giver ? "withdraw" : "accept")

/atom/movable/screen/item_offer/Topic(href, href_list)
	if(..() || href_list["offer"] != "[expires_at]")
		return
	respond(usr, href_list["action"])

/atom/movable/screen/item_offer/proc/respond(mob/user, action)
	if(QDELETED(src) || world.time >= expires_at || giver.item_offer != src)
		return
	if(user == giver && action == "withdraw")
		to_chat(giver, SPAN_NOTICE("You withdraw your offer."))
		to_chat(recipient, SPAN_NOTICE("\The [giver] withdraws the offer."))
		qdel(src)
		return
	if(user != recipient)
		return
	if(action == "decline")
		to_chat(giver, SPAN_NOTICE("\The [recipient] declines your offer."))
		to_chat(recipient, SPAN_NOTICE("You decline \the [giver]'s offer."))
		qdel(src)
		return
	if(action == "accept" && giver.can_give_item(recipient, offered_item))
		giver.hand_over_item(recipient, offered_item, discreet = !isnull(private_display))
