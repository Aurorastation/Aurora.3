/mob/living/simple_animal/mechanical/monitor_ward
	name = "monitor ward"
	desc = "A small hovering drone with a sensor array."
	icon_state = "drone0"
	icon_living = "drone0"
	icon_dead = "drone_dead"
	maxhealth = 15
	health = 15
	flying = TRUE
	wander = FALSE
	scan_range = 5
	see_invisible = SEE_INVISIBLE_LEVEL_TWO
	ai_holder_type = /datum/ai_holder/simple_animal/passive/monitor_ward
	var/datum/weakref/owner
	var/list/seen_mobs = list()
	COOLDOWN_DECLARE(attack_alert_cooldown)

/mob/living/simple_animal/mechanical/monitor_ward/Initialize()
	. = ..()
	set_light(3, 1, LIGHT_COLOR_GREEN)

/mob/living/simple_animal/mechanical/monitor_ward/death(gibbed)
	var/mob/living/summoner = owner?.resolve()
	if(summoner)
		to_chat(summoner, SPAN_WARNING("Your [name] in [get_area(src)] was destroyed!"))
	. = ..(gibbed, "is smashed into pieces!")
	qdel(src)

/mob/living/simple_animal/mechanical/monitor_ward/proc/scan_surroundings()
	var/mob/living/summoner = owner?.resolve()
	if(!summoner)
		return
	var/list/detected = list()
	var/list/new_contacts = list()
	for(var/mob/living/contact in AIListTargets(scan_range))
		if(contact == src || contact == summoner || contact.stat == DEAD || contact.invisibility > see_invisible)
			continue
		if(istype(contact, /mob/living/simple_animal/mechanical/monitor_ward))
			var/mob/living/simple_animal/mechanical/monitor_ward/other_ward = contact
			if(other_ward.owner?.resolve() == summoner)
				continue
		detected += contact
		if(!(contact in seen_mobs))
			new_contacts += contact
		if(ishuman(contact) && contact.invisibility >= INVISIBILITY_LEVEL_ONE)
			var/mob/living/carbon/human/human_contact = contact
			var/obj/item/rig/rig = human_contact.back
			if(istype(rig) && rig.wearer == human_contact)
				for(var/obj/item/rig_module/stealth_field/cloak in rig.installed_modules)
					if(!cloak.active)
						continue
					cloak.deactivate()
					if(!cloak.active)
						to_chat(summoner, SPAN_NOTICE("Your [name] in [get_area(src)] disrupted \the [contact]'s cloak."))
	if(length(new_contacts))
		to_chat(summoner, SPAN_NOTICE("Your [name] in [get_area(src)] detected [english_list(new_contacts)]."))
	if((length(detected) > 0) != (length(seen_mobs) > 0))
		set_light(3, 1, length(detected) ? LIGHT_COLOR_RED : LIGHT_COLOR_GREEN)
	seen_mobs = detected

/datum/ai_holder/simple_animal/passive/monitor_ward
	can_flee = FALSE

/datum/ai_holder/simple_animal/passive/monitor_ward/handle_special_strategical()
	var/mob/living/simple_animal/mechanical/monitor_ward/ward = holder
	ward.scan_surroundings()

/datum/ai_holder/simple_animal/passive/monitor_ward/react_to_attack(atom/attacker)
	var/mob/living/simple_animal/mechanical/monitor_ward/ward = holder
	var/mob/living/summoner = ward.owner?.resolve()
	if(summoner && COOLDOWN_FINISHED(ward, attack_alert_cooldown))
		COOLDOWN_START(ward, attack_alert_cooldown, 5 SECONDS)
		to_chat(summoner, SPAN_WARNING("Your [ward.name] in [get_area(ward)] is under attack!"))
