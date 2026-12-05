#define WHITELISTFILE "data/whitelist.txt"

GLOBAL_LIST_EMPTY(whitelist)
GLOBAL_LIST_EMPTY(whitelist_jobconfig)

/**
* The config/whitelist_jobconfig.json file contains a list that associates a job name with a whitelist_status.
* A job name in that case is any rank that /proc/jobban_isbanned(player, rank) checks for.
* The status needs to be present in the ss13_whitelist_statuses table and assigned to the players that should have the whitelist.
* This system only works with the sql based whitelists.
* The file based whitelists are still supported but it is not possible to assign specific whitelists to specific players. (its either all or nothing)
*/

/hook/startup/proc/loadWhitelist()
	if (GLOB.config.usewhitelist)
		load_whitelist_jobconfig()
		load_whitelist()
	return 1

/proc/load_whitelist_jobconfig()
	if(fexists("config/whitelist_jobconfig.json"))
		LOG_DEBUG("Whitelist JobConfig: Loading from json")
		try
			GLOB.whitelist_jobconfig = json_decode(file2text("config/whitelist_jobconfig.json"))
		catch(var/exception/e)
			LOG_DEBUG("Whitelist JobConfig: Failed to load whitelist_jobconfig.json: [e]")

/proc/load_whitelist()
	if (GLOB.config.sql_whitelists)
		if (!establish_db_connection(GLOB.dbcon))
			//Continue with the old code if we have no database.
			log_world("ERROR: Database connection failed while loading whitelists. Reverting to legacy system.")
			GLOB.config.sql_whitelists = 0
		else
			return

	GLOB.whitelist = file2list(WHITELISTFILE)
	if (!GLOB.whitelist.len)
		GLOB.whitelist = null

/proc/check_whitelist_rank(mob/M, var/rank)
	if (length(GLOB.whitelist_jobconfig))
		if (rank in GLOB.whitelist_jobconfig)
			return check_whitelist(M, GLOB.whitelist_jobconfig[rank])
		else
			return TRUE //If the rank does not exist in the whitelist config, the rank isnt whitelisted
	else
		return TRUE //If the whitelist_jobconfig isnt loaded, there are no whitelists

/proc/check_whitelist(mob/M, var/whitelist_id = 1)
	if(!GLOB.config.usewhitelist)
		return TRUE

	if (GLOB.config.sql_whitelists)
		if (M.client && M.client.whitelist_status)
			return (M.client.whitelist_status & whitelist_id)

		return 0
	else
		if (!GLOB.whitelist)
			return 0
		return ("[M.ckey]" in GLOB.whitelist)

GLOBAL_LIST_EMPTY(alien_whitelist)

/hook/startup/proc/loadAlienWhitelist()
	if (GLOB.config.usealienwhitelist)
		load_alienwhitelist()
	return 1

/proc/load_alienwhitelist()
	if (GLOB.config.sql_whitelists)
		if (!establish_db_connection(GLOB.dbcon))
			//Continue with the old code if we have no database.
			log_world("ERROR: Database connection failed while loading alien whitelists. Reverting to legacy system.")
			GLOB.config.sql_whitelists = 0
		else
			var/datum/db_query/query = SSdbcore.NewQuery("SELECT status_name, flag FROM ss13_whitelist_statuses")
			query.Execute()

			while (query.NextRow())
				if (query.item[1] in GLOB.whitelisted_species)
					GLOB.whitelisted_species[query.item[1]] = text2num(query.item[2])

			qdel(query)

			return

	var/text = file2text("config/alienwhitelist.txt")
	if (!text)
		log_misc("Failed to load config/alienwhitelist.txt")
		return 0
	else
		GLOB.alien_whitelist = text2list(text, "\n")
		return 1

/proc/is_alien_whitelisted(mob/M, var/species)
	if (!GLOB.config.usealienwhitelist)
		return 1

	if (!M || !species)
		return 0

	if(istype(species, /datum/species))
		var/datum/species/S = species
		if(!(S.spawn_flags & IS_WHITELISTED))
			return 1
		species = S.name

	else
		var/datum/species/S = GLOB.all_species[species]
		if(S && !(S.spawn_flags & IS_WHITELISTED))
			return 1

	if (!GLOB.alien_whitelist && !GLOB.config.sql_whitelists)
		return 0

	if (GLOB.config.sql_whitelists)
		if (M.client && M.client.whitelist_status)
			return (M.client.whitelist_status & GLOB.whitelisted_species[species])
	else
		if (M && species)
			for (var/s in GLOB.alien_whitelist)
				if (findtext(s,"[M.ckey] - [species]"))
					return 1
				if (findtext(s,"[M.ckey] - All"))
					return 1
	return 0

/**
 * A centralized proc for checking whether or not a player is fit for playing
 * any antag role or job role dependant on their ckey's age, job's age restriction,
 * and config settings.
 *
 * @param	C The client object whose age we want to check. Can also be a mob.
 * @param	job The job name/antag role name we want to check against.
 *
 * @return	Days left until the player can play the role if they're too young.
 *			0 if they're old enough.
 */
/proc/player_old_enough_for_role(client/C, job)
	if (!job || !C)
		return 0

	if (ismob(C))
		var/mob/M = C
		C = M.client

	if (!istype(C) || C.holder)
		return 0

	if(!establish_db_connection(GLOB.dbcon))
		return 0

	var/age_to_beat = 0

	// Assume it's an antag role.
	if (GLOB.bantype_to_antag_age[lowertext(job)] && GLOB.config.use_age_restriction_for_antags)
		age_to_beat = GLOB.bantype_to_antag_age[lowertext(job)]

	// Assume it's a job instead!
	if (!age_to_beat)
		var/datum/job/J = SSjobs.GetJob(job)
		if (J && GLOB.config.use_age_restriction_for_jobs)
			age_to_beat = J.minimal_player_age

	var/diff = age_to_beat - C.player_age
	return (diff > 0) ? diff : 0

#undef WHITELISTFILE
