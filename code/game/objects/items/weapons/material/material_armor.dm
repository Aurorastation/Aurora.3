/*
SEE code/modules/materials/materials.dm FOR DETAILS ON INHERITED DATUM.
This class of armor takes armor and appearance data from a material "datum".
They are also fragile based on material data and many can break/smash apart when hit.
Materials has a var called protectiveness which plays a major factor in how good it is for armor.
With the coefficent being 0.05, this is how strong different levels of protectiveness are (for melee)
For bullets and lasers, material hardness and reflectivity also play a major role, respectively.
Protectiveness | Armor %
			0  = 0%
			5  = 20%
			10 = 33%
			15 = 42%
			20 = 50%
			25 = 55%
			30 = 60%
			40 = 66%
			50 = 71%
			60 = 75%
			70 = 77%
			80 = 80%
*/

ABSTRACT_TYPE(/obj/item/clothing/suit/armor/material)
	name = "armor"
	default_material = MATERIAL_STEEL

/obj/item/clothing/suit/armor/material/makeshift
	name = "sheet armor"
	desc = "This appears to be two 'sheets' of a material held together by cable."
	icon = 'icons/obj/item/clothing/material_armor.dmi'
	icon_state = "material_armor"
	item_state = "material_armor"
	contained_sprite = 1
	armor = list(
		MELEE = ARMOR_MELEE_MINOR
	)
	pocket_slots = 1

/datum/crafting_recipe/armor
	title = "Sheet armor"
	requirements = list(/obj/item/material/armor_plating = 2)
	result = /obj/item/clothing/suit/armor/material/makeshift

/datum/crafting_recipe/armor/describe_requirements()
	return "2 × matching armor plates, at least one wired"

/datum/crafting_recipe/armor/select_ingredients(list/items, quantity)
	if(quantity != 1)
		return
	for(var/obj/item/material/armor_plating/wired in items)
		if(!wired.wired)
			continue
		for(var/obj/item/material/armor_plating/other in items)
			if(wired != other && wired.material == other.material)
				return list((wired) = 1, (other) = 1)

/datum/crafting_recipe/armor/make_item(mob/living/user, list/parts)
	var/obj/item/material/armor_plating/plate = parts[1]
	return new result(user.loc, plate.material.type)

/obj/item/clothing/suit/armor/material/makeshift/plasteel
	default_material = MATERIAL_PLASTEEL

/obj/item/clothing/suit/armor/material/makeshift/glass
	default_material = MATERIAL_GLASS

/obj/item/material/armor_plating
	crafting_category = CRAFTING_CATEGORY_ARMOR_SHIELDS
	STACK_RECIPE(armor_plating, CRAFTING_SHAPED, "armor plating", 3, time = 20, on_floor = TRUE, required_tool = CRAFTING_TOOL_SHAPING, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "armor plating"
	desc = "A sheet designed to protect something."
	icon = 'icons/obj/item/clothing/material_armor.dmi'
	icon_state = "armor_plate"
	unbreakable = TRUE
	force_divisor = 0.05
	thrown_force_divisor = 0.2
	var/wired = FALSE

/datum/crafting_recipe/wire_plate
	result = /obj/item/material/armor_plating
	title = "Wire armor plating"
	requirements = list(/obj/item/material/armor_plating = 1, /obj/item/stack/cable_coil = 20)

/datum/crafting_recipe/wire_plate/preview_state(obj/product)
	return "[initial(product.icon_state)]_wired"

/datum/crafting_recipe/wire_plate/matches(obj/item/item, key)
	if(key == /obj/item/material/armor_plating)
		var/obj/item/material/armor_plating/plate = item
		return istype(plate) && !plate.wired
	return ..()

/datum/crafting_recipe/wire_plate/make_item(mob/living/user, list/parts)
	var/obj/item/material/armor_plating/plate = parts[1]
	parts[plate] = 0
	plate.wired = TRUE
	plate.icon_state = preview_state(plate)

// Used to craft the makeshift helmet
/obj/item/clothing/head/helmet/bucket
	name = "bucket helmet"
	desc = "It's a bucket with a large hole cut into it.  You could wear it on your head."
	maxhealth = 200
	flags_inv = HIDEEARS|HIDEEYES|BLOCKHAIR
	icon = 'icons/obj/item/clothing/material_armor.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/lefthand_janitor.dmi',
		BP_R_HAND = 'icons/mob/items/righthand_janitor.dmi',
		)
	icon_state = "bucket"
	item_state = "bucket"
	armor = list(
		MELEE = ARMOR_MELEE_MINOR
	)
	contained_sprite = 1

	has_storage = FALSE

/obj/item/clothing/head/helmet/bucket/wood
	name = "wooden bucket helmet"
	icon = 'icons/obj/item/clothing/material_armor.dmi'
	icon_state = "woodbucket"
	item_state = "woodbucket"
	contained_sprite = 1

/obj/item/clothing/head/helmet/material
	name = "helmet"
	maxhealth = null
	flags_inv = HIDEEARS|HIDEEYES|BLOCKHAIR
	default_material = MATERIAL_STEEL
	has_storage = FALSE

/obj/item/clothing/head/helmet/material/makeshift
	name = "bucket helmet"
	desc = "A bucket with plating applied to the outside."
	icon = 'icons/obj/item/clothing/material_armor.dmi'
	icon_state = "material_helmet"
	item_state = "material_helmet"
	contained_sprite = 1

/datum/crafting_recipe/helmet
	title = "Plated bucket helmet"
	requirements = list(/obj/item/clothing/head/helmet/bucket = 1, /obj/item/stack/material = 2)
	result = /obj/item/clothing/head/helmet/material/makeshift

/datum/crafting_recipe/helmet/describe_requirements()
	return "1 × bucket helmet, 2 × sheets from one stack"

/datum/crafting_recipe/helmet/matches(obj/item/item, key)
	if(key == /obj/item/stack/material)
		var/obj/item/stack/material/sheet = item
		return istype(sheet) && sheet.material.type != MATERIAL_WET_LEATHER && sheet.get_amount() >= 2
	return ..()

/datum/crafting_recipe/helmet/make_item(mob/living/user, list/parts)
	var/obj/item/stack/material/sheet = parts[2]
	return new result(user.loc, sheet.material.type)

/obj/item/clothing/head/helmet/material/makeshift/plasteel
	default_material = MATERIAL_PLASTEEL

/obj/item/clothing/suit/armor/material/makeshift/trenchcoat
	name = "armored trenchcoat"
	desc = "A trenchcoat that has had some armor plating hastily attached to it."
	applies_material_color = FALSE
	pocket_slots = 2
	icon_state = "material_kelly"
	item_state = "material_kelly"

/datum/crafting_recipe/trenchcoat
	title = "Armored trenchcoat"
	requirements = list(/obj/item/clothing/suit/armor/material/makeshift = 1, /obj/item/clothing/suit/storage/toggle/trench = 1)
	result = /obj/item/clothing/suit/armor/material/makeshift/trenchcoat

/datum/crafting_recipe/trenchcoat/matches(obj/item/item, key)
	if(!..() || istype(item, result))
		return FALSE
	for(var/obj/item/content in item)
		if(!istype(content, /obj/item/storage/internal) || length(content.contents))
			return FALSE
	return TRUE

/datum/crafting_recipe/trenchcoat/make_item(mob/living/user, list/parts)
	var/obj/item/clothing/suit/armor/material/makeshift/armor = parts[1]
	return new result(user.loc, armor.material.type)
