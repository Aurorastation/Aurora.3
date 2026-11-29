/obj/item/memorywiper
	name = "portable memory wiper"
	desc = "Inset into a sturdy pelican case, this computer holds the software and a retractable cable necessary to wipe the memories of an IPC or a standalone positronic brain."
	icon = 'icons/obj/memorywiper.dmi'
	icon_state = "portable_memorywiper"
	item_state = "portable_memorywiper"
	anchored = FALSE
	drop_sound = 'sound/items/drop/backpack.ogg'
	pickup_sound = 'sound/items/pickup/backpack.ogg'
	var/atom/movable/attached
	/// The consciousness being wiped, which may be inside a standalone positronic brain.
	var/mob/living/wipe_subject
	var/obj/item/memorywiper_cable/cable
	var/datum/beam/cable_beam
	var/wiping = FALSE
	var/wipe_timer
	var/wipe_start_time = 0
	var/wipe_duration = 0
	/// Invalidates confirmations if the cable or operation changes while a prompt is open.
	var/operation_id = 0
	var/status = "Ready. Extend the cable to connect an IPC or positronic brain."

/obj/item/memorywiper/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Set the case down and Alt-click it to open or close it. Click the open case to access its controls."
	. += "Use Extend Cable in the interface to retrieve its connector, then use the connector on an adjacent IPC or standalone positronic brain. Use it in-hand to connect yourself."
	. += "A completed wipe removes the target's memories for roleplay purposes, retaining base programming and databases. The target may stay or ghost without being able to re-enter their body."

/obj/item/memorywiper/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(anchored)
		. += "The case is open. [status]"
		if(attached)
			. += "The cable is connected to [attached]."
	else
		. += "The case is closed."

/obj/item/memorywiper/Destroy()
	retract_cable()
	return ..()

/obj/item/memorywiper/AltClick(mob/user)
	if(use_check_and_message(user))
		return
	if(!isturf(loc))
		to_chat(user, SPAN_NOTICE("\The [src] has to be on a stable surface first!"))
		return
	anchored = !anchored
	if(!anchored)
		retract_cable()
	playsound(loc, 'sound/items/storage/briefcase.ogg', 50, TRUE, -5)
	update_icon()
	SStgui.update_uis(src)

/obj/item/memorywiper/update_icon()
	ClearOverlays()
	if(anchored)
		icon_state = "[initial(icon_state)]_opened"
		if(cable)
			AddOverlays("wireout")
		if(wiping)
			AddOverlays("screen")
	else
		icon_state = initial(icon_state)

/obj/item/memorywiper/attack_hand(mob/user)
	if(anchored)
		ui_interact(user)
		return
	return ..()

/obj/item/memorywiper/ui_interact(mob/user, datum/tgui/ui)
	if(!anchored || !isturf(loc) || use_check_and_message(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MemoryWiper", "Portable Memory Wiper", 480, 570)
		ui.open()

/obj/item/memorywiper/ui_status(mob/user, datum/ui_state/state)
	if(!anchored || !isturf(loc))
		return UI_CLOSE
	return ..()

/obj/item/memorywiper/ui_state(mob/user)
	return GLOB.physical_state

/obj/item/memorywiper/ui_data(mob/user)
	var/list/data = list(
		"cable_extended" = !isnull(cable),
		"connected" = !QDELETED(attached),
		"target_name" = attached?.name,
		"target_is_posibrain" = istype(attached, /obj/item/mmi/digital/posibrain),
		"tag" = null,
		"wiping" = wiping,
		"status" = status,
		"progress" = wiping ? clamp((world.time - wipe_start_time) / wipe_duration, 0, 1) : 0,
		"remaining" = wiping ? max(0, round((wipe_start_time + wipe_duration - world.time) / 10, 0.1)) : 0
	)
	if(!QDELETED(attached) && isipc(attached))
		var/mob/living/carbon/human/ipc = attached
		var/obj/item/organ/internal/machine/ipc_tag/tag = ipc.internal_organs_by_name[BP_IPCTAG]
		if(tag)
			data["tag"] = list(
				"name" = capitalize_first_letters(tag.name),
				"serial_number" = tag.serial_number,
				"ownership" = tag.ownership_info,
				"citizenship" = tag.citizenship_info
			)
	return data

/obj/item/memorywiper/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!anchored || !isturf(loc) || use_check_and_message(usr))
		return
	switch(action)
		if("extend")
			extend_cable(usr)
		if("retract")
			retract_cable()
		if("abort")
			if(wiping)
				abort_wipe()
		if("wipe")
			if(wiping || !connection_valid())
				return
			var/atom/movable/target = attached
			var/mob/living/subject = get_target_mob(target)
			var/current_operation = operation_id
			var/choice = tgui_alert(usr, "Wipe [target]'s memories? They will retain only their base programming and databases, and may choose to ghost. The procedure takes 20-40 seconds and can be aborted before completion.", "Confirm Memory Wipe", list("Wipe Memories", "Cancel"))
			if(choice != "Wipe Memories" || QDELETED(src) || use_check(usr) || CanUseTopic(usr, state) != STATUS_INTERACTIVE)
				return
			if(current_operation != operation_id || attached != target || wiping || !connection_valid() || get_target_mob(target) != subject)
				return
			start_wipe(usr)
		else
			return
	return TRUE

/obj/item/memorywiper/proc/extend_cable(mob/user)
	if(cable || !anchored || !isturf(loc) || use_check(user))
		return
	if(user.get_active_hand())
		to_chat(user, SPAN_WARNING("You need an empty active hand to retrieve the connector."))
		return
	cable = new(src)
	cable.device = src
	if(!user.put_in_active_hand(cable))
		retract_cable()
		return
	operation_id++
	status = "Cable extended. Use the connector on an adjacent IPC or positronic brain."
	// Held connectors have zero map coordinates; resolve the beam endpoints through their turfs.
	cable_beam = Beam(cable, "cable", 'icons/effects/beam.dmi', -1, 2, beam_datum_type = /datum/beam/held)
	START_PROCESSING(SSprocessing, src)
	playsound(loc, 'sound/machines/id_swipe.ogg', 25, TRUE)
	update_icon()

/obj/item/memorywiper/proc/retract_cable()
	var/had_cable = !isnull(cable)
	unplug()
	if(cable)
		cable.device = null
		QDEL_NULL(cable)
	if(had_cable)
		playsound(loc, 'sound/machines/id_swipe.ogg', 25, TRUE)
	STOP_PROCESSING(SSprocessing, src)
	update_icon()
	SStgui.update_uis(src)

/obj/item/memorywiper/proc/connection_valid()
	if(!anchored || !isturf(loc) || QDELETED(cable) || QDELETED(attached))
		return FALSE
	if(!target_accessible(attached) || !Adjacent(attached))
		return FALSE
	return !wiping || get_target_mob(attached) == wipe_subject

/// Resolve the player separately from the physical cable endpoint.
/obj/item/memorywiper/proc/get_target_mob(atom/movable/target)
	if(QDELETED(target))
		return
	if(isipc(target))
		return target
	if(istype(target, /obj/item/mmi/digital/posibrain))
		var/obj/item/mmi/digital/posibrain/brain = target
		if(!QDELETED(brain.brainmob))
			return brain.brainmob

/// Brains inside a chassis, organ, or storage container cannot be connected directly.
/obj/item/memorywiper/proc/target_accessible(atom/movable/target)
	if(!get_target_mob(target))
		return FALSE
	if(isturf(target.loc))
		return TRUE
	if(istype(target, /obj/item/mmi/digital/posibrain) && ismob(target.loc))
		var/mob/holder = target.loc
		return isturf(holder.loc) && (holder.get_active_hand() == target || holder.get_inactive_hand() == target)
	return FALSE

/// Also used during the delayed connection, so closing/reopening the case cannot revive an old attempt.
/obj/item/memorywiper/proc/can_connect(mob/user, atom/movable/target, obj/item/memorywiper_cable/connector)
	if(!anchored || !isturf(loc) || attached || QDELETED(connector) || cable != connector || QDELETED(user))
		return FALSE
	if(connector.loc != user || (user.get_active_hand() != connector && user.get_inactive_hand() != connector) || use_check(user))
		return FALSE
	return target_accessible(target) && Adjacent(target) && user.Adjacent(target)

/obj/item/memorywiper/proc/plug(mob/user, atom/movable/target, obj/item/memorywiper_cable/connector)
	if(!can_connect(user, target, connector))
		to_chat(user, SPAN_WARNING("Hold the extended connector next to an open case and an IPC or standalone positronic brain within cable reach."))
		return
	if(target != user)
		user.visible_message(SPAN_NOTICE("[user] begins connecting \the [src]'s cable to [target]."), SPAN_NOTICE("You begin connecting the cable to [target]."))
		if(!do_after(user, 5 SECONDS, target, extra_checks = CALLBACK(src, PROC_REF(can_connect), user, target, connector)))
			return
	if(!can_connect(user, target, connector))
		return
	if(!user.drop_from_inventory(connector, src))
		return
	attached = target
	operation_id++
	status = "Target connected. Ready to wipe."
	QDEL_NULL(cable_beam)
	cable_beam = Beam(attached, "cable", 'icons/effects/beam.dmi', -1, 2, beam_datum_type = /datum/beam/held)
	playsound(loc, 'sound/weapons/click.ogg', 25, TRUE)
	user.visible_message(SPAN_NOTICE("[user] connects \the [src]'s cable to [target]."), SPAN_NOTICE("You connect the cable to [target]."))
	update_icon()
	SStgui.update_uis(src)

/obj/item/memorywiper/proc/start_wipe(mob/user)
	if(wiping || !connection_valid() || use_check(user))
		return
	wipe_subject = get_target_mob(attached)
	wiping = TRUE
	operation_id++
	wipe_duration = rand(20 SECONDS, 40 SECONDS)
	wipe_start_time = world.time
	wipe_timer = addtimer(CALLBACK(src, PROC_REF(memorywipe), attached, wipe_subject, operation_id), wipe_duration, TIMER_STOPPABLE)
	status = "Memory wipe in progress."
	admin_attack_log(user, wipe_subject, "Started a memory wipe using \the [src.name]", "Was subjected to a memory wipe using \the [src.name]", "started a memory wipe using \the [src.name] on")
	to_chat(user, SPAN_NOTICE("You initialize the memory wipe protocols. This procedure will take 20-40 seconds."))
	to_chat(wipe_subject, SPAN_WARNING("The computer hums to life and you feel your memories bleed away into nothingness."))
	playsound(loc, SFX_KEYBOARD, 30, TRUE)
	update_icon()

/obj/item/memorywiper/proc/abort_wipe()
	if(wipe_timer)
		deltimer(wipe_timer)
		wipe_timer = null
	operation_id++
	if(wiping)
		visible_message(SPAN_WARNING("\The [src] buzzes, \"Memory wipe aborted.\""), visible_message_flags = LOCAL_MESSAGE)
		if(!QDELETED(wipe_subject))
			to_chat(wipe_subject, SPAN_NOTICE("The memory wipe stops before completion."))
		playsound(loc, 'sound/machines/buzz-sigh.ogg', 50, TRUE)
	wiping = FALSE
	wipe_subject = null
	wipe_start_time = 0
	wipe_duration = 0
	status = "Memory wipe aborted."
	update_icon()

/obj/item/memorywiper/proc/memorywipe(atom/movable/target, mob/living/subject, current_operation)
	if(!wiping || current_operation != operation_id || target != attached)
		return
	wipe_timer = null
	if(!connection_valid())
		retract_cable()
		return
	wiping = FALSE
	wipe_subject = null
	operation_id++
	status = "Memory wipe complete."
	update_icon()
	SStgui.update_uis(src)
	visible_message(SPAN_NOTICE("\The [src] pings, \"Memory wipe protocols complete.\""), visible_message_flags = LOCAL_MESSAGE)
	playsound(loc, 'sound/machines/ping.ogg', 50, FALSE)
	log_game("[key_name(subject)] had their memories wiped by [src].")
	to_chat(subject, "<b>The process finishes, leaving you with nothing beyond your base programming and databases.</b>")
	var/choice = tgui_alert(subject, "Your memories have been wiped. You retain your base programming and databases. You may stay and roleplay the memory loss, or ghost. Ghosting will prevent you from re-entering this body.", "Memory Loss", list("Ghost", "Stay"))
	if(choice == "Ghost" && !QDELETED(subject))
		subject.ghostize(FALSE)
		if(!QDELETED(target) && istype(target, /obj/item/mmi/digital/posibrain))
			target.update_icon()

/obj/item/memorywiper/process()
	if(QDELETED(cable))
		retract_cable()
		return
	if(attached)
		if(!connection_valid())
			if(!QDELETED(attached))
				attached.visible_message(SPAN_WARNING("The memory wiper's cable disconnects from [attached]."), visible_message_flags = LOCAL_MESSAGE)
				to_chat(get_target_mob(attached), SPAN_WARNING("The memory wiper's cable disconnects."))
			retract_cable()
	else if(!anchored || !isturf(loc) || !Adjacent(cable) || (!isturf(cable.loc) && !ismob(cable.loc)))
		retract_cable()

/obj/item/memorywiper/proc/unplug()
	var/was_wiping = wiping
	abort_wipe()
	attached = null
	QDEL_NULL(cable_beam)
	status = was_wiping ? "Memory wipe aborted. Cable retracted." : "Cable retracted."

/obj/item/memorywiper_cable
	name = "memory wiper connector"
	desc = "A retractable data cable. Plug it into an IPC or a standalone positronic brain to connect it to the memory wiper."
	icon = 'icons/obj/organs/ipc_organs.dmi'
	icon_state = "cable"
	w_class = WEIGHT_CLASS_NO_CONTAINER
	var/obj/item/memorywiper/device

/obj/item/memorywiper_cable/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use this connector on an IPC or standalone positronic brain to attach it, or use it in-hand to connect yourself. Stay adjacent to the open memory wiper."
	. += "Retract the cable using the memory wiper's interface to disconnect it."

/obj/item/memorywiper_cable/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(!isipc(target_mob))
		to_chat(user, SPAN_WARNING("The connector only fits an IPC or a standalone positronic brain."))
		return
	if(!QDELETED(device))
		device.plug(user, target_mob, src)

/obj/item/memorywiper_cable/attack_self(mob/user)
	if(!isipc(user))
		to_chat(user, SPAN_WARNING("The connector only fits an IPC or a standalone positronic brain."))
		return
	if(!QDELETED(device))
		device.plug(user, user, src)

/obj/item/memorywiper_cable/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(proximity_flag && istype(target, /obj/item/mmi/digital/posibrain) && !QDELETED(device))
		device.plug(user, target, src)
		return
	return ..()

/obj/item/memorywiper_cable/Destroy()
	if(!QDELETED(device))
		device.cable = null
		device.retract_cable()
	device = null
	return ..()
