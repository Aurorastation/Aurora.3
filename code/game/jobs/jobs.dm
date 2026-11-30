GLOBAL_VAR_CONST(DIPLOMAT_AIDE, 1<<16)

// Positions Lists
GLOBAL_LIST_INIT(command_positions, list(
	"Captain",
	"Executive Officer",
	"Head of Security",
	"Chief Engineer",
	"Research Director",
	"Chief Medical Officer",
	"Operations Manager"
))

GLOBAL_LIST_INIT(command_support_positions, list(
	"Human Resources Assistant",
	"Corporate Liaison",
	"Consular Officer",
	"Bridge Crew",
	"Diplomatic Aide",
	"Diplomatic Bodyguard",
	"Corporate Aide"
))

GLOBAL_LIST_INIT(engineering_positions, list(
	"Chief Engineer",
	"Ship Engineer",
	"Atmospheric Technician",
	"Engineering Apprentice",
	"Engineering Personnel"
))

GLOBAL_LIST_INIT(medical_positions, list(
	"Chief Medical Officer",
	"Physician",
	"Surgeon",
	"Psychiatrist",
	"Pharmacist",
	"Paramedic",
	"Medical Intern",
	"Medical Personnel"
))

GLOBAL_LIST_INIT(science_positions, list(
	"Research Director",
	"Scientist",
	"Xenoarchaeologist",
	"Xenobiologist",
	"Xenobotanist",
	"Research Intern",
	"Science Personnel"
))

GLOBAL_LIST_INIT(cargo_positions, list(
	"Operations Manager",
	"Hangar Technician",
	"Shaft Miner",
	"Machinist",
	"Operations Personnel"
))

GLOBAL_LIST_INIT(service_positions, list(
	"Executive Officer",
	"Bartender",
	"Gardener",
	"Chef",
	"Janitor",
	"Librarian",
	"Chaplain",
	"Service Personnel"
))

GLOBAL_LIST_INIT(civilian_positions, list(
	"Assistant",
	"Off-Duty Crew Member",
	"Passenger",
	"Merchant",
	"Corporate Reporter"
))

GLOBAL_LIST_INIT(security_positions, list(
	"Head of Security",
	"Warden",
	"Investigator",
	"Security Officer",
	"Security Cadet",
	"Security Personnel"
))

GLOBAL_LIST_INIT(nonhuman_positions, list(
	"AI",
	"Cyborg",
	"pAI"
))

GLOBAL_LIST_INIT(armory_positions, list(
	"AI",
	"Warden",
	"Captain",
	"Executive Officer",
	"Head of Security",
	"Operations Manager"
))

/proc/guest_jobbans(var/job)
	return ((job in GLOB.command_positions) || job == "Corporate Liaison" || job == "Consular Officer")

/proc/get_job_datums()
	var/list/occupations = list()
	var/list/all_jobs = typesof(/datum/job)

	for(var/A in all_jobs)
		var/datum/job/job = new A()
		if(!job)	continue
		occupations += job

	return occupations

/proc/get_alternate_titles(var/job)
	var/list/jobs = get_job_datums()
	var/list/titles = list()

	for(var/datum/job/J in jobs)
		if(J.title == job)
			titles = J.alt_titles

	return titles
