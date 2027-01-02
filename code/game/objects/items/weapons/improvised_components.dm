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
	requirements = list(/obj/item/material/butterflyblade = 1, /obj/item/material/butterflyhandle = 1)
	result = /obj/item/material/butterflyconstruction

/obj/item/material/butterflyconstruction/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use a screwdriver in the crafting menu to tighten the screws."

/obj/item/material/butterflyblade
	CRAFTING_RECIPE(blade, list(CRAFTING_VERY_HARD = 6), title = "blade", time = 20, on_floor = TRUE, tool = CRAFTING_TOOL_SHAPING, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
	name = "knife blade"
	desc = "A knife blade. Unusable as a weapon without a grip."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "butterfly2"
	w_class = WEIGHT_CLASS_SMALL
	force_divisor = 0.1
	thrown_force_divisor = 0.1

/obj/item/material/butterflyhandle
	CRAFTING_RECIPE(knife_grip, list(MATERIAL_PLASTEEL = 4), title = "knife grip", time = 20, on_floor = TRUE, supplied_material = MATERIAL_PLASTEEL, tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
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
	requirements = list(/obj/item/handcuffs/cable = 1, /obj/item/stack/rods = 1)

/datum/crafting_recipe/wired_rod/matches(obj/item/item, key)
	return ..() && !istype(item, /obj/item/handcuffs/cable/tape) && !istype(item, /obj/item/handcuffs/cable/green/vines)

/datum/crafting_recipe/wired_rod/make_item(mob/living/user, list/parts)
	var/obj/item/handcuffs/cable/cuffs = parts[1]
	return new result(user.loc, MATERIAL_STEEL, cuffs.color)

ABSTRACT_TYPE(/datum/crafting_recipe/colored_rod)

/datum/crafting_recipe/colored_rod/make_item(mob/living/user, list/parts)
	var/obj/item/material/wirerod/rod = parts[1]
	return new result(user.loc, rod.forward_cable_color)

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
	CRAFTING_RECIPE(shaft, list(MATERIAL_WOOD = 10), time = 25, tool = CRAFTING_TOOL_BLADE)
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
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
	CRAFTING_RECIPE(spearhead, list(CRAFTING_VERY_HARD = 6), time = 20, on_floor = TRUE, tool = CRAFTING_TOOL_SHAPING, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	crafting_category = CRAFTING_CATEGORY_WEAPON_PARTS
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
	CRAFTING_RECIPE(buckler_donut, list(MATERIAL_WOOD = 20), title = "buckler donut", time = 25, tool = CRAFTING_TOOL_BLADE)
	crafting_category = CRAFTING_CATEGORY_ARMOR_SHIELDS
	name = "shield donut"
	desc = "A wooden disc. Unusable as a shield without metal. Don't eat this."
	icon = 'icons/obj/square_shield.dmi'
	icon_state = "shield_fitting_inner"
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_WOOD

/obj/item/material/shieldbits
	CRAFTING_RECIPE(shield_fittings, list(MATERIAL_STEEL = 10), time = 25, tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_UNFAMILIAR))
	crafting_category = CRAFTING_CATEGORY_ARMOR_SHIELDS
	name = "shield fittings"
	desc = "A metal ring and boss, fitting for a buckler."
	icon = 'icons/obj/square_shield.dmi'
	icon_state = "shield_fitting_outer"
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_STEEL

/obj/item/woodcirclet
	CRAFTING_RECIPE(wood_circlet, list(MATERIAL_WOOD = 1), tool = CRAFTING_TOOL_BLADE)
	crafting_category = CRAFTING_CATEGORY_CLOTHING_JEWELRY
	name = "wood circlet"
	desc = "A small wood circlet for making a flower crown."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "woodcirclet"
	item_state = "woodcirclet"
	w_class = WEIGHT_CLASS_SMALL
