/obj/structure/machinery/supply_console
	name = "supply control computer"
	desc = "A control computer for a nearby cargo transfer pad."
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "receiver"
	anchored = TRUE
	density = TRUE
	interact_offline = TRUE

	var/obj/structure/machinery/supply_endpoint/linked_pad
	var/obj/structure/machinery/rotating_alarm/supply_console/landing_alarm

/obj/structure/machinery/supply_console/Initialize(mapload, d = 0)
	. = ..()
	landing_alarm = new(src)
	vis_contents += landing_alarm
	update_icon()

/obj/structure/machinery/supply_console/LateInitialize()
	. = ..()
	var/obj/structure/machinery/supply_endpoint/pad = locate() in get_step(src, turn(dir, -135))
	if(pad && !pad.linked_console && !linked_pad)
		link_to_pad(pad)

/obj/structure/machinery/supply_console/Destroy()
	unlink_pad()
	QDEL_NULL(landing_alarm)
	return ..()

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
		AddOverlays(emissive_appearance('icons/obj/machinery/telecomms.dmi', "hub_lights"))
	var/obj/structure/supply_pod/pod = active ? linked_pad.get_assigned_pod() : null
	var/warn_landing = pod && pod.arrival_warned && pod.transit_destination == linked_pad
	if(landing_alarm && landing_alarm.on != !!warn_landing)
		landing_alarm.toggle_state()

/obj/structure/machinery/supply_console/proc/is_operational()
	return !QDELETED(src) && !(stat & (BROKEN|NOPOWER))

/obj/structure/machinery/supply_console/proc/pad_in_range(obj/structure/machinery/supply_endpoint/pad)
	return istype(pad) && !QDELETED(pad) && isturf(loc) && isturf(pad.loc) && z == pad.z && get_dist(src, pad) <= 1

/obj/structure/machinery/supply_console/proc/has_linked_pad()
	if(pad_in_range(linked_pad) && linked_pad.linked_console == src)
		return TRUE
	if(linked_pad)
		unlink_pad()
	return FALSE

/obj/structure/machinery/supply_console/proc/link_to_pad(obj/structure/machinery/supply_endpoint/pad, mob/user)
	if(!pad_in_range(pad))
		to_chat(user, SPAN_WARNING("The supply pad must be next to this computer."))
		return FALSE
	if(has_linked_pad() && linked_pad != pad)
		to_chat(user, SPAN_WARNING("This computer is already linked to a supply pad."))
		return FALSE
	if(pad.linked_console && pad.linked_console != src && pad.linked_console.has_linked_pad())
		to_chat(user, SPAN_WARNING("That pad already has a linked computer."))
		return FALSE

	linked_pad = pad
	pad.linked_console = src
	power_change()
	return TRUE

/obj/structure/machinery/supply_console/proc/unlink_pad()
	var/obj/structure/machinery/supply_endpoint/old_pad = linked_pad
	linked_pad = null
	if(old_pad && old_pad.linked_console == src)
		old_pad.linked_console = null
	power_change()
	return old_pad

/obj/structure/machinery/supply_console/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	ui_interact(user)
	return TRUE

/obj/structure/machinery/supply_console/attackby(obj/item/attacking_item, mob/user, params)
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
	data["operational"] = is_operational() && pad_linked && linked_pad.is_operational()
	data["pads"] = list()
	if(!pad_linked)
		for(var/obj/structure/machinery/supply_endpoint/pad in range(1, src))
			if(!pad_in_range(pad))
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

	if(action == "link_pad")
		var/obj/structure/machinery/supply_endpoint/pad = locate(params["ref"])
		return link_to_pad(pad, ui.user)
	if(!has_linked_pad())
		return
	if(action == "unlink_pad")
		if(linked_pad.busy)
			to_chat(ui.user, SPAN_WARNING("The computer cannot be unlinked while the pad is busy."))
			return TRUE
		unlink_pad()
		return TRUE
	if(linked_pad.busy || !linked_pad.is_operational())
		return
	return linked_pad.handle_control_action(action, params, ui.user)

/// A console-mounted beacon, powered by the same supply as its computer.
/obj/structure/machinery/rotating_alarm/supply_console
	name = "supply pod landing beacon"
	desc = "A rotating amber light warning of an incoming supply pod."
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
