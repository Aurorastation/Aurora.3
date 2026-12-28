/obj/structure/machinery/optable
	name = "operating table"
	desc = "Used for advanced medical procedures."
	icon = 'icons/obj/surgery.dmi'
	icon_state = "table2-idle"
	pass_flags_self = PASSTABLE
	density = TRUE
	anchored = TRUE
	surface_height = 6
	buckle_lying = TRUE
	use_power = POWER_USE_IDLE
	idle_power_usage = 1
	active_power_usage = 5
	component_types = list(
			/obj/item/circuitboard/optable,
			/obj/item/stock_parts/scanning_module = 1
		)

	///The base icon state that will be modified
	var/modify_state = "table2"

	///The person occupying the table, a weakref to a `/mob/living/carbon/human`
	var/datum/weakref/occupant = null

	///If the table is currently suppressing, aka active
	var/suppressing = FALSE

	///The connected surgery computer
	var/obj/structure/machinery/computer/operating/computer = null

	surgery_surface = TRUE

/obj/structure/machinery/optable/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Drag a patient onto the table or use a grab to buckle them in."
	. += "Use Help intent to operate the neural suppressor and another intent to unbuckle the patient."

/obj/structure/machinery/optable/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "The neural suppressors are switched [suppressing ? "on" : "off"]."

/obj/structure/machinery/optable/Initialize()
	..()

	LAZYADD(can_buckle, /mob/living)
	buckle_delay = 30

	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(mark_patient),
		COMSIG_ATOM_EXITED = PROC_REF(unmark_patient),
	)
	AddElement(/datum/element/connect_loc, loc_connections)

	return INITIALIZE_HINT_LATELOAD

/obj/structure/machinery/optable/LateInitialize()
	. = ..()

	//Search for an operating computer and ask it to hook us up
	for(var/obj/structure/machinery/computer/operating/candidate_computer in orange(src, 1))
		if(candidate_computer.hook_table(src))
			break

/obj/structure/machinery/optable/Destroy()
	STOP_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

	//If we have a computer, ask it to unhook us, clear the reference anyways just to be sure
	if(computer)
		computer.unhook_table(src)
	computer = null

	//If there's an occupant, ensure to release the view before dropping the weakref
	var/mob/living/carbon/human/occupant_resolved = occupant?.resolve()
	clear_occupant(occupant_resolved)

	. = ..()

/// Any mob that enters our tile will awaken our processing as it's a potential patient
/obj/structure/machinery/optable/proc/mark_patient(datum/source, mob/living/carbon/potential_patient)
	SIGNAL_HANDLER
	if(!istype(potential_patient))
		return
	START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
	refresh_icon_state()

/// Unmark the potential patient
/obj/structure/machinery/optable/proc/unmark_patient(datum/source, mob/living/carbon/potential_patient)
	SIGNAL_HANDLER
	if(!istype(potential_patient))
		return

	//Stop processing only if it's not the occupant, or the occupant doesn't exist
	var/mob/living/carbon/human/occupant_resolved = get_valid_occupant()
	if(isnull(occupant_resolved) || potential_patient == occupant_resolved)
		STOP_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

		//If it was the occupant, clear the var and give him back the view, and turn off the suppressor
		if(potential_patient == occupant_resolved)
			clear_occupant(occupant_resolved)

		//Reprocess the icon state at the end
		refresh_icon_state()

/obj/structure/machinery/optable/process(seconds_per_tick)
	//We just call the check_occupant for all the processing
	check_occupant(seconds_per_tick)

/**
 * Acquires the view of the patient so that it's locked on the table, instead of eg. remote viewing a camera
 */
/obj/structure/machinery/optable/proc/acquire_view(mob/living/carbon/patient)
	//No point if there's no client
	if(!patient.client)
		return

	//Perspective according to the eye
	patient.client.perspective = EYE_PERSPECTIVE
	patient.client.set_eye(src)

/**
 * Releases the view of the patient back to the mob
 */
/obj/structure/machinery/optable/proc/release_view(mob/living/carbon/patient)
	//No point if there's no client
	if(!patient.client)
		return

	patient.reset_view(null)

/**
 * Clears the current occupant state and releases their view.
 */
/obj/structure/machinery/optable/proc/clear_occupant(mob/living/carbon/human/occupant_resolved)
	suppressing = FALSE
	occupant = null
	if(occupant_resolved)
		release_view(occupant_resolved)

/**
 * Resolves the occupant weakref and clears it if the patient is no longer valid for this table.
 */
/obj/structure/machinery/optable/proc/get_valid_occupant()
	var/mob/living/carbon/human/occupant_resolved = occupant?.resolve()
	if(is_valid_patient(occupant_resolved))
		return occupant_resolved

	if(occupant || suppressing)
		clear_occupant(occupant_resolved)

	return null

/obj/structure/machinery/optable/proc/is_valid_patient(mob/living/carbon/human/patient)
	return istype(patient) && patient == buckled && patient.buckled_to == src && patient.loc == loc && (!occupant_must_be_lying || patient.lying)

/obj/structure/machinery/optable/proc/find_patient()
	var/mob/living/carbon/human/patient = buckled
	if(is_valid_patient(patient))
		return patient

/obj/structure/machinery/optable/can_click_unbuckle(mob/user)
	return user.a_intent != I_HELP

/obj/structure/machinery/optable/post_buckle(atom/movable/changed_occupant)
	. = ..()
	if(buckled)
		START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		check_occupant()
	else
		clear_occupant(occupant?.resolve())
		STOP_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		refresh_icon_state()

/obj/structure/machinery/optable/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
			return
		if(2.0)
			if(prob(50))
				qdel(src)
				return
		if(3.0)
			if(prob(25))
				density = FALSE
	return

/obj/structure/machinery/optable/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	if((user.mutations & HULK))
		visible_message(SPAN_DANGER("\The [visual_actor(user)] destroys \the [src]!"), visible_message_flags = LOCAL_MESSAGE)
		density = FALSE
		qdel(src)
		return

	var/mob/living/carbon/human/occupant_resolved = get_valid_occupant()
	if(!occupant_resolved)
		to_chat(user, SPAN_WARNING("A patient must be buckled to \the [src] before you can use the neural suppressor."))
		return TRUE

	if((user.a_intent != I_HELP) && buckled)
		user_unbuckle(user)
		return

	if(user != occupant_resolved && !use_check_and_message(user)) // Skip checks if you're doing it to yourself or turning it off, this is an anti-griefing mechanic more than anything.
		user.visible_message(SPAN_WARNING("\The [visual_actor(user)] begins switching [suppressing ? "off" : "on"] \the [src]'s neural suppressor."))
		if(!do_after(user, 3 SECONDS, src, DO_UNIQUE))
			return
		if(get_valid_occupant() != occupant_resolved)
			to_chat(user, SPAN_WARNING("The patient is no longer secured to \the [src]."))
			return TRUE

		suppressing = !suppressing
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] switches [suppressing ? "on" : "off"] \the [src]'s neural suppressor."), intent_message = BUTTON_FLICK)
		playsound(loc, SFX_SWITCH, 50, 1)

/**
 * Refreshes the icon state based on the table status
 */
/obj/structure/machinery/optable/proc/refresh_icon_state()
	SHOULD_NOT_SLEEP(TRUE)

	var/mob/living/carbon/human/human_occupant = get_valid_occupant()

	if(istype(human_occupant) && human_occupant.lying && !(human_occupant.isSynthetic()))
		//If there's a bad condition, set the critical table icon
		if(human_occupant.stat == DEAD || human_occupant.is_asystole() || (human_occupant.status_flags & FAKEDEATH) || !human_occupant.pulse())
			icon_state = "[modify_state]-critical"
		//Otherwise, as far as we can tell, the patient is alive; set the active table icon
		else
			icon_state = "[modify_state]-active"

	//Noone on the table or a synthetic, idle status
	else
		icon_state = "[modify_state]-idle"


/obj/structure/machinery/optable/proc/check_occupant(seconds_per_tick)
	SHOULD_NOT_SLEEP(TRUE)

	var/mob/living/carbon/human/occupant_resolved = get_valid_occupant()
	refresh_icon_state()

	//If the occupant is not set
	if(!occupant_resolved)
		//Reset suppression
		suppressing = FALSE

		//Try to find a patient, if you have one, set it as occupant
		//does not mean it's suppressed, just that it's occupying the table
		var/mob/living/carbon/human/new_occupant = find_patient()
		if(new_occupant)
			//Set the occupant weakref and get his view
			occupant = WEAKREF(new_occupant)
			acquire_view(new_occupant)
			refresh_icon_state()

	//We have a patient, and it's not synthetic
	else if(!occupant_resolved.isSynthetic())
		//If the table is on and suppressing
		if(suppressing)
			if(stat & NOPOWER)
				return FALSE

			src.use_power_oneoff(2 KILO WATTS)

			//Set it to unwillful sleep
			occupant_resolved.Sleeping(3.5*seconds_per_tick)
			occupant_resolved.willfully_sleeping = FALSE

			//Blur the vision
			occupant_resolved.eye_blurry = max((3.5*seconds_per_tick), occupant_resolved.eye_blurry)

		return TRUE

	return FALSE

/**
 * To handle the 30 snowflake ways to get a mob on the table
 *
 * * patient - The (will be) occupant
 * * giver - The person that is occupant the `patient` on the table
 *
 * Returns `TRUE` if the patient was taken, `FALSE` otherwise
 */
/obj/structure/machinery/optable/proc/take_occupant(mob/living/carbon/patient, mob/living/carbon/giver)
	//No point if there's no patient
	if(!istype(patient))
		return FALSE

	//Someone is already on the table
	var/mob/living/carbon/human/occupant_resolved = get_valid_occupant()
	if(buckled || occupant_resolved)
		return FALSE

	if(!move_patient_to_table(patient, giver))
		return FALSE

	giver.visible_message(SPAN_NOTICE("[visual_actor(giver)] buckles [visual_actor(patient)] to \the [src]."), SPAN_NOTICE("You buckle [patient == giver ? "yourself" : visual_actor(patient)] to \the [src]."))

	//Add the fingerprints and fibers of both the giver and the patient
	add_fingerprint(giver)
	add_fibers(giver)
	add_fingerprint(patient)
	add_fibers(patient)

	return TRUE

/**
 * Positions a patient on the dense table so they can be buckled. The buckle supplies the lying posture.
 */
/obj/structure/machinery/optable/proc/move_patient_to_table(mob/living/carbon/patient, mob/living/carbon/giver)
	if(QDELETED(patient) || patient.buckled_to || patient.anchored)
		return FALSE
	var/atom/old_location = patient.loc
	if(old_location != loc)
		patient.forceMove(loc)
	if(!QDELETED(patient) && patient.loc == loc && buckle(patient, giver))
		return TRUE
	if(!QDELETED(patient) && !patient.buckled_to && patient.loc == loc && old_location != loc)
		patient.forceMove(old_location)
	return FALSE

/obj/structure/machinery/optable/mouse_drop_receive(atom/dropped, mob/user, params)
	//If the user is a ghost, stop.
	if(isghost(user))
		return

	if(istype(dropped, /obj/item))
		user.drop_from_inventory(dropped, get_turf(src))

	var/mob/living/carbon/patient = dropped
	//No point if it's not a possible patient
	if(!istype(patient))
		return

	//If the user is not able, stop
	if(user.stat || user.restrained())
		return

	if(buckled)
		to_chat(user, SPAN_NOTICE(SPAN_BOLD("\The [src] is already occupied!")))
		return

	if((get_turf(patient) != get_turf(src)))
		var/bucklestatus = patient.bucklecheck(user)
		if(!bucklestatus)
			return

		if(patient == user)
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] starts climbing onto \the [src]."), SPAN_NOTICE("You start climbing onto \the [src]."), vision_distance = 3)
		else
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] starts putting \the [visual_actor(patient)] onto \the [src]."), SPAN_NOTICE("You start putting \the [visual_actor(patient)] onto \the [src]."), vision_distance = 3)

		if(do_mob(user, patient, 1 SECOND, needhand = FALSE))
			//If he's already buckled to something, unbuckle him first
			if(bucklestatus == 2)
				var/obj/structure/LB = patient.buckled_to
				LB.user_unbuckle(user)
			take_occupant(patient, user)
	else
		return ..()

/obj/structure/machinery/optable/proc/check_table(mob/living/patient, mob/user)
	if(!patient.bucklecheck(user))
		return FALSE
	if(buckled)
		to_chat(user, SPAN_WARNING("\The [src] is already occupied!"))
		return FALSE
	if(patient.buckled)
		to_chat(user, SPAN_NOTICE("Unbuckle \the [patient.get_name_for(user)] first!"))
		return FALSE
	if(patient.anchored)
		return FALSE
	return TRUE


/obj/structure/machinery/optable/grab_attack(obj/item/grab/G, mob/user)
	if(isliving(G.grabbed) && check_table(G.grabbed, user))
		if(G.grabbed == user)
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] starts climbing onto \the [src]."), SPAN_NOTICE("You start climbing onto \the [src]."), vision_distance = 3)
		else
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] starts putting \the [visual_actor(G.grabbed)] onto \the [src]."), SPAN_NOTICE("You start putting \the [visual_actor(G.grabbed)] onto \the [src]."), vision_distance = 3)
		if(do_mob(user, G.grabbed, 1 SECOND, needhand = FALSE) && take_occupant(G.grabbed, user))
			qdel(G)
			return TRUE
	return ..()

/obj/structure/machinery/optable/attackby(obj/item/attacking_item, mob/user, params)
	if(default_deconstruction_screwdriver(user, attacking_item))
		return TRUE
	if(default_deconstruction_crowbar(user, attacking_item))
		return TRUE
	if(default_part_replacement(user, attacking_item))
		return TRUE

/obj/structure/machinery/optable/robotics
	name = "machinery chair"
	desc = "Some sort of hybrid between an operating table and a chair, typically used by machinists and roboticists to strap synthetics to while they work on them. \
			It comes with an access cable for easy access to a synthetic's diagnostics unit."
	icon_state = "machinist_or_table"
	density = FALSE
	surface_height = 0
	buckle_lying = -1
	occupant_must_be_lying = FALSE
	can_buckle = list(/mob/living/carbon/human)

/obj/structure/machinery/optable/robotics/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += list("Use a <b>non-help</b> intent to unbuckle.")

/obj/structure/machinery/optable/robotics/refresh_icon_state()
	return

/obj/structure/machinery/optable/robotics/move_patient_to_table(mob/living/carbon/patient, mob/living/carbon/giver)
	return buckle(patient, giver)

/obj/structure/machinery/optable/robotics/buckle(atom/movable/buckling_atom, mob/user)
	. = ..()
	if(.)
		playsound(src, 'sound/effects/metal_close.ogg', 20)
