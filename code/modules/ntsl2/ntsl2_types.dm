

/datum/controller/subsystem/processing/ntsl2/proc/new_program_computer(var/buffer_callback)
	var/datum/ntsl2_program/computer/P = new()
	var/res = send_task("new_program", list(type = "Computer"), program = P)
	if(res)
		programs += P
		START_PROCESSING(SSntsl2, P)
		P.buffer_update_callback = buffer_callback
		return P
	qdel(P)
	return FALSE

// Modular computer interpreter
/datum/ntsl2_program/computer
	name = "NTSL2++ interpreter"
	var/buffer = ""
	var/last_buffer_task = 0
	var/datum/callback/buffer_update_callback

/datum/ntsl2_program/computer/proc/handle_topic(var/topic)
	if(!is_ready())
		return FALSE // We are not ready to run code
	if(copytext(topic, 1, 2) == "?")
		var/data = input("", "Enter Data")
		if(!data)
			data = ""
		SSntsl2.send_task("computer/topic", list(id = id, topic = copytext(topic, 2), data = data))
	else
		SSntsl2.send_task("computer/topic", list(id = id, topic = topic))

/datum/ntsl2_program/computer/process()
	if(SSntsl2.is_complete(last_buffer_task) && is_ready())
		last_buffer_task = SSntsl2.send_task("computer/get_buffer", list(id = id), program = src)
