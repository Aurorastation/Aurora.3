/// Contextual controls for the gun in the active hand.
/datum/hud/proc/update_gun_actions()
	if(!mymob?.client)
		return
	mymob.client.screen -= gun_actions
	toolbar?.queue_update()
	if(!ishuman(mymob))
		for(var/atom/movable/screen/gun_action/button in gun_actions)
			button.master = null
		mymob.update_held_item_screen_locs()
		return

	var/obj/item/gun/gun = mymob.get_active_hand()
	if(!istype(gun))
		var/list/controlled = list()
		SEND_SIGNAL(mymob, COMSIG_MOB_GET_MOUNTED_GUN, controlled)
		gun = controlled["gun"]
	if(!length(gun_actions) && (istype(gun) || length(mymob.get_held_items())))
		for(var/action_type in list("safety", "unique action", "eject", "fire mode", "scope", "reload"))
			var/atom/movable/screen/gun_action/button = new
			button.action_type = action_type
			gun_actions += button
	if(!istype(gun) || QDELETED(gun))
		for(var/atom/movable/screen/gun_action/button in gun_actions)
			button.master = null
		mymob.update_held_item_screen_locs()
		return

	// Scoping hides the inventory HUD; keep these controls available to unzoom.
	if(hud_shown != 1 && !gun.zoom)
		for(var/atom/movable/screen/gun_action/button in gun_actions)
			button.master = null
		mymob.update_held_item_screen_locs()
		return

	var/next_button_x = 0
	var/show_native = !toolbar?.active || !hud_shown
	for(var/atom/movable/screen/gun_action/button in gun_actions)
		button.master = gun
		if(!button.update_icon())
			button.master = null
			continue
		if(!show_native)
			continue
		// Place the visible edge after the previous button.
		var/list/bounds = button.get_sprite_bounds(button.icon_state)
		var/screen_x_offset = 16 + next_button_x - bounds[1]
		button.screen_loc = "CENTER-1:[screen_x_offset],SOUTH+1:14"
		button.pixel_x = 0
		next_button_x += bounds[3]
		mymob.client.screen |= button
	mymob.update_held_item_screen_locs()

/atom/movable/screen/gun_action
	icon = 'icons/hud/action_buttons/gun_actions.dmi'
	layer = HUD_ABOVE_ITEM_LAYER
	var/action_type

/atom/movable/screen/gun_action/Click(location, control, params)
	var/mob/living/user = usr
	var/obj/item/gun/gun = master
	if(!istype(user) || !istype(gun) || QDELETED(gun))
		return
	if(user.next_move >= world.time || !gun.can_use_gun_action(user))
		return
	switch(action_type)
		if("safety")
			if(gun.has_safety)
				gun.toggle_safety(user)
		if("fire mode")
			gun.toggle_firing_mode(user)
		if("scope")
			var/scope_action = gun.get_scope_action()
			if(scope_action)
				call(gun, scope_action)()
		if("unique action")
			gun.unique_action(user)
		if("eject")
			if(gun.has_eject_action())
				gun.eject(user)
		if("reload")
			gun.reload_action(user)
	user.hud_used?.update_gun_actions()

/atom/movable/screen/gun_action/update_icon()
	var/obj/item/gun/gun = master
	if(!istype(gun))
		return FALSE
	var/list/details = action_details(gun)
	if(!details)
		return FALSE
	ClearOverlays()
	icon_state = details["state"]
	name = details["label"]
	return TRUE

/// Describe a control without rebinding the active hand's screen object.
/atom/movable/screen/gun_action/proc/action_details(obj/item/gun/gun)
	switch(action_type)
		if("safety")
			if(gun.has_safety)
				var/safe = gun.safety()
				return list("state" = "safety[safe ? 1 : 0]", "label" = "Toggle Gun Safety ([safe ? "on" : "off"])")
		if("fire mode")
			if(length(gun.firemodes) > 1)
				var/datum/firemode/mode = gun.firemodes[gun.sel_mode]
				return list("state" = gun.get_firemode_action_icon(mode), "label" = "Toggle Firing Mode ([mode.name])")
		if("scope")
			if(gun.get_scope_action())
				return list("state" = "scope[gun.zoom ? 1 : 0]", "label" = "Use Scope ([gun.zoom ? "on" : "off"])")
		if("eject")
			if(gun.has_eject_action())
				return list("state" = "eject", "label" = "Eject Ammo")
		if("unique action")
			if(gun.has_unique_gun_action)
				var/obj/item/gun/projectile/ballistic_gun = gun
				var/label = istype(ballistic_gun) && ballistic_gun.persistent_chamber ? "Rack" : "Unique Action"
				return list("state" = "unique_action", "label" = label)
		if("reload")
			var/label = gun.get_reload_action_name()
			if(label)
				return list("state" = "unique_action", "label" = label)

/// Cached visible bounds: left padding, bottom padding, width, height (in pixels).
/// Include every frame of the supplied animations so their widest frame also fits.
/atom/movable/screen/gun_action/proc/get_sprite_bounds(state)
	var/static/list/bounds_cache = list()
	var/cache_key = "[icon]:[state]"
	if(bounds_cache[cache_key])
		return bounds_cache[cache_key]

	var/min_x = 32
	var/min_y = 32
	var/max_x = 0
	var/max_y = 0
	var/frame_count = 1
	switch(state)
		if("fire mode")
			frame_count = 7
		if("scope")
			frame_count = 6
		if("safety")
			frame_count = 9
	for(var/frame_number in 1 to frame_count)
		var/icon/sprite = icon(icon, state, frame = frame_number)
		for(var/x in 1 to sprite.Width())
			for(var/y in 1 to sprite.Height())
				if(!sprite.GetPixel(x, y))
					continue
				min_x = min(min_x, x)
				min_y = min(min_y, y)
				max_x = max(max_x, x)
				max_y = max(max_y, y)

	var/list/bounds
	if(max_x)
		bounds = list(min_x - 1, min_y - 1, max_x - min_x + 1, max_y - min_y + 1)
	else
		bounds = list(0, 0, 32, 32)
	bounds_cache[cache_key] = bounds
	return bounds

/atom/movable/screen/gun_action/proc/sidebar_sprite(state)
	var/static/list/sprite_cache = list()
	var/cache_key = "[icon]:[state]"
	if(!sprite_cache[cache_key])
		var/list/bounds = get_sprite_bounds(state)
		var/icon/sprite = icon(icon, state, frame = 1)
		sprite.Crop(bounds[1] + 1, bounds[2] + 1, bounds[1] + bounds[3], bounds[2] + bounds[4])
		sprite_cache[cache_key] = icon2base64html(sprite, sourceonly = TRUE)
	return sprite_cache[cache_key]

/// Find the existing scope verb rather than bypassing individual guns' checks.
/obj/item/gun/proc/get_scope_action()
	if(!zoomdevicename)
		return
	if(("has_scope" in vars) && !vars["has_scope"])
		return
	for(var/verb_path in verbs)
		if(copytext("[verb_path]", -6) == "/scope")
			return verb_path

/obj/item/gun/proc/get_firemode_action_icon(datum/firemode/mode)
	if(mode.button_icon_state)
		return mode.button_icon_state
	var/mode_name = lowertext(mode.name)
	if(findtext(mode_name, "stun"))
		return "mode_stun"
	if(findtext(mode_name, "destroy"))
		return "mode_destroy"
	if(findtext(mode_name, "lethal") || mode_name == "kill")
		return "mode_kill"
	if(mode.settings["use_launcher"])
		return "mode_grenade"
	if(can_autofire)
		return "mode_auto"
	if(burst > 1)
		return "mode_burst"
	if(!istype(src, /obj/item/gun/energy))
		return "mode_semi"
	return "fire mode"

/// Refresh state changes made through verbs, shortcuts, or automatic mode switches.
/obj/item/gun/proc/update_gun_actions()
	var/mob/user = get_gun_user()
	if(user)
		user.hud_used?.update_gun_actions()

/// Shared authorization for held and operated weapon controls.
/obj/item/gun/proc/can_use_gun_action(mob/user)
	// Installed guns are inside their support, which validates the operator's reach.
	if(QDELETED(user) || use_check(user, USE_ALLOW_NON_ADJACENT))
		return FALSE
	if(loc == user && user.get_active_hand() == src)
		return TRUE
	var/list/controlled = list()
	SEND_SIGNAL(user, COMSIG_MOB_GET_MOUNTED_GUN, controlled)
	return controlled["gun"] == src

/obj/item/gun/proc/get_reload_action_name()
	return null

/obj/item/gun/proc/reload_action(mob/user)
	return FALSE
