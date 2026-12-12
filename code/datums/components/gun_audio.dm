// Adds one non-overlapping firing tail to a gun's normal per-shot reports.
/datum/component/gun_audio
	dupe_mode = COMPONENT_DUPE_UNIQUE
	VAR_PRIVATE/tail_sound
	VAR_PRIVATE/tail_channel
	/// Clients that received this gun's tail, including clients whose mobs have since moved.
	VAR_PRIVATE/list/tail_listeners = list()

/datum/component/gun_audio/Initialize(_tail_sound)
	if(!istype(parent, /obj/item/gun) || !_tail_sound)
		return COMPONENT_INCOMPATIBLE
	tail_sound = _tail_sound

/datum/component/gun_audio/RegisterWithParent()
	RegisterSignal(parent, COMSIG_GUN_FIRE_SOUND, PROC_REF(on_shot))
	RegisterSignal(parent, COMSIG_QDELETING, PROC_REF(on_gun_deleted))

/datum/component/gun_audio/UnregisterFromParent()
	clear_audio()
	UnregisterSignal(parent, list(COMSIG_GUN_FIRE_SOUND, COMSIG_QDELETING))
	return ..()

/datum/component/gun_audio/Destroy(force)
	clear_audio()
	return ..()

/datum/component/gun_audio/proc/on_shot(obj/item/gun/gun)
	SIGNAL_HANDLER
	PRIVATE_PROC(TRUE)
	stop_tail()
	if(gun.suppressed)
		return
	var/turf/tail_origin = get_turf(gun)
	if(!tail_origin)
		return
	if(!tail_channel)
		tail_channel = SSsounds.reserve_sound_channel(src)
	var/list/hearers = playsound(tail_origin, tail_sound, gun.fire_sound_volume, gun.vary_fire_sound, channel = tail_channel, falloff_distance = 0.5)
	for(var/mob/hearer as anything in hearers)
		if(hearer.client)
			tail_listeners |= hearer.client

/datum/component/gun_audio/proc/stop_tail()
	PRIVATE_PROC(TRUE)
	if(tail_channel)
		var/sound/silence = sound(null, channel = tail_channel)
		for(var/client/listener as anything in tail_listeners)
			SEND_SOUND(listener, silence)
	tail_listeners.Cut()

/datum/component/gun_audio/proc/on_gun_deleted(datum/source)
	SIGNAL_HANDLER
	PRIVATE_PROC(TRUE)
	clear_audio()

/datum/component/gun_audio/proc/clear_audio()
	PRIVATE_PROC(TRUE)
	stop_tail()
	if(tail_channel)
		SSsounds.free_sound_channel(tail_channel)
		tail_channel = null
