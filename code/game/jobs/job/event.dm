//Generic department roles for events where organization may be required.
/datum/job/eventsec
	title = "Security Personnel"
	flag = JOB_FLAG_EVENTSEC
	departments = SIMPLEDEPT(DEPARTMENT_SECURITY)
	department_flag = JOB_FLAG_EVENTDEPT
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "the head of security"
	selection_color = "#991818"
	economic_modifier = 4

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/security::id, /datum/access/horizon/eva::id, /datum/access/horizon/sec_doors::id, /datum/access/horizon/holding::id, /datum/access/horizon/external_airlocks::id, /datum/access/horizon/weapons::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id, /datum/access/horizon/morgue::id)
	minimal_player_age = 7
	outfit = /obj/outfit/job/officer/event

	blacklisted_species = list(SPECIES_IPC_ZENGHU, SPECIES_IPC_G1, SPECIES_IPC_G2, SPECIES_IPC_XION, SPECIES_IPC_XION_REMOTE, SPECIES_VAURCA_BULWARK, SPECIES_DIONA_COEUS, SPECIES_VAURCA_BREEDER)

/obj/outfit/job/officer/event
	name = "Security Personnel"
	suit = /obj/item/clothing/suit/armor/carrier/officer
	head = /obj/item/clothing/head/helmet/security
	glasses = /obj/item/clothing/glasses/hud/security
	species_head = list(
		SPECIES_SKRELL = /obj/item/clothing/head/helmet/security/skrell,
		SPECIES_SKRELL_AXIORI = /obj/item/clothing/head/helmet/security/skrell
	)
	accessory = /obj/item/clothing/accessory/holster/hip
	accessory_contents = list(
		/obj/item/gun/projectile/sec = 1
	)
	belt = /obj/item/storage/belt/security/full/pistol45


/datum/job/eventmed
	title = "Medical Personnel"
	flag = JOB_FLAG_EVENTMED
	departments = SIMPLEDEPT(DEPARTMENT_MEDICAL)
	department_flag = JOB_FLAG_EVENTDEPT
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "the chief medical officer"
	selection_color = "#15903a"
	economic_modifier = 4

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 55,
		SPECIES_SKRELL_AXIORI = 55
	)

	job_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/medical_equip::id, /datum/access/horizon/morgue::id, /datum/access/horizon/surgery::id, /datum/access/horizon/eva::id, /datum/access/horizon/maint_tunnels::id, /datum/access/horizon/engine::id, /datum/access/horizon/research::id, /datum/access/horizon/sec_doors::id, /datum/access/horizon/external_airlocks::id, /datum/access/horizon/paramedic::id)
	skeleton_access = list(
		/datum/access/horizon/pharmacy::id,
		/datum/access/horizon/virology::id,
		/datum/access/horizon/psychiatrist::id,
	)
	outfit = /obj/outfit/job/med_tech/event

	blacklisted_species = list(SPECIES_DIONA, SPECIES_DIONA_COEUS, SPECIES_IPC_G2, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

/obj/outfit/job/med_tech/event
	name = "Medical Personnel"
	belt = /obj/item/storage/belt/medical/paramedic
	belt_contents = list(
		/obj/item/reagent_containers/hypospray = 1,
		/obj/item/healthanalyzer = 1
	)
	glasses = /obj/item/clothing/glasses/hud/health
	gloves = /obj/item/clothing/gloves/latex/nitrile
	r_ear = /obj/item/flashlight/pen
	species_gloves = list(
		SPECIES_UNATHI = /obj/item/clothing/gloves/latex/nitrile/unathi,
		SPECIES_UNATHI_URAWANI = /obj/item/clothing/gloves/latex/nitrile/unathi,
		SPECIES_UNATHI_ZIRALIXI = /obj/item/clothing/gloves/latex/nitrile/unathi,
		SPECIES_TAJARA = /obj/item/clothing/gloves/latex/nitrile/tajara,
		SPECIES_TAJARA_MSAI = /obj/item/clothing/gloves/latex/nitrile/tajara,
		SPECIES_TAJARA_ZHAN = /obj/item/clothing/gloves/latex/nitrile/tajara,
		SPECIES_VAURCA_WARRIOR = /obj/item/clothing/gloves/latex/nitrile/vaurca,
		SPECIES_VAURCA_ATTENDANT = /obj/item/clothing/gloves/latex/nitrile/vaurca,
		SPECIES_VAURCA_WORKER = /obj/item/clothing/gloves/latex/nitrile/vaurca
	)

/datum/job/eventeng
	title = "Engineering Personnel"
	flag = JOB_FLAG_EVENTENG
	departments = SIMPLEDEPT(DEPARTMENT_ENGINEERING)
	department_flag = JOB_FLAG_EVENTDEPT
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "the chief engineer"
	selection_color = "#c67519"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 25,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(/datum/access/horizon/eva::id, /datum/access/horizon/engine::id, /datum/access/horizon/engine_equip::id, /datum/access/horizon/tech_storage::id, /datum/access/horizon/maint_tunnels::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/external_airlocks::id, /datum/access/horizon/construction::id, /datum/access/horizon/leviathan::id)
	skeleton_access = list(/datum/access/horizon/atmospherics::id)
	outfit = /obj/outfit/job/engineer/event

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

/obj/outfit/job/engineer/event
	name = "Engineering Personnel"
	glasses = /obj/item/clothing/glasses/welding
	gloves = /obj/item/clothing/gloves/yellow
	species_gloves = list(
		SPECIES_UNATHI = /obj/item/clothing/gloves/yellow/specialu,
		SPECIES_UNATHI_URAWANI = /obj/item/clothing/gloves/yellow/specialu,
		SPECIES_UNATHI_ZIRALIXI = /obj/item/clothing/gloves/yellow/specialu,
		SPECIES_TAJARA = /obj/item/clothing/gloves/yellow/specialt,
		SPECIES_TAJARA_MSAI = /obj/item/clothing/gloves/yellow/specialt,
		SPECIES_TAJARA_ZHAN = /obj/item/clothing/gloves/yellow/specialt,
		SPECIES_VAURCA_WARRIOR = null,
		SPECIES_VAURCA_ATTENDANT = null,
		SPECIES_VAURCA_WORKER = null,
		SPECIES_VAURCA_BULWARK = null
	)
	belt_contents = list(
		/obj/item/screwdriver = 1,
		/obj/item/wrench = 1,
		/obj/item/weldingtool/largetank = 1,
		/obj/item/crowbar = 1,
		/obj/item/wirecutters = 1,
		/obj/item/stack/cable_coil/random = 1,
		/obj/item/multitool = 1,
		/obj/item/hammer = 1
	)

/datum/job/eventsci
	title = "Science Personnel"
	flag = JOB_FLAG_EVENTSCI
	departments = SIMPLEDEPT(DEPARTMENT_SCIENCE)
	department_flag = JOB_FLAG_EVENTDEPT
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "the research director"
	selection_color = "#a44799"
	economic_modifier = 7

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(/datum/access/horizon/tox::id, /datum/access/horizon/tox_storage::id, /datum/access/horizon/research::id, /datum/access/horizon/intrepid::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)

	minimal_player_age = 14
	outfit = /obj/outfit/job/scientist/event
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

/obj/outfit/job/scientist/event
	name = "Research Personnel"
	backpack_contents = list(
		/obj/item/storage/box/survival = 1,
		/obj/item/camera = 1,
		/obj/item/camera_film = 2,
		/obj/item/taperecorder = 1
	)
	belt = /obj/item/storage/belt/archaeology/full

/datum/job/eventops
	title = "Operations Personnel"
	flag = JOB_FLAG_EVENTOPS
	departments = SIMPLEDEPT(DEPARTMENT_CARGO)
	department_flag = JOB_FLAG_EVENTDEPT
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "the operations manager"
	selection_color = "#7B431C"

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/cargo::id, /datum/access/horizon/cargo_bot::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/mailsorting::id)
	skeleton_access = list(
		/datum/access/horizon/maint_tunnels::id,
		/datum/access/horizon/mining::id,
		/datum/access/horizon/mining_station::id,
		/datum/access/horizon/robotics::id,
	)
	outfit = /obj/outfit/job/hangar_tech/event

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

/obj/outfit/job/hangar_tech/event
	name = "Operations Personnel"
	backpack_contents = list(
		/obj/item/storage/box/survival = 1,
		/obj/item/stack/nanopaste = 1,
		/obj/item/modular_computer/handheld/preset/supply/cargo_delivery = 1
	)
	belt = /obj/item/storage/belt/utility/full

/datum/job/eventsrv
	title = "Service Personnel"
	flag = JOB_FLAG_EVENTSRV
	departments = SIMPLEDEPT(DEPARTMENT_SERVICE)
	department_flag = JOB_FLAG_EVENTDEPT
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "the executive officer"
	selection_color = "#90524b"

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)
	job_access = list(/datum/access/horizon/hydroponics::id, /datum/access/horizon/bar::id, /datum/access/horizon/galley::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)
	outfit = /obj/outfit/job/bartender
