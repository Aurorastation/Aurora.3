/obj/item/material/butterflyconstruction
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
	name = "unfinished concealed knife"
	desc = "An unfinished concealed knife with loose screws."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "butterflystep1"
	w_class = WEIGHT_CLASS_SMALL
	force_divisor = 0.1
	thrown_force_divisor = 0.1

/datum/crafting_recipe/material_part/blade
	title = "Unfinished concealed knife"
	requirements = list(/obj/item/material/butterflyblade = 1, /obj/item/material/butterflyhandle = 1)
	result = /obj/item/material/butterflyconstruction

/obj/item/material/butterflyconstruction/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use a screwdriver in the crafting menu to tighten the screws."

/obj/item/material/butterflyblade
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
	STACK_RECIPE(blade, CRAFTING_VERY_HARD, "blade", 6, time = 20, on_floor = TRUE, required_tool = CRAFTING_TOOL_SHAPING, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "knife blade"
	desc = "A knife blade. Unusable as a weapon without a grip."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "butterfly2"
	w_class = WEIGHT_CLASS_SMALL
	force_divisor = 0.1
	thrown_force_divisor = 0.1

/obj/item/material/butterflyhandle
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
	STACK_RECIPE(knife_grip, MATERIAL_PLASTEEL, "knife grip", 4, time = 20, on_floor = TRUE, supplied_material = MATERIAL_PLASTEEL, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "concealed knife grip"
	desc = "A plasteel grip with screw fittings for a blade."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "butterfly1"
	w_class = WEIGHT_CLASS_SMALL
	force_divisor = 0.1
	thrown_force_divisor = 0.1

/obj/item/material/wirerod
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
	name = "wired rod"
	desc = "A rod with some wire wrapped around the top."
	icon_state = "wiredrod"
	item_state = "rods"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	force = 18
	throwforce = 10
	w_class = WEIGHT_CLASS_NORMAL
	attack_verb = list("hit", "bludgeoned", "whacked", "bonked")
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	applies_material_colour = FALSE
	var/forward_cable_color = COLOR_RED

/datum/crafting_recipe/wired_rod
	result = /obj/item/material/wirerod
	title = "Wired rod"
	requirements = list(/obj/item/handcuffs/cable = 1, /obj/item/stack/rods = 1)

/datum/crafting_recipe/wired_rod/matches(obj/item/item, key)
	return ..() && !istype(item, /obj/item/handcuffs/cable/tape) && !istype(item, /obj/item/handcuffs/cable/green/vines)

/datum/crafting_recipe/wired_rod/make_item(mob/living/user, list/parts)
	var/obj/item/handcuffs/cable/cuffs = parts[1]
	return new result(user.loc, MATERIAL_STEEL, cuffs.color)

/obj/item/material/wirerod/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Open the crafting menu to attach a tip, wirecutters or a second rod."

/obj/item/material/wirerod/Initialize(mapload, var/material_key, var/cable_color)
	. = ..()
	if(!cable_color)
		cable_color = COLOR_RED
	forward_cable_color = cable_color
	var/image/I = image(icon, null, "wiredrod_cable")
	I.appearance_flags = RESET_COLOR
	I.color = cable_color
	AddOverlays(I)

/obj/item/material/shaft
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
	STACK_RECIPE(shaft, MATERIAL_WOOD, "shaft", 10, time = 25, required_tool = CRAFTING_TOOL_BLADE)
	name = "shaft"
	desc = "A large stick, you could probably attach something to it."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "shaft"
	item_state = "rods"
	force = 11
	throwforce = 3
	w_class = WEIGHT_CLASS_BULKY
	attack_verb = list("hit", "bludgeoned", "whacked", "bonked")
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_WOOD

/obj/item/material/spearhead
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
	STACK_RECIPE(spearhead, CRAFTING_VERY_HARD, "spearhead", 6, time = 20, on_floor = TRUE, required_tool = CRAFTING_TOOL_SHAPING, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "spearhead"
	desc = "A pointy spearhead, not really useful without a shaft."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "spearhead"
	force = 11
	throwforce = 5
	w_class = WEIGHT_CLASS_SMALL
	attack_verb = list("attacked", "poked")
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_STEEL

/obj/item/material/woodenshield
	crafting_category = CRAFTING_CATEGORY_ARMOR_SHIELDS
	STACK_RECIPE(buckler_donut, MATERIAL_WOOD, "buckler donut", 20, time = 25, required_tool = CRAFTING_TOOL_BLADE)
	name = "shield donut"
	desc = "A wooden disc. Unusable as a shield without metal. Don't eat this."
	icon = 'icons/obj/square_shield.dmi'
	icon_state = "shield_fitting_inner"
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_WOOD

/obj/item/material/shieldbits
	crafting_category = CRAFTING_CATEGORY_ARMOR_SHIELDS
	STACK_RECIPE(shield_fittings, MATERIAL_STEEL, "shield fittings", 10, time = 25, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_UNFAMILIAR))
	name = "shield fittings"
	desc = "A metal ring and boss, fitting for a buckler."
	icon = 'icons/obj/square_shield.dmi'
	icon_state = "shield_fitting_outer"
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_STEEL

/obj/item/woodcirclet
	crafting_category = CRAFTING_CATEGORY_CLOTHING_JEWELRY
	STACK_RECIPE(wood_circlet, MATERIAL_WOOD, "wood circlet", 1, required_tool = CRAFTING_TOOL_BLADE)
	name = "wood circlet"
	desc = "A small wood circlet for making a flower crown."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "woodcirclet"
	item_state = "woodcirclet"
	w_class = WEIGHT_CLASS_SMALL
