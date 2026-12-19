/obj/structure/machinery/chemical_dispenser
	name = "chemical dispenser"
	icon = 'icons/obj/chemical.dmi'
	icon_state = "dispenser"
	clicksound = SFX_BUTTON
	idle_power_usage = 100
	density = TRUE
	anchored = TRUE
	manufacturer = "zenghu"

	/// Icon state when used.
	var/icon_state_active = "dispenser_active"
	/// Set to a list of types to spawn one of each on New().
	var/list/spawn_cartridges
	/// Associative, label -> cartridge.
	var/list/cartridges = list()
	/// Whether this mapped dispenser is a host for persistent cartridge types.
	var/persistent_cartridges = FALSE
	/// Optional mapper-supplied suffix for otherwise identical dispensers sharing a turf.
	var/persistent_cartridge_id_suffix
	/// Original map identity. Runtime-created and off-station dispensers leave this null.
	var/tmp/persistent_cartridge_id
	/// Restored contents must initialize before installing cartridges and filling missing slots.
	var/tmp/restoring_persistent_cartridges = FALSE
	///Current container.
	var/obj/item/reagent_containers/container
	/// Name of the dispenser on the UI.
	var/ui_title = "Chemical Dispenser"
	/// If set to FALSE, will only accept beakers.
	var/accept_drinking = FALSE
	/// Amount dispensed.
	var/amount = 30
	/// Preset amounts to dispense.
	var/list/preset_dispense_amounts = list(5, 10, 15, 20, 30, 40)
	/// If the user can select the amount to dispense.
	var/can_select_dispense_amount = TRUE
	/// For containers we don't want people to shove into the chem machine. Like buckets.
	var/list/forbidden_containers = list(/obj/item/reagent_containers/glass/bucket)
	/// Allow these cans/glasses/condiment bottles but forbid ACTUAL food.
	var/list/drink_accepted = list(/obj/item/reagent_containers/food/drinks, /obj/item/reagent_containers/food/condiment)

/obj/structure/machinery/chemical_dispenser/get_persistence_hint()
	if(persistent_cartridge_id)
		var/obj/item/reagent_containers/chem_disp_cartridge/cartridge_type = /obj/item/reagent_containers/chem_disp_cartridge
		return persistence_hint("Eligible cartridges and their remaining original reagent stock carry over between rounds aboard the SCCV Horizon. Cartridges left installed return to this dispenser. Missing preset cartridges are replaced empty.", initial(cartridge_type.persistent_objects_expiration_time_days))
	return ..()

/obj/structure/machinery/chemical_dispenser/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "It has [cartridges.len] cartridges installed, and has space for [DISPENSER_MAX_CARTRIDGES - cartridges.len] more."

/obj/structure/machinery/chemical_dispenser/Initialize(mapload)
	. = ..()
	if(mapload && persistent_cartridges && SSpersistence.map_supports_persistence)
		persistent_cartridge_id = get_persistent_cartridge_map_id()
		if(persistent_cartridge_id)
			restoring_persistent_cartridges = TRUE
			return INITIALIZE_HINT_LATELOAD
	if(spawn_cartridges && !(mapload && persistent_cartridge_id))
		for(var/cartridge_path in spawn_cartridges)
			var/obj/item/reagent_containers/chem_disp_cartridge/cartridge = new cartridge_path(src)
			add_cartridge(cartridge)

/obj/structure/machinery/chemical_dispenser/LateInitialize()
	..()
	if(!restoring_persistent_cartridges)
		return
	restore_persistent_cartridges()
	restoring_persistent_cartridges = FALSE
	add_missing_persistent_cartridges()

/** Installs restored stock before creating replacements, cleaning up legacy duplicate contents. */
/obj/structure/machinery/chemical_dispenser/proc/restore_persistent_cartridges()
	for(var/obj/item/reagent_containers/chem_disp_cartridge/cartridge in contents.Copy())
		var/obj/item/reagent_containers/chem_disp_cartridge/existing = cartridges[cartridge.label]
		if(existing && existing != cartridge && existing.type == cartridge.type)
			// Earlier rounds could save uninstalled cartridges as installed. Prefer the fullest copy.
			if(cartridge.get_persistent_stock() > existing.get_persistent_stock())
				remove_cartridge(existing.label)
				if(existing.reagents.total_volume)
					existing.forceMove(get_turf(src))
				else
					qdel(existing)
			else if(!cartridge.reagents.total_volume)
				qdel(cartridge)
				continue
		if(!add_cartridge(cartridge))
			cartridge.forceMove(get_turf(src))

/** Returns the mapped identity used to restore persistent cartridge objects into this dispenser. */
/obj/structure/machinery/chemical_dispenser/proc/get_persistent_cartridge_map_id()
	if(persistent_cartridge_id)
		return persistent_cartridge_id
	if(!persistent_cartridges)
		return
	var/turf/dispenser_turf = get_turf(src)
	if(!dispenser_turf || !is_station_level(dispenser_turf.z))
		return
	var/map_id = "[type]-[dispenser_turf.x]-[dispenser_turf.y]-[dispenser_turf.z]"
	if(persistent_cartridge_id_suffix)
		map_id += "-[persistent_cartridge_id_suffix]"
	return map_id

/** Returns an installed cartridge of the exact requested type, ignoring its mutable label. */
/obj/structure/machinery/chemical_dispenser/proc/get_cartridge_by_type(cartridge_type)
	for(var/label in cartridges)
		var/obj/item/reagent_containers/chem_disp_cartridge/cartridge = cartridges[label]
		if(cartridge.type == cartridge_type)
			return cartridge

/** Adds empty replacements for preset cartridge types not restored by object persistence. */
/obj/structure/machinery/chemical_dispenser/proc/add_missing_persistent_cartridges()
	if(!persistent_cartridge_id || !spawn_cartridges)
		return

	var/list/installed_types = list()
	for(var/label in cartridges)
		var/obj/item/reagent_containers/chem_disp_cartridge/cartridge = cartridges[label]
		installed_types[cartridge.type] = TRUE

	for(var/cartridge_path in spawn_cartridges)
		var/cartridge_type = initial(cartridge_path:type)
		if(installed_types[cartridge_type])
			continue
		var/obj/item/reagent_containers/chem_disp_cartridge/cartridge = new cartridge_path()
		// Prefabs can include temperature overrides. Compare actual types before adding a replacement.
		if(get_cartridge_by_type(cartridge.type))
			qdel(cartridge)
			continue
		cartridge.apply_persistent_stock(0)
		if(add_cartridge(cartridge))
			installed_types[cartridge_type] = TRUE
		else
			qdel(cartridge)

/obj/structure/machinery/chemical_dispenser/proc/add_cartridge(obj/item/reagent_containers/chem_disp_cartridge/C, mob/user)
	if(!istype(C))
		if(user)
			to_chat(user, SPAN_WARNING("[C] will not fit in [src]!"))
		return

	if(cartridges[C.label] == C)
		return TRUE

	if(cartridges.len >= DISPENSER_MAX_CARTRIDGES)
		if(user)
			to_chat(user, SPAN_WARNING("[src] does not have any slots open for [C] to fit into!"))
		return

	if(!C.label)
		if(user)
			to_chat(user, SPAN_WARNING("[C] does not have a label!"))
		return

	if(cartridges[C.label])
		if(user)
			to_chat(user, SPAN_WARNING("[src] already contains a cartridge with that label!"))
		return

	if(user)
		user.drop_from_inventory(C,src)
		to_chat(user, SPAN_NOTICE("You add [C] to [src]."))
	else
		C.forceMove(src)

	cartridges[C.label] = C
	sortTim(cartridges, GLOBAL_PROC_REF(cmp_text_asc))
	// Chemistry dispensers exclude even previously tracked cartridges from persistence.
	if(!persistent_cartridges)
		C.persistence_excluded = TRUE
		SSpersistence.objectsDeregisterTrack(C)
	// Register eligible loose cartridges inserted into a mapped persistent dispenser.
	else if(C.is_persistent && !C.persistence_excluded)
		if(persistent_cartridge_id && SSpersistence.map_supports_persistence)
			SSpersistence.objectsRegisterTrack(C)
	SStgui.update_uis(src)
	return TRUE

/obj/structure/machinery/chemical_dispenser/proc/remove_cartridge(label)
	. = cartridges[label]
	cartridges -= label
	SStgui.update_uis(src)

/obj/structure/machinery/chemical_dispenser/proc/eject()
	if(container && usr)
		var/obj/item/reagent_containers/B = container
		if(!use_check_and_message(usr))
			usr.put_in_hands(B, TRUE)
		else
			B.loc = get_turf(src)
		container = null
		if(icon_state_active)
			icon_state = initial(icon_state)
		return TRUE

/obj/structure/machinery/chemical_dispenser/AltClick(mob/user)
	if(use_check_and_message(usr))
		eject()

/obj/structure/machinery/chemical_dispenser/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		to_chat(user, SPAN_NOTICE("You begin to [anchored ? "un" : ""]fasten [src]."))
		if(attacking_item.use_tool(src, user, 20, volume = 50))
			user.visible_message(
				SPAN_NOTICE("[visual_actor(user)] [anchored ? "un" : ""]fastens [src]."),
				SPAN_NOTICE("You have [anchored ? "un" : ""]fastened [src]."),
				"You hear a ratchet.")
			anchored = !anchored
		else
			to_chat(user, SPAN_NOTICE("You decide not to [anchored ? "un" : ""]fasten [src]."))

	else if(istype(attacking_item, /obj/item/reagent_containers/chem_disp_cartridge))
		add_cartridge(attacking_item, user)

	else if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		var/label = tgui_input_list(user, "Which cartridge would you like to remove?", "Chemical Dispenser", cartridges)
		if(!label)
			return
		var/obj/item/reagent_containers/chem_disp_cartridge/C = remove_cartridge(label)
		if(C)
			to_chat(user, SPAN_NOTICE("You remove [C] from [src]."))
			C.forceMove(loc)

	else if(istype(attacking_item, /obj/item/reagent_containers/glass) || is_type_in_list(attacking_item, drink_accepted))
		if(container)
			to_chat(user, SPAN_WARNING("There is already \a [container] on [src]!"))
			return

		var/obj/item/reagent_containers/RC = attacking_item

		if(is_type_in_list(RC, forbidden_containers))
			to_chat(user, SPAN_WARNING("There's no way to fit [RC] into \the [src]!"))
			return

		if(!accept_drinking && is_type_in_list(RC, drink_accepted))
			to_chat(user, SPAN_WARNING("This machine only accepts beakers!"))
			return

		if(!RC.is_open_container())
			to_chat(user, SPAN_WARNING("You don't see how [src] could dispense reagents into [RC]."))
			return

		container =  RC
		user.drop_from_inventory(RC,src)
		to_chat(user, SPAN_NOTICE("You set [RC] on [src]."))
		SStgui.update_uis(src)
		if(icon_state_active)
			icon_state = icon_state_active

	else
		return ..()

/obj/structure/machinery/chemical_dispenser/ui_data(mob/user)
	var/list/data =  list()

	data["manufacturer"] = manufacturer
	data["amount"] = amount
	data["preset_dispense_amounts"] = preset_dispense_amounts
	data["can_select_dispense_amount"] = can_select_dispense_amount
	data["accept_drinking"] = accept_drinking
	data["is_beaker_loaded"] = !!container
	data["beaker_max_volume"] = container?.reagents?.maximum_volume
	data["beaker_current_volume"] = container?.reagents?.total_volume
	var/pharm_skill = get_pharmacology_skill(user)
	var/obfuscate_chems = !accept_drinking && (pharm_skill <= SKILL_LEVEL_UNFAMILIAR)
	var/list/beakerD = list()
	for(var/_R in container?.reagents?.reagent_volumes)
		var/singleton/reagent/R = GET_SINGLETON(_R)
		var/display_name = (obfuscate_chems && !is_basic_everyday_reagent(R)) ? "Unknown Reagent" : R.name
		beakerD += list(list("name" = display_name, "volume" = REAGENT_VOLUME(container.reagents, _R)))
	data["beaker_contents"] = beakerD
	var/list/chemicals = list()
	for(var/label in cartridges)
		var/obj/item/reagent_containers/chem_disp_cartridge/C = cartridges[label]
		chemicals += list(list("label" = label, "amount" = C.reagents.total_volume))
	data["chemicals"] = chemicals
	return data

/obj/structure/machinery/chemical_dispenser/ui_interact(mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ChemicalDispenser", ui_title, 400, 680)
		ui.open()

/obj/structure/machinery/chemical_dispenser/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("amount")
			amount = round(text2num(params["amount"]), 1) // round to nearest 1
			amount = between(amount, 1, container?.reagents?.maximum_volume || 120) // Since the user can actually type the commands himself, some sanity checking
			. = TRUE

		if("dispense")
			var/label = params["dispense"]
			if(cartridges[label] && container?.is_open_container())
				var/obj/item/reagent_containers/chem_disp_cartridge/C = cartridges[label]
				var/dispense_amount = amount
				if(!accept_drinking && get_pharmacology_skill(usr) <= SKILL_LEVEL_UNFAMILIAR)
					var/jitter = pick(-3, -2, -1, 1, 2, 3)
					dispense_amount = clamp(amount + jitter, 1, container?.reagents?.maximum_volume || 120)
					to_chat(usr, SPAN_WARNING("Unfamiliar with the dispenser's calibration, you clumsily dispense [dispense_amount] units instead of [amount]!"))
				playsound(src.loc, 'sound/machines/reagent_dispense.ogg', 25, 1)
				C.reagents.trans_to(container, dispense_amount)
				. = TRUE

		if("ejectBeaker")
			if(eject())
				. = TRUE

	add_fingerprint(usr)

/obj/structure/machinery/chemical_dispenser/ui_status(mob/user, datum/ui_state/state)
	if(!operable())
		return UI_DISABLED

	. = ..()

/obj/structure/machinery/chemical_dispenser/attack_ai(mob/user as mob)
	if(!ai_can_interact(user))
		return
	ui_interact(user)

/obj/structure/machinery/chemical_dispenser/attack_hand(mob/user as mob)
	. = ..()
	ui_interact(user)
