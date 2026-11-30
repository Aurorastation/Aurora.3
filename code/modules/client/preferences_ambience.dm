//
// ASFX Toggles
//

// Random ambience uses CHANNEL_AMBIENCE; forced loops use CHANNEL_AMBIENCE_FORCED.
// Ambient hum uses CHANNEL_BUZZ.
// Vent hum uses CHANNEL_AMBIENT_VENT.
// Music plays on channel 4.

// ASFX Toggles List
GLOBAL_LIST_INIT(sfx_toggles, list(
	/client/proc/toggle_footsteps,
	/client/proc/toggle_asfx_vote,
	/client/proc/toggle_messagesounds,
	/client/proc/toggle_dropsounds,
	/client/proc/toggle_arcadesounds,
	/client/proc/toggle_radiosounds,
	/client/proc/toggle_instrumentsounds,
	/client/proc/toggle_looping_sounds
))

/client/var/has_sfx_verbs = FALSE
// ASFX Tab Toggle
/client/verb/toggle_asfx_tab()
	set name = "Toggle SFX Preferences Tab"
	set category = "Preferences.Sound"
	set desc = "Toggle the SFX preferences tab"

	if(!has_sfx_verbs)
		add_verb(src, GLOB.sfx_toggles)
		has_sfx_verbs = TRUE
	else
		remove_verb(src, GLOB.sfx_toggles)
		has_sfx_verbs = FALSE

// Ambience Toggle
/client/verb/toggle_asfx()
	set name = "Toggle Ambience SFX"
	set category = "Preferences.Sound"
	set desc = "Toggles hearing ambient sound effects"

	prefs.sfx_toggles ^= ASFX_AMBIENCE
	prefs.save_preferences()
	SSambience.remove_ambience_client(src)
	if(prefs.sfx_toggles & ASFX_AMBIENCE)
		to_chat(src, SPAN_INFO("You will now hear ambient sounds."))
	else
		to_chat(src, SPAN_INFO("You will no longer hear ambient sounds."))
		SEND_SOUND(src, sound(null, repeat = 0, wait = 0, volume = 0, channel = CHANNEL_AMBIENCE))
		SEND_SOUND(src, sound(null, repeat = 0, wait = 0, volume = 0, channel = CHANNEL_AMBIENCE_FORCED))
		forced_ambience_playing = FALSE

// Ambient Hum Toggle
/client/verb/toggle_asfx_hum()
	set name = "Toggle Ambient Hum SFX"
	set category = "Preferences.Sound"
	set desc = "Toggles hearing the ambient hum sound effect"

	prefs.sfx_toggles ^= ASFX_HUM
	prefs.save_preferences()
	if(prefs.sfx_toggles & ASFX_HUM)
		to_chat(src, SPAN_INFO("You will now hear the ambient hum sound."))
		if(isliving(mob))
			var/area/current_area = get_area(mob)
			current_area?.update_ambient_buzz(mob)
			current_area?.update_ambient_vent(mob)
	else
		to_chat(src, SPAN_INFO("You will no longer hear the ambient hum sound."))
		stop_ambient_buzz()
		stop_ambient_vent()

/client/proc/stop_ambient_buzz()
	if(current_ambient_sound)
		SEND_SOUND(src, sound(null, channel = CHANNEL_BUZZ))
	current_ambient_sound = null
	current_ambient_volume = null

/client/proc/stop_ambient_vent()
	if(ambient_hum_playing)
		SEND_SOUND(src, sound(null, channel = CHANNEL_AMBIENT_VENT))
	ambient_hum_playing = FALSE
	current_vent_sound = null
	current_vent_volume = null

/client/verb/toggle_sfx_music()
	set name = "Toggle Music SFX"
	set category = "Preferences.Sound"
	set desc = "Toggles hearing music"

	prefs.sfx_toggles ^= ASFX_MUSIC
	prefs.save_preferences()
	SEND_SOUND(src, sound(null, repeat = 0, wait = 0, volume = 0, channel = 4)) // Music plays on channel 4.
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_MUSIC) ? "now" : "no longer"] hear music (such as from jukeboxes)."))

/client/verb/toggle_asfx_console()
	set name = "Toggle Console Ambience SFX"
	set category = "Preferences.Sound"
	set desc = "Toggles hearing ambient sound effects from consoles"

	prefs.sfx_toggles ^= ASFX_CONSOLE_AMBIENCE
	prefs.save_preferences()
	if(prefs.sfx_toggles & ASFX_CONSOLE_AMBIENCE)
		to_chat(src, SPAN_INFO("You will now hear ambient sounds from consoles."))
	else
		to_chat(src, SPAN_INFO("You will no longer hear ambient sounds from consoles."))
//
// SFX Toggles
//

/client/proc/toggle_footsteps()
	set name = "Toggle Footsteps SFX"
	set category = "SFX Preferences"
	set desc = "Toggles hearing footstep sound effects"

	prefs.sfx_toggles ^= ASFX_FOOTSTEPS
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_FOOTSTEPS) ? "now" : "no longer"] hear footstep sounds."))

/client/proc/toggle_asfx_vote()
	set name = "Toggle Vote Alarm SFX"
	set category = "SFX Preferences"
	set desc = "Toggles hearing of the vote alarm"

	prefs.sfx_toggles ^= ASFX_VOTE
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_VOTE) ? "now" : "no longer"] hear the vote alarm."))

/client/proc/toggle_messagesounds()
	set name = "Toggle Message SFX"
	set category = "SFX Preferences"
	set desc = "Toggles the message sounds"

	prefs.sfx_toggles ^= ASFX_VOX
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_VOX) ? "now" : "no longer"] hear chat voices."))

/client/proc/toggle_dropsounds()
	set name = "Toggle Item Dropping SFX"
	set category = "SFX Preferences"
	set desc = "Toggles hearing dropping and throwing sound effects"

	prefs.sfx_toggles ^= ASFX_DROPSOUND
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_DROPSOUND) ? "now" : "no longer"] hear dropping and throwing sounds."))

/client/proc/toggle_arcadesounds()
	set name = "Toggle Arcade SFX"
	set category = "SFX Preferences"
	set desc = "Toggles hearing noises made by arcades"

	prefs.sfx_toggles ^= ASFX_ARCADE
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_ARCADE) ? "now" : "no longer"] hear arcade sounds."))

/client/proc/toggle_radiosounds()
	set name = "Toggle Radio SFX"
	set category = "SFX Preferences"
	set desc = "Toggles hearing noises made by radios"

	prefs.sfx_toggles ^= ASFX_RADIO
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_RADIO) ? "now" : "no longer"] hear radio sounds."))

/client/proc/toggle_instrumentsounds()
	set name = "Toggle Instrument SFX"
	set category = "SFX Preferences"
	set desc = "Toggles hearing noises made by instruments"

	prefs.sfx_toggles ^= ASFX_INSTRUMENT
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("You will [(prefs.sfx_toggles & ASFX_INSTRUMENT) ? "now" : "no longer"] hear instrument sounds."))

/client/proc/toggle_looping_sounds()
	set name = "Set Looping SFX Volume"
	set category = "SFX Preferences"
	set desc = "Sets the volume of looping sound effects"

	var/new_volume = tgui_input_number(src, "Choose looping sound effect volume, 0 to mute", "Looping SFX Volume", prefs.looping_sound_volume, 100, 0, 0, TRUE)
	if(isnull(new_volume))
		return
	prefs.looping_sound_volume = new_volume
	prefs.save_preferences()
	to_chat(src, SPAN_INFO("Looping sound effect volume set to [new_volume]%."))
