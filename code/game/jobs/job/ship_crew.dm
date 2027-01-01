/datum/job/assistant
	title = "Assistant"
	flag = JOB_FLAG_ASSISTANT
	departments = SIMPLEDEPT(DEPARTMENT_CIVILIAN)
	department_flag = JOB_FLAG_SERVICE
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	intro_prefix = "an"
	supervisors = "absolutely everyone"
	selection_color = "#949494"
	economic_modifier = 1

	job_access = list()	//See /datum/job/assistant/get_access()
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)
	outfit = /obj/outfit/job/assistant
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)
	alt_ages = list(
	"Lab Assistant" = list(
		SPECIES_IPC = 0
	),
	"Technical Assistant" = list(
		SPECIES_IPC = 0
	),
	"Medical Orderly" = list(
		SPECIES_IPC = 0
	),
	"Wait Staff" = list(
		SPECIES_IPC = 0
	))
	alt_titles = list("Lab Assistant", "Technical Assistant", "Medical Orderly", "Wait Staff")
	alt_disability_limits = list(
		"Lab Assistant" = list(
			"mobility" = JOB_MOBILITY_IMPAIRED,
			"eyesight" = JOB_EYESIGHT_FLAWED,
			"speech" = JOB_SPEECH_IMPEDIMENT,
			"hearing" = JOB_HEARING_HEALTHY,
			"limbs" = JOB_LIMBS_UNIMPAIRED,
		),
		"Technical Assistant" = list(
			"mobility" = JOB_MOBILITY_UNIMPAIRED,
			"eyesight" = JOB_EYESIGHT_PERFECT,
			"speech" = JOB_SPEECH_IMPEDIMENT,
			"hearing" = JOB_HEARING_HEALTHY,
			"limbs" = JOB_LIMBS_UNIMPAIRED,
		),
		"Medical Orderly" = list(
			"mobility" = JOB_MOBILITY_IMPAIRED,
			"eyesight" = JOB_EYESIGHT_FLAWED,
			"speech" = JOB_SPEECH_IMPEDIMENT,
			"hearing" = JOB_HEARING_HEALTHY,
			"limbs" = JOB_LIMBS_UNIMPAIRED,
		),
		"Wait Staff" = list(
			"mobility" = JOB_MOBILITY_HEAVILY_IMPAIRED,
			"eyesight" = JOB_EYESIGHT_FLAWED,
			"speech" = JOB_SPEECH_MUTE,
			"hearing" = JOB_HEARING_IMPAIRED,
			"limbs" = JOB_LIMBS_IMPAIRED,
		),
	)
	alt_outfits = list("Lab Assistant" = /obj/outfit/job/assistant/lab_assistant, "Technical Assistant" = /obj/outfit/job/assistant/tech_assistant, "Medical Orderly" = /obj/outfit/job/assistant/med_assistant, "Wait Staff" = /obj/outfit/job/assistant/waiter)
	alt_factions = list(
		"Assistant" = list("NanoTrasen", "Idris Incorporated", "Hephaestus Industries", "Orion Express", "Zavodskoi Interstellar", "Zeng-Hu Pharmaceuticals", "Private Military Contracting Group"),
		"Lab Assistant" = list("NanoTrasen", "Zeng-Hu Pharmaceuticals", "Zavodskoi Interstellar"),
		"Technical Assistant" = list("Hephaestus Industries", "Zavodskoi Interstellar"),
		"Medical Orderly" = list("NanoTrasen", "Zeng-Hu Pharmaceuticals", "Private Military Contracting Group"),
		"Wait Staff" = list("NanoTrasen", "Idris Incorporated", "Orion Express")
	)

/datum/job/assistant/get_access(selected_title)
	var/list/out_list = list()

	if(GLOB.config.assistant_maint)
		out_list += list(/datum/access/horizon/maint_tunnels::id)

	switch(selected_title)
		if("Lab Assistant")
			out_list += list(/datum/access/horizon/research::id)
		if("Technical Assistant")
			out_list += list(/datum/access/horizon/engine::id)
		if("Medical Orderly")
			out_list += list(/datum/access/horizon/medical::id, /datum/access/horizon/morgue::id)
	return out_list

/obj/outfit/job/assistant
	name = "Assistant"
	jobtype = /datum/job/assistant

	uniform = /obj/item/clothing/under/color/grey
	shoes = /obj/item/clothing/shoes/sneakers/black

	backpack_faction = /obj/item/storage/backpack/nt
	satchel_faction = /obj/item/storage/backpack/satchel/nt
	dufflebag_faction = /obj/item/storage/backpack/duffel/nt
	messengerbag_faction = /obj/item/storage/backpack/messenger/nt

/obj/outfit/job/assistant/lab_assistant
	name = "Lab Assistant"
	uniform = /obj/item/clothing/under/color/lightpurple
	suit = /obj/item/clothing/suit/storage/toggle/labcoat
	glasses = /obj/item/clothing/glasses/safety/goggles/science
	headset = /obj/item/radio/headset/headset_sci
	bowman = /obj/item/radio/headset/headset_sci/alt
	double_headset = /obj/item/radio/headset/alt/double/sci
	wrist_radio = /obj/item/radio/headset/wrist/sci
	clipon_radio = /obj/item/radio/headset/wrist/clip/sci

/obj/outfit/job/assistant/tech_assistant
	name = "Technical Assistant"
	uniform = /obj/item/clothing/under/color/yellowgreen
	suit = /obj/item/clothing/suit/storage/hazardvest
	backpack_contents = list(/obj/item/debugger = 1)
	headset = /obj/item/radio/headset/headset_eng
	bowman = /obj/item/radio/headset/headset_eng/alt
	double_headset = /obj/item/radio/headset/alt/double/eng
	wrist_radio = /obj/item/radio/headset/wrist/eng
	clipon_radio = /obj/item/radio/headset/wrist/clip/eng

/obj/outfit/job/assistant/med_assistant
	name = "Medical Orderly"
	uniform = /obj/item/clothing/under/color/blue
	suit = /obj/item/clothing/suit/storage/toggle/labcoat
	backpack_contents = list(/obj/item/reagent_containers/spray/sterilizine = 1)
	headset = /obj/item/radio/headset/headset_med
	bowman = /obj/item/radio/headset/headset_med/alt
	double_headset = /obj/item/radio/headset/alt/double/med
	wrist_radio = /obj/item/radio/headset/wrist/med
	clipon_radio = /obj/item/radio/headset/wrist/clip/med

/obj/outfit/job/assistant/waiter
	name = "Wait Staff"
	uniform = /obj/item/clothing/under/waiter
	headset = /obj/item/radio/headset/headset_service
	bowman = /obj/item/radio/headset/headset_service/alt
	double_headset = /obj/item/radio/headset/alt/double/service
	wrist_radio = /obj/item/radio/headset/wrist/service
	clipon_radio = /obj/item/radio/headset/wrist/clip/service

/datum/job/visitor
	title = "Off-Duty Crew Member"
	flag = JOB_FLAG_VISITOR
	departments = SIMPLEDEPT(DEPARTMENT_CIVILIAN)
	department_flag = JOB_FLAG_SERVICE
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "any authority figure"
	selection_color = "#949494"
	economic_modifier = 1

	job_access = list()
	outfit = /obj/outfit/job/visitor
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_limb_impairment = JOB_LIMBS_BILATERAL_LOSS

/obj/outfit/job/visitor
	name = "Off-Duty Crew Member"
	jobtype = /datum/job/visitor

	uniform = /obj/item/clothing/under/color/black
	shoes = /obj/item/clothing/shoes/sneakers/black

/obj/outfit/job/visitor/passenger
	name = "Passenger"
	jobtype = /datum/job/passenger

/datum/job/passenger
	title = "Passenger"
	flag = JOB_FLAG_PASSENGER
	departments = SIMPLEDEPT(DEPARTMENT_CIVILIAN)
	department_flag = JOB_FLAG_SERVICE
	faction = "Station"
	total_positions = -1
	spawn_positions = -1
	supervisors = "any authority figure"
	selection_color = "#949494"
	economic_modifier = 1

	job_access = list()
	outfit = /obj/outfit/job/visitor/passenger
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_limb_impairment = JOB_LIMBS_BILATERAL_LOSS
