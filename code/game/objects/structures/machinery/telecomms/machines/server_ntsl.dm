GLOBAL_LIST_INIT(ntsl_channels, list(
	"common" = PUB_FREQ,
	"science" = SCI_FREQ,
	"command" = COMM_FREQ,
	"medical" = MED_FREQ,
	"engineering" = ENG_FREQ,
	"security" = SEC_FREQ,
	"supply" = SUP_FREQ,
	"service" = SRV_FREQ,
))

GLOBAL_LIST_INIT(ntsl_languages, list(
	"basic" = LANGUAGE_TCB,
	"sol" = LANGUAGE_SOL_COMMON,
	"trade" = LANGUAGE_TRADEBAND,
	"gutter" = LANGUAGE_GUTTER,
	"maas" = LANGUAGE_SIIK_MAAS,
	"yassa" = LANGUAGE_YA_SSA,
	"delvahii" = LANGUAGE_DELVAHII,
	"dionaea" = LANGUAGE_ROOTSONG,
	"unathi" = LANGUAGE_UNATHI,
	"skrell" = LANGUAGE_SKRELLIAN,
	"vaurca" = LANGUAGE_VAURCA,
	"machine" = LANGUAGE_EAL,
))

/obj/structure/machinery/telecomms/server/proc/set_ntsl_code(source)
	if(!istext(source) || length(source) > NTSL_MAX_SOURCE)
		return "Invalid NTSL script."
	if(length(source))
		var/list/result
		try
			result = json_decode(bapi_ntsl_compile(source))
		catch
			return "The local BAPI library does not support NTSL."
		if(!result?["ok"])
			return result?["error"] || "The local BAPI library does not support NTSL."
	else
		autoruncode = FALSE

	rawcode = source
	ntsl_revision++
	ntsl_error = null
	return null

/obj/structure/machinery/telecomms/server/proc/evaluate_ntsl(datum/signal/subspace/vocal/signal, source = rawcode)
	if(!ntsl_frequency(signal.frequency))
		return list("ok" = FALSE, "error" = "This frequency is unavailable to scripts.")
	var/list/input_signal = ntsl_signal_data(signal)
	var/request = json_encode(list(
		"signal" = input_signal,
		"channels" = GLOB.ntsl_channels,
		"languages" = GLOB.ntsl_languages,
		"memory" = ntsl_memory,
	))
	var/list/result
	try
		result = json_decode(bapi_ntsl_run(source, request))
	catch
		return null
	if(!result?["ok"])
		return result

	// Validate the complete batch before committing any memory or radio changes.
	var/error = validate_ntsl_output(result["signal"], input_signal)
	if(error)
		return list("ok" = FALSE, "error" = error)
	for(var/list/broadcast as anything in result["broadcasts"])
		error = validate_ntsl_output(broadcast)
		if(error)
			return list("ok" = FALSE, "error" = error)
	return result

/obj/structure/machinery/telecomms/server/proc/validate_ntsl_output(list/output, list/original)
	// Zero represents an omitted broadcast frequency in the BAPI response.
	if(!original && output["freq"] == 0)
		output["freq"] = PUB_FREQ
	output["freq"] = ntsl_frequency(output["freq"])
	if(!output["freq"])
		return "Choose a public frequency or a channel listed in the script reference."
	for(var/field in list("source", "job"))
		if(original && output[field] == original[field])
			continue
		if(!istext(output[field]) || length_char(output[field]) > MAX_NAME_LEN || findtext(output[field], "\n") || findtext(output[field], ascii2text(13)))
			return "The [field] must be a single line of up to [MAX_NAME_LEN] characters."
	return null

/obj/structure/machinery/telecomms/server/proc/ntsl_signal_data(datum/signal/subspace/vocal/signal)
	return list(
		"content" = html_decode(signal.data["message"]),
		"freq" = signal.frequency,
		"source" = html_decode(signal.data["name"] || ""),
		"job" = html_decode(signal.data["job"] || ""),
		"language" = signal.language?.name || LANGUAGE_TCB,
		"pass" = !signal.data["reject"],
	)

/obj/structure/machinery/telecomms/server/proc/run_ntsl(datum/signal/subspace/vocal/signal)
	var/list/result = evaluate_ntsl(signal)
	if(!result?["ok"])
		ntsl_error = result?["error"] || "The NTSL interpreter is unavailable."
		return

	ntsl_error = null
	ntsl_memory = result["memory"]
	var/list/signal_data = ntsl_signal_data(signal)
	var/list/output = result["signal"]
	if(output["content"] != signal_data["content"])
		signal.data["message"] = html_encode(output["content"])
	if(output["source"] != signal_data["source"])
		signal.data["name"] = html_encode(output["source"])
		signal.data["realname"] = signal.data["name"]
	if(output["job"] != signal_data["job"])
		signal.data["job"] = html_encode(output["job"])
	if(output["language"] != signal_data["language"])
		var/datum/language/new_language = GLOB.all_languages[output["language"]]
		if(new_language && (new_language.flags & TCOMSSIM))
			signal.language = new_language
			signal.data["language"] = new_language
			// Rebuild the radio message so its segments use the new language.
			signal.say_message = null
	signal.frequency = output["freq"]
	signal.data["reject"] = !output["pass"] || !length(signal.data["message"])
	if(signal.data["reject"])
		// The original signal can still be held by a radio waiting to fall back to local broadcast.
		var/datum/signal/subspace/current = signal
		while(current)
			current.data["reject"] = TRUE
			current = current.original

	for(var/list/broadcast as anything in result["broadcasts"])
		ntsl_broadcast(broadcast)

/obj/structure/machinery/telecomms/server/proc/ntsl_broadcast(list/broadcast)
	var/datum/language/language = GLOB.all_languages[broadcast["language"]]
	if(!language || !(language.flags & TCOMSSIM))
		language = GLOB.all_languages[LANGUAGE_TCB]
	var/message = html_encode(broadcast["content"] || "*beep*")
	var/frequency = broadcast["freq"]
	var/datum/signal/subspace/vocal/transmission = new(src, frequency, WEAKREF(src), language, message, "states")
	transmission.data["name"] = html_encode(broadcast["source"] || copytext_char(uppertext(id), 1, MAX_NAME_LEN + 1))
	transmission.data["realname"] = transmission.data["name"]
	transmission.data["job"] = html_encode(broadcast["job"])
	transmission.data["compression"] = 0
	finish_receive_information(transmission)

/// Accept both 1459 and 145.9 MHz. Only public frequencies and the named station channels are scriptable.
/obj/structure/machinery/telecomms/server/proc/ntsl_frequency(frequency)
	if(!isnum(frequency))
		return null
	if(frequency >= RADIO_LOW_FREQ / 10 && frequency <= RADIO_HIGH_FREQ / 10)
		frequency = round(frequency * 10 + 0.5)
	if(frequency != round(frequency) || !(frequency % 2))
		return null
	if(frequency >= PUBLIC_LOW_FREQ && frequency <= PUBLIC_HIGH_FREQ)
		return frequency
	for(var/channel in GLOB.ntsl_channels)
		if(frequency == GLOB.ntsl_channels[channel])
			return frequency
	return null

/obj/structure/machinery/telecomms/server/proc/ntsl_test_frequencies()
	if(!length(freq_listening))
		return list(PUB_FREQ)
	var/list/frequencies = list()
	for(var/frequency in freq_listening)
		if(ntsl_frequency(frequency))
			frequencies += frequency
	return frequencies
