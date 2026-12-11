/datum/job/bartender
	title = "Bartender"
	flag = BARTENDER
	departments = SIMPLEDEPT(DEPARTMENT_SERVICE)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "the executive officer"
	selection_color = "#90524b"

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/bar::id)
	skeleton_access = list(/datum/access/horizon/hydroponics::id, /datum/access/horizon/galley::id, /datum/access/horizon/maint_tunnels::id)
	alt_titles = list("Barista")
	outfit = /obj/outfit/job/bartender
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MUTE
	max_hearing_impairment = JOB_HEARING_IMPAIRED
	max_limb_impairment = JOB_LIMBS_IMPAIRED

/obj/outfit/job/bartender
	name = "Bartender"
	jobtype = /datum/job/bartender

	head = /obj/item/clothing/head/flatcap/bartender
	uniform = /obj/item/clothing/under/rank/bartender
	shoes = /obj/item/clothing/shoes/sneakers/black
	suit = /obj/item/clothing/suit/storage/bartender

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/bartender
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/bartender
	tablet = /obj/item/modular_computer/handheld/preset/civilian/bartender

	headset = /obj/item/radio/headset/headset_service
	bowman = /obj/item/radio/headset/headset_service/alt
	double_headset = /obj/item/radio/headset/alt/double/service
	wrist_radio = /obj/item/radio/headset/wrist/service
	clipon_radio = /obj/item/radio/headset/wrist/clip/service

	backpack_faction = /obj/item/storage/backpack/nt
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/datum/job/chef
	title = "Chef"
	flag = CHEF
	departments = SIMPLEDEPT(DEPARTMENT_SERVICE)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "the executive officer"
	selection_color = "#90524b"

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/galley::id)
	skeleton_access = list(/datum/access/horizon/hydroponics::id, /datum/access/horizon/bar::id, /datum/access/horizon/maint_tunnels::id)
	alt_titles = list("Cook")
	outfit = /obj/outfit/job/chef
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MUTE
	max_hearing_impairment = JOB_HEARING_IMPAIRED
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

/obj/outfit/job/chef
	name = "Chef"
	jobtype = /datum/job/chef

	uniform = /obj/item/clothing/under/rank/chef
	suit = /obj/item/clothing/suit/chef_jacket/nt
	head = /obj/item/clothing/head/chefhat/nt
	shoes = /obj/item/clothing/shoes/sneakers/black

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/chef
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/chef
	tablet = /obj/item/modular_computer/handheld/preset/civilian/chef

	headset = /obj/item/radio/headset/headset_service
	bowman = /obj/item/radio/headset/headset_service/alt
	double_headset = /obj/item/radio/headset/alt/double/service
	wrist_radio = /obj/item/radio/headset/wrist/service
	clipon_radio = /obj/item/radio/headset/wrist/clip/service

	backpack_faction = /obj/item/storage/backpack/nt
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

	backpack_contents = list(
		/obj/item/storage/box/large/produce = 1
	)

/datum/job/hydro
	title = "Gardener"
	flag = BOTANIST
	departments = SIMPLEDEPT(DEPARTMENT_SERVICE)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "the executive officer"
	selection_color = "#90524b"

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/hydroponics::id)
	skeleton_access = list(/datum/access/horizon/bar::id, /datum/access/horizon/galley::id, /datum/access/horizon/maint_tunnels::id)
	outfit = /obj/outfit/job/hydro
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MUTE
	max_hearing_impairment = JOB_HEARING_IMPAIRED
	max_limb_impairment = JOB_LIMBS_IMPAIRED

	alt_titles = list("Hydroponicist")

/obj/outfit/job/hydro
	name = "Gardener"
	jobtype = /datum/job/hydro

	uniform = /obj/item/clothing/under/rank/hydroponics
	head = /obj/item/clothing/head/bandana/hydro/nt
	shoes = /obj/item/clothing/shoes/sneakers/black
	belt = /obj/item/storage/belt/hydro/full

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian
	tablet = /obj/item/modular_computer/handheld/preset/civilian

	headset = /obj/item/radio/headset/headset_service
	bowman = /obj/item/radio/headset/headset_service/alt
	double_headset = /obj/item/radio/headset/alt/double/service
	wrist_radio = /obj/item/radio/headset/wrist/service
	clipon_radio = /obj/item/radio/headset/wrist/clip/service

	backpack = /obj/item/storage/backpack/hydroponics
	backpack_faction = /obj/item/storage/backpack/nt
	satchel = /obj/item/storage/backpack/satchel/hyd
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag = /obj/item/storage/backpack/duffel/hyd
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag = /obj/item/storage/backpack/messenger/hyd
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/obj/outfit/job/hydro/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(istajara(H))
		H.equip_or_collect(new /obj/item/clothing/gloves/botanic_leather/tajara(H), slot_gloves)
	else if(isunathi(H))
		H.equip_or_collect(new /obj/item/clothing/gloves/botanic_leather/unathi(H), slot_gloves)
	else
		H.equip_or_collect(new /obj/item/clothing/gloves/botanic_leather(H), slot_gloves)

/datum/job/janitor
	title = "Janitor"
	flag = JANITOR
	departments = SIMPLEDEPT(DEPARTMENT_SERVICE)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "the executive officer"
	selection_color = "#90524b"
	job_access = list(/datum/access/horizon/janitor::id, /datum/access/horizon/maint_tunnels::id, /datum/access/horizon/engine::id, /datum/access/horizon/research::id, /datum/access/horizon/sec_doors::id, /datum/access/horizon/medical::id)
	outfit = /obj/outfit/job/janitor
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MUTE
	max_hearing_impairment = JOB_HEARING_IMPAIRED
	max_limb_impairment = JOB_LIMBS_IMPAIRED


/obj/outfit/job/janitor
	name = "Janitor"
	jobtype = /datum/job/janitor

	uniform = /obj/item/clothing/under/rank/janitor
	head = /obj/item/clothing/head/softcap/nt/custodian
	shoes = /obj/item/clothing/shoes/sneakers/black

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/janitor
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/janitor
	tablet = /obj/item/modular_computer/handheld/preset/civilian/janitor

	headset = /obj/item/radio/headset/headset_service
	bowman = /obj/item/radio/headset/headset_service/alt
	double_headset = /obj/item/radio/headset/alt/double/service
	wrist_radio = /obj/item/radio/headset/wrist/service
	clipon_radio = /obj/item/radio/headset/wrist/clip/service

	backpack_faction = /obj/item/storage/backpack/nt
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/datum/job/librarian
	title = "Librarian"
	flag = LIBRARIAN
	departments = SIMPLEDEPT(DEPARTMENT_SERVICE)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	supervisors = "the executive officer"
	selection_color = "#90524b"
	job_access = list(/datum/access/horizon/library::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)
	alt_titles = list("Curator", "Tech Support")
	alt_outfits = list("Curator" = /obj/outfit/job/librarian/curator, "Tech Support" = /obj/outfit/job/librarian/tech_support)
	title_accesses = list("Tech Support" = list(/datum/access/horizon/tech_support::id, /datum/access/horizon/tech_storage::id))
	outfit = /obj/outfit/job/librarian

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MUTE
	max_hearing_impairment = JOB_HEARING_IMPAIRED
	max_limb_impairment = JOB_LIMBS_IMPAIRED

/obj/outfit/job/librarian
	name = "Librarian"
	jobtype = /datum/job/librarian

	uniform = /obj/item/clothing/under/librarian
	shoes = /obj/item/clothing/shoes/sneakers/black
	r_pocket = /obj/item/barcodescanner
	l_hand = /obj/item/storage/bag/books

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/librarian
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/librarian
	tablet = /obj/item/modular_computer/handheld/preset/civilian/librarian

	headset = /obj/item/radio/headset/headset_service
	bowman = /obj/item/radio/headset/headset_service/alt
	double_headset = /obj/item/radio/headset/alt/double/service
	wrist_radio = /obj/item/radio/headset/wrist/service
	clipon_radio = /obj/item/radio/headset/wrist/clip/service

	backpack_faction = /obj/item/storage/backpack/nt
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/obj/outfit/job/librarian/curator
	name = "Curator"
	jobtype = /datum/job/librarian

	uniform = /obj/item/clothing/under/suit_jacket
	r_pocket = /obj/item/price_scanner
	l_hand = null

/obj/outfit/job/librarian/tech_support
	name = "Tech Support"
	jobtype = /datum/job/librarian

	uniform = /obj/item/clothing/under/suit_jacket/charcoal
	l_pocket = /obj/item/modular_computer/handheld/preset/generic
	r_pocket = /obj/item/card/tech_support
	r_hand = /obj/item/storage/bag/circuits/basic
	l_hand = /obj/item/debugger
	wrist = /obj/item/modular_computer/handheld/wristbound/preset/advanced/civilian

/obj/outfit/job/librarian/tech_support/equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	if(visualsOnly)
		r_hand = null
	else
		r_hand = initial(r_hand)
	return ..()

/datum/job/chaplain
	title = "Chaplain"
	flag = CHAPLAIN
	departments = SIMPLEDEPT(DEPARTMENT_SERVICE)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	supervisors = "the executive officer"
	selection_color = "#90524b"
	job_access = list(/datum/access/horizon/chapel_office::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)
	alt_titles = list("Presbyter", "Rabbi", "Imam", "Priest", "Priestess", "Shaman", "Counselor", "Keeper", "Shaper", "Sleepwalker")
	outfit = /obj/outfit/job/chaplain

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_BLIND
	max_speech_impairment = JOB_SPEECH_MUTE
	max_hearing_impairment = JOB_HEARING_IMPAIRED
	max_limb_impairment = JOB_LIMBS_IMPAIRED

/obj/outfit/job/chaplain
	name = "Chaplain"
	jobtype = /datum/job/chaplain
	uniform = /obj/item/clothing/under/rank/chaplain
	shoes = /obj/item/clothing/shoes/sneakers/black

	headset = /obj/item/radio/headset/headset_service
	bowman = /obj/item/radio/headset/headset_service/alt
	double_headset = /obj/item/radio/headset/alt/double/service
	wrist_radio = /obj/item/radio/headset/wrist/service
	clipon_radio = /obj/item/radio/headset/wrist/clip/service

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/chaplain
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/chaplain
	tablet = /obj/item/modular_computer/handheld/preset/civilian/chaplain

	backpack_faction = /obj/item/storage/backpack/nt
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/obj/outfit/job/chaplain/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()

	if(visualsOnly)
		return

	var/datum/religion/religion = SSrecords.religions[H.religion]
	if (religion)
		if(religion.unique_book_path)
			var/obj/item/versebook/U = new religion.unique_book_path(get_turf(H))
			var/obj/item/storage/S = locate() in H.contents
			if(S && istype(S))
				U.forceMove(S)
				return 1
		else
			var/obj/item/storage/bible/B = new /obj/item/storage/bible(get_turf(H)) //BS12 EDIT
			var/obj/item/storage/S = locate() in H.contents
			if(S && istype(S))
				B.forceMove(S)

			if(religion.name == "None" || religion.name == "Other")
				B.verbs += /obj/item/storage/bible/verb/Set_Religion
				return 1

			B.icon_state = religion.book_sprite
			B.name = religion.book_name
			SSticker.Bible_icon_state = religion.book_sprite
			SSticker.Bible_item_state = religion.book_sprite
			SSticker.Bible_name = religion.book_name
			return 1


//Operations
/datum/job/operations_manager
	title = "Operations Manager"
	flag = OPERATIONS_MANAGER
	departments = list(DEPARTMENT_CARGO = JOBROLE_SUPERVISOR, DEPARTMENT_COMMAND)
	department_flag = ENGSEC
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	supervisors = "the captain"
	selection_color = "#967032"
	economic_modifier = 10

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 70,
		SPECIES_SKRELL_AXIORI = 70
	)

	job_access = list(/datum/access/horizon/mailsorting::id, /datum/access/horizon/cargo::id, /datum/access/horizon/cargo_bot::id, /datum/access/horizon/qm::id, /datum/access/horizon/mining::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/mining_station::id, /datum/access/horizon/keycard_auth::id, /datum/access/horizon/RC_announce::id, /datum/access/horizon/heads::id,
						/datum/access/horizon/sec_doors::id, /datum/access/horizon/research::id, /datum/access/horizon/medical::id, /datum/access/horizon/robotics::id, /datum/access/horizon/engine::id, /datum/access/horizon/teleporter::id, /datum/access/horizon/eva::id, /datum/access/horizon/intrepid::id, /datum/access/horizon/spark::id, /datum/access/horizon/canary::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)

	outfit = /obj/outfit/job/operations_manager

	blacklisted_species = list(SPECIES_TAJARA_MSAI, SPECIES_VAURCA_WORKER, SPECIES_VAURCA_WARRIOR, SPECIES_VAURCA_ATTENDANT, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/pilot_spacecraft = SKILL_LEVEL_FAMILIAR
	)

/obj/outfit/job/operations_manager
	name = "Operations Manager"
	jobtype = /datum/job/operations_manager

	uniform = /obj/item/clothing/under/rank/operations_manager
	shoes = /obj/item/clothing/shoes/sneakers/brown
	id = /obj/item/card/id/scc/silver
	glasses = /obj/item/clothing/glasses/sunglasses

	tab_pda = /obj/item/modular_computer/handheld/pda/supply/om
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/supply/om
	tablet = /obj/item/modular_computer/handheld/preset/supply/om

	headset = /obj/item/radio/headset/operations_manager
	bowman = /obj/item/radio/headset/operations_manager/alt
	double_headset = /obj/item/radio/headset/alt/double/operations_manager
	wrist_radio = /obj/item/radio/headset/wrist/cargo/operations_manager
	clipon_radio = /obj/item/radio/headset/wrist/clip/cargo/operations_manager

	backpack = /obj/item/storage/backpack/om
	satchel = /obj/item/storage/backpack/satchel/om
	dufflebag = /obj/item/storage/backpack/duffel/om
	messengerbag = /obj/item/storage/backpack/messenger/om


/datum/job/hangar_tech
	title = "Hangar Technician"
	flag = CARGOTECH
	departments = SIMPLEDEPT(DEPARTMENT_CARGO)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 4
	spawn_positions = 4
	supervisors = "the operations manager"
	selection_color = "#7B431C"

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(
		/datum/access/horizon/cargo::id, /datum/access/horizon/cargo_bot::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/mailsorting::id, /datum/access/horizon/eva::id
	)
	skeleton_access = list(
		/datum/access/horizon/maint_tunnels::id,
		/datum/access/horizon/mining::id,
		/datum/access/horizon/mining_station::id,
	)
	outfit = /obj/outfit/job/hangar_tech

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MUTE
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

/obj/outfit/job/hangar_tech
	name = "Hangar Technician"
	jobtype = /datum/job/hangar_tech

	uniform = /obj/item/clothing/under/rank/hangar_technician
	id = /obj/item/card/id/silver
	shoes = /obj/item/clothing/shoes/workboots

	tab_pda = /obj/item/modular_computer/handheld/pda/supply
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/supply
	tablet = /obj/item/modular_computer/handheld/preset/supply

	headset = /obj/item/radio/headset/headset_cargo
	bowman = /obj/item/radio/headset/headset_cargo/alt
	double_headset = /obj/item/radio/headset/alt/double/cargo
	wrist_radio = /obj/item/radio/headset/wrist/cargo
	clipon_radio = /obj/item/radio/headset/wrist/clip/cargo

/obj/outfit/job/hangar_tech/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(istajara(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/tajara(H), slot_shoes)
	else if(isunathi(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/toeless(H), slot_shoes)

/datum/job/mining
	title = "Shaft Miner"
	flag = MINER
	departments = SIMPLEDEPT(DEPARTMENT_CARGO)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 3
	spawn_positions = 3
	supervisors = "the operations manager"
	selection_color = "#7B431C"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(
		/datum/access/horizon/mining::id, /datum/access/horizon/mining_station::id, /datum/access/horizon/mailsorting::id, /datum/access/horizon/spark::id
	)
	skeleton_access = list(
		/datum/access/horizon/maint_tunnels::id,
		/datum/access/horizon/cargo::id,
		/datum/access/horizon/cargo_bot::id,
	)
	outfit = /obj/outfit/job/mining

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_HEAVY_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/pilot_spacecraft = SKILL_LEVEL_FAMILIAR
	)

/obj/outfit/job/mining
	name = "Shaft Miner"
	jobtype = /datum/job/mining

	uniform = /obj/item/clothing/under/rank/miner
	id = /obj/item/card/id/silver
	shoes = /obj/item/clothing/shoes/sneakers/black
	l_hand = /obj/item/coin/mining

	tab_pda = /obj/item/modular_computer/handheld/pda/supply/miner
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/supply/miner
	tablet = /obj/item/modular_computer/handheld/preset/supply/miner

	headset = /obj/item/radio/headset/headset_mining
	bowman = /obj/item/radio/headset/headset_mining/alt
	double_headset = /obj/item/radio/headset/alt/double/mining
	wrist_radio = /obj/item/radio/headset/wrist/cargo/mining
	clipon_radio = /obj/item/radio/headset/wrist/clip/cargo/mining

	backpack_contents = list(
		/obj/item/storage/bag/ore = 1
	)

	backpack = /obj/item/storage/backpack/industrial
	satchel = /obj/item/storage/backpack/satchel/eng
	dufflebag = /obj/item/storage/backpack/duffel/eng
	messengerbag = /obj/item/storage/backpack/messenger/engi


/datum/job/machinist
	title = "Machinist"
	flag = ROBOTICIST
	departments = SIMPLEDEPT(DEPARTMENT_CARGO)
	department_flag = MEDSCI
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "the operations manager"
	selection_color = "#7B431C"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 25,
		SPECIES_SKRELL = 55,
		SPECIES_SKRELL_AXIORI = 55
	)

	job_access = list(
		/datum/access/horizon/robotics::id, /datum/access/horizon/tech_storage::id, /datum/access/horizon/mailsorting::id
	)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)

	minimal_player_age = 7

	outfit = /obj/outfit/job/machinist

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/robotics = SKILL_LEVEL_TRAINED
	)

/obj/outfit/job/machinist
	name = "Machinist"
	jobtype = /datum/job/machinist

	uniform = /obj/item/clothing/under/rank/machinist
	suit = /obj/item/clothing/suit/storage/machinist
	shoes = /obj/item/clothing/shoes/sneakers/black
	id = /obj/item/card/id/silver
	belt = /obj/item/storage/belt/utility

	tab_pda = /obj/item/modular_computer/handheld/pda/supply/machinist
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/supply/machinist
	tablet = /obj/item/modular_computer/handheld/preset/supply/machinist

	headset = /obj/item/radio/headset/headset_cargo
	bowman = /obj/item/radio/headset/headset_cargo/alt
	double_headset = /obj/item/radio/headset/alt/double/cargo
	wrist_radio = /obj/item/radio/headset/wrist/cargo
	clipon_radio = /obj/item/radio/headset/wrist/clip/cargo

	belt_contents = list(
		/obj/item/screwdriver = 1,
		/obj/item/wrench = 1,
		/obj/item/weldingtool = 1,
		/obj/item/crowbar = 1,
		/obj/item/wirecutters = 1,
		/obj/item/stack/cable_coil/random = 1
	)
