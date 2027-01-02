/mob/living/carbon/Initialize()
	//setup reagent holders
	bloodstr = new/datum/reagents/metabolism(1000, src, CHEM_BLOOD)
	touching = new/datum/reagents/metabolism(1000, src, CHEM_TOUCH)
	breathing = new/datum/reagents/metabolism(1000, src, CHEM_BREATHE)
	reagents = bloodstr

	. = ..()

	if(species && species.indefinite_sleep)
		add_verb(src, /verb/toggle_indefinite_sleep)

/mob/living/carbon/Life(seconds_per_tick, times_fired)
	if(!..())
		return

	UpdateStasis()

	// Increase germ_level regularly
	if(germ_level < GERM_LEVEL_AMBIENT && prob(30))	//if you're just standing there, you shouldn't get more germs beyond an ambient level
		germ_level++

	if(stat != DEAD && !InStasis())
		//Breathing, if applicable
		handle_breathing()

		//Chemicals in the body
		handle_chemicals_in_body()

		//Random events (vomiting etc)
		handle_random_events()

		// eye, ear, brain damages
		handle_disabilities()

		//all special effects, stunned, weakened, jitteryness, hallucination, sleeping, etc
		handle_statuses()

		. = 1

/mob/living/carbon/Destroy()
	species = null
	QDEL_NULL(handcuffed)
	QDEL_NULL(legcuffed)
	QDEL_NULL(op_stage)

	if (length(chem_doses))
		chem_doses.Cut()
	// For whatever baffling reason this can potentially be a single reference instead of an alist.
	else chem_doses = null

	QDEL_NULL(bloodstr)
	QDEL_NULL(touching)
	QDEL_NULL(breathing)
	// Delete and null a direct list of references to our internal organs (such as brain, lungs, heart, etc).
	QDEL_LIST(internal_organs)

	// Null an Associative list of String = Reference to the same organs.
	if (length(internal_organs_by_name))
		internal_organs_by_name.Cut()
	// For whatever baffling reason this can potentially be a single reference instead of an alist.
	else internal_organs_by_name = null

	QDEL_LIST(hallucinations)
	return ..()

/mob/living/carbon/rejuvenate()
	bloodstr.clear_reagents()
	touching.clear_reagents()
	var/datum/reagents/R = get_ingested_reagents()
	if(istype(R))
		R.clear_reagents()
	breathing.clear_reagents()
	intoxication = 0
	..()

/mob/living/carbon/Move(NewLoc, direct)
	. = ..()

	if(.)
		if(src.stat != 2)
			if(src.nutrition)
				adjustNutritionLoss(nutrition_loss*0.1)
			if(src.hydration)
				adjustHydrationLoss(hydration_loss*0.1)

		if((mutations & FAT) && src.m_intent == M_RUN && src.bodytemperature <= 360)
			src.bodytemperature += 2

		// Moving around increases germ_level faster
		if(germ_level < GERM_LEVEL_MOVE_CAP && prob(8))
			germ_level++

		src.help_up_offer = 0

/mob/living/carbon/relaymove(mob/living/user, direction)
	. = ..()

	if((user in contents) && istype(user))
		if(user.last_special <= world.time)
			user.last_special = world.time + 50
			var/obj/item/I = user.get_active_hand()
			if(I && I.force && user.can_use_held_item(I))
				var/d = rand(round(I.force / 4), I.force)
				if(istype(src, /mob/living/carbon/human))
					var/mob/living/carbon/human/H = src
					var/obj/item/organ/external/organ = H.get_organ(BP_CHEST)
					if (istype(organ))
						if(organ.take_damage(d, 0))
							H.UpdateDamageIcon()
					H.updatehealth()
				else
					src.take_organ_damage(d)
				user.visible_message(SPAN_DANGER("[user] attacks [src]'s stomach wall with the [I.name]!"))
				playsound(user.loc, 'sound/effects/attackblob.ogg', 50, 1)

				if(prob(src.getBruteLoss() - 50))
					src.gib()

/mob/living/carbon/gib()
	for(var/mob/M in contents)
		M.dropInto(loc)
		visible_message(SPAN_DANGER("\The [M] bursts out of \the [src]!"))
	..()

/mob/living/carbon/attack_hand(mob/M)
	. = ..()

	if(!istype(M) || !M.can_use_hand())
		return

	if(M.a_intent != I_HELP && client && willfully_sleeping)
		var/action
		switch(M.a_intent)
			if(I_GRAB)
				action = "grabbed"
			if(I_DISARM)
				action = "pushed"
			if(I_HURT)
				action = "punched"
		visible_message(SPAN_NOTICE("[M] [action] [src], waking [get_pronoun("him")] up!"))
		sleeping = 0
		willfully_sleeping = FALSE

/mob/living/carbon/electrocute_act(var/shock_damage, var/obj/source, var/siemens_coeff = 1.0, var/def_zone = null, var/tesla_shock = 0, var/ground_zero)
	if(status_flags & GODMODE)
		return 0	//godmode
	if(!tesla_shock)
		shock_damage *= siemens_coeff
	if(shock_damage<1)
		return 0

	src.apply_damage(shock_damage, DAMAGE_BURN, def_zone, used_weapon="Electrocution")
	playsound(loc, SFX_SPARKS, 50, 1, -1)
	if(shock_damage > 15 || tesla_shock)
		src.visible_message(
			SPAN_WARNING("[src] was shocked by the [source]!"), \
			SPAN_DANGER("You feel a powerful shock course through your body!"), \
			SPAN_WARNING("You hear a heavy electrical crack.") \
		)
		Stun(10)//This should work for now, more is really silly and makes you lay there forever
		Weaken(10)
	else
		src.visible_message(
			SPAN_WARNING("[src] was mildly shocked by the [source]."), \
			SPAN_WARNING("You feel a mild shock course through your body."), \
			SPAN_WARNING("You hear a light zapping.") \
		)
	spark(loc, 5, GLOB.alldirs)
	return shock_damage

/mob/proc/swap_hand()
	SHOULD_CALL_PARENT(TRUE)
	return

// ++++ROCKDTBEN++++ MOB PROCS -- Ask me before touching.
// Stop! ... Hammertime! ~Carn

/mob/living/carbon/proc/getDNA()
	return dna

/mob/living/carbon/proc/setDNA(var/datum/dna/newDNA)
	dna = newDNA

// ++++ROCKDTBEN++++ MOB PROCS //END

/**
 * Checks the carbon's get_heat_protection (bitflags of covered areas). The maximum temp increase per tick is BODYTEMP_HEATING_MAX, so it
 * compares how
 * Limited per tick by BODYTEMP_HEATING_MAX.
 * Only uses exposed_temperature param.
 */
/mob/living/carbon/fire_act(exposed_temperature, exposed_volume)
	..()
	var/temp_inc = max(min(BODYTEMP_HEATING_MAX*(1-get_heat_protection()), exposed_temperature - bodytemperature), 0)
	bodytemperature += temp_inc

/mob/living/carbon/can_use_hands()
	if(handcuffed)
		return 0
	if(buckled_to && ! istype(buckled_to, /obj/structure/bed/stool/chair)) // buckling does not restrict hands
		return 0
	return 1

/mob/living/carbon/restrained()
	if (handcuffed)
		return 1
	return ..()

//			output for machines^	^^^^^^^output for people^^^^^^^^^

/mob/living/carbon/verb/mob_sleep()
	set name = "Sleep"
	set category = "IC"

	if(usr.sleeping)
		if(species && species.indefinite_sleep) // Species can wake up at will when sleeping.
			to_chat(usr, SPAN_NOTICE("You start to wake up."))
			if(usr.sleeping_indefinitely)
				to_chat(usr, SPAN_NOTICE("You will no longer sleep indefinitely."))
				usr.sleeping_indefinitely = FALSE // Stop any glitches from happening with overriding indefinite sleep.

			usr.sleeping = 1 // Wake up soon.
			usr.eye_blurry = 1
		else
			to_chat(usr, SPAN_WARNING("You are already asleep."))
		return
	if(tgui_alert(src, "Are you sure you want to sleep for a while?", "Sleep", list("Yes", "No")) == "Yes")
		willfully_sleeping = TRUE
		usr.sleeping = 20 // Short nap.
		usr.eye_blurry = 20

/verb/toggle_indefinite_sleep()
	set name = "Toggle Indefinite Sleep"
	set category = "IC"
	if(ismob(usr))
		var/mob/M = usr
		M.sleeping_indefinitely = !M.sleeping_indefinitely
		to_chat(M, SPAN_NOTICE("You will [M.sleeping_indefinitely ? "now" : "no longer"] sleep indefinitely."))

		if(!M.sleeping_indefinitely)
			M.AdjustSleeping(-1*M.sleep_buffer)
			M.sleep_buffer = 0

/mob/living/carbon/Collide(atom/A)
	if(now_pushing)
		return
	. = ..()

/mob/living/carbon/cannot_use_vents()
	return

/mob/living/carbon/slip(var/slipped_on,stun_duration=8)
	if(buckled_to)
		return 0
	to_chat(src, SPAN_WARNING("You slipped on [slipped_on]!"))
	playsound(src.loc, 'sound/misc/slip.ogg', 50, 1, -3)
	Stun(stun_duration)
	Weaken(FLOOR(stun_duration/2, 1))
	return 1

/**
 * Adds an amount of a chemical effect to the mob
 *
 * * effect - A string indicative of the effect, as per `CE_*` defines in `code\__DEFINES\chemistry.dm`
 * * magnitude - The magnitude/quantity/amount of the effect to add
 */
/mob/living/carbon/proc/add_chemical_effect(var/effect, var/magnitude = 1)
	SHOULD_NOT_SLEEP(TRUE)

	if(effect in chem_effects)
		chem_effects[effect] += magnitude
	else
		chem_effects[effect] = magnitude

/**
 * Adds _up to_ an amount of a chemical effect to the mob
 *
 * Makes a chemical effect have _at least_ the specified `magnitude`
 *
 * * effect - A string indicative of the effect, as per `CE_*` defines in `code\__DEFINES\chemistry.dm`
 * * magnitude - The magnitude/quantity/amount of the effect to reach, if lacking
 */
/mob/living/carbon/proc/add_up_to_chemical_effect(var/effect, var/magnitude = 1)
	SHOULD_NOT_SLEEP(TRUE)

	if(effect in chem_effects)
		chem_effects[effect] = max(magnitude, chem_effects[effect])
	else
		chem_effects[effect] = magnitude

/**
 * Removes an amount of a chemical effect from the mob
 *
 * Prevents the magnitude to go negative
 *
 * * effect - A string indicative of the effect, as per `CE_*` defines in `code\__DEFINES\chemistry.dm`
 * * magnitude - The magnitude/quantity/amount of the effect to remove
 */
/mob/living/carbon/proc/remove_chemical_effect(var/effect, var/magnitude = 1)
	SHOULD_NOT_SLEEP(TRUE)

	if(effect in chem_effects)
		chem_effects[effect] -= max(magnitude, chem_effects[effect])


/mob/living/carbon/get_default_language()
	if(default_language)
		return default_language

	if(!species)
		return null
	return species.default_language ? GLOB.all_languages[species.default_language] : null

/mob/living/carbon/is_berserk()
	return (CE_BERSERK in chem_effects)

/mob/living/carbon/is_pacified()
	if(disabilities & PACIFIST)
		return TRUE
	if(CE_PACIFIED in chem_effects)
		return TRUE

/mob/living/carbon/proc/get_metabolism(metabolism)
	return metabolism

/mob/living/carbon/proc/can_feel_pain()
	if (species && (species.flags & NO_PAIN))
		return FALSE
	if ((mutations & HULK))
		return FALSE
	if (analgesic > 200)
		return FALSE
	if(pain_immune)
		return FALSE

	return TRUE

/mob/living/carbon/get_shock()
	if(can_feel_pain())
		return ..()

/mob/living/carbon/proc/need_breathe()
	return

/**
 *  Return FALSE if victim can't be devoured, DEVOUR_FAST if they can be devoured quickly, DEVOUR_SLOW for slow devour
 */
/mob/living/carbon/proc/can_devour(atom/movable/victim)
	return FALSE

/mob/living/carbon/proc/get_ingested_reagents()
	return reagents

/mob/living/carbon/proc/should_have_organ(var/organ_check)
	return 0

/mob/living/carbon/proc/SetStasis(var/factor, var/source = "misc")
	if((species && (species.flags & NO_SCAN)) || isSynthetic())
		return
	stasis_sources[source] = factor

/mob/living/carbon/InStasis()
	if(!stasis_value)
		return FALSE
	return life_tick % stasis_value

// call only once per run of life
/mob/living/carbon/proc/UpdateStasis()
	stasis_value = 0
	if((species && (species.flags & NO_SCAN)) || isSynthetic())
		return
	for(var/source in stasis_sources)
		stasis_value += stasis_sources[source]
	stasis_sources.Cut()
	if(stasis_value == 0)
		remove_filter("stasis_status_ripple")
	else if(!get_filter("stasis_status_ripple"))
		add_filter("stasis_status_ripple", 2, ripple_filter(flags = WAVE_BOUNDED, radius = 0, size = 2))
		var/filter = get_filter("stasis_status_ripple")
		animate(filter, radius = 0, time = 0.2 SECONDS, size = 2, easing = JUMP_EASING, loop = -1, flags = ANIMATION_PARALLEL)
		animate(radius = 32, time = 1.5 SECONDS, size = 0)

/mob/living/carbon/get_contained_external_atoms()
	. = contents - internal_organs

/mob/living/carbon/proc/is_drowsy()
	return (drowsiness >= 5)

/mob/living/carbon/proc/should_have_limb(var/organ_check)
	return FALSE

/mob/living/carbon/get_equipped_speed_mod_items()
	return ..() + get_equipped_items()

/mob/living/carbon/vv_get_dropdown()
	. = ..()
	if(check_rights(R_FUN, FALSE))
		VV_DROPDOWN_OPTION("", "--- /carbon ---")
		VV_DROPDOWN_OPTION(VV_HK_MODIFY_ORGANS, "Modify organs")

/mob/living/carbon/vv_do_topic(client/admin, action)
	if(action != VV_HK_MODIFY_ORGANS)
		return ..()
	var/choice = tgui_alert(admin.mob, "Add or remove an organ?", "Modify Organs", list("Add", "Remove", "Cancel"))
	if(!QDELETED(src) && (choice in list("Add", "Remove")) && check_rights(R_FUN, FALSE, admin.mob))
		var/list/organ_action = list(VV_HK_TARGET = REF(src))
		organ_action[choice == "Add" ? VV_HK_ADD_ORGAN : VV_HK_REMOVE_ORGAN] = TRUE
		admin.vv_modify_organs(organ_action)
