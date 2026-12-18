/// A recipe definition is shared by all users. Never store selected items on it.
/datum/crafting_recipe
	var/title
	var/result
	/// Item paths (subtypes accepted) or exact material paths mapped to units consumed.
	var/list/requirements
	/// Optional reusable tool behaviour, item path or capability.
	var/tool
	var/time = 0
	var/datum/stack_recipe/stack

/datum/crafting_recipe/New(title, result, list/requirements)
	..()
	if(title)
		src.title = title
		src.result = result
		src.requirements = requirements

/// Classify the product once when building the catalog. Specific subtypes go
/// before their parents, e.g. armor before clothing and racks before tables.
/datum/crafting_recipe/proc/get_category()
	var/static/list/categories = list(
		"Tools" = list(
			/obj/item/crowbar, /obj/item/screwdriver, /obj/item/wrench, /obj/item/shovel,
			/obj/item/cane, /obj/item/steelwool, /obj/item/reagent_containers/glass/rag,
			/obj/item/reagent_containers/glass/bucket, /obj/item/material/drill_head
		),
		"Weapons" = list(
			/obj/item/gun, /obj/item/flamethrower, /obj/item/melee, /obj/item/material/sword,
			/obj/item/material/knife, /obj/item/material/twohanded, /obj/item/arrow, /obj/item/material/snowball,
			/obj/item/ammo_magazine, /obj/item/grenade
		),
		"Weapon Parts" = list(
			/obj/item/crafting_frame, /obj/item/material/sword_hilt, /obj/item/material/sword_blade,
			/obj/item/material/butterflyblade, /obj/item/material/butterflyhandle,
			/obj/item/material/butterflyconstruction, /obj/item/material/spearhead,
			/obj/item/material/shaft, /obj/item/material/wirerod
		),
		"Armor & Shields" = list(
			/obj/item/clothing/suit/armor, /obj/item/clothing/head/helmet, /obj/item/material/armor_plating,
			/obj/item/shield, /obj/item/material/woodenshield, /obj/item/material/shieldbits
		),
		"Clothing & Jewelry" = list(/obj/item/clothing, /obj/item/woodcirclet),
		"Doors & Windows" = list(
			/obj/structure/simple_door, /obj/structure/door_assembly, /obj/structure/firedoor_assembly,
			/obj/structure/windoor_assembly, /obj/structure/window, /obj/structure/window_frame,
			/obj/structure/plasticflaps, /obj/item/material/lock_construct, /obj/item/key
		),
		"Flooring" = list(/obj/item/stack/tile, /obj/item/stack/material/glass/wired, /obj/structure/lattice/catwalk),
		"Lighting" = list(
			/obj/item/frame/light, /obj/item/floor_frame/light, /obj/item/flashlight,
			/obj/item/flame/candle, /obj/item/torch, /obj/structure/bonfire
		),
		"Farming" = list(/obj/item/beehive_assembly, /obj/item/honey_frame, /obj/structure/machinery/portable_atmospherics/hydroponics),
		"Medical" = list(/obj/item/stack/medical, /obj/item/reagent_containers/blood, /obj/item/reagent_containers/chem_disp_cartridge),
		"Security & Traps" = list(
			/obj/item/handcuffs, /obj/item/trap, /obj/item/large_trap_foundation,
			/obj/item/target, /obj/structure/target_stake, /obj/structure/machinery/porta_turret_construct
		),
		"Machines & Devices" = list(
			/obj/item/modular_computer, /obj/item/radiojammer, /obj/item/frame, /obj/item/floor_frame,
			/obj/item/fuel_port, /obj/structure/computerframe, /obj/structure/AIcore, /obj/structure/machinery
		),
		"Storage" = list(
			/obj/item/storage, /obj/item/pizzabox, /obj/item/reagent_containers/bowl/takeout_box,
			/obj/item/folder, /obj/structure/closet, /obj/structure/cart, /obj/structure/table/rack,
			/obj/structure/crate_shelf, /obj/structure/bookcase, /obj/structure/ore_box
		),
		"Furniture" = list(/obj/structure/table, /obj/structure/bed, /obj/structure/flora/log_bench, /obj/structure/curtain),
		"Housewares" = list(
			/obj/item/material/kitchen, /obj/item/material/urn, /obj/item/material/ashtray,
			/obj/item/canvas, /obj/structure/easel
		),
		"Construction" = list(
			/obj/structure, /obj/item/stack/rods, /obj/item/stack/material, /obj/item/stack/barbed_wire,
			/obj/item/stack/chainlink_fence, /obj/item/stack/sandbags_empty
		)
	)
	for(var/category in categories)
		if(is_path_in_list(result, categories[category]))
			return category
	return "Other"

/datum/crafting_recipe/proc/describe_requirements()
	var/list/labels = list()
	for(var/key in requirements)
		var/label
		if(ispath(key, /singleton/material))
			var/singleton/material/material = SSmaterials.get_material_by_id(key)
			label = "[material.display_name] [material.sheet_singular_name]"
		else
			var/obj/item/item = key
			label = initial(item.name)
		labels += "[requirements[key]] × [label]"
	return jointext(labels, ", ")

/datum/crafting_recipe/proc/describe_tool()
	if(!tool)
		return
	if(tool == /obj/item/weldingtool)
		return "lit welding tool"
	if(tool == TOOL_WIRECUTTER)
		return "wirecutters"
	var/obj/item/tool_item = tool
	return ispath(tool) ? initial(tool_item.name) : tool

/datum/stack_recipe/proc/describe_skills()
	if(!length(required_skills_hard))
		return
	var/list/labels = list()
	for(var/singleton/skill/skill as anything in SSskills.all_skills)
		if(!skill.component_type)
			continue
		var/level = required_skills_hard[skill.component_type]
		if(level)
			labels += "[skill.name] ([skill.skill_level_map[level]])"
	return jointext(labels, ", ")

/// Use the existing first frame without spawning a product or running its Initialize().
/datum/crafting_recipe/proc/preview_key(list/icons)
	// Intermediate assembly steps advance the first ingredient in place.
	var/obj/product = result || requirements[1]
	var/file = initial(product.icon)
	var/state = preview_state(product)
	if(!file || isnull(state))
		return
	var/key = "[file]:[state]"
	if(!icons[key])
		if(!icon_exists(file, state))
			return
		icons[key] = icon2base64(icon(file, state, SOUTH, 1))
	return key

/datum/crafting_recipe/proc/preview_state(obj/product)
	return initial(product.icon_state)

/datum/crafting_recipe/proc/matches(obj/item/item, key)
	if(ispath(key, /singleton/material))
		var/obj/item/stack/material/sheet = item
		return istype(sheet) && sheet.material.type == key
	if(key == /obj/item/weldingtool && key == tool)
		var/obj/item/weldingtool/welder = item
		return istype(welder) && welder.isOn()
	if(ispath(key))
		return istype(item, key)
	if(key == CRAFTING_TOOL_SHARP)
		return stack ? (item.sharp && !item.noslice) : is_sharp(item)
	if(key == CRAFTING_TOOL_BLADE)
		return item.sharp && item.edge && !item.noslice && item.tool_behaviour != TOOL_WIRECUTTER
	if(key == CRAFTING_TOOL_WOODCUT)
		return item.can_woodcut()
	if(key == TOOL_SHOVEL)
		return item.is_shovel()
	return item.tool_behaviour == key

/datum/crafting_recipe/proc/find_tool(list/tools, list/parts)
	for(var/obj/item/item in tools)
		if(!(item in parts) && matches(item, tool))
			return item

/// Parts map the exact objects to amounts. Zero preserves a tool or an in-progress assembly.
/// The order follows requirements, with the reusable tool last.
/datum/crafting_recipe/proc/select_parts(list/items, quantity, list/tools = items)
	if(!isnum(quantity) || quantity < 1 || quantity != round(quantity) || quantity > (stack ? round(stack.max_res_amount / stack.res_amount) : 1))
		return
	var/list/parts = select_ingredients(items, quantity)
	if(!parts)
		return
	if(tool)
		var/obj/item/selected = find_tool(tools, parts)
		if(!selected)
			return
		parts[selected] = 0
	return parts

/datum/crafting_recipe/proc/select_ingredients(list/items, quantity)
	var/list/parts = list()
	for(var/key in requirements)
		var/remaining = requirements[key] * quantity
		for(var/obj/item/item in items)
			if((item in parts) || !matches(item, key))
				continue
			var/obj/item/stack/source = item
			var/used = istype(source) ? min(remaining, source.get_amount()) : 1
			if(!used)
				continue
			parts[item] = used
			remaining -= used
			if(!remaining)
				break
		if(remaining)
			return
	return parts

/datum/stack_recipe/proc/max_batches(units)
	if(!units)
		return 0
	return min(round(units / req_amount), round(max_res_amount / res_amount))

/datum/crafting_recipe/proc/blocked(mob/living/user, direction)
	if(!stack)
		return
	return stack.blocked(user, direction)

/datum/stack_recipe/proc/blocked(mob/living/user, direction)
	for(var/skill_type, required_level in required_skills_hard)
		var/level = astype(user.GetComponent(skill_type), SKILL_COMPONENT)?.skill_level
		if(!isnull(level) && level < required_level)
			return "Missing skill"
	if(ispath(result_type, /obj/structure/barricade))
		var/turf/site = get_turf(user)
		if(user.loc != site || !can_place_barricade(site, direction || user.dir))
			return "Blocked edge"
		if(ispath(result_type, /obj/structure/barricade/snow) && !site.is_fortification_snow())
			return "Needs snow"
	if(one_per_turf && (locate(result_type) in user.loc))
		return "Already built here"
	if(on_floor && !isfloor(user.loc))
		return "Requires flooring"

/datum/crafting_recipe/proc/wait_for_craft(mob/living/user, list/parts, delay)
	return do_after(user, delay, do_flags = DO_REPAIR_CONSTRUCT)

/datum/crafting_recipe/proc/finish(mob/living/user, list/parts, quantity, skill_diff, direction)
	if(tool == /obj/item/weldingtool)
		var/obj/item/weldingtool/welder = parts[length(parts)]
		if(!welder.use(0, user))
			return FALSE
	if(stack && tool)
		var/obj/item/implement = parts[length(parts)]
		implement.play_tool_sound(user.loc, 50)
	// Read materials, cable colours and other properties before consuming parts.
	var/obj/item/product
	if(!stack)
		product = make_item(user, parts)
	for(var/obj/item/item as anything in parts)
		if(!parts[item])
			continue
		if(istype(item, /obj/item/stack))
			var/obj/item/stack/source = item
			source.use(parts[item])
		else
			if(item.loc == user)
				user.drop_from_inventory(item)
			qdel(item)
	if(stack)
		stack.Produce(quantity * stack.res_amount, user.loc, direction, user, skill_diff)
	else if(product)
		product.add_fingerprint(user)
		if(istype(product, /obj/item/stack))
			var/obj/item/stack/output = product
			output.add_to_stacks(user)
		else
			user.put_in_hands(product)
	return TRUE

/datum/crafting_recipe/proc/make_item(mob/living/user, list/parts)
	return new result(user.loc)

/datum/crafting_recipe/restraints
	result = /obj/item/handcuffs/cable
	title = "Cable restraints"
	requirements = list(/obj/item/stack/cable_coil = 15)
	time = 15 SECONDS

/datum/crafting_recipe/restraints/blocked(mob/living/user)
	if(!ishuman(user))
		return "Requires human hands"

/datum/crafting_recipe/restraints/make_item(mob/living/user, list/parts)
	var/obj/item/stack/cable_coil/coil = parts[1]
	playsound(user.loc, 'sound/weapons/cablecuff.ogg', 30, TRUE, -2)
	return new result(user.loc, coil.color)

/datum/crafting_recipe/wired_rod
	result = /obj/item/material/wirerod
	title = "Wired rod"
	requirements = list(/obj/item/handcuffs/cable = 1, /obj/item/stack/rods = 1)

/datum/crafting_recipe/wired_rod/matches(obj/item/item, key)
	return ..() && !istype(item, /obj/item/handcuffs/cable/tape) && !istype(item, /obj/item/handcuffs/cable/green/vines)

/datum/crafting_recipe/wired_rod/make_item(mob/living/user, list/parts)
	var/obj/item/handcuffs/cable/cuffs = parts[1]
	return new result(user.loc, MATERIAL_STEEL, cuffs.color)

ABSTRACT_TYPE(/datum/crafting_recipe/colored_rod)

/datum/crafting_recipe/colored_rod/tripwire
	title = "Tripwire"
	requirements = list(/obj/item/material/wirerod = 2)
	result = /obj/item/trap/tripwire

/datum/crafting_recipe/colored_rod/make_item(mob/living/user, list/parts)
	var/obj/item/material/wirerod/rod = parts[1]
	return new result(user.loc, rod.forward_cable_color)

/datum/crafting_recipe/colored_rod/cattleprod
	title = "Cattle prod"
	requirements = list(/obj/item/material/wirerod = 1, /obj/item/wirecutters = 1)
	result = /obj/item/melee/baton/cattleprod

ABSTRACT_TYPE(/datum/crafting_recipe/material_part)

/datum/crafting_recipe/material_part/shard
	title = "Spear (shard)"
	requirements = list(/obj/item/material/shard = 1, /obj/item/material/wirerod = 1)
	result = /obj/item/material/twohanded/spear

/datum/crafting_recipe/material_part/make_item(mob/living/user, list/parts)
	var/obj/item/material/tip = parts[1]
	return new result(user.loc, tip.material.type)

/datum/crafting_recipe/material_part/spearhead
	result = /obj/item/material/twohanded/spear
	title = "Spear (spearhead)"
	requirements = list(/obj/item/material/spearhead = 1, /obj/item/material/wirerod = 1)

/datum/crafting_recipe/material_part/pike
	title = "Pike"
	requirements = list(/obj/item/material/spearhead = 1, /obj/item/material/shaft = 1)
	result = /obj/item/material/twohanded/pike

/datum/crafting_recipe/material_part/buckler
	title = "Buckler"
	requirements = list(/obj/item/material/shieldbits = 1, /obj/item/material/woodenshield = 1)
	result = /obj/item/shield/buckler

/datum/crafting_recipe/material_part/blade
	title = "Unfinished concealed knife"
	requirements = list(/obj/item/material/butterflyblade = 1, /obj/item/material/butterflyhandle = 1)
	result = /obj/item/material/butterflyconstruction

/datum/crafting_recipe/material_part/knife
	title = "Concealed knife"
	requirements = list(/obj/item/material/butterflyconstruction = 1)
	tool = TOOL_SCREWDRIVER
	result = /obj/item/material/knife/butterfly

/datum/crafting_recipe/material_part/sword
	title = "Selfmade sword"
	requirements = list(/obj/item/material/sword_blade = 1, /obj/item/material/sword_hilt = 1)
	result = /obj/item/material/sword/improvised_sword

/datum/crafting_recipe/material_part/sword/make_item(mob/living/user, list/parts)
	var/obj/item/material/sword/improvised_sword/sword = ..()
	var/obj/item/material/sword_hilt/hilt = parts[2]
	sword.hilt = hilt.material
	sword.assignDescription()
	return sword

/datum/crafting_recipe/torch
	title = "Torch"
	requirements = list(/obj/item/torch = 1, /obj/item/reagent_containers/glass/rag = 1)
	result = /obj/item/flashlight/flare/torch

/datum/crafting_recipe/crown
	result = /obj/item/clothing/head/lavender_crown
	title = "Flower crown"
	requirements = list(/obj/item/woodcirclet = 1, /obj/item/seeds = 1)

/datum/crafting_recipe/crown/describe_requirements()
	return "1 × wood circlet, 1 × flower seed packet"

/datum/crafting_recipe/crown/matches(obj/item/item, key)
	if(key == /obj/item/seeds)
		var/obj/item/seeds/seeds = item
		return istype(seeds) && istype(seeds.seed, /datum/seed/flower)
	return ..()

/datum/crafting_recipe/crown/make_item(mob/living/user, list/parts)
	var/obj/item/seeds/seeds = parts[2]
	if(istype(seeds.seed, /datum/seed/flower/poppy))
		return new /obj/item/clothing/head/poppy_crown(user.loc)
	if(istype(seeds.seed, /datum/seed/flower/sunflower))
		return new /obj/item/clothing/head/sunflower_crown(user.loc)
	return new result(user.loc)

/datum/crafting_recipe/splint
	title = "Makeshift splint"
	requirements = list(/obj/item/stack/rods = 1)
	tool = /obj/item/tape_roll
	result = /obj/item/stack/medical/splint/makeshift

/datum/crafting_recipe/sheet
	title = "Steel sheet"
	requirements = list(/obj/item/stack/rods = 2)
	tool = /obj/item/weldingtool
	result = /obj/item/stack/material/steel

/datum/crafting_recipe/light_tile
	title = "Light tile"
	requirements = list(MATERIAL_GLASS_WIRED = 1, MATERIAL_STEEL = 1)
	result = /obj/item/stack/tile/light

/datum/crafting_recipe/steel_wool
	title = "Steel wool"
	requirements = list(MATERIAL_STEEL = 5)
	tool = CRAFTING_TOOL_SHARP
	result = /obj/item/steelwool
	time = 10 SECONDS

/datum/crafting_recipe/rag
	result = /obj/item/reagent_containers/glass/rag
	title = "Rags (1–3)"
	requirements = list(MATERIAL_CLOTH = 1)
	tool = CRAFTING_TOOL_SHARP
	time = 2 SECONDS

/datum/crafting_recipe/rag/wait_for_craft(mob/living/user, list/parts, delay)
	var/obj/item/blade = parts[2]
	return blade.use_tool(parts[1], user, delay, volume = 50)

/datum/crafting_recipe/rag/make_item(mob/living/user, list/parts)
	for(var/index in 1 to rand(1, 3))
		new result(user.loc)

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
