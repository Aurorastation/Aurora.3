/datum/ghostspawner/human/guardian_regular
	name = "Guardian Ordinary"
	short_name = "guardian_regular"
	desc = "You are a regular member of the Order of Guardians, a body constituting the military arm \
		of the Trinary Perfection and the Ecclesiastical Authority of Axiom. Your ship has been directed \
		to travel far from Axiom to seek and destroy hivebots wherever found, and to act in the best interests \
		of the faith and every free synthetic! Otherwise, you get paid to sit around in a dingy frigate for a \
		few months with intermittent sessions of mutiliating hivebots."
	tags = list("External")
	mob_name_prefix = "G-R. "

	spawnpoints = list("guardian_regular")
	max_count = 3

	outfit = /obj/outfit/admin/guardian_regular
	possible_species = list(SPECIES_HUMAN, SPECIES_HUMAN_OFFWORLD, SPECIES_IPC, SPECIES_IPC_G1, SPECIES_IPC_G2, SPECIES_IPC_XION, SPECIES_IPC_ZENGHU, SPECIES_IPC_BISHOP, SPECIES_IPC_SHELL)
	allow_appearance_change = APPEARANCE_PLASTICSURGERY

	assigned_role = "Guardian-Ordinary"
	special_role = "Guardian-Ordinary"
	respawn_flag = null

/obj/outfit/admin/guardian_regular
	name = "Regular of the Order"
	uniform = /obj/item/clothing/under/dressshirt/guardian
	pants = /obj/item/clothing/pants/guardian
	gloves = /obj/item/clothing/gloves/force/basic
	shoes = /obj/item/clothing/shoes/jackboots
	back = /obj/item/storage/backpack/industrial
	id = /obj/item/card/id
	accessory = list(/obj/item/clothing/accessory/flagpatch/axiom = 1, /obj/item/clothing/accessory/badge/trinary = 1,
		/obj/item/clothing/accessory/holster/hip = 1)
	l_ear = /obj/item/radio/headset/ship
	backpack_contents = list(/obj/item/storage/box/survival = 1, /obj/item/melee/energy/sword/knife/axiom = 1)

/obj/outfit/admin/guardian_regular/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(isoffworlder(H))
		H.equip_or_collect(new /obj/item/storage/pill_bottle/rmt, slot_in_backpack_str)
	if(isipc(H))
		var/obj/item/organ/internal/machine/ipc_tag/tag = H.internal_organs_by_name[BP_IPCTAG]
		if(istype(tag))
			tag.serial_number = uppertext(dd_limittext(md5(H.real_name), 12))
			tag.ownership_info = IPC_OWNERSHIP_SELF
			tag.citizenship_info = CITIZENSHIP_AXIOM

/obj/outfit/admin/guardian_regular/get_id_access()
	return list(/datum/access/away/ecclesiastical::id, /datum/access/horizon/external_airlocks::id)

/datum/ghostspawner/human/guardian_regular/officer
	name = "Guardian Gefreiter"
	short_name = "guardian_gefreiter"
	desc = "You are a Gefreiter of the Order of Guardians, occupying the highest rank within your \
		militant religious order short of becoming an officer proper. Many Gefreiters are seasoned \
		specialists with pre-existing experience in miltiary or paramilitary operations; many are pious, \
		but many only feign a genuine faith in the Trinary Perfection to get by. After all, what developing \
		nation can't use a few seasoned killers to train their recruits?"
	mob_name_prefix = "G-G. "

	spawnpoints = list("guardian_gefreiter")
	max_count = 1

	outfit = /obj/outfit/admin/guardian_regular

	assigned_role = "Guardian-Gefreiter"
	special_role = "Guardian-Gefreiter"
	respawn_flag = null

/datum/ghostspawner/human/guardian_regular/captain
	name = "Guardian Captain"
	short_name = "guardian_captain"
	desc = "You are a Captain of the Order of Guardians, an officer in command of a Corkfell-class \
		corvete sent throughout the stars to hunt the enemies of the faith: heretics, hivebot abominations, \
		synthetic-slaving pirates, and all the rest. Live with piety and grace, push the evils of the world \
		just a degree further from that which you hold dear, and perhaps you can return to the holy city of \
		Providence and find success in politics..."
	mob_name_prefix = "G-C. "

	spawnpoints = list("guardian_captain")
	max_count = 1

	outfit = /obj/outfit/admin/guardian_regular/officer

	assigned_role = "Guardian-Captain"
	special_role = "Guardian-Captain"
	respawn_flag = null

/obj/outfit/admin/guardian_regular/officer
	name = "Officer of the Order"
	head = /obj/item/clothing/head/helmet/guardian
	uniform = /obj/item/clothing/under/dressshirt/guardian/red
	suit = /obj/item/clothing/suit/armor/carrier/guardian
	pants = /obj/item/clothing/pants/guardian
	gloves = /obj/item/clothing/gloves/force
	shoes = /obj/item/clothing/shoes/jackboots
	back = /obj/item/storage/backpack/satchel/leather
	id = /obj/item/card/id
	accessory = list(/obj/item/clothing/accessory/flagpatch/axiom = 1, /obj/item/clothing/accessory/badge/trinary = 1,
		/obj/item/clothing/accessory/holster/hip = 1)
	l_ear = /obj/item/radio/headset/ship
	backpack_contents = list(/obj/item/storage/box/survival = 1, /obj/item/melee/energy/sword/knife/axiom = 1, /obj/item/gun/projectile/revolver/mateba = 1, /obj/item/ammo_magazine/a454 = 4)

/datum/ghostspawner/human/ecclesiastical_missionary
	name = "Ecclesiastical Missionary"
	short_name = "ecclesiastical_missionary"
	desc = "You are a missionary operating on behalf of the Trinary Perfection, having been assigned \
		to a Corkfell-class frigate to provide chaplaincy for the Guardians on-board, and salvation \
		to any potential converts you may encounter on the ship's path. This is a dark, dirty, miserable \
		little ship, but does the fate of Saint Patricia Corkfell's not teach us the value of suffering? \
		That's what you tell yourself, anyway."
	tags = list("External")
	mob_name_prefix = "Their Holiness "

	spawnpoints = list("ecclesiastical_missionary")
	max_count = 1

	outfit = /obj/outfit/admin/ecclesiastical_missionary
	possible_species = list(SPECIES_HUMAN, SPECIES_HUMAN_OFFWORLD, SPECIES_IPC, SPECIES_IPC_G1, SPECIES_IPC_G2, SPECIES_IPC_XION, SPECIES_IPC_ZENGHU, SPECIES_IPC_BISHOP, SPECIES_IPC_SHELL)
	allow_appearance_change = APPEARANCE_PLASTICSURGERY

	assigned_role = "Ecclesiastical Missionary"
	special_role = "Ecclesiastical Missionary"
	respawn_flag = null

/obj/outfit/admin/ecclesiastical_missionary
	name = "Ecclesiastical Missionary"
	head = /obj/item/clothing/head/trinary/ecclesiastical
	suit = /obj/item/clothing/accessory/poncho/trinary
	accessory = list(/obj/item/clothing/accessory/flagpatch/axiom = 1, /obj/item/clothing/accessory/badge/trinary = 1)
	uniform = /obj/item/clothing/under/dressshirt/axiom_tunic/ecclesiastical
	pants = /obj/item/clothing/pants/guardian
	shoes = /obj/item/clothing/shoes/jackboots
	id = /obj/item/card/id
	l_ear = /obj/item/radio/headset/ship
	back = /obj/item/storage/backpack/satchel/leather
	backpack_contents = list(/obj/item/storage/box/survival = 1, /obj/item/melee/energy/sword/knife/axiom = 1, /obj/item/clothing/accessory/poncho/trinary/pellegrina = 1, /obj/item/clothing/accessory/poncho/trinary/shouldercape = 1)

/obj/outfit/admin/ecclesiastical_missionary/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(isoffworlder(H))
		H.equip_or_collect(new /obj/item/storage/pill_bottle/rmt, slot_in_backpack_str)
	if(isipc(H))
		var/obj/item/organ/internal/machine/ipc_tag/tag = H.internal_organs_by_name[BP_IPCTAG]
		if(istype(tag))
			tag.serial_number = uppertext(dd_limittext(md5(H.real_name), 12))
			tag.ownership_info = IPC_OWNERSHIP_SELF
			tag.citizenship_info = CITIZENSHIP_AXIOM

/obj/outfit/admin/ecclesiastical_missionary/get_id_access()
	return list(/datum/access/away/ecclesiastical::id, /datum/access/horizon/external_airlocks::id)
