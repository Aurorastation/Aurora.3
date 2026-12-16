//orion express ship

/datum/ghostspawner/human/orion_express_courier
	starting_education = /singleton/education/offship/generalist
	short_name = "orion_express_courier"
	name = "Orion Express Station Crew"
	desc = "Crew the Orion Express mobile refueling station."
	tags = list("External")

	spawnpoints = list("orion_express_courier")
	max_count = 3

	outfit = /obj/outfit/admin/orion_express_courier
	possible_species = list(SPECIES_HUMAN, SPECIES_HUMAN_OFFWORLD, SPECIES_SKRELL, SPECIES_SKRELL_AXIORI, SPECIES_TAJARA, SPECIES_TAJARA_MSAI, SPECIES_TAJARA_ZHAN, SPECIES_UNATHI, SPECIES_UNATHI_URAWANI, SPECIES_UNATHI_ZIRALIXI, SPECIES_VAURCA_WARRIOR, SPECIES_VAURCA_ATTENDANT, SPECIES_VAURCA_WORKER, SPECIES_DIONA, SPECIES_DIONA_COEUS, SPECIES_IPC, SPECIES_IPC_G1, SPECIES_IPC_G2, SPECIES_IPC_XION, SPECIES_IPC_ZENGHU, SPECIES_IPC_BISHOP, SPECIES_IPC_SHELL)
	allow_appearance_change = APPEARANCE_PLASTICSURGERY

	assigned_role = "Orion Express Courier"
	special_role = "Orion Express Courier"
	respawn_flag = null


/obj/outfit/admin/orion_express_courier
	name = "Orion Express Courier"

	uniform = /obj/item/clothing/under/rank/hangar_technician/orion/ship
	shoes = /obj/item/clothing/shoes/sneakers/brown
	back = /obj/item/storage/backpack/satchel/leather

	id = /obj/item/card/id/orion_ship

	l_ear = /obj/item/radio/headset/ship

	backpack_contents = list(/obj/item/storage/box/survival = 1, /obj/item/storage/wallet/random = 1)
	species_shoes = list(
		SPECIES_UNATHI = /obj/item/clothing/shoes/workboots/toeless,
		SPECIES_UNATHI_URAWANI = /obj/item/clothing/shoes/workboots/toeless,
		SPECIES_UNATHI_ZIRALIXI = /obj/item/clothing/shoes/workboots/toeless,
		SPECIES_TAJARA = /obj/item/clothing/shoes/workboots/toeless,
		SPECIES_TAJARA_MSAI = /obj/item/clothing/shoes/workboots/toeless,
		SPECIES_TAJARA_ZHAN = /obj/item/clothing/shoes/workboots/toeless,
		SPECIES_VAURCA_WORKER = /obj/item/clothing/shoes/workboots/toeless,
		SPECIES_VAURCA_WARRIOR =/obj/item/clothing/shoes/workboots/toeless,
		SPECIES_VAURCA_ATTENDANT =/obj/item/clothing/shoes/workboots/toeless
	)

/obj/outfit/admin/orion_express_courier/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(isvaurca(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/mask/gas/vaurca/filter(H), slot_wear_mask_str)
		var/obj/item/organ/internal/vaurca/preserve/preserve = H.internal_organs_by_name[BP_PHORON_RESERVE]
		H.internal = preserve
		H.internals.icon_state = "internal1"
		H.equip_or_collect(new /obj/item/reagent_containers/food/snacks/koisbar, slot_in_backpack_str)
		H.update_body()
	if(isoffworlder(H))
		H.equip_or_collect(new /obj/item/storage/pill_bottle/rmt, slot_in_backpack_str)
	if(isipc(H))
		var/obj/item/organ/internal/machine/ipc_tag/tag = H.internal_organs_by_name[BP_IPCTAG]
		if(istype(tag))
			tag.modify_tag_data()

/obj/outfit/admin/orion_express_courier/get_id_access()
	return list(/datum/access/away/exress_ship::id, /datum/access/horizon/external_airlocks::id)

/datum/ghostspawner/human/orion_express_courier/captain
	starting_education = /singleton/education/offship/captain
	short_name = "orion_express_captain"
	name = "Orion Express Captain"
	desc = "Pilot and command the Orion Express mobile refueling station."
	tags = list("External")

	spawnpoints = list("orion_express_captain")
	max_count = 1

	outfit = /obj/outfit/admin/orion_express_courier/captain

	assigned_role = "Orion Express Captain"
	special_role = "Orion Express Captain"

	idris_account_min = 1200
	idris_account_max = 2500

/obj/outfit/admin/orion_express_courier/captain
	name = "Orion Express Captain"

	uniform = /obj/item/clothing/under/rank/operations_manager/orion_ship
	glasses = /obj/item/clothing/glasses/sunglasses

//items

/obj/item/clothing/under/rank/hangar_technician/orion/ship
	name = "orion express courier uniform"

/obj/item/clothing/under/rank/operations_manager/orion_ship
	name = "orion express captain uniform"

/obj/item/card/id/orion_ship
	name = "orion express ship id"
	access = list(/datum/access/away/exress_ship::id, /datum/access/horizon/external_airlocks::id)
