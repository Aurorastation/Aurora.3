/datum/lore_radio_broadcast
	var/message
	var/datum/language/language

/datum/lore_radio_broadcast/New(message, datum/language/language)
	. = ..()
	src.message = message
	src.language = language

/// Parses an optional [LANGUAGE=Language Name] prefix and applies lore radio text markup.
/proc/parse_lore_radio_broadcast(message)
	var/datum/language/language
	var/static/language_prefix = "\[LANGUAGE="
	var/language_prefix_end = length(language_prefix) + 1
	if(copytext(message, 1, language_prefix_end) == language_prefix)
		var/language_tag_end = findtext(message, "\]", language_prefix_end)
		if(language_tag_end)
			var/language_name = copytext(message, language_prefix_end, language_tag_end)
			language = GLOB.all_languages[language_name]
			if(language)
				message = trim_left(copytext(message, language_tag_end + 1))
			else
				log_error("Lore radio broadcast specifies unknown language '[language_name]': [message]")

	var/regex/italics_regex = regex("/(.*?)/")
	message = replacetext(message, italics_regex, "<i>$1</i>")
	if(findtext(message, "\[RANDOMNOTE\]"))
		message = replacetext(message, "\[RANDOMNOTE\]", " [pick("\u2669", "\u266A", "\u266B")] ")
		while(findtext(message, "  "))
			message = replacetext(message, "  ", " ")
		message = trim(message)

	return new /datum/lore_radio_broadcast(message, language)

/datum/random_radio_transmission
	var/speaker
	var/message
	var/datum/language/language
	var/frequency
	var/say_verb

/datum/random_radio_transmission/New(speaker = "Unknown", message, datum/language/language = GLOB.all_languages[LANGUAGE_TCB], frequency = "Hailing", say_verb = "transmits")
	. = ..()

	if(speaker)
		src.speaker = speaker
	if(language)
		src.language = language
	if(frequency)
		src.frequency = frequency
	if(say_verb)
		src.say_verb = say_verb

	src.message = message

// this is uggo af & repetitive
/proc/parse_random_radio_transmission(message)
	var/datum/language/language
	var/static/language_tag = "\[LANGUAGE="
	var/language_tag_start = findtext(message, language_tag)
	if(language_tag_start)
		var/language_name_start = language_tag_start + length(language_tag)
		var/language_tag_end = findtext(message, "\]", language_name_start)

		if(language_tag_end)
			var/language_name = copytext(message, language_name_start, language_tag_end)
			language = GLOB.all_languages[language_name]
			if(language)
				message = trim_left(copytext(message, 1, language_tag_start) + copytext(message, language_tag_end + 1))
			else
				log_error("Random radio transmission specifies unknown language '[language_name]': [message]")

	var/speaker
	var/static/name_tag = "\[SPEAKER="
	var/name_tag_start = findtext(message, name_tag)
	if(name_tag_start)
		var/name_name_start = name_tag_start + length(name_tag)
		var/name_tag_end = findtext(message, "\]", name_name_start)

		if(name_tag_end)
			var/speaker_name = copytext(message, name_name_start, name_tag_end)
			speaker = speaker_name
			if(speaker)
				message = trim_left(copytext(message, 1, name_tag_start) + copytext(message, name_tag_end + 1))

	if(findtext(message, "\[SPEAKER_RANDOM\]"))
		message = replacetext(message, "\[SPEAKER_RANDOM\]", " ")
		while(findtext(message, "  "))
			message = replacetext(message, "  ", " ")
		message = trim(message)
		speaker = "[pick(GLOB.first_names)+pick(GLOB.last_names)]"

	var/frequency
	var/static/frequency_tag = "\[FREQUENCY="
	var/frequency_tag_start = findtext(message, frequency_tag)
	if(frequency_tag_start)
		var/frequency_name_start = frequency_tag_start + length(frequency_tag)
		var/frequency_tag_end = findtext(message, "\]", frequency_name_start)

		if(frequency_tag_end)
			var/frequency_name = copytext(message, frequency_name_start, frequency_tag_end)
			frequency = frequency_name
			if(frequency)
				message = trim_left(copytext(message, 1, frequency_tag_start) + copytext(message, frequency_tag_end + 1))

	var/say_verb
	var/static/verb_tag = "\[VERB="
	var/verb_tag_start = findtext(message, verb_tag)
	if(verb_tag_start)
		var/verb_name_start = verb_tag_start + length(verb_tag)
		var/verb_tag_end = findtext(message, "\]", verb_name_start)

		if(verb_tag_end)
			var/verb_name = copytext(message, verb_name_start, verb_tag_end)
			say_verb = verb_name
			if(say_verb)
				message = trim_left(copytext(message, 1, verb_tag_start) + copytext(message, verb_tag_end + 1))

	var/regex/italics_regex = regex("/(.*?)/")
	message = replacetext(message, italics_regex, "<i>$1</i>")
	if(findtext(message, "\[RANDOMNOTE\]"))
		message = replacetext(message, "\[RANDOMNOTE\]", " [pick("\u2669", "\u266A", "\u266B")] ")
		while(findtext(message, "  "))
			message = replacetext(message, "  ", " ")
		message = trim(message)

	if(findtext(message, "\[VESSELNAME\]"))
		message = replacetext(message, "\[VESSELNAME\]", "[pick(GLOB.vessel_names)]")
		while(findtext(message, "  "))
			message = replacetext(message, "  ", " ")
		message = trim(message)

	if(findtext(message, "\[EXONAME_RANDOM\]"))
		message = replacetext(message, "\[EXONAME_RANDOM\]", "[pick(GLOB.last_names)+pick(GLOB.greek_letters)]")
		while(findtext(message, "  "))
			message = replacetext(message, "  ", " ")
		message = trim(message)

	return new /datum/random_radio_transmission(speaker, message, language, frequency)
