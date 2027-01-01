/obj/item/forensics/swab
	name = "swab kit"
	desc = "A sterilized cotton swab and vial used to take forensic samples."
	icon_state = "swab"
	var/list/gsr
	var/list/dna
	var/used
	drop_sound = 'sound/items/drop/glass.ogg'
	pickup_sound = 'sound/items/pickup/glass.ogg'

/obj/item/forensics/swab/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Swab kits can be used to gather blood with DNA attached to it by clicking the blood."
	. += "If it fails to collect a sample, it means that particular bit of blood has no associated DNA."
	. += "They can also collect DNA samples directly from people by targetting their mouth to take a saliva sample."
	. += "Gunshot Residue (GSR) can be collected from someones hands by targetting them. If they are wearing gloves, \
	the residue will be taken from the gloves instead."
	. += "GSR samples are put in a slide and examined in a microscope."
	. += "Blood and DNA samples are checked in the DNA analyzer."

/obj/item/forensics/swab/proc/is_used()
	return used

/obj/item/forensics/swab/attack(mob/living/target_mob, mob/living/user, target_zone)

	var/mob/living/carbon/human/H = target_mob
	if(!istype(H))
		return ..()

	if(is_used())
		return

	var/sample_type

	if(!H.dna || !H.dna.unique_enzymes)
		to_chat(user, SPAN_WARNING("They don't seem to have DNA!"))
		return

	if(user != H && H.a_intent != "help" && !H.lying)
		user.visible_message(SPAN_DANGER("\The [visual_actor(user)] tries to take a swab sample from \the [visual_actor(H)], but they move away."))
		return

	var/delay = 1.5 SECONDS
	var/botch_sample = FALSE
	SEND_SIGNAL(user, COMSIG_FORENSICS_COLLECT_SAMPLE, H, &delay, null, null, &botch_sample)

	if(target_zone == BP_MOUTH)
		if(!H.organs_by_name[BP_HEAD])
			to_chat(user, SPAN_WARNING("They don't have a head."))
			return
		if(!H.check_has_mouth())
			to_chat(user, SPAN_WARNING("They don't have a mouth."))
			return
		if(H.wear_mask)
			to_chat(user, SPAN_WARNING("\The [H] is wearing a mask."))
			return
		if(delay > 0 && !do_after(user, delay, H))
			return
		user.visible_message("[visual_actor(user)] swabs \the [visual_actor(H)]'s mouth for a saliva sample.")
		dna = list(H.dna.unique_enzymes)
		if(botch_sample && ishuman(user))
			var/mob/living/carbon/human/human_user = user
			if(!human_user.gloves && human_user.dna?.unique_enzymes)
				dna |= human_user.dna.unique_enzymes
				to_chat(user, SPAN_WARNING("You accidentally brush the cotton tip with your bare fingers while taking the sample!"))
		sample_type = "DNA"

	else if(target_zone == BP_R_HAND || target_zone == BP_L_HAND)
		var/has_hand
		var/obj/item/organ/external/O = H.organs_by_name[BP_R_HAND]
		if(istype(O) && !O.is_stump())
			has_hand = 1
		else
			O = H.organs_by_name[BP_L_HAND]
			if(istype(O) && !O.is_stump())
				has_hand = 1
		if(!has_hand)
			to_chat(user, SPAN_WARNING("They don't have any hands."))
			return
		if(delay > 0 && !do_after(user, delay, H))
			return
		if(H.gloves)
			var/obj/item/clothing/B = H.gloves
			if(!LAZYLEN(B.gunshot_residue))
				to_chat(user, SPAN_WARNING("There is no residue on [H]'s [B]."))
				return
			user.visible_message("[visual_actor(user)] swabs [visual_actor(H)]'s [B] for a sample.")
			if(!botch_sample)
				LAZYADD(gsr, B.gunshot_residue)
			else
				to_chat(user, SPAN_WARNING("You clumsily rub the swab too hard, failing to pick up a clean residue sample!"))
		else
			if(!LAZYLEN(H.gunshot_residue))
				to_chat(user, SPAN_WARNING("There is no residue on [H]'s palms."))
				return
			user.visible_message("[visual_actor(user)] swabs [visual_actor(H)]'s palm for a sample.")
			if(!botch_sample)
				LAZYADD(gsr, H.gunshot_residue)
			else
				to_chat(user, SPAN_WARNING("You clumsily rub the swab too hard, failing to pick up a clean residue sample!"))
		sample_type = "GSR"
	else
		return

	if(sample_type)
		set_used(sample_type, H)
		return
	return 1

/obj/item/forensics/swab/afterattack(var/atom/A, var/mob/user, var/proximity)

	if(!proximity || istype(A, /obj/item/forensics/slide) || istype(A, /obj/structure/machinery/dnaforensics) || ismob(A) || istype(A, /obj/structure/filingcabinet))
		return

	if(is_used())
		to_chat(user, SPAN_WARNING("This swab has already been used."))
		return

	add_fingerprint(user)

	var/list/choices = list()
	if(A.blood_DNA)
		choices |= EVIDENCE_TYPE_BLOOD
	if(istype(A, /obj/item/clothing))
		choices |= EVIDENCE_TYPE_GSR
	if(LAZYLEN(A.other_DNA) && A.other_DNA_type == "saliva")
		choices |= EVIDENCE_TYPE_SALIVA
	var/list/list/additional_evidence = A.get_additional_forensics_swab_info()
	if(additional_evidence && additional_evidence["type"] != "")
		choices |= EVIDENCE_TYPE_ADDITIONAL + " - " + additional_evidence["type"]

	var/choice
	if(!choices.len)
		to_chat(user, SPAN_WARNING("There is no evidence on \the [A]."))
		return
	else if(choices.len == 1)
		choice = choices[1]
	else
		choice = tgui_input_list(usr, "What kind of evidence are you looking for?", "Evidence Collection", choices)

	if(!choice)
		return

	var/delay = 1.5 SECONDS
	var/botch_sample = FALSE
	SEND_SIGNAL(user, COMSIG_FORENSICS_COLLECT_SAMPLE, A, &delay, null, null, &botch_sample)
	if(delay > 0 && !do_after(user, delay, A))
		return

	var/sample_type
	var/sample_message
	switch (choice)
		if (EVIDENCE_TYPE_BLOOD)
			if(!A.blood_DNA || !A.blood_DNA.len) return
			dna = A.blood_DNA.Copy()
			sample_type = "blood"

		if (EVIDENCE_TYPE_GSR)
			var/obj/item/clothing/B = A
			if(!istype(B) || !LAZYLEN(B.gunshot_residue))
				to_chat(user, SPAN_WARNING("There is no residue on \the [A]."))
				return
			LAZYADD(gsr, B.gunshot_residue)
			sample_type = "residue"

		if (EVIDENCE_TYPE_SALIVA)
			if (!LAZYLEN(A.other_DNA)) return
			dna = A.other_DNA.Copy()
			sample_type = "saliva"

		else //additional evidence
			if(additional_evidence["dna"].len)
				dna = additional_evidence["dna"].Copy()
			if(additional_evidence["gsr"])
				gsr = additional_evidence["gsr"]
			sample_type = additional_evidence["sample_type"]
			if(!sample_type)
				crash_with("[user] swabbed \the [A.name] for additional evidence but there was no sample_type defined!")
			sample_message = additional_evidence["sample_message"]

	if(sample_type)
		if(botch_sample)
			if(LAZYLEN(dna) && ishuman(user))
				var/mob/living/carbon/human/human_user = user
				if(!human_user.gloves && human_user.dna?.unique_enzymes)
					dna[human_user.dna.unique_enzymes] = human_user.dna.b_type
					to_chat(user, SPAN_WARNING("You clumsily contaminate the swab with your bare hands while collecting the sample!"))
			else if(LAZYLEN(gsr))
				to_chat(user, SPAN_WARNING("You clumsily rub the swab too hard, failing to pick up a clean residue sample!"))
				gsr.Cut()
		user.visible_message("\The [visual_actor(user)] swabs \the [visual_actor(A)] for a sample.", sample_message || "You swab \the [visual_actor(A)] for a sample.")
		set_used(sample_type, A)

/obj/item/forensics/swab/proc/set_used(var/sample_str, var/atom/source)
	name = "[initial(name)] ([sample_str] - [source])"
	desc = "[initial(desc)] The label on the vial reads 'Sample of [sample_str] from [source].'."
	icon_state = "swab_used"
	used = 1
