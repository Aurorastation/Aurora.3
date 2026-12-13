/obj/item/clothing/head/helmet/space/cult
	name = "eldritch voidsuit helmet"
	desc = "A bulky armored voidsuit helmet, bristling with menacing spikes. It looks space proof."
	icon_state = "cult_helmet"
	armor = list(
		MELEE = ARMOR_MELEE_PLASTITANIUM,
		BULLET = ARMOR_BALLISTIC_INTERMED_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		BOMB = ARMOR_BOMB_PADDED,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_RESISTANT
		)
	siemens_coefficient = 0
	light_overlay = "helmet_light_dual_red"
	light_color = COLOR_RED_LIGHT
	contained_sprite = FALSE
	icon = 'icons/obj/item/clothing/hats.dmi'

/obj/item/clothing/head/helmet/space/cult/cultify()
	return

/obj/item/clothing/suit/space/cult
	name = "eldritch voidsuit"
	icon_state = "cult_armor"
	item_state = "cult_armor"
	desc = "A bulky armored voidsuit, bristling with menacing spikes. It looks space proof."
	w_class = WEIGHT_CLASS_NORMAL
	allowed = list(/obj/item/book/tome, /obj/item/melee/cultblade, /obj/item/gun/energy/rifle/cult, /obj/item/tank, /obj/item/suit_cooling_unit)
	slowdown = 0.5
	armor = list(
		MELEE = ARMOR_MELEE_PLASTITANIUM,
		BULLET = ARMOR_BALLISTIC_INTERMED_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		BOMB = ARMOR_BOMB_PADDED,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_RESISTANT
		)
	siemens_coefficient = 0
	body_parts_covered = UPPER_TORSO|LOWER_TORSO|LEGS|ARMS|HANDS
	flags_inv = HIDEWRISTS|HIDEGLOVES|HIDEJUMPSUIT|HIDETAIL|HIDESHOES
	contained_sprite = FALSE
	icon = 'icons/obj/item/clothing/suits.dmi'

/obj/item/clothing/suit/space/cult/cultify()
	return
