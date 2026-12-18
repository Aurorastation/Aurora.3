#define NOBAN  0
#define AGEBAN 1
#define RANBAN 2

/datum/category_item/player_setup_item/antagonism/candidacy
	name = "Candidacy"
	sort_order = 1

/datum/category_item/player_setup_item/antagonism/candidacy/Destroy()
	GLOB.deferred_antag_preferences -= src
	return ..()

/datum/category_item/player_setup_item/antagonism/candidacy/load_character(var/savefile/S)
	S["be_special"]	>> pref.be_special_role

/datum/category_item/player_setup_item/antagonism/candidacy/save_character(var/savefile/S)
	S["be_special"]	<< pref.be_special_role

/datum/category_item/player_setup_item/antagonism/candidacy/gather_load_query()
	return list("ss13_characters" = list("vars" = list("be_special_role"), "args" = list("id")))

/datum/category_item/player_setup_item/antagonism/candidacy/gather_load_parameters()
	return list("id" = pref.current_character)

/datum/category_item/player_setup_item/antagonism/candidacy/gather_save_query()
	return list("ss13_characters" = list("be_special_role", "id" = 1, "ckey" = 1))

/datum/category_item/player_setup_item/antagonism/candidacy/gather_save_parameters()
	return list("be_special_role" = list2params(pref.be_special_role), "id" = pref.current_character, "ckey" = PREF_CLIENT_CKEY)

/datum/category_item/player_setup_item/antagonism/candidacy/sanitize_character(var/sql_load = 0)
	if (sql_load)
		if (istext(pref.be_special_role))
			pref.be_special_role = params2list(pref.be_special_role)

	if (!istype(pref.be_special_role))
		pref.be_special_role = list()

	// Login can load preferences before the antagonist registry is populated.
	if (!GLOB.antag_types_initialized)
		GLOB.deferred_antag_preferences |= src
		return

	var/list/valid_roles = valid_special_roles()
	for (var/role in pref.be_special_role)
		if (!(role in valid_roles))
			pref.be_special_role -= role

/datum/category_item/player_setup_item/antagonism/candidacy/ui_data(var/mob/user)
	var/list/fields = list()
	var/is_global_banned = jobban_isbanned(preference_mob(), "Antagonist")
	for(var/antag_type in GLOB.all_antag_types)
		var/datum/antagonist/antag = GLOB.all_antag_types[antag_type]
		if(antag.flags & ANTAG_NO_ROUNDSTART_SPAWN)
			continue
		var/list/field = list("label" = antag.role_text)
		var/ban_reason = jobban_isbanned(preference_mob(), antag.bantype)
		if(ban_reason == "AGE WHITELISTED")
			field["value"] = "Available in [player_old_enough_for_role(preference_mob(), antag.bantype)] days"
			field["note"] = "Age restricted"
		else if(is_global_banned || ban_reason)
			field["value"] = "Banned"
			field["href"] = "byond://?src=[REF(user.client)];view_jobban=[is_global_banned ? "Antagonist" : "[antag.bantype]"]"
		else if(establish_db_connection(GLOB.dbcon) && antag.required_age && antag.required_age > user.client?.player_age)
			field["value"] = "Account too young"
		else if(antag.role_type in pref.be_special_role)
			field["value"] = "Enabled"
			field["action"] = "del_special"
			field["action_value"] = antag.role_type
		else
			field["value"] = "Disabled"
			field["action"] = "add_special"
			field["action_value"] = antag.role_type
		fields += list(field)
	return list(
		"kind" = "form",
		"name" = name,
		"ref" = REF(src),
		"sections" = list(list("title" = "Special Role Availability", "description" = "Select a role to toggle round-start candidacy.", "fields" = fields))
	)

/datum/category_item/player_setup_item/antagonism/candidacy/OnTopic(var/href,var/list/href_list, var/mob/user)
	if(href_list["add_special"])
		if(!(href_list["add_special"] in valid_special_roles()))
			return TOPIC_HANDLED
		pref.be_special_role |= href_list["add_special"]
		return TOPIC_REFRESH

	if(href_list["del_special"])
		pref.be_special_role -= href_list["del_special"]
		return TOPIC_REFRESH

	return ..()

/datum/category_item/player_setup_item/antagonism/candidacy/proc/valid_special_roles()
	var/list/private_valid_special_roles = list()
	for(var/antag_type in GLOB.all_antag_types)
		var/datum/antagonist/antag = GLOB.all_antag_types[antag_type]
		private_valid_special_roles += antag.role_type

	return private_valid_special_roles

#undef AGEBAN
#undef RANBAN
#undef NOBAN
