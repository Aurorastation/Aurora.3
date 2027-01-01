/mob/living/carbon/human/verb/open_equipment_menu()
	set name = "Equipment"
	set category = "IC"
	set desc = "Manage worn layers and carried equipment."

	if(!hud_used)
		return
	var/datum/tgui/ui = SStgui.get_open_ui(src, hud_used)
	if(ui)
		hud_used.equipment_folding = TRUE
		ui.send_update()
		return
	hud_used.ui_interact(src)

/datum/hud/var/equipment_folding = FALSE

/datum/tgui/equipment
	var/control

/datum/tgui/equipment/get_window()
	var/id = "mapwindow.[control]"
	var/datum/tgui_window/dock = user.client.tgui_windows[id]
	if(!dock)
		winset(user.client, control, "parent=mapwindow;type=browser;pos=-2,-2;size=1x1;is-visible=true;border=none")
		dock = new(user.client, id)
	return dock.locked ? null : dock

/datum/tgui/equipment/close(can_be_suspended = TRUE)
	if(window?.client && window.locked_by == src)
		if(istype(src, /datum/tgui/equipment/toolbar))
			// Keep the shared browser loaded across body transfers. Failed loads need a fresh page.
			if(initialized && window.can_be_suspended())
				return ..(TRUE)
			winset(window.client, window.id, "is-visible=false")
		else
			winset(window.client, window.id, "is-visible=false;size=1x1")
	return ..(FALSE)

/datum/hud/ui_host(mob/user)
	return mymob

/datum/hud/ui_state(mob/user)
	return GLOB.self_state

/datum/hud/ui_status(mob/user, datum/ui_state/state)
	if(!hud_shown)
		return UI_CLOSE
	return ..()

/datum/hud/ui_interact(mob/user, datum/tgui/ui)
	if(user != mymob || !ishuman(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		equipment_folding = FALSE
		// Native opacity is only available on standalone windows, not map controls.
		ui = new(user, src, "EquipmentMenu", "Equipment")
		ui.open()

/datum/hud/proc/hud_sprites(mob/user, list/states)
	var/mob/living/carbon/human/H = mymob
	if(user != H || !istype(H))
		return list()
	var/atom/movable/screen/hand = length(hand_hud_objects) ? hand_hud_objects[1] : null
	var/skin = hand?.icon || H.species.hud.icon || ui_style2icon(H.client?.prefs.UI_style)
	var/tint = hand?.color || H.client?.prefs.UI_style_color
	var/list/sprites = list()
	for(var/state in states)
		if(!icon_exists(skin, state))
			continue
		var/icon/sprite = icon(skin, state, SOUTH, 1)
		if(tint)
			sprite.Blend(tint, ICON_MULTIPLY)
		if(hand && hand.alpha != 255)
			sprite.Blend(rgb(255, 255, 255, hand.alpha), ICON_MULTIPLY)
		sprites[state] = icon2base64html(sprite, sourceonly = TRUE)
	return sprites

/// Only direct inventory contents qualify for verbs with "set src in usr".
/// Nested items stay under their container's normal ClickOn handling.
/obj/item/proc/inventory_commands(mob/user)
	var/list/commands = list()
	if(!user || loc != user || invisibility > user.see_invisible)
		return commands
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.get_slot_covering(H.get_inventory_slot(src), src))
			return commands
	if(user.get_active_hand() == src && user.canUnEquip(src) && isturf(user.loc) && !isrobot(user))
		commands += "Drop"
	for(var/procpath/command as anything in verbs)
		if(command.hidden || command.invisibility > user.see_invisible || !command.name || copytext(command.name, 1, 2) == ".")
			continue
		if(!command.category || findtext(command.category, "Object") != 1)
			continue
		// These require a ground target, even though they share the Object tab.
		switch(command)
			if(/obj/item/verb/verb_pickup, /obj/item/verb/move_to_top, /obj/item/flashlight/lamp/verb/toggle_light, /obj/item/landmine/verb/hide_under, /obj/item/assembly/mousetrap/verb/hide_under)
				continue
			if(/obj/item/trap/punji/verb/hide_under, /obj/item/trap/punji/verb/set_message, /obj/item/trap/animal/verb/deploy_trap, /obj/item/trap/animal/verb/release_animal)
				continue
		commands |= command.name
	return commands

/// Recheck the target and live verb list. Never call a path supplied by the UI.
/obj/item/proc/run_inventory_command(mob/user, selection)
	if(usr != user || !user?.client || !istext(selection) || QDELETED(src))
		return
	if(selection == "Examine")
		user.ClickOn(src, "shift=1;left=1")
		return
	if(!(selection in inventory_commands(user)) || !user.canClick() || user.use_check_and_message(user, USE_ALLOW_NON_ADJACENT|USE_ALLOW_NON_ADV_TOOL_USR))
		return
	if(selection == "Drop")
		user.client.drop_item()
		return
	for(var/procpath/command as anything in verbs)
		if(command.name != selection || command.hidden || command.invisibility > user.see_invisible)
			continue
		// These argumentless inventory verbs must also work on identically named items.
		switch(command)
			if(/obj/item/storage/verb/quick_empty, /obj/item/storage/verb/toggle_gathering_mode, /obj/item/storage/backpack/proc/adjust_backpack_straps)
				if(istype(src, /obj/item/storage))
					call(src, command)()
				return
			if(/obj/item/clothing/suit/storage/toggle/verb/toggle, /obj/item/clothing/shoes/verb/toggle_layer)
				call(src, command)()
				return
			if(/obj/item/auto_cpr/verb/toggle_cpr, /obj/item/auto_cpr/verb/toggle_epp, /obj/item/flashlight/verb/toggle_brightness)
				call(src, command)()
				return
		// Keep native argument prompts and source restrictions for other verbs.
		var/target = replacetext(name, " ", "-")
		for(var/obj/item/other in user.contents)
			if(other != src && lowertext(replacetext(other.name, " ", "-")) == lowertext(target))
				to_chat(user, SPAN_WARNING("More than one item has that name. Use the Object tab to choose one."))
				return
		if(!length(target) || findtext(target, regex(@"[^a-zA-Z0-9_.,'()%-]")))
			to_chat(user, SPAN_WARNING("Use the Object tab to choose this item by name."))
			return
		var/verb_name = replacetext(command.name, " ", "-")
		winset(user.client, null, list("command" = "[verb_name] [target]"))
		return

/datum/hud/ui_static_data(mob/user)
	// Use the framed slots from the default Midnight HUD.
	var/static/list/placeholders
	if(!placeholders)
		placeholders = list()
		for(var/state in list(
			"hair", "glasses", "mask", "l_ear", "r_ear", "back", "suit", "center",
			"suitstore", "id", "wrists", "pocket", "belt", "gloves", "pants", "shoes"
		))
			placeholders[state] = icon2base64html(icon('icons/hud/mob/midnight.dmi', state, SOUTH, 1), sourceonly = TRUE)
	return list(
		"placeholders" = placeholders,
		"faction" = user.mind?.selected_faction?.title_suffix
	)

/datum/hud/ui_data(mob/user)
	var/mob/living/carbon/human/H = mymob
	if(user != H || !istype(H))
		return list()
	var/obj/item/held = H.get_active_hand()
	var/list/slots = list()
	for(var/key in H.species.hud.gear)
		var/list/gear = H.species.hud.gear[key]
		var/slot = gear["slot"]
		if(slot in list(slot_l_store_str, slot_r_store_str))
			continue
		var/obj/item/worn = H.get_equipped_item(slot)
		slots += list(equipment_slot_data(H, key, gear, worn, held))
	var/list/pockets = H.pocket_slot_data()
	for(var/list/pocket in pockets)
		var/obj/item/stored = H.get_equipped_item(H.species.hud.gear[pocket["key"]]["slot"])
		pocket["storage"] = length(stored?.equipment_storage_targets()) > 0
		slots += list(pocket)
	var/list/headtails = H.headtail_pocket_data()
	if(headtails)
		slots += list(headtails)
	var/list/storage_windows = list()
	for(var/datum/tgui/inventory as anything in user.tgui_open_uis)
		if(inventory.interface == "ItemStorage" && !inventory.closing && inventory.window)
			storage_windows += inventory.window.id
	return list(
		"storageWindows" = storage_windows,
		"dockRight" = H.client?.toolbar_right,
		"viewTiles" = getviewsize(H.client ? H.client.view : world.view),
		"folding" = equipment_folding,
		"slots" = slots,
		"heldRef" = held ? REF(held) : null
	)

/// Pocket availability and action parameters for both Equipment and Quick Storage.
/mob/living/carbon/human/proc/pocket_slot_data()
	var/list/pockets = list()
	if(!has_pocket_storage())
		return pockets
	var/obj/item/owner = w_uniform || pants
	var/obj/item/held = get_active_hand()
	var/obj/item/organ/external/active_hand = get_active_hand_organ()
	var/can_access = active_hand?.is_usable() && !active_hand.is_malfunctioning()
	var/obj/item/candidate = storage_candidate(held)
	var/held_too_large = candidate && !candidate.fits_in_pocket()
	var/can_stow_held = can_access && candidate && !(candidate.item_flags & ITEM_FLAG_NO_MOVE) && !held_too_large
	for(var/key in species.hud.gear)
		var/slot = species.hud.gear[key]["slot"]
		if(!(slot in list(slot_l_store_str, slot_r_store_str)))
			continue
		var/obj/item/stored = get_equipped_item(slot)
		pockets += list(list(
			"key" = key,
			"label" = slot == slot_l_store_str ? "Left pocket" : "Right pocket",
			"item" = stored?.name,
			"sprite" = hud_sprite(stored, src),
			"itemRef" = stored ? REF(stored) : null,
			"commands" = stored?.inventory_commands(src),
			"heldRef" = held ? REF(held) : null,
			"pocketOwnerRef" = owner ? REF(owner) : null,
			"canStow" = !stored && can_stow_held && has_organ_for_slot(slot),
			"tooLarge" = !stored && held_too_large,
			"canTake" = can_access && !held && stored?.canremove && !(stored.item_flags & ITEM_FLAG_NO_MOVE)
		))
	return pockets

/mob/living/carbon/human/proc/headtail_pocket_data()
	var/obj/item/storage/internal/skrell/headtails = get_headtail_storage()
	if(!headtails)
		return
	var/obj/item/stored = locate(/obj/item) in headtails
	var/obj/item/held = get_active_hand()
	var/obj/item/organ/external/active_hand = get_active_hand_organ()
	var/can_access = active_hand?.is_usable() && !active_hand.is_malfunctioning()
	var/obj/item/candidate = storage_candidate(held)
	var/too_large = !stored && candidate && (headtails.item_exceeds_size_limit(candidate) || candidate.get_storage_cost() > headtails.max_storage_space)
	return list(
		"key" = "headtails",
		"label" = "Headtail storage",
		"item" = stored?.name,
		"sprite" = hud_sprite(stored || headtails, src),
		"itemRef" = stored ? REF(stored) : null,
		"heldRef" = held ? REF(held) : null,
		"pocketOwnerRef" = REF(headtails),
		"canStow" = can_access && !stored && candidate && !too_large && !(candidate.item_flags & ITEM_FLAG_NO_MOVE),
		"canTake" = can_access && !held && stored?.canremove && !(stored.item_flags & ITEM_FLAG_NO_MOVE),
		"tooLarge" = too_large
	)

/datum/hud/proc/equipment_slot_data(mob/living/carbon/human/H, key, list/gear, obj/item/worn, obj/item/held)
	var/slot = gear["slot"]
	var/obj/item/blocker = H.get_slot_covering(slot, worn || held)
	var/list/row = list(
		"key" = key,
		"label" = capitalize(gear["name"]),
		"item" = worn?.name,
		"sprite" = hud_sprite(worn, H),
		"description" = strip_html_properly(worn?.desc),
		"itemRef" = worn ? REF(worn) : null,
		"commands" = worn?.inventory_commands(H),
		"blocker" = blocker?.name,
		"storage" = length(worn?.equipment_storage_targets()) > 0,
		"available" = H.has_organ_for_slot(slot),
		"removable" = worn?.canremove && !(worn.item_flags & ITEM_FLAG_NO_MOVE) && !istype(worn, /obj/item/clothing/ears/offear),
		"equipLabel" = H.equipment_equip_label(slot, worn, held)
	)
	if(istype(worn, /obj/item/clothing))
		var/obj/item/clothing/clothes = worn
		row["attach"] = istype(held, /obj/item/clothing/accessory) && clothes.can_attach_accessory(held)
		var/list/attachments = list()
		for(var/obj/item/clothing/accessory/A in clothes.accessories)
			attachments += list(list("name" = A.name, "ref" = REF(A)))
		row["attachments"] = attachments
	if(istype(worn, /obj/item/clothing/gloves))
		var/obj/item/clothing/gloves/gloves = worn
		row["underneath"] = gloves.ring?.name
	if(istype(worn, /obj/item/clothing/shoes/magboots))
		var/obj/item/clothing/shoes/magboots/boots = worn
		row["underneath"] = boots.shoes?.name
	return row

// Several mob_can_equip overrides move the underlying item. Only invoke those on an actual equip.
/mob/living/carbon/human/proc/equipment_equip_label(slot, obj/item/worn, obj/item/held)
	if(!held || (held.item_flags & ITEM_FLAG_NO_MOVE))
		return
	if(worn)
		if(slot == slot_shoes_str && istype(held, /obj/item/clothing/shoes/magboots) && istype(worn, /obj/item/clothing/shoes))
			var/obj/item/clothing/shoes/under_shoes = worn
			if(!under_shoes.overshoes && under_shoes.canremove)
				return "Equip"
		if(slot == slot_gloves_str && istype(held, /obj/item/clothing/gloves) && istype(worn, /obj/item/clothing/ring))
			var/obj/item/clothing/ring/under_ring = worn
			if(under_ring.undergloves && under_ring.canremove)
				return "Equip"
		return
	var/required_flags = GLOB.slot_flags_enumeration["[slot]"]
	if(!required_flags || (held.slot_flags & required_flags))
		return "Equip"

/datum/hud/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return
	var/mob/living/carbon/human/H = mymob
	if(!istype(H) || usr != H || ui.user != H || !H.canClick() || H.use_check_and_message(H, USE_ALLOW_NON_ADJACENT|USE_ALLOW_NON_ADV_TOOL_USR))
		return
	if(action == "itemCommand" && params["slot"] == "headtails")
		var/obj/item/storage/internal/skrell/headtails = H.get_headtail_storage()
		if(!headtails)
			return
		var/obj/item/stored = locate(/obj/item) in headtails
		if(stored && REF(stored) == params["itemRef"])
			stored.run_inventory_command(H, params["command"])
		return TRUE
	if(action == "pocket" && params["slot"] == "headtails")
		H.access_headtail_pocket(params)
		return TRUE
	var/key = params["slot"]
	if(!istext(key) || !(key in H.species.hud.gear))
		return
	var/slot = H.species.hud.gear[key]["slot"]
	var/is_pocket = slot == slot_l_store_str || slot == slot_r_store_str
	if(action != "openStorage" && action != "itemCommand" && is_pocket != (action == "pocket"))
		return
	if(is_pocket)
		var/obj/item/pocket_owner = H.w_uniform || H.pants
		if(!H.has_pocket_storage() || params["pocketOwnerRef"] != (pocket_owner ? REF(pocket_owner) : null))
			return TRUE
	var/obj/item/worn = H.get_equipped_item(slot)
	var/obj/item/held = H.get_active_hand()
	if(params["itemRef"] != (worn ? REF(worn) : null) || params["heldRef"] != (held ? REF(held) : null))
		return TRUE // The slot or hand changed since the player saw it.
	if(action == "itemCommand")
		worn?.run_inventory_command(H, params["command"])
		return TRUE
	var/obj/item/organ/external/active_hand = H.get_active_hand_organ()
	if(!active_hand?.is_usable())
		return
	if((worn || held) && !H.slot_is_accessible(slot, worn || held, H))
		return TRUE
	if(action == "openStorage")
		if(!worn || worn.loc != H)
			return
		worn.open_equipment_storage(H)
		return TRUE
	switch(action)
		if("pocket")
			if(!worn)
				var/obj/item/candidate = storage_candidate(held)
				if(!candidate || !H.has_organ_for_slot(slot))
					return TRUE
				if(candidate != held && (!candidate.mob_can_equip(H, slot) || !H.prepare_storage_item(held)))
					return TRUE
				if(H.has_pocket_storage() && REF(H.w_uniform || H.pants) == params["pocketOwnerRef"] && !H.get_equipped_item(slot))
					H.equip_to_slot_if_possible(candidate, slot)
				return TRUE
			if(held)
				H.ClickOn(worn, "left=1")
				return TRUE
			if(!worn.canremove || (worn.item_flags & ITEM_FLAG_NO_MOVE))
				return TRUE
			var/hand_slot = H.get_active_held_item_slot()
			if(!worn.mob_can_equip(H, hand_slot) || !H.prepare_for_slotmove(worn))
				return TRUE
			H.put_in_active_hand(worn)
			if(H.get_active_hand() == worn)
				worn.add_fingerprint(H)
			else
				H.equip_to_slot_if_possible(worn, slot)
		if("equip")
			if(H.has_organ_for_slot(slot) && H.equipment_equip_label(slot, worn, held))
				H.equip_to_slot_if_possible(held, slot)
		if("interact")
			if(worn)
				H.ClickOn(worn, params["alternate"] ? "alt=1" : "left=1")
		if("remove")
			if(!worn || held || !worn.canremove || (worn.item_flags & ITEM_FLAG_NO_MOVE) || istype(worn, /obj/item/clothing/ears/offear))
				return
			if(istype(worn, /obj/item/clothing/ears) && (worn.slot_flags & SLOT_TWOEARS))
				if(H.canUnEquip(worn))
					worn.attack_hand(H)
			else if(H.prepare_for_slotmove(worn))
				H.put_in_hands(worn)
				worn.add_fingerprint(H)
		if("detach")
			var/obj/item/clothing/clothes = worn
			if(!istype(clothes) || held || clothes.use_check_and_message(H))
				return
			for(var/obj/item/clothing/accessory/A in clothes.accessories)
				if(REF(A) == params["accessory"])
					clothes.remove_accessory(H, A)
					break
		else
			return
	return TRUE
