//Most of these are defined at this level to reduce on checks elsewhere in the code.
//Having them here also makes for a nice reference list of the various overlay-updating procs available

/mob/proc/regenerate_icons()		//TODO: phase this out completely if possible
	return

/mob/proc/update_hud()
	return

/mob/proc/update_inv_handcuffed()
	return

/mob/proc/update_inv_legcuffed()
	return

/mob/proc/update_inv_back()
	return

/mob/proc/update_inv_hands(update_icons = TRUE)
	SHOULD_CALL_PARENT(TRUE)
	if(client)
		SEND_SIGNAL(client, COMSIG_CLIENT_CURSOR_UPDATE)
		queue_hand_ui_update()

/mob/proc/queue_hand_ui_update()
	if(client && length(tgui_open_uis))
		// Finish the inventory transfer before sending the new hand and storage state.
		addtimer(CALLBACK(src, PROC_REF(update_hand_uis)), world.tick_lag, TIMER_UNIQUE)

/mob/proc/update_hand_uis()
	if(!client)
		return
	for(var/i = length(tgui_open_uis); i > 0; i--)
		var/datum/tgui/ui = tgui_open_uis[i]
		if(ui?.initialized && !ui.closing && (ui.interface in list("HumanToolbar", "EquipmentMenu", "ItemStorage")))
			ui.process(0, force = TRUE)

/mob/proc/update_inv_wear_mask()
	return

/mob/proc/update_inv_wear_suit()
	return

/mob/proc/update_inv_w_uniform()
	return

/mob/proc/update_inv_belt()
	return

/mob/proc/update_inv_head()
	return

/mob/proc/update_inv_gloves()
	return

/mob/proc/update_mutations()
	return

/mob/proc/update_inv_wear_id()
	return

/mob/proc/update_inv_shoes()
	return

/mob/proc/update_inv_glasses()
	return

/mob/proc/update_inv_s_store()
	return

/mob/proc/update_inv_pockets()
	return

/mob/proc/update_inv_l_ear()
	return

/mob/proc/update_inv_r_ear()
	return

/mob/proc/update_inv_wrists()
	return

/mob/proc/update_inv_pants()
	return

/mob/proc/update_targeted()
	return
