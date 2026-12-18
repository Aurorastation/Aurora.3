/*
 *  Unit Tests for various recipes.
 *
 */

/datum/unit_test/research_design_cost
	name = "RECIPES: Design Cost"
	groups = list("generic", "research")

/datum/unit_test/research_design_cost/start_test()
	var/tested_count = 0
	var/error_count = 0
	for(var/datum/design/D in GLOB.designs)
		if(ispath(D.build_path, /obj/item))
			var/obj/item/I = D.Fabricate()
			if(I.matter && D.materials && I.recyclable) // non-recyclable items can't be exploited
				var/list/product_matter = I.matter.Copy()
				var/list/design_materials = D.materials.Copy()
				SSmaterials.normalize_material_amounts(product_matter)
				SSmaterials.normalize_material_amounts(design_materials)
				for(var/mat in product_matter)
					tested_count++
					if(mat in design_materials)
						if(product_matter[mat] > design_materials[mat])
							TEST_FAIL("Design '[D.name]' costs less material '[SSmaterials.material_display_name(mat)]' ([design_materials[mat]]) than the product is worth ([product_matter[mat]]).")
							error_count++
					else
						TEST_FAIL("Design '[D.name]' does not require material '[SSmaterials.material_display_name(mat)]' even though the product is worth [product_matter[mat]].")
						error_count++
			qdel(I)
		qdel(D)

	if(error_count)
		TEST_FAIL("[error_count] design error(s) found. Every research design should cost more than what its product is worth when recycled.")
	else
		TEST_PASS("All [tested_count] research designs with recyclable products have correct material costs.")

	return 1


/datum/unit_test/stack_recipe_cost
	name = "RECIPES: Stack Recipes"
	groups = list("generic", "crafting")

/datum/unit_test/stack_recipe_cost/start_test()
	var/tested_count = 0
	var/error_count = 0
	var/list/materials = GET_SINGLETON_SUBTYPE_LIST(/singleton/material)
	for(var/singleton/material/D in materials)
		var/list/recipes = D.get_recipes()
		var/list/temp_matter = D.get_matter()
		SSmaterials.normalize_material_amounts(temp_matter)
		for(var/datum/stack_recipe/R in recipes)
			if(!ispath(R.result_type, /obj/item))
				continue
			var/obj/item/I = R.Produce()
			if(I.matter && I.recyclable) // non-recyclable items can't be exploited
				tested_count++
				var/list/product_matter = I.matter.Copy()
				SSmaterials.normalize_material_amounts(product_matter)
				for(var/mat in product_matter)
					if(mat in temp_matter)
						var/item_matter_value = product_matter[mat] * R.res_amount
						var/consumed_matter_value = temp_matter[mat] * R.req_amount
						if(item_matter_value > consumed_matter_value)
							TEST_FAIL("Recipe '[R.title]' on material '[D.name]' consumes less material '[SSmaterials.material_display_name(mat)]' ([R.req_amount] × [temp_matter[mat]] = [consumed_matter_value]) than the product is worth ([R.res_amount] × [product_matter[mat]] = [item_matter_value]).")
							error_count++
					else
						TEST_WARN("Recipe '[R.title]' on material '[D.name]' creates product with material '[SSmaterials.material_display_name(mat)]', but that material is not required by the recipe.")
			qdel(I)

	TEST_ASSERT(tested_count, "Expected to check recyclable products from material recipes.")
	if(error_count)
		TEST_FAIL("[error_count] stack recipe error(s) found. Every stack recipe should cost more than what its product is worth when recycled.")
	else
		TEST_PASS("All [tested_count] stack recipes with recyclable /obj/item products have correct material costs.")

	return 1

/datum/unit_test/personal_crafting
	name = "RECIPES: Personal crafting"
	groups = list("generic", "crafting")

/datum/unit_test/personal_crafting/start_test()
	var/turf/tile = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	var/mob/living/carbon/human/user = new(tile)
	// Keep the clientless crafter within the disconnect grace period during timed builds.
	user.disconnect_time = world.realtime
	ADD_TRAIT(user, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, type)
	var/obj/item/stack/material/steel/full/steel = new(tile)
	user.put_in_hands(steel)
	steel.attack_self(user)
	TEST_ASSERT(!user.GetComponent(/datum/component/personal_crafting), "Using a stack must not open crafting.")
	user.crafting()
	var/datum/component/personal_crafting/menu = user.GetComponent(/datum/component/personal_crafting)
	TEST_ASSERT(menu, "The Crafting button should open the menu.")
	var/datum/tgui/ui = new(user, menu, "Crafting")
	ui.process_status()
	TEST_ASSERT_EQUAL(ui.status, UI_INTERACTIVE, "The crafter must be able to interact.")
	var/list/data = menu.ui_data(user)
	var/list/catalog_data = menu.ui_static_data(user)
	var/list/listed = list()
	var/sheet_recipes = 0
	var/splint_recipes = 0
	var/snowball_id
	var/berm_id
	var/wooden_barricade_id
	var/wood_ring_id
	var/list/ring_tools = list()
	var/list/variant_rows = list("Spear", "Reinforced Glass", "Directional Window", "Full Window", "Windoor")
	for(var/list/group in catalog_data["recipes"])
		var/list/variants = group["variants"]
		var/list/materials = list()
		var/datum/crafting_recipe/first_recipe = menu.catalog[group["id"]]
		if(group["title"] == "Ring")
			TEST_ASSERT(!(first_recipe.tool in ring_tools), "Ring materials using the same tool should share one row.")
			ring_tools += first_recipe.tool
		if(group["title"] in variant_rows)
			variant_rows -= group["title"]
		for(var/list/entry in variants)
			var/id = entry["id"]
			TEST_ASSERT(!listed[id] && menu.catalog[id], "Each recipe ID must appear exactly once.")
			listed[id] = TRUE
			if(length(variants) > 1)
				var/label = entry["material"]
				TEST_ASSERT(label && !(label in materials), "Material choices must be distinct for [group["title"]].")
				materials += label
			if(group["title"] == "Ring" && entry["material"] == "Wood")
				wood_ring_id = id
			var/datum/crafting_recipe/definition = menu.catalog[id]
			TEST_ASSERT(definition.title && group["title"], "Each crafting recipe needs a title.")
			TEST_ASSERT_EQUAL(definition.tool, first_recipe.tool, "Changing the material for [definition.title] must not change the tool.")
			TEST_ASSERT(group["category"] && group["category"] != "Other", "Missing product category for [definition.title].")
			if(ispath(definition.result, /obj/item/stack/material/steel))
				sheet_recipes++
				TEST_ASSERT(!definition.stack, "Turning rods into a sheet must preserve single-item assembly.")
				TEST_ASSERT_EQUAL(group["title"], "Steel Sheet", "An explicit recipe title should override the product name.")
				TEST_ASSERT_EQUAL(definition.result, /obj/item/stack/material/steel, "Partial and full stacks must not register their own steel recipes.")
				TEST_ASSERT_EQUAL(definition.requirements[/obj/item/stack/rods], 2, "Steel sheets must cost two rods.")
				TEST_ASSERT_EQUAL(definition.tool, /obj/item/weldingtool, "Steel sheets require a welder.")
			if(definition.result == /obj/item/stack/medical/splint/makeshift)
				splint_recipes++
				TEST_ASSERT_EQUAL(group["category"], CRAFTING_CATEGORY_MEDICAL, "Makeshift splints inherit the medical stack category.")
				TEST_ASSERT_EQUAL(definition.tool, /obj/item/tape_roll, "Makeshift splints require tape.")
			if(definition.result == /obj/item/material/snowball)
				snowball_id = id
				TEST_ASSERT_EQUAL(group["title"], "Snowball", "Stack construction must respect explicit recipe titles.")
			if(ispath(definition.result, /obj/structure/barricade))
				TEST_ASSERT(definition.stack.lock_placement, "Barricade recipes must keep the original edge.")
				TEST_ASSERT_EQUAL(definition.blocked(user, NORTHEAST), "Blocked edge", "Barricades cannot be placed diagonally.")
			if(definition.result == /obj/structure/barricade/wooden)
				wooden_barricade_id = id
			if(definition.result == /obj/structure/barricade/snow)
				berm_id = id
			if(ispath(definition.result, /obj/structure/door_assembly))
				TEST_ASSERT_EQUAL(definition.tool, /obj/item/weldingtool, "Every airlock frame needs a welding tool.")
			if(istype(definition.stack, /datum/stack_recipe/window) && ispath(definition.result, /obj/structure/window))
				var/datum/stack_recipe/window/window = definition.stack
				TEST_ASSERT_EQUAL(group["title"], window.full_tile ? "Full Window" : "Directional Window", "Window shapes must stay in separate rows.")
			if(definition.result == /obj/item/flashlight/flare/torch || definition.result == /obj/item/wrench)
				var/obj/product_type = definition.result
				TEST_ASSERT_EQUAL(definition.title, initial(product_type.name), "Recipes without a title should use the product name.")
			if(definition.result == /obj/item/flashlight/flare/torch)
				TEST_ASSERT(!definition.stack && length(definition.requirements) == 2, "A torch should require both parts.")
			if(definition.result == /obj/item/wrench)
				TEST_ASSERT(definition.stack && definition.tool == TOOL_HAMMER, "A wrench should use stack construction and require a hammer.")
				TEST_ASSERT_EQUAL(group["category"], "Tools", "A wrench belongs with tools regardless of its ingredients.")
			if(istype(definition, /datum/crafting_recipe/frame) || definition.result == /obj/item/material/twohanded/spear)
				TEST_ASSERT_EQUAL(group["category"], "Weapons", "Weapon builds and improvised weapons should share a category.")
			if(definition.result == /obj/item/stack/material/glass/wired)
				TEST_ASSERT_EQUAL(group["category"], "Flooring", "A wired glass tile belongs with flooring.")
			TEST_ASSERT(entry["sprite"] && catalog_data["icons"][entry["sprite"]], "Missing result sprite for [definition.title].")
			TEST_ASSERT(entry["ingredients"] && !findtext(entry["ingredients"], "(kept)"), "Tools must be separate from ingredients for [definition.title].")
			if(definition.tool)
				TEST_ASSERT(entry["tool"], "Missing tool label for [definition.title].")
			if(length(definition.stack?.required_skills_hard))
				TEST_ASSERT(entry["skills"], "Missing skill requirements for [definition.title].")
		switch(group["title"])
			if("Spear")
				TEST_ASSERT(("Shard" in materials) && ("Spearhead" in materials), "Spear tips should share one dropdown.")
			if("Reinforced Glass")
				TEST_ASSERT(("Glass" in materials) && ("Borosilicate Glass" in materials), "Reinforced glass should group both sheet types.")
			if("Directional Window", "Full Window")
				TEST_ASSERT(("Glass" in materials) && ("Reinforced Glass" in materials), "Each window shape should group its pane materials.")
			if("Windoor")
				TEST_ASSERT_EQUAL(first_recipe.result, /obj/structure/windoor_assembly, "Windoors need a separate row from panes.")
	TEST_ASSERT(!length(variant_rows), "Missing crafting rows: [english_list(variant_rows)].")
	TEST_ASSERT_EQUAL(sheet_recipes, 1, "Expected a single steel sheet recipe.")
	TEST_ASSERT_EQUAL(splint_recipes, 1, "Expected a single makeshift splint recipe.")
	TEST_ASSERT_EQUAL(length(listed), length(menu.catalog), "Grouping must preserve every recipe.")
	TEST_ASSERT(wood_ring_id && (TOOL_HAMMER in ring_tools) && (CRAFTING_TOOL_BLADE in ring_tools) && (CRAFTING_TOOL_SHARP in ring_tools), "Rings should have separate recipes for hammer, cutting blade and sharp tool.")
	TEST_ASSERT(snowball_id && berm_id, "Snowballs and snow berms should be listed in Crafting.")
	var/obj/item/stack/snow/snow = new(tile, 5)
	var/datum/crafting_recipe/berm = menu.catalog[berm_id]
	TEST_ASSERT(istype(berm.stack, /datum/stack_recipe/barricade/snow), "Berms require snow-specific placement checks.")
	var/singleton/material/wet_leather = SSmaterials.get_material_by_id(MATERIAL_WET_LEATHER)
	TEST_ASSERT(!length(wet_leather.get_recipes()), "Wet leather needs drying before it can supply sheet recipes.")
	if(!tile.is_fortification_snow())
		world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = berm_id, "quantity" = 1)))
		TEST_ASSERT_EQUAL(snow.get_amount(), 5, "A berm on bare flooring must not spend snow.")
	data = menu.ui_data(user)
	TEST_ASSERT(data["available"][snowball_id], "A pile of snow within reach should enable the snowball recipe.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = snowball_id, "quantity" = 1)))
	var/obj/item/material/snowball/ball = locate() in tile
	TEST_ASSERT_EQUAL(snow.get_amount(), 4, "Crafting a snowball should consume one pile of snow.")
	TEST_ASSERT(ball, "The snowball should appear on the crafting tile.")
	qdel(ball)
	qdel(snow)
	var/rod_id
	var/barbed_id
	var/cannon_id
	var/box_id
	var/datum/crafting_recipe/bench
	var/datum/crafting_recipe/stock
	var/wire_id
	var/datum/crafting_recipe/wire
	var/datum/crafting_recipe/tripwire
	var/frame_id
	var/weld_id
	var/knife_id
	var/jammer_id
	for(var/id in menu.catalog)
		var/datum/crafting_recipe/recipe = menu.catalog[id]
		if(recipe.stack)
			TEST_ASSERT(recipe.stack.req_amount > 0 && recipe.stack.res_amount > 0, "Invalid cost or yield for [recipe.title].")
		if(recipe.result == /obj/item/stack/rods && recipe.requirements[MATERIAL_STEEL])
			rod_id = id
		if(recipe.result == /obj/item/stack/barbed_wire)
			barbed_id = id
		if(recipe.result == /obj/item/cannonframe)
			cannon_id = id
		if(recipe.result == /obj/item/storage/box/blank)
			box_id = id
		if(recipe.result == /obj/structure/flora/log_bench)
			bench = recipe
		if(recipe.stack && recipe.result == /obj/item/stock)
			stock = recipe
		if(recipe.result == /obj/item/stack/material/glass/wired)
			wire = recipe
			wire_id = id
		if(istype(recipe, /datum/crafting_recipe/frame/crossbowframe_1))
			frame_id = id
		if(istype(recipe, /datum/crafting_recipe/frame/crossbowframe_2))
			weld_id = id
		if(istype(recipe, /datum/crafting_recipe/material_part/knife))
			knife_id = id
		if(istype(recipe, /datum/crafting_recipe/jammer))
			jammer_id = id
		if(recipe.result == /obj/item/trap/tripwire)
			tripwire = recipe
	TEST_ASSERT(rod_id && wire_id && tripwire, "Missing stack or improvised recipe.")
	TEST_ASSERT(barbed_id && cannon_id && box_id && bench && stock, "Missing tool test recipe.")
	TEST_ASSERT(!data["available"][rod_id] && data["blocked"][rod_id] == "Missing tool", "Steel alone cannot make rods.")
	var/obj/item/wirecutters/cutters = new(tile)
	data = menu.ui_data(user)
	TEST_ASSERT(data["available"][barbed_id] && !data["available"][rod_id], "Cutters should enable barbed wire but not rods.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = rod_id, "quantity" = 1)))
	TEST_ASSERT_EQUAL(steel.get_amount(), 50, "The wrong tool must not spend steel.")
	var/obj/item/melee/hammer/hammer = new(tile)
	data = menu.ui_data(user)
	TEST_ASSERT_EQUAL(data["available"][rod_id], 30, "Batch size should respect the result stack limit.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = rod_id, "quantity" = 31)))
	TEST_ASSERT_EQUAL(steel.get_amount(), 50, "An oversized batch must not spend steel.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = rod_id, "quantity" = 2)))
	var/obj/item/stack/rods/rods = locate() in tile
	TEST_ASSERT(rods && rods.get_amount() == 4 && steel.get_amount() == 48, "Two batches must turn two sheets into four rods.")

	var/obj/item/stack/material/wood/full/planks = new(tile)
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = wood_ring_id, "quantity" = 1)))
	TEST_ASSERT_EQUAL(planks.get_amount(), planks.max_amount, "A hammer cannot substitute for a carving blade.")
	var/obj/item/material/hatchet/axe = new(tile)
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = wood_ring_id, "quantity" = 1)))
	var/obj/item/clothing/ring/material/ring = locate() in tile
	TEST_ASSERT(ring?.material.type == MATERIAL_WOOD && planks.get_amount() == planks.max_amount - 1 && steel.get_amount() == 48, "Choosing wood must consume wood and produce a wooden ring even when steel is available.")
	qdel(ring)

	var/build_edge
	for(var/edge in GLOB.cardinals)
		if(can_place_barricade(tile, edge))
			build_edge = edge
			break
	TEST_ASSERT(wooden_barricade_id && build_edge, "Expected a wooden barricade recipe and a free edge.")
	user.set_dir(build_edge)
	TEST_ASSERT_EQUAL(user.dir, build_edge, "The crafter should face the selected edge.")
	data = menu.ui_data(user)
	TEST_ASSERT(data["available"][wooden_barricade_id], "Expected an available wooden barricade, got [data["blocked"][wooden_barricade_id]].")
	var/planks_before = planks.get_amount()
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = wooden_barricade_id, "quantity" = 1)))
	var/obj/structure/barricade/wooden/wall = locate() in tile
	TEST_ASSERT(wall, "Crafting should place a wooden barricade on the builder's tile.")
	TEST_ASSERT_EQUAL(wall.dir, build_edge, "The barricade should occupy the selected edge.")
	TEST_ASSERT_EQUAL(planks.get_amount(), planks_before - wall.build_amt, "Building a barricade should spend its material cost.")
	data = menu.ui_data(user)
	TEST_ASSERT_EQUAL(data["blocked"][wooden_barricade_id], "Blocked edge", "A second barricade cannot use the same edge.")
	wall.barricade_deconstruct(TRUE)
	var/obj/item/stack/material/wood/refund
	for(var/obj/item/stack/material/wood/stack in tile)
		if(stack != planks)
			refund = stack
			break
	TEST_ASSERT(refund && planks.get_amount() + refund.get_amount() == planks_before, "Dismantling an intact barricade must return its planks.")
	qdel(refund)

	TEST_ASSERT(!QDELETED(hammer) && hammer.loc == tile, "A batch should reuse one hammer and leave it in place.")
	qdel(hammer)
	var/obj/item/stack/material/cardboard/cardboard = new(tile)
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = box_id, "quantity" = 1)))
	var/obj/item/storage/box/blank/box = locate() in tile
	TEST_ASSERT(box && QDELETED(cardboard), "Folding a cardboard box should need no tool.")
	TEST_ASSERT(!length(box.contents), "Crafted boxes must start empty.")
	qdel(box)
	var/obj/item/stack/material/wood/log/full/logs = new(tile)
	var/obj/item/material/hatchet/butch/cleaver = new(tile)
	TEST_ASSERT(!bench.select_parts(list(logs, cleaver), 1), "A sharp cleaver cannot chop logs.")
	TEST_ASSERT(bench.select_parts(list(logs, axe), 1), "A hatchet should work on a full stack of logs.")
	TEST_ASSERT(!stock.select_parts(list(planks, cutters), 1), "Wirecutters cannot carve a rifle stock.")
	TEST_ASSERT(stock.select_parts(list(planks, axe), 1), "A bladed hatchet should work on wooden planks.")
	qdel(planks)
	qdel(cleaver)
	qdel(axe)
	qdel(logs)

	var/obj/item/stack/material/glass/full/glass = new(tile)
	var/obj/item/stack/material/glass/reinforced/reinforced = new(tile)
	var/obj/item/stack/cable_coil/first = new(tile, 2)
	var/obj/item/stack/cable_coil/second = new(tile, 3)
	TEST_ASSERT(!wire.select_parts(list(reinforced, first, second), 1), "Reinforced glass must not substitute for plain glass.")
	TEST_ASSERT(!wire.select_parts(list(glass, first), 1), "Insufficient cable must fail.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = wire_id, "quantity" = 1)))
	var/obj/item/stack/material/glass/wired/wired = locate() in tile
	TEST_ASSERT(wired && glass.get_amount() == 49 && QDELETED(first) && QDELETED(second), "Wiring should consume one plain sheet and five cable lengths.")
	user.put_in_hands(cutters)
	wired.attackby(cutters, user)
	var/obj/item/stack/cable_coil/recovered = locate() in tile
	TEST_ASSERT(QDELETED(wired) && recovered?.get_amount() == 5, "Wirecutters should recover five lengths of cable.")
	var/obj/item/stack/material/glass/plain
	for(var/obj/item/stack/material/glass/sheet in tile)
		if(sheet.type == /obj/item/stack/material/glass)
			plain = sheet
			break
	TEST_ASSERT(plain?.get_amount() == 1, "Cutting wired glass must return the sheet.")
	qdel(plain)

	var/obj/item/crossbowframe/frame = new(tile)
	frame.attackby(rods, user)
	TEST_ASSERT_EQUAL(frame.buildstate, 0, "Direct item use should not assemble the frame.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = frame_id, "quantity" = 1)))
	var/datum/crafting_recipe/first_step = menu.catalog[frame_id]
	TEST_ASSERT_EQUAL(first_step.preview_state(frame.type), frame.icon_state, "Assembly preview should show the resulting frame stage.")
	TEST_ASSERT(frame.buildstate == 1 && rods.get_amount() == 1, "A frame must advance exactly one step and use three rods.")
	var/obj/item/stack/rods/full/full_rods = new(tile)
	data = menu.ui_data(user)
	TEST_ASSERT(!data["available"][frame_id], "A frame cannot repeat its first step.")
	qdel(full_rods)
	var/datum/crafting_recipe/frame/cannonframe_5/valve_step = new
	var/obj/item/transfer_valve/valve = new(tile)
	TEST_ASSERT(valve_step.matches(valve, /obj/item/transfer_valve), "An empty valve fits the pneumatic cannon.")
	var/obj/item/cell/attachment = new(valve)
	TEST_ASSERT(!valve_step.matches(valve, /obj/item/transfer_valve), "A loaded valve must not be consumed.")
	qdel(attachment)
	qdel(valve)
	qdel(valve_step)

	var/obj/item/weldingtool/welder = new(tile)
	var/datum/crafting_recipe/flamethrower/flamethrower = new
	welder.status = FALSE
	TEST_ASSERT(flamethrower.matches(welder, /obj/item/weldingtool), "An unlit, unsecured welder is a flamethrower part.")
	data = menu.ui_data(user)
	TEST_ASSERT_EQUAL(data["blocked"][weld_id], "Missing tool", "An unlit welder must be reported as a missing tool on a frame.")
	TEST_ASSERT(!data["available"][cannon_id], "Steel construction must reject an unlit welder.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = weld_id, "quantity" = 1)))
	TEST_ASSERT_EQUAL(frame.buildstate, 1, "An unlit welder must not advance the frame.")
	welder.status = TRUE
	welder.attack_self(user)
	welder.status = FALSE
	TEST_ASSERT(!flamethrower.matches(welder, /obj/item/weldingtool), "A lit welder cannot be used as a flamethrower part.")
	welder.status = TRUE
	qdel(flamethrower)
	data = menu.ui_data(user)
	TEST_ASSERT(data["available"][cannon_id], "A lit welder should enable a steel cannon frame.")
	TEST_ASSERT(data["available"][weld_id], "A lit welder should enable the welding step.")
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = weld_id, "quantity" = 1)))
	TEST_ASSERT(frame.buildstate == 2 && !QDELETED(welder), "Welding should advance the frame and preserve the welder.")
	qdel(welder)
	qdel(frame)

	var/obj/item/material/butterflyconstruction/blade = new(tile, MATERIAL_GOLD)
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = knife_id, "quantity" = 1)))
	TEST_ASSERT(!QDELETED(blade), "The unfinished knife must remain intact without a screwdriver.")
	var/obj/item/screwdriver/driver = new(tile)
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = knife_id, "quantity" = 1)))
	var/obj/item/material/knife/butterfly/knife = user.get_held_type(/obj/item/material/knife/butterfly)
	TEST_ASSERT(knife?.material.type == MATERIAL_GOLD && QDELETED(blade) && !QDELETED(driver), "Knife should keep the blade material and leave the screwdriver.")
	qdel(knife)

	var/obj/item/assembly_holder/assembly = new(tile)
	assembly.a_left = new /obj/item/assembly/signaler(assembly)
	assembly.a_right = new /obj/item/assembly/signaler(assembly)
	var/obj/item/cell/cell = new(tile)
	world.push_usr(user, CALLBACK(ui, TYPE_PROC_REF(/datum/tgui, on_act_message), "craft", list("id" = jammer_id, "quantity" = 1)))
	var/obj/item/radiojammer/improvised/jammer = user.get_held_type(/obj/item/radiojammer/improvised)
	TEST_ASSERT(jammer && assembly.loc == jammer && cell.loc == jammer, "Jammer should contain the original parts.")
	jammer.attackby(driver, user)
	TEST_ASSERT(QDELETED(jammer) && !QDELETED(cell) && !QDELETED(assembly), "Dismantling should preserve both jammer parts.")
	qdel(assembly)
	qdel(cell)
	qdel(driver)
	var/obj/item/material/wirerod/rod = new(tile)
	TEST_ASSERT(!tripwire.select_parts(list(rod), 1), "A single wired rod cannot fill both slots.")
	qdel(rod)
	qdel(recovered)
	qdel(cutters)
	qdel(glass)
	qdel(reinforced)
	qdel(steel)
	qdel(rods)
	qdel(ui)
	qdel(user)
	TEST_PASS("Personal crafting validates inputs, batches and recovery.")
	return TRUE

/datum/unit_test/robot_crafting
	name = "RECIPES: Robot crafting tools"
	groups = list("generic", "crafting")

/datum/unit_test/robot_crafting/start_test()
	var/turf/tile = length(GLOB.tdome1) ? get_turf(pick(GLOB.tdome1)) : locate(/turf/simulated/floor)
	var/mob/living/silicon/robot/robot = new(tile)
	var/obj/item/stack/material/cyborg/steel/sheets = new(robot)
	var/datum/matter_synth/metal/supply = new
	sheets.synths = list(supply)
	var/obj/item/wirecutters/cutters = new(robot)
	robot.module_state_1 = sheets
	robot.module_state_2 = cutters
	robot.set_module_active(sheets)
	robot.crafting()
	var/datum/component/personal_crafting/menu = robot.GetComponent(/datum/component/personal_crafting)
	TEST_ASSERT(menu, "Robots must be able to open Crafting.")
	var/list/items = menu.get_environment(robot)
	TEST_ASSERT((sheets in items) && !(cutters in items), "Only the active synthesizer can supply ingredients.")
	var/list/data = menu.ui_data(robot)
	var/barbed_id
	for(var/id in menu.catalog)
		var/datum/crafting_recipe/recipe = menu.catalog[id]
		if(recipe.result == /obj/item/stack/barbed_wire)
			barbed_id = id
			break
	TEST_ASSERT(barbed_id && data["available"][barbed_id], "Equipped wirecutters should work alongside the active synthesizer.")
	var/before = sheets.get_amount()
	TEST_ASSERT(menu.craft(robot, menu.catalog[barbed_id], 1), "Robot could not craft barbed wire.")
	var/obj/item/stack/barbed_wire/product = locate() in tile
	TEST_ASSERT(product && sheets.get_amount() == before - 1 && robot.module_state_2 == cutters, "Crafting should spend one sheet of charge and leave the tool equipped.")
	qdel(product)
	qdel(robot)
	qdel(sheets)
	qdel(cutters)
	qdel(supply)
	TEST_PASS("Robot crafting uses equipped tools without spending modules.")
	return TRUE
