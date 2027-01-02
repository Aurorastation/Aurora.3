/datum/category_item/player_setup_item/general/basic
	name = "Basic"
	sort_order = 1

/datum/category_item/player_setup_item/general/basic/load_character(var/savefile/S)
	S["real_name"]  >> pref.real_name
	S["gender"]     >> pref.gender
	S["pronouns"]   >> pref.pronouns
	S["age"]        >> pref.age
	S["birthdate"]  >> pref.birthdate
	S["species"]    >> pref.species
	S["height"]		>> pref.height
	S["spawnpoint"] >> pref.spawnpoint
	S["OOC_Notes"]  >> pref.metadata
	S["floating_chat_color"] >> pref.floating_chat_color
	S["speech_bubble_type"] >> pref.speech_bubble_type
	if(istype(GLOB.all_species[pref.species], /datum/species/machine))
		S["ipc_custom_model"] >> pref.machine_custom_model
		S["ipc_tag_status"] >> pref.machine_tag_status
		S["ipc_serial_number"] >> pref.machine_serial_number
		S["ipc_ownership_status"] >> pref.machine_ownership_status
	if(istype(GLOB.all_species[pref.species], /datum/species/machine/shell))
		S["hidden_shell_status"] >> pref.hidden_shell_status

/datum/category_item/player_setup_item/general/basic/save_character(var/savefile/S)
	S["real_name"]  << pref.real_name
	S["gender"]     << pref.gender
	S["pronouns"]   << pref.pronouns
	S["age"]        << pref.age
	S["birthdate"]  << pref.birthdate
	S["species"]    << pref.species
	S["height"]		<< pref.height
	S["spawnpoint"] << pref.spawnpoint
	S["OOC_Notes"]  << pref.metadata
	S["floating_chat_color"] << pref.floating_chat_color
	S["speech_bubble_type"] << pref.speech_bubble_type
	if(istype(GLOB.all_species[pref.species], /datum/species/machine))
		S["ipc_custom_model"] << pref.machine_custom_model
		S["ipc_tag_status"] << pref.machine_tag_status
		S["ipc_serial_number"] << pref.machine_serial_number
		S["ipc_ownership_status"] << pref.machine_ownership_status
	if(istype(GLOB.all_species[pref.species], /datum/species/machine/shell))
		S["hidden_shell_status"] << pref.hidden_shell_status

// if table_name and pref.var_name is different, then do it like
// "table_name" = "pref.var_name", as below
/datum/category_item/player_setup_item/general/basic/gather_load_query()
	return list(
		"ss13_characters" = list(
			"vars" = list(
				"name" = "real_name",
				"gender",
				"pronouns",
				"age",
				"birthdate",
				"metadata",
				"spawnpoint",
				"species",
				"height",
				"floating_chat_color",
				"speech_bubble_type"
			),
			"args" = list("id")
		),
		"ss13_characters_ipc_tags" = list(
			"vars" = list(
				"custom_model" = "machine_custom_model",
				"tag_status" = "machine_tag_status",
				"serial_number" = "machine_serial_number",
				"ownership_status" = "machine_ownership_status",
				"hidden_status" = "hidden_shell_status"
				),
			"args" = list("char_id")
		)
	)

// Generally, this doesn't USUALLY need changing
/datum/category_item/player_setup_item/general/basic/gather_load_parameters()
	return list(
			"id" = pref.current_character,
			"char_id" = pref.current_character
			)

// Only need to list the SQL table field names here
/datum/category_item/player_setup_item/general/basic/gather_save_query()
	return list(
		"ss13_characters" = list(
			"name",
			"gender",
			"pronouns",
			"age",
			"birthdate",
			"metadata",
			"spawnpoint",
			"species",
			"height",
			"floating_chat_color",
			"speech_bubble_type",
			"id" = 1,
			"ckey" = 1
		),
		"ss13_characters_ipc_tags" = list(
			"custom_model",
			"tag_status",
			"serial_number",
			"ownership_status",
			"hidden_status",
			"char_id" = 1 // = 1 signifies argument
		)
	)

/datum/category_item/player_setup_item/general/basic/gather_save_parameters()
	return list(
		"name" = pref.real_name,
		"gender" = pref.gender,
		"pronouns" = pref.pronouns,
		"age" = pref.age,
		"birthdate" = pref.birthdate,
		"metadata" = pref.metadata,
		"spawnpoint" = pref.spawnpoint,
		"species" = pref.species,
		"height" = pref.height,
		"custom_model" = pref.machine_custom_model,
		"tag_status" = pref.machine_tag_status,
		"serial_number" = pref.machine_serial_number,
		"ownership_status" = pref.machine_ownership_status,
		"hidden_status" = pref.hidden_shell_status,
		"id" = pref.current_character,
		"char_id" = pref.current_character,
		"floating_chat_color" = pref.floating_chat_color,
		"speech_bubble_type" = pref.speech_bubble_type,
		"ckey" = PREF_CLIENT_CKEY
	)

/datum/category_item/player_setup_item/general/basic/load_character_special(savefile/S)
	// Older saves can contain multiple HTML-encoding layers from repeated sanitization.
	pref.machine_custom_model = decode_legacy_machine_text(pref.machine_custom_model)
	pref.machine_serial_number = decode_legacy_machine_text(pref.machine_serial_number)
	pref.can_edit_name = TRUE
	pref.can_edit_ipc_tag = TRUE

	if (GLOB.config.sql_saves && pref.current_character)
		if (!establish_db_connection(GLOB.dbcon))
			return

		// Called /after/ loading and /before/ sanitization.
		// So we have pref.current_character. It's just in text format.
		var/DBQuery/query = GLOB.dbcon.NewQuery("SELECT DATEDIFF(NOW(), created_at) AS DiffDate FROM ss13_characters WHERE id = :id:")
		query.Execute(list("id" = text2num(pref.current_character)))

		if (query.NextRow())
			if (text2num(query.item[1]) > 5)
				pref.can_edit_name = FALSE
				if(GLOB.config.ipc_timelock_active)
					pref.can_edit_ipc_tag = FALSE
		else
			log_world("ERROR: SQL CHARACTER LOAD: Logic error, general/basic/load_character_special() didn't return any rows when it should have. Character ID: [pref.current_character].")

/// Decode legacy IPC preference values before enforcing their plain-text limits.
/datum/category_item/player_setup_item/general/basic/proc/decode_legacy_machine_text(text)
	if(!istext(text))
		return

	var/decoded_text = html_decode(text)
	while(decoded_text != text)
		text = decoded_text
		decoded_text = html_decode(text)
	return text

/datum/category_item/player_setup_item/general/basic/sanitize_character(sql_load = FALSE)
	if(!pref.species)
		pref.species = SPECIES_HUMAN
	var/is_in_playable_species = FALSE
	for(var/thing in GLOB.playable_species)
		if(pref.species in GLOB.playable_species[thing])
			is_in_playable_species = TRUE
	if(!is_in_playable_species)
		pref.species = SPECIES_HUMAN

	pref.age                = sanitize_integer(text2num(pref.age), pref.getMinAge(), pref.getMaxAge(), initial(pref.age))

	var/calculated_age = birthdate_to_age(pref.birthdate)
	if(isnull(calculated_age))
		pref.birthdate = birthdate_from_age(pref.age)
		calculated_age = birthdate_to_age(pref.birthdate)
		if(pref.client)
			to_chat(pref.client, SPAN_WARNING("Age couldn't be calculated, birthday has been reset!"))

	if(calculated_age > pref.getMaxAge())
		var/year_shift = calculated_age - pref.getMaxAge()
		var/shifted_birthdate = shift_birthdate_year(pref.birthdate, year_shift)
		if(shifted_birthdate)
			pref.birthdate = shifted_birthdate
			calculated_age = birthdate_to_age(pref.birthdate)

			var/client/C = pref.client
			if(C)
				to_chat(C, SPAN_WARNING("Your character exceeded the maximum age for their species. Their birth year has been moved forward to [display_birthdate(pref.birthdate)], keeping them at [calculated_age] years old."))

	pref.age                = sanitize_integer(calculated_age, pref.getMinAge(), pref.getMaxAge(), initial(pref.age))
	pref.gender             = sanitize_gender(pref.gender, pref.species)
	pref.pronouns           = sanitize_pronouns(pref.pronouns, pref.species, pref.gender)
	pref.real_name          = sanitize_name(pref.real_name, pref.species)
	if(!pref.real_name)
		pref.real_name      = random_name(pref.gender, pref.species)
	pref.spawnpoint         = sanitize_inlist(pref.spawnpoint, SSatlas.spawn_locations, initial(pref.spawnpoint))
	pref.machine_custom_model = copytext_char(trim(replace_characters(pref.machine_custom_model, list("\n" = " ", "\t" = " "))), 1, 21)
	pref.machine_serial_number = uppertext(copytext_char(trim(replace_characters(pref.machine_serial_number, list("\n" = " ", "\t" = " "))), 1, 21))
	pref.machine_tag_status = text2num(pref.machine_tag_status) // SQL queries return as text, so make this a num
	pref.hidden_shell_status = text2num(pref.hidden_shell_status) // this too
	pref.floating_chat_color = sanitize_hexcolor(pref.floating_chat_color, get_random_colour(0, 160, 230))
	var/datum/species/S = GLOB.all_species[pref.species]
	if(!pref.speech_bubble_type || !(pref.speech_bubble_type in S.possible_speech_bubble_types))
		if(istype(S))
			pref.speech_bubble_type = S.possible_speech_bubble_types[1]
		else
			pref.speech_bubble_type = "normal"

/datum/category_item/player_setup_item/general/basic/ui_data(var/mob/user)
	var/datum/species/S = GLOB.all_species[pref.species]
	var/list/fields = list()
	var/list/name_actions = list()
	if(pref.can_edit_name)
		name_actions += list(list("label" = "Randomize", "action" = "random_name", "icon" = "dice"))
	else
		name_actions += list(list("label" = "Why locked?", "action" = "namehelp", "icon" = "question"))
	fields += list(list(
		"label" = "Name",
		"value" = pref.real_name,
		"action" = pref.can_edit_name ? "rename" : null,
		"actions" = name_actions
	))
	fields += list(list("label" = "Sex", "value" = capitalize(lowertext(pref.gender)), "action" = "gender"))
	if(length(S.selectable_pronouns))
		fields += list(list("label" = "Pronouns", "value" = capitalize_first_letters(pref.pronouns), "action" = "pronouns"))
	fields += list(list("label" = "Age", "value" = pref.age, "action" = null)) //age is calcuated from birthdate, instead of being set directly.
	fields += list(list("label" = "Birthdate", "value" = display_birthdate(pref.birthdate), "action" = "birthdate"))
	fields += list(list("label" = "Height", "value" = pref.height, "action" = "height"))
	fields += list(list("label" = "Spawn Point", "value" = pref.spawnpoint, "action" = "spawnpoint"))
	fields += list(list("label" = "Floating Chat Color", "value" = pref.floating_chat_color, "color" = pref.floating_chat_color, "action" = "select_floating_chat_color"))
	fields += list(list("label" = "Speech Bubble Type", "value" = capitalize_first_letters(pref.speech_bubble_type), "action" = "speech_bubble_type"))
	if(istype(S, /datum/species/machine))
		fields += list(list("label" = "Custom Model", "value" = pref.machine_custom_model ? pref.machine_custom_model : "Not set", "action" = "custom_model"))
		fields += list(list(
			"label" = "Has Tag",
			"value" = pref.machine_tag_status ? "Yes" : "No",
			"action" = pref.can_edit_ipc_tag ? "ipc_tag" : null,
			"actions" = pref.can_edit_ipc_tag ? list() : list(list("label" = "Why locked?", "action" = "namehelp", "icon" = "question"))
		))
		if(pref.machine_tag_status)
			if(!pref.machine_serial_number)
				var/generated_serial = uppertext(dd_limittext(md5(pref.real_name), 12))
				pref.machine_serial_number = generated_serial
			fields += list(list(
				"label" = "Serial Number",
				"value" = pref.machine_serial_number,
				"action" = pref.can_edit_ipc_tag ? "serial_number" : null,
				"actions" = pref.can_edit_ipc_tag ? list(list("label" = "Generate", "action" = "generate_serial", "icon" = "rotate")) : list(list("label" = "Why locked?", "action" = "namehelp", "icon" = "question"))
			))
			fields += list(list(
				"label" = "Ownership Status",
				"value" = pref.machine_ownership_status,
				"action" = pref.can_edit_ipc_tag ? "ownership_status" : null,
				"actions" = pref.can_edit_ipc_tag ? list() : list(list("label" = "Why locked?", "action" = "namehelp", "icon" = "question"))
			))
		if(istype(S, /datum/species/machine/shell))
			fields += list(list("label" = "Shell Status", "value" = pref.hidden_shell_status ? "Hidden" : "Not Hidden", "action" = "hidden_status"))
	if(GLOB.config.allow_Metadata)
		fields += list(list(
			"label" = "OOC Notes",
			"value" = "Edit notes",
			"action" = "metadata",
			"actions" = list(list("label" = "Clear", "action" = "clear_metadata", "color" = "bad", "icon" = "trash"))
		))
	return list(
		"kind" = "form",
		"name" = name,
		"ref" = REF(src),
		"sections" = list(list("fields" = fields))
	)

/datum/category_item/player_setup_item/general/basic/OnTopic(var/href,var/list/href_list, var/mob/user)
	if(href_list["rename"])
		if (!pref.can_edit_name)
			tgui_alert(user, "You can no longer edit the name of your character.<br><br>If there is a legitimate need, please contact an administrator regarding the matter.")
			return TOPIC_NOACTION

		var/current_character = pref.current_character
		var/raw_name = input(user, "Choose your character's name:", "Character Name")  as text|null
		if(current_character != pref.current_character) //Without this, you can switch slots while the input menu is up to change your character's name past the grace period
			return
		if (!isnull(raw_name) && CanUseTopic(user))
			var/new_name = sanitize_name(raw_name, pref.species)
			if(new_name)
				if(new_name == pref.real_name)
					return TOPIC_NOACTION //If the name is the same do nothing
				if(GLOB.config.sql_saves)
					//Check if the player already has a character with the same name. (We dont have to account for the current char in that query, as that is already handled by the condition above)
					var/DBQuery/query = GLOB.dbcon.NewQuery("SELECT COUNT(*) FROM ss13_characters WHERE ckey = :ckey: and name = :char_name:")
					query.Execute(list("ckey" = user.client.ckey, "char_name" = new_name))
					query.NextRow()
					var/count = text2num(query.item[1])
					if(count > 0)
						to_chat(user, SPAN_WARNING("Invalid name. You have already used this name for another character. If you have deleted the character contact an admin to restore it."))
						return TOPIC_NOACTION

				pref.real_name = new_name
				return TOPIC_REFRESH
			else
				to_chat(user, SPAN_WARNING("Invalid name. Your name should be at least 2 and at most [MAX_NAME_LEN] characters long. It may only contain the characters A-Z, a-z, -, ' and ."))
				return TOPIC_NOACTION

	else if(href_list["namehelp"])
		tgui_alert(user, "Due to game mechanics, you are no longer able to edit this information for this character. The grace period offered is 5 days since the character's initial save.\n\nIf you have a need to change the character's information, or further questions regarding this policy, please contact an administrator.")
		return TOPIC_NOACTION

	else if(href_list["random_name"])
		if (!pref.can_edit_name)
			tgui_alert(user, "You can no longer edit the name of your character.\n\nIf there is a legitimate need, please contact an administrator regarding the matter.")
			return TOPIC_NOACTION

		pref.real_name = random_name(pref.gender, pref.species)
		return TOPIC_REFRESH

	else if(href_list["select_floating_chat_color"])
		var/new_fc_color = input(user, "Choose Floating Chat Color:", "Global Preference") as color|null
		if(new_fc_color && CanUseTopic(user))
			pref.floating_chat_color = new_fc_color
			var/mob/living/carbon/human/H = preference_mob()
			if(ishuman(H))
				H.langchat_color = pref.floating_chat_color
			return TOPIC_REFRESH

	else if(href_list["speech_bubble_type"])
		var/datum/species/S = GLOB.all_species[pref.species]
		pref.speech_bubble_type = next_in_list(pref.speech_bubble_type, S.possible_speech_bubble_types)
		return TOPIC_REFRESH

	else if(href_list["gender"])
		var/datum/species/S = GLOB.all_species[pref.species]
		pref.gender = next_in_list(pref.gender, GLOB.valid_player_genders & S.default_genders)
		pref.pronouns = pref.gender

		var/datum/category_item/player_setup_item/general/equipment/equipment_item = category.items[4]
		equipment_item.sanitize_character()	// sanitize equipment
		return TOPIC_REFRESH_UPDATE_PREVIEW

	else if(href_list["pronouns"])
		var/datum/species/S = GLOB.all_species[pref.species]
		var/selectable_pronouns = list() // this only exists to uppercase the first letters, otherwise it is uggo
		for(var/pronoun in S.selectable_pronouns)
			selectable_pronouns += capitalize_first_letters(pronoun)
		var/new_pronouns = input(usr, "Select how your characters will appear to others when examined.", "Pronoun Selection") as null|anything in selectable_pronouns
		if(!new_pronouns)
			return
		pref.pronouns = lowertext(new_pronouns)
		return TOPIC_REFRESH_UPDATE_PREVIEW

	else if(href_list["birthdate"])
		var/list/parsed_birthdate = parse_birthdate(pref.birthdate)
		var/current_year = parsed_birthdate ? parsed_birthdate["year"] : GLOB.game_year - pref.age
		var/current_month = parsed_birthdate ? parsed_birthdate["month"] : 1
		var/current_day = parsed_birthdate ? parsed_birthdate["day"] : 1

		var/minimum_birth_year = GLOB.game_year - pref.getMaxAge() - 1
		var/maximum_birth_year = GLOB.game_year - pref.getMinAge()

		var/new_year = tgui_input_number(user, "Choose your character's birth year:\n([minimum_birth_year]-[maximum_birth_year])", "Character Preference", current_year, maximum_birth_year, minimum_birth_year)
		if(isnull(new_year) || !CanUseTopic(user))
			return TOPIC_NOACTION

		var/new_month = tgui_input_number(user, "Choose your character's birth month:", "Character Preference", current_month, 12, 1)
		if(isnull(new_month) || !CanUseTopic(user))
			return TOPIC_NOACTION

		var/new_day = tgui_input_number(user, "Choose your character's birth day:", "Character Preference", current_day, 31, 1)
		if(isnull(new_day) || !CanUseTopic(user))
			return TOPIC_NOACTION

		if(new_year < minimum_birth_year || new_year > maximum_birth_year)
			to_chat(user, SPAN_WARNING("That birth year is outside the allowed range for your species: [minimum_birth_year]-[maximum_birth_year]."))
			return TOPIC_REFRESH

		if(!is_valid_birthdate(new_year, new_month, new_day))
			to_chat(user, SPAN_WARNING("Invalid birthdate."))
			return TOPIC_REFRESH

		var/new_birthdate = format_birthdate(new_year, new_month, new_day)
		var/calculated_age = birthdate_to_age(new_birthdate)

		if(isnull(calculated_age))
			to_chat(user, SPAN_WARNING("Invalid birthdate."))
			return TOPIC_REFRESH

		if(calculated_age < pref.getMinAge() || calculated_age > pref.getMaxAge())
			to_chat(user, SPAN_WARNING("That birthdate gives an age outside the allowed range: [pref.getMinAge()]-[pref.getMaxAge()]."))
			return TOPIC_REFRESH

		pref.birthdate = new_birthdate
		pref.age = calculated_age
		return TOPIC_REFRESH


	else if(href_list["height"])
		var/datum/species/char_spec = GLOB.all_species[pref.species]
		var/new_height = tgui_input_number(user, "Choose your character's height in centimetres. [char_spec.name] height range: [pref.getMinHeight()] - [pref.getMaxHeight()].", "Character Height", pref.height, max_value = pref.getMaxHeight(), min_value = pref.getMinHeight())
		if(!isnull(new_height) && CanUseTopic(user))
			pref.height = new_height
			pref.sanitize_height()
			return TOPIC_REFRESH

	else if(href_list["spawnpoint"])
		var/list/spawnkeys = list()
		for(var/S in SSatlas.spawn_locations)
			spawnkeys += S
		var/choice = input(user, "Where would you like to spawn when late-joining?") as null|anything in spawnkeys
		if(!choice || !SSatlas.spawn_locations[choice] || !CanUseTopic(user))	return TOPIC_NOACTION
		pref.spawnpoint = choice
		return TOPIC_REFRESH

	else if(href_list["metadata"])
		var/new_metadata = sanitize(
			input(
				user,
				"Enter any information you'd like others to see, such as roleplay preferences.",
				"Game Preference",
				html_decode(pref.metadata)
			) as message|null,
			MAX_MESSAGE_LEN
		)
		if(new_metadata && CanUseTopic(user))
			pref.metadata = new_metadata
		return TOPIC_REFRESH

	else if(href_list["custom_model"]) // Same max length as tags
		var/custom_model = tgui_input_text(user, "Enter a custom model that will display on examine. This is purely flavor.", "IPC Custom Model", default = pref.machine_custom_model, max_length = 20, encode = FALSE)
		if(!isnull(custom_model) && CanUseTopic(user))
			pref.machine_custom_model = copytext_char(trim(replace_characters(custom_model, list("\n" = " ", "\t" = " "))), 1, 21)
			return TOPIC_REFRESH

	else if(href_list["ipc_tag"])
		if(!pref.can_edit_ipc_tag)
			to_chat(usr, SPAN_WARNING("You are unable to edit your IPC tag due to a timelock restriction. If you got here, it is either a hack or a bug."))
			return
		var/choice = tgui_alert(user, "Do you wish for your IPC to have a tag?\n\nWARNING: Being an untagged IPC in the Republic of Biesel is highly illegal!", "IPC Tag", list("Yes", "No"))
		if(CanUseTopic(user))
			if(choice == "Yes")
				pref.machine_tag_status = TRUE
			else
				pref.machine_tag_status = FALSE
			return TOPIC_REFRESH

	else if(href_list["serial_number"])
		if(!pref.can_edit_ipc_tag)
			to_chat(usr, SPAN_WARNING("You are unable to edit your IPC tag due to a timelock restriction. If you got here, it is either a hack or a bug."))
			return
		var/new_serial_number = tgui_input_text(user, "Enter what you want to set your serial number to.", "IPC Serial Number", pref.machine_serial_number, max_length = 20, encode = FALSE)
		new_serial_number = uppertext(copytext_char(trim(replace_characters(new_serial_number, list("\n" = " ", "\t" = " "))), 1, 21))
		if(new_serial_number && CanUseTopic(user))
			pref.machine_serial_number = new_serial_number
			return TOPIC_REFRESH

	else if(href_list["generate_serial"])
		if(!pref.can_edit_ipc_tag)
			to_chat(usr, SPAN_WARNING("You are unable to edit your IPC tag due to a timelock restriction. If you got here, it is either a hack or a bug."))
			return
		if(pref.real_name)
			var/generated_serial = uppertext(dd_limittext(md5(pref.real_name), 12))
			pref.machine_serial_number = generated_serial
			return TOPIC_REFRESH

	else if(href_list["ownership_status"])
		if(!pref.can_edit_ipc_tag)
			to_chat(usr, SPAN_WARNING("You are unable to edit your IPC tag due to a timelock restriction. If you got here, it is either a hack or a bug."))
			return
		var/static/list/ownership_options = list(IPC_OWNERSHIP_COMPANY, IPC_OWNERSHIP_PRIVATE, IPC_OWNERSHIP_SELF)
		var/new_ownership_status = input(user, "Choose your IPC's ownership status.", "IPC Ownership Status") as null|anything in ownership_options
		if(new_ownership_status && CanUseTopic(user))
			pref.machine_ownership_status = new_ownership_status
			return TOPIC_REFRESH

	else if(href_list["hidden_status"])
		var/choice = tgui_alert(user, "Do you want to be a hidden Shell? This will label your Shell as a Human in their records.\n\n WARNING: This would involve forging of records or some other form of fraud, and is highly illegal in the Republic of Biesel", "Hidden Shell Status", list("Yes", "No"))
		if(CanUseTopic(user))
			if(choice == "Yes")
				pref.hidden_shell_status = TRUE
			else
				pref.hidden_shell_status = FALSE
			return TOPIC_REFRESH

	else if (href_list["clear_metadata"])
		if (CanUseTopic(user))
			var/user_choice = tgui_alert(user, "Are you sure you wish to clear this character's OOC notes?", "Clear OOC Notes Confirmation", list("Yes", "No"))

			if (user_choice == "No")
				return TOPIC_NOACTION

			pref.metadata = ""
			return TOPIC_REFRESH

	return ..()
