/datum/tgui_module/ipc_diagnostic
	var/mob/living/carbon/human/patient

/datum/tgui_module/ipc_diagnostic/New(mob/user, mob/living/carbon/human/target)
	. = ..()
	patient = target

/datum/tgui_module/ipc_diagnostic/Destroy(force)
	patient = null
	return ..()

/datum/tgui_module/ipc_diagnostic/ui_interact(var/mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "DiagnosticsUnit", "Diagnostics Unit", 400, 600)
		ui.open()

/datum/tgui_module/ipc_diagnostic/ui_data(mob/user)
	var/list/data = list()
	data["broken"] = FALSE
	data["has_power_core"] = FALSE
	data["has_endoskeleton"] = FALSE
	data["has_armor"] = FALSE
	data["armor_data"] = list()
	data["missing_organs"] = list()

	if(isipc(patient))
		var/mob/living/carbon/human/ipc = patient
		var/datum/species/machine/machine_species = ipc.species // need to manually set to ipc species because of machine_ui_theme
		var/obj/item/organ/internal/machine/internal_diagnostics/diagnostics = ipc.internal_organs_by_name[BP_DIAGNOSTICS_SUITE]
		if(!istype(diagnostics))
			data["broken"] = TRUE
			data["patient_name"] = ipc.real_name
			data["machine_ui_theme"] = machine_species.machine_ui_theme
			return data

		data["patient_name"] = ipc.real_name
		data["broken"] = diagnostics.is_broken()
		data["integrity"] = diagnostics.get_integrity()
		data["temp"] = round(convert_k2c(ipc.bodytemperature))
		data["machine_ui_theme"] = machine_species.machine_ui_theme

		data["organs"] = list()
		for(var/obj/item/organ/internal/organ in ipc.internal_organs)
			var/list/organ_data = list()

			// Dead components lose telemetry, but remain installed and must be reported.
			if(istype(organ, /obj/item/organ/internal/machine))
				var/obj/item/organ/internal/machine/machine_organ = organ
				if(!machine_organ.diagnostics_suite_visible && (!(machine_organ.status & ORGAN_DEAD) || !initial(machine_organ.diagnostics_suite_visible)))
					continue

				organ_data["destroyed"] = !!(machine_organ.status & ORGAN_DEAD)
				organ_data["wiring_status"] = edit_organ_status(machine_organ.wiring.get_status(), diagnostics)
				organ_data["plating_status"] = edit_organ_status(machine_organ.plating.get_status(), diagnostics)
				organ_data["electronics_status"] = edit_organ_status(machine_organ.electronics.get_status(), diagnostics)
				organ_data["diagnostics_info"] = machine_organ.get_diagnostics_info()

			organ_data["name"] = organ.name
			organ_data["desc"] = organ.desc
			organ_data["damage"] = edit_organ_status(organ.get_damage(), diagnostics)
			organ_data["max_damage"] = organ.max_damage

			data["organs"] += list(organ_data)

		for(var/organ_name in ipc.species.has_organ)
			var/expected_organ_path = ipc.species.has_organ[organ_name]
			if(!locate(expected_organ_path) in ipc.internal_organs)
				data["missing_organs"] += capitalize_first_letters(organ_name)

		data["robolimb_self_repair_cap"] = ROBOLIMB_SELF_REPAIR_CAP
		data["limbs"] = list()
		for(var/obj/item/organ/external/limb in ipc.organs)
			data["limbs"] += list(list(
				"name" = limb.name,
				"brute_damage" = edit_organ_status(LIMB_GET_BRUTE_DAMAGE(limb), diagnostics),
				"burn_damage" = edit_organ_status(LIMB_GET_BURN_DAMAGE(limb), diagnostics),
				"max_damage" = limb.max_damage,
				"foreign_bodies" = get_synthetic_foreign_body_findings(limb)
			))

		var/obj/item/organ/internal/machine/power_core/C = ipc.internal_organs_by_name[BP_CELL]
		if(C)
			data["has_power_core"] = TRUE
			data["charge_percent"] = C.percent()
			data["power_core_integrity"] = edit_organ_status(C.get_integrity(), diagnostics)

		var/datum/component/synthetic_endoskeleton/endoskeleton = ipc.GetComponent(/datum/component/synthetic_endoskeleton)
		if(istype(endoskeleton))
			data["has_endoskeleton"] = TRUE
			data["endoskeleton_damage"] = endoskeleton.damage
			data["endoskeleton_max_damage"] = endoskeleton.max_damage

		var/datum/component/armor/synthetic/synth_armor = ipc.GetComponent(/datum/component/armor/synthetic)
		if(istype(synth_armor))
			data["has_armor"] = TRUE
			var/list/armor_damage = synth_armor.get_visible_damage()
			for(var/key in armor_damage)
				data["armor_data"] += list(list("key" = key, "status" = armor_damage[key]))

	return data

/datum/tgui_module/ipc_diagnostic/cable
	var/obj/item/access_cable/connection
	var/connection_id

/datum/tgui_module/ipc_diagnostic/cable/New(mob/user, mob/living/carbon/human/target, obj/item/access_cable/link)
	. = ..(user, target)
	connection = link
	connection_id = link.chat_connection

/datum/tgui_module/ipc_diagnostic/cable/ui_status(mob/user, datum/ui_state/state)
	if(QDELETED(patient) || QDELETED(connection) || connection.chat_connection != connection_id || connection.get_cable_peer(user) != patient)
		return UI_CLOSE
	var/mob/living/carbon/human/viewer = user
	if(!viewer.has_neural_cable_interface())
		return UI_CLOSE
	if(isipc(patient))
		var/obj/item/organ/internal/machine/access_port/port = patient.internal_organs_by_name[BP_ACCESS_PORT]
		if(!port || port.diagnostics_firewall_enabled())
			return UI_CLOSE
	return ..()

/datum/tgui_module/ipc_diagnostic/cable/ui_close(mob/user)
	qdel(src)

/datum/tgui_module/ipc_diagnostic/cable/ui_data(mob/user)
	if(ui_status(user, GLOB.always_state) == UI_CLOSE)
		return list()
	if(isipc(patient))
		return ..()

	var/list/data = list(
		"patient_name" = patient.real_name,
		"machine_ui_theme" = "hephaestus",
		"diagnostic_mode" = "prosthetic",
		"limbs" = list(),
		"organs" = list()
	)
	var/obj/item/organ/socket = connection.chat_sender == patient ? connection.source : connection.chat_socket
	add_cybernetic_diagnostics(data, patient, socket)
	return data

/proc/get_patient_prosthetics(mob/living/carbon/human/patient)
	var/list/prosthetics = list()
	for(var/zone in patient.organs_by_name)
		var/obj/item/organ/external/prosthetic = patient.organs_by_name[zone]
		if(prosthetic && BP_IS_ROBOTIC(prosthetic))
			prosthetics |= prosthetic
	return prosthetics

/**
 * Returns whether an internal organ has components the Robotics Interface can
 * service. This includes assisted organs, which are also visible to the patient monitor.
 */
/proc/is_mechatronic_internal_organ(obj/item/organ/internal/organ)
	return organ && ((organ.status & (ORGAN_ROBOT | ORGAN_ASSISTED)) || organ.robotic >= ROBOTIC_ASSISTED)

/** A prosthetic socket or service jack exposes the wearer's cybernetic network. */
/proc/add_cybernetic_diagnostics(list/data, mob/living/carbon/human/patient, obj/item/organ/socket)
	data["connected_zone_name"] = socket.name

	var/list/patient_prosthetics = get_patient_prosthetics(patient)
	for(var/obj/item/organ/external/prosthetic as anything in patient_prosthetics)
		data["limbs"] += list(list(
			"name" = prosthetic.name,
			"brute_damage" = LIMB_GET_BRUTE_DAMAGE(prosthetic),
			"burn_damage" = LIMB_GET_BURN_DAMAGE(prosthetic),
			"max_damage" = prosthetic.max_damage,
			"foreign_bodies" = get_synthetic_foreign_body_findings(prosthetic)
		))

	for(var/obj/item/organ/internal/organ in patient.internal_organs)
		var/obj/item/organ/external/parent = patient.get_organ(organ.parent_organ)
		var/organ_is_mechatronic = is_mechatronic_internal_organ(organ)
		if(!parent || (!BP_IS_ROBOTIC(parent) && !organ_is_mechatronic))
			continue
		var/list/organ_data = list(
			"name" = organ.name,
			"parent_organ" = organ.parent_organ,
			"location" = parent.name,
			"desc" = organ.desc,
			"damage" = organ.get_damage(),
			"max_damage" = organ.max_damage
		)
		if(istype(organ, /obj/item/organ/internal/machine))
			var/obj/item/organ/internal/machine/machine_organ = organ
			organ_data["destroyed"] = !!(machine_organ.status & ORGAN_DEAD)
			organ_data["wiring_status"] = machine_organ.wiring.get_status()
			organ_data["plating_status"] = machine_organ.plating.get_status()
			organ_data["electronics_status"] = machine_organ.electronics.get_status()
			organ_data["diagnostics_info"] = machine_organ.get_diagnostics_info()
		data["organs"] += list(organ_data)

/** Mirrors the body scanner's visibility rules for implants and foreign bodies. */
/proc/get_synthetic_foreign_body_findings(obj/item/organ/external/limb)
	var/list/findings = list()
	var/unknown_objects = 0
	var/abnormal_organic_bodies = 0

	for(var/atom/movable/foreign_body in limb.implants)
		if(istype(foreign_body, /obj/item/implant))
			var/obj/item/implant/implant = foreign_body
			if(implant.hidden)
				continue
			if(implant.known)
				findings += "[implant.name] installed"
			else
				unknown_objects++
			continue

		if(istype(foreign_body, /obj/effect/spider))
			abnormal_organic_bodies++
		else
			unknown_objects++

	if(unknown_objects)
		findings += "[unknown_objects] unknown object(s) present"
	if(abnormal_organic_bodies)
		findings += abnormal_organic_bodies > 1 ? "Multiple abnormal organic bodies" : "Abnormal organic body"

	return findings

/**
 * Edits a status number based on the diagnostics unit's status.
 * The more damaged the diagnostics unit, the more errant a reading may be.
 */
/datum/tgui_module/ipc_diagnostic/proc/edit_organ_status(number, obj/item/organ/internal/machine/internal_diagnostics/diagnostics)
	if(!diagnostics)
		// what the hell are we doing here
		return 0

	var/integrity = diagnostics.get_integrity()
	if(integrity > IPC_INTEGRITY_THRESHOLD_LOW)
		return number

	var/variancy = (100 / integrity * rand(1, (100 / integrity * 10)))
	var/sign = prob(variancy) ? pick(1, -1) : 1
	var/random_number = sign * (rand(1, 100 / integrity))

	return number + (sign * rand(1, variancy) + random_number)
