/mob/abstract/ghost/storyteller
	name = "Storyteller"
	desc = "You wonder what story will be told today. Hopefully one where your character with 200 euros' worth of custom art doesn't die. That would be a shame. Wouldn't it?"
	icon = 'icons/mob/mob.dmi'
	icon_state = "ghost2"
	status_flags = GODMODE
	invisibility = INVISIBILITY_OBSERVER
	see_invisible = SEE_INVISIBLE_OBSERVER
	incorporeal_move = INCORPOREAL_GHOST
	simulated = FALSE

	density = FALSE
	mob_thinks = FALSE
	universal_speak = TRUE

	/// Where a replacement storyteller slot opens when this one is vacated.
	var/turf/storyteller_spawn_turf
	/// Timer ID for releasing the slot after a disconnect.
	var/disconnect_timer
	/// The event mob or post-death observer currently controlled by this storyteller.
	var/datum/weakref/controlled_mob

/mob/abstract/ghost/storyteller/Initialize()
	. = ..()
	storyteller_spawn_turf = get_turf(src)
	SSghostroles.add_spawn_atom("storyteller", src)

/mob/abstract/ghost/storyteller/Destroy()
	clear_controlled_mob()
	SSodyssey.remove_storyteller(src)
	GLOB.storytellers.remove_antagonist(mind)
	SSghostroles.remove_spawn_atom("storyteller", src)
	return ..()

/mob/abstract/ghost/storyteller/LateLogin()
	. = ..()
	var/client/C = client
	if(!C)
		return

	clear_controlled_mob()
	C.storyteller_slot = null
	if(disconnect_timer)
		deltimer(disconnect_timer)
		disconnect_timer = null
	RegisterSignal(C, COMSIG_CLIENT_DISCONNECT, PROC_REF(on_client_disconnect), override = TRUE)

	// if there's no mind, the initial setup hasn't run
	if(!mind)
		SSghostroles.remove_spawn_atom("storyteller", src)

		mind = new /datum/mind(key)
		mind.active = TRUE
		mind.current = src

		real_name = "Storyteller ([client.ckey])"
		name = "Storyteller ([client.ckey])"
		SSodyssey.add_storyteller(src)
		GLOB.storytellers.add_antagonist(mind)
		GLOB.storytellers.round_storyteller_ckeys |= C.ckey
	// A reconnect creates a new client that needs its storyteller verbs restored.
	C.add_storyteller_verbs()

/mob/abstract/ghost/storyteller/Logout()
	. = ..()
	queue_slot_release()

/// Wait for a client transfer to finish before deciding whether the slot is vacant.
/mob/abstract/ghost/storyteller/proc/queue_slot_release()
	if(mind)
		addtimer(CALLBACK(src, PROC_REF(release_vacant_slot)), 1 TICKS, TIMER_UNIQUE)

/mob/abstract/ghost/storyteller/proc/on_client_disconnect(client/disconnecting_client)
	SIGNAL_HANDLER
	if(disconnecting_client.mob == src || disconnecting_client.mob == controlled_mob?.resolve())
		begin_disconnect_grace()

/// Reserve the slot for this account until the SSD grace period expires.
/mob/abstract/ghost/storyteller/proc/begin_disconnect_grace()
	if(!mind || disconnect_timer || QDELETED(src))
		return

	disconnect_timer = addtimer(CALLBACK(src, PROC_REF(expire_disconnect_grace)), SSD_GRACE_PERIOD, TIMER_STOPPABLE)
	message_admins("[ckey(mind.key)] disconnected as a Storyteller. Their slot is reserved for [SSD_GRACE_PERIOD / (1 MINUTES)] minutes.")

/mob/abstract/ghost/storyteller/proc/expire_disconnect_grace()
	disconnect_timer = null
	release_vacant_slot()

/mob/abstract/ghost/storyteller/proc/release_vacant_slot()
	if(client || disconnect_timer || QDELETED(src) || !mind)
		return

	var/client/previous_client = GLOB.directory[ckey(mind.key)]
	if(previous_client && previous_client.mob == controlled_mob?.resolve())
		return

	if(previous_client && !previous_client.has_storyteller_access())
		remove_verb(previous_client, GLOB.admin_verbs_storyteller)
		previous_client.storyteller_slot = null
		previous_client.add_admin_verbs()
		previous_client.init_verbs()

	var/turf/spawn_turf = storyteller_spawn_turf || get_turf(src)
	qdel(src)
	SSrecords.reset_manifest()
	if(spawn_turf)
		new /mob/abstract/ghost/storyteller(spawn_turf)
	SStgui.update_uis(SSghostroles)

/mob/abstract/ghost/storyteller/ghostize(can_reenter_corpse, should_set_timer)
	. = ..(FALSE, should_set_timer)
	if(.)
		release_vacant_slot()

/mob/abstract/ghost/storyteller/say(text, datum/language/speaking = null, list/message_mods = null, ghost_hearing = GHOSTS_ALL_HEAR, whisper = FALSE, skip_edit = FALSE, message_range = null, list/spans = null, sanitize = TRUE)
	if (!text)
		return

	var/msg = sanitize(text)
	if(!msg)
		return

	log_ooc("(STORYTELLER) [name]/[key] : [msg]")

	var/list/turf/messageturfs = list() //List of turfs we broadcast to.
	var/list/mob/messagemobs = list() //List of living mobs nearby who can hear it

	for(var/turf in range(world.view, get_turf(src)))
		messageturfs += turf

	for(var/mob/M in GLOB.player_list)
		if(!M.client || istype(M, /mob/abstract/new_player))
			continue
		if(isAI(M))
			var/mob/living/silicon/ai/AI = M
			if(get_turf(AI.eyeobj) in messageturfs)
				messagemobs += M
				continue
		if(get_turf(M) in messageturfs)
			messagemobs += M

	var/display_name = key
	if(client.holder && client.holder.fakekey)
		display_name = client.holder.fakekey

	msg = process_chat_markup(msg, list("*"))

	var/prefix
	var/admin_stuff
	for(var/client/target in GLOB.clients)
		admin_stuff = ""
		var/display_remote = FALSE
		if (target.holder && ((R_MOD|R_ADMIN) & target.holder.rights))
			display_remote = TRUE
		if(display_remote)
			prefix = "(R)"
			admin_stuff += "/([key])"
			if(target != client)
				admin_stuff += "(<A href='byond://?src=[REF(target.holder)];adminplayerobservejump=[REF(src)]'>JMP</A>)"
		if(target.mob in messagemobs)
			prefix = ""
		if((target.mob in messagemobs) || display_remote)
			to_chat(target, SPAN_STORYTELLER("[create_text_tag("STORY", target)] [span("prefix", prefix)]<EM>[display_name][admin_stuff]:</EM> [span("message linkify", msg)]"))

/mob/abstract/ghost/storyteller/dust()
	return

/mob/abstract/ghost/storyteller/gib()
	return

/mob/abstract/ghost/storyteller/can_fall()
	return FALSE

/mob/abstract/ghost/storyteller/conveyor_act()
	return

/mob/abstract/ghost/storyteller/ex_act(var/severity = 2.0)
	return

/mob/abstract/ghost/storyteller/singularity_act()
	return

/mob/abstract/ghost/storyteller/singularity_pull()
	return

/mob/abstract/ghost/storyteller/singuloCanEat()
	return FALSE

/mob/abstract/ghost/storyteller/can_hear_radio(list/speaker_coverage)
	return TRUE

/mob/abstract/ghost/storyteller/get_speech_bubble_state_modifier()
	return "ghost"

/mob/abstract/ghost/storyteller/can_admin_interact()
	return TRUE

/mob/abstract/ghost/storyteller/on_restricted_level(var/check)
	return FALSE

/mob/abstract/ghost/storyteller/can_ztravel(direction)
	return TRUE

/// Transfer this storyteller's client into an unclaimed event mob.
/mob/abstract/ghost/storyteller/proc/take_control(mob/living/target)
	var/client/storyteller_client = client
	if(!storyteller_client || !mind || QDELETED(src))
		return FALSE
	if(!isliving(target) || QDELETED(target) || target.stat == DEAD || target.client || target.key || target.mind?.key)
		to_chat(storyteller_client, SPAN_WARNING("Choose a living mob without a player assigned to it."))
		return FALSE

	storyteller_client.storyteller_slot = WEAKREF(src)
	controlled_mob = WEAKREF(target)
	RegisterSignal(target, COMSIG_MOB_LOGOUT, PROC_REF(on_controlled_mob_logout))
	log_admin("[storyteller_client.key] took storyteller control of [target] ([target.type]).")
	message_admins("[storyteller_client.key] took storyteller control of [target] ([target.type]).")
	storyteller_client.transfer_key_to_mob(target)
	storyteller_client.add_storyteller_verbs()
	storyteller_client.init_verbs()
	return TRUE

/mob/abstract/ghost/storyteller/proc/on_controlled_mob_logout()
	SIGNAL_HANDLER
	queue_slot_release()

/// Keep the slot reserved when the controlled mob dies or is destroyed.
/mob/abstract/ghost/storyteller/proc/watch_return_observer(mob/previous_body, mob/abstract/ghost/observer/observer)
	var/client/storyteller_client = observer.client
	// A body being destroyed can still ghostize after it stops resolving through the weakref.
	if(!storyteller_client || !controlled_mob || controlled_mob != previous_body.weak_reference || storyteller_client.ckey != ckey(mind?.key))
		return

	clear_controlled_mob()
	controlled_mob = WEAKREF(observer)
	observer.can_reenter_corpse = FALSE
	RegisterSignal(observer, COMSIG_MOB_LOGOUT, PROC_REF(on_controlled_mob_logout))
	remove_verb(storyteller_client, GLOB.admin_verbs_storyteller)
	storyteller_client.add_admin_verbs()
	add_verb(storyteller_client, /client/proc/storyteller_return)

/// Release the event mob's temporary account association after the client has left it.
/mob/abstract/ghost/storyteller/proc/clear_controlled_mob()
	var/mob/target = controlled_mob?.resolve()
	controlled_mob = null
	if(!target)
		return

	UnregisterSignal(target, COMSIG_MOB_LOGOUT)
	if(!isliving(target) || target.client)
		return
	var/storyteller_ckey = ckey(mind?.key)
	if(storyteller_ckey && target.ckey == storyteller_ckey)
		target.key = null
	if(storyteller_ckey && ckey(target.mind?.key) == storyteller_ckey)
		target.mind.key = null
		target.mind.active = FALSE

/**
 * Currently whitelisted in the config behind the head of staff whitelist.
 * Let's see if they can play nice.
 */
/datum/ghostspawner/storyteller
	name = "Storyteller"
	short_name = "storyteller"
	desc = "As the Storyteller, you have creative direction over the current round. You are trusted to change, mix up and make interesting experiences for the \
			players. Use this power with responsibility!"
	tags = list("Odyssey")
	loc_type = GS_LOC_ATOM
	enabled = TRUE

	show_on_job_select = TRUE
	spawn_mob = /mob/abstract/ghost/storyteller
	atom_add_message = "A Storyteller position is available!"
