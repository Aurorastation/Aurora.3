/obj/structure/firedoor_assembly
	CRAFTING_RECIPE(emergency_shutter, list(MATERIAL_STEEL), title = "emergency shutter", time = 50, one_per_turf = TRUE, on_floor = TRUE, tool = /obj/item/weldingtool, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	crafting_category = CRAFTING_CATEGORY_DOORS_WINDOWS
	name = "emergency shutter assembly"
	desc = "An emergency shutter assembly."
	icon = 'icons/obj/doors/basic/single/emergency/firedoor.dmi'
	icon_state = "door_construction"
	anchored = 0
	opacity = 0
	density = 1
	build_amt = 4
	var/wired = 0

/obj/structure/firedoor_assembly/update_icon()
	if(anchored)
		icon_state = "door_anchored"
	else
		icon_state = "door_construction"

/obj/structure/firedoor_assembly/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_CABLECOIL && !wired && anchored)
		var/obj/item/stack/cable_coil/cable = attacking_item
		if (cable.get_amount() < 1)
			to_chat(user, SPAN_WARNING("You need one length of coil to wire \the [src]."))
			return TRUE
		user.visible_message("[user] wires \the [src].", "You start to wire \the [src].")
		if(do_after(user, 4 SECONDS, src, DO_REPAIR_CONSTRUCT) && !wired && anchored)
			if (cable.use(1))
				wired = 1
				to_chat(user, SPAN_NOTICE("You wire \the [src]."))
		return TRUE
	else if(attacking_item.tool_behaviour == TOOL_WIRECUTTER && wired )
		user.visible_message("[user] cuts the wires from \the [src].", "You start to cut the wires from \the [src].")

		if(attacking_item.use_tool(src, user, 40, volume = 50))
			if(!src) return
			to_chat(user, SPAN_NOTICE("You cut the wires!"))
			new/obj/item/stack/cable_coil(src.loc, 1)
			wired = 0
		return TRUE
	else if(istype(attacking_item, /obj/item/airalarm_electronics) && wired)
		if(anchored)
			playsound(src.loc, 'sound/items/Deconstruct.ogg', 50, 1)
			user.visible_message(SPAN_WARNING("[user] has inserted a circuit into \the [src]!"),
									"You have inserted the circuit into \the [src]!")
			new /obj/structure/machinery/door/firedoor(src.loc)
			qdel(attacking_item)
			qdel(src)
		else
			to_chat(user, SPAN_WARNING("You must secure \the [src] first!"))
		return TRUE
	else if(attacking_item.tool_behaviour == TOOL_WRENCH)
		anchored = !anchored
		attacking_item.play_tool_sound(get_turf(src), 50)
		user.visible_message(SPAN_WARNING("[user] has [anchored ? "" : "un" ]secured \the [src]!"),
								"You have [anchored ? "" : "un" ]secured \the [src]!")
		update_icon()
		return TRUE
	else if(!anchored && attacking_item.tool_behaviour == TOOL_WELDER)
		var/obj/item/weldingtool/WT = attacking_item
		if(WT.use(0, user))
			user.visible_message(SPAN_WARNING("[user] dissassembles \the [src]."),
			"You start to dissassemble \the [src].")
			if(attacking_item.use_tool(src, user, 40, volume = 50))
				if(!src || !WT.isOn()) return
				user.visible_message(SPAN_WARNING("[user] has dissassembled \the [src]."),
									"You have dissassembled \the [src].")
				new /obj/item/stack/material/steel(src.loc, 2)
				qdel(src)
		else
			to_chat(user, SPAN_NOTICE("You need more welding fuel."))
		return TRUE
	else
		return ..()
