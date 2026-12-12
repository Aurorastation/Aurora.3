GLOBAL_DATUM_INIT(captain_announcement, /datum/announcement/minor, new(do_newscast = TRUE))

/datum/job/captain
	title = "Captain"
	flag = CAPTAIN
	departments = list(DEPARTMENT_COMMAND = JOBROLE_SUPERVISOR)
	department_flag = ENGSEC
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	intro_prefix = "the"
	supervisors = "company officials and Corporate Regulations"
	selection_color = "#114dc1"
	job_access = list() 	//See get_access()
	minimal_player_age = 14
	economic_modifier = 20

	minimum_character_age = list(
		SPECIES_HUMAN = 35,
		SPECIES_SKRELL = 100,
		SPECIES_SKRELL_AXIORI = 100
	)

	outfit = /obj/outfit/job/captain

	blacklisted_species = list(SPECIES_TAJARA, SPECIES_TAJARA_MSAI, SPECIES_TAJARA_ZHAN, SPECIES_UNATHI, SPECIES_UNATHI_URAWANI, SPECIES_UNATHI_ZIRALIXI, SPECIES_DIONA, SPECIES_IPC, SPECIES_IPC_G1, SPECIES_IPC_G2, SPECIES_IPC_XION, SPECIES_IPC_ZENGHU, SPECIES_IPC_BISHOP, SPECIES_IPC_SHELL, SPECIES_VAURCA_WORKER, SPECIES_VAURCA_WARRIOR, SPECIES_VAURCA_ATTENDANT, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER, SPECIES_DIONA, SPECIES_DIONA_COEUS)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/pilot_spacecraft = SKILL_LEVEL_TRAINED
	)

/obj/outfit/job/captain
	name = "Captain"
	jobtype = /datum/job/captain

	uniform = /obj/item/clothing/under/scc_captain
	shoes = /obj/item/clothing/shoes/laceup/brown
	head = /obj/item/clothing/head/caphat
	glasses = /obj/item/clothing/glasses/sunglasses
	id = /obj/item/card/id/scc/gold/captain

	headset = /obj/item/radio/headset/heads/captain
	bowman = /obj/item/radio/headset/heads/captain/alt
	double_headset = /obj/item/radio/headset/alt/double/captain
	wrist_radio = /obj/item/radio/headset/wrist/captain
	clipon_radio = /obj/item/radio/headset/wrist/clip/captain

	tab_pda = /obj/item/modular_computer/handheld/pda/command/captain
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/command/captain
	tablet = /obj/item/modular_computer/handheld/preset/command/captain

	backpack_contents = list(
		/obj/item/storage/box/ids = 1
	)

	implants = list(
		/obj/item/implant/mindshield
	)

	backpack = /obj/item/storage/backpack/captain
	satchel = /obj/item/storage/backpack/satchel/cap
	dufflebag = /obj/item/storage/backpack/duffel/cap
	messengerbag = /obj/item/storage/backpack/messenger/com

/obj/outfit/job/captain/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()
	if(H && H.w_uniform)
		var/obj/item/clothing/under/U = H.w_uniform
		var/obj/item/clothing/accessory/medal/gold/captain/medal = new()
		U.attach_accessory(null, medal)

	if(SSticker.mode)
		if(MODE_REVOLUTIONARY in SSticker.mode.antag_tags)
			to_chat(H, FONT_HUGE(SPAN_DANGER("You are a Captain in a Revolution round!")))
			to_chat(H, FONT_LARGE(SPAN_BOLD("Remember that you are supposed to comply with all orders from SCC Command. Although you may not spawn as a Loyalist, you are the person on the ship that is most beholden to Central Command orders.")))
			to_chat(H, FONT_LARGE(SPAN_BOLD("This is both due to your status in the hierarchy of the SCC, and also to allow the gamemode as a whole to work. Only very extreme factors may justify you not joining the Loyalists. [SPAN_DANGER("If this is the case, confirm it with admins via adminhelp first!")]")))

	return TRUE

/datum/job/captain/get_access()
	return get_all_station_access()

/datum/job/captain/announce(mob/living/carbon/human/H)
	. = ..()
	GLOB.captain_announcement.Announce("All hands, Captain [H.real_name] on deck!")
	callHook("captain_spawned", list(H))

/datum/job/xo
	title = "Executive Officer"
	flag = XO
	departments = list(DEPARTMENT_SERVICE = JOBROLE_SUPERVISOR, DEPARTMENT_COMMAND)
	department_flag = SERVICE
	faction = "Station"
	total_positions = 1
	spawn_positions = 1
	intro_prefix = "the"
	supervisors = "the captain"
	selection_color = "#1e59c9"
	minimal_player_age = 10
	economic_modifier = 10

	minimum_character_age = list(
		SPECIES_HUMAN = 30,
		SPECIES_SKRELL = 80,
		SPECIES_SKRELL_AXIORI = 80
	)

	outfit = /obj/outfit/job/xo

	job_access = list(
		/datum/access/horizon/sec_doors::id, /datum/access/horizon/medical::id, /datum/access/horizon/ship_weapons::id, /datum/access/horizon/engine::id, /datum/access/horizon/change_ids::id, /datum/access/horizon/eva::id, /datum/access/horizon/heads::id, /datum/access/horizon/all_personal_lockers::id,
		/datum/access/horizon/maint_tunnels::id, /datum/access/horizon/bar::id, /datum/access/horizon/janitor::id, /datum/access/horizon/construction::id, /datum/access/horizon/crematorium::id, /datum/access/horizon/galley::id, /datum/access/horizon/hydroponics::id, /datum/access/horizon/chapel_office::id,
		/datum/access/horizon/library::id, /datum/access/horizon/research::id, /datum/access/horizon/mining::id, /datum/access/horizon/mailsorting::id, /datum/access/horizon/janitor::id, /datum/access/horizon/hop::id, /datum/access/horizon/RC_announce::id, /datum/access/horizon/keycard_auth::id, /datum/access/horizon/gateway::id,
		/datum/access/horizon/weapons::id, /datum/access/horizon/journalist::id, /datum/access/horizon/bridge_crew::id, /datum/access/horizon/intrepid::id, /datum/access/horizon/spark::id, /datum/access/horizon/quark::id, /datum/access/horizon/canary::id, /datum/access/horizon/teleporter::id, /datum/access/horizon/external_airlocks
	)

	blacklisted_species = list(SPECIES_TAJARA_ZHAN, SPECIES_VAURCA_WORKER, SPECIES_VAURCA_WARRIOR, SPECIES_VAURCA_ATTENDANT, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_IMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/pilot_spacecraft = SKILL_LEVEL_PROFESSIONAL
	)

/obj/outfit/job/xo
	name = "Executive Officer"
	jobtype = /datum/job/xo

	head = /obj/item/clothing/head/caphat/xo
	uniform = /obj/item/clothing/under/rank/xo
	shoes = /obj/item/clothing/shoes/laceup/brown
	id = /obj/item/card/id/scc/silver

	headset = /obj/item/radio/headset/heads/xo
	bowman = /obj/item/radio/headset/heads/xo/alt
	double_headset = /obj/item/radio/headset/alt/double/xo
	wrist_radio = /obj/item/radio/headset/wrist/xo
	clipon_radio = /obj/item/radio/headset/wrist/clip/xo

	tab_pda = /obj/item/modular_computer/handheld/pda/command/xo
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/command/xo
	tablet = /obj/item/modular_computer/handheld/preset/command/xo

	backpack_contents = list(
		/obj/item/storage/box/ids = 1
	)

	messengerbag = /obj/item/storage/backpack/messenger/com

/datum/job/bridge_crew
	title = "Bridge Crew"
	flag = BRIDGE_CREW
	departments = SIMPLEDEPT(DEPARTMENT_COMMAND_SUPPORT)
	department_flag = ENGSEC
	faction = "Station"
	total_positions = 3
	spawn_positions = 3
	intro_prefix = "the"
	supervisors = "the executive officer and the captain"
	selection_color = "#2b5bb5"
	minimal_player_age = 20
	economic_modifier = 5

	minimum_character_age = list(
		SPECIES_HUMAN = 25,
		SPECIES_SKRELL = 55,
		SPECIES_SKRELL_AXIORI = 55
	)

	outfit = /obj/outfit/job/bridge_crew

	job_access = list(
		/datum/access/horizon/heads::id, /datum/access/horizon/eva::id, /datum/access/horizon/gateway::id, /datum/access/horizon/weapons::id, /datum/access/horizon/bridge_crew::id, /datum/access/horizon/intrepid::id, /datum/access/horizon/intrepid::id, /datum/access/horizon/spark::id, /datum/access/horizon/quark::id, /datum/access/horizon/canary::id,
		/datum/access/horizon/teleporter::id, /datum/access/horizon/external_airlocks::id
	)
	skeleton_access = list(/datum/access/horizon/maint_tunnels::id)

	blacklisted_species = list(SPECIES_TAJARA_ZHAN, SPECIES_VAURCA_WORKER, SPECIES_VAURCA_WARRIOR, SPECIES_VAURCA_ATTENDANT, SPECIES_VAURCA_BULWARK, SPECIES_VAURCA_BREEDER)

	max_mobility_impairment = JOB_MOBILITY_UNIMPAIRED
	max_eyesight_impairment = JOB_EYESIGHT_FLAWED
	max_speech_impairment = JOB_SPEECH_MINIMAL_IMPEDIMENT
	max_hearing_impairment = JOB_HEARING_HEALTHY
	max_limb_impairment = JOB_LIMBS_UNIMPAIRED

	skill_requirements = alist(
		/singleton/skill/pilot_spacecraft = SKILL_LEVEL_PROFESSIONAL
	)

/obj/outfit/job/bridge_crew
	name = "Bridge Crew"
	jobtype = /datum/job/bridge_crew

	head = /obj/item/clothing/head/caphat/bridge_crew
	uniform = /obj/item/clothing/under/rank/bridge_crew
	shoes = /obj/item/clothing/shoes/laceup
	id = /obj/item/card/id/scc/bridge

	headset = /obj/item/radio/headset/headset_com
	bowman = /obj/item/radio/headset/headset_com/alt
	double_headset = /obj/item/radio/headset/alt/double/command
	wrist_radio = /obj/item/radio/headset/wrist/command
	clipon_radio = /obj/item/radio/headset/wrist/clip/command
	messengerbag = /obj/item/storage/backpack/messenger/com

	tab_pda = /obj/item/modular_computer/handheld/pda/bridge
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/bridge
	tablet = /obj/item/modular_computer/handheld/preset/bridge

	species_shoes = list(
		SPECIES_UNATHI = /obj/item/clothing/shoes/winter/toeless,
		SPECIES_UNATHI_URAWANI = /obj/item/clothing/shoes/winter/toeless,
		SPECIES_UNATHI_ZIRALIXI = /obj/item/clothing/shoes/winter/toeless,
		SPECIES_TAJARA = /obj/item/clothing/shoes/laceup/tajara,
		SPECIES_TAJARA_MSAI = /obj/item/clothing/shoes/laceup/tajara
	)
