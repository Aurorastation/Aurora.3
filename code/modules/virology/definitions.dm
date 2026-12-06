/singleton/virology_symptom
	/// What the character feels when the symptom first appears or worsens.
	var/onset_message
	/// Interval for recurring symptoms. Zero means the symptom only gives an onset clue.
	var/pulse_interval = 0

/singleton/virology_symptom/proc/pulse(mob/living/carbon/human/patient, intensity)
	return

/singleton/virology_symptom/chills
	onset_message = "A chill runs through you."

/singleton/virology_symptom/fever
	onset_message = "You feel feverish and flushed."

/singleton/virology_symptom/headache
	onset_message = "A headache is coming on."

/singleton/virology_symptom/cough
	onset_message = "You feel a tickle in your throat."
	pulse_interval = 45 SECONDS

/singleton/virology_symptom/cough/pulse(mob/living/carbon/human/patient, intensity)
	patient.emote("cough")

/singleton/virology_symptom/hoarseness
	onset_message = "Your throat feels scratchy and your voice sounds hoarse."

/singleton/virology_symptom/fatigue
	onset_message = "Even small exertions leave you feeling tired."

/singleton/virology_symptom/dizziness
	onset_message = "The room feels unsteady."
	pulse_interval = 50 SECONDS

/singleton/virology_symptom/dizziness/pulse(mob/living/carbon/human/patient, intensity)
	// Existing dizziness decays on its own. Never refresh a stronger effect from another source.
	if(patient.dizziness < 100)
		patient.make_dizzy(110 + 15 * intensity - patient.dizziness)

/singleton/virology_symptom/nausea
	onset_message = "Your stomach turns."
	pulse_interval = 1 MINUTE

/singleton/virology_symptom/nausea/pulse(mob/living/carbon/human/patient, intensity)
	to_chat(patient, SPAN_WARNING("A wave of nausea passes over you."))

/singleton/virology_symptom/blurred_vision
	onset_message = "Your vision goes out of focus."
	pulse_interval = 1 MINUTE

/singleton/virology_symptom/blurred_vision/pulse(mob/living/carbon/human/patient, intensity)
	patient.apply_effects(eyeblur = intensity)

/singleton/virology_symptom/muscle_aches
	onset_message = "Your muscles feel sore."

/singleton/virology_symptom/light_sensitivity
	onset_message = "Bright lights are uncomfortable to look at."

/singleton/virology_illness
	/// Stable database identifier. Keep this value when moving or renaming a type.
	var/id
	var/name
	var/screen_result
	var/assay_result
	var/list/early_symptoms
	var/list/peak_symptoms
	var/list/recovery_symptoms
	var/early_duration = 3 MINUTES
	var/peak_duration = 20 MINUTES
	var/recovery_duration = 30 MINUTES
	/// Zero if a matched dose is unavailable.
	var/treated_recovery_duration = 0
	var/follow_up_limit = 0

/singleton/virology_illness/deck_fever
	id = "deck_fever"
	name = "Deck Fever"
	screen_result = "Fever pattern. Provide supportive care and monitor symptoms. An assay can distinguish similar presentations."
	assay_result = "Supportive care is indicated. Recheck symptoms before clearing for duty."
	early_symptoms = list(/singleton/virology_symptom/chills = 1, /singleton/virology_symptom/headache = 1)
	peak_symptoms = list(/singleton/virology_symptom/fever = 2, /singleton/virology_symptom/muscle_aches = 1)
	recovery_symptoms = list(/singleton/virology_symptom/fatigue = 1)

/singleton/virology_illness/glasslight
	id = "glasslight"
	name = "Glasslight Syndrome"
	screen_result = "Fever pattern. Provide supportive care and monitor symptoms. An assay can distinguish similar presentations."
	assay_result = "A matched dose can ease the visual disturbance and shorten recovery."
	treated_recovery_duration = 3 MINUTES
	early_symptoms = list(/singleton/virology_symptom/chills = 1, /singleton/virology_symptom/headache = 1)
	peak_symptoms = list(/singleton/virology_symptom/blurred_vision = 2, /singleton/virology_symptom/light_sensitivity = 1)
	recovery_symptoms = list(/singleton/virology_symptom/headache = 1)

/singleton/virology_illness/dry_voice
	id = "dry_voice"
	name = "Dry Voice"
	screen_result = "Screen recent close contacts and use the Isolation Ward while symptoms are active."
	assay_result = "Supportive care is indicated. Screen recent close contacts before clearing the patient for duty."
	follow_up_limit = 2
	early_symptoms = list(/singleton/virology_symptom/hoarseness = 1)
	peak_symptoms = list(/singleton/virology_symptom/cough = 1, /singleton/virology_symptom/fatigue = 1)
	recovery_symptoms = list(/singleton/virology_symptom/hoarseness = 1)

/singleton/virology_illness/drift_sickness
	id = "drift_sickness"
	name = "Drift Sickness"
	screen_result = "Balance disturbance. Offer assistance reaching Medical and keep the patient under observation."
	assay_result = "Provide supportive care and reassess balance before clearing for duty."
	early_symptoms = list(/singleton/virology_symptom/fatigue = 1, /singleton/virology_symptom/dizziness = 1)
	peak_symptoms = list(/singleton/virology_symptom/nausea = 1, /singleton/virology_symptom/dizziness = 2)
	recovery_symptoms = list(/singleton/virology_symptom/fatigue = 1)
