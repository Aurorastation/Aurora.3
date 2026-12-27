//
// Hazmat Hoods
//

// Hazmat Hood
/obj/item/clothing/head/hazmat
	name = "hazmat hood"
	desc = "A hood that protects against biological hazards."
	maxhealth = 250
	icon = 'icons/obj/item/clothing/head/hazmat.dmi'
	icon_state = "hazmat"
	item_state = "hazmat"
	contained_sprite = TRUE
	permeability_coefficient = 0
	gas_transfer_coefficient = 0
	siemens_coefficient = 0.75
	armor = list(
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_SMALL
	)
	body_parts_covered = HEAD | FACE | EYES
	flags_inv = HIDEMASK | HIDEEARS | HIDEEYES | BLOCKHAIR

// General
/obj/item/clothing/head/hazmat/general
	icon_state = "hazmat_general"
	item_state = "hazmat_general"

// Research
/obj/item/clothing/head/hazmat/research
	icon_state = "hazmat_research"
	item_state = "hazmat_research"

// Security
/obj/item/clothing/head/hazmat/security
	icon_state = "hazmat_security"
	item_state = "hazmat_security"

// Custodial
/obj/item/clothing/head/hazmat/custodial
	icon_state = "hazmat_custodial"
	item_state = "hazmat_custodial"
