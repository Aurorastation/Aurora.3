/obj/structure/machinery/supply_console
	name = "pod control computer"
	desc = "A control computer for a nearby pod dock or landing platform."
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "receiver"
	anchored = TRUE
	density = TRUE
	interact_offline = TRUE

	var/obj/structure/machinery/supply_endpoint/linked_pad
	var/obj/structure/machinery/rotating_alarm/supply_console/landing_alarm
	var/obj/item/tank/fuel_tank
	var/delayed_launch = FALSE
	var/automatically_named_horizon = FALSE

/obj/structure/machinery/supply_console/Initialize(mapload, d = 0)
	. = ..()
	fuel_tank = new /obj/item/tank/hydrogen(src)
	landing_alarm = new(src)
	vis_contents += landing_alarm
	update_icon()

/obj/structure/machinery/supply_console/LateInitialize()
	. = ..()
	auto_link_pad()

/obj/structure/machinery/supply_console/proc/auto_link_pad()
	if(linked_pad)
		return FALSE
	var/obj/structure/machinery/supply_endpoint/pad = locate() in get_step(src, turn(dir, -135))
	if(pad && !pad.linked_console && link_to_pad(pad))
		return TRUE
	var/obj/structure/machinery/supply_endpoint/receiver/horizon/nearest
	var/nearest_distance
	for(var/obj/structure/machinery/supply_endpoint/receiver/horizon/hub in GLOB.supply_receivers)
		if(hub.linked_console || !pad_in_range(hub))
			continue
		var/distance = hub.get_console_distance(src)
		if(!nearest || distance < nearest_distance)
			nearest = hub
			nearest_distance = distance
	return nearest ? link_to_pad(nearest) : FALSE

/obj/structure/machinery/supply_console/Destroy()
	get_available_fuel()
	unlink_pad()
	QDEL_NULL(landing_alarm)
	if(fuel_tank && !QDELETED(fuel_tank) && get_turf(src))
		fuel_tank.forceMove(get_turf(src))
		fuel_tank = null
	else
		QDEL_NULL(fuel_tank)
	return ..()

/obj/structure/machinery/supply_console/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "The installed tank supplies hydrogen or phoron to docked pods. Use Refuel Pod to fill the selected bay's pod, or Eject Tank to replace the tank."
	. += "Each flight consumes one mol of hydrogen or half a mol of phoron. A pod must use a single fuel type and be empty before switching. Outbound pad transfers reserve fuel for two flights; one-way deliveries require one flight."

/obj/structure/machinery/supply_console/proc/get_available_fuel(gas_type)
	if(!fuel_tank || QDELETED(fuel_tank) || fuel_tank.loc != src)
		fuel_tank = null
		return 0
	if(!fuel_tank.air_contents)
		return 0
	if(gas_type)
		return fuel_tank.air_contents.get_gas(gas_type)
	return fuel_tank.air_contents.get_gas(GAS_HYDROGEN) + fuel_tank.air_contents.get_gas(GAS_PHORON)

/obj/structure/machinery/supply_console/proc/insert_fuel_tank(obj/item/tank/tank, mob/user)
	get_available_fuel()
	if(fuel_tank)
		to_chat(user, SPAN_WARNING("Eject the installed fuel tank through the computer first."))
		return FALSE
	if(!istype(tank) || QDELETED(tank) || !user || user.incapacitated() || user.restrained() || !Adjacent(user))
		return FALSE
	if(!tank.air_contents || tank.air_contents.get_gas(GAS_HYDROGEN) + tank.air_contents.get_gas(GAS_PHORON) <= 0)
		to_chat(user, SPAN_WARNING("The pod fuel system requires a tank containing hydrogen or phoron."))
		return FALSE
	if(!user.unEquip(tank, target = src) || tank.loc != src)
		return FALSE
	fuel_tank = tank
	to_chat(user, SPAN_NOTICE("You install [tank] in [src]."))
	return TRUE

/obj/structure/machinery/supply_console/proc/eject_fuel_tank(mob/user)
	get_available_fuel()
	if(!fuel_tank || !get_turf(src))
		return FALSE
	var/obj/item/tank/tank = fuel_tank
	if(!tank.forceMove(get_turf(src)))
		return FALSE
	fuel_tank = null
	if(user && Adjacent(user))
		user.put_in_hands(tank)
	to_chat(user, SPAN_NOTICE("You eject [tank] from [src]."))
	return TRUE

/obj/structure/machinery/supply_console/proc/refuel_pod(obj/structure/machinery/supply_endpoint/pad, mob/user)
	if(!is_operational() || !controls_pad(pad) || !pad.is_operational() || pad.busy)
		return FALSE
	var/obj/structure/supply_pod/pod = pad.get_assigned_pod()
	if(!pod || QDELETED(pod) || !pod.is_docked_at(pad))
		to_chat(user, SPAN_WARNING("A pod must be docked at the selected bay before it can be refueled."))
		return FALSE
	var/space = max(SUPPLY_POD_FUEL_CAPACITY - pod.get_fuel_amount(), 0)
	if(pod.has_mixed_fuel())
		to_chat(user, SPAN_WARNING("[pod] already contains incompatible mixed fuels."))
		return FALSE
	// Retain the current propellant. Empty pods prefer phoron if the tank offers both.
	var/fuel_type = GAS_HYDROGEN
	if(pod.phoron_fuel > 0 || (pod.fuel <= 0 && get_available_fuel(GAS_PHORON) > 0))
		fuel_type = GAS_PHORON
	var/transferred = min(get_available_fuel(fuel_type), space)
	if(transferred <= 0)
		to_chat(user, SPAN_WARNING("The pod is already full, or the computer has no compatible fuel. A pod must be empty before switching fuel types."))
		return FALSE
	fuel_tank.air_contents.adjust_gas(fuel_type, -transferred)
	START_PROCESSING(SSprocessing, fuel_tank)
	fuel_tank.update_gauge()
	if(fuel_type == GAS_PHORON)
		pod.phoron_fuel += transferred
	else
		pod.fuel += transferred
	var/fuel_name = fuel_type == GAS_PHORON ? "phoron" : "hydrogen"
	to_chat(user, SPAN_NOTICE("You transfer [round(transferred, 0.01)] mol of [fuel_name] to [pod]. Its reserve now provides [round(pod.get_remaining_flights(), 0.01)] flight\s."))
	return TRUE

/obj/structure/machinery/supply_console/powered(chan = -1, area/check_area = null)
	// Unlinked computers can be configured offline; planetside pads supply their own power.
	if(!linked_pad || !linked_pad.requires_external_power)
		return TRUE
	return ..()

/obj/structure/machinery/supply_console/power_change()
	. = ..()
	update_icon()

/obj/structure/machinery/supply_console/update_icon()
	ClearOverlays()
	var/active = is_operational() && linked_pad && !QDELETED(linked_pad) && linked_pad.is_operational()
	if(active)
		AddOverlays(image('icons/obj/machinery/telecomms.dmi', "hub_lights"))
		AddOverlays(emissive_appearance('icons/obj/machinery/telecomms.dmi', "hub_lights", src))
	var/warn_pod = active && (linked_pad.has_incoming_pod() || linked_pad.has_scheduled_departure())
	if(landing_alarm && landing_alarm.on != !!warn_pod)
		landing_alarm.toggle_state()

/obj/structure/machinery/supply_console/proc/is_operational()
	return !QDELETED(src) && !(stat & (BROKEN|NOPOWER))

/obj/structure/machinery/supply_console/proc/pad_in_range(obj/structure/machinery/supply_endpoint/pad)
	return istype(pad) && !QDELETED(pad) && isturf(loc) && isturf(pad.loc) && z == pad.z && pad.get_console_distance(src) <= pad.console_link_range

/obj/structure/machinery/supply_console/proc/controls_pad(obj/structure/machinery/supply_endpoint/pad)
	return has_linked_pad() && (pad in linked_pad.get_controlled_pads()) && pad.linked_console == src

/obj/structure/machinery/supply_console/proc/has_linked_pad()
	if(pad_in_range(linked_pad) && linked_pad.linked_console == src)
		return TRUE
	if(linked_pad)
		unlink_pad()
	return FALSE

/obj/structure/machinery/supply_console/proc/link_to_pad(obj/structure/machinery/supply_endpoint/pad, mob/user)
	if(istype(pad))
		pad = pad.get_console_anchor()
	if(!pad_in_range(pad))
		to_chat(user, SPAN_WARNING("The supply pad is outside this computer's connection range."))
		return FALSE
	if(has_linked_pad() && linked_pad != pad)
		to_chat(user, SPAN_WARNING("This computer is already linked to a supply pad."))
		return FALSE
	if(pad.linked_console && pad.linked_console != src && pad.linked_console.has_linked_pad())
		to_chat(user, SPAN_WARNING("That pad already has a linked computer."))
		return FALSE

	linked_pad = pad
	if(istype(pad, /obj/structure/machinery/supply_endpoint/receiver/horizon) && name == initial(name))
		name = "Horizon pod control"
		automatically_named_horizon = TRUE
	for(var/obj/structure/machinery/supply_endpoint/bay in pad.get_controlled_pads())
		bay.linked_console = src
	power_change()
	return TRUE

/obj/structure/machinery/supply_console/proc/unlink_pad()
	var/obj/structure/machinery/supply_endpoint/old_pad = linked_pad
	linked_pad = null
	if(automatically_named_horizon)
		if(name == "Horizon pod control")
			name = initial(name)
		automatically_named_horizon = FALSE
	if(old_pad)
		for(var/obj/structure/machinery/supply_endpoint/bay in old_pad.get_controlled_pads())
			var/obj/structure/supply_pod/pod = bay.get_assigned_pod()
			if(pod?.scheduled_console == src)
				pod.cancel_scheduled_launch()
			if(bay.linked_console == src)
				bay.linked_console = null
	power_change()
	return old_pad

/obj/structure/machinery/supply_console/proc/schedule_launch(obj/structure/machinery/supply_endpoint/origin, action, list/params, mob/user)
	if(!origin || QDELETED(origin))
		return FALSE
	var/obj/structure/supply_pod/pod = origin.get_assigned_pod()
	var/obj/structure/machinery/supply_endpoint/receiver/receiver = pod?.owning_receiver
	if(!pod || !receiver || !controls_pad(origin) || pod.pod_state != SUPPLY_POD_DOCKED || pod.current_endpoint != origin)
		return FALSE
	if(action == "drop")
		var/atom/drop_target = locate(params["ref"])
		if(origin != receiver || !receiver.is_valid_drop_target(drop_target))
			return FALSE
		return pod.schedule_launch(src, origin, null, drop_target, user)
	var/obj/structure/machinery/supply_endpoint/destination
	if(origin == receiver)
		var/obj/structure/machinery/supply_endpoint/receiver/horizon/controller = receiver.get_connection_receiver()
		if(istype(controller))
			destination = locate(params["ref"])
			if(!controller.reserve_platform(receiver, destination, user))
				return FALSE
		else
			destination = receiver.linked_endpoint
	else
		destination = receiver
	if(!destination || !origin.has_valid_connection(destination))
		if(origin == receiver)
			receiver.release_pod_route(pod)
		return FALSE
	if(!pod.schedule_launch(src, origin, destination, null, user))
		if(origin == receiver)
			receiver.release_pod_route(pod)
		return FALSE
	return TRUE

/obj/structure/machinery/supply_console/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	ui_interact(user)
	return TRUE

/obj/structure/machinery/supply_console/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/tank))
		insert_fuel_tank(attacking_item, user)
		return TRUE
	if(is_operational() && has_linked_pad() && istype(linked_pad, /obj/structure/machinery/supply_endpoint/receiver))
		var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_pad
		if(receiver.insert_metal(attacking_item, user))
			return TRUE
	return ..()

/obj/structure/machinery/supply_console/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SupplyEndpoint", name, 520, 520)
		ui.open()

/obj/structure/machinery/supply_console/ui_data(mob/user)
	var/pad_linked = has_linked_pad()
	var/list/data = pad_linked ? linked_pad.get_control_data(user) : list()
	data["pad_linked"] = pad_linked
	data["pad_name"] = linked_pad?.name
	data["computer_operational"] = is_operational()
	data["computer_name"] = name
	data["delayed_launch"] = delayed_launch
	data["fuel_available"] = get_available_fuel()
	data["fuel_hydrogen"] = get_available_fuel(GAS_HYDROGEN)
	data["fuel_phoron"] = get_available_fuel(GAS_PHORON)
	data["fuel_tank"] = fuel_tank?.name
	data["fuel_per_flight"] = SUPPLY_POD_FUEL_PER_FLIGHT
	data["phoron_per_flight"] = SUPPLY_POD_PHORON_PER_FLIGHT
	data["operational"] = is_operational() && pad_linked && linked_pad.is_operational()
	if(pad_linked)
		data["any_bay_busy"] = linked_pad.any_bay_busy()
		var/list/bays = linked_pad.get_controlled_pads()
		if(length(bays) > 1)
			data["bays"] = list()
			for(var/obj/structure/machinery/supply_endpoint/bay in bays)
				var/list/bay_data = bay.get_control_data(user)
				bay_data["pad_name"] = bay.name
				bay_data["operational"] = is_operational() && bay.is_operational()
				data["bays"] += list(bay_data)
	data["pads"] = list()
	if(!pad_linked)
		for(var/obj/structure/machinery/supply_endpoint/pad in (GLOB.supply_receivers + GLOB.supply_platforms))
			if(pad.get_console_anchor() != pad || !pad_in_range(pad))
				continue
			if(pad.linked_console && pad.linked_console.has_linked_pad())
				continue
			data["pads"] += list(list(
				"name" = pad.name,
				"network_id" = pad.network_id,
				"ref" = REF(pad)
			))
	return data

/obj/structure/machinery/supply_console/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!is_operational())
		return
	if(action == "eject_fuel_tank")
		return eject_fuel_tank(ui.user)
	if(action == "toggle_launch_delay")
		delayed_launch = !delayed_launch
		return TRUE

	if(action == "link_pad")
		var/obj/structure/machinery/supply_endpoint/pad = locate(params["ref"])
		return link_to_pad(pad, ui.user)
	if(!has_linked_pad())
		return
	if(action == "disconnect_platform" && istype(linked_pad, /obj/structure/machinery/supply_endpoint/receiver/horizon))
		var/obj/structure/machinery/supply_endpoint/receiver/horizon/receiver = linked_pad
		return receiver.disconnect_platform(locate(params["ref"]), ui.user)
	if(action == "unlink_pad")
		if(linked_pad.any_bay_busy())
			to_chat(ui.user, SPAN_WARNING("The computer cannot be unlinked while the pad is busy."))
			return TRUE
		unlink_pad()
		return TRUE
	var/obj/structure/machinery/supply_endpoint/target = linked_pad.get_control_target(params)
	if(action == "cancel_launch")
		var/obj/structure/supply_pod/pod = target?.get_assigned_pod()
		if(pod?.scheduled_console == src && pod.scheduled_origin == target)
			return pod.cancel_scheduled_launch()
		return FALSE
	if(!target || target.busy || !target.is_operational())
		return
	if(delayed_launch && (action == "send" || action == "drop"))
		return schedule_launch(target, action, params, ui.user)
	if(action == "refuel")
		return refuel_pod(target, ui.user)
	return target.handle_control_action(action, params, ui.user)

/// A console-mounted beacon, powered by the same supply as its computer.
/obj/structure/machinery/rotating_alarm/supply_console
	name = "supply pod warning beacon"
	desc = "A rotating amber light warning of incoming pods and scheduled launches."
	dir = NORTH
	use_power = POWER_USE_OFF
	density = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_HUMAN_LAYER

/obj/structure/machinery/rotating_alarm/supply_console/set_dir(ndir)
	. = ..()
	// Mounted on the computer rather than offset for a wall.
	pixel_x = 0
	pixel_y = 13
