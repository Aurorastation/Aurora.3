/singleton/psionic_power/time_stop
	name = "Time Stop"
	desc = "Freeze living beings around you in a 5x5 area. This ability is very expensive, so be careful. Using your offhand for anything other than maintaining the power doubles its cost."
	icon_state = "tech_control"
	point_cost = 2
	ability_flags = PSI_FLAG_ANTAG
	spell_path = /obj/item/spell/aura/time_stop

/obj/item/spell/aura/time_stop
	name = "nlom eyes"
	desc = "Psionic drugs? No way."
	icon_state = "track"
	cast_methods = CAST_USE
	aspect = ASPECT_PSIONIC
	cooldown = 10
	psi_cost = 4
	glow_color = COLOR_BLUE //Because the light is being blueshifted, obviously thats how it works
	cast_sound = 'sound/magic/TIMEPARADOX2.ogg'

/obj/item/spell/aura/time_stop/Initialize()
	. = ..()

/obj/item/spell/aura/time_stop/on_use_cast(mob/user)
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user
	if(!H.can_use_hands())
		to_chat(H, SPAN_WARNING("You need both arms free to crystallize the Nlom around you!"))
		return
	var/obj/item/organ/external/left_arm = H.get_organ(BP_L_ARM)
	var/obj/item/organ/external/right_arm = H.get_organ(BP_R_ARM)
	var/obj/item/organ/external/left_hand = H.get_organ(BP_L_HAND)
	var/obj/item/organ/external/right_hand = H.get_organ(BP_R_HAND)
	if(!left_arm?.is_usable() || !right_arm?.is_usable() || !left_hand?.is_usable() || !right_hand?.is_usable())
		to_chat(H, SPAN_WARNING("You need two functional arms and hands to crystallize the Nlom around you!"))
		return

	. = ..()
	if(!.)
		return

	if(do_after(user, 1 SECOND))
		user.visible_message(SPAN_DANGER(FONT_HUGE("[user] extends [user.get_pronoun("his")] arms to [user.get_pronoun("his")] sides!")),
							SPAN_DANGER("You extend your arms to your side and crystallize the Nlom around you!"))

		for(var/mob/living/target in view(5, user))
			if(target == user)
				continue
			to_chat(target, SPAN_DANGER("Time around you slows down to a crawl..."))
			balloon_alert(target, SPAN_ALIEN("Time slows..."))
			target.Stun(2 SECONDS)
			target.silent = max(target.silent, 2 SECONDS)

		START_PROCESSING(SSprocessing, src)
		log_and_message_admins("has started casting [src].")
		set_light_range_power_color(8, 50, glow_color)
		set_light_on(TRUE)

/obj/item/spell/aura/time_stop/process(seconds_per_tick)
	var/list/targets = list()
	var/cost_multiplier = 1

	if(src != owner.get_active_hand()) //Using your other hand for anything but maintaining the power doubles the rate it drains your focus
		psi_cost = 8
	else psi_cost = 4

	for(var/mob/living/L in view(5, owner))
		if(L == owner)
			continue
		cost_multiplier += 1 - (L.check_psi_sensitivity() / 4) //Between 1.5x and 0.5x cost, low sensitives cost more
		targets.Add(L)

	if(!pay_energy(max(psi_cost, (psi_cost * cost_multiplier * seconds_per_tick)))) //This has to be paid all at once so backlash hurts as much as it should
		qdel(src)
		return

	for(var/mob/living/target in targets)
		if(!target.stunned) //Don't spam the messages
			to_chat(target, SPAN_DANGER("Time around you slows down to a crawl..."))
			balloon_alert(target, SPAN_ALIEN("Time slows..."))
		target.Stun(2 SECONDS * seconds_per_tick)
		target.silent = max(target.silent, 2 SECONDS * seconds_per_tick)
		target.flash_lighting_fx(range = 0.1, power = 10, color = COLOR_BLUE, duration = 2 SECONDS * seconds_per_tick) //Gives a fade-out effect, showing when the stun is expiring
