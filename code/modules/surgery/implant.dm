//Procedures in this file: Putting items in body cavity. Implant removal. Items removal.

//////////////////////////////////////////////////////////////////
//					ITEM PLACEMENT SURGERY						//
//////////////////////////////////////////////////////////////////

/singleton/surgery_step/cavity
	priority = 1
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)

/singleton/surgery_step/cavity/get_surgery_skill_requirements(mob/living/user, mob/living/carbon/human/target, target_zone, preferred_skill_component, obj/item/tool)
	return get_organ_surgery_skill_requirements(user, target.get_organ(target_zone), SKILL_LEVEL_TRAINED, preferred_skill_component)

/singleton/surgery_step/cavity/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	return affected && (IS_ORGAN_FULLY_OPEN || affected.open == ORGAN_OPEN_KEYHOLE) && !(affected.status & ORGAN_BLEEDING)

/singleton/surgery_step/cavity/proc/get_max_wclass(var/obj/item/organ/external/affected)
	switch(affected.name)
		if(BP_HEAD)
			return WEIGHT_CLASS_TINY
		if("upper body")
			return WEIGHT_CLASS_NORMAL
		if("lower body")
			return WEIGHT_CLASS_SMALL
	return 0

/singleton/surgery_step/cavity/proc/get_cavity(var/obj/item/organ/external/affected)
	switch(affected.name)
		if(BP_HEAD)
			return "cranial"
		if("upper body")
			return "thoracic"
		if("lower body")
			return "abdominal"
	return ""

/singleton/surgery_step/cavity/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/chest/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_WARNING("[visual_actor(user)]'s hand slips, scraping around inside [visual_actor(target)]'s [affected.name] with \the [tool]!"), \
		SPAN_WARNING("Your hand slips, scraping around inside [visual_actor(target)]'s [affected.name] with \the [tool]!"))
	target.apply_damage(20, DAMAGE_BRUTE, target_zone, 0, tool, damage_flags = tool.damage_flags())

/singleton/surgery_step/cavity/make_space
	name = "Hollow Out Cavity"
	allowed_tools = list(
	TOOL_DRILL = 100,	\
	/obj/item/pen = 75,	\
	/obj/item/stack/rods = 50
	)
	base_surgery_time = 7 SECONDS
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)

/singleton/surgery_step/cavity/make_space/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	return affected && !affected.cavity

/singleton/surgery_step/cavity/make_space/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message("[visual_actor(user)] starts making some space inside [visual_actor(target)]'s [get_cavity(affected)] cavity with \the [tool].", \
		"You start making some space inside [visual_actor(target)]'s [get_cavity(affected)] cavity with \the [tool]." )
	target.custom_pain("The pain in your chest is living hell!", 1, affecting = affected)
	affected.cavity = CAVITY_OPEN
	..()

/singleton/surgery_step/cavity/make_space/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/chest/affected = target.get_organ(target_zone)
	user.visible_message("<b>[visual_actor(user)]</b> pushes apart some organs inside [visual_actor(target)]'s [get_cavity(affected)] cavity with \the [tool].", \
		SPAN_NOTICE("You make some space inside [visual_actor(target)]'s [get_cavity(affected)] cavity with \the [tool].") )

/singleton/surgery_step/cavity/close_space
	name = "Close Cavity"
	priority = 2
	allowed_tools = list(
	TOOL_CAUTERY = 100,			\
	/obj/item/clothing/mask/smokable/cigarette = 75,	\
	/obj/item/flame/lighter = 50,			\
	/obj/item/weldingtool = 25
	)
	base_surgery_time = 7 SECONDS
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)

/singleton/surgery_step/cavity/close_space/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	return affected && affected.cavity

/singleton/surgery_step/cavity/close_space/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message("<b>[visual_actor(user)]</b> starts mending [visual_actor(target)]'s [get_cavity(affected)] cavity wall with \the [tool].", \
		"You start mending [visual_actor(target)]'s [get_cavity(affected)] cavity wall with \the [tool]." )
	target.custom_pain("The pain in your chest is living hell!", 75, affecting = affected)
	affected.cavity = CAVITY_CLOSED
	..()

/singleton/surgery_step/cavity/close_space/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/chest/affected = target.get_organ(target_zone)
	user.visible_message("<b>[visual_actor(user)]</b> mends [visual_actor(target)]'s [get_cavity(affected)] cavity walls with \the [tool].", \
		SPAN_NOTICE("You mend [visual_actor(target)]'s [get_cavity(affected)] cavity walls with \the [tool].") )

/singleton/surgery_step/cavity/place_item
	name = "Place Item in Cavity"
	priority = 0
	allowed_tools = list(/obj/item = 100)
	base_surgery_time = 8 SECONDS
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)

/singleton/surgery_step/cavity/place_item/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	if(istype(user,/mob/living/silicon/robot))
		return
	if(affected && affected.cavity)
		var/total_volume = tool.w_class
		for(var/obj/item/I in affected.implants)
			if(istype(I,/obj/item/implant))
				continue
			total_volume += I.w_class
		return total_volume <= get_max_wclass(affected)

/singleton/surgery_step/cavity/place_item/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message("<b>[visual_actor(user)]</b> starts putting \the [tool] inside [visual_actor(target)]'s [get_cavity(affected)] cavity.", \
		SPAN_NOTICE("You start putting \the [tool] inside [visual_actor(target)]'s [get_cavity(affected)] cavity." ))
	target.custom_pain("The pain in your chest is living hell!", 75, affecting = affected)
	playsound(target.loc, BP_IS_ROBOTIC(affected) ? 'sound/items/wrench.ogg' : 'sound/effects/squelch1.ogg', 50, 1)
	..()

/singleton/surgery_step/cavity/place_item/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/chest/affected = target.get_organ(target_zone)

	user.visible_message("<b>[visual_actor(user)]</b> puts \the [tool] inside [visual_actor(target)]'s [get_cavity(affected)] cavity.", \
		SPAN_NOTICE("You put \the [tool] inside [visual_actor(target)]'s [get_cavity(affected)] cavity.") )
	if(tool.w_class > get_max_wclass(affected)/2 && prob(50) && !BP_IS_ROBOTIC(affected))
		to_chat(user, SPAN_WARNING("You tear \the [affected.artery_name] trying to fit an object so big!"))
		affected.sever_artery()
		affected.owner.custom_pain("You feel something rip in your [affected.name]!", 1)
	user.drop_item()
	affected.implants += tool
	tool.forceMove(affected)
	affected.cavity = CAVITY_CLOSED

//////////////////////////////////////////////////////////////////
//					IMPLANT/ITEM REMOVAL SURGERY						//
//////////////////////////////////////////////////////////////////

/singleton/surgery_step/cavity/implant_removal
	name = "Remove Foreign Body"
	allowed_tools = list(
	TOOL_HEMOSTAT = 100,	\
	TOOL_WIRECUTTER = 75,	\
	/obj/item/material/kitchen/utensil/fork = 20
	)
	base_surgery_time = 8 SECONDS
	skill_requirements = alist(SURGERY_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)
	possible_with_keyhole = TRUE

/singleton/surgery_step/cavity/implant_removal/get_surgery_skill_requirements(mob/living/user, mob/living/carbon/human/target, target_zone, preferred_skill_component, obj/item/tool)
	// Implant, embedded-object, and shrapnel extraction can all use either
	// organic surgical training or robotics training.
	return get_alternative_surgery_skill_requirements(
		user,
		list(SURGERY_SKILL_COMPONENT, ROBOTICS_SKILL_COMPONENT),
		SKILL_LEVEL_TRAINED,
		preferred_skill_component
	)

/singleton/surgery_step/cavity/implant_removal/can_use(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	if(!..())
		return FALSE

	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	return affected

/singleton/surgery_step/cavity/implant_removal/begin_step(mob/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/affected = target.get_organ(target_zone)
	user.visible_message("[visual_actor(user)] starts poking around inside [visual_actor(target)]'s [affected.name] with \the [tool].", \
		"You start poking around inside [visual_actor(target)]'s [affected.name] with \the [tool]." )
	target.custom_pain("The pain in your [affected.name] is living hell!", 50, affecting = affected)
	..()

/singleton/surgery_step/cavity/implant_removal/end_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	var/obj/item/organ/external/chest/affected = target.get_organ(target_zone)

	if(length(affected.implants))
		var/list/implants = list()
		var/shrapnel_present = FALSE
		for(var/I in affected.implants)
			implants += I
			if(!istype(I, /obj/item/implant))
				shrapnel_present = TRUE

		var/implant_removal_delay = 0.5 SECONDS
		if(affected.open == ORGAN_OPEN_KEYHOLE) //If there is lots of shrapnel, it might be faster to crack the ribcage.
			implant_removal_delay = 8 SECONDS

		for(var/I in implants)
			/// Prioritize shrapnel instead of stuff like loyalty implants.
			if(shrapnel_present && istype(I, /obj/item/implant))
				continue

			if(do_after(user, implant_removal_delay, target, DO_UNIQUE))

				user.visible_message("<b>[visual_actor(user)]</b> takes [I] out of incision on [visual_actor(target)]'s [affected.name] with \the [tool].", \
					SPAN_NOTICE("You take [I] out of incision on [visual_actor(target)]'s [affected.name]s with \the [tool].") )
				target.remove_implant(I, TRUE, affected)

				BITSET(target.hud_updateflag, IMPLOYAL_HUD)

				//Handle possessive brain borers.
				if(istype(I, /mob/living/simple_animal/borer))
					var/mob/living/simple_animal/borer/worm = I
					if(worm.controlling)
						target.release_control()
					worm.detach()
					worm.leave_host()

				playsound(target.loc, BP_IS_ROBOTIC(affected) ? 'sound/items/wrench.ogg' : 'sound/effects/squelch1.ogg', 50, 1)
			else
				break
	else
		user.visible_message("<b>[visual_actor(user)]</b> could not find anything inside [visual_actor(target)]'s [affected.name], and pulls \the [tool] out.", \
			SPAN_NOTICE("You could not find anything inside [visual_actor(target)]'s [affected.name].") )

/singleton/surgery_step/cavity/implant_removal/fail_step(mob/living/user, mob/living/carbon/human/target, target_zone, obj/item/tool)
	..()
	var/obj/item/organ/external/chest/affected = target.get_organ(target_zone)
	user.visible_message(SPAN_WARNING("[visual_actor(user)] loses their grip and stabs [visual_actor(target)] with \the [tool]!"), SPAN_WARNING("You lose your grip on \the [tool] and stab [visual_actor(target)]!"))
	affected.sever_artery()
	target.apply_damage(25, DAMAGE_BRUTE, target_zone)
