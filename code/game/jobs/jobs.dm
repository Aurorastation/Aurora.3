// Positions Lists
var/list/command_positions = list(
	"Captain",
	"Executive Officer",
	"Head of Security",
	"Chief Engineer",
	"Research Director",
	"Chief Medical Officer",
	"Operations Manager"
)

var/list/command_support_positions = list(
	"Human Resources Assistant",
	"Corporate Liaison",
	"Consular Officer",
	"Bridge Crew",
	"Expedition Leader",
	"Diplomatic Aide",
	"Diplomatic Bodyguard",
	"Corporate Aide"
)

var/list/engineering_positions = list(
	"Chief Engineer",
	"Ship Engineer",
	"Atmospheric Technician",
	"Engineering Apprentice",
	"Engineering Personnel"
)

var/list/medical_positions = list(
	"Chief Medical Officer",
	"Physician",
	"Surgeon",
	"Psychiatrist",
	"Pharmacist",
	"Paramedic",
	"Medical Intern",
	"Medical Personnel"
)

var/list/science_positions = list(
	"Research Director",
	"Scientist",
	"Xenoarchaeologist",
	"Xenobiologist",
	"Xenobotanist",
	"Research Intern",
	"Science Personnel"
)

var/list/cargo_positions = list(
	"Operations Manager",
	"Hangar Technician",
	"Shaft Miner",
	"Machinist",
	"Operations Personnel"
)

var/list/service_positions = list(
	"Executive Officer",
	"Bartender",
	"Gardener",
	"Chef",
	"Janitor",
	"Librarian",
	"Chaplain",
	"Service Personnel"
)

var/list/civilian_positions = list(
	"Assistant",
	"Off-Duty Crew Member",
	"Passenger",
	"Merchant",
	"Corporate Reporter"
)

var/list/security_positions = list(
	"Head of Security",
	"Warden",
	"Investigator",
	"Security Officer",
	"Security Cadet",
	"Security Personnel"
)

var/list/nonhuman_positions = list(
	"AI",
	"Cyborg",
	"pAI"
)

var/list/armory_positions = list(
	"AI",
	"Warden",
	"Captain",
	"Executive Officer",
	"Head of Security",
	"Operations Manager"
)

/proc/guest_jobbans(var/job)
	return ((job in command_positions) || job == "Corporate Liaison" || job == "Consular Officer")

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
