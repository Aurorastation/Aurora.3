/datum/ai_holder/simple_animal/commanded

/datum/ai_holder/simple_animal/commanded/handle_special_tactic()
	var/mob/living/simple_animal/hostile/commanded/commanded = holder
	while(length(commanded.command_buffer) >= 2)
		var/mob/speaker = commanded.command_buffer[1]
		var/text = commanded.command_buffer[2]
		var/filtered_name = lowertext(html_decode(commanded.name))
		var/filtered_short = lowertext(html_decode(commanded.short_name))
		var/substring = commanded.get_command(text, list(filtered_name, filtered_short))
		if(substring)
			commanded.listen(speaker, substring)
		commanded.command_buffer.Cut(1, 3)

ABSTRACT_TYPE(/mob/living/simple_animal/hostile/commanded)
	ai_holder_type = /datum/ai_holder/simple_animal/commanded
	name = "commanded"
	var/short_name = null
	stance = COMMANDED_STOP
	melee_damage_lower = 0
	melee_damage_upper = 0
	density = FALSE
	belongs_to_station = TRUE
	hostile_nameable = TRUE

	var/list/command_buffer = list()
	var/list/known_commands = list("stay", "stop", "attack", "follow")

	var/list/sad_emote = list("whimpers")

	var/mob/master = null //undisputed master. Their commands hold ultimate sway and ultimate power.
	var/datum/weakref/following_mob_ref
	var/list/allowed_targets = list() //WHO CAN I KILL D:

	var/retribution = 1 //whether or not they will attack us if we attack them like some kinda dick.

/mob/living/simple_animal/hostile/commanded/Initialize()
	. = ..()
	if(!short_name)
		short_name = name
	if(has_AI() && stance == COMMANDED_STOP)
		ai_holder.set_stance(AI_STANCE_SPECIAL)

/mob/living/simple_animal/hostile/commanded/AISetLegacyStance(new_stance)
	switch(new_stance)
		if(AI_STANCE_FOLLOW)
			stance = COMMANDED_FOLLOW
		if(AI_STANCE_SPECIAL)
			stance = COMMANDED_STOP
		else
			return ..()

/mob/living/simple_animal/hostile/commanded/react_to_message(datum/say_message/msg)
	if(thinking_enabled && !stat && ((msg.speaker in friends) || msg.speaker == master))
		command_buffer.Add(msg.speaker)
		command_buffer.Add(lowertext(html_decode(msg.to_string())))

/mob/living/simple_animal/hostile/commanded/can_name(var/mob/living/M)
	if(master && (M != master))
		to_chat(M, SPAN_WARNING("You can't name \the [src] because you aren't their master!"))
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/commanded/do_nickname(var/mob/living/M)
	var/input = sanitizeSafe(input("What nickname do you want to give \the [src]?","Choose a name") as null|text, MAX_NAME_LEN)
	if(!input)
		return
	short_name = input

/mob/living/simple_animal/hostile/commanded/proc/get_command(cmdtext, list/searchnames)
	searchnames |= list("everyone", "everybody")
	for(var/name in searchnames)
		if(dd_hasprefix(cmdtext, name))
			return copytext(cmdtext, length(name) + 1)

/mob/living/simple_animal/hostile/commanded/change_stance(var/new_stance)
	if(new_stance in list(HOSTILE_STANCE_IDLE, COMMANDED_STOP, COMMANDED_FOLLOW, COMMANDED_MISC))
		unset_last_found_target()
		GLOB.move_manager.stop_looping(src)

	if(following_mob_ref)
		var/mob/mob_to_follow = following_mob_ref.resolve()
		UnregisterSignal(mob_to_follow, COMSIG_MOB_POINT)
		following_mob_ref = null

	if(has_AI())
		switch(new_stance)
			if(COMMANDED_STOP, COMMANDED_MISC)
				ai_holder.set_leader(null)
				ai_holder.set_stance(AI_STANCE_SPECIAL)
				stance = new_stance
			if(COMMANDED_FOLLOW)
				ai_holder.set_stance(AI_STANCE_FOLLOW)
			else
				return ..()
		return TRUE

	. = ..()
	if(!.)
		return

	switch(stance)
		if(COMMANDED_STOP)
			MOB_SHIFT_TO_NORMAL_THINKING(src)
		if(COMMANDED_FOLLOW)
			MOB_SHIFT_TO_FAST_THINKING(src)
		if(COMMANDED_MISC)
			MOB_SHIFT_TO_NORMAL_THINKING(src)

/mob/living/simple_animal/hostile/commanded/on_think_disabled()
	..()
	command_buffer.Cut()

/mob/living/simple_animal/hostile/commanded/AIPickTarget(list/candidates, atom/current_target, atom/preferred_target)
	if(!length(allowed_targets))
		return
	var/attack_everyone = allowed_targets[1] == "everyone"
	var/list/commanded_targets = list()
	for(var/atom/candidate as anything in candidates)
		if(attack_everyone)
			if(candidate != master && !(candidate in friends))
				commanded_targets += candidate
		else if(candidate in allowed_targets)
			commanded_targets += candidate
	return ..(commanded_targets, current_target, preferred_target)


/mob/living/simple_animal/hostile/commanded/proc/commanded_stop() //basically a proc that runs whenever we are asked to stay put. Probably going to remain unused.
	return

/mob/living/simple_animal/hostile/commanded/proc/listen(var/mob/speaker, var/text)
	var/recognized = FALSE
	for(var/command in known_commands)
		if(!findtext(text, command))
			continue
		recognized = TRUE
		if(execute_order(command, speaker, text))
			ai_holder?.acknowledge_order(speaker, TRUE)
			return TRUE
	if(recognized)
		ai_holder?.acknowledge_order(speaker, FALSE)
	return FALSE

/mob/living/simple_animal/hostile/commanded/proc/execute_order(command, mob/speaker, text, mob/target)
	switch(command)
		if("stay")
			return stay_command(speaker, text)
		if("stop")
			return stop_command(speaker, text)
		if("attack")
			return attack_command(speaker, text, target)
		if("follow")
			return follow_command(speaker, text, target)
	return misc_command(speaker, text)

/mob/living/simple_animal/hostile/commanded/proc/execute_pointed_order(command, mob/speaker, mob/target)
	var/accepted = execute_order(command, speaker, null, target)
	ai_holder?.acknowledge_order(speaker, accepted)

//returns a list of everybody we wanna do stuff with.
/mob/living/simple_animal/hostile/commanded/proc/get_targets_by_name(var/text, var/filter_friendlies = 0)
	var/list/possible_targets = hearers(src,10)
	. = list()
	for(var/mob/M in possible_targets)
		if(filter_friendlies && ((M in friends) || M.faction == faction || M == master))
			continue
		var/found = 0
		if(findtext(text, "[M]"))
			found = 1
		else
			var/list/parsed_name = splittext(replace_characters(lowertext(html_decode("[M]")),list("-"=" ", "."=" ", "," = " ", "'" = " ")), " ") //this big MESS is basically 'turn this into words, no punctuation, lowercase so we can check first name/last name/etc'
			for(var/a in parsed_name)
				if(a == "the" || length(a) < 2) //get rid of shit words.
					continue
				if(findtext(text,"[a]"))
					found = 1
					break
		if(found)
			. += M


/mob/living/simple_animal/hostile/commanded/proc/attack_command(var/mob/speaker, var/text, var/mob/mob_target)
	unset_last_found_target() //want me to attack something? Well I better forget my old target.
	change_stance(HOSTILE_STANCE_IDLE) // Search for an allowed target before trying to attack it.
	if(trimtext(text) == "attack" || findtext(text,"everyone") || findtext(text,"anybody") || findtext(text, "somebody") || findtext(text, "someone")) //if its just 'attack' then just attack anybody, same for if they say 'everyone', somebody, anybody. Assuming non-pickiness.
		allowed_targets = list("everyone")//everyone? EVERYONE
		return 1

	if(mob_target)
		allowed_targets += mob_target
		friends -= mob_target
	else
		allowed_targets += get_targets_by_name(text)
	if(emote_hear && emote_hear.len)
		audible_emote("[pick(emote_hear)].",0)
	return allowed_targets.len != 0

/mob/living/simple_animal/hostile/commanded/proc/stay_command(var/mob/speaker,var/text)
	unset_last_found_target()
	change_stance(COMMANDED_STOP)
	ai_holder?.set_leader(null)
	stop_automated_movement = 1
	if(emote_hear && emote_hear.len)
		audible_emote("[pick(emote_hear)].",0)
	return 1

/mob/living/simple_animal/hostile/commanded/proc/stop_command(var/mob/speaker,var/text)
	allowed_targets = list()
	ai_holder?.set_leader(null)
	change_stance(HOSTILE_STANCE_IDLE)
	stop_automated_movement = 0
	if(emote_hear && emote_hear.len)
		audible_emote("[pick(emote_hear)].",0)
	return 1

/mob/living/simple_animal/hostile/commanded/proc/follow_command(var/mob/speaker, var/text, var/mob/mob_target)
	if(emote_hear && emote_hear.len)
		audible_emote("[pick(emote_hear)].",0)

	if(!mob_target)
		if(findtext(text, "me"))
			mob_target = speaker
		else
			var/list/targets = get_targets_by_name(text)
			if(targets.len > 1 || !targets.len) //CONFUSED. WHO DO I FOLLOW?
				return FALSE
			mob_target = targets[1]

	allowed_targets = list()
	change_stance(COMMANDED_FOLLOW) //GOT SOMEBODY. BETTER FOLLOW EM.
	stop_automated_movement = TRUE
	following_mob_ref = WEAKREF(mob_target)
	friends |= mob_target
	RegisterSignal(mob_target, COMSIG_MOB_POINT, PROC_REF(point_command))
	ai_holder?.set_leader(mob_target)

	return 1

/mob/living/simple_animal/hostile/commanded/proc/misc_command(var/mob/speaker,var/text)
	return 0

/mob/living/simple_animal/hostile/commanded/handle_pointed_at(var/mob/pointer)
	if(pointer != master && !(pointer in friends))
		return
	var/mob_to_follow = following_mob_ref?.resolve()
	if(stance != COMMANDED_FOLLOW || mob_to_follow != pointer)
		execute_pointed_order("follow", pointer, pointer)
	else
		execute_pointed_order("stop", pointer)

/mob/living/simple_animal/hostile/commanded/proc/point_command(var/mob/pointer, var/atom/pointed_at)
	SIGNAL_HANDLER

	if(pointed_at == src || pointer == pointed_at || !isliving(pointed_at))
		return

	switch(pointer.a_intent)
		if(I_GRAB)
			INVOKE_ASYNC(src, PROC_REF(execute_pointed_order), "follow", pointer, pointed_at)
		if(I_HURT)
			if(pointed_at != master || (!(pointed_at in friends) || pointer == master))
				INVOKE_ASYNC(src, PROC_REF(execute_pointed_order), "attack", pointer, pointed_at)

/mob/living/simple_animal/hostile/commanded/hit_with_weapon(obj/item/O, mob/living/user, var/effective_force, var/hit_zone)
	//if they attack us, we want to kill them. None of that "you weren't given a command so free kill" bullshit.
	. = ..()

	// We forgive our master
	if(user == master)
		change_stance(HOSTILE_STANCE_IDLE)
		unset_last_found_target()
		audible_emote("[pick(sad_emote)].",0)
		return
	if(. && retribution)
		change_stance(HOSTILE_STANCE_ATTACK)
		set_last_found_target(user)
		allowed_targets += user //fuck this guy in particular.
		if(user in friends) //We were buds :'(
			friends -= user


/mob/living/simple_animal/hostile/commanded/attack_hand(mob/living/carbon/human/M as mob)
	..()

	// We forgive our master
	if(M == master)
		change_stance(HOSTILE_STANCE_IDLE)
		unset_last_found_target()
		if(M.a_intent == I_HURT)
			audible_emote("[pick(sad_emote)].",0)
		return
	if(M.a_intent == I_HELP && prob(40)) //chance that they won't immediately kill anyone who pets them. But only a chance.
		change_stance(HOSTILE_STANCE_IDLE)
		unset_last_found_target()
		audible_emote("growls at [M].")
		to_chat(M, SPAN_WARNING("Maybe you should keep your hands to yourself..."))
		return

	if(M.a_intent == I_HURT && retribution) //assume he wants to hurt us.

		set_last_found_target(M)
		allowed_targets += M
		change_stance(HOSTILE_STANCE_ATTACK)
		if(M in friends)
			friends -= M

/mob/living/simple_animal/hostile/commanded/attack_generic(mob/user, damage, attack_message, environment_smash, armor_penetration, attack_flags, damage_type)
	. = ..()

	// We forgive our master
	if(user == master)
		unset_last_found_target()
		change_stance(HOSTILE_STANCE_IDLE)
		audible_emote("[pick(sad_emote)].",0)

/mob/living/simple_animal/hostile/commanded/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	// We forgive our master
	if (ismob(hitting_projectile.firer) && hitting_projectile.firer == master)
		unset_last_found_target()
		change_stance(HOSTILE_STANCE_IDLE)
		audible_emote("[pick(sad_emote)].",0)

/mob/living/simple_animal/hostile/commanded/hitby(atom/movable/hitting_atom, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	..()

	if(isobj(hitting_atom))
		if(ismob(throwingdatum?.thrower?.resolve()))
			if(throwingdatum.thrower.resolve() == master)
				unset_last_found_target()
				change_stance(HOSTILE_STANCE_IDLE)
				audible_emote("[pick(sad_emote)].",0)
