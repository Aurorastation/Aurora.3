// Repairs robotic limbs and silicon mobs, with a limited number of uses.
/obj/item/stack/nanopaste
	name = "nanopaste"
	singular_name = "nanite swarm"
	desc = "A tube of paste containing swarms of repair nanites. Very effective in repairing robotic machinery."
	icon = 'icons/obj/item/stacks/nanopaste.dmi'
	icon_state = "tube"
	item_state = "tube"
	contained_sprite = TRUE
	origin_tech = list(TECH_MATERIAL = 4, TECH_ENGINEERING = 3)
	amount = 10
	surgerysound = 'sound/items/surgery/bonegel.ogg'

	desc_extended = "It takes significantly longer to apply nanopaste to yourself than it does to apply it to others. Nanites are best enjoyed with a friend!"

	/// What materials does it take to fabricate nanopaste?
	var/list/construction_cost = list(MATERIAL_STEEL = 7000, MATERIAL_GLASS = 7000)
	/// How long does it take to apply nanopaste?
	var/time_to_apply = 2 SECONDS
	/// Multiplier applied to time_to_apply, if we want it to take longer in some situations.
	var/application_multiplier = 5
	/// Used to prevent applying nanopaste multiple times at once.
	var/application_in_progress = FALSE

/obj/item/stack/nanopaste/update_icon()
	var/amount = round(get_amount() / 2)
	if(amount >= 5)
		icon_state = "[initial(icon_state)]"
	else if(amount > 0)
		icon_state = "[initial(icon_state)]-[amount]"
	else
		icon_state = "[initial(icon_state)]-empty"
	check_maptext(MAPTEXT_TINY_UNICODE(amount))

/obj/item/stack/nanopaste/attack(mob/living/target_mob, mob/living/user, target_zone)
	var/application_time = time_to_apply // Local variant declared inside the proc so changes to it do not persist.

	if(!ismob(target_mob) || !istype(user))
		return FALSE
	if (!can_use(1, user))
		return FALSE
	if(application_in_progress)
		to_chat(user, SPAN_WARNING("You are already applying \the [src]!"))
		return FALSE
	if(isipc(target_mob))
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/internal/machine/surge/surge = H.internal_organs_by_name[BP_SURGE_PROTECTOR]
		if(surge && surge.surge_left <= 2 && can_use(initial(amount), user))
			application_in_progress = TRUE
			var/choice = tgui_alert(user, "Repair damage normally, or consume a full tube to refill the surge protector to five charges?", "Apply Nanopaste", list("Repair", "Recharge", "Cancel"))
			if(choice == "Recharge")
				var/recharged = recharge_surge(H, user, surge)
				application_in_progress = FALSE
				return recharged
			application_in_progress = FALSE
			if(choice != "Repair" || QDELETED(src) || QDELETED(H) || user.get_active_hand() != src || !user.Adjacent(H) || !can_use(1, user))
				return FALSE
	if(isrobot(target_mob) || isAI(target_mob))
		if (isrobot(target_mob))	//Repairing cyborgs
			var/mob/living/silicon/robot/R = target_mob
			if (!R.getBruteLoss() && !R.getFireLoss())
				to_chat(user, SPAN_NOTICE("All [R]'s systems are nominal."))
				return FALSE
		else if (isAI(target_mob))  //Repairing AIs
			var/mob/living/silicon/ai/A = target_mob
			if (!A.getBruteLoss() && !A.getFireLoss())
				to_chat(user, SPAN_NOTICE("All of [A]'s systems are nominal."))
				return FALSE

		if(target_mob == user)
			application_time *= application_multiplier // It takes longer to apply nanopaste to yourself than to someone else.

		if (application_in_progress == FALSE)
			application_in_progress = TRUE
			user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] begins to apply some [src] to \the [visual_actor(target_mob)]."),\
									SPAN_NOTICE("You begin to apply some [src] to \the [visual_actor(target_mob)]."))
			if(do_mob(user, target_mob, application_time))
				if(isrobot(target_mob))
					var/mob/living/silicon/robot/R = target_mob
					R.adjustBruteLoss(-15)
					R.adjustFireLoss(-15)
					R.updatehealth()
				else if(isAI(target_mob))
					var/mob/living/silicon/ai/A = target_mob
					A.adjustBruteLoss(-15)
					A.adjustFireLoss(-15)
					A.updatehealth()
				use(1)
				user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] successfully applies some [src] on [visual_actor(target_mob)]'s damaged areas."),\
										SPAN_NOTICE("You successfully apply some [src] on [visual_actor(target_mob)]'s damaged areas."))
			application_in_progress = FALSE
		else
			to_chat(user, SPAN_WARNING("You are too focused applying \the [src] to do it multiple times simultaneously!"))


	else if(ishuman(target_mob))		//Repairing robolimbs
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/external/S = H.get_organ(target_zone)

		if (S && (S.status & ORGAN_ASSISTED))
			var/datum/component/synthetic_endoskeleton/endoskeleton = H.GetComponent(/datum/component/synthetic_endoskeleton)
			if(istype(endoskeleton) && endoskeleton.damage)
				if(target_mob == user)
					if(endoskeleton.damage >= endoskeleton.max_damage * 0.5)
						to_chat(user, SPAN_WARNING("Your control over your limbs is too damaged to apply the nanopaste precisely!"))
						return
					application_time *= application_multiplier // It takes longer to apply nanopaste to yourself than to someone else.

				if (application_in_progress == FALSE)
					application_in_progress = TRUE
					user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] begins to apply nanite past to the broken support systems of [user != target_mob ? " \the [visual_actor(target_mob)]'s" : "\the [visual_actor(user)]'s"] endoskeleton..."), \
						SPAN_NOTICE("You begin to apply nanite paste to the broken support systems of [user != target_mob ? " \the [visual_actor(target_mob)]'s" : "your"] endoskeleton..."))
					if(do_mob(user, target_mob, application_time))
						SEND_SIGNAL(target_mob, COMSIG_SYNTH_ENDOSKELETON_REPAIR, rand(15, 30))
						user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] mends the broken links in [user != target_mob ? " \the [visual_actor(target_mob)]'s" : "\the [visual_actor(user)]'s"] endoskeleton with \the [src]."),\
												SPAN_NOTICE("You successfully mend the broken links in [user == target_mob ? "your" : "[visual_actor(target_mob)]'s"] endoskeleton with \the [src]."))
						use(1)
					application_in_progress = FALSE

			if(S.get_damage())
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)

				if(S.limb_name == BP_HEAD)
					if(H.head && istype(H.head,/obj/item/clothing/head/helmet/space))
						to_chat(user, SPAN_WARNING("You can't apply [src] through [H.head]!"))
						return
				else
					if(H.wear_suit && istype(H.wear_suit,/obj/item/clothing/suit/space))
						to_chat(user, SPAN_WARNING("You can't apply [src] through [H.wear_suit]!"))
						return
				if(target_mob == user)
					application_time *= application_multiplier // It takes longer to apply nanopaste to yourself than to someone else.

				if (application_in_progress == FALSE)
					application_in_progress = TRUE
					user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] begins to apply some nanite paste at[user != target_mob ? " \the [visual_actor(target_mob)]'s" : " \the [visual_actor(user)]"] [S.name] with \the [src]."),\
											SPAN_NOTICE("You begin to apply some nanite paste at[user != target_mob ? " \the [visual_actor(target_mob)]'s" : " \the [visual_actor(user)]"] [S.name] with \the [src]."))
					if(do_mob(user, target_mob, application_time))
						S.heal_damage(15, 15, robo_repair = 1)
						H.updatehealth()
						use(1)
						user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] successfully applies some nanite paste at[user != target_mob ? " \the [visual_actor(target_mob)]'s" : " \the [visual_actor(user)]"] [S.name] with \the [src]."),\
												SPAN_NOTICE("You successfully apply some nanite paste at [user == target_mob ? "your" : "[visual_actor(target_mob)]'s"] [S.name]."))
					application_in_progress = FALSE
				else
					to_chat(user, SPAN_WARNING("You are too focused applying \the [src] to do it multiple times simultaneously!"))

			else
				to_chat(user, SPAN_NOTICE("Nothing to fix here."))
		else
			if (can_operate(H))
				if (do_surgery(H,user,src))
					return
			else
				to_chat(user, SPAN_NOTICE("Nothing to fix in here."))

/// Recharge an existing protector with two or fewer charges using one full tube. No surgical access is required.
/obj/item/stack/nanopaste/proc/recharge_surge(mob/living/carbon/human/target, mob/living/user, obj/item/organ/internal/machine/surge/surge)
	if(QDELETED(src) || QDELETED(target) || QDELETED(surge) || user.get_active_hand() != src || !user.Adjacent(target) || !can_use(initial(amount), user))
		return FALSE
	if(target.internal_organs_by_name[BP_SURGE_PROTECTOR] != surge || surge.surge_left > 2)
		return FALSE
	var/application_time = time_to_apply
	if(target == user)
		application_time *= application_multiplier
	user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] begins applying a full tube of nanopaste to recharge [visual_actor(target)]'s surge protector."), SPAN_NOTICE("You begin applying a full tube of nanopaste to recharge [visual_actor(target)]'s surge protector."))
	if(!do_mob(user, target, application_time))
		return FALSE
	// The tube, organ, or charge count may have changed during the application.
	if(QDELETED(src) || QDELETED(target) || QDELETED(surge) || !can_use(initial(amount), user))
		return FALSE
	if(target.internal_organs_by_name[BP_SURGE_PROTECTOR] != surge || surge.surge_left > 2)
		to_chat(user, SPAN_WARNING("The surge protector has more than two charges or is no longer installed. No nanopaste was consumed."))
		return FALSE
	surge.recharge()
	user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] uses a full tube of nanopaste to recharge [visual_actor(target)]'s surge protector."), SPAN_NOTICE("You use a full tube of nanopaste to recharge [visual_actor(target)]'s surge protector."))
	to_chat(target, SPAN_NOTICE("Your surge prevention module has been recharged to [surge.surge_left] charges."))
	use(initial(amount))
	return TRUE

// Antagonist-specific nanopaste. Functions similarly to usual nanopaste, except that it also applies a surge protection organ to the target.
// This organ protects the target from a specific number of EMPs. Intended to provide antagonist IPCs counterplay to ions.
/obj/item/stack/nanopaste/surge
	name = "modified nanopaste"
	singular_name = "nanite swarm"
	desc = "A tube of paste containing swarms of repair nanites. This one appears to contain different nanites."
	icon_state = "tube-surge"
	item_state = "tube-surge"
	origin_tech = list(TECH_MATERIAL = 4, TECH_ENGINEERING = 4, TECH_MAGNET = 5, TECH_POWER = 5, TECH_COMBAT = 3, TECH_ILLEGAL = 4)
	amount = 20
	var/used = FALSE
	construction_cost = null

/obj/item/stack/nanopaste/surge/attack(mob/living/target_mob, mob/living/user, target_zone)
	var/mob/living/carbon/human/M = target_mob
	if (!istype(M) || !istype(user))
		return FALSE

	if(used)
		to_chat(user, SPAN_WARNING("[src] has depleted it's nanites."))
		return FALSE
	if(application_in_progress)
		to_chat(user, SPAN_WARNING("You are already applying \the [src]!"))
		return FALSE

	if (isipc(M))
		var/obj/item/organ/internal/machine/surge/s = M.internal_organs_by_name[BP_SURGE_PROTECTOR]
		if(isnull(s))
			user.visible_message(
			SPAN_NOTICE("[visual_actor(user)] is trying to apply [src] to [(M == user) ? ("itself") : (M)]!"),
			SPAN_NOTICE("You start applying [src] to [(M == user) ? ("yourself") : (M)]!")
			)

			application_in_progress = TRUE
			var/installed = do_mob(user, M, 2)
			application_in_progress = FALSE
			if(!installed || QDELETED(src) || QDELETED(M) || used || M.internal_organs_by_name[BP_SURGE_PROTECTOR])
				return FALSE

			s = new /obj/item/organ/internal/machine/surge(M)
			s.replaced(M, M.get_organ(BP_CHEST))
			user.visible_message(
			SPAN_NOTICE("[visual_actor(user)] applies some nanite paste to [(M == user) ? ("itself") : (M)]!"),
			SPAN_NOTICE("You apply [src] to [(M == user) ? ("youself") : (M)].")
			)
			to_chat(M, SPAN_NOTICE("You can feel nanites inside you creating something new. An internal OS voice states \"Warning: surge prevention module has been installed, it has [s.surge_left] preventions left!\""))
			amount = 0
			used = TRUE
			return TRUE
		else
			if(s.surge_left <= 2)
				user.visible_message(
				SPAN_NOTICE("[visual_actor(user)] is trying to apply [src] to [(M == user) ? ("itself") : (M)]!"),
				SPAN_NOTICE("You start applying [src] to [(M == user) ? ("yourself") : (M)]!")
				)

				application_in_progress = TRUE
				var/recharged = do_mob(user, M, 2)
				application_in_progress = FALSE
				if(!recharged || QDELETED(src) || QDELETED(M) || QDELETED(s) || used)
					return FALSE
				if(M.internal_organs_by_name[BP_SURGE_PROTECTOR] != s || s.surge_left > 2)
					return FALSE

				s.recharge()

				user.visible_message(
				SPAN_NOTICE("[visual_actor(user)] applies some nanite paste to [(M == user) ? ("itself") : (M)]!"),
				SPAN_NOTICE("You apply [src] to [(M == user) ? ("yourself") : (M)].")
				)
				to_chat(M,  SPAN_NOTICE("You can feel nanites inside you regenerating your surge prevention module. An internal OS voice states \"Warning: surge prevention module repaired, it has [s.surge_left] preventions left!\""))
				amount = 0
				used = TRUE
				return TRUE

			to_chat(user, SPAN_WARNING("[(M == user) ? ("Your") : ("[M.get_name_for(user)]'s")] surge prevention module has more than two charges remaining."))
			return FALSE
	else
		to_chat(user, SPAN_WARNING("[src]'s nanites refuse to work on [(M == user) ? ("you") : M.get_name_for(user)]."))
		return FALSE
