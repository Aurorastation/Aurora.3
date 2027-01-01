/*
 * These absorb the functionality of the plant bag, ore satchel, etc.
 * They use the use_to_pickup, quick_gather, and quick_empty functions
 * that were already defined in weapon/storage, but which had been
 * re-implemented in other classes.
 *
 * Contains:
 * * Trash Bag
 * * Mining Satchel
 * * Plant Bag
 * * Sheet Snatcher
 * * Cash Bag
 * * Book Bag
 * * Slime Bag
 */

//  Generic non-item
/obj/item/storage/bag
	allow_quick_gather = TRUE
	allow_quick_empty = TRUE
	display_contents_with_number = TRUE
	use_to_pickup = TRUE
	storage_slots = 7
	slot_flags = SLOT_BELT
	var/use_deferred = TRUE
	icon = 'icons/obj/storage/bags.dmi'
	contained_sprite = TRUE
	drop_sound = 'sound/items/drop/backpack.ogg'
	pickup_sound = 'sound/items/pickup/backpack.ogg'

// -----------------------------
//          Trash bag
// -----------------------------
/obj/item/storage/bag/trash
	name = "trash bag"
	desc = "It's the heavy-duty black polymer kind. Time to take out the trash!"
	icon_state = "trashbag0"
	item_state = "trashbag"

	w_class = WEIGHT_CLASS_BULKY
	max_w_class = WEIGHT_CLASS_SMALL
	storage_slots = 50
	max_storage_space = DEFAULT_HOLDING_STORAGE
	can_hold = null // any
	cant_hold = list(/obj/item/disk/nuclear)
	drop_sound = 'sound/items/drop/wrapper.ogg'
	pickup_sound = 'sound/items/pickup/wrapper.ogg'

/obj/item/storage/bag/trash/update_icon()
	if(contents.len == 0)
		icon_state = "trashbag0"
	else if(contents.len < 21)
		icon_state = "trashbag1"
	else if(contents.len < 42)
		icon_state = "trashbag2"
	else icon_state = "trashbag3"

/obj/item/storage/bag/trash/attackby(obj/item/attacking_item, mob/user)
	if (istype (attacking_item, /obj/item/lightreplacer))
		var/count = 0
		var/obj/item/lightreplacer/R = attacking_item
		var/bagfull = 0
		if (R.store_broken)
			for(var/obj/item/light/L in R.contents)
				if(!can_be_inserted(L))//This displays its own error message if the bag is full
					bagfull = 1
					break
				count++
				if (use_deferred)
					handle_item_insertion_deferred(L, user)
				else
					handle_item_insertion(L, TRUE)

			if (use_deferred)
				handle_storage_deferred(user)

			if (count)
				to_chat(user, SPAN_NOTICE("You empty [count] broken bulbs into the trashbag."))
			else if (!bagfull)
				to_chat(user, SPAN_NOTICE("There are no broken bulbs to empty out."))
			return 1
	..()

/obj/item/storage/bag/trash/bluespace
	name = "bluespace trash bag"
	desc = "A highly advanced trashbag with a huge storage capacity!"
	icon_state = "trashbagb0"

	max_storage_space = 128

/obj/item/storage/bag/trash/bluespace/update_icon()
	if(contents.len == 0)
		icon_state = "trashbagb0"
	else if(contents.len < 42)
		icon_state = "trashbagb1"
	else if(contents.len < 84)
		icon_state = "trashbagb2"
	else icon_state = "trashbagb3"

// -----------------------------
//        Plastic Bag
// -----------------------------

/obj/item/storage/bag/plasticbag
	name = "plastic bag"
	desc = "It's a very flimsy, very noisy alternative to a bag."
	icon_state = "plasticbag"
	item_state = "plasticbag"
	storage_slots = null
	w_class = WEIGHT_CLASS_BULKY
	storage_slots = DEFAULT_LARGEBOX_STORAGE
	can_hold = null // any
	cant_hold = list(/obj/item/disk/nuclear)
	drop_sound = 'sound/items/drop/wrapper.ogg'
	pickup_sound = 'sound/items/pickup/wrapper.ogg'

// -----------------------------
//          Plant bag
// -----------------------------

/obj/item/storage/bag/plants
	name = "plant bag"
	desc = "For storing your stems, seeds, buds, and any other illicit substances."
	icon_state = "plantbag"
	item_state = "plantbag"
	storage_slots = 50
	max_storage_space = 100
	max_w_class = WEIGHT_CLASS_NORMAL
	w_class = WEIGHT_CLASS_SMALL
	can_hold = list(/obj/item/reagent_containers/food/snacks/grown, /obj/item/seeds, /obj/item/grown, /obj/item/mollusc)

/obj/item/storage/bag/plants/full
	starts_with = list(/obj/random_produce/box = 50)

// -----------------------------
//        Sheet Snatcher
// -----------------------------
// Because it stacks stacks, this doesn't operate normally.
// However, making it a storage/bag allows us to reuse existing code in some places. -Sayu

/obj/item/storage/bag/sheetsnatcher
	name = "sheet snatcher"
	icon_state = "sheetsnatcher"
	desc = "A patented storage system designed for any kind of mineral sheet."

	var/capacity = 300; //the number of sheets it can carry.
	w_class = WEIGHT_CLASS_NORMAL
	storage_slots = 7

	allow_quick_empty = TRUE // this function is superceded
	use_deferred = FALSE

/obj/item/storage/bag/sheetsnatcher/can_be_inserted(obj/item/W as obj, stop_messages = 0, check_grid = TRUE)
	if(!istype(W,/obj/item/stack/material))
		return 0
	var/obj/item/stack/material/incoming = W
	var/current = 0
	var/can_merge = FALSE
	for(var/obj/item/stack/material/S in contents)
		current += S.amount
		if(S.material == incoming.material)
			can_merge = TRUE
	if(current >= capacity || (!can_merge && current + incoming.amount > capacity))
		if(!stop_messages)
			to_chat(usr, SPAN_WARNING("The snatcher is full."))
		return 0
	return !check_grid || !!storage_ui_placement(W, storage_ui_requests?[REF(W)], min(capacity - current, storage_ui_item_usage(W)))

/obj/item/storage/bag/sheetsnatcher/item_exceeds_size_limit(obj/item/item)
	// Sheet snatchers limit the total number of sheets, independent of stack size.
	return FALSE

// This is pretty much a copy of it, but sends it to handle_item_insertion instead.
/obj/item/storage/bag/sheetsnatcher/handle_item_insertion_deferred(obj/item/W, mob/user)
	if (!istype(W))
		return FALSE

	if (user)
		user.prepare_for_slotmove(W)

	if (user)
		W.dropped(user)

	handle_item_insertion(W)


// Modified handle_item_insertion.  Would prefer not to, but...
/obj/item/storage/bag/sheetsnatcher/handle_item_insertion(obj/item/W as obj, prevent_warning = 0)
	var/obj/item/stack/material/S = W
	if(!istype(S)) return 0

	var/obj/item/stack/material/matching
	var/current = 0
	for(var/obj/item/stack/material/sheet in contents)
		current += sheet.amount
		if(sheet.material == S.material)
			matching = sheet

	// Partial transfers require an existing stack to receive the sheets.
	var/amount = min(capacity - current, S.amount)
	if((amount < S.amount && !matching) || !reserve_storage_cells(S, amount))
		return FALSE

	if(matching)
		matching.amount += amount
		S.amount -= amount
		matching.update_icon()

	if(!matching || !S.amount)
		usr.remove_from_mob(S)
		usr.update_icon()	//update our overlays
		if(usr.client && !is_open_for(usr))
			usr.client.screen -= S
		S.dropped(usr)
		if(!S.amount)
			qdel(S)
		else
			S.forceMove(src)

	update_storage_ui()
	update_icon()
	return TRUE


/obj/item/storage/bag/sheetsnatcher/storage_ui_capacity(used)
	return list("used" = used, "limit" = capacity)

/obj/item/storage/bag/sheetsnatcher/storage_ui_item_usage(obj/item/item)
	var/obj/item/stack/material/sheet = item
	return istype(sheet) ? sheet.amount : 0

/obj/item/storage/bag/sheetsnatcher/storage_ui_usage_unit()
	return "sheet"

// Modified quick_empty verb drops appropriate sized stacks
/obj/item/storage/bag/sheetsnatcher/quick_empty()
	var/location = get_turf(src)
	for(var/obj/item/stack/material/S in contents)
		while(S.amount)
			var/stacksize = min(S.amount,S.max_amount)
			new S.stacktype(location, stacksize)
			S.amount -= stacksize
		if(!S.amount)
			qdel(S) // todo: there's probably something missing here
	update_storage_ui()
	update_icon()

// Instead of removing
/obj/item/storage/bag/sheetsnatcher/remove_from_storage(obj/item/W as obj, atom/new_location)
	var/obj/item/stack/material/S = W
	if(!istype(S)) return 0

	//I would prefer to drop a new stack, but the item/attack_hand code
	// that calls this can't receive a different object than you clicked on.
	//Therefore, make a new stack internally that has the remainder.
	// -Sayu

	if(S.amount > S.max_amount)
		var/obj/item/stack/material/temp = new S.stacktype(src)
		temp.amount = S.amount - S.max_amount
		S.amount = S.max_amount
		S.update_icon()
		temp.update_icon()

	return ..(S,new_location)

// -----------------------------
//    Sheet Snatcher (Cyborg)
// -----------------------------

/obj/item/storage/bag/sheetsnatcher/borg
	name = "sheet snatcher 9000"
	desc = ""
	capacity = 500//Borgs get more because >specialization

// -----------------------------
//           Cash Bag
// -----------------------------

/obj/item/storage/bag/money
	name = "money bag"
	desc = "A bag for carrying lots of money. It's got a big dollar sign printed on the front."
	icon_state = "moneybag"
	item_state = "moneybag"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	max_storage_space = 100
	w_class = WEIGHT_CLASS_BULKY
	can_hold = list(/obj/item/coin,/obj/item/currency)

/obj/item/storage/bag/money/Initialize(mapload)
	. = ..()
	if(prob(20))
		icon_state = "moneybagalt"

/obj/item/storage/bag/money/vault/New()
	..()
	new /obj/item/coin/silver(src)
	new /obj/item/coin/silver(src)
	new /obj/item/coin/silver(src)
	new /obj/item/coin/silver(src)
	new /obj/item/coin/gold(src)
	new /obj/item/coin/gold(src)

// -----------------------------
//           Book bag
// -----------------------------


/obj/item/storage/bag/books
	name = "book bag"
	desc = "A bag for books."
	icon_state = "bookbag"
	max_storage_space = 200
	max_w_class = WEIGHT_CLASS_NORMAL
	w_class = WEIGHT_CLASS_NORMAL
	can_hold = list(/obj/item/book)

	// -----------------------------
	//           Chemistry Bag
	// -----------------------------
/obj/item/storage/bag/chemistry
	name = "chemistry bag"
	icon_state = "chembag"
	item_state = "chembag"
	desc = "A bag for storing pills and bottles of medicine."
	storage_slots = 100
	max_storage_space = 200
	w_class = WEIGHT_CLASS_BULKY
	slowdown = 0.5
	can_hold = list(
		/obj/item/reagent_containers/pill,
		/obj/item/reagent_containers/glass/beaker,
		/obj/item/reagent_containers/glass/bottle,
		/obj/item/reagent_containers/personal_inhaler_cartridge)
