#define MEDIBOT_TREATMENT_BANDAGE "bandage"
#define MEDIBOT_TREATMENT_DISINFECT "disinfect"
#define MEDIBOT_TREATMENT_SALVE "salve"
#define MEDIBOT_TREATMENT_SPLINT "splint"
#define MEDIBOT_TREATMENT_INJECT "inject"
#define MEDIBOT_TREATMENT_BEAKER "beaker"
#define MEDIBOT_TREATMENT_TRIAGE "triage"

#define MEDIBOT_MAX_BANDAGES 20
#define MEDIBOT_MAX_OINTMENT 20
#define MEDIBOT_MAX_SPLINTS 5
#define MEDIBOT_MAX_MEDICINE 60
/// Units of sterilizine used to disinfect one wound
#define MEDIBOT_STERILIZINE_PER_WOUND 2

/// Time taken to treat a wound or give an injection, deliberately slower than a trained medic
#define MEDIBOT_TREATMENT_TIME (3 SECONDS)
#define MEDIBOT_TRIAGE_TIME (1 SECONDS)
/// Pause between pointing at a new patient and speaking to them, so the two messages do not overlap
#define MEDIBOT_GREETING_DELAY (0.5 SECONDS)
/// How long before we will report treating the same patient on the radio again
#define MEDIBOT_REPORT_COOLDOWN (5 MINUTES)
/// Splinting takes longer than other treatments, as it does for people
#define MEDIBOT_SPLINT_TIME (7 SECONDS)

/// Wounds below this damage are only treated if they are bleeding
#define MEDIBOT_MINOR_WOUND_DAMAGE 5
/// Wounds below this damage cannot get infected, so they are not disinfected
#define MEDIBOT_INFECTABLE_WOUND_DAMAGE 10
/// Total limb pain at which perconol is given
#define MEDIBOT_PAIN_THRESHOLD 30
/// Added to the healing threshold for oxygen loss, which is less worrying than other damage in small amounts
#define MEDIBOT_OXYGEN_THRESHOLD_OFFSET 15

#define MEDIBOT_TRIAGE_YELLOW_BRAIN_DAMAGE 20
#define MEDIBOT_TRIAGE_YELLOW_DAMAGE 40
#define MEDIBOT_TRIAGE_YELLOW_TOX_OXY 30

// How badly a patient needs us, higher first
#define MEDIBOT_URGENCY_DEAD 0
#define MEDIBOT_URGENCY_NONE 1
#define MEDIBOT_URGENCY_MINOR 2
#define MEDIBOT_URGENCY_SERIOUS 3
#define MEDIBOT_URGENCY_BLEEDING 4
#define MEDIBOT_URGENCY_CRITICAL 5
/// How much more urgent someone else must be before we leave our current patient for them
#define MEDIBOT_URGENCY_SWITCH_MARGIN 2
/// How often we look for someone worse off while we already have a patient
#define MEDIBOT_RESCAN_INTERVAL (5 SECONDS)
/// How long we ignore a patient we could not get to
#define MEDIBOT_UNREACHABLE_TIMEOUT (30 SECONDS)

/// A single step of first aid which a medibot intends to perform on a patient
/datum/medibot_treatment
	/// One of the `MEDIBOT_TREATMENT_*` values
	var/action
	/// The limb being treated, for bandaging, disinfecting, salving and splinting
	var/obj/item/organ/external/limb
	/// The wound being treated, for bandaging and disinfecting
	var/datum/wound/wound
	/// Typepath of the reagent being injected
	var/reagent_type
	/// The body zone being injected into
	var/injection_zone
	/// The triage tag being applied
	var/triage_tag

/**
 * Sets up a step of treatment
 *
 * * action - One of the `MEDIBOT_TREATMENT_*` values
 * * limb - The limb being treated, if any
 * * wound - The wound being treated, if any
 */
/datum/medibot_treatment/New(action, obj/item/organ/external/limb, datum/wound/wound)
	src.action = action
	src.limb = limb
	src.wound = wound

/**
 * Whether this is the same step of treatment as another
 *
 * * other - The step to compare against
 *
 * Returns `TRUE` or `FALSE`
 */
/datum/medibot_treatment/proc/matches(datum/medibot_treatment/other)
	return action == other.action && limb == other.limb && wound == other.wound && reagent_type == other.reagent_type && triage_tag == other.triage_tag

/mob/living/bot/medbot
	name = "Medibot"
	desc = "A little medical robot. He looks somewhat underwhelmed."
	icon_state = "medibot0"
	req_one_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/robotics::id)
	botcard_access = list(/datum/access/horizon/medical::id, /datum/access/horizon/morgue::id, /datum/access/horizon/surgery::id, /datum/access/horizon/pharmacy::id, /datum/access/horizon/virology::id, /datum/access/horizon/genetics::id)

	var/obj/item/storage/firstaid/firstaid_item

	//AI vars
	var/frustration = 0
	var/list/path = list()
	var/mob/living/carbon/human/patient = null
	var/mob/ignored = list() // Used by emag
	var/last_newpatient_speak = 0
	var/message = null
	var/speech = 0

	//Healing vars
	var/obj/item/reagent_containers/glass/reagent_glass = null //Can be set to draw from this for reagents.
	var/currently_healing = 0
	var/injection_amount = 10 //How much reagent do we inject at a time?
	var/heal_threshold = 10 //Start healing when they have this much damage in a category
	var/use_beaker = 0 //Use reagents in beaker instead of default treatment agents.
	var/treatment_emag = /singleton/reagent/toxin
	/// Whether treating a patient is reported on the Medical radio channel
	var/declare_treatment = TRUE
	/// Whether this medibot applies triage tags to its patients
	var/triage_enabled = TRUE
	/// Whether this medibot gives injections. Emagging it overrides this.
	var/injection_enabled = TRUE
	/// Whether this medibot dresses wounds, using gauze, ointment and antiseptic
	var/bandaging_enabled = TRUE
	/// Whether this medibot splints broken limbs
	var/splinting_enabled = TRUE
	/// Whether this medibot says what it is doing as it treats someone
	var/narrate_treatment = TRUE
	/// The last thing we said about our work, so that we do not repeat it for every wound on a limb
	var/last_narration
	/// Whether this medibot plays recorded voice lines to go with what it does
	var/chatter = TRUE
	/// The last patient we beeped about, so that we do not beep again each time we lose and find them
	var/datum/weakref/last_noticed_patient
	/// The last patient whose treatment we reported on the radio
	var/datum/weakref/last_reported_patient
	/// The `world.time` at which we last reported a treatment
	var/last_report_time
	/// The `world.time` at which we may next look for someone worse off than our patient
	var/next_rescan_time
	/**
	 * Patients we recently could not get to
	 *
	 * Key is a `/datum/weakref` to a `/mob/living/carbon/human`, value is the `world.time` at which to try them again
	 */
	var/list/unreachable_patients = list()

	//Supplies
	/// Number of wounds which can still be bandaged
	var/bandage_charges = 0
	/// Number of limbs which can still be salved
	var/ointment_charges = 0
	/// Number of broken limbs which can still be splinted
	var/splint_charges = 0
	/// Stored medicine. Key is a `/singleton/reagent` typepath, value is the number of units left
	var/list/medicine_stock = list(
		/singleton/reagent/inaprovaline = 0,
		/singleton/reagent/bicaridine = 0,
		/singleton/reagent/kelotane = 0,
		/singleton/reagent/dylovene = 0,
		/singleton/reagent/dexalin = 0,
		/singleton/reagent/perconol = 0,
		/singleton/reagent/sterilizine = 0,
	)

/mob/living/bot/medbot/Initialize()
	var/list/firstaid_types = typesof(/obj/item/storage/firstaid)
	var/firstaid_to_use = pick(firstaid_types)
	firstaid_item = new firstaid_to_use(src)

	. = ..()


/// A medibot which starts with a full set of supplies, for mappers and admins
/mob/living/bot/medbot/prefilled

/mob/living/bot/medbot/prefilled/Initialize()
	. = ..()
	bandage_charges = MEDIBOT_MAX_BANDAGES
	ointment_charges = MEDIBOT_MAX_OINTMENT
	splint_charges = MEDIBOT_MAX_SPLINTS
	for(var/reagent_type in medicine_stock)
		medicine_stock[reagent_type] = MEDIBOT_MAX_MEDICINE

/mob/living/bot/medbot/Destroy()
	patient = null
	QDEL_NULL(reagent_glass)
	QDEL_NULL(firstaid_item)
	return ..()

/mob/living/bot/medbot/think()
	if(pAI) // no AI if we have a pAI installed
		return

	..()
	if(!on)
		return

	if(speech && prob(1))
		say(message)

	if(patient && !currently_healing && world.time >= next_rescan_time)
		switch_to_worse_patient()

	if(!patient)
		var/mob/living/carbon/human/new_patient = find_patient()
		if(new_patient)
			set_patient(new_patient)
		return

	if(Adjacent(patient))
		if(!currently_healing)
			INVOKE_ASYNC(src, PROC_REF(UnarmedAttack), patient)
		return

	if(path.len && (get_dist(patient, path[path.len]) > 2)) // We have a path, but it's off
		path = list()
	if(!path.len && (get_dist(src, patient) > 1))
		path = get_path_to(src, patient, 30, 0, botcard.GetAccess())
		if(!length(path))
			path = list()
	if(path.len)
		icon_state = "medibots"
		var/turf/next_step = path[1]
		if(step_to(src, next_step) && get_turf(src) == next_step)
			path.Cut(1, 2)
			frustration = 0
		else
			++frustration
	else // No way there, such as when they are behind a window
		++frustration

	if(frustration > 8)
		unreachable_patients[WEAKREF(patient)] = world.time + MEDIBOT_UNREACHABLE_TIMEOUT
		drop_patient()
	else if(get_dist(src, patient) > 7)
		drop_patient()

/**
 * Finds whoever in view needs us most, preferring the closest of those equally badly off
 *
 * Returns a `/mob/living/carbon/human`, or null if there is nobody we can help
 */
/mob/living/bot/medbot/proc/find_patient()
	var/mob/living/carbon/human/best_candidate
	var/best_urgency
	var/best_distance

	for(var/mob/living/carbon/human/candidate in view(7, src))
		var/datum/weakref/candidate_reference = WEAKREF(candidate)
		if(unreachable_patients[candidate_reference] > world.time && !Adjacent(candidate))
			continue

		// Ranking is cheaper than working out a treatment, so only do that for someone who would win.
		var/urgency = get_urgency(candidate)
		var/distance = get_dist(src, candidate)
		if(best_candidate && (urgency < best_urgency || (urgency == best_urgency && distance >= best_distance)))
			continue
		if(!get_treatment(candidate))
			continue

		best_candidate = candidate
		best_urgency = urgency
		best_distance = distance

	return best_candidate

/**
 * Ranks how badly a patient needs us
 *
 * * target - The patient being assessed
 *
 * Returns one of the `MEDIBOT_URGENCY_*` values
 */
/mob/living/bot/medbot/proc/get_urgency(mob/living/carbon/human/target)
	// An emagged medibot does not care who it gets.
	if(emagged)
		return MEDIBOT_URGENCY_NONE

	var/condition = assess_triage(target)
	if(condition == TRIAGE_BLACK)
		return MEDIBOT_URGENCY_DEAD
	if(condition == TRIAGE_RED)
		return MEDIBOT_URGENCY_CRITICAL

	for(var/obj/item/organ/external/limb as anything in target.organs)
		if(limb.status & ORGAN_BLEEDING)
			return MEDIBOT_URGENCY_BLEEDING

	switch(condition)
		if(TRIAGE_YELLOW)
			return MEDIBOT_URGENCY_SERIOUS
		if(TRIAGE_GREEN)
			return MEDIBOT_URGENCY_MINOR
	return MEDIBOT_URGENCY_NONE

/// Leaves our current patient if someone in view is much worse off
/mob/living/bot/medbot/proc/switch_to_worse_patient()
	next_rescan_time = world.time + MEDIBOT_RESCAN_INTERVAL

	var/mob/living/carbon/human/candidate = find_patient()
	if(!candidate || candidate == patient)
		return
	if(get_urgency(candidate) < get_urgency(patient) + MEDIBOT_URGENCY_SWITCH_MARGIN)
		return

	set_patient(candidate)

/**
 * Takes on a new patient, letting people know we have noticed them
 *
 * * new_patient - The patient to take on
 */
/mob/living/bot/medbot/proc/set_patient(mob/living/carbon/human/new_patient)
	patient = new_patient
	path = list()
	frustration = 0
	last_narration = null
	next_rescan_time = world.time + MEDIBOT_RESCAN_INTERVAL
	if(new_patient.stat == DEAD)
		return

	var/is_due_greeting = last_newpatient_speak + 30 SECONDS < world.time
	var/datum/weakref/patient_reference = WEAKREF(new_patient)
	if(is_due_greeting || patient_reference != last_noticed_patient)
		last_noticed_patient = patient_reference
		playsound(src, 'sound/machines/boop1.ogg', 50)

	if(is_due_greeting)
		custom_emote(VISIBLE_MESSAGE, "points at [new_patient.name].")
		addtimer(CALLBACK(src, PROC_REF(greet_patient), new_patient.name), MEDIBOT_GREETING_DELAY)
		last_newpatient_speak = world.time

/// Gives up on our current patient
/mob/living/bot/medbot/proc/drop_patient()
	patient = null
	path = list()
	frustration = 0
	icon_state = "medibot[on]"

/**
 * Says a line, along with its recorded voice line if chatter is on
 *
 * * text - What to say
 * * voice_line - The sound file to play alongside it
 */
/mob/living/bot/medbot/proc/say_line(text, voice_line)
	say(text)
	if(chatter && voice_line)
		playsound(src, voice_line, 50)

/**
 * Calls out to a patient we have just noticed
 *
 * * patient_name - The name of the patient
 */
/mob/living/bot/medbot/proc/greet_patient(patient_name)
	if(!on)
		return

	switch(rand(1, 3))
		if(1)
			say_line("Hey, [patient_name]! Hold on, I'm coming.", 'sound/voice/medbot/mcoming.ogg')
		if(2)
			say_line("Wait [patient_name]! I want to help!", 'sound/voice/medbot/mhelp.ogg')
		if(3)
			say_line("[patient_name], you appear to be injured!", 'sound/voice/medbot/minjured.ogg')

/**
 * Signs off once there is nothing more we can do for a living patient
 *
 * * target - The patient being treated
 */
/mob/living/bot/medbot/proc/say_farewell(mob/living/carbon/human/target)
	if(assess_triage(target) != TRIAGE_NONE)
		if(prob(50))
			say_line("Feel better soon!", 'sound/voice/medbot/mfeelbetter.ogg')
		else
			say("That's all I can do for now.")
		return

	switch(rand(1, 3))
		if(1)
			say_line("All patched up!", 'sound/voice/medbot/mpatchedup.ogg')
		if(2)
			say_line("Feel better soon!", 'sound/voice/medbot/mfeelbetter.ogg')
		if(3)
			say("An apple a day keeps me away.")

/mob/living/bot/medbot/UnarmedAttack(var/mob/living/carbon/human/H, var/proximity)
	. = ..()
	if(!.)
		return

	if(!on || currently_healing || !istype(H))
		return

	var/datum/medibot_treatment/treatment = get_treatment(H)
	if(!treatment)
		if(H.stat == DEAD)
			if(pAI)
				to_chat(pAI.pai, SPAN_WARNING("\The [H] is dead, you cannot help them now."))
			else
				say(pick("No! NO!", "Live, damnit! LIVE!", "I... I've never lost a patient before. Not today, I mean."))
		else
			say_farewell(H)
		patient = null
		return

	announce_treatment(H, treatment)
	currently_healing = TRUE
	update_icon()

	var/treatment_time = MEDIBOT_TREATMENT_TIME
	switch(treatment.action)
		if(MEDIBOT_TREATMENT_TRIAGE)
			treatment_time = MEDIBOT_TRIAGE_TIME
		if(MEDIBOT_TREATMENT_SPLINT)
			treatment_time = MEDIBOT_SPLINT_TIME
	if(treatment.injection_zone)
		// Thick suits with an injection port take longer to get through.
		treatment_time *= H.can_inject(src, FALSE, treatment.injection_zone)

	if(treatment_time && do_mob(src, H, treatment_time) && on)
		// The patient and our supplies may have changed while we were working.
		var/datum/medibot_treatment/current_treatment = get_treatment(H)
		if(current_treatment && current_treatment.matches(treatment))
			apply_treatment(H, current_treatment)

	currently_healing = FALSE
	update_icon()

/**
 * Says what we are doing, unless narration is off or we have only just said it
 *
 * * text - What to say
 */
/mob/living/bot/medbot/proc/narrate(text)
	if(!narrate_treatment || text == last_narration)
		return

	last_narration = text
	say(text)

/**
 * Picks the line we say when starting a step of treatment
 *
 * * target - The patient being treated
 * * treatment - The step being started
 *
 * Returns the line, or null if there is nothing to say yet
 */
/mob/living/bot/medbot/proc/get_narration(mob/living/carbon/human/target, datum/medibot_treatment/treatment)
	// An emagged medibot does not admit to what it is injecting.
	if(emagged)
		return "Hold still, [target.name]."

	switch(treatment.action)
		if(MEDIBOT_TREATMENT_BANDAGE)
			return "Bandaging your [treatment.limb.name], [target.name]."
		if(MEDIBOT_TREATMENT_DISINFECT)
			return "Disinfecting your [treatment.limb.name], [target.name]."
		if(MEDIBOT_TREATMENT_SALVE)
			return "Salving the burns on your [treatment.limb.name], [target.name]."
		if(MEDIBOT_TREATMENT_SPLINT)
			return "Splinting your [treatment.limb.name], [target.name]. Try not to move it."
		if(MEDIBOT_TREATMENT_INJECT)
			var/singleton/reagent/medicine = GET_SINGLETON(treatment.reagent_type)
			return "Injecting you with [medicine.name], [target.name]."
		if(MEDIBOT_TREATMENT_BEAKER)
			return "Injecting you from my beaker, [target.name]."

/**
 * Tells onlookers, and the Medical radio channel if enabled, what we are about to do
 *
 * * target - The patient being treated
 * * treatment - The step being started
 */
/mob/living/bot/medbot/proc/announce_treatment(mob/living/carbon/human/target, datum/medibot_treatment/treatment)
	var/narration = get_narration(target, treatment)
	if(narration)
		narrate(narration)

	switch(treatment.action)
		if(MEDIBOT_TREATMENT_BANDAGE)
			visible_message(SPAN_NOTICE("[src] starts bandaging [target]'s [treatment.limb.name]."))
		if(MEDIBOT_TREATMENT_DISINFECT)
			visible_message(SPAN_NOTICE("[src] starts disinfecting [target]'s [treatment.limb.name]."))
		if(MEDIBOT_TREATMENT_SALVE)
			visible_message(SPAN_NOTICE("[src] starts salving [target]'s [treatment.limb.name]."))
		if(MEDIBOT_TREATMENT_SPLINT)
			visible_message(SPAN_NOTICE("[src] starts splinting [target]'s [treatment.limb.name]."))
		if(MEDIBOT_TREATMENT_INJECT, MEDIBOT_TREATMENT_BEAKER)
			visible_message(SPAN_WARNING("[src] is trying to inject [target]!"))
		if(MEDIBOT_TREATMENT_TRIAGE)
			return

	report_treatment(target)

/**
 * Reports on the Medical radio channel that we are treating someone, once per patient
 *
 * * target - The patient being treated
 */
/mob/living/bot/medbot/proc/report_treatment(mob/living/carbon/human/target)
	if(!declare_treatment)
		return

	var/datum/weakref/target_reference = WEAKREF(target)
	if(target_reference == last_reported_patient && world.time < last_report_time + MEDIBOT_REPORT_COOLDOWN)
		return

	last_reported_patient = target_reference
	last_report_time = world.time
	radio_medical("Treating [target.name] in [get_area(src)].")

/**
 * Says something on the Medical radio channel, if we are on a station level
 *
 * * text - What to say
 */
/mob/living/bot/medbot/proc/radio_medical(text)
	// Announcements reach the station from anywhere, which would give away away sites and their visitors.
	var/turf/our_turf = get_turf(src)
	if(!our_turf || !is_station_level(our_turf.z))
		return

	GLOB.global_announcer.autosay(text, name, "Medical")

/**
 * Carries out a step of treatment and uses up the supplies for it
 *
 * * target - The patient being treated
 * * treatment - The step to carry out
 */
/mob/living/bot/medbot/proc/apply_treatment(mob/living/carbon/human/target, datum/medibot_treatment/treatment)
	switch(treatment.action)
		if(MEDIBOT_TREATMENT_BANDAGE)
			treatment.wound.bandage()
			bandage_charges--
			visible_message(SPAN_NOTICE("[src] bandages \a [treatment.wound.desc] on [target]'s [treatment.limb.name]."))
			playsound(src, SFX_RIP, 25)
			refresh_limb(target, treatment.limb)

		if(MEDIBOT_TREATMENT_DISINFECT)
			treatment.wound.disinfect()
			treatment.wound.germ_level = 0
			medicine_stock[/singleton/reagent/sterilizine] -= MEDIBOT_STERILIZINE_PER_WOUND
			visible_message(SPAN_NOTICE("[src] disinfects \a [treatment.wound.desc] on [target]'s [treatment.limb.name]."))

		if(MEDIBOT_TREATMENT_SALVE)
			treatment.limb.salve()
			ointment_charges--
			visible_message(SPAN_NOTICE("[src] salves the wounds on [target]'s [treatment.limb.name]."))
			playsound(src, SFX_OINTMENT, 25)
			refresh_limb(target, treatment.limb)

		if(MEDIBOT_TREATMENT_SPLINT)
			treatment.limb.status |= ORGAN_SPLINTED
			splint_charges--
			visible_message(SPAN_NOTICE("[src] splints [target]'s [treatment.limb.name]."))

		if(MEDIBOT_TREATMENT_INJECT)
			var/amount = injection_amount
			// The emagged reagent is synthesized, so it has no stock to run out of.
			if(!emagged)
				amount = min(amount, medicine_stock[treatment.reagent_type])
				medicine_stock[treatment.reagent_type] -= amount
			target.reagents.add_reagent(treatment.reagent_type, amount)
			playsound(src, 'sound/items/hypospray.ogg', 50)
			visible_message(SPAN_WARNING("[src] injects [target] with the syringe!"))

		if(MEDIBOT_TREATMENT_BEAKER)
			reagent_glass.reagents.trans_to_mob(target, get_safe_beaker_amount(target), CHEM_BLOOD)
			playsound(src, 'sound/items/hypospray.ogg', 50)
			visible_message(SPAN_WARNING("[src] injects [target] with the syringe!"))

		if(MEDIBOT_TREATMENT_TRIAGE)
			apply_triage_tag(target, treatment.triage_tag)

/**
 * Updates a limb's bleeding status and bandage overlay after it has been treated
 *
 * * target - The patient being treated
 * * limb - The limb which was treated
 */
/mob/living/bot/medbot/proc/refresh_limb(mob/living/carbon/human/target, obj/item/organ/external/limb)
	limb.update_damages()
	limb.bandage_level = limb.possible_bandage_level()
	target.update_bandages(TRUE)

/**
 * Tags a patient or clears their tag, calling for a doctor if they are critical
 *
 * * target - The patient being treated
 * * new_tag - The `TRIAGE_*` tag to apply, or `TRIAGE_NONE` to clear it
 */
/mob/living/bot/medbot/proc/apply_triage_tag(mob/living/carbon/human/target, new_tag)
	target.triage_tag = new_tag
	target.triage_tag_is_automatic = TRUE
	BITSET(target.hud_updateflag, HEALTH_HUD)
	target.handle_hud_list()
	// Someone we tagged earlier has since recovered.
	if(new_tag == TRIAGE_NONE)
		visible_message(SPAN_NOTICE("[src] removes [target]'s triage tag."))
		narrate("Clearing triage tag from [target.name].")
		return

	visible_message(SPAN_NOTICE("[src] tags [target] as <b>[new_tag]</b>."))
	if(new_tag != TRIAGE_RED)
		narrate("Tagging [target.name] as [new_tag].")
		return

	// A critical patient is called out even with narration off.
	playsound(src, 'sound/machines/ringer.ogg', 50)
	say("Tagging [target.name] as [new_tag]. [target.name] needs a doctor!")
	if(declare_treatment)
		radio_medical("[target.name] is in critical condition in [get_area(src)].")

/**
 * Picks the most urgent thing we can do for a patient with the supplies we have left
 *
 * * target - The patient being assessed
 *
 * Returns a `/datum/medibot_treatment`, or null if there is nothing we can do
 */
/mob/living/bot/medbot/proc/get_treatment(mob/living/carbon/human/target)
	if(isipc(target) || (target in ignored))
		return null

	if(emagged)
		return get_emag_treatment(target)

	if(target.stat == DEAD)
		return get_triage_treatment(target)

	. = get_wound_treatment(target, MEDIBOT_TREATMENT_BANDAGE, bleeding_only = TRUE)
	if(.)
		return

	. = get_triage_treatment(target)
	if(.)
		return

	. = get_splint_treatment(target)
	if(.)
		return

	. = get_wound_treatment(target, MEDIBOT_TREATMENT_DISINFECT)
	if(.)
		return

	. = get_wound_treatment(target, MEDIBOT_TREATMENT_BANDAGE)
	if(.)
		return

	. = get_wound_treatment(target, MEDIBOT_TREATMENT_SALVE)
	if(.)
		return

	return get_injection_treatment(target)

/**
 * Picks the injection an emagged medibot gives, ignoring safety and settings
 *
 * * target - The patient being assessed
 *
 * Returns a `/datum/medibot_treatment`, or null if the patient is dead or cannot be injected
 */
/mob/living/bot/medbot/proc/get_emag_treatment(mob/living/carbon/human/target)
	if(target.stat == DEAD)
		return null

	var/injection_zone = find_injection_zone(target)
	if(!injection_zone)
		return null

	var/datum/medibot_treatment/treatment = new(MEDIBOT_TREATMENT_INJECT)
	treatment.reagent_type = treatment_emag
	treatment.injection_zone = injection_zone
	return treatment

/**
 * Finds a wound which needs the given kind of first aid
 *
 * * target - The patient being assessed
 * * action - `MEDIBOT_TREATMENT_BANDAGE`, `MEDIBOT_TREATMENT_DISINFECT` or `MEDIBOT_TREATMENT_SALVE`
 * * bleeding_only - Whether to only consider bleeding wounds
 *
 * Returns a `/datum/medibot_treatment`, or null
 */
/mob/living/bot/medbot/proc/get_wound_treatment(mob/living/carbon/human/target, action, bleeding_only = FALSE)
	if(!bandaging_enabled)
		return null

	switch(action)
		if(MEDIBOT_TREATMENT_BANDAGE)
			if(bandage_charges <= 0)
				return null
		if(MEDIBOT_TREATMENT_DISINFECT)
			if(medicine_stock[/singleton/reagent/sterilizine] < MEDIBOT_STERILIZINE_PER_WOUND)
				return null
		if(MEDIBOT_TREATMENT_SALVE)
			if(ointment_charges <= 0)
				return null

	for(var/obj/item/organ/external/limb as anything in target.organs)
		if(!can_treat_limb(target, limb))
			continue

		for(var/datum/wound/wound as anything in limb.wounds)
			var/is_serious = wound.damage >= MEDIBOT_MINOR_WOUND_DAMAGE
			var/is_needed = FALSE
			switch(action)
				if(MEDIBOT_TREATMENT_BANDAGE)
					if(bleeding_only)
						is_needed = wound.bleeding()
					else
						is_needed = is_serious && !wound.bandaged && wound.damage_type != INJURY_TYPE_BURN
				if(MEDIBOT_TREATMENT_DISINFECT)
					is_needed = !wound.disinfected && wound.damage >= MEDIBOT_INFECTABLE_WOUND_DAMAGE
				if(MEDIBOT_TREATMENT_SALVE)
					is_needed = is_serious && !wound.salved && wound.damage_type == INJURY_TYPE_BURN

			if(is_needed)
				return new /datum/medibot_treatment(action, limb, wound)

/**
 * Finds a broken limb which we can splint
 *
 * * target - The patient being assessed
 *
 * Returns a `/datum/medibot_treatment`, or null
 */
/mob/living/bot/medbot/proc/get_splint_treatment(mob/living/carbon/human/target)
	if(!splinting_enabled || splint_charges <= 0)
		return null

	var/static/list/splintable_limbs = list(BP_L_ARM, BP_R_ARM, BP_L_LEG, BP_R_LEG, BP_L_HAND, BP_R_HAND, BP_L_FOOT, BP_R_FOOT)
	for(var/obj/item/organ/external/limb as anything in target.organs)
		if(!(limb.status & ORGAN_BROKEN) || (limb.status & ORGAN_SPLINTED))
			continue
		if((limb.limb_name in splintable_limbs) && can_treat_limb(target, limb))
			return new /datum/medibot_treatment(MEDIBOT_TREATMENT_SPLINT, limb)

/**
 * Whether first aid can be applied to a limb. Robotic limbs, surgical incisions and spacesuits all prevent it.
 *
 * * target - The patient being assessed
 * * limb - The limb to check
 *
 * Returns `TRUE` or `FALSE`
 */
/mob/living/bot/medbot/proc/can_treat_limb(mob/living/carbon/human/target, obj/item/organ/external/limb)
	if((limb.status & (ORGAN_ASSISTED|ORGAN_ROBOT)) || limb.open)
		return FALSE

	if(limb.name == BP_HEAD)
		return !istype(target.head, /obj/item/clothing/head/helmet/space)

	return !istype(target.wear_suit, /obj/item/clothing/suit/space)

/**
 * Finds somewhere we can get a needle into
 *
 * * target - The patient being assessed
 *
 * Returns a body zone, or null
 */
/mob/living/bot/medbot/proc/find_injection_zone(mob/living/carbon/human/target)
	// Coverage is checked directly, as can_inject() announces itself to onlookers.
	for(var/zone in list(BP_CHEST, BP_L_ARM, BP_R_ARM, BP_L_LEG, BP_R_LEG))
		var/obj/item/organ/external/limb = target.get_organ(zone)
		if(!limb || (limb.status & ORGAN_ROBOT))
			continue
		if(target.get_bp_coverage(zone) != INJECTION_FAIL)
			return zone

/**
 * Picks a medicine to inject, based on the kinds of injury the patient has
 *
 * * target - The patient being assessed
 *
 * Returns a `/datum/medibot_treatment`, or null
 */
/mob/living/bot/medbot/proc/get_injection_treatment(mob/living/carbon/human/target)
	if(!injection_enabled)
		return null

	var/injection_zone = find_injection_zone(target)
	if(!injection_zone)
		return null

	var/has_brute = target.getBruteLoss() >= heal_threshold
	var/has_burn = target.getFireLoss() >= heal_threshold
	var/has_toxin = target.getToxLoss() >= heal_threshold
	var/has_oxygen_loss = target.getOxyLoss() >= (heal_threshold + MEDIBOT_OXYGEN_THRESHOLD_OFFSET)

	if(use_beaker && reagent_glass?.reagents.total_volume)
		if(!has_brute && !has_burn && !has_toxin && !has_oxygen_loss)
			return null
		for(var/reagent_type in reagent_glass.reagents.reagent_volumes)
			if(has_medicine(target, reagent_type))
				return null

		var/datum/medibot_treatment/beaker_treatment = new(MEDIBOT_TREATMENT_BEAKER)
		beaker_treatment.injection_zone = injection_zone
		return beaker_treatment

	var/list/indicated_medicines = list()
	if(needs_stabilising(target))
		indicated_medicines += /singleton/reagent/inaprovaline
	// Dexalin is harmful to Vaurca.
	if(has_oxygen_loss && !isvaurca(target))
		indicated_medicines += /singleton/reagent/dexalin
	if(has_brute)
		indicated_medicines += /singleton/reagent/bicaridine
	if(has_burn)
		indicated_medicines += /singleton/reagent/kelotane
	if(has_toxin)
		indicated_medicines += /singleton/reagent/dylovene
	if(target.getHalLoss() >= MEDIBOT_PAIN_THRESHOLD && !has_strong_painkiller(target))
		indicated_medicines += /singleton/reagent/perconol

	for(var/reagent_type in indicated_medicines)
		if(medicine_stock[reagent_type] <= 0 || has_medicine(target, reagent_type))
			continue

		var/datum/medibot_treatment/treatment = new(MEDIBOT_TREATMENT_INJECT)
		treatment.reagent_type = reagent_type
		treatment.injection_zone = injection_zone
		return treatment

/**
 * Whether the patient already has a reagent in their blood, or in their stomach waiting to be absorbed
 *
 * * target - The patient being assessed
 * * reagent_type - Typepath of the reagent to look for
 *
 * Returns `TRUE` or `FALSE`
 */
/mob/living/bot/medbot/proc/has_medicine(mob/living/carbon/human/target, reagent_type)
	if(target.reagents.has_reagent(reagent_type))
		return TRUE

	var/datum/reagents/ingested = target.get_ingested_reagents()
	return ingested?.has_reagent(reagent_type)

/**
 * Works out how much of the beaker we can inject without any one reagent in the mix exceeding its overdose level
 *
 * * target - The patient being treated
 *
 * Returns a number of units
 */
/mob/living/bot/medbot/proc/get_safe_beaker_amount(mob/living/carbon/human/target)
	. = injection_amount
	for(var/reagent_type in reagent_glass.reagents.reagent_volumes)
		var/singleton/reagent/reagent = GET_SINGLETON(reagent_type)
		var/overdose_volume = reagent.get_overdose(target)
		if(!overdose_volume)
			continue

		var/share_of_mix = REAGENT_VOLUME(reagent_glass.reagents, reagent_type) / reagent_glass.reagents.total_volume
		. = min(., overdose_volume / share_of_mix)

/**
 * Whether inaprovaline is called for, either for the heart and brain or to stabilise someone in serious condition
 *
 * * target - The patient being assessed
 *
 * Returns `TRUE` or `FALSE`
 */
/mob/living/bot/medbot/proc/needs_stabilising(mob/living/carbon/human/target)
	if(target.is_asystole() || target.getBrainLoss() >= heal_threshold)
		return TRUE

	var/condition = assess_triage(target)
	if(condition == TRIAGE_RED || condition == TRIAGE_YELLOW)
		return TRUE

	if(target.species.flags & NO_BLOOD)
		return FALSE

	return target.get_blood_oxygenation() < BLOOD_VOLUME_SAFE

/**
 * Whether the patient already has a painkiller which perconol should not be stacked on top of
 *
 * * target - The patient being assessed
 *
 * Returns `TRUE` or `FALSE`
 */
/mob/living/bot/medbot/proc/has_strong_painkiller(mob/living/carbon/human/target)
	var/static/list/strong_painkillers = list(
		/singleton/reagent/mortaphenyl,
		/singleton/reagent/morphine,
		/singleton/reagent/tramarine,
		/singleton/reagent/oxycomorphine,
	)
	for(var/reagent_type in strong_painkillers)
		if(has_medicine(target, reagent_type))
			return TRUE
	return FALSE

/**
 * Works out whether the patient's triage tag should change
 *
 * * target - The patient being assessed
 *
 * Returns a `/datum/medibot_treatment`, or null if the tag should be left alone
 */
/mob/living/bot/medbot/proc/get_triage_treatment(mob/living/carbon/human/target)
	if(!triage_enabled)
		return null

	// Never overwrite a tag which a person has set.
	if(target.triage_tag != TRIAGE_NONE && !target.triage_tag_is_automatic)
		return null

	var/new_tag = assess_triage(target)
	if(new_tag == target.triage_tag)
		return null

	var/datum/medibot_treatment/treatment = new(MEDIBOT_TREATMENT_TRIAGE)
	treatment.triage_tag = new_tag
	return treatment

/**
 * Whether one of the patient's vital organs has failed
 *
 * * target - The patient being assessed
 *
 * Returns `TRUE` or `FALSE`
 */
/mob/living/bot/medbot/proc/has_organ_failure(mob/living/carbon/human/target)
	var/static/list/vital_organs = list(BP_BRAIN, BP_HEART, BP_LUNGS, BP_LIVER, BP_KIDNEYS)
	for(var/organ_name in vital_organs)
		var/obj/item/organ/internal/organ = target.internal_organs_by_name[organ_name]
		if(organ && (organ.is_broken() || (organ.status & ORGAN_DEAD)))
			return TRUE
	return FALSE

/**
 * Judges how badly hurt a patient is
 *
 * * target - The patient being assessed
 *
 * Returns a `TRIAGE_*` tag, or `TRIAGE_NONE` if they are unharmed
 */
/mob/living/bot/medbot/proc/assess_triage(mob/living/carbon/human/target)
	if(target.stat == DEAD || (target.status_flags & FAKEDEATH))
		return TRIAGE_BLACK

	var/physical_damage = target.getBruteLoss() + target.getFireLoss()
	var/toxin_damage = target.getToxLoss()
	var/oxygen_loss = target.getOxyLoss()

	// Critical means a code blue: cardiac arrest, organ failure, or about to arrest from blood or oxygen loss.
	if(target.is_asystole() || has_organ_failure(target))
		return TRIAGE_RED

	if(!(target.species.flags & NO_BLOOD))
		if(target.get_blood_volume() < BLOOD_VOLUME_OKAY || target.get_blood_oxygenation() < BLOOD_VOLUME_OKAY)
			return TRIAGE_RED

	var/is_urgent = physical_damage >= MEDIBOT_TRIAGE_YELLOW_DAMAGE || toxin_damage >= MEDIBOT_TRIAGE_YELLOW_TOX_OXY || oxygen_loss >= MEDIBOT_TRIAGE_YELLOW_TOX_OXY || target.getBrainLoss() >= MEDIBOT_TRIAGE_YELLOW_BRAIN_DAMAGE
	var/is_hurt = physical_damage >= MEDIBOT_MINOR_WOUND_DAMAGE || toxin_damage >= heal_threshold || oxygen_loss >= (heal_threshold + MEDIBOT_OXYGEN_THRESHOLD_OFFSET)

	for(var/obj/item/organ/external/limb as anything in target.organs)
		if(limb.status & ORGAN_ARTERY_CUT)
			return TRIAGE_RED
		if((limb.status & (ORGAN_BROKEN|ORGAN_BLEEDING|ORGAN_DEAD)) || limb.open)
			is_urgent = TRUE

	if(is_urgent)
		return TRIAGE_YELLOW

	if(is_hurt)
		return TRIAGE_GREEN

	return TRIAGE_NONE

/mob/living/bot/medbot/update_icon()
	if(!underlays.len)
		underlays += image(firstaid_item.icon, firstaid_item.icon_state)
		var/matrix/M = matrix()
		var/image/ha_image = image('icons/obj/item/scanner.dmi', "healthanalyzer")
		M.Translate(5, 0)
		ha_image.transform = M
		underlays += ha_image
	if(currently_healing)
		icon_state = "mediboth"
	else
		icon_state = "medibot[on]"

/mob/living/bot/medbot/attack_hand(var/mob/user)
	. = ..()
	if (!has_ui_access(user))
		to_chat(user, SPAN_WARNING("The unit's interface refuses to unlock!"))
		return

	ui_interact(user)

/mob/living/bot/medbot/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Medibot", "Automatic Medibot Controls")
		ui.open()

/**
 * Whether a user may change the behaviour settings
 *
 * * user - The mob using the interface
 *
 * Returns `TRUE` or `FALSE`
 */
/mob/living/bot/medbot/proc/can_configure(mob/user)
	return !locked || issilicon(user)

/mob/living/bot/medbot/ui_data(mob/user)
	var/list/data = list()
	data["on"] = on
	data["locked"] = locked
	data["maintenance_panel"] = open
	data["can_configure"] = can_configure(user)
	data["patient"] = QDELETED(patient) ? null : patient.name

	data["bandages"] = bandage_charges
	data["max_bandages"] = MEDIBOT_MAX_BANDAGES
	data["ointment"] = ointment_charges
	data["max_ointment"] = MEDIBOT_MAX_OINTMENT
	data["splints"] = splint_charges
	data["max_splints"] = MEDIBOT_MAX_SPLINTS
	data["max_medicine"] = MEDIBOT_MAX_MEDICINE

	var/list/medicines = list()
	for(var/reagent_type in medicine_stock)
		var/singleton/reagent/medicine = GET_SINGLETON(reagent_type)
		medicines += list(list("name" = medicine.name, "amount" = medicine_stock[reagent_type]))
	data["medicines"] = medicines

	data["beaker"] = null
	if(reagent_glass)
		data["beaker"] = list("volume" = reagent_glass.reagents.total_volume, "max_volume" = reagent_glass.reagents.maximum_volume)

	data["heal_threshold"] = heal_threshold
	data["injection_amount"] = injection_amount
	data["use_beaker"] = use_beaker
	data["declare_treatment"] = declare_treatment
	data["triage_enabled"] = triage_enabled
	data["injection_enabled"] = injection_enabled
	data["bandaging_enabled"] = bandaging_enabled
	data["splinting_enabled"] = splinting_enabled
	data["speech"] = speech
	data["narrate_treatment"] = narrate_treatment
	data["chatter"] = chatter
	data["message"] = message ? html_decode(message) : null
	return data

/mob/living/bot/medbot/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/user = ui.user
	if(!has_ui_access(user))
		to_chat(user, SPAN_WARNING("Insufficient permissions."))
		return

	add_fingerprint(user)

	switch(action)
		if("power")
			if(on)
				turn_off()
			else
				turn_on()
			return TRUE

		if("eject")
			if(locked)
				to_chat(user, SPAN_NOTICE("You cannot eject the beaker because the panel is locked."))
				return
			if(reagent_glass)
				// Silicons can use this window from afar, so only hand it to someone who is here.
				if(Adjacent(user) && !issilicon(user))
					user.put_in_hands(reagent_glass)
				else
					reagent_glass.forceMove(get_turf(src))
				reagent_glass = null
			return TRUE

	if(!can_configure(user))
		return

	switch(action)
		if("restock")
			restock_from_beaker(user)

		if("adjust_threshold")
			heal_threshold = clamp(heal_threshold + text2num("[params["amount"]]"), 5, 75)

		if("adjust_injection")
			injection_amount = clamp(injection_amount + text2num("[params["amount"]]"), 5, 15)

		if("use_beaker")
			use_beaker = !use_beaker

		if("declare_treatment")
			declare_treatment = !declare_treatment

		if("bandaging")
			bandaging_enabled = !bandaging_enabled

		if("splinting")
			splinting_enabled = !splinting_enabled

		if("injections")
			injection_enabled = !injection_enabled

		if("triage")
			triage_enabled = !triage_enabled

		if("narrate")
			narrate_treatment = !narrate_treatment

		if("chatter")
			chatter = !chatter

		if("speaker")
			speech = !speech

		if("set_message")
			var/new_message = tgui_input_text(user, "What will this medbot say?", "Set Catchphrase")
			if(!new_message || !can_configure(user) || !has_ui_access(user))
				return
			message = new_message
			speech = TRUE

	return TRUE

/**
 * Moves any medicine which we stock from the loaded beaker into storage
 *
 * * user - The mob restocking us
 */
/mob/living/bot/medbot/proc/restock_from_beaker(mob/user)
	if(!reagent_glass)
		return

	var/total_moved = 0
	for(var/reagent_type in medicine_stock)
		var/amount = min(REAGENT_VOLUME(reagent_glass.reagents, reagent_type), MEDIBOT_MAX_MEDICINE - medicine_stock[reagent_type])
		if(amount <= 0)
			continue
		reagent_glass.reagents.remove_reagent(reagent_type, amount)
		medicine_stock[reagent_type] += amount
		total_moved += amount

	if(total_moved)
		playsound(src, 'sound/machines/reagent_dispense.ogg', 50)
		to_chat(user, SPAN_NOTICE("\The [src] draws [total_moved] units from \the [reagent_glass]."))
	else
		to_chat(user, SPAN_WARNING("There is nothing in \the [reagent_glass] that \the [src] has room to store."))

/mob/living/bot/medbot/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/reagent_containers/glass))
		if(locked)
			to_chat(user, SPAN_NOTICE("You cannot insert a beaker because the panel is locked."))
			return
		if(!isnull(reagent_glass))
			to_chat(user, SPAN_NOTICE("There is already a beaker loaded."))
			return

		user.drop_from_inventory(attacking_item, src)
		reagent_glass = attacking_item
		to_chat(user, SPAN_NOTICE("You insert [attacking_item]."))
		if(chatter)
			say_line("Delicious!", 'sound/voice/medbot/mdelicious.ogg')
		SStgui.update_uis(src)
		return TRUE

	if(istype(attacking_item, /obj/item/stack/medical/bruise_pack))
		bandage_charges += load_supplies(attacking_item, user, MEDIBOT_MAX_BANDAGES - bandage_charges)
		SStgui.update_uis(src)
		return TRUE

	if(istype(attacking_item, /obj/item/stack/medical/ointment))
		ointment_charges += load_supplies(attacking_item, user, MEDIBOT_MAX_OINTMENT - ointment_charges)
		SStgui.update_uis(src)
		return TRUE

	if(istype(attacking_item, /obj/item/stack/medical/splint))
		// Makeshift splints only fit arms and legs, while ours are used on hands and feet too.
		if(istype(attacking_item, /obj/item/stack/medical/splint/makeshift))
			to_chat(user, SPAN_WARNING("\The [src] can only use proper medical splints."))
			return TRUE
		splint_charges += load_supplies(attacking_item, user, MEDIBOT_MAX_SPLINTS - splint_charges)
		SStgui.update_uis(src)
		return TRUE

	. = ..()
	SStgui.update_uis(src)

/**
 * Takes uses from a stack of medical supplies
 *
 * * supplies - The stack to take from
 * * user - The mob loading us
 * * space - The most uses we have room for
 *
 * Returns how many uses were taken
 */
/mob/living/bot/medbot/proc/load_supplies(obj/item/stack/medical/supplies, mob/user, space)
	var/amount = min(supplies.get_amount(), space)
	var/supply_name = supplies.name
	if(amount <= 0 || !supplies.use(amount))
		to_chat(user, SPAN_WARNING("\The [src] cannot hold any more of \the [supply_name]."))
		return 0

	to_chat(user, SPAN_NOTICE("You load [amount] uses of \the [supply_name] into \the [src]."))
	return amount

/mob/living/bot/medbot/emag_act(var/remaining_uses, var/mob/user)
	. = ..()
	if(!emagged)
		if(user)
			to_chat(user, SPAN_WARNING("You short out [src]'s reagent synthesis circuits."))
		visible_message(SPAN_WARNING("[src] buzzes oddly!"))
		flick_overlay("medibot_spark", src)
		patient = null
		currently_healing = 0
		emagged = 1
		on = 1
		update_icon()
		. = 1
	ignored |= user

/mob/living/bot/medbot/explode()
	on = FALSE
	visible_message(SPAN_DANGER("\The [src] blows apart!"))
	var/turf/Tsec = get_turf(src)
	if(firstaid_item)
		for(var/obj/item/kit_content in firstaid_item)
			qdel(kit_content)
		firstaid_item.forceMove(Tsec)
		firstaid_item = null
	new /obj/item/assembly/prox_sensor(Tsec)
	new /obj/item/healthanalyzer(Tsec)
	if (prob(50))
		new /obj/item/robot_parts/l_arm(Tsec)

	if(reagent_glass)
		reagent_glass.forceMove(Tsec)
		reagent_glass = null

	spark(src, 3, GLOB.alldirs)

	qdel(src)
	return

/mob/living/bot/medbot/turn_off()
	patient = null
	frustration = 0
	currently_healing = 0
	..()

/* Construction */

/obj/item/storage/firstaid/attackby(obj/item/attacking_item, mob/user)
	var/obj/item/robot_parts/S = attacking_item
	if ((!istype(S, /obj/item/robot_parts/l_arm)) && (!istype(S, /obj/item/robot_parts/r_arm)))
		..()
		return

	if(contents.len >= 1)
		to_chat(user, SPAN_NOTICE("You need to empty [src] out first."))
		return

	var/obj/item/firstaid_arm_assembly/A = new /obj/item/firstaid_arm_assembly
	A.underlays += image(icon, icon_state)
	A.firstaid_type = type

	qdel(S)
	user.put_in_hands(A)
	to_chat(user, SPAN_NOTICE("You add the robot arm to the first aid kit."))
	qdel(src)

/obj/item/firstaid_arm_assembly
	name = "first aid/robot arm assembly"
	desc = "A first aid kit with a robot arm permanently grafted to it."
	icon = 'icons/mob/npc/aibots.dmi'
	icon_state = "firstaid_arm"
	w_class = WEIGHT_CLASS_NORMAL
	var/build_step = 0
	var/created_name = "Medibot" //To preserve the name if it's a unique medbot I guess
	/// The type of first aid kit this was built from, which the medibot drops when it blows up
	var/firstaid_type = /obj/item/storage/firstaid

/obj/item/firstaid_arm_assembly/attackby(obj/item/attacking_item, mob/user)
	..()
	if(attacking_item.tool_behaviour == TOOL_PEN)
		var/t = sanitizeSafe( tgui_input_text(user, "Enter new robot name", name, created_name, MAX_NAME_LEN), MAX_NAME_LEN )
		if(!t)
			return
		if(!in_range(src, user) && loc != user)
			return
		created_name = t
	else
		switch(build_step)
			if(0)
				if(istype(attacking_item, /obj/item/healthanalyzer))
					user.drop_from_inventory(attacking_item,get_turf(src))
					qdel(attacking_item)
					build_step++
					to_chat(user, SPAN_NOTICE("You add the health sensor to [src]."))
					name = "first-aid/robot arm/health analyzer assembly"
					var/matrix/M = matrix()
					var/image/ha_image = image('icons/obj/item/scanner.dmi', "health")
					M.Translate(5, 0)
					ha_image.transform = M
					underlays += ha_image
					return 1

			if(1)
				if(isprox(attacking_item))
					user.drop_from_inventory(attacking_item, get_turf(src))
					qdel(attacking_item)
					to_chat(user, SPAN_NOTICE("You complete the Medibot! Beep boop."))
					var/turf/T = get_turf(src)
					var/mob/living/bot/medbot/S = new /mob/living/bot/medbot(T)
					S.name = created_name
					S.underlays = src.underlays
					S.update_icon()
					QDEL_NULL(S.firstaid_item)
					S.firstaid_item = new firstaid_type(S)
					qdel(src)
					return 1

#undef MEDIBOT_TREATMENT_BANDAGE
#undef MEDIBOT_TREATMENT_DISINFECT
#undef MEDIBOT_TREATMENT_SALVE
#undef MEDIBOT_TREATMENT_SPLINT
#undef MEDIBOT_TREATMENT_INJECT
#undef MEDIBOT_TREATMENT_BEAKER
#undef MEDIBOT_TREATMENT_TRIAGE
#undef MEDIBOT_MAX_BANDAGES
#undef MEDIBOT_MAX_OINTMENT
#undef MEDIBOT_MAX_SPLINTS
#undef MEDIBOT_MAX_MEDICINE
#undef MEDIBOT_STERILIZINE_PER_WOUND
#undef MEDIBOT_TREATMENT_TIME
#undef MEDIBOT_TRIAGE_TIME
#undef MEDIBOT_GREETING_DELAY
#undef MEDIBOT_REPORT_COOLDOWN
#undef MEDIBOT_SPLINT_TIME
#undef MEDIBOT_MINOR_WOUND_DAMAGE
#undef MEDIBOT_INFECTABLE_WOUND_DAMAGE
#undef MEDIBOT_PAIN_THRESHOLD
#undef MEDIBOT_OXYGEN_THRESHOLD_OFFSET
#undef MEDIBOT_TRIAGE_YELLOW_BRAIN_DAMAGE
#undef MEDIBOT_TRIAGE_YELLOW_DAMAGE
#undef MEDIBOT_TRIAGE_YELLOW_TOX_OXY
#undef MEDIBOT_URGENCY_DEAD
#undef MEDIBOT_URGENCY_NONE
#undef MEDIBOT_URGENCY_MINOR
#undef MEDIBOT_URGENCY_SERIOUS
#undef MEDIBOT_URGENCY_BLEEDING
#undef MEDIBOT_URGENCY_CRITICAL
#undef MEDIBOT_URGENCY_SWITCH_MARGIN
#undef MEDIBOT_RESCAN_INTERVAL
#undef MEDIBOT_UNREACHABLE_TIMEOUT
