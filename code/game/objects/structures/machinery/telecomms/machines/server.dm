/*
	The server logs all traffic and signal data. Once it records the signal, it sends
	it to the subspace broadcaster.

	Store a maximum of 400 logs and then deletes them.
*/

// Simple log entry datum

/datum/comm_log_entry
	var/input_type = "Speech File"
	var/name = "data packet (#)"
	var/parameters = list()

/obj/structure/machinery/telecomms/server
	name = "telecommunication server"
	icon_state = "comm_server"
	desc = "A machine used to store data and network statistics."
	telecomms_type = /obj/structure/machinery/telecomms/server
	density = TRUE
	anchored = TRUE
	idle_power_usage = 300 // WATTS
	active_power_usage = 1 KILO WATTS
	circuitboard = "/obj/item/circuitboard/telecomms/server"
	var/list/log_entries = list()
	var/totaltraffic = 0 // gigabytes (if > 1024, divide by 1024 -> terrabytes)

	/// Compiled NTSL source, also retained for editing.
	var/rawcode = ""
	var/autoruncode = FALSE
	var/ntsl_revision = 0
	var/ntsl_memory = "{}"
	var/ntsl_error

/obj/structure/machinery/telecomms/server/receive_information(datum/signal/subspace/vocal/signal, obj/structure/machinery/telecomms/machine_from)
	// can't log non-vocal signals
	if(!istype(signal) || !signal.data["message"] || !is_freq_listening(signal))
		return

	if(traffic > 0)
		totaltraffic += traffic

	// Delete particularly old logs
	if (log_entries.len >= 400)
		log_entries.Cut(1, 2)

	var/datum/comm_log_entry/log = new
	var/atom/movable/speaker = signal.speaker.resolve()

	if(!istype(speaker))
		return

	log.parameters["name"] = signal.data["name"]
	log.parameters["job"] = signal.data["job"]
	log.parameters["message"] = signal.data["message"]
	log.parameters["language"] = signal.language || GLOB.all_languages[LANGUAGE_TCB]

	var/race = "Unidentifiable"
	if(ishuman(speaker) || isbrain(speaker))
		race = "Sapient Species"
	else if((ismob(speaker) && astype(speaker, /mob).isMonkey()))
		race = "Monkey"
	else if(issilicon(speaker) || isobj(speaker))
		race = "Machinery"
	else if(isslime(speaker))
		race = "Slime"
	else if(isanimal(speaker))
		race = "Domestic Animal"
	else if(istype(speaker, /mob/living/announcer))
		race = "Announcement"

	log.parameters["race"] = race

	// If the signal is still compressed, make the log entry gibberish
	var/compression = signal.data["compression"]
	if (compression > 0)
		log.input_type = "Corrupt File"
		log.parameters["name"] = Gibberish(signal.data["name"], compression + 50)
		log.parameters["job"] = Gibberish(signal.data["job"], compression + 50)
		log.parameters["message"] = Gibberish(signal.data["message"], compression + 50)

	// Give the log a name and store it
	var/identifier = num2text ( rand(-1000, 1000) + world.time )
	log.name = "data packet ([md5(identifier)])"
	log_entries.Add(log)

	if(autoruncode && length(rawcode) && ntsl_frequency(signal.frequency))
		run_ntsl(signal)

	finish_receive_information(signal)

/obj/structure/machinery/telecomms/server/proc/finish_receive_information(datum/signal/signal)
	var/can_send = relay_information(signal, /obj/structure/machinery/telecomms/hub)
	if(!can_send)
		relay_information(signal, /obj/structure/machinery/telecomms/broadcaster)
