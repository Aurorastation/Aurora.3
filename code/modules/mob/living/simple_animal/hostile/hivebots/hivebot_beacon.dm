#define NORMAL 0
#define RANGED 1
#define RAPID  2
#define BOMBER 4
#define GUARDIAN 8
#define HARVESTER 16
#define LOGISTICS 32
#define COMMANDER 64

/datum/ai_holder/simple_animal/hivebot/beacon
	stand_ground = TRUE
	pointblank = TRUE
	conserve_ammo = TRUE
	wander = FALSE
	var/activation_started = FALSE

/datum/ai_holder/simple_animal/hivebot/beacon/set_follow(mob/living/new_leader, follow_for = 0)
	if(new_leader)
		return FALSE
	return ..()

/datum/ai_holder/simple_animal/hivebot/beacon/handle_special_tactic()
	var/mob/living/simple_animal/hostile/hivebotbeacon/beacon = holder
	if(beacon.activated != 0)
		activation_started = FALSE
	if(target && beacon.activated == 0)
		activate()

/datum/ai_holder/simple_animal/hivebot/beacon/handle_special_strategical()
	var/mob/living/simple_animal/hostile/hivebotbeacon/beacon = holder
	if(beacon.activated == 1 && beacon.icon_state != "hivebotbeacon_active")
		beacon.icon_state = "hivebotbeacon_active"
	if(beacon.AIMaximumHivebotsReached() && beacon.activated == 1 && length(beacon.linked_bots) < beacon.maximum_linked_and_alive_hivebots)
		beacon.AIClearMaximumHivebotsReached()
		beacon.calc_spawn_delay()
		addtimer(CALLBACK(beacon, TYPE_PROC_REF(/mob/living/simple_animal/hostile/hivebotbeacon, warpbots)), beacon.AIGetSpawnDelay())

/datum/ai_holder/simple_animal/hivebot/beacon/proc/activate()
	var/mob/living/simple_animal/hostile/hivebotbeacon/beacon = holder
	if(activation_started || beacon.activated != 0)
		return
	activation_started = TRUE
	INVOKE_ASYNC(beacon, TYPE_PROC_REF(/mob/living/simple_animal/hostile/hivebotbeacon, activate_beacon))

/mob/living/simple_animal/hostile/hivebotbeacon
	ai_holder_type = /datum/ai_holder/simple_animal/hivebot/beacon
	name = "Hivebot beacon"
	desc = "An odd and primitive looking machine. It emanates of strange and powerful energies. It bears no manufacturer markings of any kind."
	icon = 'icons/mob/npc/hivebot.dmi'
	icon_state = "hivebotbeacon_active"
	icon_living = "hivebotbeacon_active"
	health = 300
	maxhealth = 300
	blood_type = COLOR_OIL
	projectilesound = 'sound/weapons/taser2.ogg'
	projectiletype = /obj/projectile/beam/hivebot
	wander = 0
	stop_automated_movement = 1
	status_flags = 0
	organ_names = list("head", "core", "right fore leg", "left fore leg", "right rear leg", "left rear leg")
	faction = "hivebot"
	ranged = 1
	rapid = 1
	min_oxy = 0
	max_oxy = 0
	min_tox = 0
	max_tox = 0
	min_co2 = 0
	max_co2 = 0
	min_n2 = 0
	max_n2 = 0
	minbodytemp = 0
	speed = -10
	destroy_surroundings = 0
	attack_emote = "focuses on"
	psi_pingable = FALSE
	sample_data = null

	/**
	 * Number of total bots that are spawned before the beacon disappears completely
	 *
	 * This gets updated in /Initialize() with a formula based on the
	 * `total_hivebots_to_spawn_to_playing_players_scaling_factor` variable
	 */
	var/total_hivebots_to_spawn = 160

	/**
	 * The scaling factor for the number of total hivebots to spawn respective to playing players
	 *
	 * Eg: scaling factor of 1 would mean that the beacon would spawn 1 additional hivebot per player
	 */
	var/total_hivebots_to_spawn_to_playing_players_scaling_factor = 1

	/**
	 * Number of bots linked to this beacon specifically that can exist, before spawning more is halted
	 *
	 * This gets updated in /Initialize() with a formula based on the
	 * `maximum_linked_and_alive_hivebots_to_playing_players_scaling_factor` variable
	 */
	var/maximum_linked_and_alive_hivebots = 40

	/**
	 * The scaling factor for the maximum number of linked and alive hivebots respective to playing players
	 *
	 * Eg: scaling factor of 1 would mean that the beacon would have one additional linked and alive hivebot per player
	 */
	var/maximum_linked_and_alive_hivebots_to_playing_players_scaling_factor = 1

	///A list of `/mob/living/simple_animal/hostile` hivebots that are linked to this beacon
	var/list/mob/living/simple_animal/hostile/linked_bots = list()

	///Amount of hivebots spawned and alive linked to this beacon, guardian type
	var/guard_amt = 0

	///Amount of hivebots spawned and alive linked to this beacon, harvester type
	var/harvester_amt = 0

	///Calculated delay between spawning new bots, internal use only
	VAR_PRIVATE/spawn_delay

	/**
	 * The scaling factor for the subtraction from the calculated `spawn_delay` based on player count
	 *
	 * Eg: scaling factor of 1 would mean that each player reduces the `spawn_delay` by 1 decisecond
	 *
	 * This only works up to a minumum of 80 deciseconds
	 */
	var/spawn_delay_to_playing_players_scaling_factor = 1.8

	/**
	 * The activation state of the beacon
	 *
	 * FALSE (0) -> beacon is off
	 * TRUE (1) -> beacon is on
	 * -1 -> beacon is disabled and should not be activated (usually for mapping purposes)
	 */
	var/activated = 0
	/// Only the next animation stage is queued; Destroy cancels it immediately.
	var/activation_timer
	/// Delay from activation before the first support bot is eligible to spawn.
	var/logistics_reinforcement_delay = 1 MINUTE
	/// Delay measured from the logistics unit's actual spawn.
	var/commander_reinforcement_delay = 45 SECONDS
	var/next_support_reinforcement = LOGISTICS
	var/support_reinforcement_at

	///Boolean, if the maximum number of bots has been reached, internal use only
	VAR_PRIVATE/maximum_linked_and_alive_hivebots_reached

	var/list/destinations = list()
	var/list/close_destinations = list()
	var/area/latest_area

/mob/living/simple_animal/hostile/hivebotbeacon/proc/AIMaximumHivebotsReached()
	return maximum_linked_and_alive_hivebots_reached

/mob/living/simple_animal/hostile/hivebotbeacon/proc/AIClearMaximumHivebotsReached()
	maximum_linked_and_alive_hivebots_reached = FALSE

/mob/living/simple_animal/hostile/hivebotbeacon/proc/AIGetSpawnDelay()
	return spawn_delay

/mob/living/simple_animal/hostile/hivebotbeacon/Initialize(mapload)
	. = ..()

	//Calculate the actual values based on player population, but only if it's on the main map (most likely the Horizon)
	if(is_station_level(src.z))
		total_hivebots_to_spawn = total_hivebots_to_spawn + (length(GLOB.player_list) * total_hivebots_to_spawn_to_playing_players_scaling_factor)
		maximum_linked_and_alive_hivebots = maximum_linked_and_alive_hivebots + (length(GLOB.player_list) * maximum_linked_and_alive_hivebots_to_playing_players_scaling_factor)

	if(!mapload && !GLOB.running_create_and_destroy)
		var/datum/effect/effect/system/smoke_spread/S = new /datum/effect/effect/system/smoke_spread()
		S.set_up(5, 0, src.loc)
		S.start()
		visible_message(SPAN_DANGER("[src] warps in!"))
		playsound(src.loc, 'sound/effects/EMPulse.ogg', 25, 1)
		addtimer(CALLBACK(src, PROC_REF(request_ai_activation)), 450)

	latest_area = get_area(src)
	icon_state = "hivebotbeacon_off"
	addtimer(CALLBACK(src, PROC_REF(generate_warp_destinations)), 10) //So we don't sleep during init
	set_light(6,0.5,LIGHT_COLOR_GREEN)

/mob/living/simple_animal/hostile/hivebotbeacon/Destroy()
	if(activation_timer)
		deltimer(activation_timer)
		activation_timer = null
	linked_bots.Cut()
	destinations.Cut()
	close_destinations.Cut()
	latest_area = null

	return ..()

/mob/living/simple_animal/hostile/hivebotbeacon/proc/generate_warp_destinations()

	destinations.Cut()
	// Only candidate turfs are needed; do not collect nearby mobs and effects.
	for(var/turf/simulated/floor/T in circle_range_turfs(src,10))
		if(turf_clear(T))
			destinations += T
	var/area/A = get_area(src)
	if(!!is_station_level(A.z))
		var/list/area_turfs = get_area_turfs(A)
		var/list/floor_turfs = list()
		for(var/turf/simulated/floor/T in (area_turfs))
			if(turf_clear(T))
				floor_turfs += T
		if(floor_turfs.len)
			destinations |= floor_turfs

	close_destinations.Cut()
	for(var/turf/simulated/floor/T in oview(src,5))
		if(turf_clear(T))
			close_destinations += T
	if(!close_destinations.len)
		close_destinations += src.loc

	latest_area = get_area(src)

/mob/living/simple_animal/hostile/hivebotbeacon/death()
	..(null,"blows apart and erupts in a cloud of noxious smoke!")
	new /obj/effect/decal/cleanable/greenglow(src.loc)
	var/T = get_turf(src)
	new /obj/effect/gibspawner/robot(T)
	spark(T, 3, GLOB.alldirs)
	//Smoke effect, we disappear in a smoke
	var/datum/effect/effect/system/smoke_spread/S = new /datum/effect/effect/system/smoke_spread()
	S.set_up(5, 0, get_turf(src))
	S.attach(get_turf(src))
	S.start()
	QDEL_IN(src, 0)
	return

/mob/living/simple_animal/hostile/hivebotbeacon/proc/request_ai_activation()
	var/datum/ai_holder/simple_animal/hivebot/beacon/beacon_ai = ai_holder
	beacon_ai?.activate()

/mob/living/simple_animal/hostile/hivebotbeacon/proc/activate_beacon()
	if(QDELETED(src) || stat != CONSCIOUS || activated != 0 || activation_timer)
		return
	visible_message(SPAN_WARNING("[src] suddenly activates!"))
	icon_state = "hivebotbeacon_raising"
	activation_timer = addtimer(CALLBACK(src, PROC_REF(advance_activation), FALSE), 16, TIMER_STOPPABLE | TIMER_DELETE_ME)

/mob/living/simple_animal/hostile/hivebotbeacon/proc/advance_activation(finish)
	activation_timer = null
	if(QDELETED(src) || stat != CONSCIOUS || activated != 0)
		return
	if(!finish)
		icon_state = "hivebotbeacon_active"
		activation_timer = addtimer(CALLBACK(src, PROC_REF(advance_activation), TRUE), 4, TIMER_STOPPABLE | TIMER_DELETE_ME)
		return
	activated = 1
	warpbots()

/mob/living/simple_animal/hostile/hivebotbeacon/AICanMove()
	return FALSE

/mob/living/simple_animal/hostile/hivebotbeacon/say(text, datum/language/speaking = null, list/message_mods = null, ghost_hearing = GHOSTS_ALL_HEAR, whisper = FALSE, skip_edit = FALSE, message_range = null, list/spans = null, sanitize = TRUE)
	return

/mob/living/simple_animal/hostile/hivebotbeacon/AirflowCanMove(n)
	return 0

/mob/living/simple_animal/hostile/hivebotbeacon/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	if(istype(hitting_projectile, /obj/projectile/bullet/pistol/hivebotspike) || istype(hitting_projectile, /obj/projectile/beam/hivebot))
		return BULLET_ACT_BLOCK
	else
		. = ..()

/mob/living/simple_animal/hostile/hivebotbeacon/emp_act(severity)
	. = ..()

	if(activated != -1)
		ai_holder.clear_target()
		ai_holder.set_stance(AI_STANCE_SPECIAL)
		icon_state = "hivebotbeacon_off"
		activated = -1
		addtimer(CALLBACK(src, PROC_REF(wakeup)), 900)

	var/area/random_area = random_station_area(TRUE)
	var/turf/random_turf = random_area.random_space()
	var/datum/effect/effect/system/smoke_spread/S = new /datum/effect/effect/system/smoke_spread()
	S.set_up(5, 0, src.loc)
	S.start()

	if(random_turf)
		visible_message(SPAN_DANGER("[src] disappears in a cloud of smoke!"))
		playsound(src.loc, 'sound/effects/teleport.ogg', 25, 1)
		do_teleport(src, random_turf)

/mob/living/simple_animal/hostile/hivebotbeacon/proc/wakeup()
	if(QDELETED(src))
		return

	ai_holder?.set_stance(AI_STANCE_IDLE)
	activated = 0
	request_ai_activation()

/mob/living/simple_animal/hostile/hivebotbeacon/proc/warpbots()
	if(QDELETED(src) || stat == DEAD || activated != 1)
		return
	if(stat != CONSCIOUS)
		// Keep the reinforcement chain alive while temporarily incapacitated.
		calc_spawn_delay()
		addtimer(CALLBACK(src, PROC_REF(warpbots)), spawn_delay, TIMER_STOPPABLE | TIMER_DELETE_ME)
		return

	if(!total_hivebots_to_spawn)
		visible_message(SPAN_DANGER("[src] disappears in a cloud of smoke!"))
		playsound(src.loc, 'sound/effects/teleport.ogg', 25, 1)
		new /obj/effect/decal/cleanable/greenglow(src.loc)
		QDEL_IN(src, 0)
		return

	if(isnull(support_reinforcement_at))
		support_reinforcement_at = world.time + logistics_reinforcement_delay

	if(linked_bots.len < maximum_linked_and_alive_hivebots)
		visible_message(SPAN_WARNING("[src] radiates with energy!"))

		var/bot_type

		if(guard_amt < 4 && prob(50))
			bot_type = GUARDIAN
		else
			var/selection = rand(1,100)
			switch(selection)
				if(1 to 70)
					bot_type = NORMAL
				if(71 to 82)
					bot_type = RANGED
				if(83 to 92)
					bot_type = RAPID
				if(93 to 100)
					bot_type = BOMBER

		if(guard_amt == 4 && !harvester_amt && stance == HOSTILE_STANCE_IDLE && prob(10))
			bot_type = HARVESTER
		if(next_support_reinforcement && world.time >= support_reinforcement_at)
			bot_type = next_support_reinforcement

		if(latest_area != get_area(src))
			generate_warp_destinations()

		var/turf/Destination
		if(stance == HOSTILE_STANCE_IDLE && !(linked_bots.len < 10))
			Destination = pick(destinations)
		else
			Destination = pick(close_destinations)

		var/mob/living/simple_animal/hostile/hivebot/latest_child
		switch(bot_type)
			if(NORMAL)
				latest_child = new /mob/living/simple_animal/hostile/hivebot(Destination, src)
			if(RANGED)
				latest_child = new /mob/living/simple_animal/hostile/hivebot/range(Destination, src)
			if(RAPID)
				latest_child = new /mob/living/simple_animal/hostile/hivebot/range/rapid(Destination, src)
			if(BOMBER)
				latest_child = new /mob/living/simple_animal/hostile/hivebot/bomber(Destination, src)
			if(GUARDIAN)
				Destination = null
				for(var/check_dir in GLOB.cardinals)
					var/turf/T = get_step(src, check_dir)
					if(turf_clear(T))
						Destination = T
						break
				if(!Destination)
					Destination = pick(close_destinations)
				latest_child = new /mob/living/simple_animal/hostile/hivebot/guardian(Destination, src)
			if(HARVESTER)
				Destination = pick(close_destinations)
				latest_child = new /mob/living/simple_animal/hostile/retaliate/hivebotharvester(Destination, src)
			if(LOGISTICS)
				Destination = pick(close_destinations)
				latest_child = new /mob/living/simple_animal/hostile/hivebot/support/logistics(Destination, src)
				next_support_reinforcement = COMMANDER
				support_reinforcement_at = world.time + commander_reinforcement_delay
			if(COMMANDER)
				Destination = pick(close_destinations)
				latest_child = new /mob/living/simple_animal/hostile/hivebot/support/commander(Destination, src)
				next_support_reinforcement = null

		linked_bots += latest_child //Adds the spawned hivebot to the list of the beacon's children.
		latest_child.faction = faction
		total_hivebots_to_spawn--

	if(total_hivebots_to_spawn>0 && linked_bots.len < maximum_linked_and_alive_hivebots)
		calc_spawn_delay()
		addtimer(CALLBACK(src, PROC_REF(warpbots)), spawn_delay)
	else
		maximum_linked_and_alive_hivebots_reached = 1

/mob/living/simple_animal/hostile/hivebotbeacon/proc/calc_spawn_delay()
	spawn_delay = 80 * (1.085 ** (linked_bots.len + 1))

	//Adapt the value based on player population, but only if it's on the main map (most likely the Horizon)
	if(is_station_level(src.z))
		spawn_delay = min(80, spawn_delay - (length(GLOB.player_list) * spawn_delay_to_playing_players_scaling_factor))

	return

/*################
	SUBTYPES
################*/

/mob/living/simple_animal/hostile/hivebotbeacon/incendiary
	projectiletype = /obj/projectile/beam/hivebot/incendiary
	projectilesound = 'sound/weapons/plasma_cutter.ogg'
	rapid = 0

#undef NORMAL
#undef RANGED
#undef RAPID
#undef BOMBER
#undef GUARDIAN
#undef HARVESTER
#undef LOGISTICS
#undef COMMANDER
