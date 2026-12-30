/mob/living/carbon
	/// The pending offer, cleared when the offer ends or the item leaves our hands.
	var/atom/movable/screen/item_offer/item_offer
	COOLDOWN_DECLARE(item_offer_cooldown)

/mob/living/carbon/verb/give(mob/living/carbon/human/target in view(1) - usr)
	set category = "IC"
	set name = "Give"
	set desc = "Offer the item in your active hand. Anyone in reach can snatch it. Click to withdraw it."

	do_give(target)

/// Both starting and accepting an offer require two capable participants and a transferable held item.
/mob/living/carbon/proc/can_give_item(mob/living/carbon/human/target, obj/item/item, snatching = FALSE)
	if(!istype(target) || QDELETED(target) || target == src)
		return FALSE
	// Only the person trying to snatch an offer should see a failed reach or capability check.
	if(snatching)
		if(use_check_and_message(target) || target.use_check(src))
			return FALSE
	else if(target.use_check_and_message(src))
		return FALSE
	else if(use_check(target))
		to_chat(src, SPAN_WARNING("\The [target.get_name_for(src)] is in no condition to handle items!"))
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
/mob/living/carbon/proc/do_give(mob/living/carbon/human/target, from_throw = FALSE)
	var/obj/item/item = get_active_hand()
	if(!can_give_item(target, item))
		return

	if(from_throw && target.in_throw_mode && target.a_intent == I_HELP)
		hand_over_item(target, item)
		return

	if(item_offer)
		to_chat(src, SPAN_NOTICE("You already have an offer pending."))
		return
	if(!COOLDOWN_FINISHED(src, item_offer_cooldown))
		return

	COOLDOWN_START(src, item_offer_cooldown, 1 SECOND)
	face_atom(target, TRUE)
	item_offer = new(null, src, target, item)

/// Choose a usable destination in the selected pair before releasing the giver's grip.
/mob/living/carbon/proc/hand_over_item(mob/living/carbon/human/target, obj/item/item, snatched = FALSE)
	var/receiving_slot
	for(var/slot in target.get_empty_hand_slots(active_pair_only = TRUE))
		var/obj/item/organ/external/hand = target.get_organ(slot)
		if(!hand?.is_usable() || !item.mob_can_equip(target, slot, disable_warning = TRUE))
			continue
		receiving_slot = slot
		if(slot == target.get_active_held_item_slot())
			break
	if(!receiving_slot)
		if(!snatched)
			to_chat(src, SPAN_NOTICE("\The [target.get_name_for(src)] needs a free hand to take \the [item]."))
		to_chat(target, SPAN_WARNING("You need a free hand to take \the [item]."))
		return

	// Unequipping also closes any pending offer for this item.
	if(!unEquip(item) || QDELETED(item))
		return
	item.on_give(src, target)
	if(QDELETED(item))
		return

	target.equip_to_slot_if_possible(item, receiving_slot)
	if(QDELETED(item))
		return
	if(!target.is_holding(item))
		if(isturf(item.loc))
			put_in_hands(item)
		to_chat(target, SPAN_WARNING("You couldn't take \the [item]."))
		return

	if(snatched)
		target.visible_message(SPAN_WARNING("\The [visual_actor(target)] snatches \the [item] from \the [visual_actor(src)]'s hand!"), SPAN_NOTICE("You snatch \the [item] from \the [visual_actor(src)]'s hand!"))
		log_attack("[key_name(target)] snatched [item] from [key_name(src)] during an item offer.")
	else
		visible_message(SPAN_NOTICE("\The [visual_actor(src)] hands \the [visual_actor(target)] \a [item]."), SPAN_NOTICE("You give \the [visual_actor(target)] \a [item]."))

/// Adapted from Azure Peak's offered_item_effect. The real item stays in the giver's hand.
/atom/movable/screen/item_offer
	name = "item offer"
	layer = ABOVE_HUMAN_LAYER
	plane = GAME_PLANE
	mouse_opacity = MOUSE_OPACITY_ICON
	var/mob/living/carbon/giver
	var/mob/living/carbon/human/recipient
	var/obj/item/offered_item
	/// Each hovering client sees its own highlight without changing the shared click target.
	var/list/hover_images
	/// Do not accept clicks after expiry even if the deletion timer is late.
	var/expires_at

/atom/movable/screen/item_offer/Initialize(mapload, mob/living/carbon/giver, mob/living/carbon/human/recipient, obj/item/offered_item)
	. = ..()
	if(!giver || !recipient || !offered_item)
		return INITIALIZE_HINT_QDEL
	src.giver = giver
	src.recipient = recipient
	src.offered_item = offered_item
	expires_at = world.time + 11 SECONDS
	QDEL_IN(src, expires_at - world.time)

	appearance = offered_item.appearance
	// The offer is in the giver's vis_contents and has no turf of its own.
	SET_PLANE_EXPLICIT(src, initial(plane), giver)
	layer = initial(layer)
	mouse_opacity = MOUSE_OPACITY_ICON
	maptext = null
	alpha = 210
	// Match the pointing glow at reduced opacity for the full offer duration.
	filters += filter(type = "drop_shadow", x = 0, y = -1, size = 1, offset = 1, color = "[COLOR_RED]cc")
	giver.add_vis_contents(src)
	giver.visible_message(SPAN_NOTICE("\The [visual_actor(giver)] offers \the [offered_item] to \the [visual_actor(recipient)]."), ignored_mobs = list(giver, recipient))

	for(var/mob/living/participant in list(giver, recipient))
		RegisterSignal(participant, COMSIG_MOVABLE_MOVED, PROC_REF(update_position))
		RegisterSignals(participant, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH), PROC_REF(end_offer))
	RegisterSignals(offered_item, list(COMSIG_MOVABLE_MOVED, COMSIG_ITEM_REMOVE, COMSIG_ITEM_DROPPED, COMSIG_QDELETING), PROC_REF(end_offer))
	update_position()

	to_chat(giver, SPAN_NOTICE("You offer \the [offered_item] to \the [recipient.get_name_for(giver)]."))
	to_chat(recipient, SPAN_NOTICE("\The [giver.get_name_for(recipient)] offers you \a [offered_item]."))

/atom/movable/screen/item_offer/Destroy()
	for(var/client/viewer in hover_images)
		clear_hover(viewer)
	hover_images = null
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
	var/offset_x = (recipient.x - giver.x) * half_tile
	animate(src, pixel_x = offset_x, pixel_y = offset_y, time = 0.2 SECONDS)
	for(var/client/viewer in hover_images)
		animate(hover_images[viewer], pixel_x = offset_x, pixel_y = offset_y, time = 0.2 SECONDS)

/atom/movable/screen/item_offer/proc/available_to(mob/user)
	if(QDELETED(src) || QDELETED(user) || world.time >= expires_at || giver.item_offer != src)
		return FALSE
	return user == giver || ishuman(user)

/atom/movable/screen/item_offer/MouseEntered(location, control, params)
	. = ..()
	var/client/viewer = usr?.client
	if(!viewer || LAZYACCESS(hover_images, viewer) || !available_to(usr))
		return
	var/image/highlight = create_highlight()
	highlight.alpha = 0
	LAZYSET(hover_images, viewer, highlight)
	viewer.images += highlight
	animate(highlight, alpha = src.alpha, time = 0.15 SECONDS, easing = QUAD_EASING | EASE_OUT)

/atom/movable/screen/item_offer/MouseExited()
	. = ..()
	clear_hover(usr?.client)

/// Anchor the preview to the giver like the offer, and let clicks pass through to the original.
/atom/movable/screen/item_offer/proc/create_highlight()
	var/image/highlight = image(null, giver)
	highlight.appearance = appearance
	highlight.layer = ABOVE_ABOVE_HUMAN_LAYER
	highlight.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	highlight.filters = offered_item.filters
	highlight.filters += filter(type = "outline", size = 1, color = COLOR_RED)
	return highlight

/atom/movable/screen/item_offer/proc/clear_hover(client/viewer)
	var/image/highlight = LAZYACCESS(hover_images, viewer)
	if(!highlight)
		return
	viewer.images -= highlight
	LAZYREMOVE(hover_images, viewer)
	qdel(highlight)

/atom/movable/screen/item_offer/Click(location, control, params)
	var/mob/user = usr
	if(!available_to(user))
		return
	var/list/modifiers = params2list(params)
	if((!modifiers[LEFT_CLICK] && modifiers[BUTTON] != LEFT_CLICK) || modifiers[SHIFT_CLICK] || modifiers[ALT_CLICK])
		return
	if(modifiers[CTRL_CLICK])
		if(user == recipient)
			to_chat(giver, SPAN_NOTICE("\The [recipient.get_name_for(giver)] declines your offer."))
			to_chat(recipient, SPAN_NOTICE("You decline \the [giver.get_name_for(recipient)]'s offer."))
			qdel(src)
		return
	if(user == giver)
		to_chat(giver, SPAN_NOTICE("You withdraw your offer."))
		to_chat(recipient, SPAN_NOTICE("\The [giver.get_name_for(recipient)] withdraws the offer."))
		qdel(src)
		return

	var/snatching = user != recipient
	if(giver.can_give_item(user, offered_item, snatching = snatching))
		giver.hand_over_item(user, offered_item, snatched = snatching)
