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
	var/control = "hud_equipment"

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
		ui = new /datum/tgui/equipment(user, src, "EquipmentMenu", "Equipment")
		ui.open()

/datum/asset/simple/namespaced/equipment_font
	assets = list("Pixellari.ttf" = 'interface/fonts/Pixellari.ttf')
	parents = list("equipment-font.css" = 'interface/fonts/equipment-font.css')

/datum/hud/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/namespaced/equipment_font))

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

/datum/hud/ui_data(mob/user)
	var/mob/living/carbon/human/H = mymob
	if(user != H || !istype(H))
		return list()
	var/obj/item/held = H.get_active_hand()
	var/list/slots = list()
	var/obj/item/pocket_owner = H.w_uniform || H.pants
	var/list/pockets = H.pocket_slot_data()
	var/quick_equip_key
	var/best_priority = length(GLOB.slot_equipment_priority) + 1
	for(var/key in H.species.hud.gear)
		var/list/gear = H.species.hud.gear[key]
		var/slot = gear["slot"]
		if(slot in list(slot_l_store_str, slot_r_store_str))
			continue
		var/obj/item/worn = H.get_equipped_item(slot)
		var/list/row = equipment_slot_data(H, key, gear, worn, held)
		if(pocket_owner && worn == pocket_owner)
			row["pockets"] = pockets
		slots += list(row)
		if(row["equipLabel"] && row["available"] && !row["blocker"] && (held.slot_flags & GLOB.slot_flags_enumeration["[slot]"]))
			var/priority = GLOB.slot_equipment_priority.Find(slot)
			if(priority && priority < best_priority)
				quick_equip_key = key
				best_priority = priority
	var/list/headtails = H.headtail_pocket_data()
	if(headtails)
		slots += list(list(
			"key" = headtails["key"],
			"label" = headtails["label"],
			"group" = "Personal gear",
			"item" = headtails["item"],
			"sprite" = headtails["sprite"],
			"storagePocket" = headtails,
			"available" = TRUE
		))
	return list(
		"innatePockets" = pocket_owner ? list() : pockets,
		"viewTiles" = getviewsize(H.client ? H.client.view : world.view),
		"folding" = equipment_folding,
		"slots" = slots,
		"quickEquipSlot" = quick_equip_key,
		"hands" = H.sidebar_hands(),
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
	var/held_too_large = held && !held.fits_in_pocket()
	var/can_stow_held = can_access && held && !(held.item_flags & ITEM_FLAG_NO_MOVE) && !held_too_large
	for(var/key in species.hud.gear)
		var/slot = species.hud.gear[key]["slot"]
		if(!(slot in list(slot_l_store_str, slot_r_store_str)))
			continue
		var/obj/item/stored = get_equipped_item(slot)
		pockets += list(list(
			"key" = key,
			"label" = slot == slot_l_store_str ? "Left pocket" : "Right pocket",
			"item" = stored?.name,
			"sprite" = icon2base64html(stored, sourceonly = TRUE),
			"itemRef" = stored ? REF(stored) : null,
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
	var/too_large = !stored && held && (headtails.item_exceeds_size_limit(held) || held.get_storage_cost() > headtails.max_storage_space)
	return list(
		"key" = "headtails",
		"label" = "Headtail storage",
		"item" = stored?.name,
		"sprite" = icon2base64html(stored || headtails, sourceonly = TRUE),
		"itemRef" = stored ? REF(stored) : null,
		"heldRef" = held ? REF(held) : null,
		"pocketOwnerRef" = REF(headtails),
		"canStow" = can_access && !stored && held && !too_large && !(held.item_flags & ITEM_FLAG_NO_MOVE),
		"canTake" = can_access && !held && stored?.canremove && !(stored.item_flags & ITEM_FLAG_NO_MOVE),
		"tooLarge" = too_large
	)

/datum/hud/proc/equipment_slot_data(mob/living/carbon/human/H, key, list/gear, obj/item/worn, obj/item/held)
	var/slot = gear["slot"]
	var/obj/item/blocker = H.get_slot_covering(slot, worn || held)
	var/list/row = list(
		"key" = key,
		"label" = capitalize(gear["name"]),
		"group" = gear["layer"] || "Carried equipment",
		"item" = worn?.name,
		"sprite" = icon2base64html(worn, sourceonly = TRUE),
		"description" = strip_html_properly(worn?.desc),
		"itemRef" = worn ? REF(worn) : null,
		"blocker" = blocker?.name,
		"blockerRef" = blocker ? REF(blocker) : null,
		"available" = H.has_organ_for_slot(slot),
		"removable" = worn?.canremove && !(worn.item_flags & ITEM_FLAG_NO_MOVE) && !istype(worn, /obj/item/clothing/ears/offear),
		"equipLabel" = H.equipment_equip_label(slot, worn, held)
	)
	if(istype(worn, /obj/item/clothing))
		var/obj/item/clothing/clothes = worn
		row["attach"] = istype(held, /obj/item/clothing/accessory) && length(clothes.valid_accessory_slots)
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
	if(action == "hand")
		if(istext(params["hand"]) && (params["hand"] in H.held_item_slots))
			H.select_held_item_slot(params["hand"])
		return TRUE
	if(action == "pocket" && params["slot"] == "headtails")
		H.access_headtail_pocket(params)
		return TRUE
	var/key = params["slot"]
	if(!istext(key) || !(key in H.species.hud.gear))
		return
	var/slot = H.species.hud.gear[key]["slot"]
	var/is_pocket = slot == slot_l_store_str || slot == slot_r_store_str
	if(is_pocket != (action == "pocket"))
		return
	if(is_pocket)
		var/obj/item/pocket_owner = H.w_uniform || H.pants
		if(!H.has_pocket_storage() || params["pocketOwnerRef"] != (pocket_owner ? REF(pocket_owner) : null))
			return TRUE
	var/obj/item/worn = H.get_equipped_item(slot)
	var/obj/item/held = H.get_active_hand()
	if(params["itemRef"] != (worn ? REF(worn) : null) || params["heldRef"] != (held ? REF(held) : null))
		return TRUE // The slot or hand changed since the player saw it.
	var/obj/item/organ/external/active_hand = H.get_active_hand_organ()
	if(!active_hand?.is_usable())
		return
	if((worn || held) && !H.slot_is_accessible(slot, worn || held, H))
		return TRUE
	switch(action)
		if("pocket")
			if(!worn)
				if(held && H.has_organ_for_slot(slot))
					H.equip_to_slot_if_possible(held, slot)
				return TRUE
			if(held || !worn.canremove || (worn.item_flags & ITEM_FLAG_NO_MOVE))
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
