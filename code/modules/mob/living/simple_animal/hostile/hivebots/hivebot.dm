/datum/ai_holder/simple_animal/hivebot/guardian
	var/awakened = FALSE

/datum/ai_holder/simple_animal/hivebot/guardian/on_target_acquired(atom/new_target, atom/old_target)
	if(!awakened)
		awakened = TRUE
		var/mob/living/simple_animal/hostile/hivebot/guardian/guardian = holder
		guardian.wander = TRUE

/datum/ai_holder/simple_animal/hivebot/bomber
	intelligence_level = AI_INTELLIGENCE_NORMAL

/datum/ai_holder/simple_animal/hivebot/bomber/post_melee_attack(atom/the_target)
	. = ..()
	var/mob/living/simple_animal/hostile/hivebot/bomber/bomber = holder
	bomber.AIPrimeExplosion()
	remove_target(FALSE)
	set_stance(AI_STANCE_SPECIAL)

/mob/living/simple_animal/hostile/hivebot
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot
	name = "Hivebot"
	desc = "A primitive in design, hovering robot, with some menacing looking blades jutting out from it. It bears no manufacturer markings of any kind."
	icon = 'icons/mob/npc/hivebot.dmi'
	icon_state = "hivebot"
	blood_type = COLOR_OIL
	blood_overlay_icon = 'icons/mob/npc/blood_overlay_hivebot.dmi'
	health = 15
	maxhealth = 15
	melee_damage_lower = 10
	melee_damage_upper = 10
	armor_penetration = 40
	attack_flags = DAMAGE_FLAG_SHARP|DAMAGE_FLAG_EDGE
	break_stuff_probability = 25
	attacktext = "slashes"
	attack_sound = SFX_HIVEBOT_MELEE
	projectilesound = 'sound/weapons/gunshot/gunshot_suppressed.ogg'
	projectiletype = /obj/projectile/bullet/pistol/hivebotspike
	organ_names = list("head", "core", "side thruster", "bottom thruster")
	faction = "hivebot"
	min_oxy = 0
	max_oxy = 0
	min_tox = 0
	max_tox = 0
	min_co2 = 0
	max_co2 = 0
	min_n2 = 0
	max_n2 = 0
	minbodytemp = 0
	speed = 4
	tameable = FALSE
	flying = TRUE
	pass_flags = PASSTABLE|PASSRAILING
	emote_hear = list("emits a harsh noise")
	emote_sounds = list(
		'sound/effects/creatures/hivebot/hivebot-bark-001.ogg',
		'sound/effects/creatures/hivebot/hivebot-bark-003.ogg',
		'sound/effects/creatures/hivebot/hivebot-bark-005.ogg',
	)
	speak_chance = 5
	attack_emote = "focuses on"
	psi_pingable = FALSE
	sample_data = null

	attack_vis_effect = ATTACK_EFFECT_SLASH

	/// Weakref to the beacon that potentially spawned us.
	var/datum/weakref/parent_beacon
	var/command_radius = 0
	var/command_speed_multiplier = 1
	var/datum/weakref/linked_commander
	COOLDOWN_DECLARE(logistics_overcharge)

/mob/living/simple_animal/hostile/hivebot/proc/can_broadcast_command_signal()
	return !QDELETED(src) && command_radius > 0 && stat == CONSCIOUS && !AIIsDisabled() && ai_holder?.stance != AI_STANCE_SPECIAL

/mob/living/simple_animal/hostile/hivebot/proc/get_linked_commander()
	var/mob/living/simple_animal/hostile/hivebot/commander = linked_commander?.resolve()
	if(commander?.can_broadcast_command_signal() && commander.z == z && get_dist(src, commander) <= commander.command_radius && AIIsAlly(commander))
		return commander
	return null

/mob/living/simple_animal/hostile/hivebot/AIMovementDelay()
	. = ..()
	var/support_multiplier = get_support_speed_multiplier()
	if(support_multiplier > 1)
		return max(world.tick_lag, . / support_multiplier)

/mob/living/simple_animal/hostile/hivebot/get_hostile_attack_delay()
	return ..() / get_support_speed_multiplier()

/mob/living/simple_animal/hostile/hivebot/proc/get_support_speed_multiplier()
	var/mob/living/simple_animal/hostile/hivebot/commander = get_linked_commander()
	var/overcharge_multiplier = COOLDOWN_FINISHED(src, logistics_overcharge) ? 1 : 1.4
	return commander ? max(commander.command_speed_multiplier, overcharge_multiplier) : overcharge_multiplier

/// Keep explosive bombers away from support formations.
/mob/living/simple_animal/hostile/hivebot/proc/can_support_hivebot(mob/living/simple_animal/hostile/hivebot/ally)
	return ally != src && ally.stat == CONSCIOUS && !istype(ally, /mob/living/simple_animal/hostile/hivebot/bomber) && AIIsAlly(ally)

/mob/living/simple_animal/hostile/hivebot/proc/rally_nearby_hivebots()
	if(!can_broadcast_command_signal())
		return
	for(var/mob/living/simple_animal/hostile/hivebot/ally in range(command_radius, src))
		if(ally.command_radius || !can_support_hivebot(ally))
			continue
		var/mob/living/simple_animal/hostile/hivebot/current_commander = ally.get_linked_commander()
		if(current_commander && current_commander != src && current_commander.command_speed_multiplier >= command_speed_multiplier)
			continue
		var/mob/living/simple_animal/hostile/hivebot/previous_commander = ally.linked_commander?.resolve()
		ally.linked_commander = WEAKREF(src)
		var/datum/ai_holder/ally_ai = ally.ai_holder
		if(!istype(ally, /mob/living/simple_animal/hostile/hivebot/support) && !ally.client && ally_ai?.can_act() && ally_ai.stance != AI_STANCE_SPECIAL && !ally_ai.target && !ally_ai.commanding_spell && (!ally_ai.leader || ally_ai.leader == previous_commander))
			ally_ai.set_follow(src, 4 SECONDS)

/mob/living/simple_animal/hostile/hivebot/Initialize(mapload, mob/living/simple_animal/hostile/hivebotbeacon/beacon)
	. = ..()
	add_language(LANGUAGE_HIVEBOT)
	default_language = GLOB.all_languages[LANGUAGE_HIVEBOT]
	parent_beacon = WEAKREF(beacon)
	if(!mapload)
		spark(get_turf(src), 2, GLOB.alldirs)

/mob/living/simple_animal/hostile/hivebot/AIContextSpeak(message)
	var/datum/language/network = GLOB.all_languages[LANGUAGE_HIVEBOT]
	if(message && network)
		say(message, network)

/mob/living/simple_animal/hostile/hivebot/Destroy()
	astype(parent_beacon?.resolve(), /mob/living/simple_animal/hostile/hivebotbeacon)?.linked_bots.Remove(src)
	parent_beacon = null
	return ..()

/mob/living/simple_animal/hostile/hivebot/get_bullet_impact_effect_type(var/def_zone)
	return BULLET_IMPACT_METAL

/mob/living/simple_animal/hostile/hivebot/update_icon()
	..()
	if(resting || stat == DEAD)
		blood_overlay_icon = 'icons/mob/npc/blood_overlay.dmi'
	else
		blood_overlay_icon = initial(blood_overlay_icon)
	handle_blood(TRUE)

/mob/living/simple_animal/hostile/hivebot/get_blood_overlay_name()
	if(stance == HOSTILE_STANCE_IDLE)
		return "blood_overlay"
	else
		return "blood_overlay_armed"

/mob/living/simple_animal/hostile/hivebot/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	if(istype(hitting_projectile, /obj/projectile/bullet/pistol/hivebotspike) || istype(hitting_projectile, /obj/projectile/beam/hivebot))
		return BULLET_ACT_BLOCK
	else
		return ..()

/mob/living/simple_animal/hostile/hivebot/death()
	..(null,"blows apart!")

	var/turf/current_turf = get_turf(src)
	if(!current_turf)
		QDEL_IN(src, 0)
		return

	var/robot_gib_type = /obj/effect/decal/cleanable/blood/gibs/robot
	var/atom/turf_gibs = locate(robot_gib_type) in current_turf
	if(!turf_gibs) // we only want to spawn gibs here if there aren't any already
		var/list/gib_types = typesof(robot_gib_type)
		var/selected_gib_type = pick(gib_types)
		new selected_gib_type(current_turf)

	spark(current_turf, 1, GLOB.alldirs)

	QDEL_IN(src, 0)

/mob/living/simple_animal/hostile/hivebot/AISetLegacyStance(new_stance)
	. = ..()
	if(new_stance == AI_STANCE_IDLE)
		icon_state = "[initial(icon_state)]"
	else
		icon_state = "[initial(icon_state)]_armed"

/mob/living/simple_animal/hostile/hivebot/Allow_Spacemove(var/check_drift = 0)
	return TRUE

/mob/living/simple_animal/hostile/hivebot/AirflowCanMove(n)
	return FALSE

/mob/living/simple_animal/hostile/hivebot/emp_act(severity)
	. = ..()

	ai_holder.clear_target()
	ai_holder.set_stance(AI_STANCE_SPECIAL)
	addtimer(CALLBACK(src, PROC_REF(wakeup)), 50)
	visible_message(SPAN_DANGER("[src] suffers a teleportation malfunction!"))
	playsound(src.loc, 'sound/effects/teleport.ogg', 25, 1)
	var/turf/random_turf = get_turf(pick(orange(src,7)))
	do_teleport(src, random_turf)

/mob/living/simple_animal/hostile/hivebot/proc/wakeup()
	ai_holder?.set_stance(AI_STANCE_IDLE)


/*############
	SUBTYPES
############*/

/**
 * # Hivebot Guardian
 */
/mob/living/simple_animal/hostile/hivebot/guardian
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot/guardian
	health = 80
	maxhealth = 45
	melee_damage_lower = 20
	melee_damage_upper = 20
	wander = 0
	icon_state = "hivebotguardian"
	desc = "A primitive in design, hovering robot, with some menacing looking blades jutting out from it. It bears no manufacturer markings of any kind. This one seems to be of a larger design."
	mob_bump_flag = HEAVY
	mob_swap_flags = ~HEAVY
	mob_push_flags = 0

/mob/living/simple_animal/hostile/hivebot/guardian/Initialize(mapload, mob/living/simple_animal/hostile/hivebotbeacon/beacon)
	. = ..()
	beacon?.guard_amt++

/mob/living/simple_animal/hostile/hivebot/guardian/Destroy()
	astype(parent_beacon?.resolve(), /mob/living/simple_animal/hostile/hivebotbeacon)?.guard_amt--
	return ..()

/**
 * # Hivebot Bomber
 */
/mob/living/simple_animal/hostile/hivebot/bomber
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot/bomber
	desc = "A primitive in design, hovering robot, with some menacing looking blades jutting out from it. It bears no manufacturer markings of any kind. This one appears round in design and moves slower than its brethren."
	health = 100
	maxhealth = 100
	icon_state = "hivebotbomber"
	organ_names = list("head", "core", "bottom thruster")
	attacktext = "bumps"
	speed = 8
	var/has_exploded = FALSE

/mob/living/simple_animal/hostile/hivebot/bomber/proc/AIPrimeExplosion()
	stop_automated_movement = 1
	wander = 0
	if(!has_exploded)
		playsound(src.loc, 'sound/items/countdown.ogg', 125, 1)
		has_exploded = TRUE
		addtimer(CALLBACK(src, PROC_REF(burst)), 20)

/mob/living/simple_animal/hostile/hivebot/bomber/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	if(istype(hitting_projectile, /obj/projectile/bullet/pistol/hivebotspike) || istype(hitting_projectile, /obj/projectile/beam/hivebot))
		return BULLET_ACT_BLOCK
	else if(!has_exploded)
		. = ..()
		if(. != BULLET_ACT_HIT)
			return .

		has_exploded = TRUE
		burst()

/mob/living/simple_animal/hostile/hivebot/bomber/proc/burst()
	fragem(src,10,30,2,3,5,1,FALSE)
	src.gib()

/**
 * # Hivebot Ranged
 */
/mob/living/simple_animal/hostile/hivebot/range
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot/ranged
	name = "Hivebot"
	desc = "A primitive in design, hovering robot, with a simple looking launcher sticking out of it. It bears no manufacturer markings of any kind."
	icon_state = "hivebotranged"
	ranged = 1

/mob/living/simple_animal/hostile/hivebot/range/rapid
	projectiletype = /obj/projectile/bullet/pistol/hivebotspike/needle
	rapid = 1

/mob/living/simple_animal/hostile/hivebot/support
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot/support
	wander = FALSE
	melee_damage_lower = 2
	melee_damage_upper = 2
	armor_penetration = 0
	attacktext = "prods"

/mob/living/simple_animal/hostile/hivebot/support/proc/process_support()
	return

/mob/living/simple_animal/hostile/hivebot/support/AICanAttack(atom/target)
	return FALSE

/datum/ai_holder/simple_animal/hivebot/support/handle_special_strategical()
	if(is_disabled() || stance == AI_STANCE_SPECIAL)
		return
	var/mob/living/simple_animal/hostile/hivebot/support/support = holder
	support.process_support()
	if(commanding_spell || (stance != AI_STANCE_IDLE && stance != AI_STANCE_FOLLOW))
		return

	var/mob/living/simple_animal/hostile/hivebot/frontline
	var/closest_distance = INFINITY
	for(var/mob/living/simple_animal/hostile/hivebot/ally in view(vision_range, support))
		if(!support.can_support_hivebot(ally) || istype(ally, /mob/living/simple_animal/hostile/hivebot/support) || !ally.ai_holder?.target)
			continue
		var/distance = get_dist(support, ally)
		if(distance < closest_distance)
			frontline = ally
			closest_distance = distance

	if(!frontline)
		if(leader)
			lose_follow()
		return

	if(leader != frontline)
		forget_path()
		set_follow(frontline)

/mob/living/simple_animal/hostile/hivebot/support/commander
	name = "Hivebot commander"
	desc = "A command hivebot that coordinates and accelerates nearby units."
	icon_state = "hivebotcommander"
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot/support/commander
	health = 150
	maxhealth = 150
	command_radius = 4
	command_speed_multiplier = 1.3

/mob/living/simple_animal/hostile/hivebot/support/commander/process_support()
	rally_nearby_hivebots()

/mob/living/simple_animal/hostile/hivebot/support/logistics
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot/support/logistics
	name = "Hivebot logistics unit"
	desc = "A support hivebot that can briefly overcharge an allied unit."
	icon_state = "hivebotlogistic"
	health = 90
	maxhealth = 90
	COOLDOWN_DECLARE(resupply_cooldown)

/mob/living/simple_animal/hostile/hivebot/support/logistics/process_support()
	if(!COOLDOWN_FINISHED(src, resupply_cooldown))
		return
	for(var/mob/living/simple_animal/hostile/hivebot/ally in view(5, src))
		if(!can_support_hivebot(ally) || !COOLDOWN_FINISHED(ally, logistics_overcharge))
			continue
		COOLDOWN_START(ally, logistics_overcharge, 6 SECONDS)
		COOLDOWN_START(src, resupply_cooldown, 4 SECONDS)
		to_chat(ally, SPAN_NOTICE("\The [src] overcharges your systems."))
		break

/mob/living/simple_animal/hostile/hivebot/playable
	name = "Hivebot destroyer"
	desc = "A primitive-yet-sturdy hovering robot, with some menacing looking blades jutting out from it. This one seems unusually aware of its surroundings."
	icon_state = "hivebotdestroyer"
	health = 350
	maxhealth = 350
	emote_sounds = list(
		'sound/effects/creatures/hivebot/hivebot-bark-001.ogg',
		'sound/effects/creatures/hivebot/hivebot-bark-003.ogg',
		'sound/effects/creatures/hivebot/hivebot-bark-005.ogg',
	)
	melee_damage_lower = 20
	melee_damage_upper = 30
	armor_penetration = 20
	attacktext = "eviscerates"
	projectiletype = null
	var/playable = TRUE
	speed = -2

/mob/living/simple_animal/hostile/hivebot/playable/Initialize(mapload)
	. = ..()
	var/number = rand(1000,9999)
	name = initial(name) + " ([number])"
	real_name = name
	if(playable && !ckey && !client)
		SSghostroles.add_spawn_atom("hivebotdestroyer", src)

/mob/living/simple_animal/hostile/hivebot/playable/Destroy()
	SSghostroles.remove_spawn_atom("hivebotdestroyer", src)
	return ..()

/mob/living/simple_animal/hostile/hivebot/playable/ranged
	name = "Hivebot marksman"
	desc = "A primitive-yet-sturdy hovering robot, with some menacing looking blades jutting out from it. This one seems to be carefully surveying all activity."
	icon_state = "hivebotmarksman"
	health = 250
	maxhealth = 250
	melee_damage_lower = 10
	melee_damage_upper = 20
	armor_penetration = 20
	attacktext = "stabs"
	ranged = 1
	projectiletype = /obj/projectile/bullet/pistol/medium
	speed = -3

/mob/living/simple_animal/hostile/hivebot/playable/ranged/Initialize(mapload)
	. = ..()
	var/number = rand(1000,9999)
	name = initial(name) + " ([number])"
	real_name = name
	if(playable && !ckey && !client)
		SSghostroles.add_spawn_atom("hivebotmarksman", src)

/mob/living/simple_animal/hostile/hivebot/playable/ranged/Destroy()
	SSghostroles.remove_spawn_atom("hivebotmarksman", src)
	return ..()

/mob/living/simple_animal/hostile/hivebot/playable/overseer
	name = "Hivebot overseer"
	desc = "A primitive-yet-sturdy hovering robot, with some menacing looking blades jutting out from it. This one seems to be buzzing with unseen activity from within."
	icon_state = "hivebotoverseer"
	health = 300
	maxhealth = 300
	command_radius = 6
	command_speed_multiplier = 1.5
	melee_damage_lower = 10
	melee_damage_upper = 10
	armor_penetration = 10
	attacktext = "slashes"
	ranged = -1
	projectiletype = /obj/projectile/bullet/pistol/

/mob/living/simple_animal/hostile/hivebot/playable/overseer/Initialize(mapload)
	. = ..()
	var/number = rand(1000,9999)
	name = initial(name) + " ([number])"
	real_name = name
	if(playable && !ckey && !client)
		SSghostroles.add_spawn_atom("hivebotoverseer", src)

/mob/living/simple_animal/hostile/hivebot/playable/overseer/Destroy()
	SSghostroles.remove_spawn_atom("hivebotoverseer", src)
	return ..()

/mob/living/simple_animal/hostile/hivebot/playable/overseer/Life(seconds_per_tick, times_fired)
	. = ..()
	if(.)
		rally_nearby_hivebots()

/mob/living/simple_animal/hostile/hivebot/playable/overseer/verb/build_bot()
	set name = "Assemble hivebot"
	set desc = "Assemble a hivebot."
	set category = "Hivebot"

	src.visible_message("\The [src] begins to construct a hivebot.", "You begin to construct a hivebot.", "You hear the sounds of fabrication...")
	if(!do_after(src, 12 SECONDS))
		return
	src.visible_message("\The [src] constructs a hivebot!", "You construct a hivebot!")
	new /mob/living/simple_animal/hostile/hivebot(get_turf(src))
