ABSTRACT_TYPE(/obj/structure/cart)
	crafting_category = CRAFTING_CATEGORY_STORAGE
	name = "cart parent item"
	desc = DESC_PARENT
	icon_state = "cart"
	anchored = FALSE
	density = TRUE
	climbable = TRUE
	build_amt = 15
	material = MATERIAL_STEEL
	slowdown = 0
	atom_flags = CRITICAL_ATOM
	movable_flags = MOVABLE_FLAG_WHEELED
	var/movesound = 'sound/effects/roll.ogg'

/obj/structure/cart/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "<b>CTRL-Click</b> to start dragging this cart. This object has a special dragging behaviour: when dragged, character's movement \
		directs the cart and the character is subsequently pulled by it."

/obj/structure/cart/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "An empty cart can be taken apart with a <b>wrench</b> or a <b>welder</b>. Or a <b>plasma cutter</b>, if you're that hardcore. If it contains anything when disassembled, these contents will spill onto the floor."
/obj/structure/cart/proc/take_apart(var/mob/user = null, var/obj/item/object)
	if(user)
		if(object.tool_behaviour == TOOL_WELDER)
			var/obj/item/welder = object
			welder.play_tool_sound(get_turf(src), 50)
		user.visible_message("<b>[user]</b> starts taking apart the [src]...", SPAN_NOTICE("You start disassembling the [src]..."))
		if(!do_after(user, 30, do_flags = DO_DEFAULT & ~DO_USER_SAME_HAND))
			return

	dismantle()

/obj/structure/cart/ex_act(severity)
	spill(100 / severity)
	..()

/obj/structure/cart/proc/spill(var/chance = 100)

/obj/structure/cart/proc/update_slowdown()

/obj/structure/cart/relaymove(mob/living/user, direction)
	. = ..()

	if(user.incapacitated() || user.restrained() || !has_push_grip(user))
		return

	user.set_glide_size(glide_size)

	if(!can_step_with_grabbers(user, direction))
		// Keep collision interactions (including opening doors), but leave handlers in place.
		step(src, direction)
		set_dir(direction)
		return

	// move driver
	if(LAZYLEN(grabbed_by))
		for(var/obj/item/grab/G as anything in grabbed_by)
			var/turf/next_driver_step = get_step(G.grabber, get_dir(G.grabber, loc))
			if(get_dist(src, G.grabber) <= 1)
				if(next_driver_step != get_step(src, direction)) //don't overlap turfs
					step(G.grabber, get_dir(G.grabber, loc))
			else
				qdel(G)

	// move cart
	step(src, direction)
	set_dir(direction)

/obj/structure/cart/Move()
	. = ..()
	if(has_gravity())
		playsound(src, movesound, 50, 1)

	if(LAZYLEN(grabbed_by))
		for(var/obj/item/grab/G as anything in grabbed_by)
			if(get_dist(src, G.grabber) > 1)
				to_chat(G.grabber, SPAN_WARNING("You lost your grip!"))
				qdel(G)

/obj/structure/cart/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(air_group || (height==0))
		return TRUE
	if(mover?.movement_type & PHASING)
		return TRUE
	if(istype(mover) && mover.pass_flags & PASSTABLE)
		return TRUE
	if(istype(mover, /mob/living))
		for(var/obj/item/grab/G as anything in grabbed_by)
			if(G.grabber == mover)
				return TRUE
	else
		if(istype(mover, /obj/projectile))
			return prob(20)
		else
			return !density

ABSTRACT_TYPE(/obj/structure/cart/storage)
	var/has_items = FALSE

	/// Used for displaying and handling radial menu. Collective list of every single item this object contains.
	var/list/storage_contents = list()

/obj/structure/cart/storage/proc/handle_storing(var/attacking_item, var/mob/user, var/should_store, var/storage_is_full)

/obj/structure/cart/storage/proc/get_storage_contents_list()

/obj/structure/cart/storage/take_apart(var/mob/user = null, var/obj/object)
	if(has_items)
		spill()
	. = ..()

/// Subtypes define storage acceptance independently of their tool interactions.
/obj/structure/cart/storage/proc/can_store_item(obj/item/item)
	return FALSE

/obj/structure/cart/storage/proc/store_item(obj/item/item, mob/user)
	return FALSE

/// Clear a subtype's storage bookkeeping only after the object has actually moved.
/obj/structure/cart/storage/proc/remove_stored_reference(atom/movable/item)
	return

/obj/structure/cart/storage/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	if(!isliving(user) || !user.can_fine_manipulate() || user.incapacitated() || user.restrained())
		return
	get_storage_contents_list()
	var/requested_slot = user.get_active_held_item_slot()
	var/list/choices = list()
	for(var/atom/movable/stored in storage_contents)
		if(QDELETED(stored) || stored.loc != src)
			continue
		choices[stored] = image(stored.icon, stored.icon_state)
	if(!length(choices))
		return
	var/atom/movable/chosen = show_radial_menu(user, src, choices, require_near = TRUE, tooltips = TRUE)
	if(QDELETED(src) || QDELETED(chosen) || !chosen || user.incapacitated() || user.restrained() || !Adjacent(user) || user.get_active_held_item_slot() != requested_slot || !user.can_fine_manipulate())
		return
	get_storage_contents_list()
	if(!(chosen in choices) || !(chosen in storage_contents) || chosen.loc != src)
		return

	if(isitem(chosen))
		var/obj/item/item = chosen
		if(ishuman(user))
			// Equip directly: a failed put_in_hands() would drop stored cargo on the floor.
			var/list/slots = list(requested_slot)
			if(user.can_fine_manipulate())
				for(var/slot in user.get_empty_hand_slots())
					slots |= slot
			var/equipped = FALSE
			var/mob/living/carbon/human/human = user
			for(var/slot in slots)
				var/obj/item/organ/external/gripper = human.get_organ(slot)
				if(!gripper || !gripper.is_usable() || ORGAN_IS_DISLOCATED(gripper) || !human.can_fine_manipulate(slot))
					continue
				if(user.equip_to_slot_if_possible(item, slot, disable_warning = TRUE))
					equipped = TRUE
					break
			if(!equipped)
				to_chat(user, SPAN_WARNING("You need a free grip capable of holding \the [item]."))
				return
		else
			user.put_in_hands(item)
			if(item.loc == src)
				return
	else
		// Large mounted structures, such as mop buckets, need ordinary hands.
		if(!user.can_fine_manipulate())
			return
		chosen.forceMove(get_turf(user))
		chosen.update_icon()

	remove_stored_reference(chosen)
	get_storage_contents_list()
	update_slowdown()
	to_chat(user, SPAN_NOTICE("You take \the [chosen] from \the [src]."))
