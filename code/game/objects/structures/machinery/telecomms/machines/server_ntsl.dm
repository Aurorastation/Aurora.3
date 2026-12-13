GLOBAL_LIST_INIT(ntsl_channels, list(
	"common" = PUB_FREQ,
	"science" = SCI_FREQ,
	"command" = COMM_FREQ,
	"medical" = MED_FREQ,
	"engineering" = ENG_FREQ,
	"security" = SEC_FREQ,
	"supply" = SUP_FREQ,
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
		var/list/result = call_ntsl("ntsl_compile_v3", source)
		if(!result?["ok"])
			return result?["error"] || "The loaded rust-g library does not support NTSL."
	else
		autoruncode = FALSE

	rawcode = source
	ntsl_revision++
	ntsl_error = null
	return null

/obj/structure/machinery/telecomms/server/proc/call_ntsl(entry, source, request)
	try
		var/result = RUSTG_CALL(RUST_G, entry)(source, request)
		if(istext(result) && length(result))
			return json_decode(result)
	catch
		return null

/obj/structure/machinery/telecomms/server/proc/evaluate_ntsl(datum/signal/subspace/vocal/signal, source = rawcode)
	var/request = json_encode(list(
		"signal" = ntsl_signal_data(signal),
		"channels" = GLOB.ntsl_channels,
		"languages" = GLOB.ntsl_languages,
		"memory" = ntsl_memory,
	))
	return call_ntsl("ntsl_run_v3", source, request)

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
	signal.frequency = ntsl_frequency(output["freq"], signal.frequency)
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
	var/frequency = ntsl_frequency(broadcast["freq"], PUB_FREQ)
	var/datum/signal/subspace/vocal/transmission = new(src, frequency, WEAKREF(src), language, message, "states")
	transmission.data["name"] = html_encode(broadcast["source"] || uppertext(id))
	transmission.data["realname"] = transmission.data["name"]
	transmission.data["job"] = html_encode(broadcast["job"])
	transmission.data["compression"] = 0
	finish_receive_information(transmission)

/obj/structure/machinery/telecomms/server/proc/ntsl_frequency(frequency, fallback)
	if(!isnum(frequency))
		return fallback
	if(frequency >= RADIO_LOW_FREQ / 10 && frequency <= RADIO_HIGH_FREQ / 10)
		frequency *= 10
	frequency = round(frequency + 0.5)
	if(frequency < RADIO_LOW_FREQ || frequency > RADIO_HIGH_FREQ || !(frequency % 2))
		return fallback
	return frequency
