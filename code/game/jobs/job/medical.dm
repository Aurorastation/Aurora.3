/datum/job/cmo
	title = "Chief Medical Officer"
	flag = JOB_FLAG_CMO
	departments = list(DEPARTMENT_MEDICAL = JOBROLE_SUPERVISOR, DEPARTMENT_COMMAND)
	department_flag = JOB_FLAG_MEDSCI
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	intro_prefix = "the"
	supervisors = "the captain"
	selection_color = "#15903a"
	economic_modifier = 10

	minimum_character_age = list(
		SPECIES_HUMAN = 35,
		SPECIES_SKRELL = 80,
		SPECIES_SKRELL_AXIORI = 80
	)

	job_access = list(
		/datum/access/horizon/medical::id, /datum/access/horizon/medical_equip::id, /datum/access/horizon/morgue::id, /datum/access/horizon/genetics::id, /datum/access/horizon/heads::id,
		/datum/access/horizon/pharmacy::id, /datum/access/horizon/virology::id, /datum/access/horizon/cmo::id, /datum/access/horizon/surgery::id, /datum/access/horizon/RC_announce::id, /datum/access/horizon/engine::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/construction::id,
		/datum/access/horizon/keycard_auth::id, /datum/access/horizon/sec_doors::id, /datum/access/horizon/psychiatrist::id, /datum/access/horizon/eva::id, /datum/access/horizon/external_airlocks::id, /datum/access/horizon/research::id, /datum/access/horizon/mining::id, /datum/access/horizon/mailsorting::id,
		/datum/access/horizon/paramedic::id, /datum/access/horizon/maint_tunnels::id, /datum/access/horizon/intrepid::id, /datum/access/horizon/spark::id, /datum/access/horizon/quark::id, /datum/access/horizon/canary::id, /datum/access/horizon/teleporter::id
	)

	minimal_player_age = 10
	outfit = /obj/outfit/job/cmo

	blacklisted_species = list(SPECIES_TAJARA_MSAI, SPECIES_TAJARA_ZHAN, SPECIES_VAURCA_WORKER, SPECIES_VAURCA_WARRIOR, SPECIES_VAURCA_ATTENDANT, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

/obj/outfit/job/cmo
	name = "Chief Medical Officer"
	jobtype = /datum/job/cmo

	uniform = /obj/item/clothing/under/rank/chief_medical_officer
	suit = /obj/item/clothing/suit/storage/toggle/labcoat/cmo
	suit_store = /obj/item/flashlight/pen
	shoes = /obj/item/clothing/shoes/sneakers/brown
	id = /obj/item/card/id/scc/silver
	hands = list(/obj/item/storage/firstaid/adv)

	headset = /obj/item/radio/headset/heads/cmo
	bowman = /obj/item/radio/headset/heads/cmo/alt
	double_headset = /obj/item/radio/headset/alt/double/cmo
	wrist_radio = /obj/item/radio/headset/wrist/cmo
	clipon_radio = /obj/item/radio/headset/wrist/clip/cmo

	tab_pda = /obj/item/modular_computer/handheld/pda/medical/cmo
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/medical/cmo
	tablet = /obj/item/modular_computer/handheld/preset/medical/cmo

	backpack = /obj/item/storage/backpack/cmo
	satchel = /obj/item/storage/backpack/satchel/cmo
	dufflebag = /obj/item/storage/backpack/duffel/cmo
	messengerbag = /obj/item/storage/backpack/messenger/cmo

/datum/job/doctor
	title = "Physician"
	flag = JOB_FLAG_DOCTOR
	departments = SIMPLEDEPT(DEPARTMENT_MEDICAL)
	department_flag = JOB_FLAG_MEDSCI
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "the chief medical officer"
	selection_color = "#15903a"
	economic_modifier = 7

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/medical_equip::id, /datum/access/horizon/morgue::id, /datum/access/horizon/surgery::id, /datum/access/horizon/genetics::id, /datum/access/horizon/eva::id)
	skeleton_access = list(/datum/access/horizon/pharmacy::id, /datum/access/horizon/virology::id, /datum/access/horizon/maint_tunnels::id)
	outfit = /obj/outfit/job/doctor
	blacklisted_species = list(SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/surgery = SKILL_LEVEL_TRAINED
	)

/datum/job/surgeon
	title = "Surgeon"
	flag = JOB_FLAG_SURGEON
	departments = SIMPLEDEPT(DEPARTMENT_MEDICAL)
	department_flag = JOB_FLAG_MEDSCI
	faction = "Station"
	supervisors = "the chief medical officer"
	selection_color = "#15903a"
	economic_modifier = 7

	spawn_positions = 2
	total_positions = 2

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/medical_equip::id, /datum/access/horizon/morgue::id, /datum/access/horizon/surgery::id, /datum/access/horizon/genetics::id, /datum/access/horizon/eva::id)
	skeleton_access = list(/datum/access/horizon/pharmacy::id, /datum/access/horizon/virology::id, /datum/access/horizon/maint_tunnels::id)
	outfit = /obj/outfit/job/doctor/surgeon
	blacklisted_species = list(SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/surgery = SKILL_LEVEL_PROFESSIONAL
	)

/obj/outfit/job/doctor
	name = "Physician"
	base_name = "Physician"
	jobtype = /datum/job/doctor

	uniform = /obj/item/clothing/under/rank/medical
	suit = /obj/item/clothing/suit/storage/toggle/labcoat/nt
	shoes = /obj/item/clothing/shoes/sneakers/medsci
	id = /obj/item/card/id/white
	suit_store = /obj/item/flashlight/pen

	headset = /obj/item/radio/headset/headset_med
	bowman = /obj/item/radio/headset/headset_med/alt
	double_headset = /obj/item/radio/headset/alt/double/med
	wrist_radio = /obj/item/radio/headset/wrist/med
	clipon_radio = /obj/item/radio/headset/wrist/clip/med

	tab_pda = /obj/item/modular_computer/handheld/pda/medical
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/medical
	tablet = /obj/item/modular_computer/handheld/preset/medical

	backpack = /obj/item/storage/backpack/medic
	backpack_faction = /obj/item/storage/backpack/nt
	satchel = /obj/item/storage/backpack/satchel/med
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag = /obj/item/storage/backpack/duffel/med
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag = /obj/item/storage/backpack/messenger/med
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/obj/outfit/job/doctor/surgeon
	name = "Surgeon"
	jobtype = /datum/job/surgeon

	uniform = /obj/item/clothing/under/rank/medical/surgeon
	suit = /obj/item/clothing/suit/storage/surgical_gown/nt
	shoes = /obj/item/clothing/shoes/sneakers/medsci

/obj/outfit/job/doctor/surgeon/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	if(!isskrell(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/head/surgery(H), slot_head_str)

/datum/job/pharmacist
	title = "Pharmacist"
	flag = JOB_FLAG_CHEMIST
	departments = SIMPLEDEPT(DEPARTMENT_MEDICAL)
	department_flag = JOB_FLAG_MEDSCI
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "the chief medical officer"
	selection_color = "#15903a"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 25,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/medical_equip::id, /datum/access/horizon/pharmacy::id, /datum/access/horizon/virology::id)
	skeleton_access = list(
		/datum/access/horizon/maint_tunnels::id,
		/datum/access/horizon/morgue::id,
		/datum/access/horizon/surgery::id,
		/datum/access/horizon/genetics::id,
	)
	outfit = /obj/outfit/job/pharmacist
	blacklisted_species = list(SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

/obj/outfit/job/pharmacist
	name = "Pharmacist"
	jobtype = /datum/job/pharmacist

	uniform = /obj/item/clothing/under/rank/medical/pharmacist
	suit = /obj/item/clothing/suit/storage/toggle/labcoat/nt
	shoes = /obj/item/clothing/shoes/sneakers/medsci
	id = /obj/item/card/id/white

	headset = /obj/item/radio/headset/headset_med
	bowman = /obj/item/radio/headset/headset_med/alt
	double_headset = /obj/item/radio/headset/alt/double/med
	wrist_radio = /obj/item/radio/headset/wrist/med
	clipon_radio = /obj/item/radio/headset/wrist/clip/med

	tab_pda = /obj/item/modular_computer/handheld/pda/medical
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/medical
	tablet = /obj/item/modular_computer/handheld/preset/medical

	backpack = /obj/item/storage/backpack/pharmacy
	backpack_faction = /obj/item/storage/backpack/nt
	satchel = /obj/item/storage/backpack/satchel/pharm
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag = /obj/item/storage/backpack/duffel/pharm
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag = /obj/item/storage/backpack/messenger/pharm
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/datum/job/psychiatrist
	title = "Psychiatrist"
	flag = JOB_FLAG_PSYCHIATRIST
	departments = SIMPLEDEPT(DEPARTMENT_MEDICAL)
	department_flag = JOB_FLAG_MEDSCI
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	supervisors = "the chief medical officer"
	selection_color = "#15903a"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 60,
		SPECIES_SKRELL_AXIORI = 60
	)

	job_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/medical_equip::id, /datum/access/horizon/psychiatrist::id)
	skeleton_access = list(
		/datum/access/horizon/maint_tunnels::id,
		/datum/access/horizon/morgue::id,
		/datum/access/horizon/surgery::id,
		/datum/access/horizon/pharmacy::id,
		/datum/access/horizon/virology::id,
		/datum/access/horizon/genetics::id,
	)
	alt_titles = list("Psychologist")
	outfit = /obj/outfit/job/psychiatrist
	alt_outfits = list("Psychologist" = /obj/outfit/job/psychiatrist/psycho)
	blacklisted_species = list(SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_IMPAIRED

/obj/outfit/job/psychiatrist
	name = "Psychiatrist"
	base_name = "Psychiatrist"
	jobtype = /datum/job/psychiatrist

	uniform = /obj/item/clothing/under/rank/medical/psych
	suit = /obj/item/clothing/suit/storage/toggle/labcoat/nt
	shoes = /obj/item/clothing/shoes/sneakers/medsci
	id = /obj/item/card/id/white

	headset = /obj/item/radio/headset/headset_med
	bowman = /obj/item/radio/headset/headset_med/alt
	double_headset = /obj/item/radio/headset/alt/double/med
	wrist_radio = /obj/item/radio/headset/wrist/med
	clipon_radio = /obj/item/radio/headset/wrist/clip/med

	tab_pda = /obj/item/modular_computer/handheld/pda/medical/psych
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/medical/psych
	tablet = /obj/item/modular_computer/handheld/preset/medical/psych

	backpack = /obj/item/storage/backpack/psychiatrist
	backpack_faction = /obj/item/storage/backpack/nt
	satchel = /obj/item/storage/backpack/satchel/psych
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag = /obj/item/storage/backpack/duffel/psych
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag = /obj/item/storage/backpack/messenger/psych
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/obj/outfit/job/psychiatrist/psycho
	name = "Psychologist"
	jobtype = /datum/job/psychiatrist

/datum/job/med_tech
	title = "Paramedic"
	flag = JOB_FLAG_MED_TECH
	departments = SIMPLEDEPT(DEPARTMENT_MEDICAL)
	department_flag = JOB_FLAG_MEDSCI
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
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
	outfit = /obj/outfit/job/med_tech

	blacklisted_species = list(SPECIES_DIONA, SPECIES_DIONA_COEUS, SPECIES_IPC_G2, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/surgery = SKILL_LEVEL_FAMILIAR
	)

/obj/outfit/job/med_tech
	name = "Paramedic"
	base_name = "Paramedic"
	jobtype = /datum/job/med_tech

	head = /obj/item/clothing/head/softcap/nt
	uniform = /obj/item/clothing/under/rank/medical/paramedic
	suit = /obj/item/clothing/suit/storage/toggle/para_jacket
	shoes = /obj/item/clothing/shoes/jackboots
	id = /obj/item/card/id/white

	headset = /obj/item/radio/headset/headset_med
	bowman = /obj/item/radio/headset/headset_med/alt
	double_headset = /obj/item/radio/headset/alt/double/med
	wrist_radio = /obj/item/radio/headset/wrist/med
	clipon_radio = /obj/item/radio/headset/wrist/clip/med

	tab_pda = /obj/item/modular_computer/handheld/pda/medical
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/medical
	tablet = /obj/item/modular_computer/handheld/preset/medical

	backpack = /obj/item/storage/backpack/emt
	backpack_faction = /obj/item/storage/backpack/nt
	satchel = /obj/item/storage/backpack/satchel/emt
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag = /obj/item/storage/backpack/duffel/emt
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag = /obj/item/storage/backpack/messenger/emt
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

	backpack_contents = list(
		/obj/item/storage/firstaid/adv = 1
	)

/datum/job/intern_med
	title = "Medical Intern"
	flag = JOB_FLAG_INTERN_MED
	departments = SIMPLEDEPT(DEPARTMENT_MEDICAL)
	department_flag = JOB_FLAG_MEDSCI
	faction = "Station"
	alt_titles = list("Paramedic Trainee", "Pharmacy Intern", "Resident Physician", "Resident Surgeon", "Resident Psychiatrist")
	skeleton_parent_job = /datum/job/doctor
	skeleton_parent_jobs_by_title = list(
		"Paramedic Trainee" = /datum/job/med_tech,
		"Pharmacy Intern" = /datum/job/pharmacist,
		"Resident Surgeon" = /datum/job/surgeon,
		"Resident Psychiatrist" = /datum/job/psychiatrist,
	)
	alt_outfits = list("Paramedic Trainee" = /obj/outfit/job/intern_med/medtech, "Pharmacy Intern" = /obj/outfit/job/intern_med/pharmacist, "Resident Surgeon" = /obj/outfit/job/intern_med/surgeon, "Resident Psychiatrist" = /obj/outfit/job/intern_med/psychiatrist)
	alt_ages = list("Pharmacy Intern" = list(
		SPECIES_HUMAN = 25,
		SPECIES_SKRELL = 58,
		SPECIES_SKRELL_AXIORI = 58
	),
	"Resident Physician" = list(
		SPECIES_HUMAN = 28,
		SPECIES_SKRELL = 58,
		SPECIES_SKRELL_AXIORI = 58
	),
	"Resident Surgeon" = list(
		SPECIES_HUMAN = 28,
		SPECIES_SKRELL = 58,
		SPECIES_SKRELL_AXIORI = 58
	),
	"Resident Psychiatrist" = list(
		SPECIES_HUMAN = 28,
		SPECIES_SKRELL = 58,
		SPECIES_SKRELL_AXIORI = 58
	))
	total_positions = 2
	spawn_positions = 2
	supervisors = "the Chief Medical Officer"
	selection_color = "#15903a"

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/medical_equip::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)
	outfit = /obj/outfit/job/intern_med
	blacklisted_species = list(SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_IMPAIRED
	alt_disability_limits = list(
		"Paramedic Trainee" = list(
			"mobility" = JOB_MOBILITY_UNIMPAIRED,
			"speech" = JOB_SPEECH_MINIMAL_IMPEDIMENT,
			"limbs" = JOB_LIMBS_UNIMPAIRED,
		),
		"Pharmacy Intern" = list(
			"mobility" = JOB_MOBILITY_IMPAIRED,
			"limbs" = JOB_LIMBS_UNIMPAIRED,
		),
		"Resident Physician" = list(
			"mobility" = JOB_MOBILITY_IMPAIRED,
			"limbs" = JOB_LIMBS_UNIMPAIRED,
		),
		"Resident Surgeon" = list(
			"mobility" = JOB_MOBILITY_IMPAIRED,
			"limbs" = JOB_LIMBS_UNIMPAIRED,
		),
		"Resident Psychiatrist" = list("speech" = JOB_SPEECH_MINIMAL_IMPEDIMENT),
	)

	skill_requirements = alist(
		/singleton/skill/surgery = SKILL_LEVEL_FAMILIAR
	)

/obj/outfit/job/intern_med
	name = "Medical Intern"
	jobtype = /datum/job/intern_med

	uniform = /obj/item/clothing/under/rank/medical/intern
	shoes = /obj/item/clothing/shoes/sneakers/medsci
	headset = /obj/item/radio/headset/headset_med
	bowman = /obj/item/radio/headset/headset_med/alt
	double_headset = /obj/item/radio/headset/alt/double/med
	wrist_radio = /obj/item/radio/headset/wrist/med
	clipon_radio = /obj/item/radio/headset/wrist/clip/med

	backpack = /obj/item/storage/backpack/medic
	backpack_faction = /obj/item/storage/backpack/nt
	satchel = /obj/item/storage/backpack/satchel/med
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag = /obj/item/storage/backpack/duffel/med
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag = /obj/item/storage/backpack/messenger/med
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

	tab_pda = /obj/item/modular_computer/handheld/pda/medical
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/medical
	tablet = /obj/item/modular_computer/handheld/preset/medical

/obj/outfit/job/intern_med/medtech
	name = "Paramedic Trainee"

	head = /obj/item/clothing/head/softcap/nt
	shoes = /obj/item/clothing/shoes/jackboots

	backpack = /obj/item/storage/backpack/emt
	satchel = /obj/item/storage/backpack/satchel/emt
	dufflebag = /obj/item/storage/backpack/duffel/emt
	messengerbag = /obj/item/storage/backpack/messenger/emt

	backpack_contents = list(
		/obj/item/storage/firstaid = 1
	)

/obj/outfit/job/intern_med/pharmacist
	name = "Pharmacy Intern"

	shoes = /obj/item/clothing/shoes/sneakers/medsci

	backpack = /obj/item/storage/backpack/pharmacy
	satchel = /obj/item/storage/backpack/satchel/pharm
	dufflebag = /obj/item/storage/backpack/duffel/pharm
	messengerbag = /obj/item/storage/backpack/messenger/pharm

/obj/outfit/job/intern_med/surgeon
	name = "Resident Surgeon"

	shoes = /obj/item/clothing/shoes/sneakers/medsci

/obj/outfit/job/intern_med/surgeon/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	if(!isskrell(H))
		H.equip_to_slot_or_del(new /obj/item/clothing/head/surgery(H), slot_head_str)

/obj/outfit/job/intern_med/psychiatrist
	name = "Resident Psychiatrist"

	shoes = /obj/item/clothing/shoes/sneakers/medsci

	backpack = /obj/item/storage/backpack/psychiatrist
	satchel = /obj/item/storage/backpack/satchel/psych
	dufflebag = /obj/item/storage/backpack/duffel/psych
	messengerbag = /obj/item/storage/backpack/messenger/psych

	tab_pda = /obj/item/modular_computer/handheld/pda/medical/psych
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/medical/psych
	tablet = /obj/item/modular_computer/handheld/preset/medical/psych
