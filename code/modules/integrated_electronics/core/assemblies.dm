/*
 * core/assemblies.dm
 * Base electronic assembly behavior: circuit storage, open/closed handling, interaction, icon updates, cloning hooks, and wiring rules.
 */

/obj/item/electronic_assembly
	name = "small circuit case"
	desc = "A case for building small electronic assemblies."
	w_class = WEIGHT_CLASS_SMALL
	icon = 'icons/obj/assemblies/electronic_setups.dmi'
	icon_state = "setup_small"
	item_flags = ITEM_FLAG_NO_BLUDGEON
	light_system = MOVABLE_LIGHT
	recyclable = FALSE
	charge_failure_message = " is missing a powercell."

	var/max_components = IC_COMPONENTS_BASE
	var/max_complexity = IC_COMPLEXITY_BASE
	var/max_components_device = 16
	var/max_complexity_device = 42
	var/max_components_implant = 16
	var/max_complexity_implant = 42
	// Whether the assembly panel is open for direct circuit access.
	var/opened = 0
	var/can_anchor = FALSE // If true, wrenching it will anchor it.
	// Power cell or battery object feeding the assembly.
	var/obj/item/cell/battery // Internal cell which most circuits need to work.
	// User-selected detail color used for assembly and wearable overlays.
	var/detail_color = COLOR_ASSEMBLY_BLACK
	var/obj/item/card/id/access_card

/obj/item/electronic_assembly/implant
	name = "electronic implant"
	icon_state = "setup_implant"
	desc = "A case for building very small electronic assemblies."
	w_class = WEIGHT_CLASS_TINY
	max_components = /obj/item/electronic_assembly::max_components_implant
	max_complexity = /obj/item/electronic_assembly::max_complexity_implant
	var/obj/item/implant/integrated_circuit/implant = null

/obj/item/electronic_assembly/Initialize(mapload, printed = FALSE)
	. = ..()
	if (!printed)
		battery = new /obj/item/cell/device(src)
	else
		battery = new /obj/item/cell/device/empty(src)
	START_PROCESSING(SSelectronics, src)
	access_card = new /obj/item/card/id(src)
	if (!matter) //Matter amounts might be set during the cloning process.
		matter =  list(MATERIAL_STEEL = (round((max_complexity + max_components) / 4)) * 200)

/obj/item/electronic_assembly/Destroy()
	QDEL_NULL(battery)
	STOP_PROCESSING(SSelectronics, src)
	QDEL_NULL(access_card)
	return ..()

/obj/item/electronic_assembly/Collide(atom/AM)
	var/collw = AM
	.=..()
	if((istype(collw, /obj/structure/machinery/door/airlock) ||  istype(collw, /obj/structure/machinery/door/window)) && (!isnull(access_card)))
		var/obj/structure/machinery/door/D = collw
		if(D.check_access(access_card))
			D.open()

/obj/item/electronic_assembly/process()
	handle_idle_power()

/obj/item/electronic_assembly/proc/handle_idle_power()
	// First we generate power.
	for(var/obj/item/integrated_circuit/passive/power/P in contents)
		P.make_energy()

	// Now spend it.
	for(var/obj/item/integrated_circuit/IC in contents)
		if(IC.power_draw_idle && !draw_power(IC.power_draw_idle))
			IC.power_fail()

/obj/item/electronic_assembly/implant/update_icon()
	..()
	implant.icon_state = icon_state

/obj/item/electronic_assembly/implant/ui_host()
	return implant

/obj/item/electronic_assembly/proc/resolve_ui_host()
	return src

/obj/item/electronic_assembly/implant/resolve_ui_host()
	return implant

/obj/item/electronic_assembly/implant/get_assembly_holder()
	return implant

/obj/item/electronic_assembly/proc/check_interactivity(mob/user)
	if(!CanInteract(user, GLOB.physical_state))
		return 0
	return 1

/obj/item/electronic_assembly/interact(mob/user)
	if(!check_interactivity(user))
		return

	var/total_parts = 0
	var/total_complexity = 0
	for(var/obj/item/integrated_circuit/part in contents)
		total_parts += part.size
		total_complexity = total_complexity + part.complexity
	var/list/HTML = list()
	var/effective_component_limit = get_effective_component_limit(total_complexity)
	var/effective_complexity_limit = get_effective_complexity_limit(total_parts)
	if (!total_parts && !total_complexity)
		recyclable = TRUE
	else
		recyclable = FALSE

	HTML += "<br><a href='byond://?src=[REF(src)]'>Refresh</a>  |  "
	HTML += "<a href='byond://?src=[REF(src)];rename=1'>Rename</a><br>"
	HTML += "[total_parts]/[max_components] space taken up in the assembly[effective_component_limit > max_components ? " ([effective_component_limit] with headroom)" : ""].<br>"
	HTML += "[total_complexity]/[max_complexity] maximum complexity[effective_complexity_limit > max_complexity ? " ([effective_complexity_limit] with headroom)" : ""].<br>"
	if(battery)
		HTML += "[round(battery.charge, 0.1)]/[battery.maxcharge] ([round(battery.percent(), 0.1)]%) cell charge. <a href='byond://?src=[REF(src)];remove_cell=1'>Remove</a>"
	else
		HTML += SPAN_DANGER("No powercell detected!")
	HTML += "<br><br>"
	HTML += "Components:<hr>"
	HTML += "Built in:<br>"


//Put removable circuits in separate categories from non-removable
	for(var/obj/item/integrated_circuit/circuit in contents)
		if(!circuit.removable)
			HTML += "<a href='byond://?src=[REF(circuit)];examine=1;from_assembly=1'>'[circuit.displayed_name]</a> | "
			HTML += "<a href='byond://?src=[REF(circuit)];rename=1;from_assembly=1'>Rename</a> | "
			HTML += "<a href='byond://?src=[REF(circuit)];scan=1;from_assembly=1'>Scan with Debugger</a> | "
			HTML += "<a href='byond://?src=[REF(circuit)];bottom=[REF(circuit)];from_assembly=1'>Move to Bottom</a>"
			HTML += "<br>"

	HTML += "<hr>"
	HTML += "Removable:<br>"

	for(var/obj/item/integrated_circuit/circuit in contents)
		if(circuit.removable)
			HTML += "<a href='byond://?src=[REF(circuit)];examine=1;from_assembly=1'>[circuit.displayed_name]</a> | "
			HTML += "<a href='byond://?src=[REF(circuit)];rename=1;from_assembly=1'>Rename</a> | "
			HTML += "<a href='byond://?src=[REF(circuit)];scan=1;from_assembly=1'>Scan with Debugger</a> | "
			HTML += "<a href='byond://?src=[REF(circuit)];remove=1;from_assembly=1'>Remove</a> | "
			HTML += "<a href='byond://?src=[REF(circuit)];bottom=[REF(circuit)];from_assembly=1'>Move to Bottom</a>"
			HTML += "<br>"

	var/datum/browser/B = new(user, "assembly-[REF(src)]", name, 600, 400)
	B.set_content(HTML.Join())
	B.open(FALSE)

/obj/item/electronic_assembly/Topic(href, href_list[])
	if(..())
		return 1
	if(!opened)
		to_chat(usr, SPAN_WARNING("\The [src] is not open!"))
		return

	if(href_list["rename"])
		rename(usr)

	if(href_list["remove_cell"])
		if(!battery)
			to_chat(usr, SPAN_WARNING("There's no power cell to remove from \the [src]."))
		else
			var/turf/T = get_turf(src)
			battery.forceMove(T)
			playsound(T, 'sound/items/crowbar_pry.ogg', 50, 1)
			to_chat(usr, SPAN_NOTICE("You pull \the [battery] out of \the [src]'s power supply."))
			battery = null

	interact(usr) // To refresh the UI.

/obj/item/electronic_assembly/verb/rename()
	set name = "Rename Circuit"
	set category = "Object"
	set desc = "Renames the circuit to make assemblies easier to organize."
	set src in usr

	var/mob/M = usr
	if(!check_interactivity(M))
		return null

	var/input = sanitizeSafe(input("What do you want to name this?", "Rename", src.name) as null|text, MAX_NAME_LEN)
	if(src && input)
		to_chat(M, SPAN_NOTICE("The machine now has a label reading '[input]'."))
		name = input
		return input
	return null

/obj/item/electronic_assembly/proc/can_move()
	return FALSE

/obj/item/electronic_assembly/update_icon()
	if(opened)
		icon_state = "[initial(icon_state)]-open"
	else
		icon_state = initial(icon_state)
	ClearOverlays()
	if(detail_color == COLOR_ASSEMBLY_BLACK) //Black colored overlay looks almost but not exactly like the base sprite, so just cut the overlay and avoid it looking kinda off.
		return
	var/image/detail_overlay = image('icons/obj/assemblies/electronic_setups.dmi', "[icon_state]-color")
	detail_overlay.color = detail_color
	AddOverlays(detail_overlay)

/obj/item/electronic_assembly/GetAccess()
	. = list()
	for(var/obj/item/integrated_circuit/part in contents)
		. |= part.GetAccess()

/obj/item/electronic_assembly/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	for(var/obj/item/integrated_circuit/IC in contents)
		var/examined = IC.external_examine()
		if(length(examined))
			. += examined
		if(is_adjacent && opened)
			. += SPAN_NOTICE("It contains \a [IC].")

/obj/item/electronic_assembly/proc/get_part_complexity()
	. = 0
	for(var/obj/item/integrated_circuit/part in contents)
		. += part.complexity

/obj/item/electronic_assembly/proc/get_part_size()
	. = 0
	for(var/obj/item/integrated_circuit/part in contents)
		. += part.size

/obj/item/electronic_assembly/proc/get_effective_complexity_limit(total_part_size)
	var/remaining_size = max(0, max_components - total_part_size)
	var/overflow_limit = round(max_complexity * IC_OVERFLOW_LIMIT)
	return max_complexity + min(remaining_size * IC_OVERFLOW_COMPONENT_TO_COMPLEXITY, overflow_limit)

/obj/item/electronic_assembly/proc/get_effective_component_limit(total_complexity)
	var/remaining_complexity = max(0, max_complexity - total_complexity)
	var/overflow_limit = round(max_components * IC_OVERFLOW_LIMIT)
	return max_components + min(round(remaining_complexity / IC_OVERFLOW_COMPLEXITY_TO_COMPONENT), overflow_limit)

// Returns true if the circuit made it inside.
/obj/item/electronic_assembly/proc/add_circuit(obj/item/integrated_circuit/IC, mob/user)
	if(!opened)
		to_chat(user, SPAN_WARNING("\The [src] isn't opened, so you can't put anything inside.  Try using a crowbar."))
		return FALSE

	if(IC.w_class > w_class)
		to_chat(user, SPAN_WARNING("\The [IC] is way too big to fit into \the [src]."))
		return FALSE

	var/total_part_size = get_part_size()
	var/total_complexity = get_part_complexity()
	var/new_part_size = total_part_size + IC.size
	var/new_complexity = total_complexity + IC.complexity

	if(new_part_size > get_effective_component_limit(new_complexity))
		to_chat(user, SPAN_WARNING("You can't seem to add the '[IC.name]', as there's insufficient space."))
		return FALSE
	if(new_complexity > get_effective_complexity_limit(new_part_size))
		to_chat(user, SPAN_WARNING("You can't seem to add the '[IC.name]', since this setup's too complicated for the case."))
		return FALSE

	if(!user.unEquip(IC))
		return FALSE

	if(!IC.forceMove(src))
		return FALSE

	IC.assembly = src
	recyclable = FALSE
	return TRUE

// Non-interactive version of above that always succeeds, intended for build-in circuits that get added on assembly initialization.
/obj/item/electronic_assembly/proc/force_add_circuit(var/obj/item/integrated_circuit/IC)
	IC.forceMove(src)
	IC.assembly = src

/obj/item/electronic_assembly/afterattack(atom/target, mob/user, proximity)
	for(var/obj/item/integrated_circuit/input/sensor/S in contents)
		S.sense(target, user)

/obj/item/electronic_assembly/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/integrated_circuit))
		if(add_circuit(attacking_item, user))
			to_chat(user, SPAN_NOTICE("You slide \the [attacking_item] inside \the [src]."))
			playsound(get_turf(src), 'sound/items/Deconstruct.ogg', 50, 1)
			interact(user)
			return TRUE

	else if(attacking_item.tool_behaviour == TOOL_WRENCH && can_anchor)
		attacking_item.play_tool_sound(get_turf(src), 50)
		anchored = !anchored
		if(anchored)
			on_anchored()
		else
			on_unanchored()
		user.visible_message("[visual_actor(user)] has wrenched [src]'s anchoring bolts [anchored ? "into" : "out of"] place.", "You wrench [src]'s anchoring bolts [anchored ? "into" : "out of"] place.", "You hear the sound of a ratcheting wrench turning.")
		return TRUE

	else if(attacking_item.tool_behaviour == TOOL_CROWBAR)
		attacking_item.play_tool_sound(get_turf(src), 50)
		opened = !opened
		to_chat(user, SPAN_NOTICE("You [opened ? "open" : "close"] \the [src]."))
		update_icon()
		return TRUE

	else if(istype(attacking_item, /obj/item/integrated_electronics/wirer) || istype(attacking_item, /obj/item/integrated_electronics/debugger) || attacking_item.tool_behaviour == TOOL_MULTITOOL || attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(opened)
			interact(user)
		else
			to_chat(user, SPAN_WARNING("\The [src] isn't open, so you can't fiddle with the internal components.  \
			Try using a crowbar."))

		return TRUE

	else if(istype(attacking_item, /obj/item/cell))
		if(!opened)
			to_chat(user, SPAN_WARNING("\The [src] isn't open, so you can't put anything inside.  Try using a crowbar."))
			for(var/obj/item/integrated_circuit/input/S in contents)
				S.attackby_react(attacking_item,user,user.a_intent)
			return FALSE

		if(battery)
			to_chat(user, SPAN_WARNING("\The [src] already has \a [battery] inside.  Remove it first if you want to replace it."))
			for(var/obj/item/integrated_circuit/input/S in contents)
				S.attackby_react(attacking_item,user,user.a_intent)
			return FALSE

		var/obj/item/cell/cell = attacking_item
		user.drop_from_inventory(cell,src)
		battery = cell
		playsound(get_turf(src), 'sound/items/Deconstruct.ogg', 50, 1)
		to_chat(user, SPAN_NOTICE("You slot \the [cell] inside \the [src]'s power supply."))
		interact(user)
		return TRUE
	else if(istype(attacking_item, /obj/item/integrated_electronics/detailer))
		var/obj/item/integrated_electronics/detailer/D = attacking_item
		detail_color = D.detail_color
		update_icon()
		return TRUE

	else
		for(var/obj/item/integrated_circuit/insert_slot/S in contents)  //Attempt to insert the item into any contained insert_slots
			if(S.insert(attacking_item, user))
				return TRUE
		for(var/obj/item/integrated_circuit/input/S in contents) // Attempt to swipe on scanners
			if(S.attackby_react(attacking_item,user,user.a_intent))
				return TRUE
		return ..()

/obj/item/electronic_assembly/attack_self(mob/user)
	if(!check_interactivity(user))
		return
	if(opened)
		interact(user)
		return

	var/list/input_selection = list()
	var/list/available_inputs = list()
	for(var/obj/item/integrated_circuit/input/input in contents)
		if(input.can_be_asked_input)
			available_inputs.Add(input)
			var/i = 0
			for(var/obj/item/integrated_circuit/s in available_inputs)
				if(s.name == input.name && s.displayed_name == input.displayed_name && s != input)
					i++
			var/disp_name= "[input.displayed_name] \[[input.name]\]"
			if(i)
				disp_name += " ([i+1])"
			input_selection.Add(disp_name)

	var/obj/item/integrated_circuit/input/choice
	if(available_inputs)
		var/selection = tgui_input_list(user, "What do you want to interact with?", "Interaction", input_selection)
		if(selection)
			var/index = input_selection.Find(selection)
			choice = available_inputs[index]

	if(choice)
		choice.ask_for_input(user)

/obj/item/electronic_assembly/emp_act(severity)
	. = ..()

	for(var/atom/movable/AM in contents)
		AM.emp_act(severity)

/obj/item/electronic_assembly/get_cell()
	if(battery)
		return battery
	return DEVICE_NO_CELL

// Returns true if power was successfully drawn.
/obj/item/electronic_assembly/proc/draw_power(amount)
	if(battery && battery.checked_use(amount * CELLRATE))
		return TRUE
	return FALSE

// Ditto for giving.
/obj/item/electronic_assembly/proc/give_power(amount)
	if(battery && battery.give(amount * CELLRATE))
		return TRUE
	return FALSE

/obj/item/electronic_assembly/proc/on_anchored()
	for(var/obj/item/integrated_circuit/IC in contents)
		IC.on_anchored()

/obj/item/electronic_assembly/proc/on_unanchored()
	for(var/obj/item/integrated_circuit/IC in contents)
		IC.on_unanchored()
