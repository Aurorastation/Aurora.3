/obj/item/rig/unathi
	name = "NT breacher chassis control module"
	desc = "A cheap NT knock-off of an Unathi battle-hardsuit. Looks like a fish, moves like a fish, steers like a cow."
	suit_type = "NT breacher"
	icon = 'icons/obj/item/clothing/rig/unathi_breacher_cheap.dmi'
	icon_state = "breacher_rig_cheap"
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_FULL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_RESISTANT,
		BOMB = ARMOR_BOMB_RESISTANT,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_MINOR
	)
	siemens_coefficient = 0.1
	emp_protection = -20
	slowdown = 3
	offline_slowdown = 5
	vision_restriction = TINT_HEAVY
	offline_vision_restriction = TINT_BLIND
	boot_type =  /obj/item/clothing/shoes/magboots/rig/chonk

	species_restricted = list(BODYTYPE_UNATHI)

	allowed = list(/obj/item/gun,/obj/item/flashlight,/obj/item/tank,/obj/item/suit_cooling_unit,/obj/item/melee/baton,/obj/item/melee/energy)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT

/obj/item/rig/unathi/fancy
	name = "breacher chassis control module"
	desc = "An authentic Unathi breacher chassis. Huge, bulky and absurdly heavy. It must be like wearing a tank."
	suit_type = "breacher chassis"
	icon = 'icons/obj/item/clothing/rig/unathi_breacher.dmi'
	icon_state = "breacher_rig"
	armor = list(
		MELEE = ARMOR_MELEE_PLASTITANIUM,
		BULLET = ARMOR_BALLISTIC_FULL_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_STRONG,
		BOMB = ARMOR_BOMB_RESISTANT,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_MINOR
	)
	siemens_coefficient = 0.1
	vision_restriction = TINT_NONE
	slowdown = 2
	glove_type = /obj/item/clothing/gloves/powerfist

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT | MODULE_SPECIAL

/obj/item/rig/unathi/fancy/equipped
	req_access = list(/datum/access/centcomm/kataphract::id)
	initial_modules = list(
		/obj/item/rig_module/vision/nvg,
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/maneuvering_jets,
		/obj/item/rig_module/device/drill,
		/obj/item/rig_module/chem_dispenser/combat,
		/obj/item/rig_module/recharger
	)

/obj/item/rig/unathi/fancy/ninja
	req_access = list(/datum/access/antag/syndicate::id)
	initial_modules = list(
		/obj/item/rig_module/vision/thermal,
		/obj/item/rig_module/chem_dispenser/combat,
		/obj/item/rig_module/device/drill,
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/maneuvering_jets,
		/obj/item/rig_module/device/door_hack,
		/obj/item/rig_module/mounted/energy_blade
		)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT | MODULE_MEDICAL | MODULE_UTILITY

/obj/item/rig/unathi/redsnout
	name = "TCAF berserker hardsuit control module"
	desc = "A variation on the Unathi breacher chassis design in the Tau Ceti Armed Forces colours. It is often fielded by unathi shock troops of the Tau Ceti Armed Forces, including the notorious Redsnouts."
	desc_extended = "The Type-100B ‘Berserker’ Heavy Combat Hardsuit is a Breacher-like combat hardsuit produced in 2465. \
	It is most commonly seen used by the Redsnouts and other unathi shocktroops, typically mounted with electromagnetic \
	weaponry and melee energy weapons, turning its users into walking tanks. Designed by Zavodskoi Interstellar, with modules \
	generally supplied by NanoTrasen Corporation, Zavodskoi Interstellar, and Zeng-Hu Pharmaceuticals."
	suit_type = "redsnout hardsuit"
	icon = 'icons/obj/item/clothing/rig/redsnout.dmi'
	icon_state = "redsnout_rig"
	armor = list(
		MELEE = ARMOR_MELEE_PLASTITANIUM,
		BULLET = ARMOR_BALLISTIC_FULL_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_STRONG,
		BOMB = ARMOR_BOMB_RESISTANT,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_MINOR
	)
	vision_restriction = TINT_NONE
	offline_vision_restriction = TINT_BLIND
	slowdown = 2
	offline_slowdown = 2.5
	siemens_coefficient = 0.1
	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT | MODULE_SPECIAL
	glove_type = /obj/item/clothing/gloves/powerfist
	helm_type = /obj/item/clothing/head/helmet/space/rig/tcaf

/obj/item/rig/unathi/redsnout/equipped
	req_access = list(/datum/access/centcomm/tcaf::id)
	initial_modules = list(
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/mounted/smg,
		/obj/item/rig_module/maneuvering_jets,
		/obj/item/rig_module/grenade_launcher/frag,
		/obj/item/rig_module/grenade_launcher,
		/obj/item/rig_module/vision/nvg,
		/obj/item/rig_module/recharger
		)

/obj/item/rig/vaurca
	name = "combat exoskeleton control module"
	desc = "An ancient piece of equipment from a bygone age, This highly advanced Vaurcan technology rarely sees use outside of a battlefield."
	suit_type = "combat exoskeleton"
	icon = 'icons/obj/item/clothing/rig/vaurca.dmi'
	icon_state = "vaurca_rig"
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_INTERMED_CALIBER,
		LASER = ARMOR_LASER_MEDIUM_HEAT,
		ENERGY = ARMOR_ENERGY_SHIELDED,
		BOMB = ARMOR_BOMB_SHIELDED,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_RESISTANT
	)
	siemens_coefficient = 0.1
	vision_restriction = 0
	slowdown = 1
	offline_slowdown = 1.5

	species_restricted = list(BODYTYPE_VAURCA)

	helm_type = /obj/item/clothing/head/helmet/space/rig/vaurca
	air_type =   /obj/item/tank/phoron

	allowed = list(/obj/item/gun,/obj/item/flashlight,/obj/item/tank,/obj/item/suit_cooling_unit,/obj/item/melee/baton,/obj/item/melee/energy)

	initial_modules = list(
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/vision/thermal,
		/obj/item/rig_module/device/flash,
		/obj/item/rig_module/chem_dispenser/vaurca,
		/obj/item/rig_module/boring,
		/obj/item/rig_module/lattice,
		/obj/item/rig_module/maneuvering_jets,
		/obj/item/rig_module/recharger

		)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT | MODULE_VAURCA

/obj/item/rig/vaurca/minimal
	initial_modules = list(/obj/item/rig_module/chem_dispenser/vaurca)

/obj/item/rig/vaurca/ninja
		initial_modules = list(
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/vision/thermal,
		/obj/item/rig_module/device/flash,
		/obj/item/rig_module/chem_dispenser/vaurca,
		/obj/item/rig_module/boring,
		/obj/item/rig_module/maneuvering_jets,
		/obj/item/rig_module/device/door_hack
		)

/obj/item/clothing/head/helmet/space/rig/vaurca
	light_overlay = "helmet_light_dual_green"
	light_color = "#3e7c3e"


/obj/item/rig/tesla
	name = "tesla suit control module"
	desc = "A tajaran hardsuit designated to be used by the special forces of the Tesla Brigade."
	desc_extended = "Formed in 2461, the Tesla Brigade is an experimental force composed of augmented veterans. Created after the intense casualties of the Das'nrra campaign and the \
	severe loss of Republican Guard units. Additional funding and focus was placed on a previously shelved proposal for heavily armed shock and high technology assault troopers. A \
	special unit designated to withstand the numerical disadvantages and prolonged engagements special forces of the Republic often faces."
	suit_type = "tesla suit"
	icon = 'icons/obj/item/clothing/rig/tesla.dmi'
	icon_state = "tesla_rig"
	armor = list(
		MELEE = ARMOR_MELEE_PLASTITANIUM,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_RESISTANT,
		BIO = ARMOR_BIO_SHIELDED,
		RAD = ARMOR_RAD_RESISTANT
	)
	siemens_coefficient = 0
	vision_restriction = 0
	slowdown = 1
	offline_slowdown = 1.5

	species_restricted = list(BODYTYPE_TAJARA)

	allowed = list(/obj/item/gun,/obj/item/flashlight,/obj/item/tank,/obj/item/suit_cooling_unit,/obj/item/melee/baton,/obj/item/melee/energy)

	initial_modules = list(
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/vision/thermal,
		/obj/item/rig_module/tesla_coil,
		/obj/item/rig_module/mounted/tesla)

	allowed_module_types = MODULE_GENERAL | MODULE_LIGHT_COMBAT | MODULE_HEAVY_COMBAT | MODULE_UTILITY

/obj/item/rig/tesla/process()
	..()
	if(wearer)
		var/obj/item/organ/internal/augment/tesla/T = wearer.internal_organs_by_name[BP_AUG_TESLA]
		if(istype(T, /obj/item/organ/internal/augment/tesla/advanced) && !T.is_broken())
			if(cell)
				cell.give(T.max_charges)

/obj/item/rig/tesla/toggle_seals(mob/initiator, instant, show_progress = FALSE, immediate_deploy = FALSE, interruptible = FALSE)
	var/obj/item/organ/internal/augment/tesla/T = wearer.internal_organs_by_name[BP_AUG_TESLA]
	if(istype(T, /obj/item/organ/internal/augment/tesla/advanced) && !T.is_broken())
		. = ..()
	else
		to_chat(initiator, SPAN_DANGER("Cannot toggle suit: A functional, military grade tesla spine is required to use the suit."))
		return FALSE

/obj/item/rig/tesla/ninja

	initial_modules = list(
		/obj/item/rig_module/actuators/combat,
		/obj/item/rig_module/vision/thermal,
		/obj/item/rig_module/tesla_coil,
		/obj/item/rig_module/mounted/tesla,
		/obj/item/rig_module/device/door_hack)
