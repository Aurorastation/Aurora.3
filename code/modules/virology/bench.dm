/obj/item/virology_sample
	name = "sealed sample vial"
	desc = "An empty diagnostic vial. Use it on a patient to collect a sample for the virology bench."
	icon = 'icons/obj/item/reagent_containers/glass.dmi'
	icon_state = "vial"
	w_class = WEIGHT_CLASS_TINY
	var/patient_label
	var/illness_id
	var/screened = FALSE
	var/assayed = FALSE
	var/dose_dispensed = FALSE

/obj/item/virology_sample/attack(mob/living/carbon/human/target, mob/living/user, target_zone)
	if(!istype(target) || target.stat == DEAD || target.isSynthetic() || patient_label)
		to_chat(user, SPAN_WARNING("You need an unused vial and a living, organic patient."))
		return TRUE
	if(target.character_id && !target.virology_loaded)
		SSdisease.restore_case(target)
		if(QDELETED(target) || QDELETED(src))
			return TRUE
		if(!target.virology_loaded)
			to_chat(user, SPAN_WARNING("The patient’s case record is unavailable. Try again in a moment."))
			return TRUE
	if(!user.Adjacent(target) || loc != user)
		return TRUE
	user.visible_message(SPAN_NOTICE("[user] starts collecting a diagnostic sample from [target]."))
	if(!do_after(user, 3 SECONDS, target, DO_UNIQUE) || QDELETED(src) || loc != user || patient_label || QDELETED(target) || target.stat == DEAD || target.virology_loading)
		return TRUE
	patient_label = target.real_name
	var/datum/virology_case/case = target.virology_case
	if(case?.stage_at(virology_wall_time()))
		illness_id = case.illness.id
	name = "sample vial ([patient_label])"
	desc = "A sealed diagnostic sample. Insert it into a virology bench."
	return TRUE

/obj/item/virology_dose
	name = "matched virology dose"
	desc = "A prepared treatment. Use it on the patient to administer it."
	icon = 'icons/obj/chemical.dmi'
	icon_state = "pill17"
	w_class = WEIGHT_CLASS_TINY
	var/illness_id
	var/administering = FALSE

/obj/item/virology_dose/attack(mob/living/carbon/human/target, mob/living/user, target_zone)
	if(administering)
		return TRUE
	var/datum/virology_case/case = istype(target) && target.stat != DEAD ? target.virology_case : null
	if(!case || case.illness.id != illness_id || case.treated_at || !case.stage_at(virology_wall_time()))
		to_chat(user, SPAN_WARNING("This dose does not match an untreated active case in [target]."))
		return TRUE
	administering = TRUE
	if(do_after(user, 3 SECONDS, target, DO_UNIQUE) && !QDELETED(src) && loc == user && !QDELETED(target) && target.stat != DEAD && target.virology_case == case)
		if(case.treat(illness_id))
			user.visible_message(SPAN_NOTICE("[user] administers a matched dose to [target]."))
			qdel(src)
			return TRUE
		to_chat(user, SPAN_WARNING("The dose could not be administered. Please try again."))
	administering = FALSE
	return TRUE

/obj/structure/machinery/virology_bench
	name = "virology bench"
	desc = "A diagnostic bench that screens sealed samples, identifies illnesses, and dispenses matched treatments."
	icon = 'icons/obj/virology.dmi'
	icon_state = "analyser"
	anchored = TRUE
	density = TRUE
	idle_power_usage = 60
	active_power_usage = 300
	var/obj/item/virology_sample/sample
	var/test_in_progress
	var/test_complete_at = 0
	var/notice

/obj/structure/machinery/virology_bench/Destroy()
	if(sample)
		sample.forceMove(get_turf(src))
	sample = null
	return ..()

/obj/structure/machinery/virology_bench/attackby(obj/item/attacking_item, mob/user)
	if(!istype(attacking_item, /obj/item/virology_sample))
		return ..()
	var/obj/item/virology_sample/vial = attacking_item
	if(sample || !vial.patient_label)
		to_chat(user, SPAN_WARNING(sample ? "Eject the loaded sample first." : "Collect a patient sample before inserting the vial."))
		return TRUE
	if(!user.drop_from_inventory(vial, src))
		return TRUE
	sample = vial
	notice = null
	ui_interact(user)
	return TRUE

/obj/structure/machinery/virology_bench/attack_hand(mob/user)
	if(..())
		return TRUE
	ui_interact(user)
	return TRUE

/obj/structure/machinery/virology_bench/proc/cancel_test(reason)
	if(test_in_progress)
		test_in_progress = null
		test_complete_at = 0
		notice = reason
		update_use_power(POWER_USE_IDLE)
		STOP_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

/obj/structure/machinery/virology_bench/power_change()
	. = ..()
	if(INOPERABLE(src))
		cancel_test("Test interrupted by a power loss or fault. Eject the vial or try again after service.")

/obj/structure/machinery/virology_bench/process(seconds_per_tick)
	if(!test_in_progress)
		return PROCESS_KILL
	if(INOPERABLE(src) || QDELETED(sample) || sample.loc != src)
		cancel_test("Test interrupted. Check the equipment and sample.")
		return
	if(world.time < test_complete_at)
		return
	if(test_in_progress == "screen")
		sample.screened = TRUE
	else
		sample.assayed = TRUE
	cancel_test(null)

/obj/structure/machinery/virology_bench/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "VirologyBench", name, 470, 390)
		ui.open()

/obj/structure/machinery/virology_bench/ui_data(mob/user)
	var/list/profiles = SSdisease.catalog()
	var/singleton/virology_illness/profile = sample?.illness_id ? profiles[sample.illness_id] : null
	return list(
		"patient" = sample?.patient_label,
		"screen" = sample?.screened ? (profile?.screen_result || "No active illness detected in this sample.") : null,
		"assay" = sample?.assayed ? (profile ? "[profile.name]. [profile.assay_result]" : "No known illness identified.") : null,
		"can_dose" = (sample?.assayed && !sample.dose_dispensed && profile?.treated_recovery_duration) ? TRUE : FALSE,
		"test" = test_in_progress,
		"seconds_left" = max(0, CEILING((test_complete_at - world.time) / (1 SECONDS), 1)),
		"powered" = !INOPERABLE(src),
		"notice" = notice,
	)

/obj/structure/machinery/virology_bench/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !Adjacent(ui.user))
		return
	if(action == "eject")
		eject_sample(ui.user)
		return TRUE
	if(INOPERABLE(src))
		return FALSE
	if(action == "vial")
		ui.user.put_in_hands(new /obj/item/virology_sample(get_turf(src)))
		return TRUE
	if(!sample || sample.loc != src || test_in_progress)
		return FALSE
	switch(action)
		if("screen", "assay")
			if((action == "screen" && sample.screened) || (action == "assay" && sample.assayed))
				return FALSE
			test_in_progress = action
			test_complete_at = world.time + (action == "screen" ? 12 SECONDS : 30 SECONDS)
			notice = null
			update_use_power(POWER_USE_ACTIVE)
			START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
			return TRUE
		if("dose")
			var/list/profiles = SSdisease.catalog()
			var/singleton/virology_illness/profile = sample.illness_id ? profiles[sample.illness_id] : null
			if(!sample.assayed || sample.dose_dispensed || !profile?.treated_recovery_duration)
				return FALSE
			sample.dose_dispensed = TRUE
			var/obj/item/virology_dose/dose = new(get_turf(src))
			dose.illness_id = profile.id
			dose.name = "[profile.name] dose"
			ui.user.put_in_hands(dose)
			return TRUE

/obj/structure/machinery/virology_bench/verb/eject_vial()
	set name = "Eject Sample Vial"
	set category = "Object"
	set src in oview(1)
	if(!usr.incapacitated() && Adjacent(usr))
		eject_sample(usr)

/obj/structure/machinery/virology_bench/proc/eject_sample(mob/user)
	if(!sample)
		return
	cancel_test("Test canceled. Sample recovered.")
	var/obj/item/virology_sample/vial = sample
	sample = null
	vial.forceMove(get_turf(src))
	user.put_in_hands(vial)
	SStgui.update_uis(src)
