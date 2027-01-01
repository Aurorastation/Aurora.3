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

	/// Server-owned zero-based grid positions by storage group, retained across opens.
	var/list/storage_ui_positions
	/// Zero-based gaps in the prefilled layout. These never count as free cells.
	var/list/storage_ui_padding
	/// Only a newly inserted item may claim a vacant cell during its normal click.
	var/list/storage_ui_requests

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

/obj/item/storage/blocks_contained_overlay_light(atom/movable/contained_light_source)
	return TRUE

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
	var/obj/item/storage/internal/pocket = src
	return storage_window_data(user, istype(pocket) ? pocket.master_item : src)

/// Supply earlier windows in opening order so a new inventory can avoid them.
/obj/item/proc/storage_window_data(mob/user, obj/item/display)
	var/list/windows = list()
	for(var/datum/tgui/ui as anything in user.tgui_open_uis)
		if(ui.src_object == src)
			break
		if(ui.interface == "ItemStorage" && !ui.closing && ui.window)
			windows += ui.window.id
	return list(
		"faction" = user.mind?.selected_faction?.title_suffix,
		"storageWindows" = windows,
		"dockRight" = user.client?.toolbar_right,
		"containerSprite" = hud_sprite(display, user)
	)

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

/// Merging into an existing stack consumes no extra cells in ordinary storage.
/obj/item/storage/proc/storage_stack_amount(obj/item/stack/source, obj/item/stack/target)
	if(!istype(source) || !istype(target) || target.loc != src || source == target)
		return 0
	if(source.uses_charge || target.uses_charge || !source.can_transfer_to(target))
		return 0
	if(storage_ui_usage_unit() == "sheet")
		return 0
	return max(0, min(source.get_amount(), target.get_max_amount() - target.get_amount()))

/obj/item/storage/proc/storage_ui_item_detail(obj/item/item)
	var/obj/item/stack/stack = item
	if(istype(stack) && stack.amount > 1)
		return "[stack.amount]"

/obj/item/storage/proc/storage_ui_capacity(used)
	if(isnull(storage_slots))
		return list("used" = used, "limit" = max_storage_space)
	return list("used" = length(contents), "limit" = storage_slots)

/obj/item/storage/proc/storage_ui_item_usage(obj/item/item)
	return isnull(storage_slots) ? item.get_storage_cost() : 1

/obj/item/storage/proc/storage_ui_usage_unit()
	return isnull(storage_slots) ? "space" : "slot"

/obj/item/storage/proc/item_exceeds_size_limit(obj/item/item)
	return !isnull(max_w_class) && item.w_class > max_w_class

/// Both quick storage and the open inventory use the normal item-on-container click.
/obj/item/storage/proc/store_from_hand(mob/user, obj/item/held)
	var/obj/item/item = storage_candidate(held)
	if(!item || item == src || held != user.get_active_hand())
		return
	if(item != held)
		if(!can_be_inserted(item) || !user.prepare_storage_item(held))
			return
		// Pickup checks may sleep.
		if(QDELETED(src) || ui_status(user) != UI_INTERACTIVE)
			return
	user.ClickOn(src, "left=1")

/obj/item/storage/proc/storage_ui_fits(list/occupied, start, cell_count, columns, stride = 1)
	if(stride == 1 && start % columns + cell_count > columns)
		return FALSE
	for(var/index in start + 1 to min(start + 1 + (cell_count - 1) * stride, length(occupied)) step stride)
		if(occupied[index])
			return FALSE
	return TRUE

/// Prefer horizontal runs, then try vertical runs. Never search beyond the grid.
/obj/item/storage/proc/storage_ui_find_run(list/occupied, cell_count, columns, last)
	for(var/stride in list(1, columns))
		var/end = last - 1 - (cell_count - 1) * stride
		for(var/start in 0 to end)
			if(storage_ui_fits(occupied, start, cell_count, columns, stride))
				return list(start, cell_count, stride > 1)
	return null

/// Reserve unchanged groups first. Resized groups and new items can never move them.
/obj/item/storage/proc/storage_ui_layout(list/groups, list/spans, list/capacity, list/occupied = list())
	var/columns = clamp(CEILING(capacity["limit"], 1), 5, 7)
	var/extent = capacity["limit"] + length(storage_ui_padding)
	for(var/gap in storage_ui_padding)
		occupied.len = max(length(occupied), gap + 1)
		occupied[gap + 1] = TRUE
	var/list/positions = list()
	var/list/cells = list()
	var/list/stable = list()
	var/list/unplaced = list()
	for(var/key in groups)
		var/list/old = storage_ui_positions?[key]
		var/cell_count = clamp(CEILING(spans[key], 1), 1, columns)
		spans[key] = cell_count
		if(old && old[2] >= cell_count && old[1] < extent)
			stable += key
		else
			unplaced += key

	var/first_empty = 0
	for(var/key in (stable + unplaced))
		var/list/group = groups[key]
		var/obj/item/item = group[1]
		var/cell_count = spans[key]
		var/list/old = storage_ui_positions?[key]
		var/start = old?[1]
		var/stride = (length(old) >= 3 && old[3] && cell_count > 1) ? columns : 1
		if(isnull(start) || start >= extent || !storage_ui_fits(occupied, start, cell_count, columns, stride))
			// Pre-filled containers and legacy contents can bypass player insertion.
			var/list/run = storage_ui_find_run(occupied, cell_count, columns, extent)
			if(run)
				start = run[1]
				stride = run[3] ? columns : 1
			else
				// Keep otherwise unrepresentable pre-existing items accessible.
				stride = 1
				while(first_empty < length(occupied) && occupied[first_empty + 1])
					first_empty++
				start = first_empty
				while(!storage_ui_fits(occupied, start, cell_count, columns))
					start++
		positions[key] = list(start, cell_count, stride > 1)
		cells[REF(item)] = stride > 1 ? list("start" = start, "vertical" = TRUE) : start
		var/last = start + 1 + (cell_count - 1) * stride
		occupied.len = max(length(occupied), last)
		for(var/index in start + 1 to last step stride)
			occupied[index] = TRUE
	// Preserve holes needed to wrap prefilled items. A partially emptied box
	// may first be opened with just one matching item missing.
	var/end = length(occupied)
	var/free = capacity["limit"] - capacity["used"]
	if(!storage_ui_padding && free > 1 && length(spans) && end <= extent)
		var/uniform = TRUE
		for(var/key in spans)
			if(spans[key] != free)
				uniform = FALSE
				break
		if(uniform && !storage_ui_find_run(occupied, free, columns, extent))
			var/row_end = CEILING(extent, columns)
			var/list/extra = storage_ui_find_run(occupied, free, columns, row_end)
			if(extra)
				end = extra[1] + (free - 1) * (extra[3] ? columns : 1) + 1
	if(end > extent)
		for(var/index in 1 to length(occupied))
			if(!occupied[index])
				LAZYADD(storage_ui_padding, index - 1)
				occupied[index] = TRUE
				extent++
				if(extent >= end)
					break
	storage_ui_positions = positions
	return cells

/// Resolve both explicit grid clicks and automatic insertions before moving anything.
/obj/item/storage/proc/storage_ui_placement(obj/item/candidate, list/request, transfer_amount)
	if(!candidate || candidate == src || candidate.loc == src)
		return null
	var/start = request?[1]
	if(request && (!isnum(start) || start < 0 || start != round(start)))
		return null

	var/list/groups = storage_ui_groups()
	var/list/spans = list()
	var/used = 0
	for(var/key in groups)
		var/group_usage = 0
		for(var/obj/item/entry as anything in groups[key])
			group_usage += storage_ui_item_usage(entry)
		spans[key] = group_usage
		used += group_usage

	var/list/capacity = storage_ui_capacity(used)
	var/free = capacity["limit"] - capacity["used"]
	var/cost = isnull(transfer_amount) ? storage_ui_item_usage(candidate) : transfer_amount
	var/columns = clamp(CEILING(capacity["limit"], 1), 5, 7)
	if(cost <= 0 || cost > free || start >= capacity["limit"] * columns)
		return null

	var/list/occupied = list()
	var/group_key = storage_ui_group_key(candidate)
	var/cell_count = clamp(CEILING(cost + (spans[group_key] || 0), 1), 1, columns)
	storage_ui_layout(groups, spans, capacity, occupied)
	// Only the first free cells up to the remaining capacity exist in the grid.
	var/last = 0
	while(free >= 1)
		last++
		if(last > length(occupied) || !occupied[last])
			free--
	// A scattered group may extend beyond the final vacant cell.
	for(var/index in (last + 1) to length(occupied))
		occupied[index] = TRUE
	var/list/group_position = storage_ui_positions[group_key]
	if(group_position)
		var/group_stride = group_position[3] ? columns : 1
		for(var/i in 0 to (group_position[2] - 1))
			var/index = group_position[1] + i * group_stride + 1
			occupied[index] = FALSE
			last = max(last, index)

	if(request)
		var/stride = request[2] ? columns : 1
		if(start + (cell_count - 1) * stride < last && storage_ui_fits(occupied, start, cell_count, columns, stride))
			return list(start, cell_count, stride > 1)
		return null
	if(group_position)
		var/stride = group_position[3] ? columns : 1
		if(group_position[1] + (cell_count - 1) * stride < last && storage_ui_fits(occupied, group_position[1], cell_count, columns, stride))
			return list(group_position[1], cell_count, stride > 1)
	return storage_ui_find_run(occupied, cell_count, columns, last)

/// Commit the orientation even for closed bags and deferred pickups.
/obj/item/storage/proc/reserve_storage_cells(obj/item/item, transfer_amount)
	var/list/placement = storage_ui_placement(item, storage_ui_requests?[REF(item)], transfer_amount)
	if(!placement)
		return FALSE
	storage_ui_positions[storage_ui_group_key(item)] = placement
	return TRUE

/obj/item/storage/ui_data(mob/user)
	var/obj/item/held = user.get_active_hand()
	var/obj/item/candidate = storage_candidate(held)
	var/obj/item/storage/internal/pocket = src
	var/obj/item/display = istype(pocket) ? pocket.master_item : src
	var/list/groups = storage_ui_groups()
	var/list/spans = list()
	var/list/items = list()
	var/used = 0
	for(var/group_key in groups)
		var/list/group = groups[group_key]
		var/obj/item/item = group[1]
		var/group_usage = 0
		for(var/obj/item/entry as anything in group)
			group_usage += storage_ui_item_usage(entry)
		spans[group_key] = group_usage
		used += group_usage
		var/obj/item/storage/container = astype(item)
		var/can_insert = FALSE
		if(container && candidate && candidate != container && candidate != src && container.storage_ui_accessible(user))
			if(isnull(container.storage_slots) || length(container.contents) < container.storage_slots)
				can_insert = container.can_be_inserted(candidate, TRUE)
		items += list(list(
			"ref" = REF(item),
			"name" = item.name,
			"sprite" = hud_sprite(item, user),
			"count" = length(group),
			"detail" = storage_ui_item_detail(item),
			"usage" = group_usage,
			"container" = !!container,
			"stackAmount" = storage_stack_amount(held, item),
			"canInsert" = can_insert
		))
	var/too_large = candidate && candidate != src && item_exceeds_size_limit(candidate)
	var/list/held_group = candidate ? groups[storage_ui_group_key(candidate)] : null
	var/list/capacity = storage_ui_capacity(used)
	var/held_usage = candidate ? storage_ui_item_usage(candidate) : 0
	// Don't offer a geometric fit when the container rejects the actual item.
	var/blocked = FALSE
	if(candidate && candidate != src && !too_large && held_usage <= capacity["limit"] - capacity["used"])
		blocked = !can_be_inserted(candidate, TRUE, FALSE)
	var/obj/item/target = length(held_group) ? held_group[1] : candidate
	return list(
		"items" = items,
		"containerCommands" = display?.inventory_commands(user),
		"capacity" = capacity,
		"cells" = storage_ui_layout(groups, spans, capacity),
		"paddingCells" = storage_ui_padding,
		"usageUnit" = storage_ui_usage_unit(),
		"held" = candidate != src ? candidate?.name : null,
		"heldUsage" = held_usage,
		"blocked" = blocked,
		"targetRef" = target ? REF(target) : null,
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
		if("containerCommand")
			var/obj/item/storage/internal/pocket = src
			var/obj/item/display = istype(pocket) ? pocket.master_item : src
			display?.run_inventory_command(usr, params["command"])
		if("store")
			var/obj/item/candidate = storage_candidate(held)
			var/cell = params["cell"]
			var/vertical = !!params["vertical"]
			if(!storage_ui_placement(candidate, list(cell, vertical)))
				return TRUE
			var/key = REF(candidate)
			LAZYSET(storage_ui_requests, key, list(cell, vertical))
			store_from_hand(usr, held)
			if(!QDELETED(src))
				LAZYREMOVE(storage_ui_requests, key)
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
			var/obj/item/storage/container = astype(item)
			if(container && istype(held, /obj/item/grab) && button == "left" && length(modifiers) == 1 && container.storage_ui_accessible(usr))
				container.store_from_hand(usr, held)
			else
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
 * * check_grid - The open grid computes its own red collision previews. Actual insertions always recheck.
 * * stop_messages - Boolean, if `TRUE`, prevents this proc from giving feedback messages
 */
/obj/item/storage/proc/can_be_inserted(obj/item/item_to_check, stop_messages = FALSE, check_grid = TRUE)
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

	if(check_grid && !storage_ui_placement(item_to_check, storage_ui_requests?[REF(item_to_check)]))
		if(!stop_messages)
			to_chat(usr, SPAN_NOTICE("There isn't enough connected space in \the [src]."))
		return FALSE
	return TRUE

// Recheck the footprint even for callers that skip can_be_inserted().
//The stop_warning parameter will stop the insertion message from being displayed. It is intended for cases where you are inserting multiple items at once,
//such as when picking up all the items on a tile with one click.
/obj/item/storage/proc/handle_item_insertion(obj/item/W as obj, prevent_warning = 0, mob/user = usr)
	if(!istype(W) || !reserve_storage_cells(W))
		return FALSE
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

	if (!istype(W) || !reserve_storage_cells(W))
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
