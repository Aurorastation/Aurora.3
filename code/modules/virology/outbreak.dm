/datum/controller/subsystem/processing/disease/proc/eligible_patients()
	var/list/candidates = list()
	for(var/mob/living/carbon/human/patient in GLOB.living_mob_list)
		if(!patient.client || !patient.can_have_virology_case() || patient.virology_case || !is_station_level(patient.z) || (patient.character_id in outbreak_characters))
			continue
		candidates["[patient.real_name] (#[patient.character_id])"] = patient
	return candidates

/datum/admin_secret_item/random_event/virology
	name = "Manage virology outbreak"
	warn_before_use = FALSE

/datum/admin_secret_item/random_event/virology/execute(mob/user)
	if(!..())
		return FALSE
	var/action = tgui_input_list(user, "Choose a virology action.", name, list(
		"Start outbreak", "Start chosen case for testing", "Add follow-up case", "Inspect active cases", "Stop outbreak", "Clear patient case"))
	if(!action)
		return FALSE
	switch(action)
		if("Inspect active cases")
			for(var/mob/living/carbon/human/patient in GLOB.living_mob_list)
				var/datum/virology_case/case = patient.virology_case
				if(case?.stage_at(virology_wall_time()))
					to_chat(user, SPAN_NOTICE("[patient.real_name] (#[patient.character_id]) — [case.illness.name], stage [case.stage_at(virology_wall_time())]."))
			to_chat(user, SPAN_NOTICE("Current outbreak: [SSdisease.outbreak_illness?.name || "none"]. Follow-up cases added: [SSdisease.outbreak_follow_ups]."))
			return TRUE
		if("Stop outbreak")
			if(SSdisease.outbreak_busy)
				to_chat(user, SPAN_WARNING("A case is being saved. Try again in a moment."))
				return FALSE
			SSdisease.outbreak_illness = null
			SSdisease.outbreak_follow_ups = 0
			SSdisease.outbreak_characters.Cut()
			log_and_message_admins("stopped the virology outbreak. Existing cases remain active.", user)
			return TRUE
		if("Clear patient case")
			var/list/patients = list()
			for(var/mob/living/carbon/human/patient in GLOB.living_mob_list)
				if(patient.virology_case)
					patients["[patient.real_name] (#[patient.character_id])"] = patient.virology_case
			if(!length(patients))
				to_chat(user, SPAN_NOTICE("There are no loaded cases to clear."))
				return FALSE
			var/selected_case = tgui_input_list(user, "Clear which patient case?", name, patients)
			if(!selected_case)
				return FALSE
			var/datum/virology_case/case = patients[selected_case]
			if(QDELETED(case) || !case.clear())
				to_chat(user, SPAN_WARNING("The case could not be cleared."))
				return FALSE
			log_and_message_admins("cleared the virology case for [selected_case].", user)
			return TRUE
	var/list/profiles = SSdisease.catalog()
	var/singleton/virology_illness/profile
	var/mob/living/carbon/human/target
	if(action == "Start chosen case for testing")
		var/illness_id = tgui_input_list(user, "Choose an illness from the full catalog.", name, profiles)
		if(!illness_id)
			return FALSE
		profile = profiles[illness_id]
		var/list/candidates = SSdisease.eligible_patients()
		if(!length(candidates))
			to_chat(user, SPAN_WARNING("There are no eligible Horizon crew characters."))
			return FALSE
		var/choice = tgui_input_list(user, "Choose the patient.", name, candidates)
		if(!choice)
			return FALSE
		target = candidates[choice]
	else if(action == "Start outbreak")
		if(!SSdisease.refresh_rotation() || !length(SSdisease.rotation_pool))
			to_chat(user, SPAN_WARNING("The illness rotation could not be loaded. Check the database and active map."))
			return FALSE
		profile = profiles[pick(SSdisease.rotation_pool)]
	else
		profile = SSdisease.outbreak_illness
	if(!profile)
		to_chat(user, SPAN_WARNING("No illness is available for this action."))
		return FALSE
	if(SSdisease.outbreak_busy)
		to_chat(user, SPAN_WARNING("Another outbreak action is in progress."))
		return FALSE
	if(action != "Add follow-up case" && SSdisease.outbreak_illness)
		to_chat(user, SPAN_WARNING("Stop the existing outbreak before starting another."))
		return FALSE
	if(action == "Add follow-up case" && SSdisease.outbreak_follow_ups >= profile.follow_up_limit)
		to_chat(user, SPAN_WARNING("This outbreak has no follow-up cases available."))
		return FALSE
	if(action == "Add follow-up case")
		var/list/contacts = SSdisease.eligible_patients()
		if(!length(contacts))
			to_chat(user, SPAN_WARNING("There are no eligible crew characters to screen."))
			return FALSE
		var/contact_choice = tgui_input_list(user, "Choose a recent contact identified during play.", name, contacts)
		if(!contact_choice || SSdisease.outbreak_busy || SSdisease.outbreak_illness != profile || SSdisease.outbreak_follow_ups >= profile.follow_up_limit)
			return FALSE
		target = contacts[contact_choice]
	if(!target)
		var/list/candidates = SSdisease.eligible_patients()
		if(!length(candidates))
			to_chat(user, SPAN_WARNING("There are no eligible Horizon crew characters."))
			return FALSE
		target = candidates[pick(candidates)]
	SSdisease.outbreak_busy = TRUE
	var/started = SSdisease.start_case(target, profile)
	SSdisease.outbreak_busy = FALSE
	if(!started)
		to_chat(user, SPAN_WARNING("The case could not be saved. Check the patient and database."))
		return FALSE
	if(action == "Add follow-up case")
		SSdisease.outbreak_follow_ups++
	SSdisease.outbreak_illness = profile
	SSdisease.outbreak_characters |= target.character_id
	log_and_message_admins("started a [profile.name] case for [target.real_name].", user)
	return TRUE
