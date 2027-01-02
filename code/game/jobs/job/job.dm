/datum/job
	/// The name of the job.
	var/title = "NOPE"

	/// Job access.
	var/list/job_access = list()
	/// Temporary access added to this job's ID during skeleton crew staffing.
	var/list/skeleton_access
	/// Parent job whose standard access this trainee receives during skeleton staffing.
	var/skeleton_parent_job
	/// Alternate title to parent job type for trainees with a specialty.
	var/list/skeleton_parent_jobs_by_title

	/// Bitflags for the job.
	var/flag = 0
	/// Used to tell which set of job bitflags to use to determine the actual job (since there are too many jobs to fit in a single bit flag)
	var/department_flag = 0
	/// Players will be allowed to spawn in as jobs that are set to "Station".
	var/faction = "None"

	/// How many players can be this job.
	var/total_positions = 0
	/// How many players can spawn in as this job.
	var/spawn_positions = 0
	/// How many players have this job.
	var/current_positions = 0

	/// Prefix for the introduction ("As [intro prefix] [title], you answer to...")
	var/intro_prefix = "a"
	/// Supervisors, who this person answers to directly.
	var/supervisors = null
	/// Selection screen color
	var/selection_color = "#5d6a67"
	/// List of departments this job is a part of. Keys are departments, values are a bit field that indicate special roles of that job within the department (like whether they are a head/supervisor of that department).
	var/list/departments = list()
	/// List of alternate titles, if any.
	var/list/alt_titles
	/// An assoc list of title -> list of accesses to add if the person has this title.
	var/list/title_accesses
	/// If you have use_age_restriction_for_jobs config option enabled and the database set up, this option will add a requirement for players to be at least minimal_player_age days old. (meaning they first signed in at least that many days before.)
	var/minimal_player_age = 0
	/// Age restriction, assoc list of species define -> age; if species isn't found, defaults to SPECIES_HUMAN entry.
	var/list/minimum_character_age = list(
		SPECIES_HUMAN = 17,
		SPECIES_SKRELL = 50,
		SPECIES_SKRELL_AXIORI = 50
	)
	/// Assoc list of alt titles to minimum character ages assoc lists (see above -- yes this is slightly awful)
	var/list/alt_ages = null
	/// Assoc list of alt titles (as strings) to a list of faction titles (as strings). Defines what alt title can belong to what faction. Remains Null if no restrictions in use.
	var/list/alt_factions = null
	/// Assoc list of alt titles (as strings) to a list of citizenships (as strings). Defines what alt title can belong to what citizenship. Remains Null if no restrictions in use.
	var/list/alt_citizenships = null

	/// If this job should use roundstart spawnpoints for latejoin (offstation jobs etc)
	var/latejoin_at_spawnpoints = FALSE

	/// Does this job type come with a station account?
	var/account_allowed = TRUE
	/// Does this account appear on account terminals?
	var/public_account = TRUE
	/// If set to anything else, the initial account balance will be set to this instead.
	var/initial_funds_override = 0
	/// With how much does this job modify the initial account amount?
	var/economic_modifier = 2
	/// Do we announce/make records for people who spawn on this job?
	var/create_record = TRUE

	/// The outfit of the job.
	var/obj/outfit/outfit = null
	/// A list of special outfits for the alt titles list("alttitle" = /obj/outfit)
	var/list/alt_outfits = null
	/// A blacklist of species that can't be this job.
	var/list/blacklisted_species = null
	/// A blacklist of citizenships that can't be this job.
	var/list/blacklisted_citizenship = list()
	/// Whether the citizenship blacklist should prevent selecting this job in character setup.
	var/check_citizenship_in_preferences = TRUE
	/// Highest permitted severity in each independent disability category.
	var/max_mobility_impairment = JOB_MOBILITY_HEAVILY_IMPAIRED
	var/max_eyesight_impairment = JOB_EYESIGHT_BLIND
	var/max_speech_impairment = JOB_SPEECH_MUTE
	var/max_hearing_impairment = JOB_HEARING_IMPAIRED
	var/max_limb_impairment = JOB_LIMBS_IMPAIRED // Maximum impairment for most Horizon jobs
	/// Alternate titles can override individual categories. Omitted categories inherit the job's limits.
	/// Keys are "mobility", "eyesight", "speech", "hearing", and "limbs". Bilateral loss requires permission on the base job.
	var/list/alt_disability_limits

	/// The job name of the aide and bodyguard slots. Used for consulars and representatives.
	var/aide_job
	var/bodyguard_job

	/**
	 * Associated list of /singleton/skill/skill_name = skill_level that this job requires.
	 * This should only be used for skills that have "Mechanical Hard Requirements"
	 * EG: Surgery is literally impossible without the skill,
	 * Thus a surgeon would be actually unplayable if they lacked it.
	 * This is only intended to prevent situations where a player forgets to set a skill a job NEEDS
	 * And then tries to join a round as a surgeon who can't do surgery.
	 *
	 * If a skill is "hard required" but later gets reworked to only have "soft requirements"
	 * Then every job listing it should have the requirement removed.
	 */
	var/alist/skill_requirements = alist()
	/// Whether this job grants TRAIT_CAN_PILOT_SHIPS on spawn (Command jobs grant it automatically).
	var/can_pilot_ships = FALSE

//Only override this proc
/datum/job/proc/pre_spawn(mob/abstract/new_player/player)
	return

/datum/job/proc/after_spawn(mob/living/carbon/human/H)
	if(H && ((DEPARTMENT_COMMAND in departments) || can_pilot_ships))
		ADD_TRAIT(H, TRAIT_CAN_PILOT_SHIPS, ROUNDSTART_TRAIT)

/datum/job/proc/on_despawn(mob/living/carbon/human/H)
	return

/datum/job/proc/announce(mob/living/carbon/human/H)

/datum/job/proc/get_outfit(mob/living/carbon/human/H, alt_title=null)
	//Check if we have a speical outfit for that alt title
	alt_title = H?.mind?.role_alt_title || alt_title

	if (H?.mind?.selected_faction?.titles_to_loadout)
		if (alt_title && H.mind.selected_faction.titles_to_loadout[alt_title])
			return H.mind.selected_faction.titles_to_loadout[alt_title]
		else if (H.mind.selected_faction.titles_to_loadout[H.job])
			return H.mind.selected_faction.titles_to_loadout[H.job]

	if (alt_title && LAZYACCESS(alt_outfits, alt_title))
		return alt_outfits[alt_title]

	if (alt_outfits && alt_outfits[H.job])
		return alt_outfits[H.job]
	else if (outfit)
		return outfit

/datum/job/proc/pre_equip(mob/living/carbon/human/H, visualsOnly = FALSE, alt_title = null)
	if(!H)
		return 0

	H.species.before_equip(H, visualsOnly, src)
	H.preEquipOutfit(get_outfit(H, alt_title), visualsOnly)

/datum/job/proc/equip(mob/living/carbon/human/H, visualsOnly = FALSE, announce = TRUE, alt_title = null, obj/outfit/outfit_override)
	if(!H)
		return 0

	H.equipOutfit(istype(outfit_override) ? outfit_override : get_outfit(H, alt_title), visualsOnly)

	H.species.after_equip(H, visualsOnly, src)

	if(!visualsOnly && announce)
		announce(H)

/datum/job/proc/setup_account(var/mob/living/carbon/human/H)
	if(!account_allowed || (H.mind && H.mind.initial_account))
		return

	var/econ_status = 1
	if(H.client)
		switch(H.client.prefs.economic_status)
			if(ECONOMICALLY_WEALTHY)		econ_status = 1.30
			if(ECONOMICALLY_WELLOFF)		econ_status = 1.15
			if(ECONOMICALLY_AVERAGE)		econ_status = 1
			if(ECONOMICALLY_UNDERPAID)		econ_status = 0.75
			if(ECONOMICALLY_POOR)			econ_status = 0.50
			if(ECONOMICALLY_DESTITUTE)		econ_status = 0.25
			if(ECONOMICALLY_RUINED)			econ_status = 0.01
			if(ECONOMICALLY_BANKRUPT)		econ_status = 0
			if(ECONOMICALLY_DEBT_MINOR)		econ_status = -0.05
			if(ECONOMICALLY_DEBT_MODERATE)	econ_status = -0.25
			if(ECONOMICALLY_DEBT_MAJOR)		econ_status = -0.50

	//give them an account in the station database
	var/species_modifier = (H.species ? H.species.economic_modifier : null)
	if (!species_modifier)
		var/datum/species/human_species = GLOB.all_species[SPECIES_HUMAN]
		species_modifier = human_species.economic_modifier

	var/money_amount = initial_funds_override ? initial_funds_override : (rand(5,10) + rand(5, 10)) * econ_status * economic_modifier * species_modifier + (rand(0,99) / 100)
	var/starting_funds_location = H.client ? H.client.prefs.starting_funds_location : STARTING_FUNDS_BANK_ACCOUNT
	if(starting_funds_location == STARTING_FUNDS_CHARGE_CARD && !((H.client?.prefs.economic_status) in list(ECONOMICALLY_WEALTHY, ECONOMICALLY_WELLOFF)))
		starting_funds_location = STARTING_FUNDS_BANK_ACCOUNT
	var/physical_money_amount
	if(money_amount > 0)
		switch(starting_funds_location)
			if(STARTING_FUNDS_CASH)
				physical_money_amount = round(min(money_amount / 2, STARTING_FUNDS_CASH_CAP), 0.01)
			if(STARTING_FUNDS_CHARGE_CARD)
				physical_money_amount = round(min(money_amount / 2, STARTING_FUNDS_CHARGE_CARD_CAP), 0.01)
	var/account_balance = money_amount
	if(!isnull(physical_money_amount))
		account_balance -= physical_money_amount
	var/datum/money_account/account = SSeconomy.create_and_assign_account(H, null, account_balance, public_account)
	to_chat(H, SPAN_BOLD(SPAN_NOTICE("Your account number is: [account.account_number], your account pin is: [account.remote_access_pin]")))

	return physical_money_amount

/datum/job/proc/equip_starting_funds(var/mob/living/carbon/human/H, var/money_amount)
	var/obj/item/spacecash/physical_funds
	switch(H.client?.prefs.starting_funds_location)
		if(STARTING_FUNDS_CASH)
			var/obj/item/spacecash/bundle/cash_bundle = new(H)
			cash_bundle.worth = money_amount
			cash_bundle.update_icon()
			physical_funds = cash_bundle
		if(STARTING_FUNDS_CHARGE_CARD)
			var/obj/item/spacecash/ewallet/charge_card = new(H)
			charge_card.worth = money_amount
			charge_card.owner_name = H.real_name
			physical_funds = charge_card

	if(physical_funds)
		H.equip_or_collect(physical_funds, slot_in_backpack_str)

// overrideable separately so AIs/borgs can have cardborg hats without unneccessary new()/del()
/datum/job/proc/equip_preview(mob/living/carbon/human/H, datum/preferences/prefs, var/alt_title, var/faction_override, datum/callback/equip_loadout)
	var/obj/outfit/outfit_override
	if(faction_override)
		var/faction = SSjobs.name_factions[faction_override]
		if(faction)
			var/datum/faction/F = faction
			if(!F.is_default)
				var/new_outfit = F.titles_to_loadout[title]
				if(ispath(new_outfit))
					var/obj/outfit/O = new new_outfit
					O.pre_equip(H, TRUE)
					outfit_override = O

	if(!outfit_override)
		pre_equip(H, TRUE)

	// Match spawning: radio/backpack, selected loadout, then the main job outfit.
	equip_loadout?.Invoke()
	var/obj/item/selected_head = H.head
	var/obj/item/selected_uniform = H.w_uniform
	var/obj/item/selected_suit = H.wear_suit
	. = equip(H, TRUE, FALSE, alt_title = alt_title, outfit_override = outfit_override)

	// Hide disabled job layers without removing the selected loadout or custom items.

	var/equip_preview_mob = prefs.equip_preview_mob

	if(!(equip_preview_mob & EQUIP_PREVIEW_JOB_HAT) && H.head != selected_head)
		QDEL_NULL(H.head)

	if(!(equip_preview_mob & EQUIP_PREVIEW_JOB_UNIFORM) && H.w_uniform != selected_uniform)
		QDEL_NULL(H.w_uniform)

	if(!(equip_preview_mob & EQUIP_PREVIEW_JOB_SUIT) && H.wear_suit != selected_suit)
		QDEL_NULL(H.wear_suit)

/datum/job/proc/get_skeleton_access(list/permanent_access, selected_title = title)
	var/list/temporary_access = skeleton_access ? skeleton_access - permanent_access : null

	var/parent_type = LAZYACCESS(skeleton_parent_jobs_by_title, selected_title) || skeleton_parent_job
	var/datum/job/parent_job = SSjobs.GetJobType(parent_type)
	if(parent_job)
		var/list/parent_access = parent_job.get_access(parent_job.title)
		for(var/access_id in parent_access - permanent_access)
			LAZYDISTINCTADD(temporary_access, access_id)
	return temporary_access

/datum/job/proc/get_access(selected_title)
	SHOULD_NOT_SLEEP(TRUE)

	. = job_access.Copy()

	if (LAZYLEN(title_accesses) && title_accesses[selected_title])
		. += title_accesses[selected_title]

/// Returns the first restriction that applies to the character's saved preferences.
/datum/job/proc/get_disability_restriction(datum/preferences/prefs, selected_title = prefs.GetPlayerAltTitle(src))
	var/mobility = JOB_MOBILITY_UNIMPAIRED
	// Nearsighted characters receive prescription eyewear in EquipRank().
	var/eyesight = JOB_EYESIGHT_PERFECT
	var/speech = JOB_SPEECH_MINIMAL_IMPEDIMENT
	var/hearing = JOB_HEARING_HEALTHY
	var/limbs = JOB_LIMBS_UNIMPAIRED
	var/list/organs = prefs.organ_data
	if(LAZYLEN(organs))
		if(organs[BP_L_LEG] == ORGAN_PREF_AMPUTATED || organs[BP_R_LEG] == ORGAN_PREF_AMPUTATED || organs[BP_L_FOOT] == ORGAN_PREF_AMPUTATED || organs[BP_R_FOOT] == ORGAN_PREF_AMPUTATED)
			mobility = JOB_MOBILITY_HEAVILY_IMPAIRED
		if(organs[BP_EYES] == ORGAN_PREF_REMOVED)
			eyesight = JOB_EYESIGHT_BLIND
		var/left_hand_missing = organs[BP_L_HAND] == ORGAN_PREF_AMPUTATED || organs[BP_L_ARM] == ORGAN_PREF_AMPUTATED
		var/right_hand_missing = organs[BP_R_HAND] == ORGAN_PREF_AMPUTATED || organs[BP_R_ARM] == ORGAN_PREF_AMPUTATED
		if(left_hand_missing && right_hand_missing)
			limbs = JOB_LIMBS_BILATERAL_LOSS
		else if(left_hand_missing || right_hand_missing)
			limbs = JOB_LIMBS_IMPAIRED

	for(var/quirk_type in prefs.quirks)
		var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
		if(istype(quirk, /singleton/quirk/broken))
			var/singleton/quirk/broken/fracture = quirk
			switch(fracture.affected_limb)
				if(BP_L_LEG, BP_R_LEG, BP_L_FOOT, BP_R_FOOT)
					mobility = max(mobility, JOB_MOBILITY_IMPAIRED)
				if(BP_L_ARM, BP_R_ARM, BP_L_HAND, BP_R_HAND)
					limbs = max(limbs, JOB_LIMBS_IMPAIRED)
		else if(istype(quirk, /singleton/quirk/deuteranopia) || istype(quirk, /singleton/quirk/protanopia) || istype(quirk, /singleton/quirk/tritanopia) || istype(quirk, /singleton/quirk/total_colorblind))
			eyesight = max(eyesight, JOB_EYESIGHT_FLAWED)
		else if(istype(quirk, /singleton/quirk/stutter))
			speech = JOB_SPEECH_IMPEDIMENT
		else if(istype(quirk, /singleton/quirk/deaf))
			if(!("hearing aid selection" in prefs.gear) && !("cochlear implant" in prefs.gear))
				hearing = JOB_HEARING_IMPAIRED

	var/list/limits = LAZYACCESS(alt_disability_limits, selected_title)
	if(mobility > (("mobility" in limits) ? limits["mobility"] : max_mobility_impairment))
		return "MOBILITY RESTRICTED"
	if(eyesight > (("eyesight" in limits) ? limits["eyesight"] : max_eyesight_impairment))
		return "EYESIGHT RESTRICTED"
	if(speech > (("speech" in limits) ? limits["speech"] : max_speech_impairment))
		return "SPEECH RESTRICTED"
	if(hearing > (("hearing" in limits) ? limits["hearing"] : max_hearing_impairment))
		return "HEARING RESTRICTED"
	var/limb_limit = ("limbs" in limits) ? limits["limbs"] : max_limb_impairment
	if(max_limb_impairment < JOB_LIMBS_BILATERAL_LOSS)
		limb_limit = min(limb_limit, JOB_LIMBS_IMPAIRED)
	if(limbs > limb_limit)
		return "UPPER LIMB RESTRICTED"
	return null

/datum/job/proc/get_total_positions()
	return total_positions

/datum/job/proc/get_spawn_positions()
	return spawn_positions

/datum/job/proc/is_position_available()
	var/total = get_total_positions()
	return (current_positions < total) || (total == -1)

/datum/job/proc/get_minimum_character_age(var/species)
	if(!species || !(species in minimum_character_age))
		species = SPECIES_HUMAN
	return minimum_character_age[species]

/datum/job/proc/get_alt_character_age(var/species, var/title)
	// call this w/o title to get the most minimum of alt ages, used in occupation.dm:/datum/category_item/player_setup_item/occupation/content
	if(!species)
		species = SPECIES_HUMAN
	var/min_alt_age
	if(!title)
		for(var/t in alt_ages)
			if(species in alt_ages[t])
				min_alt_age = min(min_alt_age, alt_ages[t][species])
			else
				min_alt_age = min(min_alt_age, alt_ages[t][SPECIES_HUMAN])
		return min_alt_age
	else if(title in alt_ages)
		return (species in alt_ages[title]) ? alt_ages[title][species] : alt_ages[title][SPECIES_HUMAN]

/datum/job/proc/fetch_age_restriction()
	if (!GLOB.config.age_restrictions_from_file)
		return

	if (GLOB.config.age_restrictions[lowertext(title)])
		minimal_player_age = GLOB.config.age_restrictions[lowertext(title)]
	else
		minimal_player_age = 0

/datum/job/proc/has_alt_title(var/mob/H, var/supplied_title, var/desired_title)
	return (supplied_title == desired_title) || (H.mind && H.mind.role_alt_title == desired_title)

/**
 * This is the proc responsible for actually opening the aide slot.
 * The `aide_job` on the job datum must be a valid, existing job. Blame the fact that we don't have job defines. Or singletons.
 */
/datum/job/proc/open_aide_slot(mob/living/carbon/human/representative)
	if(!aide_job)
		log_debug("Generic Open Aide Slot called without an aide job.")
		return FALSE

	if(!representative)
		log_debug("Generic Open Aide Slot called without a mob.")
		return FALSE

	var/confirm = tgui_alert(representative, "Are you sure you want to open an assistant slot? This can only be used once.", "Open Aide Slot", list("Yes", "No"))
	if(confirm != "Yes")
		return FALSE
	var/datum/job/J = SSjobs.GetJob(aide_job)

	// At this point, we add the relevant blacklists in the proc below.
	post_open_aide_slot(representative, J)

	// Now that the blacklists are applied, open the job.
	J.total_positions++
	to_chat(representative, SPAN_NOTICE("A slot for a [aide_job] has been opened."))
	return TRUE

/**
 * This proc is called when a job opens an aide slot. It MUST be called manually.
 * It is responsible for adding any relevant blacklists to the aide job datum.
 */
/datum/job/proc/post_open_aide_slot(mob/living/carbon/human/representative, datum/job/aide)
	return

/**
 * This proc is called when an aide slot is closed (cryoing or leaving the game).
 * It is responsible for cleaning up existing slots and wiping any applied blacklists to the aide's job datum.
 */
/datum/job/proc/close_aide_slot(mob/living/carbon/human/representative, datum/job/aide)
	return

/**
 * This is the verb you should give to a mob to allow it to summon an aide.
 */
/mob/living/carbon/human/proc/summon_aide()
	set name = "Open Aide Slot"
	set desc = "Allows an aide to join you as an assistant or companion."
	set category = "IC"

	var/datum/job/J = SSjobs.GetJob(job)
	if(J.open_aide_slot(src))
		remove_verb(src, /mob/living/carbon/human/proc/summon_aide)

/**
 * This is the proc responsible for actually opening the bodyguard slot.
 * The `bodyguard_job` on the job datum must be a valid, existing job. Blame the fact that we don't have job defines. Or singletons.
 */
/datum/job/proc/open_bodyguard_slot(mob/living/carbon/human/representative)
	if(!bodyguard_job)
		log_debug("Generic Open Bodyguard Slot called without an bodyguard job.")
		return FALSE

	if(!representative)
		log_debug("Generic Open Bodyguard Slot called without a mob.")
		return FALSE

	var/confirm = tgui_alert(representative, "Are you sure you want to open a bodyguard slot? This can only be used once.", "Open Bodyguard Slot", list("Yes", "No"))
	if(confirm != "Yes")
		return FALSE
	var/datum/job/J = SSjobs.GetJob(bodyguard_job)

	// At this point, we add the relevant blacklists in the proc below.
	post_open_bodyguard_slot(representative, J)

	// Now that the blacklists are applied, open the job.
	J.total_positions++
	to_chat(representative, SPAN_NOTICE("A slot for a [bodyguard_job] has been opened."))
	return TRUE

/**
 * This proc is called when a job opens a bodyguard slot. It MUST be called manually.
 * It is responsible for adding any relevant blacklists to the bodyguard job datum.
 */
/datum/job/proc/post_open_bodyguard_slot(mob/living/carbon/human/representative, datum/job/bodyguard)
	return

/**
 * This proc is called when a bodyguard slot is closed (cryoing or leaving the game).
 * It is responsible for cleaning up existing slots and wiping any applied blacklists to the bodyguard's job datum.
 */
/datum/job/proc/close_bodyguard_slot(mob/living/carbon/human/representative, datum/job/bodyguard)
	return

/**
 * This is the verb you should give to a mob to allow it to summon an bodyguard.
 */
/mob/living/carbon/human/proc/summon_bodyguard()
	set name = "Open Bodyguard Slot"
	set desc = "Allows a bodyguard to join you to help protect you."
	set category = "IC"

	var/datum/job/J = SSjobs.GetJob(job)
	if(J.open_bodyguard_slot(src))
		remove_verb(src, /mob/living/carbon/human/proc/summon_bodyguard)


/obj/outfit/job
	name = "Standard Gear"
	var/base_name = null
	collect_not_del = FALSE

	var/allow_loadout = TRUE
	allow_backbag_choice = TRUE
	allow_pda_choice = TRUE
	allow_headset_choice = TRUE
	var/jobtype = null

	uniform = /obj/item/clothing/under/color/grey
	id = /obj/item/card/id
	back = /obj/item/storage/backpack
	shoes = /obj/item/clothing/shoes/sneakers/black

	headset = /obj/item/radio/headset
	bowman = /obj/item/radio/headset/alt
	double_headset = /obj/item/radio/headset/alt/double
	wrist_radio = /obj/item/radio/headset/wrist
	clipon_radio = /obj/item/radio/headset/wrist/clip

	tab_pda = /obj/item/modular_computer/handheld/pda/civilian
	wristbound = /obj/item/modular_computer/handheld/wristbound/preset/pda/civilian
	tablet = /obj/item/modular_computer/handheld/preset/civilian

	var/box = /obj/item/storage/box/survival

/obj/outfit/job/equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	back = null //Nulling the backpack here, since we already equipped the backpack in pre_equip
	if(box)
		var/spawnbox = box
		backpack_contents.Insert(1, spawnbox) // Box always takes a first slot in backpack
		backpack_contents[spawnbox] = 1
	. = ..()

/obj/outfit/job/post_equip(mob/living/carbon/human/H, visualsOnly = FALSE)
	. = ..()

/obj/outfit/job/imprint_idcard(mob/living/carbon/human/H, obj/item/card/id/C)
	. = ..()
	if(istype(C))
		var/datum/job/job = SSjobs.GetJobType(jobtype) || SSjobs.GetJob(H.job)
		C.skeleton_access = job?.get_skeleton_access(C.access, get_id_assignment(H, TRUE))

/obj/outfit/job/get_id_access(mob/living/carbon/human/H)
	var/datum/job/J = SSjobs.GetJobType(jobtype)
	if(!J)
		J = SSjobs.GetJob(H.job)
	if(!J)
		return ..()
	return J.get_access(get_id_assignment(H, TRUE))

/obj/outfit/job/get_id_rank(mob/living/carbon/human/H)
	var/datum/job/J = SSjobs.GetJobType(jobtype)
	if(!J)
		J = SSjobs.GetJob(H.job)
	if(!J)
		return ..()
	return J.title
