/datum/job/journalist
	title = "Corporate Reporter"
	flag = JOURNALIST
	departments = SIMPLEDEPT(DEPARTMENT_CIVILIAN)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	supervisors = "company officials"
	selection_color = "#6186cf"

	minimum_character_age = list(
		SPECIES_HUMAN = 20,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/journalist::id, /datum/access/horizon/maint_tunnels::id)
	alt_titles = list("Independent Reporter", "Corporate Journalist", "Independent Journalist", "Media Broadcaster")
	alt_factions = list(
		"Corporate Reporter" = list("NanoTrasen", "Idris Incorporated", "Hephaestus Industries", "Orion Express", "Zavodskoi Interstellar", "Zeng-Hu Pharmaceuticals", "Private Military Contracting Group", "Stellar Corporate Conglomerate"),
		"Corporate Journalist" = list("NanoTrasen", "Idris Incorporated", "Hephaestus Industries", "Orion Express", "Zavodskoi Interstellar", "Zeng-Hu Pharmaceuticals", "Private Military Contracting Group", "Stellar Corporate Conglomerate"),
		"Independent Reporter" = list("Independent"),
		"Independent Journalist" = list("Independent"),
		"Media Broadcaster" = list("NanoTrasen", "Idris Incorporated", "Hephaestus Industries", "Orion Express", "Zavodskoi Interstellar", "Zeng-Hu Pharmaceuticals", "Private Military Contracting Group", "Stellar Corporate Conglomerate", "Independent")
	)

	title_accesses = list(
		"Corporate Reporter" = list(/datum/access/horizon/medical::id, /datum/access/horizon/sec_doors::id, /datum/access/horizon/research::id, /datum/access/horizon/engine::id),
		"Corporate Journalist" = list(/datum/access/horizon/medical::id, /datum/access/horizon/sec_doors::id, /datum/access/horizon/research::id, /datum/access/horizon/engine::id)
	)

	outfit = /obj/outfit/job/journalist
	blacklisted_species = list(SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_IMPAIRED

/obj/outfit/job/journalist
	name = "Corporate Reporter"
	jobtype = /datum/job/journalist

	uniform = /obj/item/clothing/under/librarian
	shoes = /obj/item/clothing/shoes/laceup/brown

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

	backpack_contents = list(
		/obj/item/clothing/accessory/badge/press = 1,
		/obj/item/tvcamera = 1
	)

/obj/outfit/job/journalistf
	name = "Independent Journalist"
	jobtype = /datum/job/journalist

	uniform = /obj/item/clothing/under/suit_jacket/red
	shoes = /obj/item/clothing/shoes/laceup/brown

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/librarian
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/librarian
	tablet = /obj/item/modular_computer/handheld/preset/civilian/librarian

	backpack_contents = list(
		/obj/item/clothing/accessory/badge/press/independent = 1,
		/obj/item/tvcamera = 1
	)

/datum/job/representative
	title = "Corporate Liaison"
	flag = LAWYER
	departments = SIMPLEDEPT(DEPARTMENT_COMMAND_SUPPORT)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "company officials"
	selection_color = "#6186cf"
	economic_modifier = 15

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 80,
		SPECIES_SKRELL_AXIORI = 80
	)

	job_access = list(/datum/access/horizon/lawyer::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)
	alt_titles = list(
		"Workplace Liaison",
		"Corporate Representative",
		"Corporate Executive"
		)
	outfit = /obj/outfit/job/representative
	blacklisted_species = list(SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_IMPAIRED

	aide_job = "Corporate Aide"

/datum/job/representative/after_spawn(mob/living/carbon/human/H)
	var/datum/faction/faction = SSjobs.GetFaction(H)
	LAZYREMOVE(faction.allowed_role_types, REPRESENTATIVE_ROLE)
	add_verb(H, /mob/living/carbon/human/proc/summon_aide)

/datum/job/representative/on_despawn(mob/living/carbon/human/H)
	var/datum/faction/faction = SSjobs.GetFaction(H)
	LAZYDISTINCTADD(faction.allowed_role_types, REPRESENTATIVE_ROLE)

	// Handle the removal of aide blacklists and the slot.
	var/datum/job/J = SSjobs.GetJob(aide_job)
	close_aide_slot(H, J)

/datum/job/representative/post_open_aide_slot(mob/living/carbon/human/representative, datum/job/aide)
	var/datum/faction/rep_faction = SSjobs.name_factions[representative.employer_faction]

	// This is some unfortunately necessary mega snowflake code, because job and faction species blacklists aren't mirrored.
	// Factions utilize a datum-based whitelist, whereas jobs utilise a define-based blacklist...
	for(var/species_name in ALL_SPECIES)
		var/datum/species/species = GLOB.all_species[species_name]
		if(species.type in rep_faction.allowed_species_types)
			continue
		LAZYDISTINCTADD(aide.blacklisted_species, species.name)
	LAZYDISTINCTADD(rep_faction.allowed_role_types, aide.type)

/datum/job/representative/close_aide_slot(mob/living/carbon/human/representative, datum/job/aide)
	aide.blacklisted_species = null
	if(aide.total_positions > 0)
		aide.total_positions--

/obj/outfit/job/representative
	name = "NanoTrasen Corporate Liaison"
	var/fax_department = "Representative's Office"
	jobtype = /datum/job/representative

	head = /obj/item/clothing/head/beret/corporate
	uniform = /obj/item/clothing/under/rank/liaison
	suit = /obj/item/clothing/suit/storage/liaison
	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/lawyer
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/lawyer
	tablet = /obj/item/modular_computer/handheld/preset/civilian/lawyer
	shoes = /obj/item/clothing/shoes/laceup
	glasses = /obj/item/clothing/glasses/sunglasses/big
	headset = /obj/item/radio/headset/representative
	bowman = /obj/item/radio/headset/representative/alt
	double_headset = /obj/item/radio/headset/alt/double/command/representative
	wrist_radio = /obj/item/radio/headset/wrist/command/representative
	clipon_radio = /obj/item/radio/headset/wrist/clip/command/representative
	accessory = /obj/item/clothing/accessory/tie/corporate
	suit_accessory = /obj/item/clothing/accessory/pin/corporate

	backpack_contents = list(
		/obj/item/camera = 1,
		/obj/item/gun/energy/pistol = 1
	)

/obj/outfit/job/representative/post_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	if(H && !visualsOnly)
		send_representative_mission(H)
	return TRUE

/obj/outfit/job/representative/proc/send_representative_mission(var/mob/living/carbon/human/H)
	var/papertext

	papertext += "<hr><center><h2><b>Office Directives Notice</h2></b></FONT size><HR></center>"
	papertext += "<center><small>This document is confidential and may contain protected internal operation or personnel information. \
	Any unauthorised review, copying, sharing, or retention of this document may result in legal action. If you are not the \
	recipient, stop reading, inform the [name] Office, and destroy this document immediately.</small></center><hr>"
	papertext += "<b><font face='Courier New'>[name], the following directives have been issued to the [station_name()] Office:</font></b><br><ul>"

	papertext += "<li>[get_objectives(H, REPRESENTATIVE_MISSION_LOW)].</li>"
	if(prob(66))
		papertext += "<li>[get_objectives(H, REPRESENTATIVE_MISSION_MEDIUM)].</li>"
	if(prob(33))
		papertext += "<li>[get_objectives(H, REPRESENTATIVE_MISSION_HIGH)].</li>"

	papertext += "</ul><br><b><font face='Courier New'>Please report back if any directives are completed during your shift.</font></b><br>"

	var/obj/item/paper/P = new /obj/item/paper()
	P.name = "[name] - Directives"
	P.info = papertext

	//stamp the paper
	var/image/stampoverlay = image('icons/obj/bureaucracy.dmi')
	stampoverlay.icon_state = "paper_stamp-leland_stamp"
	if(!P.stamped)
		P.stamped = new
	P.stamped += /obj/item/stamp
	P.overlays += stampoverlay
	P.stamps += "<hr><i>This paper has been stamped as \"CONFIDENTIAL-SECRET\".</i>"

	P.update_icon()
	H.put_in_hands(P)

	return

/obj/outfit/job/representative/proc/get_objectives(var/mob/living/carbon/human/H, var/mission_level)
	var/rep_objectives

	for (var/datum/faction/faction in SSjobs.factions)
		if (faction.name == H.employer_faction)
			var/datum/faction/selected_faction = faction

			rep_objectives = selected_faction.get_corporate_objectives(mission_level, H)

	return rep_objectives

/datum/job/consular
	title = "Consular Officer"
	flag = CONSULAR
	departments = SIMPLEDEPT(DEPARTMENT_COMMAND_SUPPORT)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 2
	spawn_positions = 2
	supervisors = "your embassy"
	selection_color = "#6186cf"
	economic_modifier = 15

	alt_titles = list("Civil Service Functionaire", "Foreign Service Officer", "Party Representative", "Kreshwan")
	alt_citizenships = list(
		"Consular Officer" = list("Sol Alliance", "Coalition of Colonies", "Republic of Elyra", "Elyran Non-Citizen Person", "Eridani Federation", "Empire of Dominia", "Karszekani Moghes", "Nralakk Federation", "The Consortium of Hieroaetheria", "The Union of Gla'orr", "The Eternal Republic of The Ekane", "People's Republic of Adhomai", "Democratic People's Republic of Adhomai", "New Kingdom of Adhomai", "Free Tajaran Council", "Zo'ra Hive", "K'lax Hive", "C'thur Hive", "Undercover Lii'kenka", "None", "Golden Deep", "Ecclesiastical Authority of Axiom"),
		"Civil Service Functionaire" = list("Republic of Biesel"),
		"Foreign Service Officer" = list("Sol Alliance"),
		"Party Representative" = list("People's Republic of Adhomai"),
		"Kreshwan" = list("Karszekani Moghes")
	)

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 100,
		SPECIES_SKRELL_AXIORI = 100
	)

	job_access = list(/datum/access/horizon/consular::id)
	outfit = /obj/outfit/job/representative/consular
	blacklisted_species = list(SPECIES_VAURCA_BULWARK)

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_IMPAIRED

	blacklisted_citizenship = list(CITIZENSHIP_ERIDANI, CITIZENSHIP_ELYRA_NCP, CITIZENSHIP_NONE, CITIZENSHIP_FREE_COUNCIL)

	aide_job = "Diplomatic Aide"
	bodyguard_job = "Diplomatic Bodyguard"

/datum/job/consular/get_outfit(mob/living/carbon/human/H, alt_title = null)
	var/datum/citizenship/citizenship = SSrecords.citizenships[H.citizenship]
	if(citizenship)
		return citizenship.consular_outfit

/obj/outfit/job/representative/consular
	name = "Consular Officer"
	fax_department = "Consular's Office"
	jobtype = /datum/job/consular

	uniform = /obj/item/clothing/under/suit_jacket/navy
	head = null
	suit = null
	accessory = null
	suit_accessory = null
	backpack_contents = list(
		/obj/item/camera = 1,
		/obj/item/gun/energy/pistol = 1
	)
	implants = null

/obj/outfit/job/representative/consular/get_objectives(var/mob/living/carbon/human/H, var/mission_level)
	var/rep_objectives
	var/datum/citizenship/citizenship = SSrecords.citizenships[H.citizenship]
	if(citizenship)
		rep_objectives = citizenship.get_objectives(mission_level, H)
	return rep_objectives

/datum/job/consular/pre_spawn(mob/abstract/new_player/player)
	var/datum/citizenship/citizenship = SSrecords.citizenships[player.client.prefs.citizenship]
	LAZYDISTINCTADD(blacklisted_citizenship, citizenship.name)

/datum/job/consular/after_spawn(mob/living/carbon/human/H)
	var/datum/citizenship/citizenship = SSrecords.citizenships[H.citizenship]
	LAZYDISTINCTADD(blacklisted_citizenship, citizenship.name)
	add_verb(H, /mob/living/carbon/human/proc/summon_aide)
	add_verb(H, /mob/living/carbon/human/proc/summon_bodyguard)

/datum/job/consular/on_despawn(mob/living/carbon/human/H)
	var/datum/citizenship/citizenship = SSrecords.citizenships[H.citizenship]
	LAZYREMOVE(blacklisted_citizenship, citizenship.name)

	// Handle the removal of aide/bodyguard blacklists and the slot.
	var/datum/job/J = SSjobs.GetJob(aide_job)
	var/datum/job/J2 = SSjobs.GetJob(bodyguard_job)
	close_aide_slot(H, J)
	close_bodyguard_slot(H, J2)

/datum/job/consular/post_open_aide_slot(mob/living/carbon/human/representative, datum/job/aide)
	var/datum/citizenship/citizenship = SSrecords.citizenships[representative.citizenship]
	if(citizenship.linked_citizenship) //if there's a secondary citizenship that this one should allow - e.g zo'ra and biesel
		LAZYREMOVE(aide.blacklisted_citizenship, citizenship.linked_citizenship)
	else
		LAZYREMOVE(aide.blacklisted_citizenship, representative.citizenship)

/datum/job/consular/post_open_bodyguard_slot(mob/living/carbon/human/representative, datum/job/bodyguard)
	var/datum/citizenship/citizenship = SSrecords.citizenships[representative.citizenship]
	if(citizenship.linked_citizenship) //if there's a secondary citizenship that this one should allow - e.g zo'ra and biesel
		LAZYREMOVE(bodyguard.blacklisted_citizenship, citizenship.linked_citizenship)
	else
		LAZYREMOVE(bodyguard.blacklisted_citizenship, representative.citizenship)

/datum/job/consular/close_aide_slot(mob/living/carbon/human/representative, datum/job/aide)
	var/datum/citizenship/citizenship = SSrecords.citizenships[representative.citizenship]
	if(citizenship.linked_citizenship)
		LAZYDISTINCTADD(aide.blacklisted_citizenship, citizenship.linked_citizenship)
	else
		LAZYDISTINCTADD(aide.blacklisted_citizenship, representative.citizenship)

	if(aide.total_positions > 0)
		aide.total_positions--

/datum/job/consular/close_bodyguard_slot(mob/living/carbon/human/representative, datum/job/bodyguard)
	var/datum/citizenship/citizenship = SSrecords.citizenships[representative.citizenship]
	if(citizenship.linked_citizenship)
		LAZYDISTINCTADD(bodyguard.blacklisted_citizenship, citizenship.linked_citizenship)
	else
		LAZYDISTINCTADD(bodyguard.blacklisted_citizenship, representative.citizenship)

	if(bodyguard.total_positions > 0)
		bodyguard.total_positions--

/datum/job/diplomatic_aide
	title = "Diplomatic Aide"
	flag = CONSULAR_ASST
	departments = SIMPLEDEPT(DEPARTMENT_COMMAND_SUPPORT)
	department_flag = ENGSEC
	faction = "Station"
	total_positions = 0 //manually opened by consular
	spawn_positions = 0
	supervisors = "the Consular Officer"
	selection_color = "#6186cf"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/consular::id)
	outfit = /obj/outfit/job/diplomatic_aide
	blacklisted_citizenship = ALL_CITIZENSHIPS //removed based on consular citizensihp
	check_citizenship_in_preferences = FALSE

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_IMPAIRED

	alt_titles = list("Civil Service Aide")
	alt_citizenships = list(
		"Diplomatic Aide" = list("Sol Alliance", "Coalition of Colonies", "Republic of Elyra", "Elyran Non-Citizen Person", "Eridani Federation", "Empire of Dominia", "Karszekani Moghes", "Nralakk Federation", "The Consortium of Hieroaetheria", "The Union of Gla'orr", "The Eternal Republic of The Ekane", "People's Republic of Adhomai", "Democratic People's Republic of Adhomai", "New Kingdom of Adhomai", "Free Tajaran Council", "Zo'ra Hive", "K'lax Hive", "C'thur Hive", "Undercover Lii'kenka", "None", "Golden Deep", "Ecclesiastical Authority of Axiom"),
		"Civil Service Aide" = list("Republic of Biesel")
	)

/datum/job/diplomatic_aide/get_outfit(mob/living/carbon/human/H, alt_title = null)
	var/datum/citizenship/citizenship = SSrecords.citizenships[H.citizenship]
	if(citizenship)
		return citizenship.assistant_outfit

/obj/outfit/job/diplomatic_aide
	name = "Diplomatic Aide"
	jobtype = /datum/job/diplomatic_aide

	uniform = /obj/item/clothing/under/suit_jacket/navy
	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/lawyer
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/lawyer
	tablet = /obj/item/modular_computer/handheld/preset/civilian/lawyer
	shoes = /obj/item/clothing/shoes/laceup
	glasses = /obj/item/clothing/glasses/sunglasses/big
	headset = /obj/item/radio/headset/representative
	bowman = /obj/item/radio/headset/representative/alt
	double_headset = /obj/item/radio/headset/alt/double/command/representative
	wrist_radio = /obj/item/radio/headset/wrist/command/representative
	clipon_radio = /obj/item/radio/headset/wrist/clip/command/representative

/datum/job/diplomatic_aide/after_spawn(mob/living/carbon/human/H)
	LAZYDISTINCTADD(blacklisted_citizenship, H.citizenship)

/datum/job/diplomatic_bodyguard
	title = "Diplomatic Bodyguard"
	flag = DIPLOMAT_GUARD
	departments = SIMPLEDEPT(DEPARTMENT_COMMAND_SUPPORT)
	department_flag = ENGSEC
	faction = "Station"
	total_positions = 0 //manually opened by consular
	spawn_positions = 0
	supervisors = "the Consular Officer"
	selection_color = "#6186cf"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/consular::id)
	outfit = /obj/outfit/job/diplomatic_bodyguard
	blacklisted_citizenship = ALL_CITIZENSHIPS //removed based on consular citizensihp
	check_citizenship_in_preferences = FALSE

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	alt_titles = list("Civil Service Bodyguard")
	alt_citizenships = list(
		"Diplomatic Bodyguard" = list("Sol Alliance", "Coalition of Colonies", "Republic of Elyra", "Elyran Non-Citizen Person", "Eridani Federation", "Empire of Dominia", "Karszekani Moghes", "Nralakk Federation", "The Consortium of Hieroaetheria", "The Union of Gla'orr", "The Eternal Republic of The Ekane", "People's Republic of Adhomai", "Democratic People's Republic of Adhomai", "New Kingdom of Adhomai", "Free Tajaran Council", "Zo'ra Hive", "K'lax Hive", "C'thur Hive", "Undercover Lii'kenka", "None", "Golden Deep", "Ecclesiastical Authority of Axiom"),
		"Civil Service Bodyguard" = list("Republic of Biesel")
	)

/datum/job/diplomatic_bodyguard/get_outfit(mob/living/carbon/human/H, alt_title = null)
	var/datum/citizenship/citizenship = SSrecords.citizenships[H.citizenship]
	if(citizenship)
		return citizenship.bodyguard_outfit

/obj/outfit/job/diplomatic_bodyguard
	name = "Diplomatic Bodyguard"
	jobtype = /datum/job/diplomatic_bodyguard

	uniform = /obj/item/clothing/under/suit_jacket/navy
	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/lawyer
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/lawyer
	tablet = /obj/item/modular_computer/handheld/preset/civilian/lawyer
	shoes = /obj/item/clothing/shoes/laceup
	glasses = /obj/item/clothing/glasses/sunglasses/big
	headset = /obj/item/radio/headset/representative
	bowman = /obj/item/radio/headset/representative/alt
	double_headset = /obj/item/radio/headset/alt/double/command/representative
	wrist_radio = /obj/item/radio/headset/wrist/command/representative
	clipon_radio = /obj/item/radio/headset/wrist/clip/command/representative

/datum/job/diplomatic_bodyguard/after_spawn(mob/living/carbon/human/H)
	LAZYDISTINCTADD(blacklisted_citizenship, H.citizenship)

/datum/job/corporate_aide
	title = "Corporate Aide"
	flag = GLOB.DIPLOMAT_AIDE
	departments = SIMPLEDEPT(DEPARTMENT_COMMAND_SUPPORT)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 0 //manually opened by representative
	spawn_positions = 0
	supervisors = "the Corporate Representative"
	selection_color = "#6186cf"
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 18,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)

	job_access = list(/datum/access/horizon/lawyer::id)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)
	outfit = /obj/outfit/job/corporate_aide

	max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_IMPAIRED

/obj/outfit/job/corporate_aide
	name = "NanoTrasen Corporate Aide"
	jobtype = /datum/job/corporate_aide

	head = /obj/item/clothing/head/beret/corporate
	uniform = /obj/item/clothing/under/dressshirt
	suit = /obj/item/clothing/suit/storage/toggle/corp/nt
	pants = /obj/item/clothing/pants/black

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian/lawyer
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian/lawyer
	tablet = /obj/item/modular_computer/handheld/preset/civilian/lawyer
	shoes = /obj/item/clothing/shoes/laceup
	headset = /obj/item/radio/headset/representative
	bowman = /obj/item/radio/headset/representative/alt
	double_headset = /obj/item/radio/headset/alt/double/command/representative
	wrist_radio = /obj/item/radio/headset/wrist/command/representative
	clipon_radio = /obj/item/radio/headset/wrist/clip/command/representative
