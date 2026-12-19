
/obj/structure/machinery/floodlight
	name = "industrial floodlight"
	desc = "A series of large LEDs housed in a reflective frame, this is a cheap and easy way of lighting large areas during construction."
	icon = 'icons/obj/machinery/floodlight.dmi'
	icon_state = "flood00"
	density = TRUE
	obj_flags = OBJ_FLAG_ROTATABLE
	light_system = DIRECTIONAL_LIGHT
	light_range = 6
	light_color = LIGHT_COLOR_TUNGSTEN
	light_on = FALSE
	component_types = list(
		/obj/item/circuitboard/floodlight,
		/obj/item/cell
	)

	var/on = FALSE
	var/obj/item/cell/cell = null
	var/use = 200 // 200W light
	var/unlocked = FALSE
	var/open = FALSE

/obj/structure/machinery/floodlight/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(!cell)
		. += SPAN_WARNING("\The [src] has no cell installed!")
		return
	if(!cell.charge)
		. += SPAN_WARNING("The installed [cell.name] is completely flat!")
		return
	. += SPAN_NOTICE("The installed [cell.name] has [AS_PCT(cell.charge, cell.maxcharge)]% charge remaining.")

/obj/structure/machinery/floodlight/Initialize(mapload, d, populate_components, is_internal)
	. = ..()

/obj/structure/machinery/floodlight/RefreshParts()
	. = ..()
	cell = locate(/obj/item/cell) in component_parts

/obj/structure/machinery/floodlight/update_icon()
	ClearOverlays()
	icon_state = "flood[open ? "o" : ""][open && cell ? "b" : ""]0[on]"

/obj/structure/machinery/floodlight/process()
	if(!on)
		return

	if(!cell || (cell.charge < (use * CELLRATE)))
		turn_off(TRUE)
		return

	// If the cell is almost empty rarely "flicker" the light. Aesthetic only.
	if((cell.percent() < 10) && prob(5))
		set_light_range_power_color(initial(light_range) / 3, 0.5, light_color)
		addtimer(CALLBACK(src, PROC_REF(stop_flicker)), 5, TIMER_UNIQUE)

	cell.use(use*CELLRATE)

/obj/structure/machinery/floodlight/proc/stop_flicker()
	if(on)
		set_light_range_power_color(initial(light_range), initial(light_power), light_color)

// Returns 0 on failure and 1 on success
/obj/structure/machinery/floodlight/proc/turn_on(var/loud = FALSE)
	if(!cell)
		return FALSE
	if(cell.charge < (use * CELLRATE))
		return FALSE

	on = TRUE
	set_light_range_power_color(initial(light_range), initial(light_power), light_color)
	set_light_on(on)
	update_icon()
	if(loud)
		visible_message(SPAN_NOTICE("\The [src] turns on."), visible_message_flags = LOCAL_MESSAGE)
	return TRUE

/obj/structure/machinery/floodlight/proc/turn_off(var/loud = FALSE)
	on = FALSE
	set_light_on(on)
	update_icon()
	if(loud)
		visible_message(SPAN_NOTICE("\The [src] shuts down."), visible_message_flags = LOCAL_MESSAGE)

/obj/structure/machinery/floodlight/attack_ai(mob/user)
	if(istype(user, /mob/living/silicon/robot) && Adjacent(user))
		return attack_hand(user)

	if(on)
		turn_off(TRUE)
	else
		if(!turn_on(TRUE))
			to_chat(user, SPAN_WARNING("You try to turn on \the [src] but it does not work."))

/obj/structure/machinery/floodlight/attack_hand(mob/user)
	. = ..()
	if(open && cell)
		component_parts -= cell
		user.put_in_hands(cell)
		cell.add_fingerprint(user)
		cell.update_icon()
		cell = null

		turn_off()
		to_chat(user, SPAN_NOTICE("You remove the power cell."))
		return

	if(on)
		turn_off(TRUE)
	else
		if(!turn_on(TRUE))
			to_chat(user, SPAN_WARNING("You try to turn on \the [src] but it does not work."))

	update_icon()

/obj/structure/machinery/floodlight/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(!open)
			unlocked = !unlocked
			var/msg = unlocked ? "You unscrew the battery panel." : "You screw the battery panel into place."
			to_chat(user, SPAN_NOTICE(msg))
		else
			to_chat(user, SPAN_WARNING("\The [src]'s battery panel is open and cannot be screwed down!"))
		return TRUE
	if(attacking_item.tool_behaviour == TOOL_CROWBAR)
		if(unlocked)
			open = !open
			var/msg = open ? "You remove the battery panel." : "You crowbar the battery panel into place."
			to_chat(user, SPAN_NOTICE(msg))
		else
			to_chat(user, SPAN_WARNING("\The [src]'s battery panel is still screwed shut!"))
		return TRUE
	if(istype(attacking_item, /obj/item/cell))
		if(open)
			if(cell)
				to_chat(user, SPAN_WARNING("There is a power cell already installed."))
				return
			else
				user.drop_from_inventory(attacking_item, src)
				cell = attacking_item
				component_parts += attacking_item
				to_chat(user, SPAN_NOTICE("You insert the power cell."))
				update_icon()
		return TRUE
	update_icon()

/obj/structure/machinery/floodlight/randomcharge
	// Intentionally left empty as it's the same as the parent, but the cell is randomized.

/obj/structure/machinery/floodlight/randomcharge/Initialize(mapload, d, populate_components, is_internal)
	. = ..()
	if(cell)
		cell.charge = rand(1, cell.maxcharge)
