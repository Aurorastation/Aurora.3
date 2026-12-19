#define WEATHER_RADIO_CHANNEL "Shortband Weather Broadcast"

/obj/item/lore_radio
	name = "analog radio"
	desc = "A portable radio capable of receiving radio waves from nearby space systems."
	icon = 'icons/obj/radio.dmi'
	icon_state = "radio"
	w_class = WEIGHT_CLASS_SMALL

	var/receiving = FALSE
	var/current_station = null
	var/starts_on = FALSE //so you can map it and have it broadcast without anyone turning it on
	/// Low volume limits speech and overhead messages to one tile.
	var/low_volume = FALSE

/obj/item/lore_radio/Initialize()
	. = ..()
	if(!current_station)
		var/list/possible_stations = get_possible_stations()
		current_station = pick(possible_stations)
	if(starts_on)
		toggle_receiving()
	RegisterSignal(SSdcs, COMSIG_GLOB_LORE_RADIO_BROADCAST, PROC_REF(relay_lore_radio))

/obj/item/lore_radio/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Alt-click to turn it on and off."
	. += "Ctrl-click to switch between normal and low volume."

/obj/item/lore_radio/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "\The [src] is turned [receiving ? "on" : "off"]."
	if(current_station)
		. += "\The [src] is listening to \the [current_station] radio station."
	. += "Its volume is set to [low_volume ? "low" : "normal"]."

/obj/item/lore_radio/attack_self(var/mob/user)
	var/list/possible_stations = get_possible_stations()
	var/picked_station = tgui_input_list(user, "Select the radio frequency:", "Radio Station Selection", possible_stations, current_station)
	if(picked_station)
		current_station = picked_station
		if(!receiving)
			toggle_receiving(user)

/obj/item/lore_radio/AltClick(var/mob/user)
	toggle_receiving(user)

/obj/item/lore_radio/CtrlClick(mob/user)
	if(Adjacent(user))
		low_volume = !low_volume
		user.visible_message("<b>[visual_actor(user)]</b> turns \the [src]'s volume [low_volume ? "down" : "up"].", SPAN_NOTICE("You turn \the [src]'s volume [low_volume ? "down" : "up"]."), vision_distance = 3)
		return

/obj/item/lore_radio/proc/get_possible_stations()
	var/list/possible_stations = list(WEATHER_RADIO_CHANNEL)
	if(SSatlas.current_sector?.lore_radio_stations)
		possible_stations += SSatlas.current_sector.lore_radio_stations
	return possible_stations

/obj/item/lore_radio/proc/toggle_receiving(var/mob/user)
	if(!receiving)
		receiving = TRUE
		if(user)
			user.visible_message("<b>[visual_actor(user)]</b> flicks \the [src] on.", SPAN_NOTICE("You flick \the [src] on."), vision_distance = 3)
		RegisterSignal(SSdcs, COMSIG_GLOB_Z_WEATHER_BROADCAST, PROC_REF(relay_weather_broadcast))
	else
		receiving = FALSE
		if(user)
			user.visible_message("<b>[visual_actor(user)]</b> flicks \the [src] off.", SPAN_NOTICE("You flick \the [src] off."), vision_distance = 3)
		UnregisterSignal(SSdcs, COMSIG_GLOB_Z_WEATHER_BROADCAST, PROC_REF(relay_weather_broadcast))

/obj/item/lore_radio/proc/relay_lore_radio(var/datum/source, var/radio_station, var/radio_message, var/datum/language/language)
	SIGNAL_HANDLER

	if(!receiving || radio_station != current_station)
		return

	if(radio_message)
		say_broadcast(radio_message, language)
	else
		audible_message(SPAN_LORE_RADIO("The [SPAN_BOLD("[name]")] only emits white noise..."), hearing_distance = low_volume ? 1 : world.view)

/// Station messages carry their language per broadcast; weather and untagged lines use the default.
/obj/item/lore_radio/proc/say_broadcast(message, datum/language/language)
	speech_language = language ? language.name : initial(speech_language)
	return say(message, message_mods = list(SAY_MOD_VERB = "transmits", MODE_RELAY = TRUE, SAY_MOD_LONG_SPEECH = TRUE), whisper = low_volume, message_range = low_volume ? 1 : world.view, spans = list("lore-radio"), sanitize = FALSE)

/// Listens to when a weather change on this Z-level is broadcasted from a configured weather reader (survey probe), and reads it aloud
/obj/item/lore_radio/proc/relay_weather_broadcast(var/datum/source, var/z_level, var/singleton/state_transition/weather/weather_transition, var/time_to_transition, var/broadcast_message)
	SIGNAL_HANDLER

	if(!receiving || current_station != WEATHER_RADIO_CHANNEL)
		return

	var/turf/current_turf = get_turf(src)
	var/list/connected_z_levels = GetConnectedZlevels(current_turf.z)
	if(!(z_level in connected_z_levels))
		return

	say_broadcast(broadcast_message)

#undef WEATHER_RADIO_CHANNEL
