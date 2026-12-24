/**
	Screen objects
	Todo: improve/re-implement

	Screen objects are only used for the hud and should not appear anywhere "in-game".
	They are used with the client/screen list and the screen_loc var.
	For more information, see the byond documentation on the screen_loc and screen vars.
*/
/atom/movable/screen
	name = ""
	icon = 'icons/hud/mob/generic.dmi'
	plane = HUD_PLANE
	layer = HUD_BASE_LAYER
	/// A reference to the object in the slot. Grabs or items, generally.
	var/obj/master = null
	/// A reference to the owner HUD, if any.
	var/datum/hud/hud = null
	/// Map control assigned to this screen object when it belongs to a popup/submap.
	var/assigned_map
	/// Whether this screen object should be deleted when its assigned map is cleared.
	var/del_on_map_removal = TRUE
	appearance_flags = NO_CLIENT_COLOR

/atom/movable/screen/Initialize(mapload, ...)
	. = ..()
	//This is done with signals because the screen code sucks, blame the ancient developers
	if(hud)
		RegisterSignal(hud, COMSIG_QDELETING, PROC_REF(handle_hud_destruction))

/atom/movable/screen/Destroy(force = FALSE)
	master = null
	screen_loc = null
	if(length(hud?.mymob?.client?.screen))
		hud.mymob.client.screen -= src
	// All register signals MUST be mirrored with Unregister signals included in a Destroy proc, even if other procs also call Unregister Signal.
	if (hud)
		UnregisterSignal(hud, COMSIG_QDELETING)
		hud = null
	return ..()

/// Screen elements are always on top of the players screen and don't move so yes they are adjacent
/atom/movable/screen/Adjacent(atom/neighbor, atom/target, atom/movable/mover)
	return TRUE

/**
 * Handles the deletion of the HUD this screen is associated to
 */
/atom/movable/screen/proc/handle_hud_destruction()
	SIGNAL_HANDLER

	// If we were QDEL'ed directly (probably by our owner), then there's no need to Unregister Signal and qdel ourselves twice.
	if (QDELING(src))
		return

	UnregisterSignal(hud, COMSIG_QDELETING)
	qdel(src)

/atom/movable/screen/text
	icon = null
	icon_state = null
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	screen_loc = "CENTER-7,CENTER-7"
	maptext_height = 480
	maptext_width = 480

/atom/movable/screen/inventory
	/// The identifier for the slot. It has nothing to do with ID cards.
	var/slot_id
	/// Required for inventory/screen overlays.
	var/list/object_overlays = list()
	var/color_changed = FALSE
	/// Client whose mouse events clear the current equip preview.
	var/client/preview_client

/atom/movable/screen/inventory/Destroy(force = FALSE)
	clear_equip_preview()
	return ..()

/atom/movable/screen/inventory/MouseEntered()
	..()
	add_overlays()

/atom/movable/screen/inventory/MouseExited()
	..()
	clear_equip_preview()

/atom/movable/screen/inventory/proc/clear_equip_preview()
	CutOverlays(object_overlays)
	object_overlays.Cut()
	if(preview_client)
		UnregisterSignal(preview_client, list(COMSIG_CLIENT_MOUSEDOWN, COMSIG_CLIENT_MOUSEUP))
		preview_client = null

/atom/movable/screen/inventory/proc/on_preview_mouse_action(datum/source)
	SIGNAL_HANDLER
	clear_equip_preview()

/atom/movable/screen/inventory/proc/add_overlays()
	clear_equip_preview()
	var/mob/user = hud?.mymob

	if(hud && user && slot_id)
		var/obj/item/holding = user.get_active_hand()
		if(!holding || user.get_equipped_item(slot_id))
			return

		var/image/item_overlay = image(holding)
		item_overlay.alpha = 92
		if(!holding.mob_can_equip(user, slot_id, disable_warning = TRUE, is_overlay_check = TRUE))
			item_overlay.color = "#ff0000"
		else
			item_overlay.color = "#00ff00"
		object_overlays += item_overlay
		AddOverlays(item_overlay)
		if(user.client)
			preview_client = user.client
			RegisterSignals(preview_client, list(COMSIG_CLIENT_MOUSEDOWN, COMSIG_CLIENT_MOUSEUP), PROC_REF(on_preview_mouse_action))

/atom/movable/screen/inventory/proc/set_color_for(var/set_color, var/set_time)
	if(color_changed)
		return
	var/old_color = color
	color = set_color
	color_changed = TRUE
	addtimer(CALLBACK(src, PROC_REF(set_color_to), old_color), set_time)

/atom/movable/screen/inventory/proc/set_color_to(var/set_color)
	color = set_color
	color_changed = FALSE

/atom/movable/screen/close
	name = "close"

/atom/movable/screen/close/Click()
	if(master)
		if(istype(master, /obj/item/storage))
			var/obj/item/storage/S = master
			S.close(usr)
	return 1


/atom/movable/screen/item_action
	var/obj/item/owner

/atom/movable/screen/item_action/Destroy()
	owner = null
	. = ..()

/atom/movable/screen/item_action/Click()
	if(!usr || !owner)
		return 1
	if(!usr.canClick())
		return

	if(usr.stat || usr.restrained() || usr.stunned || usr.lying)
		return 1

	if(!(owner in usr))
		return 1

	if(!usr.can_use_held_item(owner))
		return TRUE
	owner.ui_action_click()
	return 1

/atom/movable/screen/storage
	name = "storage"
	screen_loc = "7,7 to 10,8"
	plane = HUD_PLANE
	layer = HUD_BASE_LAYER

/atom/movable/screen/storage/Click()
	if(!usr.canClick())
		return TRUE
	if(usr.stat || usr.paralysis || usr.stunned || usr.weakened)
		return TRUE
	if(master)
		var/obj/item/I = usr.get_active_hand()
		if(I)
			usr.ClickOn(master)
	return TRUE

/atom/movable/screen/storage/background
	name = "background storage"
	layer = HUD_BELOW_ITEM_LAYER

/atom/movable/screen/storage/background/Initialize(mapload, var/obj/set_master, var/set_icon_state)
	. = ..()
	master = set_master
	if(master)
		name = master.name
	icon_state = set_icon_state

/atom/movable/screen/storage/background/Click()
	if(usr.incapacitated())
		return TRUE
	if(master)
		usr.ClickOn(master)
	return TRUE

/atom/movable/screen/zone_sel
	name = "damage zone"
	icon_state = "zone_sel"
	screen_loc = ui_zonesel
	var/selecting = BP_CHEST
	var/static/list/hover_overlays_cache = list()
	var/hovering_choice
	var/mutable_appearance/selecting_appearance

/atom/movable/screen/zone_sel/Click(location, control,params)
	if(isobserver(usr))
		return

	var/list/PL = params2list(params)
	var/icon_x = text2num(PL["icon-x"])
	var/icon_y = text2num(PL["icon-y"])
	var/choice = get_zone_at(icon_x, icon_y)
	if(!choice)
		return 1

	return set_selected_zone(choice, usr)

/atom/movable/screen/zone_sel/MouseEntered(location, control, params)
	MouseMove(location, control, params)

/atom/movable/screen/zone_sel/MouseMove(location, control, params)
	if(isobserver(usr))
		return

	var/list/PL = params2list(params)
	var/icon_x = text2num(PL["icon-x"])
	var/icon_y = text2num(PL["icon-y"])
	var/choice = get_zone_at(icon_x, icon_y)

	if(hovering_choice == choice)
		return
	remove_vis_contents(hover_overlays_cache[hovering_choice])
	hovering_choice = choice

	var/obj/effect/overlay/zone_sel/overlay_object = hover_overlays_cache[choice]
	if(!overlay_object)
		overlay_object = new
		overlay_object.icon_state = "[choice]"
		hover_overlays_cache[choice] = overlay_object
	add_vis_contents(overlay_object)


/obj/effect/overlay/zone_sel
	icon = 'icons/hud/mob/zone_sel.dmi'
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	alpha = 128
	anchored = TRUE
	plane = HUD_ITEM_LAYER

/atom/movable/screen/zone_sel/MouseExited(location, control, params)
	if(!isobserver(usr) && hovering_choice)
		remove_vis_contents(hover_overlays_cache[hovering_choice])
		hovering_choice = null

/atom/movable/screen/zone_sel/proc/get_zone_at(icon_x, icon_y)
	switch(icon_y)
		if(1 to 3) //Feet
			switch(icon_x)
				if(10 to 15)
					return BP_R_FOOT
				if(17 to 22)
					return BP_L_FOOT
		if(4 to 9) //Legs
			switch(icon_x)
				if(10 to 15)
					return BP_R_LEG
				if(17 to 22)
					return BP_L_LEG
		if(10 to 13) //Hands and groin
			switch(icon_x)
				if(8 to 11)
					return BP_R_HAND
				if(12 to 20)
					return BP_GROIN
				if(21 to 24)
					return BP_L_HAND
		if(14 to 22) //Chest and arms to shoulders
			switch(icon_x)
				if(8 to 11)
					return BP_R_ARM
				if(12 to 20)
					return BP_CHEST
				if(21 to 24)
					return BP_L_ARM
		if(23 to 30) //Head, but we need to check for eye or mouth
			if(icon_x in 12 to 20)
				switch(icon_y)
					if(23 to 24)
						if(icon_x in 15 to 17)
							return BP_MOUTH
					if(26) //Eyeline, eyes are on 15 and 17
						if(icon_x in 14 to 18)
							return BP_EYES
					if(25 to 27)
						if(icon_x in 15 to 17)
							return BP_EYES
				return BP_HEAD

/atom/movable/screen/zone_sel/proc/set_selected_zone(choice, mob/user)
	if(isobserver(user))
		return
	if(choice != selecting)
		SEND_SIGNAL(user, COMSIG_MOB_ZONE_SEL_CHANGE, selecting, choice)
		selecting = choice
		update_icon()

/atom/movable/screen/zone_sel/update_icon()
	ClearOverlays()
	selecting_appearance = mutable_appearance('icons/hud/mob/zone_sel.dmi', "[selecting]")
	AddOverlays(selecting_appearance)

/atom/movable/screen/Click(location, control, params)
	if(!usr)
		return TRUE
	var/list/modifiers = params2list(params)
	var/client/viewer_client = usr?.client
	switch(name)
		if("toggle")
			if(usr.hud_used.inventory_shown)
				usr.hud_used.inventory_shown = 0
				usr.client.screen -= usr.hud_used.other
			else
				usr.hud_used.inventory_shown = 1
				usr.client.screen += usr.hud_used.other

			usr.hud_used.hidden_inventory_update()

		if("equip")
			if(ishuman(usr))
				var/mob/living/carbon/human/H = usr
				H.quick_equip()

		if("resist")
			if(isliving(usr))
				var/mob/living/L = usr
				L.resist()

		if("act_intent")
			usr.a_intent_change("right")
		if(I_HELP)
			usr.set_intent(I_HELP)
			usr.hud_used.action_intent.icon_state = "intent_help"
		if(I_HURT)
			usr.set_intent(I_HURT)
			usr.hud_used.action_intent.icon_state = "intent_harm"
		if(I_GRAB)
			usr.set_intent(I_GRAB)
			usr.hud_used.action_intent.icon_state = "intent_grab"
		if(I_DISARM)
			usr.set_intent(I_DISARM)
			usr.hud_used.action_intent.icon_state = "intent_disarm"

		if("throw")
			if(!usr.stat && isturf(usr.loc) && !usr.restrained())
				usr.toggle_throw_mode()
		if("drop")
			if(usr.client)
				usr.client.drop_item()

		if("up hint")
			if(modifiers["alt"])
				if(isliving(usr))
					var/mob/living/looker = usr
					looker.look_down_open_space(get_turf(looker))
				return
			if(modifiers["shift"])
				if(ishuman(usr))
					var/mob/living/carbon/human/H = usr
					if(H.last_special + 50 > world.time)
						to_chat(usr, "You cannot do that again so quickly.")
						return
					H.last_special = world.time
				to_chat(usr, SPAN_NOTICE("You take look around to see if there are any holes in the roof around."))
				for(var/turf/T in view(viewer_client.view, usr))
					if(T.density)
						continue
					var/turf/above_turf = GET_TURF_ABOVE(T)
					if(!isopenturf(above_turf))
						continue
					var/image/point_up = image(icon = 'icons/hud/mob/generic.dmi', icon_state = "arrow_up", loc = T)
					point_up.plane = GAME_PLANE
					point_up.layer = POINTER_LAYER
					viewer_client?.images += point_up
					addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(remove_image_from_client), point_up, viewer_client), 3 SECONDS)
				return

			if(!isliving(usr))
				return
			var/mob/living/user = usr
			var/turf/T1 = get_turf(user)
			var/turf/T = GET_TURF_ABOVE(T1)
			if (!T)
				to_chat(user, SPAN_NOTICE("There is nothing above you!"))
			else if (isopenturf(T))
				user.look_up_open_space(T1)
			else
				to_chat(user, SPAN_NOTICE("You see a ceiling staring back at you."))

		if("module")
			if(isrobot(usr))
				var/mob/living/silicon/robot/R = usr
				if(modifiers["shift"])
					if(R.module)
						to_chat(R, SPAN_NOTICE("You currently have the [R.module.name] active."))
					else
						to_chat(R, SPAN_WARNING("You don't have a module active currently."))
					return
				R.pick_module()

		if("Return-to-core")
			if (istype(usr, /mob/living/silicon/robot/shell))
				usr.body_return()
				return

		if("health")
			if(isrobot(usr))
				if(modifiers["shift"])
					var/mob/living/silicon/robot/R = usr
					R.self_diagnosis_verb()

			if(ishuman(usr))
				var/mob/living/carbon/human/user = usr
				var/conditions_status = SPAN_CONDITION("What I feel...\n")
				for(var/datum/condition/condition in user.conditions)
					if(condition.flags & CONDITION_FLAG_SELF_VISIBLE)
						conditions_status += "- " + condition.get_visible_status() + "\n"

				var/list/seen_conditions = list()
				var/list/english_list_condition_status = list()
				for(var/obj/item/organ/organ in user.organs)
					for(var/datum/condition/organ/condition in organ.conditions)
						if(condition.flags & CONDITION_FLAG_SELF_VISIBLE && (condition.max_condition_amount > 1 || !(condition in seen_conditions)))
							seen_conditions += condition
							english_list_condition_status[organ.name] += condition.get_visible_status()
					if(organ.name in english_list_condition_status)
						conditions_status += "- My [organ.name]: " + english_list(english_list_condition_status[organ.name]) + "\n"

				conditions_status = EXAMINE_BLOCK_CONDITIONS(conditions_status)
				to_chat(user, conditions_status)

		if("inventory")
			if(isrobot(usr))
				var/mob/living/silicon/robot/R = usr
				if(R.module)
					R.hud_used.toggle_show_robot_modules()
					return 1
				else
					to_chat(R, "You haven't selected a module yet.")

		if("radio")
			if(isrobot(usr))
				var/mob/living/silicon/robot/R = usr
				if(modifiers["shift"])
					if(!R.radio.radio_desc)
						R.radio.setupRadioDescription()
					to_chat(R, SPAN_NOTICE("You analyze your integrated radio:"))
					to_chat(R, R.radio.radio_desc)
					return

				R.radio_menu()

		if("panel")
			if(isrobot(usr))
				var/mob/living/silicon/robot/R = usr
				R.installed_modules()

		if("store")
			if(isrobot(usr))
				var/mob/living/silicon/robot/R = usr
				if(!R.module)
					to_chat(R, SPAN_WARNING("You haven't selected a module yet."))
					return
				if(modifiers["alt"])
					R.uneq_all()
					return
				R.uneq_active()

		else
			return 0
	return 1

/atom/movable/screen/inventory/Click(location, control, params)
	// At this point in client Click() code we have passed the 1/10 sec check and little else
	// We don't even know if it's a middle click
	if(!usr.canClick())
		return TRUE

	var/obj/item/worn_item = usr.get_equipped_item(slot_id)
	if(istype(worn_item))
		var/list/modifiers = params2list(params)
		if(LAZYACCESS(modifiers, ALT_CLICK)) // --- Alt click combinations
			if(LAZYACCESS(modifiers, SHIFT_CLICK)) // Alt-Shift click
				worn_item.AltShiftClick(usr)
				return TRUE

			worn_item.AltClick(usr) // Alt click
			return TRUE

		if(LAZYACCESS(modifiers, SHIFT_CLICK)) // Shift click
			worn_item.ShiftClick(usr)
			return TRUE

	if(use_check_and_message(usr, USE_ALLOW_NON_ADJACENT|USE_ALLOW_NON_ADV_TOOL_USR)) //You're always adjacent to your inventory in practice.
		return TRUE

	var/mob/living/L = astype(usr)
	if(L && (slot_id in L.held_item_slots))
		L.select_held_item_slot(slot_id)
		return TRUE
	switch(name)
		if("swap")
			usr.swap_hand()
		if("hand")
			usr.swap_hand()
		else
			if(usr.attack_ui(slot_id))
				usr.update_inv_hands(FALSE)

	return TRUE

/atom/movable/screen/movement_intent
	name = "mov_intent"
	screen_loc = ui_movi

/// This updates the run/walk button on the hud.
/atom/movable/screen/movement_intent/proc/update_move_icon(var/mob/living/user)
	if(!user?.client || QDELETED(user) || QDELETED(src))
		return

	if(user.max_stamina == -1 || user.stamina == user.max_stamina)
		if(user.stamina_bar)
			if(!QDELETED(user.stamina_bar))
				user.stamina_bar.end_progress()
			QDEL_NULL(user.stamina_bar) //Because otherwise they stack weirdly when calculating the progress bar offsets
	else
		if(QDELETED(user.stamina_bar))
			user.stamina_bar = null
		if(!user.stamina_bar)
			user.stamina_bar = new(user, user.max_stamina, src)
		user.stamina_bar.goal = user.max_stamina
		user.stamina_bar.update(user.stamina)

	if(user.m_intent == M_RUN)
		icon_state = "running"
	else
		icon_state = "walking"


/atom/movable/screen/movement_intent/Click(location, control, params)
	if(!usr)
		return 1
	var/list/modifiers = params2list(params)

	if(iscarbon(usr))
		var/mob/living/carbon/C = usr
		if (modifiers["alt"])
			C.set_walk_speed()
			return

		if(C.legcuffed)
			to_chat(C, SPAN_NOTICE("You are legcuffed! You cannot run until you get [C.legcuffed] removed!"))
			C.m_intent = M_WALK	//Just incase
			C.hud_used.move_intent.icon_state = "walking"
			return 1

		switch(usr.m_intent)
			if(M_RUN)
				usr.m_intent = M_WALK
			if(M_WALK)
				usr.m_intent = M_RUN

		if(modifiers["button"] == "middle")
			C.lay_down()

		C.update_canmove()
		C.update_icon()

	else if(istype(usr, /mob/living/simple_animal/hostile/morph))
		var/mob/living/simple_animal/hostile/morph/M = usr
		switch(usr.m_intent)
			if(M_RUN)
				usr.m_intent = M_WALK
			if(M_WALK)
				usr.m_intent = M_RUN
		M.update_speed()
	update_move_icon(usr)

/// Hand slots are special to handle the handcuffs overlay
/atom/movable/screen/inventory/hand
	var/image/handcuff_overlay
	var/image/disabled_hand_overlay
	var/image/removed_hand_overlay
	var/status_hand_side

/atom/movable/screen/inventory/hand/update_icon()
	..()
	var/mob/living/L = hud?.mymob
	if(!istype(L))
		return
	var/datum/inventory_slot/inv_slot = LAZYACCESS(L.held_item_slots, slot_id)
	if(!inv_slot)
		return
	var/is_left = L.get_held_item_slot_side(slot_id) == BP_L_HAND
	var/mob/living/carbon/human/H = astype(L)
	var/side_state = "hand_[inv_slot.overlay_slot]"
	if(!icon_exists(icon, side_state))
		side_state = "hand_[is_left ? BP_L_HAND : BP_R_HAND]"
	ClearOverlays()
	AddOverlays(side_state)
	maptext = ""
	if(inv_slot.ui_label)
		if(icon_exists(icon, "hand_[inv_slot.ui_label]"))
			AddOverlays("hand_[inv_slot.ui_label]")
		else
			maptext = MAPTEXT("[inv_slot.ui_label]")
	if(slot_id == L.get_active_held_item_slot())
		AddOverlays("hand_selected")

	// Rebuild status images only when this button's handedness changes.
	var/side = is_left ? BP_L_HAND : BP_R_HAND
	if(status_hand_side != side)
		status_hand_side = side
		handcuff_overlay = image('icons/hud/mob/screen_gen.dmi', icon_state = is_left ? "l_hand_hud_handcuffs" : "r_hand_hud_handcuffs")
		disabled_hand_overlay = image('icons/hud/mob/screen_gen.dmi', icon_state = is_left ? "l_hand_disabled" : "r_hand_disabled")
		removed_hand_overlay = image('icons/hud/mob/screen_gen.dmi', icon_state = is_left ? "l_hand_removed" : "r_hand_removed")
	if(H)
		var/obj/item/organ/external/O = H.organs_by_name[slot_id]
		if(!O || O.is_stump())
			AddOverlays(removed_hand_overlay)
		else if(!O.is_usable() || O.is_malfunctioning())
			AddOverlays(disabled_hand_overlay)
		if(H.handcuffed)
			AddOverlays(handcuff_overlay)

/atom/movable/screen/inventory/back
	name = "back"
