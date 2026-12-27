/obj/structure/barricade/liquid
	parent_type = /obj/structure/barricade/bag
	name = "liquid-bag barricade"
	icon = 'icons/obj/structure/barricade/liquidbag.dmi'
	desc = "Bags filled with a non-Newtonian liquid that hardens in response to impacts. Quick to assemble."
	icon_state = "liquidbag1"
	maxhealth = 100
	stage_health = list(100, 200, 300, 400, 600)
	armor = list(
		MELEE = ARMOR_MELEE_SMALL,
		BULLET = ARMOR_BALLISTIC_MEDIUM,
		LASER = ARMOR_LASER_MEDIUM,
		ENERGY = 30,
		BOMB = 0,
		BIO = ARMOR_BIO_SHIELDED,
		FIRE = 80
	)
	stack_type = /obj/item/stack/liquidbags
	hitsound = 'sound/weapons/Genhit.ogg'
	barricade_type = "liquidbag"
	coverage = 85

/obj/structure/barricade/liquid/wired
	build_stage = 5
	is_wired = TRUE

/obj/structure/barricade/liquid/crowbar_act(mob/living/user, obj/item/tool)
	return disassemble_with_tool(user, tool, shovel_disassembly_time)

/obj/structure/barricade/liquid/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "A crowbar can also be used to separate the bags."
