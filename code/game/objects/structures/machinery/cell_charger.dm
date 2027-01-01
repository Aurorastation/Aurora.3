/// The rack puts all of its power into one cell at a time.
#define CELL_RACK_SEQUENTIAL "sequential"
/// The rack splits its power between every unfinished cell.
#define CELL_RACK_SIMULTANEOUS "simultaneous"

/obj/structure/machinery/cell_charger
	name = "heavy-duty cell charger"
	desc = "A much more powerful version of the standard recharger that is specifically designed to charge power cells."
	icon = 'icons/obj/machinery/cell_charger.dmi'
	icon_state = "ccharger"
	anchored = TRUE
	idle_power_usage = 5
	active_power_usage = 90 KILO WATTS
	power_channel = AREA_USAGE_EQUIP
	update_icon_on_init = TRUE
	component_types = list(
		/obj/item/circuitboard/cell_charger,
		/obj/item/stock_parts/capacitor = 2
	)

	var/obj/item/cell/charging = null
	var/charge_level = -1
	var/charging_efficiency = 2
	var/charging_efficiency_per_capacitor = 0.1
	var/charging_speed_per_capacitor = 25 KILO WATTS
	/// Current Electrical Engineering tuning mode ("Charging Efficiency" or "Power Conservation").
	var/tuned_mode

/obj/structure/machinery/cell_charger/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "It [anchored ? "is" : "could be"] anchored in place with a couple of <b>bolts</b>."

/obj/structure/machinery/cell_charger/upgrade_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Upgraded <b>capacitors</b> will increase charging speed and efficiency, but also power draw."
	var/charge_per_second = active_power_usage * CELLRATE * charging_efficiency / (SSmachinery.wait / 10)
	. += SPAN_NOTICE("- It currently provides <b>[round(charge_per_second, 0.1)]J</b> of charge per second, drawing <b>[active_power_usage / 1000]kW</b>.")

/obj/structure/machinery/cell_charger/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance > 5)
		return

	if(charging)
		. += "There's \a [charging.name] in the charger. Current charge: [charging.percent()]%."
	else
		. += SPAN_WARNING("The charger is empty.")

/obj/structure/machinery/cell_charger/AltClick(mob/user)
	var/tune_result = attempt_skill_tuning(user, ELECTRICAL_ENGINEERING_SKILL_COMPONENT, tuned_mode, "calibrating the power regulation of", "\the [src]", tuning_options = list(TUNE_MODE_PRODUCTIVITY, TUNE_MODE_EFFICIENCY))
	if(isnull(tune_result))
		return ..()
	if(istext(tune_result))
		tuned_mode = tune_result
		RefreshParts()
	return TRUE

/obj/structure/machinery/cell_charger/RefreshParts()
	..()

	var/cap_rating = 0
	for(var/obj/item/stock_parts/capacitor/capacitor in component_parts)
		cap_rating += capacitor.rating

	charging_efficiency = initial(charging_efficiency) * (1 + (cap_rating * charging_efficiency_per_capacitor))
	active_power_usage = cap_rating * charging_speed_per_capacitor
	if(tuned_mode == TUNE_MODE_PRODUCTIVITY)
		charging_efficiency *= 1.2
	else if(tuned_mode == TUNE_MODE_EFFICIENCY)
		active_power_usage = round(active_power_usage * 0.8)

/obj/structure/machinery/cell_charger/proc/update_charge_level()
	if(!charging)
		charge_level = -1
		return

	var/new_level = round(charging.percent() / 25)
	if(new_level != charge_level)
		charge_level = new_level

/obj/structure/machinery/cell_charger/update_icon()
	ClearOverlays()
	if(charging)
		charging.update_icon()
		AddOverlays(charging.icon_state)
		AddOverlays("ccharger-on")
		if(stat & (NOPOWER|BROKEN))
			AddOverlays(charging.overlays)

	if(INOPERABLE(src) || !charging)
		return

	update_charge_level()
	AddOverlays("cell-o2")
	AddOverlays(emissive_appearance(icon, "cell-o2", src))
	AddOverlays("[icon_state]-o[charge_level]")
	AddOverlays(emissive_appearance(icon, "[icon_state]-o[charge_level]", src))

/obj/structure/machinery/cell_charger/attackby(obj/item/attacking_item, mob/user)
	if(stat & BROKEN)
		return TRUE

	if(istype(attacking_item, /obj/item/cell))
		if(!anchored)
			balloon_alert(user, "secure the charger first!")
			return TRUE

		if(charging)
			balloon_alert(user, "there's already a cell!")
			return TRUE

		if(panel_open)
			balloon_alert(user, "close the maintenance panel!")
			return TRUE

		user.drop_from_inventory(attacking_item, src)
		charging = attacking_item
		user.visible_message("[user] inserts \the [charging.name] into \the [src].", "You insert \the [charging.name] into \the [src].")

		update_icon()
		START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		return TRUE

	if(charging)
		balloon_alert(user, "remove the cell first!")
		return TRUE

	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		anchored = !anchored
		balloon_alert(user, anchored ? "secured!" : "unsecured!")
		attacking_item.play_tool_sound(src, 50)
		return TRUE

	if(default_deconstruction_screwdriver(user, attacking_item))
		update_icon()
		return TRUE
	else if(default_deconstruction_crowbar(user, attacking_item))
		return TRUE
	else if(default_part_replacement(user, attacking_item))
		return TRUE

/obj/structure/machinery/cell_charger/attack_hand(mob/user)
	if(..())
		return TRUE
	return handle_charger_interaction(user)

/obj/structure/machinery/cell_charger/proc/handle_charger_interaction(mob/user)
	if(charging)
		user.put_in_hands(charging, TRUE)
		charging.add_fingerprint(user)
		charging.update_icon()
		user.visible_message("[user] removes \the [charging.name] from \the [src].", "You remove \the [charging.name] from \the [src].")

		charging = null
		update_icon()

	return TRUE

/obj/structure/machinery/cell_charger/attack_ai(mob/user)
	if(isrobot(user) && charging) // Borgs can remove the cell if they are near enough
		user.put_in_hands(charging, TRUE)
		charging.update_icon()
		user.visible_message("[user] removes \the [charging.name] from \the [src].", "You remove \the [charging.name] from \the [src].")

		charging = null
		charge_level = -1
		update_icon()

/obj/structure/machinery/cell_charger/emp_act(severity)
	. = ..()

	if(INOPERABLE(src))
		return
	if(charging)
		charging.emp_act(severity)

/obj/structure/machinery/cell_charger/power_change()
	if(..() && charging && anchored)
		if(INOPERABLE(src))
			STOP_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		else
			START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

/obj/structure/machinery/cell_charger/process()
	if(INOPERABLE(src) || !anchored)
		update_use_power(POWER_USE_OFF)
		update_icon()
		return PROCESS_KILL

	if (charging && !charging.fully_charged())
		if(use_power < POWER_USE_ACTIVE)
			update_use_power(POWER_USE_ACTIVE)
		charging.give(active_power_usage * CELLRATE * charging_efficiency)
		update_icon()
	else
		update_use_power(POWER_USE_IDLE)
		update_icon()
		if(charging)
			ping()
		return PROCESS_KILL

/obj/structure/machinery/cell_charger/rack
	name = "cell charger rack"
	desc = "A large rack capable of storing and charging power cells, mech power cores, and computer batteries, either one at a time or all at once."
	icon = 'icons/obj/power.dmi'
	icon_state = "cellcharger"
	density = TRUE
	component_types = list(
		/obj/item/circuitboard/cell_charger/rack,
		/obj/item/stock_parts/capacitor = 2
	)

	/// Maximum number of cells which can be stored in the rack.
	var/max_cells = 10
	/// How charging power is distributed, either CELL_RACK_SEQUENTIAL or CELL_RACK_SIMULTANEOUS.
	var/charge_mode = CELL_RACK_SEQUENTIAL
	/// The battery shown in each slot of the sprite, so that batteries stay put when others are removed.
	var/list/battery_slots = new /list(10)
	/// Pixel offset of each slot, in the same order as battery_slots.
	var/static/list/slot_offsets = list(
		list(-11, 9), list(-4, 9),
		list(-11, 4), list(-4, 4),
		list(-11, -1), list(-4, -1),
		list(-11, -6), list(-4, -6),
		list(-11, -11), list(-4, -11)
	)

/obj/structure/machinery/cell_charger/rack/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	. = ..()
	if(!get_stored_cell(arrived))
		return
	var/free_slot = battery_slots.Find(null)
	if(free_slot)
		battery_slots[free_slot] = arrived
		queue_icon_update()

/obj/structure/machinery/cell_charger/rack/Exited(atom/movable/gone, direction)
	. = ..()
	var/slot = battery_slots.Find(gone)
	if(slot)
		battery_slots[slot] = null
		queue_icon_update()

/// Whether any stored cell needs charge but cannot take it.
/obj/structure/machinery/cell_charger/rack/proc/has_faulty_cell()
	for(var/obj/item/battery_item in contents)
		var/obj/item/cell/cell = get_stored_cell(battery_item)
		if(cell && !can_charge_cell(cell) && (QDELETED(cell) || !cell.fully_charged()))
			return TRUE
	return FALSE

/obj/structure/machinery/cell_charger/rack/update_icon()
	ClearOverlays()
	update_emissive_block()

	var/powered_on = !INOPERABLE(src) && anchored

	for(var/slot in 1 to length(battery_slots))
		if(!battery_slots[slot])
			continue
		var/list/offset = slot_offsets[slot]
		add_slot_overlay(mutable_appearance(icon, "charger_cell"), offset)
		if(!powered_on)
			continue

		// Green once full, red while charging, and unlit while waiting or unable to charge.
		var/obj/item/cell/cell = get_stored_cell(battery_slots[slot])
		var/indicator_color
		if(cell.fully_charged())
			indicator_color = COLOR_BRIGHT_GREEN
		else if(can_charge_cell(cell) && (charge_mode == CELL_RACK_SIMULTANEOUS || cell == charging))
			indicator_color = COLOR_RED_LIGHT
		else
			continue

		var/mutable_appearance/indicator = mutable_appearance(icon, "charger_indicator", appearance_flags = RESET_COLOR)
		indicator.color = indicator_color
		add_slot_overlay(indicator, offset)
		add_slot_overlay(emissive_appearance(icon, "charger_indicator", src), offset)

	// An open maintenance panel switches the screen off.
	if(panel_open)
		AddOverlays(mutable_appearance(icon, "charger_panel"))
		return

	var/screen_state
	if(stat & NOPOWER || !anchored)
		return
	else if((stat & BROKEN) || has_faulty_cell())
		screen_state = "cscreen_error"
	else if(length(get_charge_queue()))
		screen_state = "cscreen_charge"
	else if(cell_count())
		screen_state = "cscreen_ready"
	else
		screen_state = "cscreen_standby"
	AddOverlays(mutable_appearance(icon, screen_state))
	AddOverlays(emissive_appearance(icon, screen_state, src))

/// Adds an overlay shifted into one of the rack's battery slots.
/obj/structure/machinery/cell_charger/rack/proc/add_slot_overlay(mutable_appearance/overlay, list/offset)
	// Keep cells and indicators in front of the rack when SIDE_MAP sorts by depth.
	overlay.pixel_w = offset[1]
	overlay.pixel_z = offset[2]
	AddOverlays(overlay)

/obj/structure/machinery/cell_charger/rack/Destroy()
	// Stored batteries survive the destruction of the rack.
	var/turf/drop_turf = get_turf(src)
	if(drop_turf)
		for(var/obj/item/battery_item in contents)
			if(get_stored_cell(battery_item))
				battery_item.forceMove(drop_turf)
	charging = null
	return ..()

/obj/structure/machinery/cell_charger/rack/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "It can charge batteries one at a time, or split its power between all of them at once."
	. += "Using a container holding batteries, such as a power cell backpack, on it will load as many as will fit."

/obj/structure/machinery/cell_charger/rack/feedback_hints(mob/user, distance, is_adjacent)
	. = list()
	if(distance > 3)
		return

	. += "It contains [cell_count()] of a maximum of [max_cells] batteries."
	. += "It is set to [charge_mode] charging."
	if(charging && !INOPERABLE(src) && anchored)
		if(charge_mode == CELL_RACK_SIMULTANEOUS)
			. += "It is currently charging [length(get_charge_queue())] batteries."
		else
			. += "It is currently charging \the [charging]. Current charge: [charging.percent()]%."

/obj/structure/machinery/cell_charger/rack/proc/get_stored_cell(obj/item/battery_item)
	if(istype(battery_item, /obj/item/cell) || istype(battery_item, /obj/item/computer_hardware/battery_module))
		return battery_item.get_cell()

/obj/structure/machinery/cell_charger/rack/proc/is_cell_stored(obj/item/cell/cell)
	for(var/obj/item/battery_item in contents)
		if(get_stored_cell(battery_item) == cell)
			return TRUE
	return FALSE

/// Whether charging this cell would do anything. An empty rigged cell never takes charge, and would otherwise stall the rack.
/obj/structure/machinery/cell_charger/rack/proc/can_charge_cell(obj/item/cell/cell)
	if(QDELETED(cell) || cell.fully_charged())
		return FALSE
	return !(cell.rigged && cell.charge <= 0)

/obj/structure/machinery/cell_charger/rack/proc/select_charging_cell()
	if(charging && is_cell_stored(charging) && can_charge_cell(charging))
		return charging

	charging = null
	for(var/obj/item/battery_item in contents)
		var/obj/item/cell/cell = get_stored_cell(battery_item)
		if(cell && can_charge_cell(cell))
			charging = cell
			break
	return charging

/// Returns every cell still needing charge, in the order in which they will finish.
/obj/structure/machinery/cell_charger/rack/proc/get_charge_queue()
	var/list/queue = list()
	for(var/obj/item/battery_item in contents)
		var/obj/item/cell/cell = get_stored_cell(battery_item)
		if(cell && can_charge_cell(cell))
			queue += cell

	if(charge_mode == CELL_RACK_SIMULTANEOUS)
		sortTim(queue, GLOBAL_PROC_REF(cmp_cell_missing_charge_asc))
	else if(charging in queue)
		queue -= charging
		queue.Insert(1, charging)
	return queue

/obj/structure/machinery/cell_charger/rack/proc/get_charge_per_tick()
	return active_power_usage * CELLRATE * charging_efficiency

/// Splits one tick of charge evenly between all unfinished cells.
/obj/structure/machinery/cell_charger/rack/proc/charge_simultaneously()
	var/list/queue = get_charge_queue()
	var/budget = get_charge_per_tick()
	var/cells_left = length(queue)
	// The queue is sorted by missing charge, so whatever a nearly full cell can't take rolls over to the rest.
	for(var/obj/item/cell/cell as anything in queue)
		budget -= cell.give(budget / cells_left)
		cells_left--

/obj/structure/machinery/cell_charger/rack/proc/cell_count()
	var/count = 0
	for(var/obj/item/battery_item in contents)
		if(get_stored_cell(battery_item))
			count++
	return count

/// Re-evaluates what needs charging after the rack's contents or settings change.
/obj/structure/machinery/cell_charger/rack/proc/restart_charging()
	select_charging_cell()
	update_icon()
	if(charging && anchored && !INOPERABLE(src))
		START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

/// Checks whether the rack can currently accept a battery, telling the user why if not.
/obj/structure/machinery/cell_charger/rack/proc/can_load(mob/user)
	if(!anchored)
		balloon_alert(user, "secure the rack first!")
		return FALSE
	if(panel_open)
		balloon_alert(user, "close the maintenance panel!")
		return FALSE
	if(cell_count() >= max_cells)
		balloon_alert(user, "no more room!")
		return FALSE
	return TRUE

/// Moves as many batteries as will fit from a storage item into the rack. Returns FALSE if it held none.
/obj/structure/machinery/cell_charger/rack/proc/load_from_storage(obj/item/storage/container, mob/user)
	var/list/batteries = list()
	for(var/obj/item/battery_item in container.contents)
		if(get_stored_cell(battery_item))
			batteries += battery_item

	if(!length(batteries))
		return FALSE
	if(!can_load(user))
		return TRUE

	var/loaded = 0
	var/free_slots = max_cells - cell_count()
	for(var/obj/item/battery_item as anything in batteries)
		if(loaded >= free_slots)
			break
		if(container.remove_from_storage(battery_item, src))
			loaded++

	user.visible_message("[user] loads batteries from \the [container] into \the [src].", "You load [loaded] batter[loaded == 1 ? "y" : "ies"] from \the [container] into \the [src].")
	restart_charging()
	return TRUE

/// Removes a stored battery and hands it to the user. Callers are expected to call restart_charging() afterwards.
/obj/structure/machinery/cell_charger/rack/proc/eject_battery(obj/item/battery_item, mob/user)
	var/obj/item/cell/cell = get_stored_cell(battery_item)
	if(cell == charging)
		charging = null
	cell.update_icon()
	user.put_in_hands(battery_item, TRUE)
	battery_item.add_fingerprint(user)

/obj/structure/machinery/cell_charger/rack/attackby(obj/item/attacking_item, mob/user)
	if(stat & BROKEN)
		return TRUE

	if(get_stored_cell(attacking_item))
		if(!can_load(user))
			return TRUE

		user.drop_from_inventory(attacking_item, src)
		user.visible_message("[user] inserts \the [attacking_item] into \the [src].", "You insert \the [attacking_item] into \the [src].")
		restart_charging()
		return TRUE

	// Part replacers are left alone so they can still upgrade the rack.
	if(istype(attacking_item, /obj/item/storage) && !istype(attacking_item, /obj/item/storage/part_replacer))
		if(load_from_storage(attacking_item, user))
			return TRUE

	if(cell_count())
		balloon_alert(user, "remove the stored batteries first!")
		return TRUE

	. = ..()
	// Securing or unsecuring the rack turns its screen on or off.
	if(!QDELETED(src))
		update_icon()

/obj/structure/machinery/cell_charger/rack/handle_charger_interaction(mob/user)
	ui_interact(user)
	return TRUE

/obj/structure/machinery/cell_charger/rack/attack_ai(mob/user)
	if(ai_can_interact(user))
		ui_interact(user)

/obj/structure/machinery/cell_charger/rack/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "CellChargerRack", name, 480, 600)
		ui.open()

/obj/structure/machinery/cell_charger/rack/ui_data(mob/user)
	var/list/data = list()
	var/list/cells = list()
	var/operational = !INOPERABLE(src) && anchored
	var/simultaneous = charge_mode == CELL_RACK_SIMULTANEOUS
	var/charge_per_tick = get_charge_per_tick()
	var/tick_seconds = SSmachinery.wait / 10
	var/list/queue = get_charge_queue()

	// Seconds until each queued cell is full.
	var/list/etas = list()
	if(charge_per_tick > 0)
		var/ticks = 0
		var/missing_before = 0
		var/cells_left = length(queue)
		for(var/obj/item/cell/cell as anything in queue)
			var/missing = cell.maxcharge - cell.charge
			if(simultaneous)
				// Every cell still queued gains as much as this one before it finishes.
				ticks = CEILING((missing_before + missing * cells_left) / charge_per_tick, 1)
				missing_before += missing
				cells_left--
			else
				ticks += CEILING(missing / charge_per_tick, 1)
			etas[cell] = ticks * tick_seconds

	var/faulty_count = 0
	for(var/obj/item/battery_item in contents)
		var/obj/item/cell/cell = get_stored_cell(battery_item)
		if(!cell)
			continue
		var/queued = (cell in queue)
		var/faulty = !queued && !cell.fully_charged()
		if(faulty)
			faulty_count++

		cells.Add(list(list(
			"name" = battery_item.name,
			"charge" = round(cell.percent(), 0.1),
			"capacity" = cell.maxcharge,
			"eta" = queued ? etas[cell] : 0,
			"charging" = operational && queued && (simultaneous || cell == charging),
			"full" = cell.fully_charged(),
			"faulty" = faulty,
			"can_prioritize" = !simultaneous && queued && cell != queue[1],
			"ref" = REF(battery_item)
		)))

	data["cells"] = cells
	data["max_cells"] = max_cells
	data["mode"] = charge_mode
	data["operational"] = operational
	data["faulty_count"] = faulty_count
	data["next_full_eta"] = length(queue) ? etas[queue[1]] : 0
	data["all_cells_eta"] = length(queue) ? etas[queue[length(queue)]] : 0
	return data

/obj/structure/machinery/cell_charger/rack/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("set_mode")
			var/new_mode = params["mode"]
			if(new_mode != CELL_RACK_SEQUENTIAL && new_mode != CELL_RACK_SIMULTANEOUS)
				return
			charge_mode = new_mode
			restart_charging()
			return TRUE

		if("prioritize")
			var/obj/item/battery_item = locate(params["ref"]) in contents
			var/obj/item/cell/cell = get_stored_cell(battery_item)
			if(!cell || !can_charge_cell(cell))
				return
			charging = cell
			restart_charging()
			return TRUE

		if("eject")
			var/obj/item/battery_item = locate(params["ref"]) in contents
			if(!get_stored_cell(battery_item))
				return
			eject_battery(battery_item, ui.user)
			restart_charging()
			return TRUE

		if("eject_charged", "eject_all")
			for(var/obj/item/battery_item in contents)
				var/obj/item/cell/cell = get_stored_cell(battery_item)
				if(!cell)
					continue
				if(action == "eject_charged" && !cell.fully_charged())
					continue
				eject_battery(battery_item, ui.user)
			restart_charging()
			return TRUE

/obj/structure/machinery/cell_charger/rack/emp_act(severity)
	// The parent only hits the charging cell while operable, so only skip it here in that case.
	var/obj/item/cell/hit_by_parent = INOPERABLE(src) ? null : charging
	. = ..()
	for(var/obj/item/battery_item in contents)
		var/obj/item/cell/cell = get_stored_cell(battery_item)
		if(cell && cell != hit_by_parent)
			cell.emp_act(severity)
	// Drained cells need charging again, and their indicators updating.
	restart_charging()

/obj/structure/machinery/cell_charger/rack/power_change()
	. = ..()
	select_charging_cell()
	if(charging && anchored && !INOPERABLE(src))
		START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

/obj/structure/machinery/cell_charger/rack/process()
	if(INOPERABLE(src) || !anchored)
		update_use_power(POWER_USE_OFF)
		update_icon()
		return PROCESS_KILL

	if(!select_charging_cell())
		update_use_power(POWER_USE_IDLE)
		update_icon()
		return PROCESS_KILL

	update_use_power(POWER_USE_ACTIVE)
	if(charge_mode == CELL_RACK_SIMULTANEOUS)
		charge_simultaneously()
	else
		charging.give(get_charge_per_tick())

	if(!select_charging_cell())
		update_use_power(POWER_USE_IDLE)
		ping()
		update_icon()
		return PROCESS_KILL
	update_icon()

/// Sorts power cells by how much charge they are missing, least first.
/proc/cmp_cell_missing_charge_asc(obj/item/cell/first, obj/item/cell/second)
	return (first.maxcharge - first.charge) - (second.maxcharge - second.charge)

#undef CELL_RACK_SEQUENTIAL
#undef CELL_RACK_SIMULTANEOUS
