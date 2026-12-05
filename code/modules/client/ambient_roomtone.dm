#define AMBIENT_ROOMTONE_FADE_DURATION (1.5 SECONDS)
#define AMBIENT_ROOMTONE_FADE_STEP (0.2 SECONDS)

/// Change room tone without restarting matching tracks.
/client/proc/set_ambient_roomtone(new_sound, new_volume)
	new_volume = new_sound ? clamp(new_volume, 0, 100) : 0
	if((new_sound == current_ambient_sound || (!new_sound && !ambient_roomtone_target_volume)) && new_volume == ambient_roomtone_target_volume)
		return
	if(ambient_roomtone_fade_timer)
		deltimer(ambient_roomtone_fade_timer)
		ambient_roomtone_fade_timer = null
	update_ambient_roomtone_fade(ambient_roomtone_fade_generation, FALSE)
	ambient_roomtone_fade_generation++

	if(!new_sound)
		new_sound = current_ambient_sound
	if(!new_sound && !ambient_roomtone_outgoing_sound)
		return
	var/other_channel = ambient_roomtone_channel == CHANNEL_ROOMTONE ? CHANNEL_ROOMTONE_FADE : CHANNEL_ROOMTONE
	if(new_sound != current_ambient_sound)
		if(new_sound == ambient_roomtone_outgoing_sound)
			// Re-entering the previous room can reuse its still-playing track.
			ambient_roomtone_outgoing_sound = current_ambient_sound
			current_ambient_sound = new_sound
			var/previous_volume = current_ambient_volume
			current_ambient_volume = ambient_roomtone_outgoing_volume
			ambient_roomtone_outgoing_volume = previous_volume
			ambient_roomtone_channel = other_channel
		else
			if(ambient_roomtone_outgoing_sound && ambient_roomtone_outgoing_volume > current_ambient_volume)
				// Keep the louder old track when a third room interrupts the fade.
				SEND_SOUND(src, sound(null, channel = ambient_roomtone_channel))
			else
				if(ambient_roomtone_outgoing_sound)
					SEND_SOUND(src, sound(null, channel = other_channel))
				ambient_roomtone_outgoing_sound = current_ambient_sound
				ambient_roomtone_outgoing_volume = current_ambient_volume
				if(current_ambient_sound)
					ambient_roomtone_channel = other_channel
			current_ambient_sound = new_sound
			current_ambient_volume = 0
			SEND_SOUND(src, sound(new_sound, repeat = TRUE, wait = 0, volume = 0, channel = ambient_roomtone_channel))

	ambient_roomtone_target_volume = new_volume
	ambient_roomtone_fade_from_volume = current_ambient_volume
	ambient_roomtone_fade_from_outgoing = ambient_roomtone_outgoing_volume
	ambient_roomtone_fade_started = world.time
	update_ambient_roomtone_fade(ambient_roomtone_fade_generation)

/// Only active transitions schedule volume updates.
/client/proc/update_ambient_roomtone_fade(generation, reschedule = TRUE)
	if(generation != ambient_roomtone_fade_generation || isnull(ambient_roomtone_fade_started))
		return
	var/progress = clamp((world.time - ambient_roomtone_fade_started) / AMBIENT_ROOMTONE_FADE_DURATION, 0, 1)
	var/new_volume = progress >= 1 ? ambient_roomtone_target_volume : round(ambient_roomtone_fade_from_volume + (ambient_roomtone_target_volume - ambient_roomtone_fade_from_volume) * progress)
	if(current_ambient_sound && current_ambient_volume != new_volume)
		var/sound/volume_update = sound(repeat = TRUE, volume = new_volume, channel = ambient_roomtone_channel)
		volume_update.status = SOUND_UPDATE
		SEND_SOUND(src, volume_update)
		current_ambient_volume = new_volume
	var/other_channel = ambient_roomtone_channel == CHANNEL_ROOMTONE ? CHANNEL_ROOMTONE_FADE : CHANNEL_ROOMTONE
	var/outgoing_volume = round(ambient_roomtone_fade_from_outgoing * (1 - progress))
	if(ambient_roomtone_outgoing_sound && ambient_roomtone_outgoing_volume != outgoing_volume)
		var/sound/volume_update = sound(repeat = TRUE, volume = outgoing_volume, channel = other_channel)
		volume_update.status = SOUND_UPDATE
		SEND_SOUND(src, volume_update)
		ambient_roomtone_outgoing_volume = outgoing_volume
	if(progress >= 1)
		if(ambient_roomtone_outgoing_sound)
			SEND_SOUND(src, sound(null, channel = other_channel))
		ambient_roomtone_outgoing_sound = null
		ambient_roomtone_outgoing_volume = 0
		if(!ambient_roomtone_target_volume)
			SEND_SOUND(src, sound(null, channel = ambient_roomtone_channel))
			current_ambient_sound = null
			current_ambient_volume = 0
		ambient_roomtone_fade_started = null
		ambient_roomtone_fade_timer = null
	else if(reschedule)
		ambient_roomtone_fade_timer = addtimer(CALLBACK(src, PROC_REF(update_ambient_roomtone_fade), generation), AMBIENT_ROOMTONE_FADE_STEP, TIMER_STOPPABLE | TIMER_DELETE_ME)

/client/proc/stop_ambient_roomtone()
	if(ambient_roomtone_fade_timer)
		deltimer(ambient_roomtone_fade_timer)
		ambient_roomtone_fade_timer = null
	ambient_roomtone_fade_generation++
	if(current_ambient_sound || ambient_roomtone_outgoing_sound)
		SEND_SOUND(src, sound(null, channel = CHANNEL_ROOMTONE))
		SEND_SOUND(src, sound(null, channel = CHANNEL_ROOMTONE_FADE))
	current_ambient_sound = null
	current_ambient_volume = 0
	ambient_roomtone_channel = CHANNEL_ROOMTONE
	ambient_roomtone_outgoing_sound = null
	ambient_roomtone_outgoing_volume = 0
	ambient_roomtone_target_volume = 0
	ambient_roomtone_fade_from_volume = 0
	ambient_roomtone_fade_from_outgoing = 0
	ambient_roomtone_fade_started = null

#undef AMBIENT_ROOMTONE_FADE_DURATION
#undef AMBIENT_ROOMTONE_FADE_STEP
