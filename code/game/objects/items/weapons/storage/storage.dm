// To clarify:
// For use_to_pickup and allow_quick_gather functionality,
// see item/attackby() (/game/objects/items.dm)
// Do not remove this functionality without good reason, cough reagent_containers cough.
// -Sayu

// Because tick_checking this code gets funky (it's bound directly into user interaction)
// We instead cap the amount of maximum storage space to 200. A loop that should be fine
// for the server to handle without dying.
#define STORAGE_SPACE_CAP 200

/obj/item/storage
	name = "storage"
	w_class = WEIGHT_CLASS_NORMAL

	///List of objects which this item can store (if set, it can't store anything else)
	var/list/can_hold

	///Boolean, if strict, the exact path has to be matched
	var/can_hold_strict = FALSE

	///List of objects which this item can't store (in effect only if can_hold isn't set)
	var/list/cant_hold

	///Max size of objects that this object can store (in effect only if can_hold isn't set)
	var/max_w_class = WEIGHT_CLASS_NORMAL

	///The sum of the storage costs of all the items in this storage item
	var/max_storage_space = 8

	///The number of storage slots in this container
	var/storage_slots

	var/care_about_storage_depth = TRUE

	///Set this to make it possible to use this item in an inverse way, so you can have the item in your hand and click items on the floor to pick them up.
	var/use_to_pickup

	///A list of blacklisted items; if you click a blacklisted item, it won't try to pick it up if use_to_pickup is true
	var/list/pickup_blacklist = list()

	///Set this to make the storage item group contents of the same type and display them as a number.
	var/display_contents_with_number

	///Set this variable to allow the object to have the 'empty' verb, which dumps all the contents on the floor.
	var/allow_quick_empty

	///Set this variable to allow the object to have the 'toggle mode' verb, which quickly collects all items from a tile.
	var/allow_quick_gather

	///Boolean, `FALSE` = pick one at a time, `TRUE` = pick all on tile
	var/collection_mode = TRUE

	///Sound played when used. null for no sound.
	var/use_sound = SFX_RUSTLE

	///Sound played when item inserted. null for no sound.
	var/rustle_sound = SFX_RUSTLE

	/// List of pre-filled items
	var/list/starts_with

	///Time it takes to empty bag, this is multiplies by number of objects stored
	var/empty_delay = 0 SECOND

	///Boolean, whether or not we should have the squish animation when inserting and removing objects
	var/animated = TRUE

	var/make_exact_fit = FALSE

/obj/item/storage/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(isghost(user) || isstoryteller(user))
		. += "It contains: [counting_english_list(contents)]"

/obj/item/storage/Destroy()
	close_all()
	return ..()

/obj/item/storage/resolve_attackby(atom/A, mob/user, click_parameters)
	. = ..()

	//Can't be used to pick up things by clicking them
	if(!use_to_pickup)
		return

	//Pick up everything in a tile
	if(collection_mode)
		var/turf/location_to_pickup = null
		if(isturf(A))
			location_to_pickup = A
		else
			var/turf/possible_turf_location = get_turf(A)
			if(isturf(possible_turf_location))
				location_to_pickup = possible_turf_location

		//If we found a turf, pick up things from there
		if(location_to_pickup)
			pickup_items_from_loc_and_feedback(user, location_to_pickup, explicit_request = TRUE)

	//Pick up one thing at a time
	else
		if(can_be_inserted(A))
			handle_item_insertion(A, FALSE, user)

/**
 * Pick up item from a location, respecting the tick time, and feedback the user
 *
 * This process can sleep
 *
 * * user - The user trying to pick up things
 * * location - A `/turf` to pick up things from
 * * explicit_request - Boolean, if the request to pick up was explicit (eg. user clicking on something) or not (eg. auto-grabbing),
 * suppresses the failure if nothing was picked up
 */
/obj/item/storage/proc/pickup_items_from_loc_and_feedback(mob/user, turf/location, explicit_request = FALSE)
	set waitfor = FALSE

	//pickup_result[1] is if there's any success, pickup_result[2] is if there's any failure
	//both are booleans
	var/list/pickup_result = pickup_items_from_loc(user, location, detail_insertions = explicit_request)

	//Choose the feedback message depending on what happened and send it to the user
	var/pickup_feedback_message
	if(pickup_result[1] && !pickup_result[2])
		pickup_feedback_message = SPAN_NOTICE("You put everything in \the [src].")

	else if(pickup_result[1] && pickup_result[2])
		pickup_feedback_message = SPAN_NOTICE("You put some things in \the [src].")

	else if(explicit_request && (!pickup_result[1] && pickup_result[2]))
		pickup_feedback_message = SPAN_NOTICE("You fail to pick anything up with \the [src].")

	//Check if we got a feedback message and, if so, send it to the user
	if(pickup_feedback_message)
		to_chat(user, pickup_feedback_message)

/**
 * Pick up item from a location, respecting the tick time
 *
 * Returns a `/list` in the format of `(SUCCESS, FAILURE)` (both booleans),
 * the first indicates if there was any successful pickup, the later if there was any failed pickup
 *
 * * user - The user trying to pick up things
 * * location - A `/turf` to pick up things from
 * * detail_insertions - A boolean, if `TRUE`, `can_be_inserted()` will be told to give feedbacks
 */
/obj/item/storage/proc/pickup_items_from_loc(mob/user, turf/location, detail_insertions = TRUE)
	RETURN_TYPE(/list)

	//In the format of list(SUCCESS, FAILURE)
	var/list/return_status = list(FALSE, FALSE)

	var/list/rejections = list()

	//So we know where the user is when the pickup starts
	var/original_location = user ? get_turf(user) : null

	for(var/obj/item/item in location)
		if(rejections[item.type]) // To limit bag spamming: any given type only complains once
			continue

		if (user && get_turf(user) != original_location)
			break

		if(!can_be_inserted(item, !detail_insertions))	// Note can_be_inserted still makes noise when the answer is no
			rejections[item.type] = TRUE	// therefore full bags are still a little spammy
			return_status[2] = TRUE
			CHECK_TICK
			continue

		return_status[1] = TRUE
		handle_item_insertion_deferred(item, user)
		CHECK_TICK	// Because people insist on picking up huge-ass piles of stuff.

	//Refresh the icon, add fingerprints and whatnot if we have picked up anything
	if(return_status[1])
		handle_storage_deferred(user)

	return return_status

/obj/item/storage/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	. = ..()
	if(!canremove)
		return
	if(!over || over == src)
		return
	if(ishuman(user) || issmall(user)) //so monkeys can take off their backpacks -- Urist
		if(over == user && Adjacent(user)) // this must come before the screen objects only block
			src.open(user)
			return
		var/atom/movable/screen/inventory/inventory_slot = over
		if(!istype(inventory_slot) || inventory_slot.slot_id == src.equip_slot)
			return

		//makes sure that the storage is equipped, so that we can't drag it into our hand from miles away.
		//there's got to be a better way of doing this.
		if(!(src.loc == user) || (src.loc && src.loc.loc == user))
			return
		if(use_check_and_message(user))
			return
		if(!(inventory_slot.slot_id in user.get_empty_hand_slots()))
			return
		if(user.transfer_to_slot(src, inventory_slot.slot_id))
			src.add_fingerprint(user)

/obj/item/storage/AltClick(var/mob/user)
	if(!canremove)
		return ..()
	if (!use_check_and_message(user))
		add_fingerprint(user)
		open(user)
		return TRUE
	. = ..()

/obj/item/storage/proc/return_inv()
	. = contents.Copy()

	for(var/obj/item/storage/S in src)
		. += S.return_inv()
	for(var/obj/item/gift/G in src)
		. += G.gift
		if (istype(G.gift, /obj/item/storage))
			var/obj/item/storage/gift_storage = G.gift
			. += gift_storage.return_inv()

/obj/item/storage/proc/show_to(mob/user)
	if(!user?.client || !storage_ui_accessible(user))
		return
	if(!is_open_for(user))
		for(var/obj/item/item in contents)
			if(item.on_found(user))
				return
	ui_interact(user)

/obj/item/storage/proc/hide_from(mob/user)
	var/datum/tgui/ui = SStgui.get_open_ui(user, src)
	ui?.close()

/obj/item/storage/proc/is_open_for(mob/user)
	return !!SStgui.get_open_ui(user, src)

/obj/item/storage/proc/open(mob/user)
	if(use_sound)
		playsound(src.loc, src.use_sound, 50, 0, -5)
	if(animated)
		animate_parent()
	show_to(user)

/obj/item/storage/proc/close(mob/user)
	hide_from(user)

/obj/item/storage/proc/close_all()
	return SStgui.close_uis(src)

/obj/item/storage/proc/update_storage_ui()
	if(length(open_uis))
		SStgui.update_uis(src)

/obj/item/storage/proc/storage_ui_unlocked()
	return TRUE

/obj/item/storage/proc/storage_ui_accessible(mob/user)
	if(!Adjacent(user) || !storage_ui_unlocked())
		return FALSE
	var/obj/item/outer = loc
	while(istype(outer))
		var/obj/item/storage/container = outer
		if(istype(container) && !container.storage_ui_unlocked())
			return FALSE
		outer = outer.loc
	return TRUE

/obj/item/storage/ui_status(mob/user, datum/ui_state/state)
	if(!user?.client || !storage_ui_accessible(user))
		return UI_CLOSE
	return user.shared_ui_interaction(src)

/obj/item/storage/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(ui)
		return
	ui = new(user, src, "ItemStorage", capitalize(name))
	if(!ui.open())
		qdel(ui)

/obj/item/storage/ui_static_data(mob/user)
	var/offset = 0
	for(var/datum/tgui/ui as anything in user.tgui_open_uis)
		if(ui.src_object == src)
			break
		if(ui.interface == "ItemStorage")
			offset += 42
	return list("initialOffset" = offset)

/obj/item/storage/proc/storage_ui_group_key(obj/item/item)
	if(!display_contents_with_number)
		return REF(item)
	if(item.storage_slot_sort_by_name)
		return "name:[item.name]"
	return "type:[item.type]"

/obj/item/storage/proc/storage_ui_groups()
	var/list/groups = list()
	for(var/obj/item/item in contents)
		var/group_key = storage_ui_group_key(item)
		var/list/group = groups[group_key]
		if(group)
			group += item
		else
			groups[group_key] = list(item)
	return groups

/obj/item/storage/proc/storage_ui_item_detail(obj/item/item)
	var/obj/item/stack/stack = item
	if(istype(stack) && stack.amount > 1)
		return "[stack.amount]"

/obj/item/storage/proc/storage_ui_capacity(used)
	if(isnull(storage_slots))
		return "[used] / [max_storage_space] space"
	return "[length(contents)] / [storage_slots] slots"

/obj/item/storage/proc/storage_ui_item_usage(obj/item/item)
	return isnull(storage_slots) ? item.get_storage_cost() : 1

/obj/item/storage/proc/storage_ui_usage_unit()
	return isnull(storage_slots) ? "space" : "slot"

/obj/item/storage/proc/item_exceeds_size_limit(obj/item/item)
	return !isnull(max_w_class) && item.w_class > max_w_class

/obj/item/storage/ui_data(mob/user)
	var/list/groups = storage_ui_groups()
	var/list/items = list()
	var/used = 0
	for(var/group_key in groups)
		var/list/group = groups[group_key]
		var/obj/item/item = group[1]
		var/group_usage = 0
		for(var/obj/item/entry as anything in group)
			group_usage += storage_ui_item_usage(entry)
		used += group_usage
		items += list(list(
			"ref" = REF(item),
			"name" = item.name,
			"sprite" = icon2base64html(item, sourceonly = TRUE),
			"count" = length(group),
			"detail" = storage_ui_item_detail(item),
			"usage" = group_usage,
			"container" = istype(item, /obj/item/storage)
		))
	var/obj/item/held = user.get_active_hand()
	var/too_large = held && held != src && item_exceeds_size_limit(held)
	return list(
		"items" = items,
		"capacity" = storage_ui_capacity(used),
		"usageUnit" = storage_ui_usage_unit(),
		"held" = held != src ? held?.name : null,
		"storeWarning" = too_large ? "Too large for \the [src]" : null,
		"heldRef" = held ? REF(held) : null
	)

/obj/item/storage/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || usr != ui.user || ui_status(usr, state) != UI_INTERACTIVE)
		return
	var/obj/item/held = usr.get_active_hand()
	if(params["heldRef"] != (held ? REF(held) : null))
		return TRUE
	switch(action)
		if("store")
			if(held && held != src)
				usr.ClickOn(src, "left=1")
		if("item")
			var/obj/item/item = locate(params["item"]) in contents
			if(!istype(item) || item.loc != src)
				return TRUE
			var/list/modifiers = list()
			var/button = params["middle"] ? "middle" : (params["right"] ? "right" : "left")
			modifiers[button] = 1
			for(var/key in list("shift", "alt", "ctrl"))
				if(params[key])
					modifiers[key] = 1
			usr.ClickOn(item, list2params(modifiers))
		else
			return
	if(usr.get_active_hand() != held)
		usr.update_hand_uis()
	return TRUE
/**
 * Checks if an item can be inserted in the storage
 *
 * Returns `TRUE` if it can be inserted, `FALSE` otherwise
 *
 * * item_to_check - The `/obj` to check if it can be inserted
 * * stop_messages - Boolean, if `TRUE`, prevents this proc from giving feedback messages
 */
/obj/item/storage/proc/can_be_inserted(obj/item/item_to_check, stop_messages = FALSE)
	SHOULD_NOT_SLEEP(TRUE)

	if(!istype(item_to_check))
		return FALSE

	if(usr && usr.isEquipped(item_to_check) && !usr.canUnEquip(item_to_check))
		return FALSE

	if(!item_to_check.dropsafety())
		return FALSE

	//Check if the item is in the storage already
	if(src.loc == item_to_check)
		return FALSE

	//Check if the storage is full, or in blacklist
	if(storage_slots != null && contents.len >= storage_slots)
		if(!stop_messages || is_type_in_list(item_to_check, pickup_blacklist)) // the is_type_in_list is a bit risky, but you tend to not want to pick up things in your blacklist anyway
			to_chat(usr, SPAN_NOTICE("\The [src] is full, make some space."))
		return FALSE

	//Check if the item is anchored
	if(item_to_check.anchored)
		return FALSE

	//Whitelist check for item holding
	if(LAZYLEN(can_hold))
		var/can_hold_item = can_hold_strict ? (item_to_check.type in can_hold) : is_type_in_list(item_to_check, can_hold)
		if(!can_hold_item)
			if(!stop_messages && ! istype(item_to_check, /obj/item/hand_labeler))
				to_chat(usr, SPAN_NOTICE("\The [src] cannot hold \the [item_to_check]."))
			return FALSE
		var/max_instances = can_hold[item_to_check.type]
		if(max_instances && instances_of_type_in_list(item_to_check, contents, TRUE) >= max_instances)
			if(!stop_messages && !istype(item_to_check, /obj/item/hand_labeler))
				to_chat(usr, SPAN_NOTICE("\The [src] has no more space specifically for \the [item_to_check]."))
			return FALSE

	//Blacklist check for item holding
	if(LAZYLEN(cant_hold) && is_type_in_list(item_to_check, cant_hold))
		if(!stop_messages)
			to_chat(usr, SPAN_NOTICE("\The [src] cannot hold [item_to_check]."))
		return FALSE

	if(item_exceeds_size_limit(item_to_check))
		if(!stop_messages)
			to_chat(usr, SPAN_NOTICE("\The [item_to_check] is too long for this [src]."))
		return FALSE

	var/total_storage_space = item_to_check.get_storage_cost()
	for(var/obj/item/I in contents)
		total_storage_space += I.get_storage_cost() //Adds up the combined w_classes which will be in the storage item if the item is added to it.

	if(total_storage_space > max_storage_space)
		if(!stop_messages)
			to_chat(usr, SPAN_NOTICE("\The [src] is too full, make some space."))
		return FALSE

	//To prevent the stacking of same sized storage items
	if(item_to_check.w_class >= src.w_class && (istype(item_to_check, /obj/item/storage)))
		if(!stop_messages)
			to_chat(usr, SPAN_NOTICE("\The [src] cannot hold [item_to_check] as it's a storage item of the same size."))
		return FALSE

	return TRUE

//This proc handles items being inserted. It does not perform any checks of whether an item can or can't be inserted. That's done by can_be_inserted()
//The stop_warning parameter will stop the insertion message from being displayed. It is intended for cases where you are inserting multiple items at once,
//such as when picking up all the items on a tile with one click.
/obj/item/storage/proc/handle_item_insertion(obj/item/W as obj, prevent_warning = 0, mob/user = usr)
	if(!istype(W)) return 0
	if(user)
		user.prepare_for_slotmove(W)
	W.forceMove(src)
	W.on_enter_storage(src)
	if(rustle_sound)
		playsound(src.loc, src.rustle_sound, 50, 0, -5)
	if(animated)
		animate_parent()
	if(user)
		W.dropped(user)
		if(!istype(W, /obj/item/forensics))
			add_fingerprint(user)

		if(!prevent_warning)
			if(W?.w_class >= WEIGHT_CLASS_NORMAL)
				user.visible_message(SPAN_NOTICE("\The [user] puts [W] into [src]."), SPAN_NOTICE("You put [W] into [src]."))
			else
				user.visible_message(SPAN_NOTICE("\The [user] puts [W] into [src]."), SPAN_NOTICE("You slip [W] into [src]."), null, 2)

	update_storage_ui()
	queue_icon_update()
	return 1

/**
 * This is for inserting more than one thing at a time,
 * you should call `handle_storage_deferred` after all the items have been inserted
 */
/obj/item/storage/proc/handle_item_insertion_deferred(obj/item/W, mob/user)
	SHOULD_NOT_SLEEP(TRUE)

	if (!istype(W))
		return FALSE

	if (user)
		user.prepare_for_slotmove(W)

	W.forceMove(src)
	W.on_enter_storage(src)
	if (user)
		W.dropped(user)

/obj/item/storage/proc/handle_storage_deferred(mob/user)
	add_fingerprint(user)
	user.update_icon()
	update_storage_ui()
	queue_icon_update()

//Call this proc to handle the removal of an item from the storage item. The item will be moved to the atom sent as new_target
/obj/item/storage/proc/remove_from_storage(obj/item/W, atom/new_location)
	if(!istype(W))
		return FALSE

	if(animated)
		animate_parent()

	if(istype(src, /obj/item/storage/box/fancy))
		var/obj/item/storage/box/fancy/F = src
		F.update_icon(TRUE)

	if(new_location)
		if(ismob(loc))
			W.dropped(usr)
		if(ismob(new_location))
			W.hud_layerise()
		else
			W.reset_plane_and_layer()
		W.forceMove(new_location)
	else
		W.forceMove(get_turf(src))

	if(W.maptext)
		W.maptext = ""
	W.on_exit_storage(src)
	update_storage_ui()
	update_icon()
	return TRUE

/obj/item/storage/proc/remove_from_storage_deferred(obj/item/W, atom/new_location, mob/user)
	if(!istype(W))
		return FALSE

	if(new_location)
		if(ismob(loc))
			W.dropped(user)
		if(ismob(new_location))
			W.hud_layerise()
		else
			W.reset_plane_and_layer()
		W.forceMove(new_location)
	else
		W.forceMove(get_turf(src))

	if(W.maptext)
		W.maptext = ""

	W.on_exit_storage(src)

	return TRUE

/obj/item/storage/proc/post_remove_from_storage_deferred(atom/oldloc, mob/user)
	update_storage_ui()

	if (istype(src, /obj/item/storage/box/fancy))
		update_icon(1)
	else
		update_icon()

//This proc is called when you want to place an item into the storage item.
//Its a safe proc for adding things to the storage that does the necessary checks. Object will not be moved if it fails
/obj/item/storage/proc/insert_into_storage(obj/item/W as obj, var/prevent_messages = 1)
	if(!can_be_inserted(W, prevent_messages))
		return

	return handle_item_insertion(W, prevent_messages)

/obj/item/storage/attackby(obj/item/attacking_item, mob/user)
	..()

	if(!attacking_item.dropsafety())
		return

	if(!can_be_inserted(attacking_item))
		return

	if(istype(attacking_item, /obj/item/tray))
		var/obj/item/tray/T = attacking_item
		if(T.current_weight > 0)
			T.spill(user)
			to_chat(user, SPAN_WARNING("Trying to place a loaded tray into [src] was a bad idea."))
			return

	if(istype(attacking_item, /obj/item/hand_labeler))
		var/obj/item/hand_labeler/HL = attacking_item
		if(HL.mode == 1)
			return

	attacking_item.add_fingerprint(user)
	return handle_item_insertion(attacking_item, null, user)

/obj/item/storage/dropped(mob/user)
	return ..()

/obj/item/storage/attack_hand(mob/user)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.l_store == src && !H.get_active_hand())	//Prevents opening if it's in a pocket.
			H.put_in_hands(src)
			H.l_store = null
			return
		if(H.r_store == src && !H.get_active_hand())
			H.put_in_hands(src)
			H.r_store = null
			return

	if (src.loc == user)
		//If the storage is already open, close it, otherwise open it
		if(is_open_for(user))
			src.close(user)
		else
			src.open(user)
	else
		..()
		for(var/mob/M in range(1, get_turf(src)) - user)
			if(is_open_for(M))
				src.close(M)
	src.add_fingerprint(user)
	return

/obj/item/storage/handle_middle_mouse_click(var/mob/user)
	if(Adjacent(user))
		open(user)
		return TRUE
	return FALSE

/obj/item/storage/verb/toggle_gathering_mode()
	set name = "Switch Gathering Method"
	set category = "Object"
	set src in usr

	collection_mode = !collection_mode
	switch (collection_mode)
		if(1)
			to_chat(usr, "[src] now picks up all items in a tile at once.")
		if(0)
			to_chat(usr, "[src] now picks up one item at a time.")


/obj/item/storage/verb/quick_empty()
	set name = "Empty Contents"
	set category = "Object"
	set src in usr

	if((!ishuman(usr) && (src.loc != usr)) || usr.stat || usr.restrained())
		return

	if(empty_delay)
		usr.visible_message("\The [usr] starts to empty the contents of \the [src]...", SPAN_NOTICE("You start emptying the contents of \the [src]..."))

	if(!do_after(usr, contents.len * empty_delay))
		return

	var/turf/T = get_turf(src)
	hide_from(usr)
	for(var/obj/item/I in contents)
		remove_from_storage_deferred(I, T, usr)

		CHECK_TICK

	post_remove_from_storage_deferred(loc, usr)
	usr.visible_message("<b>\The [usr]</b> empties the contents of \the [src].", SPAN_NOTICE("You empty the contents of \the [src]."))

// Override this to fill the storage object with stuff.
/obj/item/storage/proc/fill()
	if(LAZYLEN(starts_with))
		for(var/t in starts_with)
			if(!ispath(t))
				crash_with("[t] in [src]'s starts_with list is not a path!")
				continue
			for(var/i=0, i<starts_with[t], i++)
				new t(src)
	return

/obj/item/storage/Initialize(mapload, defer_shrinkwrap = FALSE)
	. = ..()

	if (max_storage_space > STORAGE_SPACE_CAP)
		LOG_DEBUG("STORAGE: [type] exceed STORAGE_SPACE_CAP. It has been reset to [STORAGE_SPACE_CAP].")
		max_storage_space = STORAGE_SPACE_CAP

	fill()

	if(make_exact_fit)
		make_exact_fit()

	for(var/obj/item/I in contents)
		I.in_storage = TRUE

	if(!allow_quick_empty)
		verbs -= /obj/item/storage/verb/quick_empty

	if(!allow_quick_gather)
		verbs -= /obj/item/storage/verb/toggle_gathering_mode

	if (defer_shrinkwrap)	// Caller wants to defer shrinkwrapping until after the current callstack; probably putting something in.
		INVOKE_ASYNC(src, PROC_REF(shrinkwrap))
	else
		shrinkwrap()

// Adjusts this storage object's max capacity to exactly the storage required by its contents. Will not decrease max storage capacity, only increase it.
/obj/item/storage/proc/shrinkwrap()
	var/total_storage_space = 0
	for(var/obj/item/I in contents)
		total_storage_space += I.get_storage_cost()
	max_storage_space = max(total_storage_space,max_storage_space) //prevents spawned containers from being too small for their contents

/obj/item/storage/emp_act(severity)
	. = ..()

	if(!istype(src.loc, /mob/living))
		for(var/obj/O in contents)
			O.emp_act(severity)

/obj/item/storage/attack_self(mob/user as mob)
	//Clicking on itself will empty it, if it has the verb to do that.
	if(user.get_active_hand() == src)
		if(src.verbs.Find(/obj/item/storage/verb/quick_empty))
			src.quick_empty()
			return 1

/obj/item/storage/CtrlClick(mob/user)
	if(user.get_active_hand() == src)
		if(src.verbs.Find(/obj/item/storage/verb/quick_empty))
			src.quick_empty()
			return
	..()

/obj/item/storage/proc/make_exact_fit()
	storage_slots = contents.len

	can_hold = list()
	max_w_class = 0
	max_storage_space = 0
	for(var/obj/item/I in src)
		can_hold[I.type]++
		max_w_class = max(I.w_class, max_w_class)
		max_storage_space += I.get_storage_cost()

//Useful for spilling the contents of containers all over the floor
/obj/item/storage/proc/spill(var/dist = 2, var/turf/T = null)
	if (!T || !istype(T, /turf))//If its not on the floor this might cause issues
		T = get_turf(src)

	for (var/obj/O in contents)
		remove_from_storage(O, T)
		O.tumble(2)

// putting a sticker on something puts it in its contents, storage items use their contents to store their items
/obj/item/storage/can_attach_sticker(var/mob/user, var/obj/item/sticker/S)
	return FALSE

/obj/item/storage/proc/animate_parent()
	var/matrix/M = src.transform
	animate(src, time = 1.5, loop = 0, transform = src.transform.Scale(1.07, 0.9))
	animate(time = 2, transform = M)

//Returns the storage depth of an atom. This is the number of storage items the atom is contained in before reaching toplevel (the area).
//Returns -1 if the atom was not found on container.
/atom/proc/storage_depth(atom/container)
	var/depth = 0
	var/atom/cur_atom = src

	if(istype(cur_atom.loc, /obj/item/storage))
		var/obj/item/storage/S = cur_atom.loc
		if(!S.care_about_storage_depth)
			return 1

	while (cur_atom && !(cur_atom in container.contents))
		if (isarea(cur_atom))
			return -1
		if (istype(cur_atom.loc, /obj/item/storage))
			depth++
		cur_atom = cur_atom.loc

	if (!cur_atom)
		return -1	//inside something with a null loc.

	return depth

//Like storage depth, but returns the depth to the nearest turf
//Returns -1 if no top level turf (a loc was null somewhere, or a non-turf atom's loc was an area somehow).
/atom/proc/storage_depth_turf()
	var/depth = 0
	var/atom/cur_atom = src

	if(istype(cur_atom.loc, /obj/item/storage))
		var/obj/item/storage/S = cur_atom.loc
		if(!S.care_about_storage_depth)
			return 1

	while (cur_atom && !isturf(cur_atom))
		if (isarea(cur_atom))
			return -1
		if (istype(cur_atom.loc, /obj/item/storage))
			depth++
		cur_atom = cur_atom.loc

	if (!cur_atom)
		return -1	//inside something with a null loc.

	return depth

/obj/item/proc/get_storage_cost()
	//If you want to prevent stuff above a certain w_class from being stored, use max_w_class
	return BASE_STORAGE_COST(w_class)

#undef STORAGE_SPACE_CAP
