#define CRATE_SHELF_LAYER_STEP 0.001

/obj/structure/crate_shelf
	name = "crate shelf"
	desc = "It's a shelf! For storing crates!"
	icon = 'icons/obj/structure/crate_shelf.dmi'
	icon_state = "shelf_base"
	var/shelf_stack = "shelf_stack"
	density = TRUE
	anchored = TRUE
	layer = BELOW_OBJ_LAYER

	var/capacity = 3 // Default capacity of the shelf
	var/use_delay = 1 SECONDS // Default interaction delay of the shelf
	var/list/shelf_contents
	var/vertical_offset = 10 // Vertical pixel offset of shelving-related things. Set to 10 by default due to this leaving more of the crate on-screen to be clicked.

	var/manipulating = FALSE

	var/obj/item/stack/dismantle_mat = /obj/item/stack/rods
	build_amt = 10

// For testing only.
/obj/structure/crate_shelf/tall
	capacity = 12

/obj/structure/crate_shelf/mechanics_hints()
	. = list()
	. += ..()
	. += "Drag a crate on to the shelf, to put it on it."
	. += "Drag a crate from the shelf to the ground to remove it."
	. += "A carried crate can be placed directly onto the shelf, and a shelved crate can be picked up with both hands free."

/obj/structure/crate_shelf/Initialize(mapload)
	. = ..()
	LAZYSETLEN(shelf_contents, capacity)
	update_icon()
	return mapload ? INITIALIZE_HINT_LATELOAD : INITIALIZE_HINT_NORMAL

/obj/structure/crate_shelf/LateInitialize()
	. = ..()
	var/next_free
	for(var/obj/I in loc)
		if (!istype(I, /obj/structure/closet/crate))
			continue
		next_free = LAZYFIND(shelf_contents, null)
		if(!next_free)
			continue
		put_in(I, next_free)


/obj/structure/crate_shelf/update_icon()
	ClearOverlays()
	var/stack_layer // This is used to generate the sprite layering of the shelf pieces.
	var/stack_offset // This is used to generate the vertical offset of the shelf pieces.
	for(var/i in 1 to (capacity - 1))
		stack_layer = get_crate_layer(i + 1) - CRATE_SHELF_LAYER_STEP / 2 // Keep each support just below its crate.
		stack_offset = vertical_offset * i // Make each shelf piece physically above the last.
		var/image/I = image(icon, icon_state = shelf_stack, layer = stack_layer, pixel_y = stack_offset)
		AddOverlaysWithEmissiveBlocker(I)

/obj/structure/crate_shelf/Destroy()
	LAZYCLEARLIST(shelf_contents)
	return ..()

/obj/structure/crate_shelf/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/package/carried_crate))
		load_carried(attacking_item, user)
		return
	. = ..()
	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		dismantle(attacking_item, user)

/obj/structure/crate_shelf/dismantle(obj/item/W, mob/user)
	// if(!LAZYLEN(shelf_contents))
	var/empty = TRUE
	for(var/c in shelf_contents)
		if(c != null)
			empty = FALSE
	if(!empty)
		to_chat(user, SPAN_NOTICE("Remove any crates from \the [src] before dismantling it."))
		return
	if(manipulating)
		return
	manipulating = TRUE
	user.visible_message("<b>[visual_actor(user)]</b> begins dismantling \the [src].",
						SPAN_NOTICE("You begin dismantling \the [src]."))
	if(!W.use_tool(src, user, 2 SECONDS, volume = 50))
		manipulating = FALSE
		return
	user.visible_message("\The [visual_actor(user)] dismantles \the [src].",
						SPAN_NOTICE("You dismantle \the [src]."))
	new dismantle_mat(src.loc, 10)
	qdel(src)

/obj/structure/crate_shelf/proc/relay_container_resist_act(mob/living/user, obj/structure/closet/crate)
	to_chat(user, SPAN_NOTICE("You begin attempting to knock [crate] out of [src]."))
	visible_message(SPAN_DANGER("\The [crate] begins to shake violently!"), blind_message = SPAN_DANGER("You hear the sound of metal thrashing around nearby."), intent_message = THUNK_SOUND, visible_message_flags = LOCAL_MESSAGE)
	crate.shake_animation()

	if(do_after(user, 20 SECONDS, target = crate))
		if(!user || user.stat != CONSCIOUS || user.loc != crate || crate.loc != src)
			return // If the user is in a strange condition, return early.
		crate.shake_animation()
		visible_message(SPAN_WARNING("\The [crate] falls off the [src]!"), blind_message = SPAN_NOTICE("You hear a thud."), intent_message = THUNK_SOUND, visible_message_flags = LOCAL_MESSAGE)
		crate.forceMove(loc) // Drop the crate onto the shelf,
		step_rand(crate, 1) // Then try to push it somewhere.
		crate.update_closet_appearance(initial(crate.layer)) // Reset the crate back to having the default layer, otherwise we might get strange interactions.
		crate.pixel_y = initial(crate.pixel_y) // Reset the crate back to having no offset, otherwise it will be floating.
		shelf_contents[shelf_contents.Find(crate)] = null // Remove the reference to the crate from the list.
		handle_visuals()

/obj/structure/crate_shelf/proc/eject_trapped_mob(mob/living/user)
	if(user.loc != src)
		return FALSE
	user.forceMove(get_turf(src))
	user.visible_message(
		SPAN_NOTICE("\The [visual_actor(user)] climbs down from \the [src]."),
		SPAN_NOTICE("You climb down from \the [src].")
	)
	return TRUE


/obj/structure/crate_shelf/proc/handle_visuals()
	vis_contents = contents // It really do be that shrimple.
	return

/// Raised tiers overlap the turf behind the shelf and must cover characters standing there.
/obj/structure/crate_shelf/proc/get_crate_layer(shelf_slot)
	if(shelf_slot <= 1)
		return BELOW_OBJ_LAYER
	return ABOVE_HUMAN_LAYER + CRATE_SHELF_LAYER_STEP * (shelf_slot - 2)

/obj/structure/crate_shelf/proc/load(obj/structure/closet/crate/crate, mob/user)
	// Check if the shelf has an empty spot, notify the player if not.
	var/next_free = LAZYFIND(shelf_contents, null)
	if(!next_free)
		to_chat(user, SPAN_NOTICE("The shelf is full."))
		balloon_alert(user, "shelf full!")
		return FALSE
	user.face_atom(src, TRUE)
	visible_message("\The [visual_actor(user)] starts to put \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
	if(do_after(user, use_delay, target = crate))
		if(shelf_contents[next_free] != null)
			// Something has been added to the shelf while we were waiting, abort!
			visible_message("\The [visual_actor(user)] stops putting \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
			to_chat(user, SPAN_NOTICE("Something else was added to the shelf first."))
			return FALSE
		if(crate.opened) // If the crate is open, try to close it.
			if(!crate.close())
				visible_message("\The [visual_actor(user)] stops putting \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
				to_chat(user, SPAN_NOTICE("The crate couldn't be closed."))
				return FALSE // If we fail to close it, don't load it into the shelf.
		put_in(crate, next_free)
		visible_message("\The [visual_actor(user)] puts \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
		return TRUE
	visible_message("\The [visual_actor(user)] stops putting \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
	return FALSE // If the do_after() is interrupted, return FALSE!

/obj/structure/crate_shelf/proc/load_carried(obj/item/package/carried_crate/carrier, mob/living/carbon/human/user)
	if(!ishuman(user) || !user.Adjacent(src) || carrier.loc != user || !carrier.stored_crate)
		return FALSE
	var/next_free = LAZYFIND(shelf_contents, null)
	if(!next_free)
		to_chat(user, SPAN_NOTICE("The shelf is full."))
		balloon_alert(user, "shelf full!")
		return FALSE
	var/obj/structure/closet/crate/crate = carrier.stored_crate
	user.face_atom(src, TRUE)
	visible_message("\The [visual_actor(user)] starts to put \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
	if(!do_after(user, use_delay, target = carrier) || carrier.loc != user || carrier.stored_crate != crate || !user.Adjacent(src))
		visible_message("\The [visual_actor(user)] stops putting \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
		return FALSE
	if(shelf_contents[next_free] != null)
		to_chat(user, SPAN_NOTICE("Something else was added to the shelf first."))
		return FALSE
	put_in(crate, next_free)
	carrier.stored_crate = null
	user.drop_from_inventory(carrier, src)
	qdel(carrier)
	visible_message("\The [visual_actor(user)] puts \the [crate] on \the [src].", visible_message_flags = LOCAL_MESSAGE)
	return TRUE

/obj/structure/crate_shelf/proc/put_in(obj/structure/closet/crate/crate, var/next_free)
	QDEL_NULL_LIST(crate.grabbed_by)
	LAZYSET(shelf_contents, next_free, crate)
	crate.forceMove(src) // Insert the crate into the shelf.
	crate.pixel_y = vertical_offset * (next_free - 1) // Adjust the vertical offset of the crate to look like it's on the shelf.
	crate.update_closet_appearance(get_crate_layer(next_free))
	handle_visuals()

/obj/structure/crate_shelf/proc/unload(obj/structure/closet/crate/crate, mob/user, turf/unload_turf)
	if(!unload_turf)
		unload_turf = get_turf(user) // If a turf somehow isn't passed into the proc, put it at the user's feet.
	if(!unload_turf.Enter(crate)) // If moving the crate from the shelf to the desired turf would bump, don't do it! Thanks Kapu1178 for the help here. - Generic DM
		to_chat(user, SPAN_NOTICE("There is no room for the crate."))
		return FALSE
	user.face_atom(src, TRUE)
	visible_message("\The [visual_actor(user)] starts unloading \the [crate] from \the [src].", visible_message_flags = LOCAL_MESSAGE)
	if(do_after(user, use_delay, target = crate))
		if(!LAZYFIND(shelf_contents, crate))
			visible_message("\The [visual_actor(user)] stops unloading \the [crate] from \the [src].", visible_message_flags = LOCAL_MESSAGE)
			to_chat(user, SPAN_NOTICE("The crate can't be moved."))
			return FALSE // If something has happened to the crate while we were waiting, abort!
		crate.pixel_y = initial(crate.pixel_y) // Reset the crate back to having no offset, otherwise it will be floating.
		crate.forceMove(unload_turf)
		crate.update_closet_appearance(initial(crate.layer)) // Restore the floor layer after leaving the shelf.
		shelf_contents[shelf_contents.Find(crate)] = null // We do this instead of removing it from the list to preserve the order of the shelf.
		handle_visuals()
		visible_message("\The [visual_actor(user)] unloads \the [crate] from \the [src].", visible_message_flags = LOCAL_MESSAGE)
		return TRUE
	visible_message("\The [visual_actor(user)] stops unloading \the [crate] from \the [src].", visible_message_flags = LOCAL_MESSAGE)
	return FALSE  // If the do_after() is interrupted, return FALSE!

/obj/structure/crate_shelf/proc/lift_to_hands(obj/structure/closet/crate/crate, mob/living/carbon/human/user)
	if(!ishuman(user) || !user.Adjacent(src) || crate.loc != src || !LAZYFIND(shelf_contents, crate))
		return FALSE
	if(length(user.get_empty_hand_slots()) < 2)
		to_chat(user, SPAN_WARNING("You need both hands free to lift \the [crate]."))
		return FALSE
	if(user.get_lift_capacity() < crate.get_effective_mass())
		to_chat(user, SPAN_WARNING("\The [crate] is too heavy for you to lift."))
		return FALSE
	user.face_atom(src, TRUE)
	visible_message("\The [visual_actor(user)] starts lifting \the [crate] from \the [src].", visible_message_flags = LOCAL_MESSAGE)
	if(!do_after(user, use_delay, target = crate) || !user.Adjacent(src) || crate.loc != src || !LAZYFIND(shelf_contents, crate))
		visible_message("\The [visual_actor(user)] stops lifting \the [crate] from \the [src].", visible_message_flags = LOCAL_MESSAGE)
		return FALSE
	if(length(user.get_empty_hand_slots()) < 2 || user.get_lift_capacity() < crate.get_effective_mass())
		return FALSE
	var/obj/item/package/carried_crate/carrier = new(get_turf(user))
	if(!carrier.wield(user))
		qdel(carrier)
		return FALSE
	shelf_contents[shelf_contents.Find(crate)] = null
	crate.update_closet_appearance(initial(crate.layer))
	crate.pixel_y = initial(crate.pixel_y)
	carrier.store_crate(crate)
	if(!user.put_in_active_hand(carrier))
		qdel(carrier)
		handle_visuals()
		return FALSE
	handle_visuals()
	visible_message("\The [visual_actor(user)] lifts \the [crate] from \the [src].", visible_message_flags = LOCAL_MESSAGE)
	return TRUE

#undef CRATE_SHELF_LAYER_STEP
