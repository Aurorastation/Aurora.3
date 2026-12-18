/singleton/material/proc/get_recipes()
	if(!recipes)
		recipes = list()
		generate_recipes()
	return recipes

/singleton/material/proc/generate_recipes()
	// Fixed sheet recipes apply to subtypes too, e.g. marble also works as stone.
	var/list/definitions = crafting_definitions()
	for(var/input in definitions)
		if(ispath(input, /singleton/material) && istype(src, input))
			recipes += definitions[input]

	if(integrity >= 15 && hardness >= 10)
		add_material_recipes(CRAFTING_SHAPED)
	if(integrity >= 50 && hardness >= 10)
		add_material_recipes(CRAFTING_STRUCTURAL)
	if(hardness >= 10)
		add_material_recipes(CRAFTING_HARD)
	if(hardness > 50)
		add_material_recipes(CRAFTING_VERY_HARD)

/// Resolve tools and constructor material without changing the shared product definition.
/singleton/material/proc/add_material_recipes(family)
	for(var/datum/stack_recipe/template as anything in crafting_definitions(family))
		var/tool = template.required_tool
		switch(tool)
			if(CRAFTING_TOOL_SHAPING)
				tool = TOOL_HAMMER
				if(istype(src, /singleton/material/wood))
					tool = CRAFTING_TOOL_BLADE
				else if(istype(src, /singleton/material/plastic))
					tool = CRAFTING_TOOL_SHARP
			if(CRAFTING_TOOL_ASSEMBLY)
				tool = istype(src, /singleton/material/wood) ? TOOL_HAMMER : TOOL_WRENCH
		var/datum/stack_recipe/recipe = new(
			"[display_name] [template.title]", template.result_type, template.req_amount,
			template.res_amount, template.max_res_amount, template.time, template.one_per_turf,
			template.on_floor, type, template.required_skills_soft, template.required_skills_hard, tool
		)
		recipe.menu_title = template.title
		recipes += recipe
