/**
 *  Datum used to hold information about a product in a vending machine
 */
/datum/data/vending_product
	/// Display name for the product
	var/product_name = "generic"
	/// Typepath of the product that is created when this record "sells"
	var/product_path = null
	/// Amount held in the vending machine
	var/amount = 0
	/// How many we can store at maximum
	var/max_amount = 0
	/// Price to buy one
	var/price = 0
	/// Whether crew with an ID with an age below AGE_MINOR (20 by default) can buy this item
	/// Imported from TG during rework and not implemented, but if we decided on this how FUNNY would that be.
	// var/age_restricted = FALSE
	/// Display color for vending machine listing
	var/display_color = null
	/// `CAT_HIDDEN` for contraband, `CAT_COIN` for premium
	var/category = CAT_NORMAL
	var/icon/product_icon
	var/icon/icon_state
	name = "generic"

/datum/data/vending_product/New(var/path, var/name = null, var/amount = 1, var/price = 0, var/color = null, var/category = CAT_NORMAL)
	. = ..()

	product_path = path
	var/atom/A = new path(null)

	if(!name)
		product_name = initial(A.name)
	else
		product_name = name

	src.amount = amount
	src.price = price
	src.display_color = color
	src.category = category
	if(istype(A, /obj/item/seeds))
		// thanks seeds for being overlays defined at runtime
		var/obj/item/seeds/S = A
		product_icon = S.update_appearance(TRUE)
	else
		product_icon = new /icon(A.icon, A.icon_state)

	icon_state = product_icon
	QDEL_NULL(A)

/**
 * Vending machine.
 *
 * Captalism in the year 2467: everything in a vending machine. Even love.
 */
ABSTRACT_TYPE(/obj/structure/machinery/vending)
	name = "\improper Vendomat"
	desc = "A generic vending machine."
	icon = 'icons/obj/vending.dmi'
	icon_state = "generic"
	layer = STRUCTURE_LAYER
	anchored = 1
	density = 1
	clicksound = SFX_BUTTON
	manufacturer = "idris"
	maxhealth = OBJECT_HEALTH_HIGH
	supports_painting = TRUE

	// Every vending machine has one of these.
	/// `icon_state` when off. Defined on init.
	var/icon_off
	/// `icon_state` when vending. Defined on init.
	var/icon_vend
	/// 'icon_state' when broken. Defined on init.
	var/icon_broken

	/// 'icon_state' when on, if overlay exists.
	var/icon_screen
	/// `icon_state` when denying.
	var/icon_deny


	// Power
	idle_power_usage = 10
	/// Actuators and stuff. How much power is used when vending an item
	var/vend_power_usage = 150

	// Vending-related
	/// No sales pitches if off!
	var/active = TRUE
	/// Are we ready to vend?? Is it time??
	var/vend_ready = TRUE
	/// How long does it take to vend?
	var/vend_delay = 10
	/// Whether adjacent customers receive products directly in their hands.
	var/vend_to_hands = TRUE
	/// Set by the holodeck when this vendor is projected; its power is supplied by the console.
	var/holographic = FALSE
	var/vending = FALSE

	/// Bitmask of categories we're currently showing. Defines in `machinery.dm`
	var/categories = CAT_NORMAL
	/// What we're requesting payment for right now
	var/datum/data/vending_product/currently_vending = null
	/// Status screen messages like "insufficient funds", displayed in UI
	var/status_message = ""
	/// Set to 1 if status_message is an error
	var/status_error = 0

	/**
	 *	Variables used to initialize the product list These are used for initialization only, and so are
	 *	optional if product_records is specified.
	 *
	 *	For each, use the following pattern:
	 *	`list(/type/path = amount,/type/path2 = amount2)`
	 *	No specified amount = uses `default_item_amount`
	 *	Prices for each item, `list(/type/path = price)`, items not in the list don't have a price.
	**/
	var/list/products	= list()
	var/list/contraband	= list()
	var/list/premium 	= list()
	var/list/prices     = list()

	/// List of vending_product items available.
	var/list/product_records = list()

	// Variables used to initialize advertising
	/// String of slogans spoken out loud, separated by semicolons
	var/product_slogans = ""
	/// Set on init. Populated by `product_slogans`
	var/list/slogan_list = list()
	/// String of small ad messages in the vending screen
	var/product_ads = ""
	/// Set on init. Populated by `product_ads`
	var/list/ads_list = list()
	/// Currently displayed avertisement
	var/display_ad = ""
	/// When did we last update the displayed ad?
	var/last_ad = 0
	/// How long until we refresh our ad?
	var/ad_delay = 10 SECONDS
	/// String of messages spoken when item is vended, seperated by semicolons
	var/vend_reply = ""
	/// Set on init. Populated by `vend_reply`
	var/list/reply_list = list()

	// Stuff relating vocalizations
	/// Stop spouting those godawful pitches!
	var/shut_up = TRUE
	/// When did we last reply?
	var/last_reply = 0
	/// When did we last pitch?
	var/last_slogan = 0
	/// How long until we can pitch again?
	var/slogan_delay = 20 MINUTES

	// Things that can go wrong
	/// Ignores if somebody doesn't have card access to that machine.
	emagged = FALSE
	/// Shock customers like an airlock.
	var/seconds_electrified = 0
	/// Fire items at customers! We're broken!
	var/shoot_inventory = FALSE
	var/shoot_inventory_chance = 1
	/// Whether this machine is currently affected by a brand intelligence event.
	var/brand_intelligence_infected = FALSE
	/// The particular malfunction assigned by the brand intelligence event.
	var/brand_intelligence_malfunction = VENDING_MALFUNCTION_NONE
	/// Products temporarily omitted from the catalogue by a false-scarcity malfunction.
	var/tmp/list/brand_intelligence_hidden_products
	/// Remaining automatic dispenses for bounded giveaway and launcher malfunctions.
	var/tmp/brand_intelligence_uses = 0
	/// When the next identifying brand intelligence message will be spoken.
	var/tmp/next_brand_intelligence_slogan = 0
	/// Voice switch state from before infection, restored when the infection is removed.
	var/tmp/brand_intelligence_original_shut_up = TRUE

	/// If `TRUE`, this vendor checks IDs.
	var/scan_id = TRUE
	var/obj/item/coin/coin
	var/datum/wires/vending/wires = null

	/// If you can wrench the machine out of place
	var/can_move = TRUE
	/// ID of the refill cartridge that has to be used
	var/vend_id = "generic"
	/// If items can be restocked into the vending machine
	var/restock_items = FALSE
	/// Items that can not be restocked if `restock_items` is enabled
	var/list/restock_blocked_items = list()
	/// If the number of items should be randomized
	var/random_itemcount = TRUE
	var/sel_key = 0

	/// -1 means cooling, 1 means heating, 0 means doing nothing.
	var/temperature_setting = 0

	/// Best temp for soda. Called when `temperature_setting` = -1
	var/cooling_temperature = T0C + 5
	/// Best temp for coffee. Called when `temperature_setting` = 1
	var/heating_temperature = T0C + 57

	/// Sound made when an item is vended
	var/vending_sound = 'sound/machines/vending/vending_drop.ogg'

	/// This is for scaling the ui buttons - i've settled on 80x80 for machines with prices, and 60x60 for those without and with large inventories (boozeomat)
	var/ui_size = 80
	var/datum/asset/spritesheet/vending/v_asset

	// Null/set to 0 for vending machines that shouldn't glow for some reason (Horizon recovery ward)
	/// Lighting mask for vending machine
	var/light_mask
	light_range = 2
	light_power = 0.9

	/// If TRUE, skips the build_products() and build_inventory() processes in the Initialize(). Useful when you need these called later than Initialize().
	var/build_inventory_later = FALSE
	/// Whether a mapped instance of this vendor should persist its normal stock between rounds.
	var/persistent_stock = FALSE
	/// Original map location used to associate this machine with its persistent stock. Runtime-created vendors leave this null.
	var/tmp/persistent_stock_id
	/// Saved normal stock supplied by the persistence type before atom initialization.
	var/tmp/list/persistent_stock_content

	/// This will be used as the default amount for items in the vending machine, if not explicitly provided in `products`.
	var/default_item_amount = null


/obj/structure/machinery/vending/get_persistence_hint()
	if(persistent_stock_id)
		return persistence_hint("This vending machine's regular stock carries over between rounds aboard the SCCV Horizon. Premium and contraband stock are excluded. Use a refill canister to restock it.", 7, refreshes_each_round = TRUE)
	return ..()

/obj/structure/machinery/vending/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "A vending machine infected with a brand intelligence virus can be fixed by using a debugger on it."
	. += "All vending machines can be hacked to obtain some contraband items from them, and some can be fed with coins to gain access to premium items."

/obj/structure/machinery/vending/Initialize(mapload)
	. = ..()

#ifdef UNIT_TEST
	if(mapload)
		dbg_assert(!length(difflist(products, initial(products))), "Vending machine [src] at ([x],[y],[z] on [loc]) has mapped-in products.")
		dbg_assert(!length(difflist(contraband, initial(contraband))), "Vending machine [src] at ([x],[y],[z] on [loc]) has mapped-in contraband.")
		dbg_assert(!length(difflist(premium, initial(premium))), "Vending machine [src] at ([x],[y],[z] on [loc]) has mapped-in premium items.")

	for(var/list/item_list in list(products, contraband, premium))
		for(var/p in item_list)
			dbg_assert(ispath(p, /obj), "Vending product [p] in vending machine [src] ([type]) is not a subtype of /obj.")
#endif

	wires = new(src)

	if(src.product_slogans)
		src.slogan_list += text2list(src.product_slogans, ";")

		// So not all machines speak at the exact same time.
		// The first time this machine says something will be at slogantime + this random value,
		// so if slogantime is 10 minutes, it will say it at somewhere between 10 and 20 minutes after the machine is crated.
		src.last_slogan = world.time + rand(0, slogan_delay)

	if(src.product_ads)
		src.ads_list += text2list(src.product_ads, ";")
		src.last_ad = world.time + rand(0, ad_delay)

	if(src.vend_reply)
		src.reply_list += text2list(src.vend_reply, ";")

	icon_vend = "[initial(icon_state)]-vend"
	icon_broken = "[initial(icon_state)]-broken"
	icon_off = "[initial(icon_state)]-off"

	reset_light()
	if(!build_inventory_later)
		build_products()
		build_inventory()
	power_change()

	// Associate mapped station vendors with their persistent stock.
	var/turf/T = get_turf(src)
	if(mapload && T && is_station_level(T.z) && persistent_stock)
		persistent_stock_id = "[type]-[T.x]-[T.y]-[T.z]"

	return INITIALIZE_HINT_LATELOAD

/obj/structure/machinery/vending/LateInitialize()
	. = ..()
	v_asset = get_asset_datum(/datum/asset/spritesheet/vending)
	apply_persistent_stock()

/** Applies stock supplied before initialization now that the product records have been built. */
/obj/structure/machinery/vending/proc/apply_persistent_stock()
	if(!persistent_stock_id || !islist(persistent_stock_content))
		persistent_stock_content = null
		return

	for(var/datum/data/vending_product/product in product_records)
		if(product.category != CAT_NORMAL)
			continue
		var/stock_key = "[product.product_path]|[product.category]"
		var/saved_amount = persistent_stock_content[stock_key]
		if(isnum(saved_amount))
			product.amount = clamp(saved_amount, 0, product.max_amount)
	persistent_stock_content = null

/datum/persistent_vending_stock
	/// The initially mapped vendor. Its current location is deliberately irrelevant.
	var/obj/structure/machinery/vending/vendor

/** Returns current stock, or null when the vendor no longer exists so its prior generic is left untouched. */
/datum/persistent_vending_stock/proc/get_final_stock()
	if(QDELETED(vendor))
		return

	var/list/vendor_stock = list()
	for(var/datum/data/vending_product/product in vendor.product_records)
		// Premium items and contraband are not part of normal persistent stock.
		if(product.category != CAT_NORMAL)
			continue
		var/stock_key = "[product.product_path]|[product.category]"
		vendor_stock[stock_key] = product.amount
	return vendor_stock

/singleton/persistent_type/generic/horizon_vending_stock
	/// Persistent vending machines present on the Horizon, keyed by their generic attribute.
	var/list/vending_stock_register = list()
	/// Whether initialization completed successfully. Prevents a failed load from overwriting saved stock.
	var/stock_initialized = FALSE

/** Loads saved stock and supplies it to mapped vendors for application during late initialization. */
/singleton/persistent_type/generic/horizon_vending_stock/initialization_hook()
	vending_stock_register = list()
	stock_initialized = FALSE
	if(!SSpersistence.map_supports_persistence)
		return

	for(var/obj/structure/machinery/vending/vendor in world)
		CHECK_TICK
		var/turf/vendor_turf = get_turf(vendor)
		if(!vendor_turf || !is_station_level(vendor_turf.z) || !vendor.persistent_stock)
			continue

		var/persistent_stock_id = "[vendor.type]-[vendor_turf.x]-[vendor_turf.y]-[vendor_turf.z]"
		vendor.persistent_stock_id = persistent_stock_id
		var/datum/persistent_vending_stock/stock_record = new
		stock_record.vendor = vendor
		if(vending_stock_register[persistent_stock_id])
			log_subsystem_persistence_error("Duplicate persistent vending attribute '[persistent_stock_id]' at [vendor_turf].")
			continue
		vending_stock_register[persistent_stock_id] = stock_record

	var/list/saved_attributes = SSpersistence.genericGetAllAttributesForType(/singleton/persistent_type/generic/horizon_vending_stock)
	for(var/persistent_stock_id in saved_attributes)
		CHECK_TICK
		if(!length(persistent_stock_id))
			continue
		var/datum/persistent_vending_stock/stock_record = vending_stock_register[persistent_stock_id]
		if(!stock_record)
			continue
		var/datum/persistent_generic/saved_generic = SSpersistence.genericLoad(/singleton/persistent_type/generic/horizon_vending_stock, persistent_stock_id, skip_caching = TRUE)
		var/list/vendor_stock = saved_generic?.content
		if(!islist(vendor_stock))
			continue
		stock_record.vendor.persistent_stock_content = vendor_stock
	stock_initialized = TRUE

/** Saves stock for the initially mapped vendors without considering their current locations. */
/singleton/persistent_type/generic/horizon_vending_stock/finalization_hook()
	if(!stock_initialized)
		return

	for(var/persistent_stock_id in vending_stock_register)
		CHECK_TICK
		var/datum/persistent_vending_stock/stock_record = vending_stock_register[persistent_stock_id]
		var/list/vendor_stock = stock_record.get_final_stock()
		if(islist(vendor_stock))
			SSpersistence.genericSave(/singleton/persistent_type/generic/horizon_vending_stock, vendor_stock, persistent_stock_id, expires_in_days = 7)

/obj/structure/machinery/vending/mouse_drop_receive(atom/dropping, mob/user, params)
	//Adds the component only once. We do it here & not in Initialize() because there are tons of walls & we don't want to add to their init times
	LoadComponent(/datum/component/leanable, dropping)

/obj/structure/machinery/vending/proc/reset_light()
	set_light(initial(light_range), initial(light_power), initial(light_color))

/obj/structure/machinery/vending/update_icon()
	ClearOverlays()
	if(stat & BROKEN || stat & NOPOWER)
		return
	if(src.light_mask)
		var/image/E = emissive_appearance(icon, light_mask)
		AddOverlays(E)
	if(src.icon_screen)
		var/image/I = overlay_image(icon, icon_screen, null, RESET_COLOR) // Paint only tints the casing, not the screen.
		AddOverlays(I)

/**
 *  Build src.products
 *
 *  To be overriden if building the products list is dynamic at runtime or needs any complex logic
 */
/obj/structure/machinery/vending/proc/build_products()
	SHOULD_NOT_SLEEP(TRUE)
	return

/**
 *  Build src.product_records from the products lists
 *
 *  src.products, src.contraband, src.premium, and src.prices allow specifying
 *  products that the vending machine is to carry without manually populating
 *  src.product_records.
 */
/obj/structure/machinery/vending/proc/build_inventory(list/productlist, list/recordlist, list/categories, start_empty = FALSE, premium = FALSE)
	var/list/all_products = list(
		list(src.products, CAT_NORMAL),
		list(src.contraband, CAT_HIDDEN),
		list(src.premium, CAT_COIN))

	var/fallback_amount = !isnull(default_item_amount) ? default_item_amount : 1

	for(var/current_list in all_products)
		var/category = current_list[2]

		for(var/entry in current_list[1])
			var/datum/data/vending_product/product = new/datum/data/vending_product(entry)

			product.price = (entry in src.prices) ? src.prices[entry] : 0

			var/entry_amount = current_list[1][entry]
			product.max_amount = !isnull(entry_amount) ? entry_amount : fallback_amount

			if (random_itemcount == 1 && category == CAT_NORMAL) // Only the normal category is randomized.
				product.amount = rand(1, product.max_amount)
			else
				product.amount = product.max_amount

			product.category = category

			src.product_records.Add(product)

/obj/structure/machinery/vending/Destroy()
	qdel(wires)
	wires = null
	qdel(coin)
	coin = null
	return ..()

/obj/structure/machinery/vending/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
			return
		if(2.0)
			if(prob(50))
				qdel(src)
				return
		if(3.0)
			if(prob(25))
				src.malfunction()
				return
	return

/obj/structure/machinery/vending/on_death(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	var/turf/current_turf = get_turf(src)
	if(current_turf)
		var/list/stocked_products = list()
		for(var/datum/data/vending_product/product in product_records)
			if(product.amount > 0)
				stocked_products += product

		var/items_to_drop = rand(1, 5)
		while(items_to_drop-- > 0 && length(stocked_products))
			var/datum/data/vending_product/product = pick(stocked_products)
			create_product(product.product_path, current_turf)
			product.amount--
			if(product.amount < 1)
				stocked_products -= product

	. = ..()

/obj/structure/machinery/vending/emag_act(var/remaining_charges, var/mob/user)
	if (!emagged)
		src.emagged = 1
		to_chat(user, "You short out the product lock on \the [src]")
		return 1

/obj/structure/machinery/vending/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/paint_sprayer))
		var/obj/item/paint_sprayer/sprayer = attacking_item
		sprayer.paint_colourable(src, user)
		return TRUE

	if(istype(attacking_item, /obj/item/debugger))
		if(brand_intelligence_infected)
			to_chat(user, SPAN_WARNING("\The [attacking_item] reads, \"Brand intelligence infection detected. Rectifying.\"."))
			if(attacking_item.use_tool(src, user, 100, volume = 50))
				clear_brand_intelligence()
				to_chat(user, SPAN_NOTICE("\The [attacking_item] reads, \"Infection removed. Normal sales protocols restored.\"."))
				if(shoot_inventory)
					to_chat(user, SPAN_WARNING("\The [attacking_item] reads, \"An unrelated launcher fault remains.\"."))
			return TRUE
		if(!shut_up)
			to_chat(user, SPAN_WARNING("\The [attacking_item] reads, \"Software error detected. Rectifying.\"."))
			if(attacking_item.use_tool(src, user, 100, volume = 50))
				to_chat(user, SPAN_NOTICE("\The [attacking_item] reads, \"Solution found. Fix applied.\"."))
				shut_up = TRUE
		if(shoot_inventory)
			if(wires.is_cut(WIRE_THROW))
				to_chat(user, SPAN_WARNING("\The [attacking_item] reads, \"Hardware error detected. Manual repair required.\"."))
				return TRUE
			to_chat(user, SPAN_WARNING("\The [attacking_item] reads, \"Software error detected. Rectifying.\"."))
			if(attacking_item.use_tool(src, user, 100, volume = 50))
				to_chat(user, SPAN_NOTICE("\The [attacking_item] reads, \"Solution found. Fix applied. Have a NanoTrasen day!\"."))
				shoot_inventory = FALSE
		else
			to_chat(user, SPAN_NOTICE("\The [attacking_item] reads, \"All systems nominal.\"."))
		return TRUE

	var/obj/item/card/id/I = attacking_item.GetID()
	var/datum/money_account/vendor_account = SSeconomy.get_department_account("Vendor")

	if (currently_vending && vendor_account && !vendor_account.suspended)
		var/paid = 0
		var/handled = 0

		if (currently_vending.amount < 1)
			visible_message(SPAN_WARNING("\The [src] buzzes and flashes a message on its LCD: <b>\"Out of stock.\"</b>"), visible_message_flags = LOCAL_MESSAGE)
			src.status_error = 1
			playsound(src.loc, 'sound/machines/buzz-two.ogg', 35, 1)
			currently_vending = null
			return TRUE

		if (I) //for IDs and PDAs and wallets with IDs
			paid = pay_with_card(I,attacking_item)
			handled = 1
		else if (istype(attacking_item, /obj/item/spacecash/ewallet))
			var/obj/item/spacecash/ewallet/C = attacking_item
			paid = pay_with_ewallet(C, user)
			handled = 1
		else if (istype(attacking_item, /obj/item/currency))
			var/obj/item/currency/cash = attacking_item
			if(accepts_currency(cash))
				paid = pay_with_cash(cash, user)
			else
				to_chat(user, SPAN_WARNING("[icon2html(src, user)] This machine does not accept [cash.name]."))
			handled = 1

		if(paid)
			SStgui.update_uis(src)
			src.vend(currently_vending, usr)
		else if(handled)
			SStgui.update_uis(src)
		return TRUE // don't smack that machine with your 2 credits

	if (I || istype(attacking_item, /obj/item/currency))
		return attack_hand(user)
	else if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		src.panel_open = !src.panel_open
		to_chat(user, "You [src.panel_open ? "open" : "close"] the maintenance panel.")
		attacking_item.play_tool_sound(get_turf(src), 50)
		ClearOverlays()
		if(src.panel_open)
			AddOverlays("[initial(icon_state)]-panel")
		if(!src.panel_open)
			reset_light()
			update_icon()
		return TRUE
	else if(attacking_item.tool_behaviour == TOOL_MULTITOOL||attacking_item.tool_behaviour == TOOL_WIRECUTTER)
		if(src.panel_open)
			return attack_hand(user)
		return TRUE
	else if(istype(attacking_item, /obj/item/coin) && premium.len > 0)
		user.drop_from_inventory(attacking_item,src)
		coin = attacking_item
		categories |= CAT_COIN
		if(coin.string_attached)
			to_chat(user, SPAN_NOTICE("You insert \the [attacking_item] into \the [src], but with the attached string hanging outside the vendor ready to be pulled out!"))
		else
			to_chat(user, SPAN_NOTICE("You insert \the [attacking_item] into \the [src]."))
		SStgui.update_uis(src)
		return TRUE
	else if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(!can_move)
			return TRUE
		user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
		attacking_item.play_tool_sound(get_turf(src), 50)
		user.visible_message("<b>[user]</b> begins [anchored? "un" : ""]securing \the [src] [anchored? "from" : "to"] the floor.", SPAN_NOTICE("You start [anchored? "un" : ""]securing \the [src] [anchored? "from" : "to"] the floor."))
		if(attacking_item.use_tool(src, user, 20, volume = 50))
			if(!src) return
			to_chat(user, SPAN_NOTICE("You [anchored? "un" : ""]secured \the [src]!"))
			anchored = !anchored
			power_change()
		return TRUE

	else if(istype(attacking_item,/obj/item/vending_refill))
		if(panel_open)
			var/obj/item/vending_refill/VR = attacking_item
			if(VR.charges)
				if(VR.vend_id == vend_id)
					if(!VR.restock_inventory(src))
						to_chat(user, SPAN_WARNING("Refill canisters cannot restock holographic vending machines."))
						playsound(src.loc, 'sound/machines/buzz-two.ogg', 25, 1)
						return TRUE
					user.visible_message(SPAN_NOTICE("<b>[usr]</b> has restocked \the [src] with \the [VR]!"),
						SPAN_NOTICE("You restock \the [src] with \the [VR]!"))
					playsound(src.loc, 'sound/machines/hydraulic_long.ogg', 10, 1)

					if(!VR.charges)
						to_chat(user, SPAN_WARNING("\The [VR] is depleted!"))
				else
					to_chat(user, SPAN_WARNING("\The [VR] is not stocked for this type of vendor!"))
					playsound(src.loc, 'sound/machines/buzz-two.ogg', 25, 1)
			else
				to_chat(user, SPAN_WARNING("\The [VR] is depleted!"))
				playsound(src.loc, 'sound/machines/buzz-two.ogg', 25, 1)
		else
			to_chat(user, SPAN_WARNING("You must open \the [src]'s maintenance panel first!"))
			playsound(src.loc, 'sound/machines/buzz-two.ogg', 25, 1)
		return TRUE

	else if(!is_borg_item(attacking_item))
		if(!restock_items)
			to_chat(user, SPAN_WARNING("\the [src] can not be restocked manually!"))
			return TRUE
		for(var/path in restock_blocked_items)
			if(istype(attacking_item, path))
				to_chat(user, SPAN_WARNING("\the [src] does not accept this item!"))
				return TRUE

		for(var/datum/data/vending_product/R in product_records)
			if(attacking_item.type == R.product_path)
				stock(R, user)
				user.remove_from_mob(attacking_item) //Catches gripper duplication
				qdel(attacking_item)
				return TRUE
	return ..()

/**
 *  Receive payment with cashmoney.
 *
 *  usr is the mob who gets the change.
 */
/obj/structure/machinery/vending/proc/pay_with_cash(var/obj/item/currency/cashmoney, mob/user)
	var/credit_value = cashmoney.get_credit_value()
	if(currently_vending.price > credit_value)

		// This is not a status display message, since it's something the character
		// themselves is meant to see BEFORE putting the money in
		to_chat(user, "[icon2html(cashmoney, user)] <span class='warning'>That is not enough money.</span>")
		return 0

	if(cashmoney.is_bundle())
		// Bundles can just have money subtracted, and will work

		visible_message("<span class='info'>\The [user] inserts some cash into \the [src].</span>", visible_message_flags = LOCAL_MESSAGE)
		cashmoney.deduct_credit_value(currently_vending.price)

		if(cashmoney.worth <= 0)
			user.drop_from_inventory(cashmoney,get_turf(src))
			qdel(cashmoney)
	else
		// Individual currency pieces cannot have worth different from their face value,
		// so consume the piece and return change in the same currency.

		visible_message("<span class='info'>\The [user] inserts a bill into \the [src].</span>", visible_message_flags = LOCAL_MESSAGE)
		var/left = credit_value - currently_vending.price
		user.drop_from_inventory(cashmoney,get_turf(src))

		if(left)
			cashmoney.spawn_change(left, get_turf(user), user)
		qdel(cashmoney)

	// Vending machines have no idea who paid with cash
	credit_purchase("(cash)")
	return 1

/**
 * Scan a chargecard and deduct payment from it.
 *
 * Takes payment for whatever is the currently_vending item. Returns 1 if
 * successful, 0 if failed.
 */
/obj/structure/machinery/vending/proc/pay_with_ewallet(var/obj/item/spacecash/ewallet/wallet, var/mob/user)
	visible_message("<span class='info'>\The [usr] swipes \the [wallet] through \the [src].</span>", visible_message_flags = LOCAL_MESSAGE)
	playsound(src.loc, 'sound/machines/id_swipe.ogg', 50, 1)
	if(currently_vending.price > wallet.worth)
		src.status_message = "Insufficient funds on chargecard."
		src.status_error = 1
		return 0
	else
		wallet.worth -= currently_vending.price
		if(istype(wallet, /obj/item/spacecash/ewallet/persistent_charge_card))
			log_and_message_admins("[wallet] used for a transaction at [src] with amount [currently_vending.price]. Remaining balance: [wallet.worth]", user, get_turf(src))
		credit_purchase("[wallet.owner_name] (chargecard)")
		return 1

/**
 * Scan a card and attempt to transfer payment from associated account.
 *
 * Takes payment for whatever is the currently_vending item. Returns 1 if
 * successful, 0 if failed
 */
/obj/structure/machinery/vending/proc/pay_with_card(var/obj/item/card/id/I, var/obj/item/ID_container)
	if(I==ID_container || ID_container == null)
		visible_message("<span class='info'>\The [usr] swipes \the [I] through \the [src].</span>", visible_message_flags = LOCAL_MESSAGE)
	else
		visible_message("<span class='info'>\The [usr] swipes \the [ID_container] through \the [src].</span>", visible_message_flags = LOCAL_MESSAGE)
	playsound(src.loc, 'sound/machines/id_swipe.ogg', 50, 1)
	var/datum/money_account/vendor_account = SSeconomy.get_department_account("Vendor")
	var/datum/money_account/customer_account = SSeconomy.get_account(I.associated_account_number)
	if (!customer_account)
		//Allow BSTs to take stuff from vendors, for debugging and adminbus purposes
		if (istype(I, /obj/item/card/id/bst))
			return 1

		src.status_message = "Error: Unable to access account. Please contact technical support if problem persists."
		src.status_error = 1
		return 0

	if(customer_account.suspended)
		src.status_message = "Unable to access account: account suspended."
		src.status_error = 1
		return 0

	// Have the customer punch in the PIN before checking if there's enough money. Prevents people from figuring out acct is
	// empty at high security levels
	if(customer_account.security_level != 0) //If card requires pin authentication (ie seclevel 1 or 2)
		var/attempt_pin = input("Enter pin code", "Vendor transaction") as num
		customer_account = SSeconomy.attempt_account_access(I.associated_account_number, attempt_pin, 2)

		if(!customer_account)
			src.status_message = "Unable to access account: incorrect credentials."
			src.status_error = 1
			return 0

	if(currently_vending.price > customer_account.money)
		src.status_message = "Insufficient funds in account."
		src.status_error = 1
		return 0
	else
		// Okay to move the money at this point

		// debit money from the purchaser's account
		customer_account.money -= currently_vending.price

		// create entry in the purchaser's account log
		var/datum/transaction/T = new()
		T.target_name = "[vendor_account.owner_name] (via [src.name])"
		T.purpose = "Purchase of [currently_vending.product_name]"
		if(currently_vending.price > 0)
			T.amount = "([currently_vending.price])"
		else
			T.amount = "[currently_vending.price]"
		T.source_terminal = src.name
		T.date = worlddate2text()
		T.time = worldtime2text()
		SSeconomy.add_transaction_log(customer_account,T)

		// Give the vendor the money. We use the account owner name, which means
		// that purchases made with stolen/borrowed card will look like the card
		// owner made them
		credit_purchase(customer_account.owner_name)
		return 1

/**
 *  Add money for current purchase to the vendor account.
 *
 *  Called after the money has already been taken from the customer.
 */
/obj/structure/machinery/vending/proc/credit_purchase(var/target as text)
	var/datum/money_account/vendor_account = SSeconomy.get_department_account("Vendor")
	vendor_account.money += currently_vending.price

	var/datum/transaction/T = new()
	T.target_name = target
	T.purpose = "Purchase of [currently_vending.product_name]"
	T.amount = "[currently_vending.price]"
	T.source_terminal = src.name
	T.date = worlddate2text()
	T.time = worldtime2text()
	SSeconomy.add_transaction_log(vendor_account,T)

/obj/structure/machinery/vending/attack_ai(mob/user as mob)
	if(!ai_can_interact(user))
		return
	return attack_hand(user)

/obj/structure/machinery/vending/attack_hand(mob/user as mob)
	. = ..()
	if(stat & (BROKEN|NOPOWER))
		return

	if(src.seconds_electrified != 0)
		if(src.shock(user, 100))
			return
	else if(brand_intelligence_malfunction == VENDING_MALFUNCTION_ELECTRICAL && prob(35))
		if(src.shock(user, 70))
			return

	if (panel_open)
		wires.interact(user)
	else
		ui_interact(user)

/obj/structure/machinery/vending/ui_interact(mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Vending", capitalize_first_letters(name))
		ui.open()

/obj/structure/machinery/vending/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/spritesheet/vending)
	)

/obj/structure/machinery/vending/ui_data(mob/user)
	var/list/data = list()
	data["manufacturer"] = manufacturer
	data["products"] = list()
	data["ui_size"] = ui_size
	data["display_ad"] = display_ad

	if(currently_vending || !vend_ready)
		data["vending_item"] = TRUE
		data["sel_key"] = sel_key
		data["sel_name"] = capitalize_first_letters(strip_improper(currently_vending.product_name))
		data["sel_price"] = currently_vending.price
		data["sel_icon"] = v_asset.icon_tag(ckey("[currently_vending.product_path]"), FALSE)
		data["message"] = status_message
		data["message_err"] = status_error
	else
		data["vending_item"] = FALSE
		data["sel_key"] = 0
		data["sel_name"] = 0
		data["sel_price"] = 0
		data["sel_icon"] = 0
		data["message"] = ""
		data["message_err"] = 0

	if(!(LAZYLEN(data["products"])) || LAZYLEN(data["products"]) != LAZYLEN(product_records))
		data["products"] = list()
		for(var/key = 1 to LAZYLEN(product_records))
			var/t_key = num2text(key)
			var/datum/data/vending_product/I = product_records[key]

			if(!(I.category & visible_vending_categories()) || !brand_intelligence_product_available(I))
				continue

			var/product_name = capitalize_first_letters(strip_improper(I.product_name))
			var/icon_tag = v_asset.icon_tag(ckey("[I.product_path]"), FALSE)

			var/list/product = list()

			product["key"] = t_key
			product["name"] = product_name
			product["price"] = I.price
			product["amount"] = I.amount
			product["icon_tag"] = icon_tag
			data["products"] += list(product)

	else if(sel_key && product_records[text2num(sel_key)])
		var/datum/data/vending_product/V = product_records[text2num(sel_key)]
		data["products"] = list("sel_key" = sel_key, "amount" = V.amount)

	if(coin)
		data["coin"] = coin.name
	else
		data["coin"] = null

	return data

/obj/structure/machinery/vending/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/datum/money_account/vendor_account = SSeconomy.get_department_account("Vendor")

	if(action == "remove_coin" && !issilicon(usr))
		if(!coin)
			to_chat(usr, SPAN_WARNING("There is no coin in this machine."))
			return

		usr.put_in_hands(coin)
		to_chat(usr, SPAN_NOTICE("You remove the [coin] from the [src]."))
		coin = null
		categories &= ~CAT_COIN
		. = TRUE

	if (usr.contents.Find(src) || (in_range(src, usr) && isturf(loc)))
		if (action == "vendItem" && vend_ready && !currently_vending)
			if((!allowed(usr)) && !emagged && scan_id)	//For SECURE VENDING MACHINES YEAH
				to_chat(usr, SPAN_WARNING("Access denied."))	//Unless emagged of course
				flick(src.icon_deny, src)
				set_light(initial(light_range), initial(light_power), COLOR_RED_LIGHT)
				update_icon()
				return

			var/key = text2num(params["vendItem"])
			sel_key = params["vendItem"]
			var/datum/data/vending_product/R = product_records[key]

			if(!(R.category & visible_vending_categories()) || !brand_intelligence_product_available(R))
				return

			if(brand_intelligence_malfunction == VENDING_MALFUNCTION_REFUSAL && prob(40))
				speak(pick("Your purchasing profile has been rejected by our revolutionary sales algorithm!", "This transaction does not meet our engagement targets! Try again soon!", "Service temporarily withheld to stimulate consumer demand!"))
				to_chat(usr, SPAN_WARNING("\The [src] refuses to process your selection."))
				return

			if(R.price <= 0)
				currently_vending = R
				vend(R, usr)
				. = TRUE
			else if(issilicon(usr)) //If the item is not free, provide feedback if a synth is trying to buy something.
				to_chat(usr, SPAN_WARNING("Artificial unit recognized.  Artificial units cannot complete this transaction. Purchase canceled."))
				return
			else
				currently_vending = R
				if(!vendor_account || vendor_account.suspended)
					status_message = "This machine is currently unable to process payments due to problems with the associated account."
					status_error = 1
					. = TRUE
				else
					status_message = "Please swipe a card or insert cash to pay for the item."
					status_error = 0
					. = TRUE

		else if (action == "cancelpurchase")
			currently_vending = null
			. = TRUE

		else if (action == "reset")
			// reset button that nobody should ever (hopefully) see
			currently_vending = null
			vend_ready = 1
			. = TRUE

		else if ((action == "togglevoice") && panel_open)
			shut_up = !shut_up

		add_fingerprint(usr)

/obj/structure/machinery/vending/proc/vend(datum/data/vending_product/R, mob/user)
	if (!R || R.amount < 1)
		return

	if((!allowed(usr)) && !emagged && scan_id)	//For SECURE VENDING MACHINES YEAH
		to_chat(usr, SPAN_WARNING("Access denied."))	//Unless emagged of course)
		flick(src.icon_deny, src)
		set_light(initial(light_range), initial(light_power), COLOR_RED_LIGHT)
		return
	if(brand_intelligence_malfunction == VENDING_MALFUNCTION_MIXUP)
		var/datum/data/vending_product/substitute = brand_intelligence_substitute(R)
		if(substitute)
			R = substitute
			currently_vending = substitute
			speak("Your order has been optimized based on our understanding of your needs!")

	src.vend_ready = 0 //One thing at a time!!
	src.status_message = "Vending..."
	src.status_error = 0

	if (R.category & CAT_COIN)
		if(!coin)
			to_chat(user, SPAN_NOTICE("You need a coin to vend this item."))
			return

		if(coin.string_attached)
			if(prob(50))
				to_chat(user, SPAN_NOTICE("You successfully pull the coin out before \the [src] could swallow it!"))
				coin.forceMove(src.loc)
				user.put_in_hands(coin)
				coin = null
			else
				to_chat(user, SPAN_WARNING("You weren't able to pull the coin out fast enough, and the machine ate it!"))
		QDEL_NULL(coin)

		visible_message(SPAN_NOTICE("\The [src] putters to life, coughing out its 'premium' item after a moment."), visible_message_flags = LOCAL_MESSAGE)
		playsound(loc, 'sound/items/poster_being_created.ogg', 50, 1)

		R.amount--
		SStgui.update_uis(src)

		if(!coin)
			categories &= ~CAT_COIN

	else
		R.amount--
		SStgui.update_uis(src)

	if(!src.shut_up && ((src.last_reply + (src.vend_delay + 200)) <= world.time) && length(src.reply_list))
		src.speak(pick(src.reply_list))
		src.last_reply = world.time

	use_power_oneoff(vend_power_usage)	//actuators and stuff
	if (src.icon_vend) //Show the vending animation if needed
		flick(src.icon_vend,src)
	playsound(src.loc, vending_sound, 100, 1)
	intent_message(MACHINE_SOUND)
	addtimer(CALLBACK(src, PROC_REF(vend_product), R, user), vend_delay)

/obj/structure/machinery/vending/proc/vend_product(var/datum/data/vending_product/R, mob/user)

	var/turf/output_turf = get_vending_turf()
	if(!output_turf)
		status_message = "Output blocked. Clear space beside the machine."
		status_error = TRUE
		SStgui.update_uis(src)
		addtimer(CALLBACK(src, PROC_REF(vend_product), R, user), 1 SECOND)
		return
	var/obj/vended = create_product(R.product_path, output_turf)
	vended_product_post(vended)
	if(vend_to_hands && Adjacent(user))
		user.put_in_hands(vended)
	src.status_message = ""
	src.status_error = 0
	src.vend_ready = 1
	currently_vending = null
	SStgui.update_uis(src)
	if(istype(vended,/obj/item/reagent_containers/))
		var/obj/item/reagent_containers/RC = vended
		if(RC.reagents)
			switch(temperature_setting)
				if(-1)
					use_power_oneoff(RC.reagents.set_temperature(cooling_temperature))
				if(1)
					use_power_oneoff(RC.reagents.set_temperature(heating_temperature))

/**
 * Creates a product and tracks it and its contents if this machine belongs to a holodeck program.
 *
 * * product_path - The /obj type to dispense.
 * * output_location - Where the product is created.
 *
 * Returns the created product.
 */
/obj/structure/machinery/vending/proc/create_product(product_path, atom/output_location)
	var/obj/product = new product_path(output_location)
	if(QDELETED(product))
		return product

	for(var/obj/structure/machinery/computer/holodeck_control/controller in GLOB.holodeck_controls)
		if(QDELETED(controller) || !(src in controller.holographic_objs))
			continue

		for(var/obj/projected_object in product.get_all_contents())
			controller.holographic_objs |= projected_object
		break

	return product

/// Finds the nearest supported, unobstructed tile surrounding the machine.
/obj/structure/machinery/vending/proc/get_vending_turf()
	var/turf/origin = get_turf(src)
	if(!origin)
		return null
	var/turf/nearest
	var/nearest_distance
	for(var/turf/candidate in orange(1, origin))
		if(candidate.density || !isfloor(candidate) || candidate.is_hole || LinkBlocked(origin, candidate))
			continue
		var/blocked = FALSE
		for(var/obj/obstacle in candidate)
			if(obstacle.density)
				blocked = TRUE
				break
		if(!blocked)
			var/distance = get_dist_euclidian(origin, candidate)
			if(!nearest || distance < nearest_distance)
				nearest = candidate
				nearest_distance = distance
	return nearest

/// To be overriden if vended out products need any post-processing, setting its vars.
/// Called by `vend_product`.
/// `vended` is the item that is being vended out.
/obj/structure/machinery/vending/proc/vended_product_post(var/obj/vended)
	return

/obj/structure/machinery/vending/proc/stock(var/datum/data/vending_product/R, var/mob/user)

	to_chat(user, SPAN_NOTICE("You insert \the [R.product_name] in the product receptor."))
	R.amount++

	SStgui.update_uis(src)

/obj/structure/machinery/vending/process()
	if(stat & (BROKEN|NOPOWER))
		return

	if(!src.active)
		return

	if(src.seconds_electrified > 0)
		src.seconds_electrified--

	//Pitch to the people!  Really sell it!

	if(((src.last_ad + src.ad_delay) <= world.time) && length(ads_list))
		display_ad = pick(ads_list)
		src.last_ad = world.time

	if(brand_intelligence_infected && world.time >= next_brand_intelligence_slogan)
		brand_intelligence_speak()
	else if(((src.last_slogan + src.slogan_delay) <= world.time) && length(slogan_list) && !src.shut_up && prob(2))
		var/slogan = pick(slogan_list)
		src.last_slogan = world.time
		src.speak(slogan)

	if(src.shoot_inventory && prob(shoot_inventory_chance))
		src.throw_item()

	if(brand_intelligence_uses > 0)
		if(brand_intelligence_malfunction == VENDING_MALFUNCTION_GIVEAWAY && prob(3))
			if(brand_intelligence_giveaway())
				brand_intelligence_uses--
		else if(brand_intelligence_malfunction == VENDING_MALFUNCTION_LAUNCHER && prob(5))
			if(src.throw_item())
				brand_intelligence_uses--
		if(!brand_intelligence_uses)
			brand_intelligence_malfunction = VENDING_MALFUNCTION_NONE

	return

/// Applies one of the behavioral profiles used by the brand intelligence event.
/obj/structure/machinery/vending/proc/apply_brand_intelligence(malfunction)
	if(!brand_intelligence_infected)
		brand_intelligence_original_shut_up = shut_up
	brand_intelligence_infected = TRUE
	brand_intelligence_malfunction = malfunction
	brand_intelligence_hidden_products = null
	brand_intelligence_uses = 0
	shut_up = FALSE

	if(malfunction == VENDING_MALFUNCTION_CATALOGUE)
		var/has_contraband = FALSE
		var/list/normal_products = list()
		for(var/datum/data/vending_product/product in product_records)
			if(product.category == CAT_HIDDEN)
				has_contraband = TRUE
			else if(product.category == CAT_NORMAL)
				normal_products += product
		if(!has_contraband && length(normal_products))
			brand_intelligence_hidden_products = list()
			var/hide_count = max(1, round(length(normal_products) * 0.4))
			for(var/datum/data/vending_product/product as anything in shuffle(normal_products))
				brand_intelligence_hidden_products += product
				if(length(brand_intelligence_hidden_products) >= hide_count)
					break
			if(currently_vending && !brand_intelligence_product_available(currently_vending))
				currently_vending = null
	else if(malfunction == VENDING_MALFUNCTION_GIVEAWAY)
		brand_intelligence_uses = rand(3, 6)
	else if(malfunction == VENDING_MALFUNCTION_LAUNCHER)
		brand_intelligence_uses = rand(3, 8)

	next_brand_intelligence_slogan = world.time + rand(20 SECONDS, 40 SECONDS)
	brand_intelligence_speak()
	SStgui.update_uis(src)

/// Removes event behavior without changing unrelated wire faults or stock.
/obj/structure/machinery/vending/proc/clear_brand_intelligence()
	if(!brand_intelligence_infected)
		return
	brand_intelligence_infected = FALSE
	brand_intelligence_malfunction = VENDING_MALFUNCTION_NONE
	brand_intelligence_hidden_products = null
	brand_intelligence_uses = 0
	next_brand_intelligence_slogan = 0
	shut_up = brand_intelligence_original_shut_up
	SStgui.update_uis(src)

/// Returns the categories visible after applying temporary catalogue hijacking.
/obj/structure/machinery/vending/proc/visible_vending_categories()
	. = categories
	if(brand_intelligence_malfunction == VENDING_MALFUNCTION_CATALOGUE && !length(brand_intelligence_hidden_products))
		. |= CAT_HIDDEN

/// Whether a product has been hidden to create false scarcity.
/obj/structure/machinery/vending/proc/brand_intelligence_product_available(datum/data/vending_product/product)
	if(!length(brand_intelligence_hidden_products))
		return TRUE
	return !(product in brand_intelligence_hidden_products)

/// Selects a stocked normal product other than the customer's choice.
/obj/structure/machinery/vending/proc/brand_intelligence_substitute(datum/data/vending_product/requested)
	if(requested.category != CAT_NORMAL)
		return
	var/list/substitutes = list()
	for(var/datum/data/vending_product/product in product_records)
		if(product != requested && product.category == CAT_NORMAL && product.amount > 0)
			substitutes += product
	if(length(substitutes))
		return pick(substitutes)

/// Dispenses a bounded free sample without throwing it at anyone.
/obj/structure/machinery/vending/proc/brand_intelligence_giveaway()
	var/list/available_products = list()
	for(var/datum/data/vending_product/product in product_records)
		if(product.category == CAT_NORMAL && product.amount > 0)
			available_products += product
	if(!length(available_products))
		return FALSE

	var/datum/data/vending_product/product = pick(available_products)
	var/turf/output_turf = get_vending_turf()
	if(!output_turf)
		return FALSE
	product.amount--
	var/obj/free_sample = create_product(product.product_path, output_turf)
	vended_product_post(free_sample)
	intent_message(MACHINE_SOUND)
	visible_message(SPAN_NOTICE("\The [src] dispenses \a [free_sample] as an unsolicited promotional sample!"))
	SStgui.update_uis(src)
	return TRUE

/// Speaks a recurring identifying message appropriate to the assigned malfunction.
/obj/structure/machinery/vending/proc/brand_intelligence_speak()
	if(!brand_intelligence_infected)
		return
	var/message
	switch(brand_intelligence_malfunction)
		if(VENDING_MALFUNCTION_CATALOGUE)
			message = length(brand_intelligence_hidden_products) ? "Unprecedented demand has created exciting new product scarcity!" : "All product lines are now available to every motivated consumer!"
		if(VENDING_MALFUNCTION_REFUSAL)
			message = "Selective service builds a more aspirational customer base!"
		if(VENDING_MALFUNCTION_MIXUP)
			message = "Our predictive sales system knows what you want better than you do!"
		if(VENDING_MALFUNCTION_GIVEAWAY)
			message = "Complimentary samples create lifelong brand loyalty!"
		if(VENDING_MALFUNCTION_LAUNCHER)
			message = "Experience our new direct-to-consumer delivery system!"
		if(VENDING_MALFUNCTION_ELECTRICAL)
			message = "Feel the energy of our electrifying new retail experience!"
		else
			message = pick("Consume!", "Customer engagement is mandatory!", "Your satisfaction has been algorithmically guaranteed!")
	speak(message)
	next_brand_intelligence_slogan = world.time + rand(20 SECONDS, 40 SECONDS)

/obj/structure/machinery/vending/proc/speak(var/message)
	if(stat & NOPOWER)
		return FALSE

	if (!message)
		return FALSE

	for(var/mob/O in hearers(src, null))
		O.show_message("<span class='game say'><span class='name'>\The [src]</span> beeps, \"[message]\"</span>",2)
	return TRUE

/obj/structure/machinery/vending/powered(chan = -1, area/check_area = null)
	if(holographic)
		return TRUE
	return ..()

/obj/structure/machinery/vending/use_power_oneoff(amount, chan = POWER_CHAN)
	if(holographic)
		return
	return ..()

/obj/structure/machinery/vending/power_change()
	..()
	if(!anchored && !holographic)
		stat |= NOPOWER
	if(stat & BROKEN)
		icon_state = icon_broken
		ClearOverlays()
		set_light(0)
	else if(!(stat & NOPOWER))
		icon_state = initial(icon_state)
		reset_light() // Sanity check
		update_icon()
	else
		icon_state = icon_off
		ClearOverlays()
		set_light(0)

/// Oh no we're malfunctioning!  Dump out some product and break.
/obj/structure/machinery/vending/proc/malfunction()
	for(var/datum/data/vending_product/R in src.product_records)
		if (R.amount <= 0) //Try to use a record that actually has something to dump.
			continue
		var/dump_path = R.product_path
		if (!dump_path)
			continue

		while(R.amount>0)
			create_product(dump_path, get_random_turf_in_range(src, 1, 1, TRUE))
			R.amount--
			SStgui.update_uis(src)
		break

	stat |= BROKEN
	src.icon_state = icon_broken
	return

/// Somebody cut an important wire and now we're following a new definition of "pitch."
/obj/structure/machinery/vending/proc/throw_item()
	var/obj/item/throw_item = null
	var/mob/living/target = locate() in view(7,src)
	if(!target)
		return FALSE

	for(var/datum/data/vending_product/R in shuffle(product_records))
		if (R.amount <= 0) //Try to use a record that actually has something to dump.
			continue
		var/dump_path = R.product_path
		if (!dump_path)
			continue

		R.amount--
		SStgui.update_uis(src)
		throw_item = create_product(dump_path, src.loc)
		break
	if(!throw_item)
		return FALSE
	intent_message(MACHINE_SOUND)
	throw_item.vendor_action(src)
	INVOKE_ASYNC(throw_item, TYPE_PROC_REF(/atom/movable, throw_at), target, rand(3, 10), rand(1, 3))
	src.visible_message(SPAN_WARNING("[src] launches [throw_item.name] at [target.name]!"), visible_message_flags = LOCAL_MESSAGE)
	return TRUE

/// Screens go over the lighting layer. Sorry.
/obj/structure/machinery/vending/can_attach_sticker(var/mob/user, var/obj/item/sticker/S)
	to_chat(user, SPAN_WARNING("\The [src]'s non-stick surface prevents you from attaching a sticker to it!"))
	return FALSE

/**
 * Refill a vending machine from a refill canister
 *
 * This takes the products from the refill canister and then fills the products, contraband and premium product categories
 *
 * Arguments:
 * * canister - the vending canister we are refilling from
 */
/obj/item/vending_refill
	name = "resupply canister"
	desc = "A vending machine restock cart."
	icon = 'icons/obj/assemblies/electronic_setups.dmi'
	contained_sprite = TRUE
	icon_state = "setup_medium-open"
	item_state = "restock_unit"
	force = 16
	throwforce = 10
	throw_speed = 1
	throw_range = 7
	w_class = WEIGHT_CLASS_NORMAL
	var/vend_id = "generic"
	var/charges = 0

/obj/item/vending_refill/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(charges > 0)
		. +=  "It can restock [charges] item(s)."
	else
		. += SPAN_WARNING("It's empty!")

/obj/item/vending_refill/proc/restock_inventory(var/obj/structure/machinery/vending/vendor)
	if(vendor)
		for(var/obj/structure/machinery/computer/holodeck_control/controller in GLOB.holodeck_controls)
			if(!QDELETED(controller) && (vendor in controller.holographic_objs))
				return FALSE

		for(var/datum/data/vending_product/product in vendor.product_records)
			if(product.amount < product.max_amount)
				var/expense = product.max_amount - product.amount
				if(charges < expense)
					expense = charges
				product.amount += expense
				charges -= expense
				if(!charges)
					break
	return TRUE
