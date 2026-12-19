//Merge:
//Joins yourself into an existing gestalt, becoming just a small part of it
//The nymph player moves inside the gestalt and no longer has control of movement or actions
/mob/living/carbon/alien/diona/proc/merge()
	set category = "Abilities"
	set name = "Merge With Gestalt"
	set desc = "Merge yourself into a larger gestalt, you will no longer retain control."

	if(use_check_and_message(usr, USE_ALLOW_NON_ADV_TOOL_USR))
		return FALSE

	var/list/choices = list()
	for(var/mob/living/carbon/human/H in view(1, src))
		if(!Adjacent(H) || !H.client)
			continue
		if(!H.client)
			to_chat(src, SPAN_WARNING("The gestalt [H.get_name_for(src)] seems to not have a mind, we can't merge with them..."))
			continue
		if(is_diona(H) == DIONA_WORKER)
			choices += H

	var/mob/living/M = tgui_input_list(src, "Who do you wish to merge with?", "Merge With Gestalt", choices)

	if(!M)
		to_chat(src, SPAN_WARNING("There are no active gestalts nearby to merge with."))
	else if(!do_merge(M))
		to_chat(src, SPAN_WARNING("You fail to merge with \the [M]..."))


/mob/living/carbon/alien/diona/proc/do_merge(var/mob/living/carbon/human/H)
	if(!istype(H) || !Adjacent(H))
		return FALSE

	to_chat(src, SPAN_WARNING("Requesting consent from [H.get_name_for(src)]"))
	var/r = tgui_alert(H, "[src] wishes to join your collective, and become a part of your gestalt. If you accept they will become an equal part of you, though you will remain in control.", "[src] wishes to join you", list("Welcome!", "No, leave us.."))
	if(r != "Welcome!")
		to_chat(src, SPAN_WARNING("[H.get_name_for(src)] has rejected your wish to merge!"))
		return FALSE

	H.visible_message(SPAN_WARNING("[visual_actor(H)] starts absorbing [visual_actor(src)] into its body."), SPAN_WARNING("You start absorbing [visual_actor(src)]. This will take 15 seconds and both of you must remain still."), SPAN_WARNING("You hear a strange, alien, sucking noise."))
	to_chat(src, SPAN_NOTICE("You feel yourself slowly becoming part of something greater, remain still to finish."))
	face_atom(H)
	H.face_atom(get_turf(src))
	if(do_mob(src, H, 150, needhand = FALSE))
		if(!Adjacent(H) || !isturf(loc)) //The loc check prevents us from absorbing the same nymph multiple times at once
			to_chat(src, SPAN_WARNING("Something went wrong while trying to merge into [H.get_name_for(src)], cancelling."))
			return FALSE

		gestalt = H
		sync_languages(gestalt)
		update_verbs()
		sleep(2) //Altering the verbs list takes some time and it wont complete after the nymph is moved in. This sleep is necessary
		to_chat(H, SPAN_NOTICE("You feel your being twine with that of \the [src] as it merges with your biomass."))
		H.status_flags |= PASSEMOTES
		to_chat(src, SPAN_NOTICE("You feel your being twine with that of \the [H.get_name_for(src)] as you merge with its biomass."))
		for(var/obj/O in src.contents)
			drop_from_inventory(O)
		hat = null
		src.forceMove(H)
	else
		to_chat(src, SPAN_WARNING("Something went wrong while trying to merge into [H.get_name_for(src)], cancelling."))
		return FALSE
	return TRUE



//This verb allows a diona to absorb nymphs - both gestalts and nymphs can use this
//If the target nymph is dead, they are simply recycled as biomass, adding some nutrition
//If the target is alive, they go inside the user, granting a larger amount of biomass and continuing to exist within them
	//If the target is controlled by a player, they will be asked permission first.
	//Absorbing them forcibly is not possible while alive, but they can be killed and recycled if the nymph is ruthless
	//The absorbing player will act as the host, and will remain in control, as well as controlling the eventual gestalt
/mob/living/carbon/proc/absorb_nymph()
	set category = "Abilities"
	set name = "Absorb Nymph"
	set desc = "Absorb a diona nymph into yourself, you will remain in control and gain any biomass it has absorbed."

	var/list/choices = list()
	for(var/mob/living/carbon/alien/diona/C in view(1, src))
		if(!Adjacent(C) || C.gestalt || C == src) //cant steal nymphs right out of other gestalts
			continue
		choices += C

	var/mob/living/carbon/alien/diona/M = tgui_input_list(src, "Which nymph do you wish to absorb?", "Absorb Nymph", choices)

	if(!M)
		to_chat(src, SPAN_WARNING("There are no nymphs in your vicinity."))
	else if(!do_absorb(M))
		to_chat(src, SPAN_WARNING("You fail to merge with \the [M]."))



/mob/living/carbon/proc/do_absorb(var/mob/living/carbon/alien/diona/D)
	if(D.key)
		//Code for requesting permission goes here. We will return if its denied or ignored
		to_chat(src, SPAN_WARNING("Requesting consent from [D]."))
		var/r = tgui_alert(D, "[src] wishes to absorb your being, and make you a part of their gestalt. If you accept you will join with them, and give up control to be a part of their collective. \nYou will be part of their larger gestalt if they grow later, too, and all of your stored biomass will be transferred to them. You can split away at anytime, but you cannot reclaim the biomass. Do you wish to be absorbed?", "[src] wishes to absorb you", list("Yes, I will join!", "No, I wish to remain alone!"))
		if(r != "Yes, I will join!")
			to_chat(src, SPAN_WARNING("[D] has refused to join you!"))
			return
		else if(!Adjacent(D) || !isturf(D.loc))
			to_chat(src, SPAN_WARNING("\The [D] must remain close to the collective if [D.get_pronoun("he")] wishes to be part of us."))
			return

	src.visible_message(SPAN_WARNING("[visual_actor(src)] starts absorbing [visual_actor(D)] into its body."), SPAN_WARNING("You start absorbing [visual_actor(D)]. This will take 15 seconds and both of you must remain still."), SPAN_WARNING("You hear a strange, alien, sucking noise."))
	to_chat(D, SPAN_NOTICE("You feel yourself slowly becoming part of something greater, remain still to finish."))
	face_atom(D)
	D.face_atom(get_turf(src))
	if(do_mob(src, D, 150, needhand = FALSE))
		if(!Adjacent(D) || !isturf(D.loc)) //The loc check prevents us from absorbing the same nymph multiple times at once
			to_chat(src, SPAN_WARNING("\The [D] must remain close to the collective if [D.get_pronoun("he")] wishes to be part of us."))
			return

		if(D.stat == DEAD)
			src.adjustNutritionLoss(-NYMPH_ABSORB_NUTRITION * NYMPH_ABSORB_DEAD_FACTOR)
			qdel(D)
			return TRUE
		else
			D.gestalt = src
			D.sync_languages(D.gestalt)
			D.update_verbs()
			sleep(2)
			if(is_diona() == DIONA_NYMPH) //We only care about biomass if we're a nymph
				src.adjustNutritionLoss(-NYMPH_ABSORB_NUTRITION)
				src.adjustNutritionLoss(-D.nutrition)
				D.nutrition = FALSE
			to_chat(D, SPAN_NOTICE("You feel your being entwine with that of \the [src] as you merge with its biomass."))
			to_chat(src, SPAN_NOTICE("You feel your being entwine with that of \the [D] as it merges with your biomass."))
			for(var/obj/O in D.contents)
				D.drop_from_inventory(O)
			D.hat = null
			D.forceMove(src)
			D.set_stat(CONSCIOUS)
			status_flags |= PASSEMOTES
			return TRUE
	else
		return FALSE

//Split allows a nymph to peel away from a gestalt and be a lone agent
/mob/living/carbon/alien/diona/proc/split()
	set category = "Abilities"
	set name = "Break From Gestalt"
	set desc = "Split away from your gestalt as a lone nymph."

	if(use_check_and_message(usr))
		return FALSE

	if(echo)
		to_chat(src, SPAN_NOTICE("Your host is still storing you as a nymphatic husk and preventing your departure."))
		return

	if(!iscarbon(loc))
		remove_verb(src, /mob/living/carbon/alien/diona/proc/split)
		return

	var/r = tgui_alert(src, "Splitting will remove you from your gestalt and deposit you on the ground, allowing you continue alone. If you had any stored biomass before you joined the gestalt, you will not get it back. Are you sure you wish to split?", "Confirm Split", list("I am ready to leave.", "I'll stick around."))
	if(r != "I am ready to leave.")
		return

	to_chat(gestalt, SPAN_WARNING("You feel a pang of loss as [src] splits away from your biomass."))
	to_chat(src, SPAN_NOTICE("You wiggle out of the depths of [gestalt]'s biomass and plop to the ground."))

	if(gestalt.is_diona() == DIONA_NYMPH)
		gestalt.adjustNutritionLoss(NYMPH_ABSORB_NUTRITION)

	split_languages(gestalt)
	forceMove(get_turf(src))
	set_stat(CONSCIOUS)
	gestalt = null
	update_verbs()

//Draws a sizeable blood sample from a victim to read their DNA and learn languages
/mob/living/carbon/proc/sample()
	set category = "Abilities"
	set name = "Sample DNA"
	set desc = "Learn languages by draining some blood from a nearby lifeform. You will partially learn any language it knows."

	//For fun factor, we'll allow the nymph to choose nonvalid targets
	var/list/choices = list()
	for(var/mob/living/L in view(1, src))
		if(L == src)
			continue
		if(!Adjacent(L))
			continue
		if(L.is_diona())
			continue
		choices += L

	if(!length(choices))
		to_chat(src, SPAN_WARNING("There are no life forms nearby to sample!"))
		return

	var/mob/living/donor = tgui_input_list(src, "Who do you wish to sample?", "Blood Sampling", choices)
	if(!donor || !Adjacent(donor))
		return

	face_atom(donor)
	var/types = donor.find_type()

	if(types & TYPE_SYNTHETIC)
		visible_message(SPAN_DANGER("[visual_actor(src)] attempts to bite into [visual_actor(donor, donor.name)] but leaps back in surprise as its fangs hit metal."), SPAN_DANGER("You attempt to sink your fangs into [visual_actor(donor, donor.name)] and get a faceful of unyielding steel as the force breaks several fine protrusions in your mouth."))
		donor.adjustBruteLoss(2)
		adjustBruteLoss(15) //biting metal hurts!
	else if (isanimal(donor) && (types & TYPE_ORGANIC) && donor.stat != DEAD)
		visible_message(SPAN_DANGER("[visual_actor(src)] bites into [visual_actor(donor, donor.name)] and drains some of their blood."), SPAN_DANGER("You bite into [visual_actor(donor, donor.name)] and drain some of their blood."))
		to_chat(src, SPAN_DANGER("This simple creature has insufficient intelligence for you to learn anything!"))
		donor.adjustBruteLoss(4)
		adjustNutritionLoss(-20)
	else if (types & TYPE_WEIRD)
		visible_message(SPAN_DANGER("[visual_actor(src)] attempts to bite into [visual_actor(donor, donor.name)] but passes right through it!."), SPAN_DANGER("You attempt to sink your fangs into [visual_actor(donor, donor.name)] but pass right through it!"))
	else if (ishuman(donor))
		var/datum/dionastats/DS = get_dionastats()
		if(DS)
			DS.do_blood_suck(src, donor)

/mob/living/carbon/alien/diona/proc/transferMind(var/atom/A)
	set category = "Abilities"
	set name = "Switch Nymph"
	set desc = "Transfer your control manually to another nymph in sight."

	for(var/mob/living/carbon/alien/diona/D in view(7))
		if(D.master_nymph == src && mind && !client) //if the nymph is subservient to you
			mind.transfer_to(D)
			D.stunned = 0 //Switching mind seems to temporarily stun mobs
			for(var/mob/living/carbon/alien/diona/DIO in src.birds_of_feather) //its me!
				DIO.master_nymph = D
			break
		return TRUE

/mob/living/carbon/proc/echo_eject()
	set category = "Abilities"
	set name = "Eject Echo"
	set desc = "Eject any nymphatic husks."

	if(use_check_and_message(usr))
		return FALSE

	var/energy = FALSE
	var/r = tgui_alert(src, "Do you choose to eject echoes as nymphs or energy?", "Identify Waste", list("Energy", "Nymphs"))
	if(r == "Energy")
		energy = TRUE

	for(var/mob/living/carbon/alien/diona/D in src)
		if(D.mind && D.echo)
			if(energy)
				var/mob/living/simple_animal/shade/bluespace/BS = new /mob/living/simple_animal/shade/bluespace(get_turf(D))
				to_chat(D, SPAN_DANGER("You feel your nymphatic husk split as you are released again as pure energy!"))
				D.mind.transfer_to(BS)
				to_chat(BS, "<b>You are now a bluespace echo - consciousness imprinted upon wavelengths of bluespace energy. You currently retain no memories of your previous life, but do express a strong desire to return to corporeality. You will die soon, fading away forever. Good luck!</b>")
				qdel(D)
			else
				to_chat(src, SPAN_WARNING("You feel a pang of loss as [src] splits away from your biomass."))
				to_chat(D, SPAN_NOTICE("You wiggle out of the depths of [src.loc]'s biomass and plop to the ground."))

				if(D.gestalt.is_diona() == DIONA_NYMPH)
					D.gestalt.adjustNutritionLoss(NYMPH_ABSORB_NUTRITION)

				D.split_languages(D.gestalt)
				D.forceMove(get_turf(src))
				D.gestalt = null
				D.update_verbs()

	verbs.Remove(/mob/living/carbon/proc/echo_eject)

/mob/living/carbon/human/proc/consume_nutrition_from_air()
	set category = "Abilities"
	set name = "Toggle Consuming Air For Nutrition"
	set desc = "Consumes air, restoring part of the nutrition."

	if(stat == DEAD)
		return

	if(!consume_nutrition_from_air && (nutrition / max_nutrition > 0.25))
		to_chat(src, SPAN_WARNING("You still have plenty of nutrition left. Consuming air is the last resort."))
		return

	consume_nutrition_from_air = !consume_nutrition_from_air
	to_chat(src, SPAN_NOTICE("You [consume_nutrition_from_air ? "started" : "stopped"] consuming air for nutrition."))

/mob/living/carbon/human/proc/create_structure()
	set category = "Abilities"
	set name = "Create Structure"
	set desc = "Expend nymphs or biomass to create structures."

	if(!is_diona(src))
		to_chat(src, SPAN_DANGER("You are not a Diona! You should not have this ability."))
		LOG_DEBUG("Non-Diona [name] had Create Structure ability.")
		return

	if(use_check_and_message(src, USE_ALLOW_NON_ADV_TOOL_USR))
		return

	var/can_use_biomass
	if(nutrition >= max_nutrition * 0.25)
		can_use_biomass = TRUE

	var/can_use_limbs = TRUE
	var/list/viable_limbs = list(BP_L_ARM, BP_R_ARM)
	for(var/limb in viable_limbs)
		var/obj/item/organ/external/O = organs_by_name[limb]
		if(!O)
			can_use_limbs = FALSE
			break

	var/build_method // What are we using to build this thing?
	if(can_use_biomass)
		to_chat(src, SPAN_NOTICE("We will expend biomass to create this structure."))
		build_method = "biomass"
	else if(can_use_limbs)
		to_chat(src, SPAN_NOTICE("We will detach our arm nymphs and have them form the structure."))
		build_method = "nymphs"
	else
		to_chat(src, SPAN_NOTICE("We do not have the nymphs nor the biomass to do this!"))
		return

	var/list/diona_structures = list(
			"Wall" = /turf/simulated/wall/diona,
			"Floor" = /turf/simulated/floor/diona,
			"Glow Bulb" = /obj/structure/diona/bulb/unpowered,
			"Cancel" = null
			)

	var/chosen_structure
	chosen_structure = tgui_input_list(src, "Choose a structure to grow.", "Structure Selection", diona_structures)
	if(!chosen_structure || chosen_structure == "Cancel")
		to_chat(src, SPAN_WARNING("We have elected to not grow anything right now."))
		return

	if(use_check_and_message(src))
		return

	if(chosen_structure)
		to_chat(src, SPAN_NOTICE("We are now creating a [lowertext(chosen_structure)] using our [build_method]..."))

	if(do_after(src, 50))
		if(build_method == "biomass") // checking again, a lot can change in a short amount of time - geeves
			if(nutrition >= max_nutrition * 0.25)
				nutrition -= max_nutrition * 0.25
			else
				to_chat(src, SPAN_WARNING("We do not have enough biomass!"))
				return
		else if(build_method == "nymphs")
			for(var/limb in viable_limbs)
				var/obj/item/organ/external/O = organs_by_name[limb]
				if(!O)
					to_chat(src, SPAN_WARNING("We lost our arm while constructing!"))
					return
				O.droplimb(TRUE, DROPLIMB_EDGE)
				qdel(O)
		var/structure_path = diona_structures[chosen_structure]
		var/turf/T = get_turf(src)
		if(ispath(structure_path, /turf))
			T.ChangeTurf(structure_path)
		else
			new structure_path(T)

/mob/living/carbon/alien/diona/proc/remove_hat()
	set category = "Abilities"
	set name = "Remove Hat"
	set desc = " Remove your hat."

	if(hat)
		src.drop_from_inventory(hat)
		hat = null
		visible_message(SPAN_WARNING("[visual_actor(src)] removes their hat!"))
	else
		to_chat(src, SPAN_WARNING("You have no hat!"))
