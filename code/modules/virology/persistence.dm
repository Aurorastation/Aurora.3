/datum/controller/subsystem/processing/disease
	var/list/illnesses_by_id
	var/list/rotation_pool
	var/rotation_visit
	var/rotation_completed_at = 0
	var/rotation_sector
	var/sector_seen_at = 0
	var/rotation_loading = FALSE
	var/outbreak_busy = FALSE
	var/singleton/virology_illness/outbreak_illness
	var/outbreak_follow_ups = 0
	var/list/outbreak_characters = list()

/datum/controller/subsystem/processing/disease/proc/catalog()
	if(!illnesses_by_id)
		illnesses_by_id = list()
		for(var/illness_path in subtypesof(/singleton/virology_illness))
			var/singleton/virology_illness/profile = GET_SINGLETON(illness_path)
			illnesses_by_id[profile.id] = profile
	return illnesses_by_id

/// Return midnight after the latest group of consecutive scheduled weekdays.
/datum/controller/subsystem/processing/disease/proc/latest_completed_visit(now, list/scheduled)
	if(!length(scheduled) || length(scheduled) >= 7)
		return 0
	var/today = GLOB.all_days.Find(time2text(now, "Day"))
	if(!today)
		return 0
	for(var/days_back = 1 to 7)
		var/day_index = ((today - days_back + 6) % 7) + 1
		var/next_index = (day_index % 7) + 1
		if(GLOB.all_days[day_index] in scheduled && !(GLOB.all_days[next_index] in scheduled))
			var/midnight = now - (now % (1 DAYS))
			return midnight - (days_back - 1) * (1 DAYS)
	return 0

/datum/controller/subsystem/processing/disease/proc/refresh_rotation()
	if(rotation_loading || !SSatlas.current_map?.ports_of_call || !SSatlas.current_sector || !SSdbcore.Connect())
		return FALSE
	rotation_loading = TRUE
	. = load_or_rotate()
	rotation_loading = FALSE

/datum/controller/subsystem/processing/disease/proc/load_or_rotate()
	var/list/profiles = catalog()
	var/now = world.realtime
	var/sector = "[SSatlas.current_sector.type]"
	if(!rotation_pool)
		var/datum/db_query/query = SSdbcore.NewQuery("SELECT visit_id, completed_at, pool, sector_key, sector_seen_at FROM ss13_virology_rotation WHERE id = 1")
		if(!query.Execute())
			qdel(query)
			return FALSE
		if(query.NextRow())
			rotation_visit = query.item[1]
			rotation_completed_at = text2num(query.item[2])
			rotation_pool = json_decode(query.item[3])
			rotation_sector = query.item[4]
			sector_seen_at = text2num(query.item[5])
		qdel(query)
	var/new_seen_at = sector_seen_at
	if(rotation_sector && rotation_sector != sector)
		new_seen_at = now
	var/completed_at = latest_completed_visit(now, SSatlas.current_sector.scheduled_port_visits)
	var/list/new_pool = rotation_pool
	var/new_visit = rotation_visit
	var/new_completed_at = rotation_completed_at
	if(!length(rotation_pool) || (completed_at >= new_seen_at && completed_at > rotation_completed_at))
		var/list/available = list()
		for(var/id in profiles)
			available += id
		new_pool = list()
		var/list/fresh = rotation_pool ? available - rotation_pool : available.Copy()
		if(length(fresh))
			var/first = pick(fresh)
			new_pool += first
			available -= first
		while(length(new_pool) < 2 && length(available))
			var/next_id = pick(available)
			new_pool += next_id
			available -= next_id
		new_completed_at = max(completed_at, rotation_completed_at)
		new_visit = "[sector]|[new_completed_at]"
	if(new_pool == rotation_pool && sector == rotation_sector)
		return TRUE
	var/datum/db_query/save = SSdbcore.NewQuery({"INSERT INTO ss13_virology_rotation
		(id, visit_id, completed_at, pool, sector_key, sector_seen_at)
		VALUES (1, :visit, :completed, :pool, :sector, :seen)
		ON DUPLICATE KEY UPDATE visit_id = VALUES(visit_id), completed_at = VALUES(completed_at),
			pool = VALUES(pool), sector_key = VALUES(sector_key), sector_seen_at = VALUES(sector_seen_at)"},
		list("visit" = new_visit, "completed" = new_completed_at, "pool" = json_encode(new_pool), "sector" = sector, "seen" = new_seen_at))
	var/saved = save.Execute()
	qdel(save)
	if(!saved)
		return FALSE
	rotation_pool = new_pool
	rotation_visit = new_visit
	rotation_completed_at = new_completed_at
	rotation_sector = sector
	sector_seen_at = new_seen_at
	return TRUE

/datum/controller/subsystem/processing/disease/proc/restore_case(mob/living/carbon/human/patient)
	if(QDELETED(patient) || !patient.can_have_virology_case() || patient.virology_loading || patient.virology_case || !SSdbcore.Connect())
		return
	patient.virology_loading = TRUE
	var/datum/db_query/query = SSdbcore.NewQuery(
		"SELECT illness_id, onset_at, treated_at, recovery_at FROM ss13_virology_cases WHERE char_id = :char AND recovery_at > :now",
		list("char" = patient.character_id, "now" = world.realtime))
	if(query.Execute() && !QDELETED(patient) && patient.can_have_virology_case())
		patient.virology_loaded = TRUE
		if(query.NextRow())
			var/list/profiles = catalog()
			var/singleton/virology_illness/profile = profiles[query.item[1]]
			if(profile)
				new /datum/virology_case(patient, profile, text2num(query.item[2]), text2num(query.item[3]), text2num(query.item[4]))
			else
				patient.virology_loaded = FALSE
				log_world("Unknown saved virology illness ID: [query.item[1]].")
	qdel(query)
	if(!QDELETED(patient))
		patient.virology_loading = FALSE

/datum/controller/subsystem/processing/disease/proc/start_case(mob/living/carbon/human/patient, singleton/virology_illness/profile)
	if(QDELETED(patient) || !patient.can_have_virology_case() || patient.virology_loading || patient.virology_case || !SSdbcore.Connect())
		return FALSE
	patient.virology_loading = TRUE
	var/now = world.realtime
	var/recovery = now + profile.early_duration + profile.peak_duration + profile.recovery_duration
	var/datum/db_query/query = SSdbcore.NewQuery({"INSERT INTO ss13_virology_cases (char_id, illness_id, onset_at, treated_at, recovery_at)
		VALUES (:char, :illness, :onset, 0, :recovery)
		ON DUPLICATE KEY UPDATE
			illness_id = IF(recovery_at <= VALUES(onset_at), VALUES(illness_id), illness_id),
			treated_at = IF(recovery_at <= VALUES(onset_at), 0, treated_at),
			onset_at = IF(recovery_at <= VALUES(onset_at), VALUES(onset_at), onset_at),
			recovery_at = IF(recovery_at <= VALUES(onset_at), VALUES(recovery_at), recovery_at)"},
		list("char" = patient.character_id, "illness" = profile.id, "onset" = now, "recovery" = recovery))
	var/saved = query.Execute()
	qdel(query)
	if(QDELETED(patient))
		return FALSE
	patient.virology_loading = FALSE
	if(saved)
		restore_case(patient)
	return patient.virology_case?.onset_at == now && patient.virology_case.illness == profile

/datum/controller/subsystem/processing/disease/proc/update_case(datum/virology_case/case, treated, recovery)
	if(!SSdbcore.Connect() || !case.patient?.character_id)
		return FALSE
	var/datum/db_query/query = SSdbcore.NewQuery(
		"UPDATE ss13_virology_cases SET treated_at = :treated, recovery_at = :recovery WHERE char_id = :char AND onset_at = :onset",
		list("char" = case.patient.character_id, "onset" = case.onset_at, "treated" = treated, "recovery" = recovery))
	. = query.Execute()
	qdel(query)
