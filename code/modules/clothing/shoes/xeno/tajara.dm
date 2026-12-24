ABSTRACT_TYPE(/obj/item/clothing/shoes/tajara)

/obj/item/clothing/shoes/tajara/footwraps
	name = "kah'romra"
	desc = "Native foot and leg wear worn by Tajara, completely covering the legs in wraps and the feet in adhomian fabric."
	icon = 'icons/obj/tajara_items.dmi'
	icon_state = "adhomai_shoes"
	item_state = "adhomai_shoes"
	body_parts_covered = FEET|LEGS
	species_restricted = list(BODYTYPE_TAJARA)
	contained_sprite = TRUE
	move_trail = null
	desc_extended = "Kahriye Romra, often shortened to Kah'Romra or just Romra, are a traditional set of Adhomian fabrics \
	and leathers that wrap the legs and feet. The style of footwear has existed on Adhomai for longer than recorded history \
	and continues to survive well into the modern eras of Tajaran history. The combination of tough leathers on the feet, and \
	insulating fabrics and furs along the legs combine the warmth and protection needed to cross Adhomai's rugged terrain. \
	Modern Kah'Romra utilize treated fabrics and leathers for increased durability."

// Flats.
// since everything except the onmob is a carbon copy, we just add another onmob sprite with the proper suffix and the species restriction to avoid bloat

/obj/item/clothing/shoes/flats/tajara
	desc = "A pair of black women's flats. Refitted for Tajara."
	name = "black dress flats"
	icon_state = "blackdf"
	item_state = "blackdf"
	species_restricted = list(BODYTYPE_TAJARA)

/obj/item/clothing/shoes/flats/tajara/red
	desc = "A pair of red women's flats. Refitted for Tajara."
	name = "red dress flats"
	icon_state = "reddf"
	item_state = "reddf"

/obj/item/clothing/shoes/flats/tajara/blue
	desc = "A pair of blue women's flats. Refitted for Tajara."
	name = "blue dress flats"
	icon_state = "bluedf"
	item_state = "bluedf"

/obj/item/clothing/shoes/flats/tajara/green
	desc = "A pair of green women's flats. Refitted for Tajara."
	name = "green dress flats"
	icon_state = "greendf"
	item_state = "greendf"

/obj/item/clothing/shoes/flats/tajara/purple
	desc = "A pair of purple  women's flats. Refitted for Tajara."
	name = "purple dress flats"
	icon_state = "purpledf"
	item_state = "purpledf"

/obj/item/clothing/shoes/flats/tajara/white
	desc = "A pair of white women's flats. Refitted for Tajara."
	name = "white dress flats"
	icon_state = "whitedf"
	item_state = "whitedf"

// these look completely different and should be called something else

/obj/item/clothing/shoes/flats/tajara/scarlet
	name = "scarlet dress flats"
	desc = "A pair of scarlet women's flats, made specifically for tajara."
	icon_state = "flats_scarlet"
	item_state = "flats_scarlet"
	icon_supported_species_tags = list("taj")

/obj/item/clothing/shoes/flats/tajara/mauve
	name = "mauve dress flats"
	desc = "A pair of mauve women's flats, made specifically for tajara."
	icon_state = "flats_mauve"
	item_state = "flats_mauve"
	icon_supported_species_tags = list("taj")

/obj/item/clothing/shoes/flats/tajara/dark
	name = "dark dress flats"
	desc = "A pair of dark women's flats, made specifically for tajara."
	icon_state = "flats_dark"
	item_state = "flats_dark"
	icon_supported_species_tags = list("taj")

// Jackboots

/obj/item/clothing/shoes/jackboots/tajara // Because yes, Tajara don't leave their toes out all the time.
	name = "jackboots"
	desc = "Tall synthleather boots with an artificial shine. Fitted for Tajara."
	icon_supported_species_tags = list("taj")
	species_restricted = list(BODYTYPE_TAJARA)

/obj/item/clothing/shoes/jackboots/tajara/cavalry
	name = "cavalry jackboots"
	desc = "Calf-length cavalry synthleather boots, Fitted for Tajara."
	icon_state = "cavalryboots"
	item_state = "cavalryboots"

/obj/item/clothing/shoes/jackboots/tajara/riding
	name = "riding jackboots"
	desc = "Knee-high riding synthleather boots with an artificial shine. Fitted for Tajara"
	icon_state = "ridingboots"
	item_state = "ridingboots"

/obj/item/clothing/shoes/workboots/tajara
	name = "tajaran workboots"
	desc = "A pair of steel-toed work boots designed for use in industrial settings. Safety first. Fitted for Tajara."
	species_restricted = list(BODYTYPE_TAJARA)

/obj/item/clothing/shoes/workboots/tajara/brown
	name = "brown tajaran workboots"
	desc = "A pair of brown steel-toed work boots designed for use in industrial settings. Safety first. Fitted for Tajara."
	icon_state = "workboots_brown"
	item_state = "workboots_brown"

/obj/item/clothing/shoes/workboots/tajara/grey
	name = "grey tajaran workboots"
	desc = "A pair of grey steel-toed work boots designed for use in industrial settings. Safety first. Fitted for Tajara."
	icon_state = "workboots_grey"
	item_state = "workboots_grey"

/obj/item/clothing/shoes/workboots/tajara/dark
	name = "dark tajaran workboots"
	desc = "A pair of dark steel-toed work boots designed for use in industrial settings. Safety first. Fitted for Tajara."
	icon_state = "workboots_dark"
	item_state = "workboots_dark"

/obj/item/clothing/shoes/winter/tajara
	name = "tajaran winter boots"
	desc = "A pair of heavy winter boots made out of animal furs, reaching up to the knee. Fitted for Tajara."
	icon_state = "winterboots"
	item_state = "winterboots"
	species_restricted = list(BODYTYPE_TAJARA)

/obj/item/clothing/shoes/workboots/tajara/adhomian_boots
	name = "\improper Adhomian boots"
	icon = 'icons/obj/tajara_items.dmi'
	desc = "A pair of Tajaran boots designed for the rough terrain of Adhomai."
	icon_state = "adhomian_boots"
	item_state = "adhomian_boots"
	icon_supported_species_tags = null
	contained_sprite = TRUE

/obj/item/clothing/shoes/tajara/fancy
	name = "fancy Adhomian shoes"
	desc = "A pair of fancy Tajaran shoes used for formal occasions."
	icon = 'icons/obj/tajara_items.dmi'
	icon_state = "fancy_shoes"
	item_state = "fancy_shoes"
	body_parts_covered = FEET
	species_restricted = list(BODYTYPE_TAJARA)
	contained_sprite = TRUE

/obj/item/clothing/shoes/tajara/armored
	name = "\improper Adhomian armored boots"
	icon = 'icons/obj/tajara_items.dmi'
	desc = "A pair of armored adhomian boots."
	icon_state = "armored_legs"
	item_state = "armored_legs"
	contained_sprite = TRUE

	body_parts_covered = FEET|LEGS
	species_restricted = list(BODYTYPE_TAJARA)
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_MINOR
	)

// High-heeled Adhomian Shoes
/obj/item/clothing/shoes/heels/tajara
	name = "black high-heeled Adhomian shoes"
	desc = "A pair of black heels adapted specifically for tajara anatomy, in the latest style."
	icon_state = "heels_black"
	item_state = "heels_black"
	species_restricted = list(BODYTYPE_TAJARA)

/obj/item/clothing/shoes/heels/tajara/red
	name = "red high-heeled Adhomian shoes"
	desc = "A pair of red heels adapted specifically for tajara anatomy, in the latest style."
	icon_state = "heels_red"
	item_state = "heels_red"

/obj/item/clothing/shoes/sneakers/black/tajara
	name = "black saddle shoes"
	desc = "A pair of black, well-cared for saddle shoes, made for tajara anatomy. Nifty!"
	species_restricted = list(BODYTYPE_TAJARA)
	icon_supported_species_tags = list("taj")

// Adhomian Loafers
// again, completely identical to regular laceups except by onmob, name and equipability. is this bloat? yes. do i have the discretion to change this? no.
/obj/item/clothing/shoes/laceup/tajara
	name = "black Adhomian oxfords"
	desc = "A pair of black men's oxfords, made specifically for tajara anatomy. Pipe and robe not included."
	species_restricted = list(BODYTYPE_TAJARA)
	icon_supported_species_tags = list("taj")

/obj/item/clothing/shoes/laceup/brown/tajara
	name = "brown Adhomian oxfords"
	desc = "A pair of brown men's loafers, made specifically for tajara anatomy. Pipe and robe not included."
	species_restricted = list(BODYTYPE_TAJARA)
	icon_supported_species_tags = list("taj")
