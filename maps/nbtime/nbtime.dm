/datum/map/runtime/nbtime
	name = "NBTime"
	full_name = "NBTime"
	path = "nbtime"
	station_name = "NBTime"
	station_short = "NBTime"
	station_type = "ship"
	overmap_visitable_type = /obj/effect/overmap/visitable/ship/runtime/nbtime

	department_names = list(
		DEPARTMENT_SECURITY = "Armsmen",
		DEPARTMENT_SCIENCE = "Fabrication",
		DEPARTMENT_CARGO = "Logistics",
		DEPARTMENT_CIVILIAN = "Reserve"
	)
	job_overrides = list(
		/datum/job/captain = list("title" = "Commanding Officer", "slots" = 1),
		/datum/job/xo = list("slots" = 1, "supervisors" = "the commanding officer"),
		/datum/job/bridge_crew/expedition_leader = list("slots" = 1, "supervisors" = "the executive officer"),
		/datum/job/bridge_crew = list("title" = "Bridge Officer", "slots" = 3, "supervisors" = "the expedition leader"),

		/datum/job/hos = list("title" = "Chief Armsman", "slots" = 1, "supervisors" = "the executive officer"),
		/datum/job/warden = list("slots" = 1, "supervisors" = "the chief armsman"),
		/datum/job/officer = list("title" = "Armsman", "slots" = 4, "supervisors" = "the chief armsman"),
		/datum/job/investigator = list("slots" = 2, "supervisors" = "the chief armsman"),

		/datum/job/rd = list(
			"title" = "Fabrication Director",
			"slots" = 1,
			"supervisors" = "the executive officer",
			"extra_access" = list(/datum/access/horizon/robotics::id)
		),
		/datum/job/scientist = list("title" = "Technology Researcher", "slots" = 2, "supervisors" = "the fabrication director"),
		/datum/job/machinist = list(
			"title" = "Roboticist",
			"selection_color" = "#a44799",
			"slots" = 2,
			"supervisors" = "the fabrication director",
			"departments" = SIMPLEDEPT(DEPARTMENT_SCIENCE),
			"extra_access" = list(/datum/access/horizon/research::id),
			"outfit" = /obj/outfit/job/machinist/roboticist
		),
		/datum/job/xenoarchaeologist = list("title" = "Surveyor", "slots" = 1, "supervisors" = "the fabrication director"),

		/datum/job/cmo = list("slots" = 1, "supervisors" = "the executive officer"),
		/datum/job/doctor = list("title" = "Field Doctor", "slots" = 4),
		/datum/job/med_tech = list("slots" = 2),
		/datum/job/pharmacist = list("slots" = 2),

		/datum/job/chief_engineer = list("slots" = 1, "supervisors" = "the executive officer"),
		/datum/job/engineer = list("title" = "Engineer", "slots" = 5),
		/datum/job/atmos = list("title" = "Atmospherics Technician", "slots" = 2),

		/datum/job/chef = list("slots" = 2),
		/datum/job/bartender = list("slots" = 2),
		/datum/job/hydro = list("title" = "Hydroponicist", "slots" = 2),
		/datum/job/chaplain = list("slots" = 1),
		/datum/job/janitor = list("slots" = 2),

		/datum/job/operations_manager = list("title" = "Quartermaster", "slots" = 1, "supervisors" = "the executive officer"),
		/datum/job/hangar_tech = list("title" = "Logistics Technician", "slots" = 4, "supervisors" = "the quartermaster"),
		/datum/job/mining = list(
			"title" = "Salvage Technician",
			"slots" = 4,
			"supervisors" = "the quartermaster",
			"outfit" = /obj/outfit/job/mining/salvage
		),

		/datum/job/assistant = list("title" = "Deckhand", "slots" = -1, "disable_alt_titles" = TRUE),
		/datum/job/visitor = list("title" = "Off-Duty Crew", "slots" = -1)
	)

/datum/map/runtime/nbtime/New()
	allowed_jobs = list()
	for(var/job_type in job_overrides)
		allowed_jobs += job_type
	..()

/obj/effect/overmap/visitable/ship/runtime/nbtime
	name = "NBTime"
	designation = "NBTime"

/obj/outfit/job/mining/salvage
	name = "Salvage Technician"
	l_hand = null
	backpack_contents = list(
		/obj/item/crowbar = 1,
		/obj/item/wrench = 1,
		/obj/item/wirecutters = 1
	)

/obj/outfit/job/machinist/roboticist
	name = "Roboticist"
	headset = /obj/item/radio/headset/headset_sci
	bowman = /obj/item/radio/headset/headset_sci/alt
	double_headset = /obj/item/radio/headset/alt/double/sci
	wrist_radio = /obj/item/radio/headset/wrist/sci
	clipon_radio = /obj/item/radio/headset/wrist/clip/sci
