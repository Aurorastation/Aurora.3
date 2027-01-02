/*
	MATERIAL DATUMS
	This data is used by various parts of the game for basic physical properties and behaviors
	of the metals/materials used for constructing many objects. Each var is commented and should be pretty
	self-explanatory but the various object types may have their own documentation. ~Z

	PATHS THAT USE DATUMS
		turf/simulated/wall
		obj/item/material
		obj/structure/blocker
		obj/item/stack/material
		obj/structure/table

	VALID ICONS
		WALLS
			stone
			metal
			solid
			cult
		DOORS
			stone
			metal
			resin
			wood
*/

//Returns the material the object is made of, if applicable.
//Will we ever need to return more than one value here? Or should we just return the "dominant" material.
/obj/proc/get_material()
	return

/obj/proc/get_material_name()
	var/singleton/material/material = get_material()
	if(material)
		return material.name

// Material definition and procs follow.
/singleton/material
	/// Unique name for use in indexing the list.
	var/name
	/// Prettier name for display.
	var/display_name
	/// To override the name for subtypes and stuff.
	var/adjective_name
	var/use_name
	/// Various status modifiers.
	var/flags = 0
	var/sheet_singular_name = "sheet"
	var/sheet_plural_name = "sheets"

	// Shards/tables/structures
	/// Path of debris object.
	var/shard_type = SHARD_SHRAPNEL
	/// Related to above.
	var/shard_icon
	/// Can shards be turned into sheets with a welder?
	var/shard_can_repair = 1
	/// Holder for all recipes usable with a sheet of this material.
	var/list/recipes
	/// Material-specific tools for recipes shared by multiple sheet types.
	var/shaping_tool = TOOL_HAMMER
	var/assembly_tool = TOOL_WRENCH
	/// Can these sheets be used directly as a crafting material?
	var/craftable = TRUE
	/// Fancy string for barricades/tables/objects exploding.
	var/destruction_desc = "breaks apart"

	// Icons

	/// Colour applied to products of this material.
	var/icon_colour
	/// Colour applied to walls specifically.
	var/wall_colour
	/// Wall and table base icon tag. See header.
	var/icon_base = "solid"
	/// Door base icon tag. See header.
	var/door_icon_base = "metal"
	/// Handles type of overlay used for tables and walls. Don't change without checking every use case.
	var/reinf_icon = "reinf_over"
	var/icon/multipart_reinf_icon
	/// Research level for stacks.
	var/list/stack_origin_tech = list(TECH_MATERIAL = 1)
	var/icon/wall_icon
	var/icon/table_icon

	// Attributes
	/// Delay in ticks when cutting through this wall.
	var/cut_delay = 0
	/// Radiation var. Used in wall and object processing to irradiate surroundings.
	var/radioactivity
	/// K, point at which the material catches on fire.
	var/ignition_point
	/// K, walls will take damage if they're next to a fire hotter than this
	var/melting_point = 1800
	/// General-use HP value for products.
	var/integrity = 150
	/// Base durability for clothing made from this material.
	var/base_clothing_health = 200
	/// How well this material works as armor.  Higher numbers are better, diminishing returns applies.
	var/protectiveness = 10
	/// Is the material transparent? 0.5< makes transparent walls/doors.
	var/opacity = 1
	/// How reflective to light is the material?  Currently used for laser reflection and defense.
	var/reflectivity = 0
	/// Only used by walls currently.
	var/explosion_resistance = 5
	/// Objects with this var add CONDUCTS to flags on spawn.
	var/conductive = 1
	/// How conductive the material is. Iron acts as the baseline, at 10.
	var/conductivity = null
	/// If set, object matter var will be a list containing these values.
	var/list/composite_material

	/// Window types and sheet costs available for this material.
	var/created_window
	var/list/window_options = list()

	// Damage values.
	/// Prob of wall destruction by hulk, used for edge damage in weapons. Also used for bullet protection in armor.
	var/hardness = 60
	/// Determines blunt damage/throwforce for weapons, and whether it can be flipped. Check DEFAULT_TABLE_FLIP_WEIGHT if you want your materai to be tableflippable.
	var/weight = 20

	/// The price value of the item
	var/value = 1

	/// Noise when someone is faceplanted onto a table made of this material.
	var/tableslam_noise = 'sound/weapons/tablehit1.ogg'
	/// Noise made when a simple door made of this material opens or closes.
	var/dooropen_noise = 'sound/effects/stonedoor_openclose.ogg'
	/// Noise made when you hit structure made of this material.
	var/hitsound = 'sound/weapons/Genhit.ogg'
	/// Path to resulting stacktype. Todo remove need for this.
	var/stack_type
	/// Wallrot crumble message.
	var/rotting_touch_message = "crumbles under your touch"

	/// What golem species is created with this material
	var/golem = null

	//automatic-ness for giving drop n' pickup sounds on init.
	var/drop_sound = 'sound/items/drop/metal_sheet.ogg'
	var/pickup_sound = 'sound/items/pickup/metal_sheet.ogg'

	/// for use in material weapons. because tiles and stacks sound different. since cardboard baseball bats sound different from wooden ones and et cetera.
	var/weapon_drop_sound = 'sound/items/drop/metalweapon.ogg'
	var/weapon_pickup_sound = 'sound/items/pickup/metalweapon.ogg'
	var/weapon_hitsound = SFX_SWING_HIT

	/// Sound it makes when it breaks.
	var/shatter_sound = SFX_BREAK_GLASS

	/// Whether this material is fusion fuel or not.
	var/is_fusion_fuel
	/// Material light. Used for fuel rods.
	var/luminescence

// Make sure we have a display name and shard icon even if they aren't explicitly set.
/singleton/material/New()
	..()
	if(!display_name)
		display_name = name

	if(!use_name)
		use_name = display_name

	if(!adjective_name)
		adjective_name = display_name

	if(!shard_icon)
		shard_icon = shard_type

	if(!icon_base)
		world.log <<  "materials: [src] has unknown icon_base [icon_base]."

/singleton/material/Destroy(force)
	stack_trace("Someone tried to delete a /material.")
	. = ..()
	return QDEL_HINT_LETMELIVE //Materials cannot be deleted, as you cannot poof the concept out of existence

// Weapons handle applying a divisor for this value locally.
/singleton/material/proc/get_blunt_damage()
	return weight //todo

// Return the matter comprising this material.
/singleton/material/proc/get_matter()
	var/list/temp_matter = list()
	if(islist(composite_material))
		for(var/material_id in composite_material)
			var/material_path = SSmaterials.material_to_path(material_id, FALSE)
			if(!material_path)
				material_path = material_id
			temp_matter[material_path] = (temp_matter[material_path] || 0) + composite_material[material_id]
	else
		temp_matter[type] = SHEET_MATERIAL_AMOUNT
	return temp_matter

// As above.
/singleton/material/proc/get_edge_damage()
	return hardness //todo

// Snowflakey, only checked for alien doors at the moment.
/singleton/material/proc/can_open_material_door(var/mob/living/user)
	return 1

// Currently used for weapons and objects made of uranium to irradiate things.
/singleton/material/proc/products_need_process()
	return (radioactivity>0) //todo

// Used by walls when qdel()ing to avoid neighbor merging.
/singleton/material/placeholder
	name = "placeholder"

// Places a girder object when a wall is dismantled, also applies reinforced material.
/singleton/material/proc/place_dismantled_girder(var/turf/target, var/singleton/material/reinf_material)
	var/obj/structure/girder/G = new(target)
	if(reinf_material)
		G.reinf_material = reinf_material
		G.reinforce_girder()

// General wall debris product placement.
// Not particularly necessary aside from snowflakey cult girders.
/singleton/material/proc/place_dismantled_product(var/turf/target,var/is_devastated)
	for(var/x=1;x<(is_devastated?2:3);x++)
		place_sheet(target)

// Debris product. Used ALL THE TIME.
/singleton/material/proc/place_sheet(var/turf/target)
	if(stack_type)
		for(var/obj/item/stack/S in target)
			if(S.type == stack_type && S.amount < S.max_amount)
				S.amount++
				S.update_icon()
				return S
		return new stack_type(target)

// As above.
/singleton/material/proc/place_shard(var/turf/target)
	if(shard_type)
		return new /obj/item/material/shard(target, src.type)

// Used by walls and weapons to determine if they break or not.
/singleton/material/proc/is_brittle()
	return !!(flags & MATERIAL_BRITTLE)

/singleton/material/proc/combustion_effect(var/turf/T, var/temperature)
	return

// Datum definitions follow.
/singleton/material/uranium
	name = "uranium"
	stack_type = /obj/item/stack/material/uranium
	radioactivity = RAD_LEVEL_LOW
	icon_base = "stone"
	reinf_icon = "reinf_stone"
	icon_colour = "#007A00"
	weight = 25
	hardness = 20
	value = 100
	stack_origin_tech = list(TECH_MATERIAL = 5)
	door_icon_base = "stone"
	golem = SPECIES_GOLEM_URANIUM

/singleton/material/diamond
	name = "diamond"
	stack_type = /obj/item/stack/material/diamond
	flags = MATERIAL_UNMELTABLE
	cut_delay = 60
	icon_colour = "#00FFE1"
	value = 170
	opacity = 0.4
	reflectivity = 0.6
	conductivity = 1
	shard_type = SHARD_SHARD
	tableslam_noise = 'sound/effects/glass_hit.ogg'
	hitsound = 'sound/effects/glass_hit.ogg'
	hardness = 100
	stack_origin_tech = list(TECH_MATERIAL = 6)
	golem = SPECIES_GOLEM_DIAMOND
	drop_sound = 'sound/items/drop/glass.ogg'
	pickup_sound = 'sound/items/pickup/glass.ogg'

/singleton/material/gold
	name = "gold"
	stack_type = /obj/item/stack/material/gold
	icon_colour = "#EDD12F"
	weight = 30
	hardness = 15
	value = 40
	conductivity = 41
	stack_origin_tech = list(TECH_MATERIAL = 4)
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	golem = SPECIES_GOLEM_GOLD

/singleton/material/bronze
	name = "bronze"
	stack_type = /obj/item/stack/material/bronze
	weight = 30
	hardness = 50
	value = 25
	conductivity = 11
	icon_colour = "#EDD12F"
	stack_origin_tech = list(TECH_MATERIAL = 2)
	golem = SPECIES_GOLEM_BRONZE

/singleton/material/osmium
	name = "osmium"
	stack_type = /obj/item/stack/material/osmium
	icon_colour = "#9999FF"
	stack_origin_tech = list(TECH_MATERIAL = 5)
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	value = 30

/singleton/material/silver
	name = "silver"
	stack_type = /obj/item/stack/material/silver
	icon_colour = "#D1E6E3"
	weight = 22
	hardness = 50
	value = 35
	conductivity = 63
	stack_origin_tech = list(TECH_MATERIAL = 3)
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	golem = SPECIES_GOLEM_SILVER

/singleton/material/phoron
	name = "phoron"
	stack_type = /obj/item/stack/material/phoron
	ignition_point = PHORON_MINIMUM_BURN_TEMPERATURE
	icon_base = "stone"
	icon_colour = "#FC2BC5"
	shard_type = SHARD_SHARD
	hardness = 30
	value = 150
	stack_origin_tech = list(TECH_MATERIAL = 2, TECH_PHORON = 2)
	door_icon_base = "stone"
	sheet_singular_name = "crystal"
	sheet_plural_name = "crystals"
	golem = SPECIES_GOLEM_PHORON
	is_fusion_fuel = TRUE
	drop_sound = 'sound/items/drop/glass.ogg'
	pickup_sound = 'sound/items/pickup/glass.ogg'

/singleton/material/phoron/supermatter
	name = "supermatter"
	icon_colour = "#ffff00"
	radioactivity = RAD_LEVEL_MODERATE
	conductivity = 100
	integrity = 10
	luminescence = 3
	hardness = 10
	weight = 1000
	sheet_singular_name = "cluster"
	sheet_plural_name = "clusters"
	stack_origin_tech = list(TECH_BLUESPACE = 2, TECH_MATERIAL = 6, TECH_PHORON = 4)
	stack_type = null

/singleton/material/sand
	name = "sand"
	stack_type = /obj/item/stack/material/sand
	icon_colour = "#e2dbb5"
	icon_base = "stone"
	door_icon_base = "stone"
	shard_type = SHARD_NONE
	shard_can_repair = FALSE
	integrity = 10
	hardness = 0
	protectiveness = 0
	conductive = FALSE
	conductivity = 0
	melting_point = T0C + 2000
	value = 0.8
	sheet_singular_name = "handful"
	sheet_plural_name = "handfuls"
	drop_sound = 'sound/items/drop/paper.ogg'
	pickup_sound = 'sound/items/pickup/paper.ogg'

/singleton/material/snow
	name = "snow"
	stack_type = /obj/item/stack/snow
	icon_colour = COLOR_WHITE
	shard_type = SHARD_NONE
	shard_can_repair = FALSE
	hardness = 0
	protectiveness = 0
	conductive = FALSE
	conductivity = 0
	melting_point = T0C
	value = 0.2
	sheet_singular_name = "pile"
	sheet_plural_name = "piles"
	drop_sound = 'sound/items/drop/paper.ogg'
	pickup_sound = 'sound/items/pickup/paper.ogg'

/singleton/material/stone
	name = "sandstone"
	stack_type = /obj/item/stack/material/sandstone
	icon_base = "stone"
	reinf_icon = "reinf_stone"
	icon_colour = "#d9c179"
	wall_icon = 'icons/turf/smooth/composite_stone.dmi'
	multipart_reinf_icon = 'icons/turf/smooth/composite_stone_reinf.dmi'
	shard_type = SHARD_STONE_PIECE
	weight = 22
	hardness = 55
	protectiveness = 5 // 20%
	conductivity = 5
	door_icon_base = "stone"
	sheet_singular_name = "brick"
	sheet_plural_name = "bricks"
	golem = SPECIES_GOLEM_SAND
	drop_sound = 'sound/items/drop/boots.ogg'
	pickup_sound = 'sound/items/pickup/boots.ogg'

/singleton/material/stone/marble
	name = "marble"
	icon_colour = "#b4b1a6"
	weight = 26
	hardness = 70
	value = 4
	stack_type = /obj/item/stack/material/marble
	golem = SPECIES_GOLEM_MARBLE
	drop_sound = 'sound/items/drop/boots.ogg'
	pickup_sound = 'sound/items/pickup/boots.ogg'

/singleton/material/stone/brick
	name = "brick"
	reinf_icon = "reinf_stone"
	icon_colour = COLOR_GRAY30
	wall_colour = COLOR_GRAY30
	wall_icon = 'icons/turf/smooth/composite_brick.dmi'
	multipart_reinf_icon = 'icons/turf/smooth/composite_brick.dmi'
	hardness = 70
	golem = SPECIES_GOLEM_MARBLE

/singleton/material/concrete
	name = "concrete"
	icon_colour = COLOR_CONCRETE
	wall_colour = COLOR_CONCRETE
	wall_icon = 'icons/turf/smooth/composite_solid_color.dmi'
	table_icon = 'icons/obj/structure/tables/steel_table.dmi'
	icon_base = "steel"
	stack_type = null
	golem = null

/singleton/material/steel
	name = "steel"
	stack_type = /obj/item/stack/material/steel
	integrity = 150
	base_clothing_health = 225
	value = 4
	conductivity = 11
	protectiveness = 10 // 33%
	wall_icon = 'icons/turf/smooth/composite_solid_color.dmi'
	table_icon = 'icons/obj/structure/tables/steel_table.dmi'
	icon_base = "steel"
	icon_colour = COLOR_GRAY40
	wall_colour = COLOR_GRAY20
	golem = SPECIES_GOLEM_STEEL
	hitsound = 'sound/weapons/smash.ogg'
	weapon_hitsound = 'sound/weapons/metalhit.ogg'


/singleton/material/diona
	name = "biomass_diona"
	display_name = "alien biomass"
	icon_colour = null
	stack_type = null
	wall_icon = 'icons/turf/smooth/diona_wall.dmi'
	table_icon = 'icons/obj/structure/tables/diona_table.dmi'
	icon_base = "biomass"
	integrity = 100
	weight = 23
	value = 5
	// below is same as wood
	melting_point = T0C + 300
	ignition_point = T0C + 288
	golem = SPECIES_GOLEM_WOOD
	hitsound = 'sound/effects/woodhit.ogg'

/singleton/material/diona/place_dismantled_product()
	return

/singleton/material/diona/place_dismantled_girder(var/turf/target)
	new /obj/structure/diona/vines(target)

/singleton/material/steel/holographic
	name = "holosteel"
	display_name = "steel"
	stack_type = null
	shard_type = SHARD_NONE
	value = 0

/singleton/material/plasteel
	name = "plasteel"
	stack_type = /obj/item/stack/material/plasteel
	integrity = 300
	base_clothing_health = 300
	melting_point = 6000
	wall_icon = 'icons/turf/smooth/composite_reinf.dmi'
	icon_colour = "#545c68"
	wall_colour = COLOR_GRAY20
	explosion_resistance = 25
	hardness = 80
	weight = 23
	value = 12
	protectiveness = 20 // 50%
	conductivity = 10
	stack_origin_tech = list(TECH_MATERIAL = 2)
	composite_material = list(MATERIAL_STEEL = 3750, MATERIAL_PLATINUM = 3750) //todo
	golem = SPECIES_GOLEM_PLASTEEL
	hitsound = 'sound/weapons/smash.ogg'
	weapon_hitsound = 'sound/weapons/metalhit.ogg'

/singleton/material/plasteel/titanium
	name = "titanium"
	stack_type = /obj/item/stack/material/titanium
	integrity = 600
	conductivity = 2.38
	hardness = 90
	weight = 25
	value = 10
	protectiveness = 25
	icon_base = "metal"
	door_icon_base = "metal"
	icon_colour = "#D1E6E3"
	golem = SPECIES_GOLEM_TITANIUM

/singleton/material/glass
	name = "glass"
	stack_type = /obj/item/stack/material/glass
	table_icon = 'icons/obj/structure/tables/glass_table.dmi'
	flags = MATERIAL_BRITTLE
	icon_colour = "#00E1FF"
	opacity = 0.3
	integrity = 100
	shard_type = SHARD_SHARD
	tableslam_noise = 'sound/effects/glass_hit.ogg'
	hardness = 30
	weight = 15
	protectiveness = 0 // 0%
	conductivity = 1 // Glass shards don't conduct.
	icon_base = "glass"
	door_icon_base = "stone"
	destruction_desc = "shatters"
	window_options = list("One Direction" = 1, "Full Window" = 4)
	created_window = /obj/structure/window/basic
	golem = SPECIES_GOLEM_GLASS
	drop_sound = 'sound/items/drop/glass.ogg'
	pickup_sound = 'sound/items/pickup/glass.ogg'

// Glass uses the same recipe catalog but has special placement and constructor arguments.
/singleton/material/glass/generate_recipes()
	for(var/option in window_options)
		var/path = option == "Windoor" ? /obj/structure/windoor_assembly : created_window
		var/datum/stack_recipe/window/recipe = new(option == "One Direction" ? "Directional window" : option, path)
		// Plain panes are placed loose. The windoor also needs its frame assembled.
		if(path == /obj/structure/windoor_assembly)
			recipe.required_tool = TOOL_SCREWDRIVER
		recipe.req_amount = window_options[option]
		recipe.full_tile = option == "Full Window"
		recipes += recipe

/singleton/material/glass/wired
	name = "wired glass"
	display_name = "wired glass"
	stack_type = /obj/item/stack/material/glass/wired
	flags = MATERIAL_BRITTLE
	icon_colour = "#00E1FF"
	opacity = 0.3
	integrity = 100
	shard_type = SHARD_SHARD
	tableslam_noise = 'sound/effects/glass_hit.ogg'
	hardness = 40
	weight = 30
	stack_origin_tech = list(TECH_MATERIAL = 2)
	composite_material = list(MATERIAL_STEEL = 1875, MATERIAL_GLASS = 3750)
	window_options = list()
	created_window = null

/singleton/material/glass/reinforced
	name = "reinforced glass"
	display_name = "reinforced glass"
	stack_type = /obj/item/stack/material/glass/reinforced
	flags = MATERIAL_BRITTLE
	icon_colour = "#00E1FF"
	opacity = 0.3
	integrity = 100
	shard_type = SHARD_SHARD
	tableslam_noise = 'sound/effects/glass_hit.ogg'
	hardness = 40
	weight = 30
	value = 2
	stack_origin_tech = list(TECH_MATERIAL = 2)
	composite_material = list(MATERIAL_STEEL = 1875, MATERIAL_GLASS = 3750)
	window_options = list("One Direction" = 1, "Full Window" = 4, "Windoor" = 5)
	created_window = /obj/structure/window/reinforced

/singleton/material/glass/phoron
	name = "borosilicate glass"
	display_name = "borosilicate glass"
	stack_type = /obj/item/stack/material/glass/phoronglass
	flags = MATERIAL_BRITTLE
	integrity = 100
	value = 30
	icon_colour = "#FC2BC5"
	stack_origin_tech = list(TECH_MATERIAL = 4)
	created_window = /obj/structure/window/borosilicate
	golem = SPECIES_GOLEM_PHORON

/singleton/material/glass/phoron/reinforced
	name = "reinforced borosilicate glass"
	display_name = "reinforced borosilicate glass"
	stack_type = /obj/item/stack/material/glass/phoronrglass
	stack_origin_tech = list(TECH_MATERIAL = 5)
	composite_material = list() //todo
	created_window = /obj/structure/window/borosilicate/reinforced
	hardness = 40
	weight = 30
	value = 40

/singleton/material/plastic
	name = "plastic"
	shaping_tool = CRAFTING_TOOL_SHARP
	stack_type = /obj/item/stack/material/plastic
	flags = MATERIAL_BRITTLE
	icon_colour = "#CCCCCC"
	hardness = 10
	weight = 12
	protectiveness = 5 // 20%
	melting_point = T0C+371 //assuming heat resistant plastic
	stack_origin_tech = list(TECH_MATERIAL = 3)
	golem = SPECIES_GOLEM_PLASTIC
	drop_sound = 'sound/items/drop/plastic_sheet.ogg'
	pickup_sound = 'sound/items/pickup/plastic_sheet.ogg'

/singleton/material/plastic/holographic
	name = "holoplastic"
	display_name = "plastic"
	stack_type = null
	shard_type = SHARD_NONE

/singleton/material/rubber
	name = "rubber"
	stack_type = /obj/item/stack/material/rubber
	flags = MATERIAL_PADDING
	icon_colour = "#55545A"
	hardness = 2
	weight = 2
	integrity = 6
	base_clothing_health = 240
	protectiveness = 2
	conductive = FALSE
	conductivity = 0
	ignition_point = T0C + 300
	melting_point = T0C + 250
	drop_sound = 'sound/items/drop/rubber.ogg'
	pickup_sound = 'sound/items/pickup/rubber.ogg'

/singleton/material/mhydrogen
	name = "metallic hydrogen"
	display_name = "metallic hydrogen"
	stack_type = /obj/item/stack/material/mhydrogen
	icon_colour = "#E6C5DE"
	stack_origin_tech = list(TECH_MATERIAL = 6, TECH_POWER = 6, TECH_MAGNET = 5)
	value = 100
	conductivity = 100
	golem = SPECIES_GOLEM_HYDROGEN
	is_fusion_fuel = TRUE

/singleton/material/platinum
	name =  "platinum"
	stack_type = /obj/item/stack/material/platinum
	icon_colour = "#9999FF"
	weight = 27
	value = 200
	conductivity = 9.43
	stack_origin_tech = list(TECH_MATERIAL = 2)
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"

/singleton/material/iron
	name = "iron"
	stack_type = /obj/item/stack/material/iron
	icon_colour = "#5C5454"
	weight = 22
	value = 5
	conductivity = 10
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	golem = SPECIES_GOLEM_IRON
	hitsound = 'sound/weapons/smash.ogg'
	weapon_hitsound = 'sound/weapons/metalhit.ogg'
	is_fusion_fuel = TRUE

/singleton/material/aluminium
	name = "aluminium"
	stack_type = /obj/item/stack/material/aluminium
	icon_colour = "#cccdcc"
	weight = 18
	conductivity = 29.48
	hitsound = 'sound/weapons/smash.ogg'
	weapon_hitsound = 'sound/weapons/metalhit.ogg'

/singleton/material/lead
	name = "lead"
	stack_type = /obj/item/stack/material/lead
	icon_colour = "#5f5960"
	weight = 32
	conductivity = 4.39
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	hitsound = 'sound/weapons/smash.ogg'
	weapon_hitsound = 'sound/weapons/metalhit.ogg'

// Adminspawn only, do not let anyone get this.
/singleton/material/elevatorium
	name = "elevatorium"
	display_name = "elevator paneling"
	stack_type = null
	icon_colour = "#666666"
	wall_colour = "#666666"
	wall_icon = 'icons/turf/smooth/composite_solid_color.dmi'
	integrity = 1200
	melting_point = 6000
	explosion_resistance = 200
	hardness = 500
	weight = 500
	protectiveness = 80

/singleton/material/wood
	name = "wood"
	shaping_tool = CRAFTING_TOOL_BLADE
	assembly_tool = TOOL_HAMMER
	stack_type = /obj/item/stack/material/wood // why wouldn't it have a stacktype seriously guys why
	icon_colour = WOOD_COLOR_GENERIC
	wall_colour = WOOD_COLOR_GENERIC
	integrity = 50
	icon_base = "wood"
	wall_icon = 'icons/turf/smooth/composite_wood.dmi'
	explosion_resistance = 2
	shard_type = SHARD_SPLINTER
	shard_can_repair = 0 // you can't weld splinters back into planks
	hardness = 15
	weight = 18
	protectiveness = 8 // 28%
	value = 3
	conductivity = 1
	melting_point = T0C+300 //okay, not melting in this case, but hot enough to destroy wood
	ignition_point = T0C+288
	stack_origin_tech = list(TECH_MATERIAL = 1, TECH_BIO = 1)
	dooropen_noise = 'sound/effects/doorcreaky.ogg'
	door_icon_base = "wood"
	destruction_desc = "splinters"
	shatter_sound = SFX_BREAK_WOOD
	sheet_singular_name = "plank"
	sheet_plural_name = "planks"
	golem = SPECIES_GOLEM_WOOD
	hitsound = 'sound/effects/woodhit.ogg'
	drop_sound = 'sound/items/drop/wood_sheet.ogg'
	pickup_sound = 'sound/items/pickup/wood_sheet.ogg'
	weapon_drop_sound = 'sound/items/drop/woodweapon.ogg'
	weapon_pickup_sound = 'sound/items/pickup/woodweapon.ogg'
	weapon_hitsound = 'sound/weapons/woodenhit.ogg'
	reinf_icon = "reinf_wood"

/singleton/material/wood/birch
	name = "birch wood"
	stack_type = /obj/item/stack/material/wood/coloured/birch
	icon_colour = WOOD_COLOR_BIRCH

/singleton/material/wood/mahogany
	name = "mahogany wood"
	stack_type = /obj/item/stack/material/wood/coloured/mahogany
	icon_colour = WOOD_COLOR_RICH

/singleton/material/wood/maple
	name = "maple wood"
	stack_type = /obj/item/stack/material/wood/coloured/maple
	icon_colour = WOOD_COLOR_PALE

/singleton/material/wood/bamboo
	name = "bamboo wood"
	stack_type = /obj/item/stack/material/wood/coloured/bamboo
	icon_colour = WOOD_COLOR_PALE2

/singleton/material/wood/ebony
	name = "ebony wood"
	stack_type = /obj/item/stack/material/wood/coloured/ebony
	icon_colour = WOOD_COLOR_BLACK

/singleton/material/wood/walnut
	name = "walnut wood"
	stack_type = /obj/item/stack/material/wood/coloured/walnut
	icon_colour = WOOD_COLOR_CHOCOLATE

/singleton/material/wood/yew
	name = "yew wood"
	stack_type = /obj/item/stack/material/wood/coloured/yew
	icon_colour = WOOD_COLOR_YELLOW

/singleton/material/wood/log //This is gonna replace wood planks in a  way for NBT, leaving it here for now
	name = "log"
	stack_type = /obj/item/stack/material/wood/log
	icon_colour = "#824B28"
	integrity = 50
	explosion_resistance = 4
	hardness = 30
	weight = 30 //Logs are heavier then normal pieces of wood
	conductivity = 0.8
	melting_point = T0C+380
	ignition_point = T0C+328
	destruction_desc = "splinters"
	sheet_singular_name = "pice"
	sheet_plural_name = "piles"

/singleton/material/wood/log/generate_recipes()
	// Unprocessed wood cannot be used as planks.
	recipes += crafting_definitions(MATERIAL_WOOD_LOG)

/singleton/material/wood/branch
	name = "branch"
	stack_type = /obj/item/stack/material/wood/branch
	icon_colour = "#824B28"
	integrity = 10
	explosion_resistance = 0
	hardness = 0.1
	weight = 7
	melting_point = T0C+220
	ignition_point = T0C+218
	sheet_singular_name = "bundle"
	sheet_plural_name = "bundle"

/singleton/material/wood/branch/generate_recipes()
	// Unprocessed wood cannot be used as planks.
	recipes += crafting_definitions(MATERIAL_WOOD_BRANCH)

/singleton/material/rust
	name = "rust"
	display_name = "rusty steel"
	stack_type = null
	icon_colour = "#B7410E"
	icon_base = "arust"
	wall_icon = 'icons/turf/smooth/rusty_wall.dmi'
	integrity = 250
	explosion_resistance = 8
	hardness = 15
	weight = 18

/singleton/material/wood/holographic
	name = "holowood"
	display_name = "wood"
	stack_type = null
	shard_type = SHARD_NONE
	value = 0

/singleton/material/cardboard
	name = "cardboard"
	stack_type = /obj/item/stack/material/cardboard
	flags = MATERIAL_BRITTLE
	icon_colour = COLOR_CARDBOARD
	integrity = 5
	base_clothing_health = 75
	hardness = 1
	weight = 1
	protectiveness = 0 // 0%
	value = 0
	ignition_point = T0C+232 //"the temperature at which book-paper catches fire, and burns." close enough
	melting_point = T0C+232 //temperature at which cardboard walls would be destroyed
	stack_origin_tech = list(TECH_MATERIAL = 1)
	door_icon_base = "wood"
	destruction_desc = "crumples"
	shatter_sound = SFX_BREAK_CARDBOARD
	golem = SPECIES_GOLEM_CARDBOARD
	drop_sound = 'sound/items/drop/cardboard_sheet.ogg'
	pickup_sound = 'sound/items/pickup/cardboard_sheet.ogg'
	weapon_hitsound = 'sound/weapons/cardboardhit.ogg'

/singleton/material/paper
	name = "paper"
	flags = MATERIAL_BRITTLE
	icon_colour = COLOR_WHITE
	integrity = 2
	base_clothing_health = 75
	hardness = 1
	weight = 1
	protectiveness = 0
	ignition_point = T0C + 232
	melting_point = T0C + 232
	destruction_desc = "crumples"
	drop_sound = 'sound/items/drop/paper.ogg'
	pickup_sound = 'sound/items/pickup/paper.ogg'

/singleton/material/cult
	name = "cult"
	display_name = "daemon stone"
	icon_base = "cult"
	wall_icon = 'icons/turf/smooth/cult_wall.dmi'
	icon_colour = COLOR_CULT
	reinf_icon = "reinf_cult"
	dooropen_noise = 'sound/effects/doorcreaky.ogg'
	door_icon_base = "resin"
	shard_type = SHARD_STONE_PIECE
	sheet_singular_name = "brick"
	sheet_plural_name = "bricks"

/singleton/material/cult/place_dismantled_girder(var/turf/target)
	new /obj/structure/girder/cult(target)

/singleton/material/cult/place_dismantled_product(var/turf/target)
	new /obj/effect/decal/cleanable/blood(target)

/singleton/material/cult/reinf
	name = "cult_reinforced"
	icon_colour = COLOR_CULT_REINFORCED
	display_name = "human remains"

/singleton/material/cult/reinf/place_dismantled_product(var/turf/target)
	new /obj/effect/decal/remains/human(target)

/singleton/material/resin
	name = "resin"
	icon_colour = "#E85DD8"
	dooropen_noise = 'sound/effects/attackblob.ogg'
	door_icon_base = "resin"
	melting_point = T0C+300
	sheet_singular_name = "blob"
	sheet_plural_name = "blobs"

/singleton/material/leather
	name = "leather"
	icon_colour = COLOR_LEATHER
	stack_type = /obj/item/stack/material/leather
	stack_origin_tech = list(TECH_MATERIAL = 2)
	flags = MATERIAL_PADDING
	integrity = 5
	hardness = 1
	weight = 1
	value = 3
	ignition_point = T0C+300
	melting_point = T0C+300
	protectiveness = 3 // 13%
	golem = SPECIES_GOLEM_MEAT
	drop_sound = 'sound/items/drop/skin_sheet.ogg'
	pickup_sound = 'sound/items/pickup/skin_sheet.ogg'

/singleton/material/leather/fine
	name = "fine leather"
	icon_colour = "#4B3A27"
	stack_type = /obj/item/stack/material/leather/fine
	ignition_point = T0C+320
	melting_point = T0C+320

/singleton/material/cotton
	name = "cotton"
	display_name ="cotton"
	icon_colour = "#FFFFFF"
	flags = MATERIAL_PADDING
	ignition_point = T0C+232
	melting_point = T0C+300
	protectiveness = 1 // 4%
	integrity = 5
	hardness = 1
	weight = 1
	golem = SPECIES_GOLEM_CLOTH
	drop_sound = SFX_CLOTH_DROP
	pickup_sound = SFX_CLOTH_PICKUP
	weapon_hitsound = 'sound/weapons/towelwhip.ogg'

/singleton/material/carpet
	name = "carpet"
	display_name = "comfy"
	use_name = "red upholstery"
	stack_type = /obj/item/stack/tile/carpet
	integrity = 5
	hardness = 1
	weight = 1
	icon_colour = COLOR_RED
	flags = MATERIAL_PADDING
	ignition_point = T0C+232
	melting_point = T0C+300
	sheet_singular_name = "tile"
	sheet_plural_name = "tiles"
	protectiveness = 1 // 4%
	icon_base = "carpet"
	table_icon = 'icons/obj/structure/tables/fancy_table.dmi'
	golem = SPECIES_GOLEM_CLOTH
	drop_sound = SFX_CLOTH_DROP
	pickup_sound = SFX_CLOTH_PICKUP
	weapon_hitsound = 'sound/weapons/towelwhip.ogg'

/singleton/material/carpet/black
	name = "carpet_black"
	use_name = "black upholstery"
	stack_type = /obj/item/stack/tile/carpet/black
	icon_colour = COLOR_BLACK
	icon_base = "carpet_black"
	table_icon = 'icons/obj/structure/tables/fancy_table_black.dmi'

/singleton/material/carpet/blue
	name = "carpet_blue"
	use_name = "blue upholstery"
	stack_type = /obj/item/stack/tile/carpet/lightblue
	icon_colour = COLOR_BLUE
	icon_base = "carpet_blue"
	table_icon = 'icons/obj/structure/tables/fancy_table_blue.dmi'

/singleton/material/carpet/cyan
	name = "carpet_cyan"
	use_name = "cyan upholstery"
	stack_type = /obj/item/stack/tile/carpet/cyan
	icon_colour = COLOR_CYAN
	icon_base = "carpet_cyan"
	table_icon = 'icons/obj/structure/tables/fancy_table_cyan.dmi'

/singleton/material/carpet/green
	name = "carpet_green"
	use_name = "green upholstery"
	stack_type = /obj/item/stack/tile/carpet/green
	icon_colour = COLOR_GREEN
	icon_base = "carpet_green"
	table_icon = 'icons/obj/structure/tables/fancy_table_green.dmi'

/singleton/material/carpet/orange
	name = "carpet_orange"
	use_name = "orange upholstery"
	stack_type = /obj/item/stack/tile/carpet/orange
	icon_colour = COLOR_ORANGE
	icon_base = "carpet_orange"
	table_icon = 'icons/obj/structure/tables/fancy_table_green.dmi'

/singleton/material/carpet/purple
	name = "carpet_purple"
	use_name = "purple upholstery"
	stack_type = /obj/item/stack/tile/carpet/purple
	icon_colour = COLOR_PURPLE
	icon_base = "carpet_purple"
	table_icon = 'icons/obj/structure/tables/fancy_table_purple.dmi'

/singleton/material/carpet/red
	name = "carpet_red"
	stack_type = /obj/item/stack/tile/carpet/red
	icon_colour = COLOR_RED
	icon_base = "carpet_red"
	table_icon = 'icons/obj/structure/tables/fancy_table_red.dmi'

/singleton/material/cloth
	name = "cloth"
	stack_type = /obj/item/stack/material/cloth
	stack_origin_tech = list(TECH_MATERIAL = 2)
	door_icon_base = "wood"
	ignition_point = T0C+232
	melting_point = T0C+300
	protectiveness = 1 // 4%
	flags = MATERIAL_PADDING
	integrity = 5
	hardness = 1
	weight = 1
	golem = SPECIES_GOLEM_CLOTH
	drop_sound = SFX_CLOTH_DROP
	pickup_sound = SFX_CLOTH_PICKUP
	weapon_hitsound = 'sound/weapons/towelwhip.ogg'

/singleton/material/hide //TODO make different hides somewhat different among them
	name = "hide"
	stack_origin_tech = list(TECH_MATERIAL = 2)
	stack_type = /obj/item/stack/material/animalhide
	door_icon_base = "wood"
	icon_colour = COLOR_LEATHER
	ignition_point = T0C+232
	melting_point = T0C+300
	flags = MATERIAL_PADDING
	integrity = 5
	hardness = 1
	weight = 1
	protectiveness = 3 // 13%
	golem = SPECIES_GOLEM_MEAT
	drop_sound = 'sound/items/drop/skin_sheet.ogg'
	pickup_sound = 'sound/items/pickup/skin_sheet.ogg'
	value = 5

/singleton/material/hide/corgi
	name = "corgi hide"
	stack_type = /obj/item/stack/material/animalhide/corgi
	icon_colour = "#F9A635"

/singleton/material/hide/cat
	name = "cat hide"
	stack_type = /obj/item/stack/material/animalhide/cat
	icon_colour = "#444444"

/singleton/material/hide/monkey
	name = "monkey hide"
	stack_type = /obj/item/stack/material/animalhide/monkey
	icon_colour = "#914800"

/singleton/material/hide/lizard
	name = "lizard hide"
	stack_type = /obj/item/stack/material/animalhide/lizard
	icon_colour = "#34AF10"

/singleton/material/hide/human
	name = "human hide"
	stack_type = /obj/item/stack/material/animalhide/human
	icon_colour = "#833C00"
	value = 35

/singleton/material/hide/barehide
	name = "bare hide"
	stack_type = /obj/item/stack/material/animalhide/barehide

/singleton/material/hide/wetleather
	name = "wet leather"
	craftable = FALSE
	stack_type = /obj/item/stack/material/animalhide/wetleather

/singleton/material/bone
	name = "bone"
	icon_colour = "#e3dac9"
	icon_base = "stone"
	reinf_icon = "reinf_stone"
	sheet_singular_name = "bone"
	sheet_plural_name = "bones"
	weight = 10
	hardness = 20
	integrity = 70
	value = 5
	stack_origin_tech = list(TECH_MATERIAL = 2)
	door_icon_base = "stone"
	protectiveness = 10 // 33%
	golem = SPECIES_GOLEM_MEAT

/singleton/material/bone/necromancer
	name = "cursed bone"
	weight = 20
	integrity = 150
	hardness = 60
	protectiveness = 20 // 50%
	value = 50

/singleton/material/vaurca
	name = "biomass_vaurca"
	display_name = "alien biomass"
	stack_type = null
	icon_colour = "#1C7400"
	icon_base = "vaurca"
	wall_icon = 'icons/turf/smooth/vaurca_wall.dmi'
	integrity = 400
	melting_point = 6000
	explosion_resistance = 25
	hardness = 80
	weight = 23
	protectiveness = 20 // 50%
	conductivity = 10

/singleton/material/shuttle
	name = "shuttle"
	display_name = "plastitanium alloy"
	stack_type = null
	reinf_icon = "no_sprite"//placeholder
	icon_base = "shuttle"
	//wall_icon = 'icons/turf/smooth/composite_solid_color.dmi'
	integrity = 600
	melting_point = 6000       // Hull plating.
	explosion_resistance = 200 // Hull plating.
	hardness = 500
	weight = 500
	protectiveness = 80 // 80%
	cut_delay = 20 SECONDS

/singleton/material/shuttle/skrell
	name = "skrell"
	table_icon = 'icons/obj/structure/tables/skrell_table.dmi'
	display_name = "superadvanced alloy"
	weight = 23
	icon_colour = null
	icon_base = "skrell"

/singleton/material/graphite
	name = "graphite"
	stack_type = /obj/item/stack/material/graphite
	icon_colour = "#666666"
	shard_type = SHARD_STONE_PIECE
	weight = 20
	hardness = 20
	protectiveness = 5 // 20%
	conductivity = 5
	sheet_singular_name = "bar"
	sheet_plural_name = "bars"
	drop_sound = 'sound/items/drop/boots.ogg'
	pickup_sound = 'sound/items/pickup/boots.ogg'

/singleton/material/tritium
	name = "tritium"
	stack_type = /obj/item/stack/material/tritium
	icon_colour = "#777777"
	stack_origin_tech = list(TECH_MATERIAL = 5)
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	is_fusion_fuel = TRUE
	value = 300

/singleton/material/deuterium
	name = "deuterium"
	stack_type = /obj/item/stack/material/deuterium
	icon_colour = "#999999"
	stack_origin_tech = list(TECH_MATERIAL = 3)
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	is_fusion_fuel = TRUE

/singleton/material/boron
	name = "boron"
	stack_type = /obj/item/stack/material/boron
	icon_colour = "#bbbbbb"
	stack_origin_tech = list(TECH_MATERIAL = 3)
	sheet_singular_name = "ingot"
	sheet_plural_name = "ingots"
	is_fusion_fuel = TRUE
