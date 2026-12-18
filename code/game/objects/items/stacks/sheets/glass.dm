/* Glass stack types
 * Contains:
 * * Glass sheets
 * * Reinforced glass sheets
 * * Wired glass sheets
 * * Phoron Glass Sheets
 * * Reinforced Phoron Glass Sheets (AKA Holy fuck strong windows)
 * * Glass shards - TODO: Move this into code/game/object/item/weapons
 */

/*
 * Glass sheets
 */
/obj/item/stack/material/glass
	name = "glass"
	singular_name = "glass sheet"
	icon_state = "sheet-glass"
	default_type = MATERIAL_GLASS
	icon_has_variants = TRUE
	drop_sound = 'sound/items/drop/glass_sheet.ogg'
	pickup_sound = 'sound/items/pickup/glass_sheet.ogg'

/obj/item/stack/material/glass/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(material?.type == MATERIAL_GLASS || material?.type == MATERIAL_GLASS_PHORON)
		. += "Use the crafting menu to reinforce this glass with a metal rod."
	var/singleton/flooring/flooring = get_build_flooring()
	if(flooring?.covers_open_space)
		. += "Apply a sheet to open space to install a glass floor."

/*
 * Reinforced glass sheets
 */
/obj/item/stack/material/glass/reinforced
	CRAFTING_RECIPE(reinforced, list(MATERIAL_GLASS = 1, /obj/item/stack/rods = 1), group_as = /obj/item/stack/material/glass/reinforced)
	name = "reinforced glass"
	singular_name = "reinforced glass sheet"
	icon_state = "sheet-rglass"
	default_type = MATERIAL_GLASS_REINFORCED

/*
 * Wired glass sheets
 */
/obj/item/stack/material/glass/wired
	CRAFTING_RECIPE(wired, list(MATERIAL_GLASS = 1, /obj/item/stack/cable_coil = 5), title = "Wired glass")
	crafting_category = CRAFTING_CATEGORY_FLOORING
	name = "wired glass tile"
	singular_name = "wired glass floor tile"
	desc = "A glass tile, which is wired, somehow."
	icon = 'icons/obj/item/stacks/tiles.dmi'
	icon_state = "glass_wire"
	default_type = MATERIAL_GLASS_WIRED
	icon_has_variants = FALSE

/obj/item/stack/material/glass/wired/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WIRECUTTER)
		user.drop_from_inventory(attacking_item, get_turf(src))
		to_chat(user, SPAN_NOTICE("You detach the wire from the [name]."))
		playsound(src.loc, 'sound/items/Wirecutter.ogg', 100, 1)
		new /obj/item/stack/cable_coil(user.loc, 5)
		new /obj/item/stack/material/glass(user.loc)
		use(1)
	else
		return ..()

/*
 * Phoron Glass sheets
 */
/obj/item/stack/material/glass/phoronglass
	name = "phoron glass"
	singular_name = "phoron glass sheet"
	icon_state = "sheet-phoronglass"
	default_type = MATERIAL_GLASS_PHORON
	icon_has_variants = FALSE

/*
 * Reinforced phoron glass sheets
 */
/obj/item/stack/material/glass/phoronrglass
	CRAFTING_RECIPE(phoronrglass, list(MATERIAL_GLASS_PHORON = 1, /obj/item/stack/rods = 1), title = "Reinforced borosilicate glass", group_as = /obj/item/stack/material/glass/reinforced)
	name = "reinforced phoron glass"
	singular_name = "reinforced phoron glass sheet"
	icon_state = "sheet-phoronrglass"
	default_type = MATERIAL_GLASS_REINFORCED_PHORON
	icon_has_variants = FALSE
