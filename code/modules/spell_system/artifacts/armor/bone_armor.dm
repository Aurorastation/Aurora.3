/obj/item/clothing/suit/armor/bone
	name = "bone armor"
	desc = "A rudimentary armor made of bones of several creatures."
	icon = 'icons/obj/wizard_gear.dmi'
	icon_state = "bonearmor"
	item_state = "bonearmor"
	contained_sprite = TRUE
	species_restricted = list(BODYTYPE_SKELETON)
	body_parts_covered = UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	armor = list(MELEE = ARMOR_MELEE_PLASTEEL, BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER, LASER = ARMOR_LASER_MEDIUM_HEAT, ENERGY = ARMOR_ENERGY_MINOR, BOMB = ARMOR_BOMB_PADDED, BIO = 0, RAD = 0)

/obj/item/clothing/head/helmet/bone
	name = "bone helmet"
	desc = "A rudimentary helmet made of some dead creature."
	icon = 'icons/obj/wizard_gear.dmi'
	icon_state = "skull"
	item_state = "skull"
	contained_sprite = TRUE
	species_restricted = list(BODYTYPE_SKELETON)
	armor = list(MELEE = ARMOR_MELEE_PLASTEEL, BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER, LASER = ARMOR_LASER_MEDIUM_HEAT, ENERGY = ARMOR_ENERGY_MINOR, BOMB = ARMOR_BOMB_PADDED, BIO = 0, RAD = 0)
