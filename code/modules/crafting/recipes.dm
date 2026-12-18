/// Static product declarations are collected before the world starts. Keep them
/// independent of GLOB and subsystems, which have not initialized yet.
/proc/crafting_definitions(key)
	var/static/list/by_input = list()
	return key ? by_input[key] : by_input

/// A single stack, material, or material family uses stack construction. Structures
/// can omit the amount to use build_amt. Set assembly for a single-stack recipe
/// that needs ordinary item creation, such as steel wool crafted into the hands.
/proc/register_crafting_definition(
	obj/product, list/requirements, title, tool, time = 0, assembly = FALSE, obj/group_as,
	res_amount = 1, max_res_amount = 1, one_per_turf = FALSE, on_floor = FALSE,
	supplied_material, alist/required_skills_soft, alist/required_skills_hard
)
	var/list/definitions = crafting_definitions()
	var/input = requirements[1]
	if(!assembly && length(requirements) == 1 && (ispath(input, /obj/item/stack) || ispath(input, /singleton/material) || istext(input)))
		var/recipe_type = initial(product.stack_recipe_type)
		var/datum/stack_recipe/stack = new recipe_type(
			title, product, requirements[input] || 1, res_amount, max_res_amount,
			time, one_per_turf, on_floor, supplied_material, required_skills_soft, required_skills_hard, tool
		)
		LAZYADD(definitions[input], stack)
	else
		var/datum/crafting_recipe/recipe = new(title, product, requirements, tool, time)
		recipe.group_as = group_as
		LAZYADD(definitions[/datum/crafting_recipe], recipe)

/// A recipe definition is shared by all users. Never store selected items on it.
/datum/crafting_recipe
	var/title
	var/result
	/// Opt an assembly into a shared menu row. The first ingredient labels each choice.
	var/obj/group_as
	/// Item paths (subtypes accepted) or exact material paths mapped to units consumed.
	var/list/requirements
	/// Optional reusable tool behaviour, item path or capability.
	var/tool
	var/time = 0
	var/datum/stack_recipe/stack

/datum/crafting_recipe/New(title, result, list/requirements, tool, time = 0)
	..()
	if(result)
		src.title = title
		src.result = result
		src.requirements = requirements
		src.tool = tool
		src.time = time
	if(!src.title && src.result)
		var/obj/product = src.result
		src.title = initial(product.name)

/// A null key leaves the recipe on its own row, even if another recipe has the same result.
/datum/crafting_recipe/proc/get_group_key()
	if(stack && ispath(requirements[1], /singleton/material))
		return stack.get_group_key()
	return group_as

/datum/stack_recipe/proc/get_group_key()
	return result_type

/datum/crafting_recipe/proc/get_menu_title()
	if(group_as)
		return initial(group_as.name)
	return stack?.menu_title || title

/datum/crafting_recipe/proc/get_variant_name()
	var/input = requirements[1]
	if(ispath(input, /singleton/material))
		var/singleton/material/material = SSmaterials.get_material_by_id(input)
		return material.display_name
	var/obj/item/part = input
	return initial(part.name)

/datum/crafting_recipe/proc/get_category()
	var/obj/product = result
	return initial(product.crafting_category) || "Other"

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

/// Optional overrides for tool paths, behaviours and capabilities. Register by
/// requirement so the same type can still be an ordinary consumed ingredient.
ABSTRACT_TYPE(/singleton/crafting_tool)
	var/requirement
	var/label
	var/frame_sound

/singleton/crafting_tool/proc/matches(obj/item/item, datum/crafting_recipe/recipe)
	return item.tool_behaviour == requirement

/singleton/crafting_tool/proc/use_tool(obj/item/item, mob/living/user)
	return TRUE

/datum/crafting_recipe/proc/get_tool_rule()
	if(!tool)
		return
	var/static/list/rules
	if(!rules)
		rules = list()
		for(var/singleton/crafting_tool/rule as anything in GET_SINGLETON_SUBTYPE_LIST(/singleton/crafting_tool))
			rules[rule.requirement] = rule
	return rules[tool]

/datum/crafting_recipe/proc/describe_tool()
	if(!tool)
		return
	var/singleton/crafting_tool/rule = get_tool_rule()
	if(rule?.label)
		return rule.label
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
		var/obj/item/stack/source = item
		return istype(source) && source.crafting_key() == key
	return istype(item, key)

/datum/crafting_recipe/proc/find_tool(list/tools, list/parts)
	var/singleton/crafting_tool/rule = get_tool_rule()
	for(var/obj/item/item in tools)
		if(item in parts)
			continue
		if(rule)
			if(rule.matches(item, src))
				return item
			continue
		if(ispath(tool) ? istype(item, tool) : item.tool_behaviour == tool)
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
			var/used = min(remaining, item.crafting_units())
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
	return check_placement(user, direction || user.dir)

/datum/stack_recipe/proc/check_placement(mob/living/user, direction)
	if(one_per_turf && (locate(result_type) in user.loc))
		return "Already built here"
	if(on_floor && !isfloor(user.loc))
		return "Requires flooring"

/datum/crafting_recipe/proc/wait_for_craft(mob/living/user, list/parts, delay)
	return do_after(user, delay, do_flags = DO_REPAIR_CONSTRUCT)

/datum/crafting_recipe/proc/finish(mob/living/user, list/parts, quantity, skill_diff, direction)
	if(tool)
		var/obj/item/implement = parts[length(parts)]
		var/singleton/crafting_tool/rule = get_tool_rule()
		if(rule && !rule.use_tool(implement, user))
			return FALSE
		if(stack)
			implement.play_tool_sound(user.loc, 50)
	// Read materials, cable colours and other properties before consuming parts.
	var/obj/item/product
	if(!stack)
		product = make_item(user, parts)
	for(var/obj/item/item as anything in parts)
		if(parts[item])
			item.consume_for_crafting(user, parts[item])
	if(stack)
		stack.Produce(quantity * stack.res_amount, user.loc, direction, user, skill_diff)
	else if(product)
		product.add_fingerprint(user)
		product.on_assembled(user)
	return TRUE

/datum/crafting_recipe/proc/make_item(mob/living/user, list/parts)
	return new result(user.loc)
