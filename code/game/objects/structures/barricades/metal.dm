/obj/structure/barricade/metal
	CRAFTING_RECIPE(steel_barricade, list(MATERIAL_STEEL), title = "steel barricade", time = 10 SECONDS, on_floor = TRUE, tool = /obj/item/weldingtool, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	parent_type = /obj/structure/barricade/panel
	name = "metal barricade"
	desc = "A sturdy and easily assembled barricade made of metal plates, often used for quick fortifications."
	icon = 'icons/obj/structure/barricade/steel.dmi'
	icon_state = "metal_0"
	build_amt = 4
	maxhealth = 450
	armor = list(
		MELEE = 0,
		BULLET = ARMOR_BALLISTIC_PISTOL,
		LASER = ARMOR_LASER_KEVLAR,
		ENERGY = 30,
		BOMB = 0,
		BIO = ARMOR_BIO_SHIELDED,
		FIRE = 80
	)
	stack_type = /obj/item/stack/material/steel
	material = MATERIAL_STEEL
	stack_amount = 4
	destroyed_stack_amount = 2
	hitsound = 'sound/effects/metalhit.ogg'
	barricade_type = "metal"

/obj/structure/barricade/metal/wired
	is_wired = TRUE
