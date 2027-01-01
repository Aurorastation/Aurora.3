/datum/tgui_module/neural_configuration
	var/mob/living/carbon/human/owner

/datum/tgui_module/neural_configuration/New(mob/user, mob/target)
	. = ..()
	if(!isipc(target))
		log_debug("Neural configuration created without IPC target!")
		qdel(src)
	owner = target

/datum/tgui_module/neural_configuration/Destroy(force)
	owner = null
	return ..()

/datum/tgui_module/neural_configuration/ui_interact(var/mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "NeuralConfiguration", "Neural Configuration", 400, 400)
		ui.open()

/datum/tgui_module/neural_configuration/ui_data(mob/user)
	var/list/data = list()
	var/obj/item/organ/internal/machine/posibrain/posibrain = owner.internal_organs_by_name[BP_BRAIN]
	if(istype(posibrain))
		data["neural_coherence"] = posibrain.get_damage()
		data["max_neural_coherence"] = posibrain.max_damage
		data["owner_real_name"] = posibrain.owner.real_name
		data["firewall"] = posibrain.firewall
		data["p2p_communication"] = posibrain.p2p_communication_allowed
		var/obj/item/organ/internal/machine/internal_storage/internal_storage = owner.internal_organs_by_name[BP_INTERNAL_STORAGE]
		if(istype(internal_storage))
			data["internal_storage"] = TRUE
			data["internal_storage_locked"] = internal_storage.locked
			data["internal_storage_panel_open"] = internal_storage.is_panel_open()

		var/obj/item/organ/internal/machine/access_port/port = owner.internal_organs_by_name[BP_ACCESS_PORT]
		if(istype(port) && !port.is_broken())
			data["port"] = TRUE
			if(port.access_cable && istype(port.access_cable.target, /obj/item/organ/internal/machine/access_port))
				var/obj/item/organ/internal/machine/access_port/other_port = port.access_cable.target
				if(isipc(other_port.owner))
					var/mob/living/carbon/human/connected_ipc = other_port.owner
					data["port_connected"] = connected_ipc.real_name
					if(port.access_cable.get_cable_peer(owner) == connected_ipc)
						data["port_can_communicate"] = TRUE

	return data

/datum/tgui_module/neural_configuration/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	switch(action)
		if("toggle_firewall")
			var/obj/item/organ/internal/machine/posibrain/posibrain = owner.internal_organs_by_name[BP_BRAIN]
			if(istype(posibrain))
				posibrain.toggle_firewall()
				. = TRUE

		if("toggle_p2p")
			var/obj/item/organ/internal/machine/posibrain/posibrain = owner.internal_organs_by_name[BP_BRAIN]
			if(istype(posibrain))
				posibrain.toggle_p2p()
				. = TRUE

		if("toggle_internal_storage")
			var/obj/item/organ/internal/machine/internal_storage/internal_storage = owner.internal_organs_by_name[BP_INTERNAL_STORAGE]
			if(istype(internal_storage))
				. = internal_storage.toggle_lock(ui.user)

		if("talk_p2p")
			if(ui.user != owner)
				return
			var/obj/item/organ/internal/machine/access_port/port = owner.internal_organs_by_name[BP_ACCESS_PORT]
			var/obj/item/access_cable/connection = port?.access_cable
			if(isipc(connection?.get_cable_peer(owner)))
				. = connection.send_peer_message(owner)

	if(.)
		sound_to(owner, 'sound/effects/neural_config.ogg')
