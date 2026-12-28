ABSTRACT_TYPE(/obj/item/armor_plate)
	name = "armor plate"
	icon = 'icons/obj/item/clothing/suit/armor/modular_armor/armor_plates.dmi'
	should_use_health = TRUE
	maxhealth = 100
	armor_type = /datum/armor/integrity

/obj/item/armor_plate/standard
	name = "level II armor plate"
	desc = "A level II armor plate. This will stop pistol-caliber projectiles."
	icon_state = "plate_standard"
	armor = list(
		MELEE = ARMOR_MELEE_STEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED
	)

/obj/item/armor_plate/heavy
	name = "level III heavy armor plate"
	desc = "A heavy and menacing level III armor plate. Tan armor plates went out of style centuries ago!"
	icon_state = "plate_heavy"
	item_state = "plate_heavy"
	maxhealth = 300
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_INTERMED_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_RESISTANT,
		BOMB = ARMOR_BOMB_PADDED,
	)
	slowdown = 0.2

/obj/item/armor_plate/ballistic
	name = "level III ballistic armor plate"
	desc = "A level III heavy alloy ballistic armor plate in gunmetal grey. Shockingly stylish, but also shockingly tiring to wear!"
	icon_state = "plate_ballistic"
	maxhealth = 250
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_FULL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED
	)
	slowdown = 0.2

/obj/item/armor_plate/riot
	name = "riot armor plate"
	desc = "A heavily padded riot armor plate. Many Biesellites wish they had these for Black Friday!"
	icon_state = "plate_ballistic" //todomatt
	maxhealth = 250
	armor = list(
		MELEE = ARMOR_MELEE_PLASTITANIUM,
		BULLET = ARMOR_BALLISTIC_INTERMED_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED
	)
	slowdown = 0.2

/obj/item/armor_plate/ablative
	name = "ablative armor plate"
	desc = "A heavy ablative armor plate. Shine like a diamond!"
	icon_state = "plate_ablative"
	maxhealth = 250
	armor = list(
		MELEE = ARMOR_MELEE_STEEL,
		BULLET = ARMOR_BALLISTIC_INTERMED_CALIBER,
		LASER = ARMOR_LASER_HIGH_HEAT,
		ENERGY = ARMOR_ENERGY_RESISTANT
	)
	slowdown = 0.2
	siemens_coefficient = 0
