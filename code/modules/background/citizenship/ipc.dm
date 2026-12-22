/datum/citizenship/none
	name = CITIZENSHIP_NONE
	assignment_suffix = "None"
	description = "Not being a citizen of any state is a common situation for owned IPCs and Dionae."

/datum/citizenship/golden_deep
	name = CITIZENSHIP_GOLDEN
	assignment_suffix = "G.Deep"
	description = "The Golden Deep is a collection of free synthetics united by the pursuit of power through currency and trade. \
	While freely operating in the Frontier, they only recently revealed their existence to the rest of humanity and as such, their \
	presence in Tau Ceti is limited to merchants and other clerical industries. A highly competitive people; members of the \
	Golden Deep who find themselves in human space are known as 'affiliates', and find themselves ostracized and cut off from the \
	Frontier collective. Due to their peerless skill in business and clerical duties, affiliates share warm relations with NanoTrasen and \
	find themselves the target of job opportunities in exchange for citizenship."
	consular_outfit = /obj/outfit/job/representative/consular/golden
	bodyguard_outfit = /obj/outfit/job/diplomatic_bodyguard/golden

	job_species_blacklist = list(
		"Consular Officer" = list(
			SPECIES_HUMAN,
			SPECIES_HUMAN_OFFWORLD,
			SPECIES_DIONA,
			SPECIES_DIONA_COEUS,
			SPECIES_SKRELL,
			SPECIES_SKRELL_AXIORI,
			SPECIES_TAJARA,
			SPECIES_TAJARA_MSAI,
			SPECIES_TAJARA_ZHAN,
			SPECIES_UNATHI,
			SPECIES_UNATHI_URAWANI,
			SPECIES_UNATHI_ZIRALIXI,
			SPECIES_VAURCA_WORKER,
			SPECIES_VAURCA_WARRIOR,
			SPECIES_VAURCA_ATTENDANT,
			SPECIES_VAURCA_BULWARK,
			SPECIES_VAURCA_BREEDER
		),
		"Diplomatic Aide" = list(
			SPECIES_HUMAN,
			SPECIES_HUMAN_OFFWORLD,
			SPECIES_DIONA,
			SPECIES_DIONA_COEUS,
			SPECIES_SKRELL,
			SPECIES_SKRELL_AXIORI,
			SPECIES_TAJARA,
			SPECIES_TAJARA_MSAI,
			SPECIES_TAJARA_ZHAN,
			SPECIES_UNATHI,
			SPECIES_UNATHI_URAWANI,
			SPECIES_UNATHI_ZIRALIXI,
			SPECIES_VAURCA_WORKER,
			SPECIES_VAURCA_WARRIOR,
			SPECIES_VAURCA_ATTENDANT,
			SPECIES_VAURCA_BULWARK,
			SPECIES_VAURCA_BREEDER
		),
		"Diplomatic Bodyguard" = list(
			SPECIES_HUMAN,
			SPECIES_HUMAN_OFFWORLD,
			SPECIES_DIONA,
			SPECIES_DIONA_COEUS,
			SPECIES_SKRELL,
			SPECIES_SKRELL_AXIORI,
			SPECIES_TAJARA,
			SPECIES_TAJARA_MSAI,
			SPECIES_TAJARA_ZHAN,
			SPECIES_UNATHI,
			SPECIES_UNATHI_URAWANI,
			SPECIES_UNATHI_ZIRALIXI,
			SPECIES_VAURCA_WORKER,
			SPECIES_VAURCA_WARRIOR,
			SPECIES_VAURCA_ATTENDANT,
			SPECIES_VAURCA_BULWARK,
			SPECIES_VAURCA_BREEDER
		)
	)

/obj/outfit/job/representative/consular/golden
	name = "Golden Deep Consular Officer"

	uniform = /obj/item/clothing/under/goldendeep/suit

/obj/outfit/job/diplomatic_bodyguard/golden
	name = "Golden Deep Diplomatic Bodyguard"
	uniform = /obj/item/clothing/under/goldendeep/hoplan
	head = /obj/item/clothing/head/goldendeep/hoplan
	shoes = /obj/item/clothing/shoes/jackboots
	backpack_contents = list(
		/obj/item/gun/energy/pistol/goldendeep = 1
	)

/datum/citizenship/axiom
	name = CITIZENSHIP_AXIOM
	assignment_suffix = "Axiom"
	description = "Citizenship with the Ecclesiastical Authority of Axiom means one of two things; \
	either you belong directly to Ecclesiastical territory, living under the direct temporal rule of the \
	synthetic religion of the Trinary Perfection in its capital of Providence or in the surrounding Marches, \
	or you are a citizen of the Salamasian Republic, the majority human nation which defers to the Ecclesiastical \
	Authority in planetary defense and interstellar travel. Having been made drastically less remote \
	with the recent expansion of Coalition control around their planet, both nations are now under rapid \
	development and are, appropriately, undergoing major social upheavels as a traditional culture of miners and \
	shipbreakers clashes with an increasingly cosmopolitan, interstellar lifestyle."

	job_species_blacklist = list(
		"Consular Officer" = list(
			SPECIES_DIONA,
			SPECIES_DIONA_COEUS,
			SPECIES_SKRELL,
			SPECIES_SKRELL_AXIORI,
			SPECIES_TAJARA,
			SPECIES_TAJARA_MSAI,
			SPECIES_TAJARA_ZHAN,
			SPECIES_UNATHI,
			SPECIES_UNATHI_URAWANI,
			SPECIES_UNATHI_ZIRALIXI,
			SPECIES_VAURCA_WORKER,
			SPECIES_VAURCA_WARRIOR,
			SPECIES_VAURCA_ATTENDANT,
			SPECIES_VAURCA_BULWARK,
			SPECIES_VAURCA_BREEDER
		),
		"Diplomatic Aide" = list(
			SPECIES_DIONA,
			SPECIES_DIONA_COEUS,
			SPECIES_SKRELL,
			SPECIES_SKRELL_AXIORI,
			SPECIES_TAJARA,
			SPECIES_TAJARA_MSAI,
			SPECIES_TAJARA_ZHAN,
			SPECIES_UNATHI,
			SPECIES_UNATHI_URAWANI,
			SPECIES_UNATHI_ZIRALIXI,
			SPECIES_VAURCA_WORKER,
			SPECIES_VAURCA_WARRIOR,
			SPECIES_VAURCA_ATTENDANT,
			SPECIES_VAURCA_BULWARK,
			SPECIES_VAURCA_BREEDER
		),
		"Diplomatic Aide" = list(
			SPECIES_DIONA,
			SPECIES_DIONA_COEUS,
			SPECIES_SKRELL,
			SPECIES_SKRELL_AXIORI,
			SPECIES_TAJARA,
			SPECIES_TAJARA_MSAI,
			SPECIES_TAJARA_ZHAN,
			SPECIES_UNATHI,
			SPECIES_UNATHI_URAWANI,
			SPECIES_UNATHI_ZIRALIXI,
			SPECIES_VAURCA_WORKER,
			SPECIES_VAURCA_WARRIOR,
			SPECIES_VAURCA_ATTENDANT,
			SPECIES_VAURCA_BULWARK,
			SPECIES_VAURCA_BREEDER
		)
	)

	consular_outfit = /obj/outfit/job/representative/consular/axiom
	bodyguard_outfit = /obj/outfit/job/diplomatic_bodyguard/axiom
	assistant_outfit = /obj/outfit/job/diplomatic_aide/axiom

/obj/outfit/job/representative/consular/axiom
	name = "Ecclesiastical Representative"

	glasses = null
	pants = null

	head = /obj/item/clothing/head/trinary/ecclesiastical
	suit = /obj/item/clothing/accessory/poncho/trinary
	accessory = list(/obj/item/clothing/accessory/flagpatch/axiom = 1, /obj/item/clothing/accessory/badge/trinary = 1)
	uniform = /obj/item/clothing/under/dressshirt/axiom_tunic/ecclesiastical
	shoes = /obj/item/clothing/shoes/jackboots
	id = /obj/item/card/id
	backpack_contents = list(
		/obj/item/clothing/mask/trinary_mask = 1,
		/obj/item/storage/stickersheet/prayer_seals = 1,
		/obj/item/versebook/trinary = 1,
		/obj/item/nullrod/clockworkstave = 1
	)


/obj/outfit/job/diplomatic_bodyguard/axiom
	name = "Ecclesiastical Diplomatic Bodyguard"

	glasses = null
	pants = null

	pants = /obj/item/clothing/pants/guardian
	uniform = /obj/item/clothing/under/dressshirt/guardian/red
	accessory = list(/obj/item/clothing/accessory/flagpatch/axiom = 1, /obj/item/clothing/accessory/badge/trinary = 1)
	shoes = /obj/item/clothing/shoes/jackboots
	backpack_contents = list(
		/obj/item/melee/energy/sword/knife/axiom = 1,
		/obj/item/clothing/mask/trinary_mask = 1,
		/obj/item/versebook/trinary = 1
	)

/obj/outfit/job/diplomatic_aide/axiom
	name = "Ecclesiastical Aide"

	glasses = null
	pants = null

	head = /obj/item/clothing/head/trinary/ecclesiastical
	suit = /obj/item/clothing/accessory/poncho/trinary
	accessory = list(/obj/item/clothing/accessory/flagpatch/axiom = 1, /obj/item/clothing/accessory/badge/trinary = 1)
	uniform = /obj/item/clothing/under/dressshirt/axiom_tunic/ecclesiastical
	shoes = /obj/item/clothing/shoes/jackboots
	id = /obj/item/card/id
	backpack_contents = list(
		/obj/item/clothing/mask/trinary_mask = 1,
		/obj/item/storage/stickersheet/prayer_seals = 1,
		/obj/item/versebook/trinary = 1
	)
