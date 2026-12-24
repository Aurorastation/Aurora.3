#define PYLON_IDLE 0				//0 = Idle, the pylon is an inert crystal
#define PYLON_AWAITING_SACRIFICE 1	//1 = Awaiting sacrifice. The pylon is actively tracking a creature to be sacrificed to it
#define PYLON_TURRET 2				//2 = Turret. The pylon has been empowered by a sacrifice and is now a turret permanantly

/obj/structure/cult/pylon
	name = "pylon"
	desc = "A floating crystal that hums with an unearthly energy."
	icon_state = "pylonbase"
	light_system = MOVABLE_LIGHT
	light_range = 5
	light_color = "#3e0000"
	maxhealth = 30
	anchored = FALSE

	var/pylonmode = PYLON_IDLE

	///Number of empowered, higher-damage shots remaining
	var/empowered = 0

	var/mob/living/sacrifice //Holds a reference to a mob that is a pending sacrifice
	var/datum/move_loop/sacrifice_movement
	var/mob/living/sacrificer //A reference to the last mob that attempted to sacrifice something. So we can message them
	//Sacrifier is also used in target handling. the pylon will not bite the hand that feeds it. Noncultist colleagues are fair game though

	///Absolute world time when we're allowed to fire again
	var/next_shot = 0

	///Minimum delay between shots, in deciseconds
	var/shot_delay = 5

	var/mob/living/target

	var/isbroken = FALSE

	/**
	 * Number of times handle_firing has been called without finding anything to shoot at
	 *
	 * This is used for switching to lower-intensity processing
	 */
	var/notarget

	///An instance of the cult language datum. Used to scramble speech when speaking to noncultists
	var/datum/language/cultcommon/lang

	var/turf/last_target_loc

	var/process_interval = 1
	var/ticks

/obj/structure/cult/pylon/get_damage_condition_hints(mob/user, distance, is_adjacent)
	switch(health)
		if(26 to 30)
			. = SPAN_WARNING("It has very faint hairline fractures.")
		if(16 to 25)
			. = SPAN_WARNING("It has several cracks across its surface.")
		if(8 to 15)
			. = SPAN_WARNING("It is chipped and deeply cracked, it may shatter with much more pressure.")
		if(1 to 7)
			. = SPAN_DANGER("It is almost cleaved in two, the pylon looks like it will fall to shards under its own weight.")

/obj/structure/cult/pylon/antagonist_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "A pylon can be upgraded into a magical defensive turret that shoots anyone opposing the cult."
	. += "Upgrading a pylon requires a sacrifice. Bring it a small organic creature, like a monkey or rat. Use the creature on the pylon, or drag and drop to present it."
	. += "Once the sacrifice is accepted, kill it to complete the process. This will gib its body and make a very visible mess."
	. += "Alternatively, you can attack it with disarm intent to sacrifice some of your blood for the upgrade."
	. += "Once a sacrifice has been made, the pylon is fixed to the floor and cant be moved, and will fire weak lasers at any non-cultists."
	. += "It can be temporarily upgraded by shooting it with a laser weapon, which will give it a limited number of extra-power shots."
	. += "If broken, an Artificer can repair it."

//Just a subtype that starts off in turret mode. For adminbus and debugging. Maybe a future wizard spell
//Spawn them next to ERPers
/obj/structure/cult/pylon/turret
	pylonmode = PYLON_TURRET

/obj/structure/cult/pylon/turret/Initialize()
	. = ..()
	start_process()

/obj/structure/cult/pylon/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	QDEL_NULL(sacrifice_movement)
	last_target_loc = null
	target = null
	sacrifice = null
	sacrificer = null

	return ..()

//Another subtype which starts with infinite empower shots. For empowered adminbus
/obj/structure/cult/pylon/turret/empowered
	empowered = 99999999

/obj/structure/cult/pylon/Initialize()
	. = ..()
	lang = new /datum/language/cultcommon()
	update_icon()

/obj/structure/cult/pylon/Move()
	. = ..()
	last_target_loc = null

/obj/structure/cult/pylon/proc/start_process()
	process_interval = 1
	START_PROCESSING(SSprocessing, src)


//If the pylon goes a long time without shooting anything, it will consider slowing down processing
/obj/structure/cult/pylon/proc/reconsider_interval()
	var/mindist = INFINITY
	for(var/mob/living/L in GLOB.player_list)
		if(L.z != z)
			continue
		if(L.stat == DEAD)
			continue
		if(iscultist(L))
			continue
		if(L == sacrificer)
			continue
		var/d = get_dist(src, L)
		if(d < mindist)
			mindist = d

	mindist = min(150, mindist)
	process_interval = Ceiling(mindist*0.1)
	process_interval = max(1, process_interval)

//Run each process loop, this function checks if we can stop processing yet.
//Returns 0 if its time to stop. Returns 1 if we should keep going.
/obj/structure/cult/pylon/proc/check_process()
	if(isbroken)
		return FALSE

	if(pylonmode == PYLON_TURRET)
		return TRUE

	if(pylonmode == PYLON_AWAITING_SACRIFICE)
		if(sacrifice)
			return TRUE

	if(empowered)
		return TRUE

	return FALSE

/obj/structure/cult/pylon/process()
	ticks++
	if(!check_process())
		STOP_PROCESSING(SSprocessing, src)
		return

	switch(pylonmode)
		if(1)
			handle_sacrifice()
		if(2)
			if((ticks % process_interval) == 0)
				handle_firing()
				if(prob(50) && empowered > 0)
					add_health(1)
					empowered = max(0, empowered - 0.2)
					if(prob(10))
						visible_message(SPAN_WARNING("Cracks in the [src] gradually seal as new crystalline matter grows to fill them."), visible_message_flags = LOCAL_MESSAGE)

	if(empowered && prob(4))
		empowered = max(0, empowered - 1) //Overcharging gradually wears off over time
		if(empowered <= 0)
			update_icon()

//If user is a cultist, speaks message to them with a prefix
//If user is not cultist, then speaks cult-y gibberish
/obj/structure/cult/pylon/proc/speak_to(var/mob/user, var/message)
	if(iscultist(user) || (GLOB.all_languages[LANGUAGE_CULT] in user.languages))
		to_chat(user, "A voice speaks into your mind, <span class='cult'><i>[message]</i></span>")
	else
		to_chat(user, "A voice speaks into your mind, <span class='cult'><i>[lang.scramble(message)]</i></span>")

//Todo: Replace the messages here with better ones. Should display a proper message to cultists
//And nonsensical arcane gibberish to non cultists
/obj/structure/cult/pylon/proc/present_sacrifice(var/mob/living/user, var/mob/living/victim)
	if(!user || !victim)
		return FALSE

	if(isbroken)
		to_chat(user, SPAN_WARNING("The pylon lies silent."))
		return FALSE

	if(pylonmode != PYLON_IDLE)
		to_chat(user, SPAN_WARNING("This pylon is already tracking a sacrifice."))
		return FALSE

	if(!victim.mob_size || victim.mob_size > 6)
		//toolarge sacrifice, display a message and return
		speak_to(user, "This creature is too large, we only require a lesser sacrifice. A small morsel of life...")
		return

	if(victim.stat == DEAD)
		speak_to(user, "You are too late, the spark of life is already gone from this one. It is naught but an empty husk...")
		return

	var/types = victim.find_type()
	if(!(types & TYPE_ORGANIC) || (types & TYPE_WEIRD))
		//Invalid sacrifice. Display a message and return
		speak_to(user, "This soulless automaton cannot satisfy our hunger. We yearn for life essence, it must have a soul.")
		return

	sacrifice = victim
	sacrificer = user
	//Sacrifice accepted, display message here
	speak_to(user, "Your sacrifice has been deemed worthy, and accepted. End its life now, and liberate its soul, to seal our contract...")
	to_chat(sacrifice, SPAN_DANGER("You feel an invisible force grip your soul, as you're drawn inexorably towards the pylon. Every part of you screams to flee from here!"))

	if(istype(sacrifice.loc, /obj/item/holder))
		var/obj/item/holder/H = sacrifice.loc
		H.release_to_floor()
	else
		sacrifice.forceMove(get_turf(sacrifice))
	pylonmode = PYLON_AWAITING_SACRIFICE
	update_icon()
	start_process()

//Runs every proc while there's a pending sacrifice. This checks whether the sacrifice was killed or escaped
/obj/structure/cult/pylon/proc/handle_sacrifice()
	. = 0 //Return value has 3 states.
	//0 = waiting, the sacrifice is still alive
	//1 = Finished, the sacrifice was killed, finalize the process and become a turret
	//-1 = Escape: The sacrifice left the vicinity of the pylon, return to inert mode.

	if(!sacrifice)
		//If the sacrifice was deleted somehow, we cant know exactly what happened. We'll assume it escaped
		. = -1

	else if(get_dist(src, get_turf(sacrifice)) > 5)
		//If the sacrifice gets more than 5 tiles away, it has escaped
		. = -1

	else if (sacrifice.stat == DEAD)
		. = 1

	switch(.)
		if(1)
			finalize_sacrifice()
		if(-1)
			speak_to(sacrificer, "Fool! Your offering has escaped. Bring it back, or find us another...")
			QDEL_NULL(sacrifice_movement)
			sacrifice = null
			pylonmode = PYLON_IDLE
			update_icon()
		else
			if(istype(sacrifice.loc, /turf) && !sacrifice.is_ventcrawling && !sacrifice.buckled_to)
				//Suck the creature towards the pylon if possible
				if(QDELETED(sacrifice_movement))
					sacrifice_movement = GLOB.move_manager.move_towards_legacy(sacrifice, src, 10 * world.tick_lag)
			else
				QDEL_NULL(sacrifice_movement)

/obj/structure/cult/pylon/proc/finalize_sacrifice()
	QDEL_NULL(sacrifice_movement)
	sacrifice.visible_message(SPAN_DANGER("\The [sacrifice]'s physical form unwinds as its soul is extracted from the remains, and drawn into the pylon!"))
	if(istype(sacrifice.loc, /obj/item/holder))
		var/obj/item/holder/H = sacrifice.loc
		H.release_to_floor()
	else
		sacrifice.forceMove(get_turf(sacrifice)) //Make sure its on the floor before we gib it
	pylonmode = PYLON_TURRET
	sacrifice.gib()

	update_icon()

//Called every process in turret mode, and also by chaining spawns
/obj/structure/cult/pylon/proc/handle_firing()
	if((world.time < next_shot) || isbroken)
		return
		//Not ready to fire yet

	var/list/stuffcache
	//Stuffcache holds a list of things found by a dview call, so we only need to do it once per proc.

	if(target && target.stat != DEAD)
		if(get_turf(target) == last_target_loc)
		//To minimise expensive DVIEW calls, if the target hasnt moved since the last shot we'll assume they're still in sight
		//This could cause problems in some edge cases (like lowering firelocks or shutters without moving)
		//But it has a major performance gain that makes it worth it
			fire_at(target)
			return
		else
			stuffcache = mobs_in_view(9, src)
			if((target in stuffcache) && is_in_sight(src, target))
				fire_at(target)
				return
			else
				target = null

	//We may have already populated stuffcache this run, dont repeat work
	if(!stuffcache)
		stuffcache = mobs_in_view(9, src)

	target = null //Either we lost a target or lack one

	for(var/mob/living/L in stuffcache)
		if(L == sacrificer) //A pylon won't shoot the person who created it, regardless of cult status.
			continue		 //This is mainly for xenoarch antags
		if(L.stat == DEAD)  //No point shooting at corpses
			continue
		if(iscultist(L))		 //Pylon wont shoot at cultists or constructs
			continue
		if(!is_in_sight(src, L))
			continue
		if(ismech(L))
			var/mob/living/heavy_vehicle/mech = L
			if(!LAZYLEN(mech.pilots))
				continue
			for(var/mob/M in mech.pilots)
				if(M == sacrificer || iscultist(M))
					continue
		target = L
		break

	if(target)
		fire_at(target)
	else
		notarget++
		if(notarget > 60 || process_interval > 1)
			notarget = 0
			reconsider_interval()

/obj/structure/cult/pylon/proc/fire_at(var/atom/target)
	last_target_loc = get_turf(target.loc)

	process_interval = 1 //Instantly wake up if we found a target

	var/projectile_type
	if(empowered > 0)
		projectile_type = /obj/projectile/beam/cult/heavy
		empowered = max(0, empowered-1)
		if(empowered <= 0)
			update_icon()
	else
		projectile_type = new /obj/projectile/beam/cult(loc)

	src.fire_projectile(projectile_type, target, 'sound/weapons/laserdeep.ogg', src, list(sacrificer))

	next_shot = world.time + shot_delay
	addtimer(CALLBACK(src, PROC_REF(handle_firing)), shot_delay + 1)

/obj/structure/cult/pylon/attack_hand(mob/living/user)
	. = ..()
	if (user.a_intent == I_HELP)
		to_chat(user, SPAN_WARNING("The pylon feels warm to the touch..."))

	else if((user.a_intent == I_DISARM) && (pylonmode != PYLON_TURRET))
		if(!iscultist(user))
			return

		var/mob/living/carbon/human/cultist_upgrader = user
		if(!istype(cultist_upgrader))
			return

		if(tgui_alert(user, "Do you wish to sacrifice some of your blood to upgrade this pylon?", "Upgrade Pylon", list("Yes", "No")) != "Yes")
			return

		if(cultist_upgrader.get_blood_volume() < BLOOD_VOLUME_OKAY)
			to_chat(cultist_upgrader, SPAN_WARNING("You do not have enough blood to do this, the Geometer values you being alive more... For now."))
			return

		cultist_upgrader.remove_blood_simple((DEFAULT_BLOOD_AMOUNT / 100) * 20) //20% of the default blood volume
		pylonmode = PYLON_TURRET
		update_icon()
		start_process()

	else
		attackpylon(user, 4, user)

/obj/structure/cult/pylon/attack_generic(mob/user, damage, attack_message, environment_smash, armor_penetration, attack_flags, damage_type)
	user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)

	//Artificiers maintain pylons
	if(istype(user, /mob/living/simple_animal/construct))
		var/mob/living/simple_animal/construct/C = user
		if(C.can_repair)
			repair(user)
			return
	attackpylon(user, damage, user)

/obj/structure/cult/pylon/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/holder))
		var/obj/item/holder/H = attacking_item
		if(H.contained)
			present_sacrifice(user, H.contained)
		return TRUE

	attackpylon(user, attacking_item.force, attacking_item)

//Mousedrop so that constructs can drag rats out of maintenance to make turrets
/obj/structure/cult/pylon/mouse_drop_receive(atom/dropped, mob/user, params)
	if(istype(dropped, /mob/living))
		present_sacrifice(user, dropped)
		return
	return ..()

/obj/structure/cult/pylon/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	attackpylon(hitting_projectile.firer, hitting_projectile.damage, hitting_projectile)

//Explosions will usually cause instant shattering, or heavy damage
//Class 3 or lower blast is sometimes survivable. 2 or higher will always shatter
/obj/structure/cult/pylon/ex_act(var/severity)
	if(severity > 0)
		attackpylon(null, (rand(200,400) / severity), null)

/obj/structure/cult/pylon/proc/attackpylon(mob/user, var/damage, var/source)
	var/ranged = 0
	if(user)
		user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	if(istype(source, /obj/item))
		var/obj/item/I = source
		if(istype(I, /obj/item/nullrod))
			shatter()
			return
		if(I.damtype != DAMAGE_BRUTE)
			to_chat(user, SPAN_WARNING("You swing at the pylon to no effect."))
			return

	if(istype(source, /obj/projectile))
		if(istype(source, /obj/projectile/beam/cult))
			return //No feedback loops
		var/obj/projectile/proj = source
		if(proj.damage_type == DAMAGE_BURN)
			if(empowered <= 0)
				visible_message(SPAN_CULT("The beam refracts inside the pylon, splitting into an indistinct violet glow. The crystal takes on a new, more ominous aura!"), visible_message_flags = LOCAL_MESSAGE)
			empowered += damage * 0.2
			//When shot with a laser, the pylon absorbs the beam, becoming empowered for a while, glowing brighter
			// and firing more powerful blasts which have some armor penetration
			// Using lasers to empower a defensive pylon yields more total damage than directly shooting your enemies
			start_process()
			update_icon()
			return
		else if(proj.damage_type != DAMAGE_BRUTE)
			return
		ranged = TRUE

	if(!damage)
		return

	add_damage(damage, weapon = source)

	if(!isbroken)
		if(user)
			user.do_attack_animation(src)
		if(prob(maxhealth - health * 0.75))
			shatter()
		else
			if(user && !ranged)
				to_chat(user, SPAN_WARNING("You hit the pylon!"))
			playsound(get_turf(src), 'sound/effects/glass_hit.ogg', 75, 1)
	else
		if(prob(health))
			if(user)
				to_chat(user, SPAN_WARNING("You pulverize what was left of the pylon!"))
			qdel(src)
		else if(user && !ranged)
			to_chat(user, SPAN_WARNING("You hit the pylon!"))
		playsound(get_turf(src), 'sound/effects/glass_hit.ogg', 75, 1)

	start_process()

/obj/structure/cult/pylon/proc/shatter()
	visible_message(SPAN_DANGER("The pylon shatters into shards of crystal!"), blind_message = SPAN_WARNING("You hear a tinkle of crystal shards."), visible_message_flags = LOCAL_MESSAGE)
	playsound(get_turf(src), SFX_BREAK_GLASS, 75, 1)
	isbroken = TRUE
	if(pylonmode == PYLON_TURRET)
		//If the pylon had a soul in it then it plays a creepy evil sound as the soul is released
		var/list/possibles = list('sound/hallucinations/far_noise.ogg',
		'sound/hallucinations/growl3.ogg',
		'sound/hallucinations/veryfar_noise.ogg',
		'sound/hallucinations/wail.ogg')
		playsound(get_turf(src), pick(possibles), 50, 1)

	pylonmode = PYLON_IDLE //A broken pylon loses its soul. Even if repaired it will need a new sacrifice to re-empower it

	//Make sure we stop it from firing
	target = null
	sacrificer = null
	notarget = 0
	last_target_loc = null
	process_interval = 1
	//It will stop processing after the next check, start of the next process

	empowered = 0
	density = 0
	update_icon()

/obj/structure/cult/pylon/proc/repair(mob/user)
	if(isbroken)
		if(user)
			to_chat(user, SPAN_NOTICE("You weave forgotten magic, summoning the shards of the crystal and knitting them anew, until it hovers flawless once more."))
		isbroken = 0
		density = 1
	else if(health < maxhealth)
		to_chat(user, SPAN_NOTICE("You meld the crystal lattice back into integrity, sealing over the cracks until they never were."))
	else
		to_chat(user, SPAN_NOTICE("The crystal lights up at your touch."))

	process_interval = 1 //Wake up the crystal
	notarget = 0
	set_health(maxhealth)
	update_icon()

/obj/structure/cult/pylon/update_icon()
	ClearOverlays()
	if(pylonmode == PYLON_TURRET)
		anchored = TRUE
		if(empowered)
			AddOverlays("crystal_overcharge")
			set_light_range_power_color(4, 1.5, "#a160bf")
		else
			set_light_range_power_color(3, 1.5, "#3e0000")
			AddOverlays("crystal_turret")
		set_light_on(TRUE)
	else if(!isbroken)
		set_light_range_power_color(2, 1, "#3e0000")
		set_light_on(TRUE)
		AddOverlays("crystal_idle")
		if(pylonmode == PYLON_AWAITING_SACRIFICE)
			anchored = TRUE
		else
			anchored = FALSE
	else
		anchored = FALSE
		set_light_on(FALSE)

#undef PYLON_IDLE
#undef PYLON_AWAITING_SACRIFICE
#undef PYLON_TURRET
