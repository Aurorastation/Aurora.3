// Light rigs are not space-capable, but don't suffer excessive slowdown or sight issues when depowered.
/obj/item/rig/light
	name = "light suit control module"
	desc = "A lighter, less armored hardsuit."
	icon = 'icons/obj/item/clothing/rig/light_ninja.dmi'
	icon_state = "ninja_rig"
	icon_supported_species_tags = list("ipc", "skr", "taj", "una")
	suit_type = "light suit"
	allowed = list(/obj/item/gun,/obj/item/ammo_magazine,/obj/item/ammo_casing,/obj/item/melee/baton,/obj/item/handcuffs,/obj/item/tank,/obj/item/suit_cooling_unit,/obj/item/cell,/obj/item/material/twohanded/fireaxe)
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED
	)
	emp_protection = 100
	slowdown = -0.15
	species_restricted = list(BODYTYPE_HUMAN, BODYTYPE_UNATHI, BODYTYPE_SKRELL, BODYTYPE_VAURCA)
	item_flags = ITEM_FLAG_THICK_MATERIAL
	offline_slowdown = 0
	offline_vision_restriction = 0
	max_pressure_protection = LIGHT_RIG_MAX_PRESSURE
	min_pressure_protection = 0

	chest_type = /obj/item/clothing/suit/space/rig/light
	helm_type =  /obj/item/clothing/head/helmet/space/rig/light
	boot_type =  /obj/item/clothing/shoes/magboots/rig/light
	glove_type = /obj/item/clothing/gloves/rig/light

/obj/item/rig/light/update_slowdown() //Light rigs do not suffer a penalty for undeployed boots
	var/new_slowdown = initial(slowdown)

	if(offline)
		new_slowdown = offline_slowdown

	if(slowdown != new_slowdown)
		slowdown = new_slowdown
		wearer?.update_equipment_speed_mods() //This should only proc if worn, but just in case we check.

/obj/item/clothing/suit/space/rig/light
	name = "suit"
	breach_threshold = 18 //comparable to voidsuits

/obj/item/clothing/gloves/rig/light
	name = "gloves"

/obj/item/clothing/shoes/magboots/rig/light
	name = "shoes"
	movement_sounds = null

/obj/item/clothing/head/helmet/space/rig/light
	name = "hood"

/obj/item/rig/light/hacker
	name = "cybersuit control module"
	suit_type = "cyber"
	desc = "An advanced powered armor suit with many cyberwarfare enhancements. Comes with built-in insulated gloves for safely tampering with electronics."
	icon = 'icons/obj/item/clothing/rig/light_hacker.dmi'
	icon_state = "hacker_rig"

	req_access = list(/datum/access/antag/syndicate::id)

	airtight = FALSE
	seal_delay = 5 //not being vaccum-proof has an upside I guess

	helm_type = /obj/item/clothing/head/lightrig/hacker
	chest_type = /obj/item/clothing/suit/lightrig/hacker
	glove_type = /obj/item/clothing/gloves/lightrig/hacker
	boot_type = /obj/item/clothing/shoes/lightrig/hacker

	initial_modules = list(
		/obj/item/rig_module/ai_container,
		/obj/item/rig_module/power_sink,
		/obj/item/rig_module/datajack,
		/obj/item/rig_module/electrowarfare_suite,
		/obj/item/rig_module/voice,
		/obj/item/rig_module/vision
		)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_SPECIAL

//The cybersuit is not space-proof. It does however, have good siemens_coefficient values
/obj/item/clothing/head/lightrig/hacker
	name = "HUD"
	siemens_coefficient = 0.4
	item_flags = 0

/obj/item/clothing/suit/lightrig/hacker
	siemens_coefficient = 0.4

/obj/item/clothing/shoes/lightrig/hacker
	siemens_coefficient = 0.4
	item_flags = ITEM_FLAG_NO_SLIP //All the other rigs have magboots anyways, hopefully gives the hacker suit something more going for it.

/obj/item/clothing/gloves/lightrig/hacker
	siemens_coefficient = 0

/obj/item/rig/light/hacker/ninja
	initial_modules = list(
		/obj/item/rig_module/ai_container,
		/obj/item/rig_module/power_sink,
		/obj/item/rig_module/datajack,
		/obj/item/rig_module/electrowarfare_suite,
		/obj/item/rig_module/voice,
		/obj/item/rig_module/vision,
		/obj/item/rig_module/teleporter,
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/device/door_hack,
		/obj/item/rig_module/fabricator/energy_net
		)


/obj/item/rig/light/ninja
	name = "stealth suit control module"
	suit_type = "stealth suit"
	desc = "A unique, vacuum-proof suit of nano-enhanced armor designed specifically for stealth operations."
	icon = 'icons/obj/item/clothing/rig/light_ninja.dmi'
	icon_state = "ninja_rig"
	icon_supported_species_tags = list("ipc", "skr", "taj", "una", "vau", "vaw")
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_SHIELDED
	)
	emp_protection = 40
	slowdown = 0

	species_restricted = list(BODYTYPE_HUMAN,BODYTYPE_TAJARA,BODYTYPE_UNATHI, BODYTYPE_SKRELL, BODYTYPE_IPC, BODYTYPE_VAURCA)

	helm_type = /obj/item/clothing/head/helmet/space/rig/light/ninja
	chest_type = /obj/item/clothing/suit/space/rig/light/ninja
	glove_type = /obj/item/clothing/gloves/rig/light/ninja
	boot_type = /obj/item/clothing/shoes/magboots/rig/light/ninja

	req_access = list(/datum/access/antag/syndicate::id)
	initial_modules = list(
		/obj/item/rig_module/vision,
		/obj/item/rig_module/voice,
		/obj/item/rig_module/power_sink,
		/obj/item/rig_module/teleporter,
		/obj/item/rig_module/electrowarfare_suite,
		/obj/item/rig_module/ai_container,
		/obj/item/rig_module/device/door_hack,
		/obj/item/rig_module/datajack,
		/obj/item/rig_module/chem_dispenser/ninja,
		/obj/item/rig_module/anti_theft,
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/stealth_field
	)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT | MODULE_SPECIAL | MODULE_MEDICAL | MODULE_UTILITY | MODULE_VAURCA

/obj/item/clothing/head/helmet/space/rig/light/ninja
	light_overlay = "helmet_light_dual_green"
	light_color = "#3e7c3e"

/obj/item/rig/light/ninja/equipped
	initial_modules = list(
		/obj/item/rig_module/teleporter,
		/obj/item/rig_module/stealth_field,
		/obj/item/rig_module/mounted/energy_blade,
		/obj/item/rig_module/vision,
		/obj/item/rig_module/voice,
		/obj/item/rig_module/fabricator/energy_net,
		/obj/item/rig_module/chem_dispenser,
		/obj/item/rig_module/grenade_launcher,
		/obj/item/rig_module/ai_container,
		/obj/item/rig_module/power_sink,
		/obj/item/rig_module/datajack,
		/obj/item/rig_module/self_destruct,
		/obj/item/rig_module/actuators/combat
		)

/obj/item/clothing/gloves/rig/light/ninja
	name = "insulated gloves"
	siemens_coefficient = 0

/obj/item/clothing/shoes/magboots/rig/light/ninja
	silent = 1

/obj/item/clothing/suit/space/rig/light/ninja
	breach_threshold = 38 //comparable to regular hardsuits


/obj/item/rig/light/stealth
	name = "stealth suit control module"
	suit_type = "stealth"
	desc = "A highly advanced and expensive suit designed for covert operations."
	icon = 'icons/obj/item/clothing/rig/light_stealth.dmi'
	icon_state = "stealth_rig"
	icon_supported_species_tags = list("ipc", "skr", "taj", "una")
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED,
		BIO = ARMOR_BIO_MINOR,
		RAD = ARMOR_RAD_MINOR
	)

	req_access = list(/datum/access/antag/syndicate::id)

	initial_modules = list(
		/obj/item/rig_module/stealth_field,
		/obj/item/rig_module/vision
		)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_SPECIAL

/obj/item/rig/light/offworlder
	name = "exo-stellar skeleton module"
	suit_type = "exo-stellar skeleton"
	desc = "A compact exoskeleton that hugs the body tightly and has various inbuilt utilities for life support."
	lift_capacity_multiplier = 1
	icon = 'icons/obj/item/clothing/rig/offworlder.dmi'
	icon_state = "offworlder_rig"
	icon_supported_species_tags = null
	allowed = list(/obj/item/tank, /obj/item/flashlight)
	armor = list(
		BIO = ARMOR_BIO_MINOR,
		RAD = ARMOR_RAD_MINOR
	)
	slowdown = 0
	airtight = FALSE
	seal_delay = 5
	helm_type = /obj/item/clothing/head/lightrig/offworlder
	chest_type = /obj/item/clothing/suit/lightrig/offworlder
	glove_type = null
	boot_type = null
	cell_draw_rate = CHARGE_DRAIN_LOW

	initial_modules = list(
		/obj/item/rig_module/device/healthscanner,
		/obj/item/rig_module/chem_dispenser/offworlder,
		/obj/item/rig_module/storage
		)

	species_restricted = list(BODYTYPE_HUMAN)

	siemens_coefficient = 0.9

/obj/item/clothing/head/lightrig/offworlder
	name = "helmet"
	flash_protection = FLASH_PROTECTION_MAJOR

/obj/item/clothing/suit/lightrig/offworlder
	body_parts_covered = UPPER_TORSO
	heat_protection = UPPER_TORSO
	cold_protection = UPPER_TORSO
	flags_inv = 0

/obj/item/rig/light/offworlder/colorable
	icon_state = "offworlder_rig_colorable"

/obj/item/rig/light/offworlder/frontier
	name = "advanced mobility hardsuit control module"
	desc = "Patterned off of the standard Exo-Stellar Skeleton, this sophisticated and light hardsuit is a staple of many armed forces throughout the Frontier. The mobility it grants compared to bulkier suits, while still packing the potential for a versatile toolset, has made it especially popular in the often cramped environments of ships and stations."
	lift_capacity_multiplier = 2.25
	icon = 'icons/obj/item/clothing/rig/frontier.dmi'
	icon_state = "frontier_rig"
	suit_type = "advanced mobility hardsuit"
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_SHIELDED
	)
	slowdown = -0.3
	offline_slowdown = 0
	airtight = TRUE
	offline_vision_restriction = TINT_HEAVY
	siemens_coefficient = 0.2
	icon_supported_species_tags = null

	allowed = list(
		/obj/item/flashlight,
		/obj/item/tank,
		/obj/item/gun,
		/obj/item/ammo_magazine,
		/obj/item/ammo_casing,
		/obj/item/melee/baton,
		/obj/item/melee/energy/sword
	)

	initial_modules = list(
		/obj/item/rig_module/device/healthscanner,
		/obj/item/rig_module/chem_dispenser/offworlder,
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/chem_dispenser/combat
		)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT | MODULE_SPECIAL | MODULE_MEDICAL | MODULE_UTILITY

	chest_type = /obj/item/clothing/suit/space/rig/light
	helm_type =  /obj/item/clothing/head/helmet/space/rig/light
	boot_type =  /obj/item/clothing/shoes/magboots/rig/light
	glove_type = /obj/item/clothing/gloves/rig/light

/obj/item/rig/light/offworlder/frontier/equipped
	initial_modules = list(
		/obj/item/rig_module/device/healthscanner,
		/obj/item/rig_module/chem_dispenser/offworlder,
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/fabricator/energy_net,
		/obj/item/rig_module/chem_dispenser/combat,
		/obj/item/rig_module/mounted/xray
		)
/obj/item/rig/light/offworlder/frontier/ninja
	initial_modules = list(
		/obj/item/rig_module/device/healthscanner,
		/obj/item/rig_module/chem_dispenser/offworlder,
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/fabricator/energy_net,
		/obj/item/rig_module/chem_dispenser/combat,
		/obj/item/rig_module/device/door_hack,
		/obj/item/rig_module/mounted/xray
		)

/obj/item/rig/light/offworlder/advanced
	name = "advanced exo-stellar skeleton module"
	desc = "Patterned off of the standard Exo-Stellar Skeleton, the advanced version is the pinnacle of all biomedical advancement. This is filled with suites of advanced life support machinery that allow even the most decrepit offworlder the chance of a more normal life. The price of these are so exorbitant that most offworlders choose to rent it from their employer, leading to getting it repossessed if they get fired. These suits are not graded for vacuum exposure."
	icon = 'icons/obj/item/clothing/rig/offworlder_advanced.dmi'
	glove_type = /obj/item/clothing/gloves/lightrig
	boot_type = /obj/item/clothing/shoes/lightrig

/obj/item/rig/light/offworlder/advanced/colorable
	icon_state = "offworlder_rig_colorable"

/obj/item/rig/light/offworlder/advanced/heph
	icon = 'icons/obj/item/clothing/rig/advanced_ess-heph.dmi'

/obj/item/rig/light/offworlder/advanced/idris
	icon = 'icons/obj/item/clothing/rig/advanced_ess-idris.dmi'

/obj/item/rig/light/offworlder/advanced/nt
	icon = 'icons/obj/item/clothing/rig/advanced_ess-nt.dmi'

/obj/item/rig/light/offworlder/advanced/orion
	icon = 'icons/obj/item/clothing/rig/advanced_ess-orion.dmi'

/obj/item/rig/light/offworlder/advanced/pmcg
	icon = 'icons/obj/item/clothing/rig/advanced_ess-pmcg.dmi'

/obj/item/rig/light/offworlder/advanced/scc
	icon = 'icons/obj/item/clothing/rig/advanced_ess-scc.dmi'

/obj/item/rig/light/offworlder/advanced/zavod
	icon = 'icons/obj/item/clothing/rig/advanced_ess-zavod.dmi'

/obj/item/rig/light/offworlder/advanced/zeng
	icon = 'icons/obj/item/clothing/rig/advanced_ess-zeng.dmi'

/obj/item/rig/light/offworlder/scarab
	name = "scarab exo-stellar skeleton module"
	desc = "Patterned off of the advanced Exo-Stellar Skeleton, the Scarabs saw this innovation in technology but lacked the assets to tangibly create as advanced a replacement; instead, they created with, what scraps the Fleet could collect, sealed environment suits to prevent bacterial exposures in worlder populated environments. These are tailor made to the owner, with no two being the same. Despite being made of extremely low quality components, it is quite reliable. These suits are not graded for vacuum exposure."
	icon = 'icons/obj/item/clothing/rig/offworlder_scarab.dmi'
	icon_state = "scarab_rig"
	helm_type = /obj/item/clothing/head/lightrig/offworlder/scarab
	glove_type = /obj/item/clothing/gloves/lightrig
	boot_type = /obj/item/clothing/shoes/lightrig

/obj/item/clothing/head/lightrig/offworlder/scarab
	flags_inv = BLOCKHEADHAIR

/obj/item/rig/light/falcata
	name = "falcata exoskeleton control module"
	desc = "An armored security exoskeleton, known as the Falcata. It serves as a lightweight platform for bearing security hardsuit modules."
	icon = 'icons/obj/item/clothing/rig/falcata.dmi'
	icon_state = "falcata_rig"
	worn_emissives_require_power = TRUE
	icon_supported_species_tags = list("skr", "taj", "una", "vau",)
	suit_type = "falcata combat exoskeleton"
	body_parts_covered = UPPER_TORSO | LOWER_TORSO | LEGS | ARMS
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_INTERMED_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_PADDED,
	)
	species_restricted = list(BODYTYPE_HUMAN, BODYTYPE_UNATHI, BODYTYPE_SKRELL, BODYTYPE_VAURCA, BODYTYPE_IPC, BODYTYPE_TAJARA)

	seal_delay = 3 // Its only deploying the myomers and helmet.
	offline_slowdown = 1.5
	slowdown = 0.5
	offline_vision_restriction = TINT_BLIND // Visorless helmet sprite, the helmet's face is just a camera.

	allowed = list(/obj/item/gun,/obj/item/flashlight,/obj/item/tank,/obj/item/suit_cooling_unit,/obj/item/melee/baton)
	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT

	chest_type = /obj/item/clothing/suit/space/rig/light/falcata
	helm_type =  /obj/item/clothing/head/helmet/space/rig/light/falcata
	glove_type = null
	boot_type = null

/obj/item/rig/light/falcata/set_vision(var/active)
	if(helmet)
		// don't tint the vision if the suit isn't sealed, the sprite doesn't cover the face
		// this does however still tint the vision if it's sealed and the battery dies though
		helmet.tint = (active || canremove ? vision_restriction : offline_vision_restriction)

/obj/item/rig/light/falcata/set_piece_adaptation(var/obj/item/clothing/piece)
	// the suit doesn't need to differ by-species
	if(istype(piece, /obj/item/clothing/suit/space/rig/light/falcata))
		return
	return ..()

/obj/item/rig/light/falcata/update_sealed_piece_icon(var/obj/item/clothing/piece, var/seal_target)
	if(istype(piece, /obj/item/clothing/head/helmet/space/rig/light/falcata))
		if(!seal_target)
			piece.flags_inv = HIDEEARS|HIDEEYES|HIDEFACE|BLOCKHAIR // if we're sealing the helmet, hide the hair
		else
			piece.flags_inv = 0 // otherwise, show it all
	return ..()

/obj/item/clothing/suit/space/rig/light/falcata
	name = "myomer frame"
	body_parts_covered = null
	breach_threshold = 45 // We aren't a real hardsuit, rather a very thick torso plate.
	flags_inv = 0 // Don't hide jumpsuit or tail

/obj/item/clothing/head/helmet/space/rig/light/falcata
	name = "helmet"
	// The helmet's unusually thick, with the fun caveat that it fully blacks out your screen when unpowered.
	flash_protection = FLASH_PROTECTION_MAJOR
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_FULL_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_RESISTANT,
		BIO = ARMOR_BIO_SHIELDED,
	)
	flags_inv = 0 // before being sealed, ears eyes etc should not be hidden
