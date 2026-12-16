#define INFESTATION_RATS "rats"
#define INFESTATION_LIZARDS "lizards"
#define INFESTATION_SPACE_BATS "space bats"
#define INFESTATION_SPIDERLINGS "greimorian larva"
#define INFESTATION_HIVEBOTS "hivebots"
#define INFESTATION_SLIMES "slimes"
#define INFESTATION_SNAKES "snakes"

/datum/event/infestation
	startWhen = 1
	announceWhen = 40
	endWhen = 41
	no_fake = TRUE
	/// We always populate this w/ two areas, although we may only want to use one.
	var/list/area/chosen_areas = list()
	/// Populated at the same time as chosen_areas.
	/// There will always be two of these, similarly to chosen_areas!
	var/list/location_names = list()
	var/event_name = "Slime Leak"
	/// What kind of mob are we spawning?
	var/chosen_mob = INFESTATION_SLIMES
	var/chosen_verb = "have leaked into"
	var/list/chosen_mob_types = list()
	var/chosen_scan_type = "Bioscans"
	var/list/possible_mobs = list(
		INFESTATION_RATS = 1,
		INFESTATION_LIZARDS = 1,
		INFESTATION_SNAKES = 1
	)
	/// If this is enabled, twice the number of mobs will spawn, in two different locations!
	var/list/two_spawnpoints = FALSE

/datum/event/infestation/moderate
	possible_mobs = list(
		INFESTATION_SPACE_BATS = 1,
		INFESTATION_SPIDERLINGS = 1
	)

/datum/event/infestation/major/setup()
	var/player_count = 0
	var/armory_access = FALSE

	for(var/mob/living/carbon/human/H in GLOB.living_mob_list)
		if(H.stat == CONSCIOUS && H.client)
			player_count++
			if(H.mind.assigned_role in armory_positions)
				armory_access = TRUE
				break

	if((player_count >= 10) && armory_access)
		possible_mobs = list(
			INFESTATION_HIVEBOTS = 1,
			INFESTATION_SPIDERLINGS = 1
		)

	else if(player_count >= 6)
		possible_mobs = list(
			INFESTATION_SPIDERLINGS = 1,
			INFESTATION_SPACE_BATS = 1
		)

	else
		possible_mobs = list(
			INFESTATION_SLIMES = 1
		)
	..()

/datum/event/infestation/setup()
	determine_number_of_areas()
	choose_areas()
	choose_mobs()

/datum/event/infestation/start()
	..()
	if(chosen_mob == INFESTATION_HIVEBOTS)
		hivebot_message()
	spawn_mobs()

/// We always select two areas, but we may only use one of these if we don't want a double spawn.
/datum/event/infestation/proc/choose_areas()
	for(var/i = 1, i < 3, i++)
		var/area/chosen_area = random_station_area(TRUE)
		location_names.Add(get_area_display_name(chosen_area))
		chosen_areas.Add(chosen_area)

/// If we're using both spawnpoints, for every mob we spawn in the first of the two areas,
/// we spawn another in the second. This means twice the usual number of mobs spawn, as to
/// avoid individual encounters becoming trivial to resolve.
/datum/event/infestation/proc/spawn_mobs()
	for(var/spawned_mob in chosen_mob_types)
		new spawned_mob(chosen_areas[1].random_space())
		if(two_spawnpoints)
			new spawned_mob(chosen_areas[2].random_space())

	if(two_spawnpoints)
		log_and_message_admins("Major infestation spawned [chosen_mob] at [location_names[1]] and [location_names[2]].")
	else
		log_and_message_admins("Major infestation spawned [chosen_mob] at [location_names[1]].")

/datum/event/infestation/proc/choose_mobs()
	chosen_mob = pickweight(possible_mobs)

	switch(chosen_mob)
		if(INFESTATION_HIVEBOTS)
			event_name = "Hivebot Invasion"
			chosen_verb = "have invaded"
			chosen_scan_type = "Bluespace readings"
			var/list/beacon_types = list(
				/mob/living/simple_animal/hostile/hivebotbeacon = 1,
				/mob/living/simple_animal/hostile/hivebotbeacon/incendiary = 1
			)
			chosen_mob_types += pickweight(beacon_types)

		if(INFESTATION_SPACE_BATS)
			event_name = "Space Bat Nest"
			chosen_verb = "have been breeding in"
			for(var/i = 1, i < rand(5,8), i++)
				chosen_mob_types += /mob/living/simple_animal/hostile/scarybat

		if(INFESTATION_LIZARDS)
			event_name = "Lizard Nest"
			chosen_verb = "have been breeding in"
			for(var/i = 1, i < rand(6,8), i++)
				chosen_mob_types += /mob/living/simple_animal/lizard

		if(INFESTATION_SNAKES)
			event_name = "Snake Nest"
			chosen_verb = "have been breeding in"
			for(var/i = 1, i < rand(2,5),i++)
				chosen_mob_types += /mob/living/simple_animal/snake

		if(INFESTATION_RATS)
			event_name = "Rat Nest"
			chosen_verb = "have been breeding in"
			var/list/rat_breeds = list(
				/mob/living/simple_animal/rat/gray = 4,
				/mob/living/simple_animal/rat/brown = 2,
				/mob/living/simple_animal/rat/white = 3,
				/mob/living/simple_animal/rat/hooded = 1,
				/mob/living/simple_animal/rat/irish = 2,
			)
			for(var/i = 1, i < rand(8,24), i++)
				chosen_mob_types += pickweight(rat_breeds)

		if(INFESTATION_SLIMES)
			event_name = "Xenobiology Containment Breach"
			chosen_verb = "have leaked into"
			var/list/slime_types = list(
				/mob/living/carbon/slime,
				/mob/living/carbon/slime/purple,
				/mob/living/carbon/slime/metal,
				/mob/living/carbon/slime/orange,
				/mob/living/carbon/slime/blue,
				/mob/living/carbon/slime/dark_blue,
				/mob/living/carbon/slime/dark_purple,
				/mob/living/carbon/slime/yellow,
				/mob/living/carbon/slime/silver,
				/mob/living/carbon/slime/pink,
				/mob/living/carbon/slime/red,
				/mob/living/carbon/slime/green,
				/mob/living/carbon/slime/oil
			)
			var/chosen_slime_type = pick(slime_types)
			for(var/i = 1, i < rand(5,8),i++)
				chosen_mob_types += chosen_slime_type

		if(INFESTATION_SPIDERLINGS)
			event_name = "Greimorian Infestation"
			chosen_verb = "have burrowed into"
			for(var/i = 1, i < rand(6,8), i++)
				chosen_mob_types += /obj/effect/spider/spiderling
			for(var/i = 1, i < rand(2,3), i++)
				chosen_mob_types += /obj/effect/spider/eggcluster

/// Feel free to bolt more onto this if necessary.
/datum/event/infestation/proc/determine_number_of_areas()
	if(prob(50))
		two_spawnpoints = TRUE

/// Sends out a message to all IPCs on the ship warning them that hivebots are present.
/// This should provide a much earlier warning than the actual announcement!
/datum/event/infestation/proc/hivebot_message()
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(isipc(H) && (H.z in affecting_z))
			to_chat(H, SPAN_MACHINE_VISION("Suddenly, an anomalous pinging makes itself known in your internals. It rises to a shrill high, setting your mind on edge, and then disappears just as abruptly..."))

/datum/event/infestation/announce()
	if(two_spawnpoints)
		command_announcement.Announce("[chosen_scan_type] indicate that [chosen_mob] [chosen_verb] [location_names[1]] and \
			[pick("one other location", "[location_names[2]]"). Clear them out before this starts to affect productivity.", event_name, new_sound = \
			'sound/AI/vermin.ogg', zlevels11 = affecting_z)
	else
		command_announcement.Announce("[chosen_scan_type] indicate that [chosen_mob] [chosen_verb] [location_names[1]]. \
			Clear them out before this starts to affect productivity.", event_name, new_sound = 'sound/AI/vermin.ogg', \
			zlevels = affecting_z)

#undef INFESTATION_RATS
#undef INFESTATION_LIZARDS
#undef INFESTATION_SPACE_BATS
#undef INFESTATION_SPIDERLINGS
#undef INFESTATION_HIVEBOTS
#undef INFESTATION_SLIMES
#undef INFESTATION_SNAKES
