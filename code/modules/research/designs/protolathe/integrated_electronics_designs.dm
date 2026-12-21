/datum/design/item/integrated_electronics
	p_category = "Integrated Electronics Designs"

/datum/design/item/integrated_electronics/wirer
	req_tech = list(TECH_MATERIAL = 2, TECH_ENGINEERING = 2)
	materials = list(MATERIAL_STEEL = 5000, MATERIAL_GLASS = 2500)
	build_path = /obj/item/integrated_electronics/wirer

/datum/design/item/integrated_electronics/debugger
	req_tech = list(TECH_MATERIAL = 2, TECH_ENGINEERING = 2)
	materials = list(MATERIAL_STEEL = 5000, MATERIAL_GLASS = 2500)
	build_path = /obj/item/integrated_electronics/debugger

/datum/design/item/integrated_electronics/custom_circuit_assembly
	name = "Small Custom Assembly"
	desc = "A customizable assembly for simple, small devices."
	req_tech = list(TECH_MATERIAL = 3, TECH_ENGINEERING = 2, TECH_POWER = 2)
	materials = list(MATERIAL_STEEL = 10000)
	build_path = /obj/item/electronic_assembly

/datum/design/item/integrated_electronics/custom_circuit_assembly/medium
	name = "Medium Custom Assembly"
	desc = "A customizable assembly suited for more ambitious mechanisms."
	req_tech = list(TECH_MATERIAL = 4, TECH_ENGINEERING = 3, TECH_POWER = 3)
	materials = list(MATERIAL_STEEL = 20000)
	build_path = /obj/item/electronic_assembly/medium

/datum/design/item/integrated_electronics/custom_circuit_assembly/drone
	name = "Drone Custom Assembly"
	desc = "A customizable assembly optimized for autonomous devices."
	req_tech = list(TECH_MATERIAL = 4, TECH_ENGINEERING = 4, TECH_POWER = 4)
	materials = list(MATERIAL_STEEL = 30000)
	build_path = /obj/item/electronic_assembly/drone

/datum/design/item/integrated_electronics/custom_circuit_assembly/large
	name = "Large Custom Assembly"
	desc = "A customizable assembly for large machines."
	req_tech = list(TECH_MATERIAL = 5, TECH_ENGINEERING = 4, TECH_POWER = 4)
	materials = list(MATERIAL_STEEL = 40000)
	build_path = /obj/item/electronic_assembly/large

/datum/design/item/integrated_electronics/custom_circuit_assembly/implant
	name = "Implant Custom Assembly"
	desc = "An customizable assembly for very small devices, implanted into living entities."
	req_tech = list(TECH_MATERIAL = 5, TECH_ENGINEERING = 4, TECH_POWER = 3, TECH_BIO = 5)
	materials = list(MATERIAL_STEEL = 2000)
	build_path = /obj/item/implant/integrated_circuit

/datum/design/item/integrated_electronics/custom_circuit_assembly/device
	name = "Device Custom Assembly"
	desc = "An customizable assembly designed to interface with other devices."
	req_tech = list(TECH_MATERIAL = 2, TECH_ENGINEERING = 2, TECH_POWER = 2)
	materials = list(MATERIAL_STEEL = 5000)
	build_path = /obj/item/assembly/electronic_assembly

/datum/design/item/integrated_electronics/custom_circuit_printer
	name = "Portable Integrated Circuit Printer"
	desc = "A portable(ish) printer for modular machines."
	req_tech = list(TECH_MATERIAL = 3, TECH_ENGINEERING = 3, TECH_DATA = 3)
	materials = list(MATERIAL_STEEL = 10000)
	build_path = /obj/item/integrated_circuit_printer

/datum/design/item/integrated_electronics/custom_circuit_printer_upgrade
	name = "Integrated Circuit Printer Upgrade - Advanced Designs"
	desc = "Allows the integrated circuit printer to create advanced circuits."
	req_tech = list(TECH_ENGINEERING = 3, TECH_DATA = 5)
	materials = list(MATERIAL_STEEL = 2000)
	build_path = /obj/item/disk/integrated_circuit/upgrade/advanced

/datum/design/item/integrated_electronics/custom_circuit_printer_upgrade/clone
	name = "Integrated Circuit Printer Upgrade Disk - Circuit Cloner"
	desc = "An upgrade disk that allows the integrated circuit printer to duplicate assemblies."
	req_tech = list(TECH_ENGINEERING = 5, TECH_DATA = 6)
	materials = list(MATERIAL_STEEL = 3000)
	build_path = /obj/item/disk/integrated_circuit/upgrade/clone

// Tier 4 Exotic / Complexity-Efficient Assemblies & Components
/datum/design/item/integrated_electronics/exotic
	req_tech = list(TECH_MATERIAL = 5, TECH_ENGINEERING = 5, TECH_DATA = 6)

/datum/design/item/integrated_electronics/exotic/medium_assembly
	name = "Platinum-Core Medium Assembly"
	desc = "A high-density medium circuit assembly with expanded component and complexity limits."
	materials = list(MATERIAL_STEEL = 15000, MATERIAL_PLATINUM = 2000, MATERIAL_GOLD = 1000)
	build_path = /obj/item/electronic_assembly/medium/exotic

/datum/design/item/integrated_electronics/exotic/drone_assembly
	name = "Platinum-Core Drone Assembly"
	desc = "A high-density autonomous drone assembly with expanded component and complexity limits."
	materials = list(MATERIAL_STEEL = 20000, MATERIAL_PLATINUM = 3000, MATERIAL_GOLD = 1500)
	build_path = /obj/item/electronic_assembly/drone/exotic

/datum/design/item/integrated_electronics/exotic/large_assembly
	name = "Platinum-Core Large Assembly"
	desc = "A high-density large circuit assembly with significantly expanded component and complexity limits."
	materials = list(MATERIAL_STEEL = 30000, MATERIAL_PLATINUM = 4000, MATERIAL_GOLD = 2000)
	build_path = /obj/item/electronic_assembly/large/exotic

/datum/design/item/integrated_electronics/exotic/wireless
	name = "Quantum Subspace Transceiver"
	desc = "A miniaturized wireless transceiver (complexity 3)."
	materials = list(MATERIAL_PLATINUM = 1000, MATERIAL_SILVER = 1000, MATERIAL_PHORON = 500)
	build_path = /obj/item/integrated_circuit/transfer/wireless/exotic

/datum/design/item/integrated_electronics/exotic/power_transmitter
	name = "Platinum Power Transmission Circuit"
	desc = "A miniaturized wireless power transmitter (complexity 4)."
	materials = list(MATERIAL_PLATINUM = 1200, MATERIAL_GOLD = 1000, MATERIAL_PHORON = 500)
	build_path = /obj/item/integrated_circuit/power/transmitter/exotic

/datum/design/item/integrated_electronics/exotic/power_transmitter_large
	name = "High-Density Power Transmission Circuit"
	desc = "A miniaturized large wireless power transmitter (complexity 8)."
	materials = list(MATERIAL_PLATINUM = 2500, MATERIAL_GOLD = 2000, MATERIAL_PHORON = 1000)
	build_path = /obj/item/integrated_circuit/power/transmitter/large/exotic

/datum/design/item/integrated_electronics/exotic/coordinate_navigator
	name = "Quantum Coordinate Navigator"
	desc = "A miniaturized pathfinding circuit (complexity 5)."
	materials = list(MATERIAL_PLATINUM = 1500, MATERIAL_GOLD = 1000, MATERIAL_SILVER = 500)
	build_path = /obj/item/integrated_circuit/smart/coordinate_navigator/exotic

/datum/design/item/integrated_electronics/exotic/sensor
	name = "Miniaturized Proximity Sensor"
	desc = "A low-complexity proximity sensor circuit (complexity 3)."
	materials = list(MATERIAL_PLATINUM = 800, MATERIAL_SILVER = 800, MATERIAL_GLASS = 500)
	build_path = /obj/item/integrated_circuit/input/sensor/exotic

/datum/design/item/integrated_electronics/exotic/adv_med_scanner
	name = "Miniaturized Advanced Medical Scanner"
	desc = "A low-complexity advanced medical scanner circuit (complexity 3)."
	materials = list(MATERIAL_PLATINUM = 1000, MATERIAL_SILVER = 1000, MATERIAL_GLASS = 500)
	build_path = /obj/item/integrated_circuit/input/adv_med_scanner/exotic

/datum/design/item/integrated_electronics/exotic/atmo_scanner
	name = "Miniaturized Atmospheric Scanner"
	desc = "A low-complexity atmospheric scanner circuit (complexity 2)."
	materials = list(MATERIAL_PLATINUM = 800, MATERIAL_GOLD = 600, MATERIAL_GLASS = 400)
	build_path = /obj/item/integrated_circuit/input/atmo_scanner/exotic

/datum/design/item/integrated_electronics/exotic/text_to_speech
	name = "Miniaturized Text-to-Speech Circuit"
	desc = "A low-complexity vocal synthesis circuit (complexity 3)."
	materials = list(MATERIAL_PLATINUM = 800, MATERIAL_GOLD = 800)
	build_path = /obj/item/integrated_circuit/output/text_to_speech/exotic

/datum/design/item/integrated_electronics/exotic/video_camera
	name = "Miniaturized Video Camera Circuit"
	desc = "A low-complexity video camera circuit (complexity 2)."
	materials = list(MATERIAL_PLATINUM = 800, MATERIAL_DIAMOND = 400, MATERIAL_GLASS = 500)
	build_path = /obj/item/integrated_circuit/output/video_camera/exotic

/datum/design/item/integrated_electronics/exotic/grabber
	name = "Miniaturized Grabber"
	desc = "A low-complexity item grabber circuit (complexity 3)."
	materials = list(MATERIAL_PLATINUM = 1000, MATERIAL_SILVER = 800, MATERIAL_STEEL = 1000)
	build_path = /obj/item/integrated_circuit/manipulation/grabber/exotic

/datum/design/item/integrated_electronics/exotic/thrower
	name = "Miniaturized Thrower"
	desc = "A low-complexity kinetic thrower circuit (complexity 4)."
	materials = list(MATERIAL_PLATINUM = 1200, MATERIAL_GOLD = 800, MATERIAL_STEEL = 1000)
	build_path = /obj/item/integrated_circuit/manipulation/thrower/exotic

/datum/design/item/integrated_electronics/exotic/bubble_shield
	name = "Miniaturized Shield Generator"
	desc = "A low-complexity bubble shield projector circuit (complexity 5)."
	materials = list(MATERIAL_PLATINUM = 2000, MATERIAL_DIAMOND = 800, MATERIAL_PHORON = 1000)
	build_path = /obj/item/integrated_circuit/manipulation/bubble_shield/exotic
