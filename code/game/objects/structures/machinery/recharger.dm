/obj/structure/machinery/recharger
	name = "recharger"
	desc = "Useful for recharging electronic devices."
	icon = 'icons/obj/machinery/recharger.dmi'
	icon_state = "recharger_off"
	anchored = 1
	idle_power_usage = 6
	active_power_usage = 50 KILO WATTS
	pass_flags = PASSTABLE
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED
	var/charging_efficiency = 1
	var/charging_efficiency_per_capacitor = 0.1
	var/charging_speed_per_capacitor = 25 KILO WATTS
	component_types = list(
		/obj/item/circuitboard/recharger,
		/obj/item/stock_parts/capacitor = 2
	)
	/// Entropy. The charge put into the cell is multiplied by this
	var/obj/item/charging

	var/list/allowed_devices = list(
		/obj/item/gun/energy,
		/obj/item/melee/baton,
		/obj/item/cell,
		/obj/item/modular_computer,
		/obj/item/computer_hardware/battery_module,
		/obj/item/flashlight,
		/obj/item/clothing/mask/smokable/ecig,
		/obj/item/inductive_charger/handheld,
		/obj/item/auto_cpr,
		/obj/item/personal_shield,
		/obj/item/electronic_assembly,
		/obj/item/radio,
		/obj/item/gps,
		/obj/item/geiger,
		/obj/item/ore_detector,
		/obj/item/healthanalyzer,
		/obj/item/analyzer,
		/obj/item/robotanalyzer,
		/obj/item/depth_scanner,
		/obj/item/ano_scanner
	)
	var/icon_state_charged = "recharger100"
	var/icon_state_charging = "recharger"
	var/icon_state_idle = "recharger_empty"
	var/portable = 1
	var/list/chargebars

/obj/structure/machinery/recharger/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "This device can recharge power cells, various handheld computers, energy weapons and stun batons, flashlights, radios, GPS units, portable scanners and detectors, ecigarettes, handheld inductive chargers, and more."

/obj/structure/machinery/recharger/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "It [anchored ? "is" : "could be"] anchored to the floor with some <b>bolts</b>."
	. += "Its maintenance panel is [panel_open ? "open and it can be modified with a part exchanger[portable ? " or deconstructed with a crowbar" : "."]" : "closed. It could be opened with a screwdriver."]"

/obj/structure/machinery/recharger/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	var/charging_power_kw = round(active_power_usage / 1000, 0.1)
	. += "Uses a dedicated power supply to deliver <b>[charging_power_kw] kW</b> when in use."
	. += "There is [charging ? "\a [charging]" : "nothing"] in [src]."
	if (charging && distance <= 3)
		var/obj/item/cell/C = charging.get_cell()
		if (istype(C) && user.client && (!user.progressbars || !user.progressbars[src]))
			var/datum/progressbar/progbar = new(user, C.maxcharge, src)
			progbar.update(C.charge)
			LAZYADD(chargebars, progbar)
			chargebars[progbar] = addtimer(CALLBACK(src, PROC_REF(remove_bar), progbar, null), 3 SECONDS, TIMER_UNIQUE | TIMER_STOPPABLE)

/obj/structure/machinery/recharger/proc/remove_bar(datum/progressbar/bar, timerid)
	if (!timerid || deltimer(timerid))
		LAZYREMOVE(chargebars, bar)
		qdel(bar)

/obj/structure/machinery/recharger/RefreshParts()
	..()

	var/cap_rating = 0
	for(var/obj/item/stock_parts/P in component_parts)
		if(iscapacitor(P))
			cap_rating += P.rating

	charging_efficiency += cap_rating * charging_efficiency_per_capacitor
	active_power_usage = cap_rating * charging_speed_per_capacitor

/obj/structure/machinery/recharger/attackby(obj/item/attacking_item, mob/user)
	if(portable && attacking_item.tool_behaviour == TOOL_WRENCH)
		if(charging)
			to_chat(user, SPAN_WARNING("You can't modify \the [src] while it has something charging inside."))
			return TRUE
		anchored = !anchored
		user.visible_message("<b>[user]</b> [anchored ? "attaches" : "detaches"] \the [src].", SPAN_NOTICE("You [anchored ? "attach" : "detach"] \the [src]."))
		attacking_item.play_tool_sound(get_turf(src), 75)
		return TRUE

	if(portable) //We don't want wall chargers to be buildable, they can't be put back on walls if they are deconstructed.
		if(charging && (attacking_item.tool_behaviour == TOOL_SCREWDRIVER || attacking_item.tool_behaviour == TOOL_CROWBAR))
			to_chat(user, SPAN_WARNING("You can't modify \the [src] while it has something charging inside."))
			return TRUE
		else
			if(default_deconstruction_screwdriver(user, attacking_item))
				update_icon()
				return TRUE
			else if(default_deconstruction_crowbar(user, attacking_item))
				return TRUE
			else if(default_part_replacement(user, attacking_item))
				return TRUE

	if (istype(attacking_item, /obj/item/gripper))//Code for allowing cyborgs to use rechargers
		var/obj/item/gripper/Gri = attacking_item
		if (charging)//If there's something in the charger
			if (Gri.grip_item(charging, user))//we attempt to grab it
				charging = null
				update_icon()
			else
				to_chat(user, SPAN_DANGER("Your gripper cannot hold \the [charging]."))
		return TRUE

	if(!attacking_item.dropsafety())
		return TRUE

	if (panel_open)
		to_chat(user, SPAN_WARNING("You can't insert items into \the [src] while the panel is open."))
		return TRUE
	else
		if(is_type_in_list(attacking_item, allowed_devices))
			if(!istype(attacking_item.get_cell(), /obj/item/cell))
				if (attacking_item.charge_failure_message)
					to_chat(user, SPAN_WARNING("\The [attacking_item][attacking_item.charge_failure_message]"))
				return TRUE
			if(charging)
				to_chat(user, SPAN_WARNING("\A [charging] is already charging here."))
				return TRUE
			// Checks to make sure he's not in space doing it, and that the area got proper power.
			if(!powered())
				to_chat(user, SPAN_WARNING("\The [name] blinks red as you try to insert the item!"))
				return TRUE

			user.drop_from_inventory(attacking_item,src)
			charging = attacking_item
			update_icon()
			return TRUE

/obj/structure/machinery/recharger/attack_hand(mob/user as mob)
	. = ..()
	if(istype(user,/mob/living/silicon))
		return

	add_fingerprint(user)

	if(charging)
		charging.update_icon()
		user.put_in_hands(charging)
		charging = null
		if (chargebars)
			for (var/thing in chargebars)
				remove_bar(thing, chargebars[thing])
		update_icon()

/obj/structure/machinery/recharger/process()
	if(stat & (NOPOWER|BROKEN) || !anchored)
		update_use_power(POWER_USE_OFF)
		update_icon()
		return

	if(!charging)
		update_use_power(POWER_USE_IDLE)
	else
		var/obj/item/cell/cell = charging.get_cell()
		if(istype(cell))
			var/obj/item/cell/C = cell
			if(!C.fully_charged())
				C.give(active_power_usage*CELLRATE*charging_efficiency)
				update_use_power(POWER_USE_ACTIVE)
			else
				update_use_power(POWER_USE_IDLE)

			if(chargebars)
				for (var/thing in chargebars)
					var/datum/progressbar/bar = thing
					if (QDELETED(bar))
						LAZYREMOVE(chargebars, bar)
					else
						bar.update(C.charge)

		else if(cell == DEVICE_NO_CELL)
			LOG_DEBUG("recharger: Item [DEBUG_REF(charging)] was in charger, but claims to have no internal cell slot; booting item.")
			charging.forceMove(loc)
			charging.visible_message("\The [charging] falls out of [src].", visible_message_flags = (ismob(charging) ? NONE : LOCAL_MESSAGE))
			charging = null

	update_icon()

/obj/structure/machinery/recharger/emp_act(severity)
	. = ..()

	if(stat & (NOPOWER|BROKEN) || !anchored)
		return

	if(istype(charging,  /obj/item/gun/energy))
		var/obj/item/gun/energy/E = charging
		if(E.power_supply)
			E.power_supply.emp_act(severity)

	else if(istype(charging, /obj/item/melee/baton))
		var/obj/item/melee/baton/B = charging
		if(B.bcell)
			B.bcell.charge = 0

/obj/structure/machinery/recharger/update_icon()
	ClearOverlays()
	if(panel_open)
		AddOverlays(image(icon, "npanel_open", pixel_x = -2, pixel_y = 11))

	if(stat & (NOPOWER|BROKEN) || !anchored)
		icon_state = "recharger_off"
		return

	if(!charging)
		update_use_power(POWER_USE_IDLE)
		icon_state = icon_state_idle
		AddOverlays(emissive_appearance(icon, icon_state_idle + "-e", src))
	else
		var/obj/item/cell/cell = charging.get_cell()
		if(istype(cell))
			var/obj/item/cell/C = cell
			if(!C.fully_charged())
				if(cell.charge / cell.maxcharge * 100 < 20)
					icon_state = icon_state_charging + "0"
				else if(cell.charge / cell.maxcharge * 100 < 40)
					icon_state = icon_state_charging + "20"
				else if(cell.charge / cell.maxcharge * 100 < 60)
					icon_state = icon_state_charging + "40"
				else if(cell.charge / cell.maxcharge * 100 < 80)
					icon_state = icon_state_charging + "60"
				else
					icon_state = icon_state_charging + "80"
				AddOverlays(emissive_appearance(icon, icon_state + "-e", src))
			else
				icon_state = icon_state_charged
				AddOverlays(emissive_appearance(icon, icon_state_charged + "-e", src))

/obj/structure/machinery/recharger/wallcharger
	name = "wall recharger"
	desc = "A heavy duty wall recharger specialized for energy weaponry."
	icon_state = "wrecharger_off"
	active_power_usage = 75 KILO WATTS
	allowed_devices = list(
		/obj/item/gun/energy,
		/obj/item/melee/baton,
		/obj/item/flashlight
	)
	icon_state_charged = "wrecharger100"
	icon_state_charging = "wrecharger"
	icon_state_idle = "wrecharger_empty"
	appearance_flags = TILE_BOUND // prevents people from viewing us through a wall
	portable = FALSE
	component_types = list(
		/obj/item/circuitboard/recharger/wallcharger,
		/obj/item/stock_parts/capacitor = 3
	)

/obj/structure/machinery/recharger/wallcharger/mechanics_hints(mob/user, distance, is_adjacent)
	. = list()
	. += "This device can recharge energy weapons, stun batons, and flashlights."

/// Duplicate of parent proc except with different npanel pixel shifting. Whenever panel placement on objs in normalized, can remove this entire proc.
/obj/structure/machinery/recharger/wallcharger/update_icon()
	ClearOverlays()
	if(panel_open)
		AddOverlays(image(icon, "npanel_open", pixel_x = -1, pixel_y = 12))

	if(stat & (NOPOWER|BROKEN) || !anchored)
		icon_state = "recharger_off"
		return

	if(!charging)
		update_use_power(POWER_USE_IDLE)
		icon_state = icon_state_idle
		AddOverlays(emissive_appearance(icon, icon_state_idle + "-e", src))
	else
		var/obj/item/cell/cell = charging.get_cell()
		if(istype(cell))
			var/obj/item/cell/C = cell
			if(!C.fully_charged())
				if(cell.charge / cell.maxcharge * 100 < 20)
					icon_state = icon_state_charging + "0"
				else if(cell.charge / cell.maxcharge * 100 < 40)
					icon_state = icon_state_charging + "20"
				else if(cell.charge / cell.maxcharge * 100 < 60)
					icon_state = icon_state_charging + "40"
				else if(cell.charge / cell.maxcharge * 100 < 80)
					icon_state = icon_state_charging + "60"
				else
					icon_state = icon_state_charging + "80"
				AddOverlays(emissive_appearance(icon, icon_state + "-e", src))
			else
				icon_state = icon_state_charged
				AddOverlays(emissive_appearance(icon, icon_state_charged + "-e", src))

/obj/structure/machinery/recharger/wallcharger/attackby(obj/item/attacking_item, mob/user)
	if(charging && (attacking_item.tool_behaviour == TOOL_SCREWDRIVER || attacking_item.tool_behaviour == TOOL_CROWBAR))
		to_chat(user, SPAN_WARNING("You can't modify \the [src] while it has something charging inside."))
		return TRUE
	else
		if(default_deconstruction_screwdriver(user, attacking_item))
			update_icon()
			return TRUE
		else if(default_part_replacement(user, attacking_item))
			return TRUE
	. = ..()
