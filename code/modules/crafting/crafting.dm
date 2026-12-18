// Personal crafting adapted from Azure Peak's personal_crafting component and MiaCraft.
// https://github.com/Azure-Peak/Azure-Peak/tree/main/code/datums/components/crafting

/mob/living/verb/crafting()
	set name = "Crafting"
	set category = "IC"
	set desc = "Craft with items in your hands, pockets and on adjacent tiles."

	if(!IsAdvancedToolUser() || !isturf(loc))
		return
	var/datum/component/personal_crafting/menu = LoadComponent(/datum/component/personal_crafting)
	menu.ui_interact(src)

/datum/component/personal_crafting
	var/busy = FALSE
	/// Recipe definitions indexed by server-generated IDs, shared across all crafting menus.
	var/static/list/catalog
	/// One row per product and tool requirement. Each material option keeps its own catalog ID.
	var/static/list/descriptions
	/// Many material variants use the same unmodified sprite.
	var/static/list/result_icons

/datum/component/personal_crafting/Initialize()
	. = ..()
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE
	if(catalog)
		return
	catalog = list()
	result_icons = list()
	for(var/recipe_type in subtypesof(/datum/crafting_recipe))
		if(is_abstract(recipe_type))
			continue
		var/datum/crafting_recipe/recipe = new recipe_type
		register_recipe(recipe)

	register_stack_recipes(GLOB.rod_recipes, /obj/item/stack/rods)
	register_stack_recipes(GLOB.wax_recipes, /obj/item/stack/wax)
	// Only materials that actually exist as sheets. Use the material, not the
	// concrete stack type, so /ten, /full and synthesizers share the same recipes.
	var/list/seen = list(MATERIAL_WET_LEATHER)
	for(var/obj/item/stack/material/sheet as anything in typesof(/obj/item/stack/material))
		var/material_type = initial(sheet.default_type)
		if(!material_type || (material_type in seen))
			continue
		seen += material_type
		var/singleton/material/material = SSmaterials.get_material_by_id(material_type)
		if(!material)
			continue
		register_stack_recipes(material.get_recipes(), material_type)
		if(material.rod_product)
			register_recipe(new /datum/crafting_recipe("Reinforced [material.display_name]", material.rod_product, list((material_type) = 1, /obj/item/stack/rods = 1)))
		if(material.wire_product)
			register_recipe(new /datum/crafting_recipe("Wired [material.display_name]", material.wire_product, list((material_type) = 1, /obj/item/stack/cable_coil = 5)))

	build_descriptions()

/datum/component/personal_crafting/proc/register_stack_recipes(list/recipes, ingredient)
	for(var/entry in recipes)
		if(istype(entry, /datum/stack_recipe_list))
			var/datum/stack_recipe_list/sublist = entry
			register_stack_recipes(sublist.recipes, ingredient)
		else if(istype(entry, /datum/stack_recipe))
			var/datum/stack_recipe/stack = entry
			var/datum/crafting_recipe/recipe = new(stack.title, stack.result_type, list((ingredient) = stack.req_amount))
			recipe.stack = stack
			recipe.tool = stack.required_tool
			recipe.time = stack.time
			register_recipe(recipe)

/datum/component/personal_crafting/proc/register_recipe(datum/crafting_recipe/recipe)
	var/id = "[length(catalog) + 1]"
	catalog[id] = recipe

/// Group only interchangeable inputs. Assembly stages and upgrades can share a
/// result path with another recipe but must remain independent actions.
/datum/component/personal_crafting/proc/build_descriptions()
	var/list/groups = list()
	for(var/id in catalog)
		var/datum/crafting_recipe/recipe = catalog[id]
		var/key = id
		var/title = recipe.title
		var/material_name
		var/ingredient = recipe.requirements[1]
		if(recipe.stack && ispath(ingredient, /singleton/material))
			var/singleton/material/material = SSmaterials.get_material_by_id(ingredient)
			material_name = material.display_name
			key = recipe.result
			if(istype(recipe.stack, /datum/stack_recipe/window) && ispath(recipe.result, /obj/structure/window))
				var/datum/stack_recipe/window/window = recipe.stack
				key = window.full_tile ? "full_window" : "directional_window"
			if(recipe.stack.use_material && findtext(title, "[material_name] ") == 1)
				title = copytext(title, length(material_name) + 2)
		else if(recipe.result == /obj/item/material/twohanded/spear)
			var/obj/item/tip = ingredient
			key = recipe.result
			title = "Spear"
			material_name = initial(tip.name)
		else if(ispath(ingredient, /singleton/material/glass) && recipe.requirements[/obj/item/stack/rods])
			var/singleton/material/glass/glass = SSmaterials.get_material_by_id(ingredient)
			key = "reinforced_glass"
			title = "Reinforced Glass"
			material_name = glass.display_name

		// A material choice must never change the required tool.
		var/list/by_tool = groups[key]
		if(!by_tool)
			by_tool = list()
			groups[key] = by_tool
		var/tool_key = recipe.tool || "none"
		var/list/group = by_tool[tool_key]
		if(!group)
			group = list(
				"id" = id,
				"title" = capitalize_first_letters(title),
				"category" = recipe.get_category(),
				"variants" = list()
			)
			by_tool[tool_key] = group
		group["variants"] += list(list(
			"id" = id,
			"material" = material_name ? capitalize_first_letters(material_name) : null,
			"ingredients" = recipe.describe_requirements(),
			"tool" = recipe.describe_tool(),
			"skills" = recipe.stack?.describe_skills(),
			"sprite" = recipe.preview_key(result_icons),
			"yield" = recipe.stack?.res_amount || 1,
			"time" = recipe.time / 10
		))

	// Keep separate recipes for the same product next to one another.
	descriptions = list()
	for(var/product in groups)
		var/list/rows = groups[product]
		for(var/tool in rows)
			descriptions += list(rows[tool])

/datum/component/personal_crafting/ui_host(mob/user)
	return parent

/datum/component/personal_crafting/ui_status(mob/user, datum/ui_state/state)
	if(user != parent || !isturf(user.loc) || !user.IsAdvancedToolUser())
		return UI_CLOSE
	if(user.restrained() || !user.can_fine_manipulate())
		return UI_UPDATE
	return user.shared_ui_interaction(user)

/datum/component/personal_crafting/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Crafting", "Crafting")
		ui.open()

/// Only loose, reachable items and the user's own accessible inventory.
/// Robots can spend charge from the active module, never consume a module as a part.
/datum/component/personal_crafting/proc/get_environment(mob/living/user)
	var/list/items = list()
	var/list/held = user.get_held_items()
	if(ishuman(user))
		var/mob/living/carbon/human/human = user
		LAZYADD(held, human.l_store)
		LAZYADD(held, human.r_store)
	for(var/obj/item/item in held)
		if(QDELETED(item))
			continue
		var/obj/item/stack/stack = item
		if(istype(stack) && stack.uses_charge)
			if(isrobot(user) && item == user.get_active_hand())
				items |= item
		else if(!isrobot(user) && item.loc == user && item.canremove && user.can_use_held_item(item) && user.canUnEquip(item))
			items |= item
	if(iscarbon(user))
		add_nearby_items(user, items)
	return items

/// Robot modules can supply tools alongside the active synthesizer, never ingredients.
/datum/component/personal_crafting/proc/get_tools(mob/living/user, list/items)
	if(!isrobot(user))
		return items
	var/mob/living/silicon/robot/robot = user
	var/list/tools = list()
	for(var/obj/item/module in list(robot.module_state_1, robot.module_state_2, robot.module_state_3))
		if(!QDELETED(module) && !istype(module, /obj/item/stack))
			tools += module
	add_nearby_items(user, tools)
	return tools

/datum/component/personal_crafting/proc/add_nearby_items(mob/living/user, list/items)
	for(var/turf/tile in range(1, user))
		if(!tile.Adjacent(user))
			continue
		for(var/obj/item/item in tile)
			if(QDELETED(item) || item.anchored || !item.canremove || item.invisibility > user.see_invisible)
				continue
			if(istype(item, /obj/item/stack))
				var/obj/item/stack/stack = item
				if(stack.uses_charge)
					continue
			items += item

/datum/component/personal_crafting/ui_static_data(mob/user)
	return list("recipes" = descriptions, "icons" = result_icons)

/datum/component/personal_crafting/ui_data(mob/user)
	var/list/items = get_environment(user)
	var/list/tools = get_tools(user, items)
	var/list/tool_available = list()
	// Count each stack once, even when a material offers hundreds of recipes.
	var/list/stack_counts = list()
	for(var/obj/item/stack/source in items)
		var/key = source.stacktype
		if(istype(source, /obj/item/stack/material))
			var/obj/item/stack/material/sheet = source
			key = sheet.material.type
		var/amount = source.get_amount()
		if(key && amount > 0)
			stack_counts[key] += amount
	var/list/available = list()
	var/list/blocked = list()
	for(var/id in catalog)
		var/datum/crafting_recipe/recipe = catalog[id]
		var/maximum = 1
		if(recipe.stack)
			maximum = recipe.stack.max_batches(stack_counts[recipe.requirements[1]])
			if(!maximum)
				continue
			// Stack recipes share a handful of tool checks across many materials.
			if(recipe.tool)
				if(isnull(tool_available[recipe.tool]))
					tool_available[recipe.tool] = !!recipe.find_tool(tools)
				if(!tool_available[recipe.tool])
					blocked[id] = "Missing tool"
					continue
		else
			var/list/parts = recipe.select_ingredients(items, 1)
			if(!parts)
				continue
			if(recipe.tool && !recipe.find_tool(tools, parts))
				blocked[id] = "Missing tool"
				continue
		var/reason = recipe.blocked(user)
		if(reason)
			blocked[id] = reason
		else
			available[id] = maximum
	return list("busy" = busy, "available" = available, "blocked" = blocked)

/datum/component/personal_crafting/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || busy || action != "craft" || ui.user != parent || usr != parent || ui_status(ui.user, state) != UI_INTERACTIVE)
		return
	var/id = params["id"]
	if(!istext(id) || !catalog[id])
		return
	var/quantity = params["quantity"]
	if(!isnum(quantity) || quantity < 1 || quantity != round(quantity))
		return
	busy = TRUE
	SStgui.update_uis(src)
	craft(ui.user, catalog[id], quantity)
	busy = FALSE
	return TRUE

/datum/component/personal_crafting/proc/craft(mob/living/user, datum/crafting_recipe/recipe, quantity)
	var/list/items = get_environment(user)
	var/list/parts = recipe.select_parts(items, quantity, get_tools(user, items))
	if(!parts || recipe.blocked(user))
		to_chat(user, SPAN_WARNING("You can no longer make [recipe.title] here."))
		return FALSE
	// Recheck the original edge if the builder turns during construction.
	var/turf/barricade_turf = ispath(recipe.result, /obj/structure/barricade) ? get_turf(user) : null
	var/build_dir = user.dir
	var/skill_diff = 0
	var/delay = recipe.time
	if(recipe.stack)
		for(var/skill_type, required_level in recipe.stack.required_skills_soft)
			skill_diff += required_level - astype(user.GetComponent(skill_type), SKILL_COMPONENT)?.skill_level
		SEND_SIGNAL(user, COMSIG_GET_CRAFTING_MODIFIERS, &delay)
		delay += delay * ftanh(0.5 * skill_diff)
	if(delay)
		to_chat(user, SPAN_NOTICE("You start making [recipe.title]."))
		if(!recipe.wait_for_craft(user, parts, delay))
			return FALSE
		// Never substitute a different person's items after an interruption.
		if(QDELETED(user) || ui_status(user) != UI_INTERACTIVE)
			return FALSE
		if((barricade_turf && user.loc != barricade_turf) || recipe.blocked(user, build_dir))
			return FALSE
		var/list/current = get_environment(user)
		var/list/current_tools = get_tools(user, current)
		for(var/obj/item/part as anything in parts)
			var/list/accessible = parts[part] ? current : current_tools
			if(QDELETED(part) || !(part in accessible))
				return FALSE
		var/list/verified = recipe.select_parts(parts, quantity)
		if(!verified)
			return FALSE
		for(var/obj/item/part as anything in parts)
			if(verified[part] != parts[part])
				return FALSE

	if(!recipe.finish(user, parts, quantity, skill_diff, barricade_turf ? build_dir : user.dir))
		return FALSE
	to_chat(user, SPAN_NOTICE("You finish making [recipe.title]."))
	return TRUE
