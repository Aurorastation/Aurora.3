/obj/structure/barricade/sand
	parent_type = /obj/structure/barricade/bag
	name = "sandbag barricade"
	icon = 'icons/obj/structure/barricade/sandbag.dmi'
	desc = "A small wall of tightly packed sandbags. Sturdy, but labor-intensive to assemble."
	icon_state = "sandbag1"
	maxhealth = 75
	stage_health = list(75, 150, 225, 300, 450)
	bag_build_time = 1 SECOND
	armor = list(
		MELEE = 0,
		BULLET = ARMOR_BALLISTIC_PISTOL,
		LASER = ARMOR_LASER_KEVLAR,
		ENERGY = 30,
		BOMB = 0,
		BIO = ARMOR_BIO_SHIELDED,
		FIRE = 80
	)
	stack_type = /obj/item/stack/sandbags
	hitsound = 'sound/weapons/Genhit.ogg'
	barricade_type = "sandbag"

/obj/structure/barricade/sand/wired
	build_stage = 5
	is_wired = TRUE
