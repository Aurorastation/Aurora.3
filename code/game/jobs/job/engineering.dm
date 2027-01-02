/datum/job/chief_engineer
	title = "Chief Engineer"
	flag = JOB_FLAG_CHIEF
	departments = list(DEPARTMENT_ENGINEERING = JOBROLE_SUPERVISOR, DEPARTMENT_COMMAND)
	department_flag = JOB_FLAG_ENGSEC
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	intro_prefix = "the"
	supervisors = "the captain"
	selection_color = "#c67519"
	economic_modifier = 10

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 80,
		SPECIES_SKRELL_AXIORI = 80
	)

	job_access = list(
		/datum/access/horizon/engine::id, /datum/access/horizon/engine_equip::id, /datum/access/horizon/tech_storage::id, /datum/access/horizon/maint_tunnels::id, /datum/access/horizon/teleporter::id, /datum/access/horizon/external_airlocks::id, /datum/access/horizon/atmospherics::id,
		/datum/access/horizon/emergency_storage::id, /datum/access/horizon/eva::id, /datum/access/horizon/leviathan::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/heads::id, /datum/access/horizon/construction::id, /datum/access/horizon/sec_doors::id, /datum/access/horizon/research::id,
		/datum/access/horizon/medical::id, /datum/access/horizon/mining::id, /datum/access/horizon/mailsorting::id, /datum/access/horizon/ce::id, /datum/access/horizon/RC_announce::id, /datum/access/horizon/keycard_auth::id, /datum/access/horizon/tcomsat::id, /datum/access/horizon/ai_upload::id, /datum/access/horizon/tech_support::id,
		/datum/access/horizon/bridge_crew::id, /datum/access/horizon/intrepid::id, /datum/access/horizon/spark::id, /datum/access/horizon/quark::id, /datum/access/horizon/canary::id, /datum/access/horizon/network::id
	)

	minimal_player_age = 7
	outfit = /obj/outfit/job/chief_engineer

	blacklisted_species = list(SPECIES_TAJARA_MSAI, SPECIES_VAURCA_WORKER, SPECIES_VAURCA_WARRIOR, SPECIES_VAURCA_ATTENDANT, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_PERFECT
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/mechanical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/electrical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/atmospherics_systems = SKILL_LEVEL_TRAINED,
		/singleton/skill/reactor_systems = SKILL_LEVEL_TRAINED
	)

/obj/outfit/job/chief_engineer
	name = "Chief Engineer"
	jobtype = /datum/job/chief_engineer
	box = /obj/item/storage/box/survival/engineer

	uniform = /obj/item/clothing/under/rank/chief_engineer
	head = /obj/item/clothing/head/hardhat/white
	belt = /obj/item/storage/belt/utility/ce
	id = /obj/item/card/id/scc/silver
	shoes = null
	r_pocket = /obj/item/t_scanner

	headset = /obj/item/radio/headset/heads/ce
	bowman = /obj/item/radio/headset/heads/ce/alt
	double_headset = /obj/item/radio/headset/alt/double/ce
	wrist_radio = /obj/item/radio/headset/wrist/ce
	clipon_radio = /obj/item/radio/headset/wrist/clip/ce

	tab_pda = /obj/item/modular_computer/handheld/pda/engineering/ce
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/engineering/ce
	tablet = /obj/item/modular_computer/handheld/preset/engineering/ce

	backpack = /obj/item/storage/backpack/ce
	satchel = /obj/item/storage/backpack/satchel/ce
	dufflebag = /obj/item/storage/backpack/duffel/ce
	messengerbag = /obj/item/storage/backpack/messenger/ce

/obj/outfit/job/chief_engineer/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(istajara(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/toeless(H), slot_shoes_str)
		H.equip_to_slot_or_del(new /obj/item/clothing/gloves/yellow/specialt(H), slot_gloves_str)
	else if(isunathi(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/toeless(H), slot_shoes_str)
		H.equip_to_slot_or_del(new /obj/item/clothing/gloves/yellow/specialu(H), slot_gloves_str)
	else
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots(H), slot_shoes_str)
		H.equip_to_slot_or_del(new /obj/item/clothing/gloves/yellow(H), slot_gloves_str)

/datum/job/engineer
	title = "Ship Engineer"
	flag = JOB_FLAG_ENGINEER
	departments = SIMPLEDEPT(DEPARTMENT_ENGINEERING)
	department_flag = JOB_FLAG_ENGSEC
	faction = "Station"
	total_positions = 5
	spawn_positions = 5
	supervisors = "the chief engineer"
	selection_color = "#c67519"
	economic_modifier = 5
	alt_titles = list("Reactor Operator", "Maintenance Technician", "Systems Engineer")

	minimum_character_age = list(
		SPECIES_HUMAN = 25,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(
		/datum/access/horizon/eva::id, /datum/access/horizon/engine::id, /datum/access/horizon/engine_equip::id, /datum/access/horizon/tech_storage::id, /datum/access/horizon/maint_tunnels::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/external_airlocks::id, /datum/access/horizon/construction::id, /datum/access/horizon/leviathan::id
	)
	skeleton_access = list(/datum/access/horizon/atmospherics::id)
	outfit = /obj/outfit/job/engineer

	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_PERFECT
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/mechanical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/electrical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/atmospherics_systems = SKILL_LEVEL_TRAINED,
		/singleton/skill/reactor_systems = SKILL_LEVEL_TRAINED
	)

/obj/outfit/job/engineer
	name = "Ship Engineer"
	jobtype = /datum/job/engineer
	box = /obj/item/storage/box/survival/engineer

	uniform = /obj/item/clothing/under/rank/engineer
	head = /obj/item/clothing/head/hardhat
	belt = /obj/item/storage/belt/utility
	id = /obj/item/card/id/silver
	shoes = null
	r_pocket = /obj/item/t_scanner

	headset = /obj/item/radio/headset/headset_eng
	bowman = /obj/item/radio/headset/headset_eng/alt
	double_headset = /obj/item/radio/headset/alt/double/eng
	wrist_radio = /obj/item/radio/headset/wrist/eng
	clipon_radio = /obj/item/radio/headset/wrist/clip/eng

	tab_pda = /obj/item/modular_computer/handheld/pda/engineering
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/engineering
	tablet = /obj/item/modular_computer/handheld/preset/engineering

	backpack = /obj/item/storage/backpack/industrial
	satchel = /obj/item/storage/backpack/satchel/eng
	dufflebag = /obj/item/storage/backpack/duffel/eng
	messengerbag = /obj/item/storage/backpack/messenger/engi

	belt_contents = list(
		/obj/item/screwdriver = 1,
		/obj/item/wrench = 1,
		/obj/item/weldingtool = 1,
		/obj/item/crowbar = 1,
		/obj/item/wirecutters = 1,
		/obj/item/stack/cable_coil/random = 1
	)

/obj/outfit/job/engineer/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(istajara(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/toeless(H), slot_shoes_str)
	else if(isunathi(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/toeless(H), slot_shoes_str)
	else
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots(H), slot_shoes_str)

/datum/job/atmos
	title = "Atmospheric Technician"
	flag = JOB_FLAG_ATMOSTECH
	departments = SIMPLEDEPT(DEPARTMENT_ENGINEERING)
	department_flag = JOB_FLAG_ENGSEC
	faction = "Station"
	total_positions = 3
	spawn_positions = 3
	intro_prefix = "an"
	supervisors = "the chief engineer"
	selection_color = "#c67519"
	economic_modifier = 5
	alt_titles = list("Environmental Systems Engineer", "Propulsion Engineer", "Damage Control Technician")

	minimum_character_age = list(
		SPECIES_HUMAN = 25,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(
		/datum/access/horizon/eva::id, /datum/access/horizon/engine::id, /datum/access/horizon/maint_tunnels::id, /datum/access/horizon/external_airlocks::id, /datum/access/horizon/construction::id, /datum/access/horizon/atmospherics::id, /datum/access/horizon/leviathan::id
	)
	skeleton_access = list(/datum/access/horizon/engine_equip::id, /datum/access/horizon/tech_storage::id)
	outfit = /obj/outfit/job/atmos
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_PERFECT
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/mechanical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/electrical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/atmospherics_systems = SKILL_LEVEL_TRAINED,
		/singleton/skill/reactor_systems = SKILL_LEVEL_TRAINED
	)

/obj/outfit/job/atmos
	name = "Atmospheric Technician"
	jobtype = /datum/job/atmos
	box = /obj/item/storage/box/survival/engineer

	uniform = /obj/item/clothing/under/rank/atmospheric_technician
	belt = /obj/item/storage/belt/utility
	id = /obj/item/card/id/silver
	shoes = null

	headset = /obj/item/radio/headset/headset_eng
	bowman = /obj/item/radio/headset/headset_eng/alt
	double_headset = /obj/item/radio/headset/alt/double/eng
	wrist_radio = /obj/item/radio/headset/wrist/eng
	clipon_radio = /obj/item/radio/headset/wrist/clip/eng

	backpack = /obj/item/storage/backpack/industrial
	satchel = /obj/item/storage/backpack/satchel/eng
	dufflebag = /obj/item/storage/backpack/duffel/eng
	messengerbag = /obj/item/storage/backpack/messenger/engi

	tab_pda = /obj/item/modular_computer/handheld/pda/engineering/atmos
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/engineering/atmos
	tablet = /obj/item/modular_computer/handheld/preset/engineering/atmos

	belt_contents = list(
		/obj/item/screwdriver = 1,
		/obj/item/wrench = 1,
		/obj/item/weldingtool = 1,
		/obj/item/crowbar = 1,
		/obj/item/wirecutters = 1,
		/obj/item/t_scanner = 1,
		/obj/item/analyzer = 1,
		/obj/item/pipewrench = 1
	)

/obj/outfit/job/atmos/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(istajara(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/toeless(H), slot_shoes_str)
	else if(isunathi(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots/toeless(H), slot_shoes_str)
	else
		H.equip_to_slot_or_del(new /obj/item/clothing/shoes/workboots(H), slot_shoes_str)

/datum/job/intern_eng
	title = "Engineering Apprentice"
	flag = JOB_FLAG_INTERN_ENG
	departments = SIMPLEDEPT(DEPARTMENT_ENGINEERING)
	department_flag = JOB_FLAG_ENGSEC
	faction = "Station"
	alt_titles = list("Atmospherics Apprentice")
	skeleton_parent_job = /datum/job/engineer
	skeleton_parent_jobs_by_title = list("Atmospherics Apprentice" = /datum/job/atmos)
	alt_outfits = list("Atmospherics Apprentice" = /obj/outfit/job/intern_atmos)
	total_positions = 3
	spawn_positions = 3
	intro_prefix = "an"
	supervisors = "the Chief Engineer"
	selection_color = "#c67519"

	job_access = list(
		/datum/access/horizon/maint_tunnels::id, /datum/access/horizon/construction::id, /datum/access/horizon/engine_equip::id, /datum/access/horizon/engine::id
	)
	outfit = /obj/outfit/job/intern_eng
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_PERFECT
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	minimum_character_age = list(
		SPECIES_HUMAN = 24,
		SPECIES_SKRELL = 58,
		SPECIES_SKRELL_AXIORI = 58
	)

	skill_requirements = alist(
		/singleton/skill/mechanical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/electrical_engineering = SKILL_LEVEL_TRAINED,
		/singleton/skill/atmospherics_systems = SKILL_LEVEL_TRAINED,
		/singleton/skill/reactor_systems = SKILL_LEVEL_TRAINED
	)

/obj/outfit/job/intern_eng
	name = "Engineering Apprentice"
	jobtype = /datum/job/intern_eng
	box = /obj/item/storage/box/survival/engineer

	uniform = /obj/item/clothing/under/rank/engineer/apprentice
	shoes = /obj/item/clothing/shoes/sneakers/orange
	head = /obj/item/clothing/head/beret/engineering
	belt = /obj/item/storage/belt/utility

	belt_contents = list(
		/obj/item/screwdriver = 1,
		/obj/item/wrench = 1,
		/obj/item/weldingtool = 1,
		/obj/item/crowbar = 1,
		/obj/item/wirecutters = 1,
		/obj/item/stack/cable_coil/random = 1
	)

	headset = /obj/item/radio/headset/headset_eng
	bowman = /obj/item/radio/headset/headset_eng/alt
	double_headset = /obj/item/radio/headset/alt/double/eng
	wrist_radio = /obj/item/radio/headset/wrist/eng
	clipon_radio = /obj/item/radio/headset/wrist/clip/eng

	backpack = /obj/item/storage/backpack/industrial
	satchel = /obj/item/storage/backpack/satchel/eng
	dufflebag = /obj/item/storage/backpack/duffel/eng
	messengerbag = /obj/item/storage/backpack/messenger/engi

	tab_pda = /obj/item/modular_computer/handheld/pda/engineering
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/engineering
	tablet = /obj/item/modular_computer/handheld/preset/engineering

/obj/outfit/job/intern_atmos
	name = "Atmospherics Apprentice"
	jobtype = /datum/job/intern_eng
	box = /obj/item/storage/box/survival/engineer

	uniform = /obj/item/clothing/under/rank/engineer/apprentice
	shoes = /obj/item/clothing/shoes/sneakers/orange
	head = /obj/item/clothing/head/beret/engineering
	belt = /obj/item/storage/belt/utility

	belt_contents = list(
		/obj/item/screwdriver = 1,
		/obj/item/wrench = 1,
		/obj/item/weldingtool = 1,
		/obj/item/crowbar = 1,
		/obj/item/wirecutters = 1,
		/obj/item/t_scanner = 1,
		/obj/item/analyzer = 1,
		/obj/item/pipewrench = 1
	)

	headset = /obj/item/radio/headset/headset_eng
	bowman = /obj/item/radio/headset/headset_eng/alt
	double_headset = /obj/item/radio/headset/alt/double/eng
	wrist_radio = /obj/item/radio/headset/wrist/eng
	clipon_radio = /obj/item/radio/headset/wrist/clip/eng

	backpack = /obj/item/storage/backpack/industrial
	satchel = /obj/item/storage/backpack/satchel/eng
	dufflebag = /obj/item/storage/backpack/duffel/eng
	messengerbag = /obj/item/storage/backpack/messenger/engi

	tab_pda = /obj/item/modular_computer/handheld/pda/engineering/atmos
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/engineering/atmos
	tablet = /obj/item/modular_computer/handheld/preset/engineering/atmos
