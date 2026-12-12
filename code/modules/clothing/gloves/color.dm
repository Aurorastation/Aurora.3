/obj/item/clothing/gloves/yellow
	desc = "These gloves will protect the wearer from electric shock."
	name = "insulated gloves"
	icon_state = "yellow"
	item_state = "yellow"
	default_material = MATERIAL_RUBBER
	siemens_coefficient = 0
	permeability_coefficient = 0.05
	drop_sound = 'sound/items/drop/rubber.ogg'
	pickup_sound = 'sound/items/pickup/rubber.ogg'

/obj/item/clothing/gloves/yellow/budget
	name = "budget insulated gloves"
	desc = "These gloves are cheap copies of the coveted gloves, no way this can end badly."
	siemens_coefficient = 1

/obj/item/clothing/gloves/yellow/budget/Initialize(mapload, material_key)
	. = ..()
	// average of 0.5, somewhat better than regular gloves' 0.75
	siemens_coefficient = pick(0, 0.1, 0.3, 0.5, 0.5, 0.75, 1.35)

/obj/item/clothing/gloves/black
	name = "work gloves"
	desc = "These work gloves are thick and fire-resistant."
	icon_state = "black"
	item_state = "black"
	default_material = MATERIAL_LEATHER
	siemens_coefficient = 0.50
	permeability_coefficient = 0.05

	cold_protection = HANDS
	min_cold_protection_temperature = GLOVES_MIN_COLD_PROTECTION_TEMPERATURE
	heat_protection = HANDS
	max_heat_protection_temperature = GLOVES_MAX_HEAT_PROTECTION_TEMPERATURE
	fire_armor = 10

/obj/item/clothing/gloves/orange
	name = "orange gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "orange"
	item_state = "orange"

/obj/item/clothing/gloves/red
	name = "red gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "red"
	item_state = "red"

/obj/item/clothing/gloves/rainbow
	name = "rainbow gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "rainbow"
	item_state = "rainbow"

/obj/item/clothing/gloves/blue
	name = "blue gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "blue"
	item_state = "blue"

/obj/item/clothing/gloves/purple
	name = "purple gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "purple"
	item_state = "purple"

/obj/item/clothing/gloves/green
	name = "green gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "green"
	item_state = "green"

/obj/item/clothing/gloves/grey
	name = "grey gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "gray"
	item_state = "gray"

/obj/item/clothing/gloves/light_brown
	name = "light brown gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "lightbrown"
	item_state = "lightbrown"

/obj/item/clothing/gloves/brown
	name = "brown gloves"
	desc = "A pair of gloves, they don't look special in any way."
	icon_state = "brown"
	item_state = "brown"

/obj/item/clothing/gloves/white
	name = "white gloves"
	desc = "These look pretty fancy."
	icon = 'icons/obj/item/clothing/gloves/latex.dmi'
	icon_state = "latex"
	item_state = "latex"

/obj/item/clothing/gloves/yellow/specialu
	desc = "These gloves will protect the wearer from electric shock. Made special for Unathi use."
	name = "unathi electrical gloves"
	icon_state = "yellow"
	item_state = "yellow"
	siemens_coefficient = 0
	permeability_coefficient = 0.05
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/black/unathi
	name = "unathi work gloves"
	desc = "These work gloves are thick and fire-resistant. These are made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

//more snowflake gloves for the custom loadout

/obj/item/clothing/gloves/red/unathi
	name = "red gloves"
	desc = "Red gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/blue/unathi
	name = "blue gloves"
	desc = "Blue gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/orange/unathi
	name = "orange gloves"
	desc = "Orange gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/purple/unathi
	name = "purple gloves"
	desc = "Purple gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/brown/unathi
	name = "brown gloves"
	desc = "Brown gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/light_brown/unathi
	name = "light brown gloves"
	desc = "Light brown gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/green/unathi
	name = "green gloves"
	desc = "Green gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/grey/unathi
	name = "grey gloves"
	desc = "Grey gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/white/unathi
	name = "white gloves"
	desc = "White gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/rainbow/unathi
	name = "rainbow gloves"
	desc = "Rainbow gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/evening
	name = "evening gloves"
	desc = "A pair of gloves that reach past the elbow."
	icon = 'icons/obj/item/clothing/gloves/colorable_gloves.dmi'
	icon_state = "evening_gloves"
	item_state = "evening_gloves"
	contained_sprite = TRUE

/obj/item/clothing/gloves/evening/unathi
	name = "evening gloves"
	desc = "A pair of gloves that reach past the elbow. These ones are designed for Unathi."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/black_leather
	name = "black leather gloves"
	desc = "A pair of tight-fitting synthleather gloves."
	icon = 'icons/obj/item/clothing/gloves/black_leather_gloves.dmi'
	icon_state = "black_leather"
	item_state = "black_leather"
	contained_sprite = TRUE
	default_material = MATERIAL_LEATHER

/obj/item/clothing/gloves/black_leather/unathi
	name = "black unathi leather gloves"
	desc = "A pair of tight-fitting synthleather gloves made for Unathi use."
	species_restricted = list(BODYTYPE_UNATHI)

/obj/item/clothing/gloves/black_leather/colour
	icon = 'icons/obj/item/clothing/gloves/colorable_gloves.dmi'
	icon_state = "full_leather_colour"
	item_state = "full_leather_colour"
	contained_sprite = TRUE

/obj/item/clothing/gloves/black_leather/colour/unathi
	species_restricted = list(BODYTYPE_UNATHI)
	desc = "Leather gloves made for Unathi use."

/obj/item/clothing/gloves/fingerless
	name = "fingerless gloves"
	desc = "A pair of gloves that don't actually cover the fingers."
	icon = 'icons/obj/item/clothing/gloves/fingerless_gloves.dmi'
	icon_state = "fingerlessgloves"
	item_state = "fingerlessgloves"
	contained_sprite = TRUE
	fingerprint_chance = 100
	clipped = TRUE
	species_restricted = list("exclude",BODYTYPE_GOLEM,BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM,BODYTYPE_VAURCA_BULWARK)

/obj/item/clothing/gloves/fingerless/colour
	icon = 'icons/obj/item/clothing/gloves/colorable_gloves.dmi'
	icon_state = "fingerlessgloves_colour"
	item_state = "fingerlessgloves_colour"

/obj/item/clothing/gloves/fingerless/colour/knitted
	name = "knitted fingerless gloves"
	desc = "A pair of cozy knitted gloves that don't actually cover the fingers."

/obj/item/clothing/gloves/knitted
	name = "knitted gloves"
	desc = "A pair of cozy knitted gloves. They don't appear as restrictive as most other type of gloves"
	icon = 'icons/obj/item/clothing/gloves/colorable_gloves.dmi'
	icon_state = "full_leather_colour"
	item_state = "full_leather_colour"
	contained_sprite = TRUE
	species_restricted = list("exclude",BODYTYPE_GOLEM,BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM)

/obj/item/clothing/gloves/kala
	name = "skrell gloves"
	desc = "A sleek pair of gloves! They seem to be retaining moisture."
	icon = 'icons/obj/item/clothing/gloves/kala_gloves.dmi'
	icon_state = "kala_gloves"
	item_state = "kala_gloves"
	contained_sprite = TRUE

/obj/item/clothing/gloves/mittens
	name = "mittens"
	desc = "These wool mittens are very warm, if you can handle the impracticality of them lacking individual fingers. They also accomodate most hands, clawed or not."
	icon = 'icons/obj/item/clothing/gloves/mittens.dmi'
	icon_state = "mittens"
	item_state = "mittens"
	contained_sprite = TRUE
	species_restricted = list("exclude", null)
	cold_protection = HANDS
	min_cold_protection_temperature = WINTER_MIN_COLD_PROTECTION_TEMPERATURE
