//
// Secure Engineering Lockers and Closets
//

// Chief Engineer
/obj/structure/closet/secure_closet/engineering_chief
	name = "chief engineer's locker"
	icon_state = "ce"
	anchored = TRUE
	canbemoved = TRUE
	req_access = list(/datum/access/horizon/ce::id)

/obj/structure/closet/secure_closet/engineering_chief/fill()
	new /obj/item/storage/backpack/satchel/locker_clothing/ce(src)
	new /obj/item/storage/backpack/duffel/eng(src)
	new /obj/item/blueprints(src)
	new /obj/item/clothing/head/welding(src)
	new /obj/item/megaphone/engi(src)
	new /obj/item/storage/toolbox/mechanical(src)
	new /obj/item/multitool(src)
	new /obj/item/flash(src)
	new /obj/item/taperoll/engineering(src)
	new /obj/item/rfd/piping(src)
	new /obj/item/gun/projectile/sec/unloaded(src)
	new /obj/item/ammo_magazine/c45m/rubber(src)
	new /obj/item/ammo_magazine/c45m/rubber(src)
	new /obj/item/clothing/accessory/holster/waist(src)
	new /obj/item/gps/engineering(src)
	new /obj/item/pipewrench(src)
	new /obj/item/grenade/chem_grenade/large/phoroncleaner(src)
	new /obj/item/crowbar/rescue_axe/red(src)
	new /obj/item/radio/eng(src)
	new /obj/item/grenade/chem_grenade/antifuel(src)
	new /obj/item/storage/lockbox/shuttle_blueprints(src)
	new /obj/item/blueprints/outpost(src)
	new /obj/item/base_planning_blueprints(src)
	new /obj/item/geiger/dosimeter(src)

// Chief Engineer - Clothing Satchel
// This satchel is used nowhere except in conjunction with the locker above,
// thus the code is placed here rather than in the backpack code file.
/obj/item/storage/backpack/satchel/locker_clothing/ce
	name = "chief engineer's clothing satchel"
	desc = "A satchel filled with a chief engineer's spare clothing."
	starts_with = list(
		/obj/item/clothing/accessory/storage/brown_vest = 1,
		/obj/item/clothing/under/rank/chief_engineer = 1,
		/obj/item/clothing/head/hardhat/white = 1,
		/obj/item/clothing/gloves/yellow = 1,
		/obj/item/clothing/gloves/yellow/specialu = 1,
		/obj/item/clothing/gloves/yellow/specialt = 1,
		/obj/item/clothing/shoes/workboots/brown = 1,
		/obj/item/radio/headset/heads/ce = 1,
		/obj/item/radio/headset/heads/ce/alt = 1,
		/obj/item/clothing/suit/storage/hazardvest/ce = 1,
		/obj/item/clothing/mask/gas/alt = 1,
		/obj/item/clothing/mask/gas/half = 1,
		/obj/item/clothing/accessory/storage/overalls/chief = 1,
		/obj/item/storage/box/fancy/keypouch/eng = 1
	)

// Engineer
/obj/structure/closet/secure_closet/engineering_personal
	name = "engineer's locker"
	req_access = list(/datum/access/horizon/engine_equip::id)
	icon_state = "eng_secure"

/obj/structure/closet/secure_closet/engineering_personal/fill()
	new /obj/item/storage/backpack/industrial(src)
	new /obj/item/storage/backpack/duffel/eng(src)
	new /obj/item/clothing/accessory/storage/brown_vest(src)
	new /obj/item/clothing/accessory/storage/pouches/brown(src)
	new /obj/item/storage/toolbox/mechanical(src)
	new /obj/item/radio/headset/headset_eng(src)
	new /obj/item/radio/headset/headset_eng/alt(src)
	new /obj/item/clothing/mask/gas/alt(src)
	new /obj/item/clothing/mask/gas/half(src)
	new /obj/item/taperoll/engineering(src)
	new /obj/item/radio/eng(src)
	new /obj/item/storage/belt/utility(src)
	new /obj/item/storage/belt/utility/alt(src)
	new /obj/item/gps/engineering(src)
	new /obj/item/pipewrench(src)
	new /obj/item/flashlight/heavy(src)
	new /obj/item/grenade/chem_grenade/antifuel(src)
	new /obj/item/clothing/gloves/yellow(src)
	new /obj/item/clothing/gloves/yellow/specialu(src)
	new /obj/item/clothing/gloves/yellow/specialt(src)

	// Painters
	new /obj/item/paint_sprayer(src)

// Atmospherics Technician
/obj/structure/closet/secure_closet/atmos_personal
	name = "atmospheric technician's locker"
	req_access = list(/datum/access/horizon/atmospherics::id)
	icon_state = "atmos"

/obj/structure/closet/secure_closet/atmos_personal/fill()
	new /obj/item/storage/backpack/industrial(src)
	new /obj/item/storage/backpack/duffel/eng(src)
	new /obj/item/clothing/accessory/storage/brown_vest(src)
	new /obj/item/clothing/accessory/storage/pouches/brown(src)
	new /obj/item/clothing/suit/fire/atmos(src)
	new /obj/item/extinguisher(src)
	new /obj/item/radio/headset/headset_eng(src)
	new /obj/item/radio/headset/headset_eng/alt(src)
	new /obj/item/clothing/mask/gas/alt(src)
	new /obj/item/clothing/mask/gas/half(src)
	new /obj/item/taperoll/engineering(src)
	new /obj/item/reagent_containers/extinguisher_refill(src)
	new /obj/item/rfd/piping(src)
	new /obj/item/radio/eng(src)
	new /obj/item/storage/belt/utility(src)
	new /obj/item/storage/belt/utility/alt(src)
	new /obj/item/gps/engineering(src)
	new /obj/item/pipewrench(src)
	new /obj/item/crowbar/rescue_axe(src)
	new /obj/item/flashlight/heavy(src)
	new /obj/item/grenade/chem_grenade/antifuel(src)
	new /obj/item/debugger(src)

	// Painters
	new /obj/item/paint_sprayer(src)

// Electrical Supplies
/obj/structure/closet/secure_closet/engineering_electrical
	name = "electrical supplies"
	req_access = list(/datum/access/horizon/engine_equip::id)
	icon_state = "eng"
	icon_door = "eng_elec"

/obj/structure/closet/secure_closet/engineering_electrical/fill()
	// 4 Insulated Gloves (2 Xeno)
	new /obj/item/clothing/gloves/yellow(src)
	new /obj/item/clothing/gloves/yellow(src)
	new /obj/item/clothing/gloves/yellow/specialu(src)
	new /obj/item/clothing/gloves/yellow/specialt(src)
	// 3 Electrical Toolboxes
	new /obj/item/storage/toolbox/electrical(src)
	new /obj/item/storage/toolbox/electrical(src)
	new /obj/item/storage/toolbox/electrical(src)
	new /obj/item/jumper_cables(src)
	new /obj/item/storage/backpack/cell(src)
	// 3 Power Control Boards
	new /obj/item/module/power_control(src)
	new /obj/item/module/power_control(src)
	new /obj/item/module/power_control(src)
	// 3 Multitools
	new /obj/item/multitool(src)
	new /obj/item/multitool(src)
	new /obj/item/multitool(src)
	// 2 Debuggers
	new /obj/item/debugger(src)
	new /obj/item/debugger(src)

// Welding Supplies
/obj/structure/closet/secure_closet/engineering_welding
	name = "welding supplies"
	req_access = list(/datum/access/horizon/construction::id)
	icon_state = "eng"
	icon_door = "eng_weld"

/obj/structure/closet/secure_closet/engineering_welding/fill()
	// 3 Welding Masks
	new /obj/item/clothing/head/welding(src)
	new /obj/item/clothing/head/welding(src)
	new /obj/item/clothing/head/welding(src)
	// 3 Large Capacity Welding Tools
	new /obj/item/weldingtool/largetank(src)
	new /obj/item/weldingtool/largetank(src)
	new /obj/item/weldingtool/largetank(src)
	// 3 Backpack Welding Fuel Tanks
	new /obj/item/reagent_containers/weldpack(src)
	new /obj/item/reagent_containers/weldpack(src)
	new /obj/item/reagent_containers/weldpack(src)
	// 2 Welding Goggles
	new /obj/item/clothing/glasses/welding(src)
	new /obj/item/clothing/glasses/welding(src)
