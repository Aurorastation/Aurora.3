/obj/item/honey_frame
	crafting_category = CRAFTING_CATEGORY_FARMING
	STACK_RECIPE(beehive_frame, MATERIAL_WOOD, "beehive frame", 1, required_tool = TOOL_HAMMER)
	name = "beehive frame"
	desc = "A frame for the beehive that can store honeycombs."
	icon = 'icons/obj/beekeeping.dmi'
	icon_state = "honeyframe"
	w_class = WEIGHT_CLASS_SMALL
	var/honey = 0

/obj/item/honey_frame/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += SPAN_NOTICE("This contains <b>[honey] units</b> of honey.")

/obj/item/honey_frame/filled
	name = "filled beehive frame"
	desc = "A frame for the beehive that has been filled with honeycombs."
	honey = 20

/obj/item/honey_frame/filled/Initialize()
	. = ..()
	AddOverlays("honeycomb")
