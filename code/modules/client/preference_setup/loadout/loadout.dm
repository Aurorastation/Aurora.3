GLOBAL_LIST_INIT(gear_datums, list())

/// Assoc list of tag group -> assoc list of tag -> amount of gear with that tag. Built by [/proc/build_loadout_tag_index].
GLOBAL_LIST_INIT(loadout_tag_groups, list())
GLOBAL_VAR_INIT(loadout_tags_ready, FALSE)
/// Helper tags that mean "no restriction", these are never irrelevant for a character
GLOBAL_LIST_INIT(loadout_unrestricted_tags, list(LOADOUT_TAG_NO_FACTION, LOADOUT_TAG_NO_ORIGIN, LOADOUT_TAG_NO_CULTURE, LOADOUT_TAG_NO_ROLE, LOADOUT_TAG_NO_DEPARTMENT, LOADOUT_TAG_NO_SPECIES))

/hook/startup/proc/populate_gear_list()
	// Setup custom loadout.
	//create a list of gear datums to sort
	for(var/geartype in subtypesof(/datum/gear))
		var/datum/gear/G = geartype

		//We do not want placeholders
		if(G.type == G.abstract_type)
			continue

		var/use_name = initial(G.display_name)
		var/datum/gear/new_gear = new geartype
		// Has to happen after New(), as subtypes add their path tweaks there
		new_gear.add_thermal_insulation_tweak()
		GLOB.gear_datums[use_name] = new_gear

	sortTim(GLOB.gear_datums, GLOBAL_PROC_REF(cmp_text_asc), FALSE)

	return TRUE

/proc/add_tag_to_gear(var/datum/gear/gear, var/group, var/tag)
	if(!group || !tag)
		return
	if(!gear.tags)
		gear.tags = list()
	if(!gear.tags[group])
		gear.tags[group] = list()
	gear.tags[group] |= tag

/proc/get_loadout_slot_tag(var/datum/gear/gear)
	if(gear.augment)
		return "Augment"
	if(ispath(gear.path, /obj/item/clothing/accessory))
		return "Accessory"
	switch(gear.slot)
		if(slot_w_uniform_str)
			return "Uniform"
		if(slot_wear_suit_str)
			return "Suit"
		if(slot_head_str)
			return "Head"
		if(slot_wear_mask_str)
			return "Mask"
		if(slot_glasses_str)
			return "Glasses"
		if(slot_gloves_str)
			return "Gloves"
		if(slot_shoes_str)
			return "Shoes"
		if(slot_belt_str, slot_in_belt_str)
			return "Belt"
		if(slot_back_str)
			return "Back"
		if(slot_l_ear_str, slot_r_ear_str)
			return "Ears"
		if(slot_wear_id_str)
			return "ID"
		if(slot_wrists_str)
			return "Wrists"
		if(slot_pants_str)
			return "Pants"
		if(slot_l_store_str, slot_r_store_str)
			return "Pocket"
		if(slot_s_store_str)
			return "Suit Storage"
		if(BP_L_HAND, BP_R_HAND, BP_L_HAND_UPPER, BP_R_HAND_UPPER, BP_M_HAND)
			return "Hand"
		if(slot_tie_str)
			return "Accessory"
	// No slot set, the item is sent to the storage (eg. backpack)
	return LOADOUT_TAG_SPAWNS_IN_STORAGE

/// Fills `gear.tags` with the tags that can be derived from the gear's own vars. Department tags need jobs to exist, see [/proc/fill_department_tags_on_item].
/proc/fill_automatic_tags_on_item(var/datum/gear/gear)
	for(var/misc_tag in gear.misc_tags)
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_MISC, misc_tag)
	if(ispath(gear.path, /obj/item/storage) || ispath(gear.path, /obj/item/clothing/accessory/storage) || ispath(gear.path, /obj/item/clothing/accessory/holster))
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_MISC, LOADOUT_TAG_STORAGE)
	// Badges also cover passports, passcards, visas and permits
	if(ispath(gear.path, /obj/item/clothing/accessory/badge) || ispath(gear.path, /obj/item/clothing/accessory/dogtags))
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_MISC, LOADOUT_TAG_IDENTIFICATION)
	add_tag_to_gear(gear, LOADOUT_TAG_GROUP_SLOT, get_loadout_slot_tag(gear))
	add_tag_to_gear(gear, LOADOUT_TAG_GROUP_FACTION, gear.faction || LOADOUT_TAG_NO_FACTION)
	if(!length(gear.origin_restriction))
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_ORIGIN, LOADOUT_TAG_NO_ORIGIN)
	if(!length(gear.culture_restriction))
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_CULTURE, LOADOUT_TAG_NO_CULTURE)
	if(!length(gear.allowed_roles))
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_ROLE, LOADOUT_TAG_NO_ROLE)
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_DEPARTMENT, LOADOUT_TAG_NO_DEPARTMENT)
	for(var/role in gear.allowed_roles)
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_ROLE, role)
	if(!length(gear.whitelisted))
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_SPECIES, LOADOUT_TAG_NO_SPECIES)
	for(var/species in gear.whitelisted)
		add_tag_to_gear(gear, LOADOUT_TAG_GROUP_SPECIES, species)

/// Adds the origins and cultures of the gear restrictions. Needs the origin singletons to exist, which happens after gear is created.
/proc/fill_origin_tags_on_item(var/datum/gear/gear)
	for(var/culture_path in gear.culture_restriction)
		var/singleton/origin_item/culture = GET_SINGLETON(culture_path)
		if(culture)
			add_tag_to_gear(gear, LOADOUT_TAG_GROUP_CULTURE, culture.name)
	for(var/origin_path in gear.origin_restriction)
		var/singleton/origin_item/origin = GET_SINGLETON(origin_path)
		if(origin)
			add_tag_to_gear(gear, LOADOUT_TAG_GROUP_ORIGIN, origin.name)

/// Adds the departments of `gear.allowed_roles`. Needs SSjobs to be initialized, which happens after gear is created.
/proc/fill_department_tags_on_item(var/datum/gear/gear)
	for(var/role in gear.allowed_roles)
		var/datum/job/job = SSjobs.GetJob(role)
		if(job)
			for(var/department in job.departments)
				add_tag_to_gear(gear, LOADOUT_TAG_GROUP_DEPARTMENT, department)
		// Generic roles like "Engineering Personnel"
		else if(length(role) > 10 && copytext(role, length(role) - 9) == " Personnel")
			add_tag_to_gear(gear, LOADOUT_TAG_GROUP_DEPARTMENT, copytext(role, 1, length(role) - 9))

/// Completes the tags that depend on jobs and builds `GLOB.loadout_tag_groups`. Safe to call repeatedly, does nothing once it succeeded.
/proc/build_loadout_tag_index()
	if(GLOB.loadout_tags_ready || !length(SSjobs.name_occupations))
		return

	var/list/groups = list()
	for(var/group in list(LOADOUT_TAG_GROUP_SLOT, LOADOUT_TAG_GROUP_MISC, LOADOUT_TAG_GROUP_FACTION, LOADOUT_TAG_GROUP_ROLE, LOADOUT_TAG_GROUP_DEPARTMENT, LOADOUT_TAG_GROUP_SPECIES, LOADOUT_TAG_GROUP_ORIGIN, LOADOUT_TAG_GROUP_CULTURE))
		groups[group] = list()

	for(var/gear_name in GLOB.gear_datums)
		var/datum/gear/G = GLOB.gear_datums[gear_name]
		fill_department_tags_on_item(G)
		fill_origin_tags_on_item(G)
		for(var/group in G.tags)
			if(!groups[group])
				groups[group] = list()
			for(var/tag in G.tags[group])
				groups[group][tag]++

	for(var/group in groups)
		if(!length(groups[group]))
			groups -= group
			continue
		sortTim(groups[group], GLOBAL_PROC_REF(cmp_text_asc), FALSE)
		// The "No ... Restriction" helper tags go first
		var/list/ordered_tags = list()
		for(var/helper_tag in GLOB.loadout_unrestricted_tags)
			if(helper_tag in groups[group])
				ordered_tags[helper_tag] = groups[group][helper_tag]
		for(var/tag in groups[group])
			if(!(tag in ordered_tags) && tag != LOADOUT_TAG_SPAWNS_IN_STORAGE)
				ordered_tags[tag] = groups[group][tag]
		// "Spawns-in-storage" goes last in the slot group
		if(group == LOADOUT_TAG_GROUP_SLOT && (LOADOUT_TAG_SPAWNS_IN_STORAGE in groups[group]))
			ordered_tags[LOADOUT_TAG_SPAWNS_IN_STORAGE] = groups[group][LOADOUT_TAG_SPAWNS_IN_STORAGE]
		groups[group] = ordered_tags

	GLOB.loadout_tag_groups = groups
	GLOB.loadout_tags_ready = TRUE

/datum/category_item/player_setup_item/loadout
	name = "Loadout"
	sort_order = 1
	var/gear_reset = FALSE

/datum/category_item/player_setup_item/loadout/load_character(var/savefile/S)
	S["gear"] >> pref.gear
	S["gear_list"] >> pref.gear_list

/datum/category_item/player_setup_item/loadout/load_character_special(var/savefile/S)
	pref.gear_modified = FALSE
	//Query the ss13_characters_gear table
	if(GLOB.config.sql_saves && establish_db_connection(GLOB.dbcon))
		var/fetched_gear = list()

		var/DBQuery/character_gear_query = GLOB.dbcon.NewQuery("SELECT slot, name, tweaks FROM ss13_characters_gear WHERE char_id = :char_id:")
		character_gear_query.Execute(list("char_id"=pref.current_character))
		while(character_gear_query.NextRow())
			CHECK_TICK
			var/slot = character_gear_query.item[1]
			var/name = character_gear_query.item[2]

			if(!fetched_gear[slot])
				fetched_gear[slot] = list()

			var/tweaks = list()
			if(character_gear_query.item[3])
				tweaks = json_decode(character_gear_query.item[3])

			fetched_gear[slot][name]=tweaks

		pref.gear_list = fetched_gear
	return

/datum/category_item/player_setup_item/loadout/save_character_special(var/savefile/S)
	//Persist the loadout to the database
	if(GLOB.config.sql_saves && establish_db_connection(GLOB.dbcon) && pref.gear_modified)
		var/gear_string = json_encode(pref.gear_list["[pref.gear_slot]"])
		var/DBQuery/character_gear_save_query = GLOB.dbcon.NewQuery("CALL `update_character_gear`(:char_id:, :slot_id:, :gear_data:)")
		character_gear_save_query.Execute(list("char_id"=pref.current_character,"slot_id"=pref.gear_slot,"gear_data"=gear_string))
		pref.gear_modified = FALSE
	return

/datum/category_item/player_setup_item/loadout/save_character(var/savefile/S)
	pref.gear_list["[pref.gear_slot]"] = pref.gear
	to_file(S["gear_list"], pref.gear_list)
	to_file(S["gear_slot"], pref.gear_slot)

/datum/category_item/player_setup_item/loadout/gather_load_query()
	return list("ss13_characters" = list("vars" = list("gear_slot"), "args" = list("id")))

/datum/category_item/player_setup_item/loadout/gather_load_parameters()
	return list("id" = pref.current_character)

/datum/category_item/player_setup_item/loadout/gather_save_query()
	return list("ss13_characters" = list("gear_slot", "id" = 1, "ckey" = 1))

/datum/category_item/player_setup_item/loadout/gather_save_parameters()
	return list("gear_slot" = pref.gear_slot, "id" = pref.current_character, "ckey" = PREF_CLIENT_CKEY)


/// Returns the names of the species the player is whitelisted for, used to hide gear of species they can't play.
/datum/category_item/player_setup_item/loadout/proc/get_whitelisted_species()
	. = list()
	var/mob/preference_mob = preference_mob()
	if(!preference_mob)
		return
	if(preference_mob.client)
		preference_mob.client.load_whitelist_status()
	for(var/species in GLOB.all_species)
		var/datum/species/S = GLOB.all_species[species]
		if(is_alien_whitelisted(preference_mob, S))
			. += S.name

/datum/category_item/player_setup_item/loadout/proc/valid_gear_choices(var/max_cost)
	. = list()
	var/list/whitelist_cache = get_whitelisted_species()

	for(var/gear_name in GLOB.gear_datums)
		var/datum/gear/G = GLOB.gear_datums[gear_name]
		if(max_cost && G.cost > max_cost)
			continue
		else if(G.whitelisted && whitelist_cache.len)
			for(var/species in G.whitelisted)
				if(species in whitelist_cache)
					. += gear_name
					break
		else
			.+= gear_name

/datum/category_item/player_setup_item/loadout/sanitize_character(var/sql_load = 0)
	if (sql_load)
		gear_reset = FALSE

		if (istext(pref.gear_list))
			try
				pref.gear_list = json_decode(pref.gear_list)
			catch
				LOG_DEBUG("SQL CHARACTER LOAD: Unable to load custom loadout for client [pref.client ? pref.client.ckey : "UNKNOWN"].")
				gear_reset = TRUE

	var/mob/preference_mob = preference_mob()

	if(!islist(pref.gear_list))
		pref.gear_list = list()

	if(istext(pref.gear_slot))
		pref.gear_slot = text2num(pref.gear_slot)
	pref.gear_slot = sanitize_integer(pref.gear_slot, 1, GLOB.config.loadout_slots, 1)

	// Empty SQL slots have no rows. A missing selected slot does not imply legacy data.
	var/has_slot_format = FALSE
	for(var/slot in pref.gear_list)
		var/slot_number = istext(slot) ? text2num(slot) : null
		if(isnum(slot_number) && slot_number >= 1 && slot == "[slot_number]")
			has_slot_format = TRUE
			break
	if(length(pref.gear_list) && !has_slot_format)
		// The legacy format stored gear names directly instead of numbered slots.
		pref.gear_list = list("1" = pref.gear_list.Copy())
		pref.gear_slot = 1

	if(!islist(pref.gear_list["[pref.gear_slot]"]))
		pref.gear_list["[pref.gear_slot]"] = list()
	pref.gear = pref.gear_list["[pref.gear_slot]"]

	for(var/gear_name in pref.gear)
		if(!(gear_name in GLOB.gear_datums))
			pref.gear -= gear_name
	var/total_cost = 0
	var/list/player_valid_gear_choices = valid_gear_choices()
	for(var/gear_name in pref.gear)
		if(!GLOB.gear_datums[gear_name])
			to_chat(preference_mob, SPAN_WARNING("You cannot have more than one of the \the [gear_name]"))
			pref.gear -= gear_name
		else if(!(gear_name in player_valid_gear_choices))
			to_chat(preference_mob, SPAN_WARNING("You cannot take \the [gear_name] as you are not whitelisted for the species."))
			pref.gear -= gear_name
		else
			var/datum/gear/G = GLOB.gear_datums[gear_name]
			if(total_cost + G.cost > GLOB.config.loadout_cost)
				pref.gear -= gear_name
				to_chat(preference_mob, SPAN_WARNING("You cannot afford to take \the [gear_name]"))
			else
				total_cost += G.cost

/// Static data of every gear for the loadout UI, built once by [/proc/get_loadout_ui_catalog]. The UI filters, searches and sorts it on the client.
GLOBAL_VAR(loadout_ui_catalog)

/// Returns the static loadout catalog (gear and tag groups) for the UI, or null if the tags can't be built yet (jobs not initialized).
/proc/get_loadout_ui_catalog()
	if(GLOB.loadout_ui_catalog)
		return GLOB.loadout_ui_catalog
	build_loadout_tag_index()
	if(!GLOB.loadout_tags_ready)
		return null

	var/list/tag_groups = list()
	for(var/group in GLOB.loadout_tag_groups)
		var/list/group_tags = list()
		for(var/tag in GLOB.loadout_tag_groups[group])
			group_tags += tag
		// Which character property the tags of the group are compared to, to tell the tags that make no sense for the character
		var/restriction
		switch(group)
			if(LOADOUT_TAG_GROUP_FACTION)
				restriction = "faction"
			if(LOADOUT_TAG_GROUP_ROLE)
				restriction = "role"
			if(LOADOUT_TAG_GROUP_DEPARTMENT)
				restriction = "department"
			if(LOADOUT_TAG_GROUP_SPECIES)
				restriction = "species"
			if(LOADOUT_TAG_GROUP_ORIGIN)
				restriction = "origin"
			if(LOADOUT_TAG_GROUP_CULTURE)
				restriction = "culture"
		tag_groups += list(list("name" = group, "tags" = group_tags, "restriction" = restriction))

	var/datum/asset/spritesheet/loadout/loadout_spritesheet = get_asset_datum(/datum/asset/spritesheet/loadout)
	var/list/gear = list()
	for(var/gear_name in GLOB.gear_datums)
		var/datum/gear/G = GLOB.gear_datums[gear_name]
		gear += list(G.get_ui_catalog_data(loadout_spritesheet))

	GLOB.loadout_ui_catalog = list(
		"tag_groups" = tag_groups,
		"unrestricted_tags" = GLOB.loadout_unrestricted_tags,
		"gear" = gear
	)
	return GLOB.loadout_ui_catalog

/**
 * The static data of this gear for the loadout UI catalog.
 *
 * Restrictions are only included when set, and keep the same truthiness rules as the `check_*` procs,
 * because the UI uses them to tell whether the character can take the gear and why not.
 */
/datum/gear/proc/get_ui_catalog_data(datum/asset/spritesheet/loadout/loadout_spritesheet)
	. = list(
		"name" = display_name,
		"cost" = cost,
		"description" = description,
		"tags" = tags
	)
	var/icon_class = loadout_spritesheet?.icon_tag(loadout_icon_id(display_name), FALSE)
	if(icon_class)
		.["icon"] = icon_class
	// Names of the item variants, so searching "passport" also finds the passport selections
	var/list/options = list()
	for(var/datum/gear_tweak/path/path_tweak in gear_tweaks)
		for(var/option in path_tweak.valid_paths)
			options += "[option]"
	if(length(options))
		.["options"] = options
	if(faction)
		.["faction"] = faction
	if(allowed_roles)
		.["roles"] = allowed_roles
	if(whitelisted)
		.["species"] = whitelisted
	if(culture_restriction)
		var/list/culture_paths = list()
		var/list/culture_names = list()
		for(var/culture_path in culture_restriction)
			var/singleton/origin_item/culture = GET_SINGLETON(culture_path)
			culture_paths += "[culture_path]"
			culture_names += culture ? culture.name : "[culture_path]"
		.["cultures"] = culture_paths
		.["culture_names"] = culture_names
	if(origin_restriction)
		var/list/origin_paths = list()
		var/list/origin_names = list()
		for(var/origin_path in origin_restriction)
			var/singleton/origin_item/origin = GET_SINGLETON(origin_path)
			origin_paths += "[origin_path]"
			origin_names += origin ? origin.name : "[origin_path]"
		.["origins"] = origin_paths
		.["origin_names"] = origin_names
	if(religion)
		.["religions"] = islist(religion) ? religion : list(religion)
	if(citizenship)
		.["citizenships"] = islist(citizenship) ? citizenship : list(citizenship)

/datum/category_item/player_setup_item/loadout/ui_data(var/mob/user)
	var/total_cost = 0
	for(var/gear_name in pref.gear)
		var/datum/gear/G = GLOB.gear_datums[gear_name]
		if(G)
			total_cost += G.cost

	var/datum/job/job = pref.return_chosen_high_job()
	var/list/job_departments = list()
	if(job)
		for(var/department in job.departments)
			job_departments += department
	var/culture_path = text2path(pref.culture)
	var/singleton/origin_item/character_culture = ispath(culture_path) ? GET_SINGLETON(culture_path) : null
	var/origin_path = text2path(pref.origin)
	var/singleton/origin_item/character_origin = ispath(origin_path) ? GET_SINGLETON(origin_path) : null

	// Only the chosen gear is sent here, everything else is in the static catalog
	var/list/chosen = list()
	for(var/gear_name in pref.gear)
		var/datum/gear/G = GLOB.gear_datums[gear_name]
		if(!G)
			continue
		var/list/tweaks = list()
		for(var/datum/gear_tweak/tweak in G.gear_tweaks)
			var/tweak_metadata = get_tweak_metadata(G, tweak)
			var/is_insulation_tweak = istype(tweak, /datum/gear_tweak/thermal_insulation)
			// Not every path option of a gear is necessarily insulated
			if(is_insulation_tweak)
				var/list/spawn_data = G.get_spawn_item_data(null, get_gear_metadata(G), null)
				if(!G.is_path_thermally_insulated(spawn_data[1]))
					continue
			tweaks += list(list(
				"label" = html_decode(strip_html(html_decode(tweak.get_contents(tweak_metadata)))) || "Customize",
				"preview_color" = istype(tweak, /datum/gear_tweak/color) ? tweak_metadata : null,
				"checkbox" = is_insulation_tweak,
				"checked" = tweak_metadata == GEAR_TWEAK_INSULATION_REMOVED,
				"topic" = list("gear" = G.display_name, "tweak" = REF(tweak))
			))
		chosen += list(list(
			"name" = G.display_name,
			"icon_image" = get_selected_preview(G),
			"tweaks" = tweaks
		))

	return list(
		"kind" = "loadout",
		"name" = name,
		"ref" = REF(src),
		"slot" = pref.gear_slot,
		"cost" = total_cost,
		"cost_limit" = GLOB.config.loadout_cost,
		"gear_reset" = gear_reset,
		"catalog_ready" = GLOB.loadout_tags_ready,
		"character" = list(
			"faction" = pref.faction,
			"job" = job?.title,
			"departments" = job_departments,
			"species" = pref.species,
			"culture" = ispath(culture_path) ? "[culture_path]" : null,
			"culture_name" = character_culture?.name,
			"origin" = ispath(origin_path) ? "[origin_path]" : null,
			"origin_name" = character_origin?.name,
			"religion" = pref.religion,
			"citizenship" = pref.citizenship,
			"whitelisted_species" = get_whitelisted_species()
		),
		"chosen" = chosen
	)

/// Cache of base64 previews for selected gear, keyed by "[path]|[color]".
/datum/category_item/player_setup_item/loadout/var/static/list/selected_preview_cache = list()

/**
 * Returns a base64 preview of the gear reflecting the chosen path and color tweaks,
 * or null if no tweak changes the look (the spritesheet preview is used then).
 */
/datum/category_item/player_setup_item/loadout/proc/get_selected_preview(datum/gear/G)
	var/obj/item/preview_path = G.path
	var/preview_color
	var/customized = FALSE
	for(var/datum/gear_tweak/tweak in G.gear_tweaks)
		var/metadata = get_tweak_metadata(G, tweak)
		if(istype(tweak, /datum/gear_tweak/path))
			var/datum/gear_tweak/path/path_tweak = tweak
			var/chosen = path_tweak.valid_paths?[metadata]
			if(islist(chosen))
				chosen = chosen[1]
			if(ispath(chosen, /obj/item))
				preview_path = chosen
				customized = TRUE
		else if(istype(tweak, /datum/gear_tweak/color) && !istype(tweak, /datum/gear_tweak/color/accent))
			if(istext(metadata))
				preview_color = sanitize_hexcolor(metadata, null)
				customized = customized || !isnull(preview_color)
	if(!customized || !ispath(preview_path, /obj/item))
		return null

	var/cache_key = "[preview_path]|[preview_color]"
	if(!isnull(selected_preview_cache[cache_key]))
		return selected_preview_cache[cache_key] || null
	var/icon_file = initial(preview_path.icon)
	var/icon_state = initial(preview_path.icon_state)
	var/result = FALSE
	if(icon_file && (icon_state in icon_states(icon_file)))
		var/icon/preview = icon(icon_file, icon_state, SOUTH, 1)
		if(preview_color)
			preview.Blend(preview_color, ICON_MULTIPLY)
		result = icon2base64(preview)
	selected_preview_cache[cache_key] = result
	return result || null

/datum/category_item/player_setup_item/loadout/proc/get_gear_metadata(var/datum/gear/G)
	. = pref.gear[G.display_name]
	if(!.)
		. = list()
		pref.gear[G.display_name] = .

/datum/category_item/player_setup_item/loadout/proc/get_tweak_metadata(var/datum/gear/G, var/datum/gear_tweak/tweak)
	var/list/metadata = get_gear_metadata(G)
	. = metadata["[tweak]"]
	if(!.)
		. = tweak.get_default()
		metadata["[tweak]"] = .

/datum/category_item/player_setup_item/loadout/proc/set_tweak_metadata(var/datum/gear/G, var/datum/gear_tweak/tweak, var/new_metadata)
	var/list/metadata = get_gear_metadata(G)
	metadata["[tweak]"] = new_metadata

/datum/category_item/player_setup_item/loadout/OnTopic(href, href_list, user)
	if(href_list["toggle_gear"])
		pref.gear_modified = TRUE
		var/datum/gear/TG = GLOB.gear_datums[href_list["toggle_gear"]]
		if(!istype(TG))
			return TOPIC_NOACTION
		if(TG.display_name in pref.gear)
			pref.gear -= TG.display_name
		else
			var/total_cost = 0
			for(var/gear_name in pref.gear)
				var/datum/gear/G = GLOB.gear_datums[gear_name]
				if(istype(G)) total_cost += G.cost
			if((total_cost+TG.cost) > GLOB.config.loadout_cost)
				to_chat(user, SPAN_WARNING("You cannot afford 	he [TG.display_name]: it costs [TG.cost] points and you have [GLOB.config.loadout_cost - total_cost] left."))
				return TOPIC_NOACTION
			pref.gear += TG.display_name
		return TOPIC_REFRESH_UPDATE_PREVIEW
	if(href_list["gear"] && href_list["tweak"])
		pref.gear_modified = TRUE
		var/datum/gear/gear = GLOB.gear_datums[href_list["gear"]]
		var/datum/gear_tweak/tweak = locate(href_list["tweak"])
		if(!tweak || !istype(gear) || !(tweak in gear.gear_tweaks))
			return TOPIC_NOACTION
		var/metadata = tweak.get_metadata(user, get_tweak_metadata(gear, tweak), null, gear.path, get_gear_metadata(gear))
		if(!metadata || !CanUseTopic(user))
			return TOPIC_NOACTION
		set_tweak_metadata(gear, tweak, metadata)
		return TOPIC_REFRESH_UPDATE_PREVIEW

	if(href_list["next_slot"] || href_list["prev_slot"])
		if(pref.gear_modified)
			tgui_alert(user, "Gear has been Modified - Save First or Reload", "Gear Modified", list("OK"))
			return TOPIC_NOACTION
		//Set the current slot in the gear list to the currently selected gear
		pref.gear_list["[pref.gear_slot]"] = pref.gear

		//If we're moving up a slot..
		if(href_list["next_slot"])
			//change the current slot number
			pref.gear_slot = pref.gear_slot+1
			if(pref.gear_slot > GLOB.config.loadout_slots)
				pref.gear_slot = 1
		//If we're moving down a slot..
		else if(href_list["prev_slot"])
			//change current slot one down
			pref.gear_slot = pref.gear_slot-1
			if(pref.gear_slot < 1)
				pref.gear_slot = GLOB.config.loadout_slots
		// Set the currently selected gear to whatever's in the new slot
		if(!islist(pref.gear_list["[pref.gear_slot]"]))
			pref.gear_list["[pref.gear_slot]"] = list()
		pref.gear = pref.gear_list["[pref.gear_slot]"]
		// Refresh?
		return TOPIC_REFRESH_UPDATE_PREVIEW

	else if(href_list["clear_loadout"])
		pref.gear_modified = TRUE
		// Replace only this slot, even if old data shares a list with another slot.
		pref.gear = list()
		pref.gear_list["[pref.gear_slot]"] = pref.gear
		return TOPIC_REFRESH_UPDATE_PREVIEW

	else if(href_list["duplicate_loadout"])
		if(pref.gear_modified)
			tgui_alert(user, "Gear has been Modified - Save First or Reload", "Gear Modified", list("OK"))
			return TOPIC_NOACTION

		var/source_slot = pref.gear_slot
		var/list/available_slots = list()
		for(var/slot = 1 to GLOB.config.loadout_slots)
			if(slot != source_slot)
				available_slots += "Slot [slot]"

		var/selected_slot = tgui_input_list(user, "Choose the loadout slot to replace with a copy of Slot [source_slot].", "Duplicate Loadout", available_slots)
		if(!selected_slot || !CanUseTopic(user))
			return TOPIC_NOACTION

		var/target_slot = text2num(copytext(selected_slot, 6))
		if(target_slot < 1 || target_slot > GLOB.config.loadout_slots || target_slot == source_slot)
			return TOPIC_NOACTION

		var/confirmation = tgui_alert(user, "Are you sure you want to replace everything in Slot [target_slot] with a copy of Slot [source_slot]?", "Duplicate Loadout", list("Yes", "No"))
		if(confirmation != "Yes" || !CanUseTopic(user) || pref.gear_slot != source_slot || pref.gear_modified)
			return TOPIC_NOACTION

		var/list/duplicated_gear = deep_copy_list(pref.gear)
		pref.gear_list["[target_slot]"] = duplicated_gear
		pref.gear_slot = target_slot
		pref.gear = duplicated_gear
		pref.gear_modified = TRUE
		return TOPIC_REFRESH_UPDATE_PREVIEW

	return ..()

/datum/gear
	/**
	 * Name and index, _must be unique_
	 *
	 * Otherwise, if this is just a placeholder, set the `abstract_type` variable to the path of itself
	 */
	var/display_name

	/**
	 * Description of this gear
	 *
	 * If left blank will default to the description of the pathed item.
	 */
	var/description

	///The path to item to spawn
	var/path

	///Number of points used. Items in general cost 1 point, storage/armor/gloves/special use costs 2 points.
	var/cost = 1

	/**
	 * Slot to equip to, one of the `slot_*` defines, see `code\__DEFINES\items_clothing.dm`
	 *
	 * If `null`, it will be sent to the storage (eg. backpack)
	 */
	var/slot

	/**
	 * A `/list` of roles that can spawn with this item
	 *
	 * If left `null`, any role can spawn with this item
	 */
	var/list/allowed_roles

	/**
	 * A `/list` of `SPECIES_*` that can spawn with this item
	 *
	 * If left `null`, any specie can spawn with this item
	 */
	var/list/whitelisted

	/**
	 * A string of the faction that can use this item
	 *
	 * If left `null`, any faction can spawn with this item
	 */
	var/faction

	/**
	 * A string of the religion that can use this item
	 *
	 * If left `null`, any religion can spawn with this item
	 */
	var/religion

	/**
	 * A string of the citizenship that can use this item
	 *
	 * If left `null`, any citizenship can spawn with this item
	 */
	var/citizenship

	/**
	 * A `/list` of [/singleton/origin_item/culture] paths that can use this item
	 */
	var/list/singleton/origin_item/culture/culture_restriction

	/**
	 * A `/list` of [/singleton/origin_item/origin] paths that can use this item
	 */
	var/list/singleton/origin_item/origin/origin_restriction

	/**
	 * A `/list` of tag strings that are manually added to the `LOADOUT_TAG_GROUP_MISC` group, for things that have no automatic tag
	 *
	 * Eg. `list("Toys")`
	 */
	var/list/misc_tags = list()

	/**
	 * Assoc `/list` of tag group (`LOADOUT_TAG_GROUP_*`) -> `/list` of tag strings, used to filter the loadout UI
	 *
	 * Most tags are filled automatically, see [/proc/fill_automatic_tags_on_item]
	 */
	var/list/tags = list()

	///A `/list` of [/datum/gear_tweak] to apply
	var/list/datum/gear_tweak/gear_tweaks = list()

	///Bitflag field of `GEAR_*`, see `code\modules\client\preference_setup\loadout\_defines.dm`
	var/flags = GEAR_HAS_NAME_SELECTION | GEAR_HAS_DESC_SELECTION

	///Boolean, if this gear is an augment
	var/augment = FALSE

/// The item path used for the loadout list preview: the first option of a path tweak, or the gear's own path.
/datum/gear/proc/get_preview_path()
	for(var/datum/gear_tweak/path/path_tweak in gear_tweaks)
		if(length(path_tweak.valid_paths))
			var/preview = path_tweak.valid_paths[path_tweak.valid_paths[1]]
			return islist(preview) ? preview[1] : preview
	return path

/datum/gear/New()
	..()
	if(!description)
		var/obj/O = path
		description = initial(O.desc)
	if(flags & GEAR_HAS_COLOR_SELECTION)
		gear_tweaks += list(GLOB.gear_tweak_free_color_choice)
	if(flags & GEAR_HAS_ALPHA_SELECTION)
		gear_tweaks += list(GLOB.gear_tweak_alpha_choice)
	if(flags & GEAR_HAS_ACCENT_COLOR_SELECTION)
		gear_tweaks += list(GLOB.gear_tweak_accent_color)
	if(flags & GEAR_HAS_NAME_SELECTION)
		gear_tweaks += list(GLOB.gear_tweak_free_name)
	if(flags & GEAR_HAS_DESC_SELECTION)
		gear_tweaks += list(GLOB.gear_tweak_free_desc)
	if(flags & GEAR_HAS_COLOR_ROTATION_SELECTION)
		gear_tweaks += list(GLOB.gear_tweak_color_rotation)
	if(ispath(path, /obj/item/clothing/accessory))
		gear_tweaks += list(GLOB.gear_tweak_accessory_slot)
	fill_automatic_tags_on_item(src)

/// Whether items of this path protect their wearer against the cold
/datum/gear/proc/is_path_thermally_insulated(var/item_path)
	if(!ispath(item_path, /obj/item))
		return FALSE
	var/obj/item/item_type = item_path
	return initial(item_type.cold_protection) && !isnull(initial(item_type.min_cold_protection_temperature))

/// Adds the tweak to remove thermal insulation, if the gear or any of its path options is insulated
/datum/gear/proc/add_thermal_insulation_tweak()
	var/list/possible_paths = list(path)
	for(var/datum/gear_tweak/path/path_tweak in gear_tweaks)
		for(var/option in path_tweak.valid_paths)
			var/option_path = path_tweak.valid_paths[option]
			// Faction path tweaks have a list of path and faction
			possible_paths += islist(option_path) ? option_path[1] : option_path

	for(var/possible_path in possible_paths)
		if(is_path_thermally_insulated(possible_path))
			gear_tweaks += GLOB.gear_tweak_thermal_insulation
			return

/datum/gear_data
	var/path
	var/location
	var/faction_requirement

/datum/gear_data/New(var/path, var/location, var/faction)
	src.path = path
	src.location = location
	src.faction_requirement = faction

/datum/gear/proc/cant_spawn_item_reason(var/location, var/metadata, var/mob/living/carbon/human/human, var/datum/job/job, var/datum/preferences/prefs)
	var/datum/gear_data/gd = new(path, location, faction)
	for(var/datum/gear_tweak/gt in gear_tweaks)
		if(metadata["[gt]"])
			gt.tweak_gear_data(metadata["[gt]"], gd, human)
		else
			gt.tweak_gear_data(gt.get_default(), gd, human)

	var/obj/spawning_item = gd.path
	if(length(allowed_roles) && !(job.title in allowed_roles))
		return "You cannot spawn with the [initial(spawning_item.name)] with your current job!"
	if(!check_species_whitelist(human))
		return "You cannot spawn with the [initial(spawning_item.name)] with your current species!"
	if(gd.faction_requirement && (human.employer_faction != "Stellar Corporate Conglomerate" && gd.faction_requirement != human.employer_faction))
		return "You cannot spawn with the [initial(spawning_item.name)] with your current faction!"
	if(!check_religion(prefs.religion))
		return "You cannot spawn with the [initial(spawning_item.name)] with your current religion!"
	if(!check_citizenship(prefs.citizenship))
		return "You cannot spawn with the [initial(spawning_item.name)] with your current citizenship!"
	if(!check_culture(text2path(prefs.culture)))
		return "You cannot spawn with the [initial(spawning_item.name)] with your current culture!"
	if(!check_origin(text2path(prefs.origin)))
		return "You cannot spawn with the [initial(spawning_item.name)] with your current origin!"
	return null

/// Returns a list of spawn item data. The first entry is the path, the second is the location
/datum/gear/proc/get_spawn_item_data(var/location, var/metadata, var/mob/living/carbon/human/H)
	var/datum/gear_data/gd = new(path, location, faction)
	for(var/datum/gear_tweak/gt in gear_tweaks)
		if(metadata["[gt]"])
			gt.tweak_gear_data(metadata["[gt]"], gd, H)
		else
			gt.tweak_gear_data(gt.get_default(), gd, H)
	return list(gd.path, gd.location)

/datum/gear/proc/spawn_item(var/location, var/metadata, var/mob/living/carbon/human/H)
	var/list/spawn_item_data = get_spawn_item_data(location, metadata, H)
	var/spawn_path = spawn_item_data[1]
	var/spawn_location = spawn_item_data[2]

	if(ispath(spawn_path, /obj/item/organ/external))
		var/obj/item/organ/external/external_aug = spawn_path
		var/obj/item/organ/external/replaced_limb = H.get_organ(initial(external_aug.limb_name))
		replaced_limb.droplimb(TRUE, DROPLIMB_EDGE, FALSE)
		qdel(replaced_limb)

	// Handling for "Organ swapping" augments. Anything that shares an organ tag with a pre-existing organ.
	if(ispath(spawn_path, /obj/item/organ/internal))
		var/obj/item/organ/internal/internal_aug = spawn_path
		var/obj/item/organ/internal/replaced_organ = H.internal_organs_by_name[internal_aug.organ_tag]
		if(replaced_organ && internal_aug.organ_tag == replaced_organ.organ_tag)
			replaced_organ.removed(H, null)
			qdel(replaced_organ)

	var/item = new spawn_path(spawn_location)
	if(istype(item, /obj/item/organ/internal) && ishuman(H))
		var/obj/item/organ/internal/I = item
		var/obj/item/organ/external/E = H.get_organ(I.parent_organ)
		if(E)
			I.replaced(H, E)

	for(var/datum/gear_tweak/gt in gear_tweaks)
		if(metadata["[gt]"])
			gt.tweak_item(item, metadata["[gt]"], H)
		else
			gt.tweak_item(item, gt.get_default(), H)

	return item

/datum/gear/proc/spawn_random(var/location)
	var/datum/gear_data/gd = new(path, location)
	for(var/datum/gear_tweak/gt in gear_tweaks)
		gt.tweak_gear_data(gt.get_random(), gd)
	var/item = new gd.path(gd.location)
	for(var/datum/gear_tweak/gt in gear_tweaks)
		gt.tweak_item(item, gt.get_random())
	return item

/datum/gear/proc/check_species_whitelist(mob/living/carbon/human/H)
	if(whitelisted && (!(H.species.name in whitelisted)))
		return FALSE
	return TRUE

// arg should be a faction name string
/datum/gear/proc/check_faction(var/faction_)
	if((faction && faction_ && faction_ != "None" && faction_ != "Stellar Corporate Conglomerate") && (faction != faction_))
		return FALSE
	return TRUE

// arg should be a religion name string
/datum/gear/proc/check_religion(var/user_religion)
	if(!religion || !user_religion)
		return TRUE
	if(religion == user_religion)
		return TRUE
	if(islist(religion) && (user_religion in religion))
		return TRUE
	return FALSE

// arg should be a citizenship name string
/datum/gear/proc/check_citizenship(var/user_citizenship)
	if(!citizenship || !user_citizenship)
		return TRUE
	if(citizenship == user_citizenship)
		return TRUE
	if(islist(citizenship) && (user_citizenship in citizenship))
		return TRUE
	return FALSE

// arg should be a role name string
/datum/gear/proc/check_role(var/role)
	if(role && allowed_roles && !(role in allowed_roles))
		return FALSE
	return TRUE

// arg should be a culture path
/datum/gear/proc/check_culture(var/culture)
	if(culture && culture_restriction && !(culture in culture_restriction))
		return FALSE
	return TRUE

// arg should be a origin path
/datum/gear/proc/check_origin(var/origin)
	if(origin && origin_restriction && !(origin in origin_restriction))
		return FALSE
	return TRUE
