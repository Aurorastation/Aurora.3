/// These already-packed items share the flatpak catalogue, but print directly as their own kits.
/datum/design/item/mechfab/mining_deployable
	category = "Machine Flatpaks"
	req_tech = list(TECH_DATA = 1, TECH_ENGINEERING = 1, TECH_MATERIAL = 1)
	time = 30 SECONDS

/datum/design/item/mechfab/mining_deployable/asteroid_tether_beacon
	name = "Packed Gravitational Tether Beacon"
	materials = list(MATERIAL_STEEL = 25 * SHEET_MATERIAL_AMOUNT, MATERIAL_GLASS = 5 * SHEET_MATERIAL_AMOUNT, MATERIAL_GOLD = 5 * SHEET_MATERIAL_AMOUNT, MATERIAL_SILVER = 5 * SHEET_MATERIAL_AMOUNT)
	time = 60 SECONDS
	build_path = /obj/item/asteroid_tether_beacon_kit

/datum/design/item/mechfab/mining_deployable/supply_platform
	name = "Folded Planetside Pod Platform"
	materials = list(MATERIAL_STEEL = 25 * SHEET_MATERIAL_AMOUNT, MATERIAL_GLASS = 2 * SHEET_MATERIAL_AMOUNT, MATERIAL_GOLD = SHEET_MATERIAL_AMOUNT)
	build_path = /obj/item/supply_platform_kit
