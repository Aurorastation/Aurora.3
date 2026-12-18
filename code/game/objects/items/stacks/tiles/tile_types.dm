/* Diffrent misc types of tiles
 * Contains:
 * * Prototype
 * * Grass
 * * Wood
 * * Carpet
 */

#define TILE_MATERIAL_AMOUNT 468

/obj/item/stack/tile
	crafting_category = CRAFTING_CATEGORY_FLOORING
	name = "tile"
	singular_name = "tile"
	desc = "A non-descript floor tile."
	w_class = WEIGHT_CLASS_NORMAL
	max_amount = 60
	recyclable = TRUE
	icon = 'icons/obj/item/stacks/tiles.dmi'
	randpixel = 7
	drop_sound = 'sound/items/drop/axe.ogg'
	pickup_sound = 'sound/items/pickup/axe.ogg'

/obj/item/stack/tile/Initialize(mapload, amount)
	. = ..()
	randpixel_xy()

/obj/item/stack/tile/get_examine_icon_html(mob/user)
	var/singleton/flooring/preview_flooring = get_build_flooring()
	if(!preview_flooring?.icon || !preview_flooring.icon_base)
		return ..()
	var/obj/item/stack/tile/floor/bitile/bitile = src
	var/preview_dir = istype(bitile) ? bitile.turf_dir : SOUTH
	var/preview_state = preview_flooring.icon_base
	if(preview_flooring.has_base_range)
		preview_state = "[preview_state]0"
	var/icon/preview = icon(preview_flooring.icon, preview_state, preview_dir, 1)
	var/tint = preview_flooring.get_default_color()
	if(tint)
		preview.Blend(tint, ICON_MULTIPLY)
	return icon2html(preview, user)

/*
 * Grass
 */
/obj/item/stack/tile/grass
	name = "synthetic grass tile"
	singular_name = "synthetic grass tile"
	desc = "A patch of grass like they often use on golf courses."
	icon_state = "tile_grass"
	force = 1
	throwforce = 1.0
	throw_speed = 5
	throw_range = 20
	origin_tech = list(TECH_BIO = 1)
	drop_sound = 'sound/items/drop/herb.ogg'
	pickup_sound = 'sound/items/pickup/herb.ogg'

/*
 * Wood
 */
/obj/item/stack/tile/wood
	STACK_RECIPE(wood_floor_tile, MATERIAL_WOOD, "wood floor tile", 1, 4, 20, required_tool = CRAFTING_TOOL_BLADE)
	name = "wood floor tile"
	singular_name = "wood floor tile"
	desc = "An easy to fit wooden floor tile."
	icon_state = "tile_wood"
	force = 1
	throwforce = 1.0
	throw_speed = 5
	throw_range = 20
	drop_sound = 'sound/items/drop/wooden.ogg'
	pickup_sound = 'sound/items/pickup/wooden.ogg'

/obj/item/stack/tile/wood/birch
	name = "birch wood floor tile"
	color = WOOD_COLOR_BIRCH
	build_type = /obj/item/stack/tile/wood/birch

/obj/item/stack/tile/wood/mahogany
	name = "mahogany wood floor tile"
	color = WOOD_COLOR_RICH
	build_type = /obj/item/stack/tile/wood/mahogany

/obj/item/stack/tile/wood/maple
	name = "maple wood floor tile"
	color = WOOD_COLOR_PALE
	build_type = /obj/item/stack/tile/wood/maple

/obj/item/stack/tile/wood/bamboo
	name = "bamboo wood floor tile"
	color = WOOD_COLOR_PALE2
	build_type = /obj/item/stack/tile/wood/bamboo

/obj/item/stack/tile/wood/ebony
	name = "ebony wood floor tile"
	color = WOOD_COLOR_BLACK
	build_type = /obj/item/stack/tile/wood/ebony

/obj/item/stack/tile/wood/walnut
	name = "walnut wood floor tile"
	color = WOOD_COLOR_CHOCOLATE
	build_type = /obj/item/stack/tile/wood/walnut

/obj/item/stack/tile/wood/yew
	name = "yew wood floor tile"
	color = WOOD_COLOR_YELLOW
	build_type = /obj/item/stack/tile/wood/yew

/*
 * Carpets
 */
/obj/item/stack/tile/carpet
	name = "carpet"
	singular_name = "carpet"
	desc = "A piece of carpet. It is the same size as a normal floor tile!"
	icon_state = "tile_carpet"
	force = 1
	throwforce = 1.0
	throw_speed = 5
	throw_range = 20
	drop_sound = SFX_CLOTH_DROP
	pickup_sound = SFX_CLOTH_PICKUP

/obj/item/stack/tile/carpet/cyan
	name = "cyan carpet"
	icon_state = "tile_carpet_cyan"

/obj/item/stack/tile/carpet/rubber
	name = "rubber carpet"
	singular_name = "carpet"
	desc = "A piece of rubber carpet. It is the same size as a normal floor tile!"
	icon_state = "tile_carpet_rubber"

/obj/item/stack/tile/carpet/art
	name = "adhomian carpet"
	singular_name = "carpet"
	desc = "A piece of fancy adhomian carpet. It is the same size as a normal floor tile!"
	icon_state = "carpet_art"

/obj/item/stack/tile/carpet/black
	name = "black carpet"
	icon_state = "tile_carpetblack"

/obj/item/stack/tile/carpet/brown
	name = "brown carpet"
	icon_state = "tile_carpetbrown"

/obj/item/stack/tile/carpet/purple
	name = "purple carpet"
	icon_state = "tile_carpetpurple"

/obj/item/stack/tile/carpet/green
	name = "green carpet"
	icon_state = "tile_carpetgreen"

/obj/item/stack/tile/carpet/darkblue
	name = "dark blue carpet"
	icon_state = "tile_carpetblue"

/obj/item/stack/tile/carpet/lightblue
	name = "light blue carpet"
	icon_state = "tile_carpetblue2"

/obj/item/stack/tile/carpet/aquablue
	name = "aqua blue carpet"
	icon_state = "tile_carpetblue3"

/obj/item/stack/tile/carpet/red
	name = "red carpet"
	icon_state = "tile_carpetred"

/obj/item/stack/tile/carpet/orange
	name = "orange carpet"
	icon_state = "tile_carpetorange"

/obj/item/stack/tile/carpet/magenta
	name = "magenta carpet"
	icon_state = "tile_carpetmagenta"

/obj/item/stack/tile/lino
	name = "linoleum"
	singular_name = "linoleum"
	desc = "A piece of linoleum. It is the same size as a normal floor tile!"
	icon_state = "tile_linoleum"
	force = 1
	throwforce = 1.0
	throw_speed = 5
	throw_range = 20
	drop_sound = 'sound/items/drop/clothing.ogg'
	pickup_sound = 'sound/items/pickup/clothing.ogg'
	matter = list(MATERIAL_PLASTIC = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/lino/diamond
	name = "diamond linoleum"
	icon_state = "tile_linoleum_diamond"

/*
 * Circuits
 */

/obj/item/stack/tile/circuit_blue
	name = "circuit tile"
	singular_name = "circuit tile"
	desc = "An advanced tile covered in various circuitry and wiring."
	icon_state = "tile_bcircuit"
	force = 14
	matter = list(MATERIAL_STEEL = TILE_MATERIAL_AMOUNT, MATERIAL_GLASS = TILE_MATERIAL_AMOUNT)
	throwforce = 15.0
	throw_speed = 5
	throw_range = 20
	obj_flags = OBJ_FLAG_CONDUCTABLE

/obj/item/stack/tile/circuit_green
	name = "circuit tile"
	singular_name = "circuit tile"
	desc = "An advanced tile covered in various circuitry and wiring."
	icon_state = "tile_gcircuit"
	force = 14
	matter = list(MATERIAL_STEEL = TILE_MATERIAL_AMOUNT, MATERIAL_GLASS = TILE_MATERIAL_AMOUNT)
	throwforce = 15.0
	throw_speed = 5
	throw_range = 20
	obj_flags = OBJ_FLAG_CONDUCTABLE

/obj/item/stack/tile/circuit_red
	name = "circuit tile"
	singular_name = "circuit tile"
	desc = "An advanced tile covered in various circuitry and wiring."
	icon_state = "tile_rcircuit"
	force = 14
	matter = list(MATERIAL_STEEL = TILE_MATERIAL_AMOUNT, MATERIAL_GLASS = TILE_MATERIAL_AMOUNT)
	throwforce = 15.0
	throw_speed = 5
	throw_range = 20
	obj_flags = OBJ_FLAG_CONDUCTABLE

/*
 * Floors
 */

/obj/item/stack/tile/floor
	STACK_RECIPE(regular_floor_tile, MATERIAL_STEEL, "regular floor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "steel tiles"
	singular_name = "steel tile"
	desc = "A set of steel floor tiles."
	icon_state = "tile"
	force = 14
	matter = list(MATERIAL_STEEL = TILE_MATERIAL_AMOUNT)
	throwforce = 6
	throw_speed = 5
	throw_range = 10
	obj_flags = OBJ_FLAG_CONDUCTABLE

/obj/item/stack/tile/floor/full_stack/Initialize(mapload)
	. = ..()
	amount = max_amount
	update_icon()

/obj/item/stack/tile/floor/bitile
	STACK_RECIPE(steel_bitile, MATERIAL_STEEL, "steel bitile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "steel bitiles"
	singular_name = "steel bitile"
	var/turf_dir = SOUTH
	var/list/placement_dirs = list(NORTH, SOUTH, EAST, WEST)
	var/placement_flooring = /singleton/flooring/tiling/bitile

/obj/item/stack/tile/floor/bitile/attack_self(mob/user)
	var/singleton/flooring/preview_flooring = GET_SINGLETON(placement_flooring)
	var/list/options = list()
	for(var/direction in placement_dirs)
		var/image/preview = image(icon = preview_flooring.icon, icon_state = preview_flooring.icon_base, dir = direction)
		preview.color = preview_flooring.get_default_color()
		options[dir2text(direction)] = preview
	var/choice = show_radial_menu(user, src, options, require_near = TRUE, tooltips = TRUE)
	if(choice && !QDELETED(src) && loc == user)
		turf_dir = text2dir(choice)

/obj/item/stack/tile/floor/bitile/split(tamount)
	var/obj/item/stack/tile/floor/bitile/new_stack = ..()
	if(new_stack)
		new_stack.turf_dir = turf_dir
	return new_stack

/obj/item/stack/tile/floor/bitile/middle
	STACK_RECIPE(steel_middle_bitile, MATERIAL_STEEL, "steel middle bitile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "steel middle bitiles"
	singular_name = "steel middle bitile"
	placement_dirs = list(SOUTH, EAST)
	placement_flooring = /singleton/flooring/tiling/bitile/middle

/obj/item/stack/tile/floor/grid
	STACK_RECIPE(gridded_steel_tile, MATERIAL_STEEL, "gridded steel tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "gridded steel tiles"
	singular_name = "gridded steel tile"
	icon_state = "tile_grid"
	item_state = "tile"
	color = COLOR_GRAY40

/obj/item/stack/tile/floor/grid/light
	STACK_RECIPE(light_gridded_tile, MATERIAL_ALUMINIUM, "light gridded tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "light gridded tiles"
	singular_name = "light gridded tile"
	color = COLOR_GRAY70
	matter = list(MATERIAL_ALUMINIUM = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/floor/ridge
	STACK_RECIPE(ridged_steel_tile, MATERIAL_STEEL, "ridged steel tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "ridged steel tiles"
	singular_name = "ridged steel tile"
	icon_state = "tile_ridged"
	item_state = "tile"
	color = COLOR_GUNMETAL

/obj/item/stack/tile/floor/ridge/light
	STACK_RECIPE(light_ridged_tile, MATERIAL_ALUMINIUM, "light ridged tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "light ridged tiles"
	singular_name = "light ridged tile"
	color = COLOR_GRAY70
	matter = list(MATERIAL_ALUMINIUM = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/floor/techmaint
	STACK_RECIPE(techmaint_tile, MATERIAL_STEEL, "techmaint tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "techmaint tiles"
	singular_name = "techmaint tile"
	icon_state = "techtile_maint"
	item_state = "tile_steel"
	color = COLOR_GRAY30

/obj/item/stack/tile/floor/techmaint/light
	STACK_RECIPE(light_techmaint_tile, MATERIAL_ALUMINIUM, "light techmaint tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "light techmaint tiles"
	singular_name = "light techmaint tile"
	color = COLOR_GRAY70
	matter = list(MATERIAL_ALUMINIUM = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/floor/techfloor
	STACK_RECIPE(techfloor_tile, MATERIAL_STEEL, "techfloor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "techfloor tiles"
	singular_name = "techfloor tile"
	icon_state = "techtile_grey"
	item_state = "tile_steel"
	color = COLOR_GRAY40

/obj/item/stack/tile/floor/techfloor/light
	STACK_RECIPE(light_techfloor_tile, MATERIAL_ALUMINIUM, "light techfloor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "light techfloor tiles"
	singular_name = "light techfloor tile"
	color = COLOR_GRAY70
	matter = list(MATERIAL_ALUMINIUM = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/floor/techfloor/grid
	name = "gridded techfloor tiles"
	singular_name = "gridded techfloor tile"
	icon_state = "techtile_grid"

/obj/item/stack/tile/floor/techfloor/grid/light
	STACK_RECIPE(light_gridded_techfloor_tile, MATERIAL_ALUMINIUM, "light gridded techfloor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "light gridded techfloor tiles"
	singular_name = "light gridded techfloor tile"
	color = COLOR_GRAY70
	matter = list(MATERIAL_ALUMINIUM = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/mono
	STACK_RECIPE(full_regular_floor_tile, MATERIAL_STEEL, "full regular floor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "full steel tiles"
	desc = "A set of full steel floor tiles."
	singular_name = "full steel tile"
	icon_state = "tile_full"

/obj/item/stack/tile/floor_red
	name = "red floor tile"
	singular_name = "red floor tile"
	color = COLOR_RED_GRAY
	icon_state = "tile_white"

/obj/item/stack/tile/floor/rust
	name = "rusted steel floor tile"
	desc = "A set of steel floor tiles. Seems to be only good for recycling."

/obj/item/stack/tile/floor_white
	STACK_RECIPE(white_floor_tile, MATERIAL_PLASTIC, "white floor tile", 1, 4, 20, required_tool = CRAFTING_TOOL_SHARP)
	name = "white floor tile"
	singular_name = "white floor tile"
	icon_state = "tile_white"
	matter = list(MATERIAL_PLASTIC = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/floor_yellow
	name = "yellow floor tile"
	singular_name = "yellow floor tile"
	color = COLOR_BROWN
	icon_state = "tile_white"

/obj/item/stack/tile/floor_dark
	STACK_RECIPE(dark_floor_tile, MATERIAL_STEEL, "dark floor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "dark steel tiles"
	desc = "A set of dark steel floor tiles."
	singular_name = "dark steel tile"
	icon_state = "fr_tile"
	matter = list(MATERIAL_STEEL = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/floor_dark/full
	STACK_RECIPE(full_dark_floor_tile, MATERIAL_STEEL, "full dark floor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "full dark steel tiles"
	desc = "A set of full dark steel floor tiles."
	singular_name = "full dark steel tile"
	icon_state = "fr_tile_full"

/obj/item/stack/tile/floor_light
	STACK_RECIPE(light_floor_tile, MATERIAL_ALUMINIUM, "light floor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "light aluminium tiles"
	desc = "A set of light aluminium floor tiles."
	singular_name = "light aluminium tile"
	icon_state = "tile"
	matter = list(MATERIAL_ALUMINIUM = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/floor_light/full
	STACK_RECIPE(full_light_floor_tile, MATERIAL_ALUMINIUM, "full light floor tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "full light aluminium tiles"
	desc = "A set of full light aluminium floor tiles."
	singular_name = "full light aluminium tile"
	icon_state = "tile_full"

/obj/item/stack/tile/floor_light/cargo
	STACK_RECIPE(aluminium_cargo_tile, MATERIAL_ALUMINIUM, "aluminium cargo tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "aluminium cargo tiles"
	desc = "A set of aluminium cargo floor tiles."
	singular_name = "aluminium cargo tile"

/obj/item/stack/tile/floor_light/cargo/full
	STACK_RECIPE(full_aluminium_cargo_tile, MATERIAL_ALUMINIUM, "full aluminium cargo tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "full aluminium cargo tiles"
	desc = "A set of full aluminium cargo floor tiles."
	singular_name = "full aluminium cargo tile"
	icon_state = "tile_full"

/obj/item/stack/tile/cargo_brass
	STACK_RECIPE(brass_cargo_tile, MATERIAL_BRONZE, "brass cargo tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "brass cargo tiles"
	desc = "A set of bronze cargo floor tiles with a brass finish."
	singular_name = "brass cargo tile"
	icon_state = "tile"
	matter = list(MATERIAL_BRONZE = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/cargo_brass/full
	STACK_RECIPE(full_brass_cargo_tile, MATERIAL_BRONZE, "full brass cargo tile", 1, 4, 20, required_tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "full brass cargo tiles"
	singular_name = "full brass cargo tile"
	icon_state = "tile_full"

/obj/item/stack/tile/floor_freezer
	STACK_RECIPE(freezer_floor_tile, MATERIAL_PLASTIC, "freezer floor tile", 1, 4, 20, required_tool = CRAFTING_TOOL_SHARP)
	name = "freezer floor tile"
	singular_name = "freezer floor tile"
	icon_state = "tile_freezer"
	matter = list(MATERIAL_PLASTIC = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/silver
	STACK_RECIPE(silver_floor_tile, MATERIAL_SILVER, "silver floor tile", 1, 4, 20, required_tool = TOOL_HAMMER)
	name = "silver floor tile"
	singular_name = "silver floor tile"
	icon_state = "tile_silver"
	matter = list(MATERIAL_SILVER = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/gold
	STACK_RECIPE(golden_floor_tile, MATERIAL_GOLD, "golden floor tile", 1, 4, 20, required_tool = TOOL_HAMMER)
	name = "golden floor tile"
	singular_name = "golden floor tile"
	icon_state = "tile_gold"
	matter = list(MATERIAL_GOLD = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/uranium
	STACK_RECIPE(uranium_floor_tile, MATERIAL_URANIUM, "uranium floor tile", 1, 4, 20, required_tool = TOOL_HAMMER)
	name = "uranium floor tile"
	singular_name = "uranium floor tile"
	icon_state = "tile_uranium"
	matter = list(MATERIAL_URANIUM = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/phoron
	STACK_RECIPE(phoron_floor_tile, MATERIAL_PHORON, "phoron floor tile", 1, 4, 20, required_tool = TOOL_HAMMER)
	name = "phoron floor tile"
	singular_name = "phoron floor tile"
	icon_state = "tile_phoron"
	matter = list(MATERIAL_PHORON = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/diamond
	STACK_RECIPE(diamond_floor_tile, MATERIAL_DIAMOND, "diamond floor tile", 1, 4, 20, required_tool = TOOL_HAMMER)
	name = "diamond floor tile"
	singular_name = "diamond floor tile"
	icon_state = "tile_diamond"
	matter = list(MATERIAL_DIAMOND = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/marble
	STACK_RECIPE(marble_floor_tile, MATERIAL_MARBLE, "marble floor tile", 1, 4, 20, required_tool = TOOL_HAMMER)
	name = "marble floor tile"
	singular_name = "marble floor tile"
	icon_state = "tile_lightmarble"
	matter = list(MATERIAL_MARBLE = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/marble/dark
	name = "dark marble floor tile"
	singular_name = "dark marble floor tile"
	icon_state = "tile_darkmarble"
	matter = list(MATERIAL_MARBLE = TILE_MATERIAL_AMOUNT)

/obj/item/stack/tile/marble/red
	name = "red marble floor tile"
	singular_name = "red marble floor tile"
	icon_state = "tile_lightmarble"
	matter = list(MATERIAL_MARBLE = TILE_MATERIAL_AMOUNT)

/*
 * Cyborg modules
 */

/obj/item/stack/tile/wood/cyborg
	name = "wood floor tile synthesizer"
	desc = "A device that makes wood floor tiles."
	uses_charge = 1
	charge_costs = list(250)
	stacktype = /obj/item/stack/tile/wood
	build_type = /obj/item/stack/tile/wood

/obj/item/stack/tile/floor/cyborg
	name = "floor tile synthesizer"
	desc = "A device that makes steel floor tiles."
	uses_charge = 1
	charge_costs = list(250)
	stacktype = /obj/item/stack/tile/floor
	build_type = /obj/item/stack/tile/floor

/obj/item/stack/tile/floor_white/cyborg
	name = "white floor tile synthesizer"
	desc = "A device that makes plastic white floor tiles."
	matter = null
	uses_charge = 1
	charge_costs = list(250)
	stacktype = /obj/item/stack/tile/floor_white
	build_type = /obj/item/stack/tile/floor_white

/obj/item/stack/tile/floor_freezer/cyborg
	name = "freezer floor tile synthesizer"
	desc = "A device that makes plastic tiles which are mainly used to build freezer rooms."
	matter = null
	uses_charge = 1
	charge_costs = list(250)
	stacktype = /obj/item/stack/tile/floor_freezer
	build_type = /obj/item/stack/tile/floor_freezer

/obj/item/stack/tile/floor_dark/cyborg
	name = "dark floor tile synthesizer"
	desc = "A device that makes plasteel dark floor tiles."
	matter = null
	uses_charge = 1
	charge_costs = list(250)
	stacktype = /obj/item/stack/tile/floor_dark
	build_type = /obj/item/stack/tile/floor_dark

/obj/item/stack/tile/carpet/cyborg
	name = "carpet tile synthesizer"
	desc = "A device that makes carpet tiles."
	matter = null
	uses_charge = 1
	charge_costs = list(250)
	stacktype = /obj/item/stack/tile/carpet
	build_type = /obj/item/stack/tile/carpet

#undef TILE_MATERIAL_AMOUNT
