/// The subsystem used to play ambience to users every now and then, makes them real excited.
SUBSYSTEM_DEF(ambience)
	name = "Ambience"
	flags = SS_BACKGROUND | SS_NO_INIT
	priority = SS_PRIORITY_AMBIENCE
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	wait = 1 SECOND
	/// Listening client -> next ambience time.
	var/list/ambience_listening_clients = list()
	var/list/currentrun = list()

/datum/controller/subsystem/ambience/Recover()
	ambience_listening_clients = SSambience.ambience_listening_clients

/datum/controller/subsystem/ambience/fire(resumed = FALSE)
	if(!resumed)
		currentrun = GLOB.clients.Copy()
	var/list/cached_clients = currentrun

	while(length(cached_clients))
		var/client/listening_client = cached_clients[length(cached_clients)]
		cached_clients.len--
		if(!listening_client)
			continue
		var/mob/living/listener = listening_client.mob
		if(!istype(listener))
			if(ambience_listening_clients[listening_client] || listening_client.forced_ambience_playing)
				SEND_SOUND(listening_client, sound(null, channel = CHANNEL_AMBIENCE))
				SEND_SOUND(listening_client, sound(null, channel = CHANNEL_AMBIENCE_FORCED))
				listening_client.forced_ambience_playing = FALSE
			listening_client.stop_ambient_roomtone()
			listening_client.stop_ambient_vent()
			remove_ambience_client(listening_client)
			continue

		// Check to see if the client-mob is in a valid area.
		var/area/current_area = get_area(listener)
		if(!current_area)
			remove_ambience_client(listening_client)
			continue
		current_area.update_ambient_roomtone(listener)
		current_area.update_ambient_vent(listener)
		if(!(listening_client.prefs.sfx_toggles & ASFX_AMBIENCE) || !listener.can_hear())
			if(ambience_listening_clients[listening_client] || listening_client.forced_ambience_playing)
				current_area.stop_ambience(listener)
			remove_ambience_client(listening_client)
			continue
		if(ambience_listening_clients[listening_client] > world.time)
			continue

		// Run play_ambience() on the client-mob and set a cooldown.
		ambience_listening_clients[listening_client] = world.time + current_area.play_ambience(listener, initial = FALSE)
		if(MC_TICK_CHECK)
			return

/datum/controller/subsystem/ambience/proc/remove_ambience_client(client/to_remove)
	ambience_listening_clients -= to_remove
	currentrun -= to_remove
