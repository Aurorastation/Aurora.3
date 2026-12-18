/obj/item/modular_computer/handheld
	CRAFTING_RECIPE(modular_tablet_frame, list(MATERIAL_STEEL = 5), title = "modular tablet frame", time = 25, tool = TOOL_SCREWDRIVER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "tablet computer"
	lexical_name = "tablet"
	desc = "A portable device for your needs on the go."
	icon = 'icons/obj/modular_computers/modular_tablet.dmi'
	icon_state = "tablet"
	icon_state_unpowered = "tablet"
	icon_state_menu = "menu"
	overlay_state = "nothing"
	slot_flags = SLOT_ID | SLOT_BELT
	can_reset = TRUE
	hardware_flag = PROGRAM_TABLET
	max_hardware_size = 1
	w_class = WEIGHT_CLASS_SMALL
	looping_sound = FALSE
	var/default_hard_drive_type = /obj/item/computer_hardware/hard_drive/small

	light_system = MOVABLE_LIGHT

/obj/item/modular_computer/handheld/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "To deploy the charging cable on this device, either drag and drop it over a nearby APC, or click on the APC with the computer in hand."

/obj/item/modular_computer/handheld/Initialize()
	. = ..()
	set_icon()

/obj/item/modular_computer/handheld/Destroy()
	return ..()

/obj/item/modular_computer/handheld/proc/set_icon()
	icon_state_unpowered = icon_state
	icon_state_broken = icon_state
