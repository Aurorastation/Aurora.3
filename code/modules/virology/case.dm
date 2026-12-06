#define VIROLOGY_EARLY 1
#define VIROLOGY_PEAK 2
#define VIROLOGY_RECOVERY 3

/mob/living/carbon/human
	var/datum/virology_case/virology_case
	/// A database operation is already reading or changing this character's case.
	var/virology_loading = FALSE
	var/virology_loaded = FALSE

/mob/living/carbon/human/proc/can_have_virology_case()
	return character_id && stat != DEAD && !isSynthetic()

/datum/virology_case
	var/mob/living/carbon/human/patient
	var/singleton/virology_illness/illness
	var/onset_at
	var/treated_at
	var/recovery_at
	var/current_stage = 0
	var/list/current_symptoms
	var/list/next_pulse = list()
	var/busy = FALSE

/datum/virology_case/New(mob/living/carbon/human/host, singleton/virology_illness/profile, onset, treated, recovery)
	patient = host
	illness = profile
	onset_at = onset
	treated_at = treated
	recovery_at = recovery
	host.virology_case = src
	START_PROCESSING(SSdisease, src)

/datum/virology_case/Destroy()
	STOP_PROCESSING(SSdisease, src)
	if(patient?.virology_case == src)
		patient.virology_case = null
	patient = null
	return ..()

/datum/virology_case/proc/stage_at(now)
	if(now >= recovery_at)
		return 0
	if(treated_at || now >= onset_at + illness.early_duration + illness.peak_duration)
		return VIROLOGY_RECOVERY
	if(now >= onset_at + illness.early_duration)
		return VIROLOGY_PEAK
	return VIROLOGY_EARLY

/datum/virology_case/process(seconds_per_tick)
	if(busy)
		return
	if(QDELETED(patient) || patient.stat == DEAD)
		qdel(src)
		return
	var/now = world.realtime
	var/stage = stage_at(now)
	if(!stage)
		to_chat(patient, SPAN_NOTICE("The last of your symptoms have cleared."))
		qdel(src)
		return
	if(stage != current_stage)
		var/list/previous = current_symptoms
		switch(stage)
			if(VIROLOGY_EARLY)
				current_symptoms = illness.early_symptoms
			if(VIROLOGY_PEAK)
				current_symptoms = illness.peak_symptoms
			if(VIROLOGY_RECOVERY)
				current_symptoms = illness.recovery_symptoms
		current_stage = stage
		next_pulse.Cut()
		for(var/symptom_path in current_symptoms)
			var/singleton/virology_symptom/symptom = GET_SINGLETON(symptom_path)
			if(isnull(previous) || current_symptoms[symptom_path] > previous[symptom_path])
				to_chat(patient, SPAN_WARNING(symptom.onset_message))
			if(symptom.pulse_interval)
				next_pulse[symptom_path] = now + symptom.pulse_interval
	for(var/symptom_path in next_pulse)
		if(now < next_pulse[symptom_path])
			continue
		var/singleton/virology_symptom/symptom = GET_SINGLETON(symptom_path)
		next_pulse[symptom_path] = now + symptom.pulse_interval
		if(patient.client && patient.stat == CONSCIOUS)
			symptom.pulse(patient, current_symptoms[symptom_path])

/datum/virology_case/proc/treat(illness_id)
	var/now = world.realtime
	if(busy || treated_at || !stage_at(now) || illness.id != illness_id || !illness.treated_recovery_duration)
		return FALSE
	busy = TRUE
	var/new_recovery = min(recovery_at, now + illness.treated_recovery_duration)
	var/saved = SSdisease.update_case(src, now, new_recovery)
	busy = FALSE
	if(!saved)
		return FALSE
	treated_at = now
	recovery_at = new_recovery
	return TRUE

/datum/virology_case/proc/clear()
	if(busy)
		return FALSE
	busy = TRUE
	var/saved = SSdisease.update_case(src, treated_at, world.realtime)
	busy = FALSE
	if(!saved)
		return FALSE
	if(!QDELETED(src))
		qdel(src)
	return TRUE

#undef VIROLOGY_EARLY
#undef VIROLOGY_PEAK
#undef VIROLOGY_RECOVERY
