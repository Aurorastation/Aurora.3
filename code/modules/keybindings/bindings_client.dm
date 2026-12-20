// Clients aren't datums so we have to define these procs indpendently.
// These verbs are called for all key press and release events
/client/verb/keyDown(_key as text, mousepos_x as num, mousepos_y as num, sizex as num, sizey as num)
	set name = "keyDown"
	set hidden = TRUE
	set instant = TRUE

	client_keysend_amount += 1

	var/cache = client_keysend_amount

	if(keysend_tripped && next_keysend_trip_reset <= world.time)
		keysend_tripped = FALSE

	if(next_keysend_reset <= world.time)
		client_keysend_amount = 0
		next_keysend_reset = world.time + (1 SECONDS)

	//The "tripped" system is to confirm that flooding is still happening after one spike
	//not entirely sure how byond commands interact in relation to lag
	//don't want to kick people if a lag spike results in a huge flood of commands being sent
	if(cache >= MAX_KEYPRESS_AUTOKICK)
		if(!keysend_tripped)
			keysend_tripped = TRUE
			next_keysend_trip_reset = world.time + (2 SECONDS)
		else
			to_chat(src, SPAN_DANGER("Flooding keysends! This could have been caused by lag, or due to a plugged-in game controller. You have been disconnected from the server automatically."))
			log_admin("Client [ckey] was just autokicked for flooding keysends; likely abuse but potentially lagspike.")
			message_admins("Client [ckey] was just autokicked for flooding keysends; likely abuse but potentially lagspike.")
			qdel(src)
			return

	///Check if the key is short enough to even be a real key
	if(LAZYLEN(_key) > MAX_KEYPRESS_COMMANDLENGTH)
		to_chat(src, SPAN_DANGER("Invalid KeyDown detected! You have been disconnected from the server automatically."))
		log_admin("Client [ckey] just attempted to send an invalid keypress. Keymessage was over [MAX_KEYPRESS_COMMANDLENGTH] characters, autokicking due to likely abuse.")
		message_admins("Client [ckey] just attempted to send an invalid keypress. Keymessage was over [MAX_KEYPRESS_COMMANDLENGTH] characters, autokicking due to likely abuse.")
		qdel(src)
		return

	if(keys_held[_key])
		return

	if(length(keys_held) >= HELD_KEY_BUFFER_LENGTH && !keys_held[_key])
		keyUp(keys_held[1], mousepos_x, mousepos_y, sizex, sizey) //We are going over the number of possible held keys, so let's remove the first one.

	//the time a key was pressed isn't actually used anywhere (as of 2019-9-10) but this allows easier access usage/checking
	keys_held[_key] = max(world.time, 1)
	if(_key == "Shift")
		SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_SHIFT, TRUE)

	// Client-level keybindings are ones anyone should be able to do at any time
	// Things like taking screenshots, hitting tab, and adminhelps.
	var/AltMod = keys_held["Alt"] ? "Alt" : ""
	var/CtrlMod = keys_held["Ctrl"] ? "Ctrl" : ""
	var/ShiftMod = keys_held["Shift"] ? "Shift" : ""
	var/full_key
	switch(_key)
		if("Alt", "Ctrl", "Shift")
			full_key = "[AltMod][CtrlMod][ShiftMod]"
		else
			if(AltMod || CtrlMod || ShiftMod)
				full_key = "[AltMod][CtrlMod][ShiftMod][_key]"
			else
				full_key = _key

	//Focus Chat failsafe. Overrides movement checks to prevent WASD.
	if(!hotkeys && length(_key) == 1 && !AltMod && !CtrlMod && (!ShiftMod || !length(prefs.key_bindings_by_key[full_key])))
		keys_held -= _key
		winset(src, null, "input.focus=true;input.text=[url_encode(_key)]")
		return

	key_combos_held[_key] = full_key

	var/movement = movement_keys[full_key]
	if(movement)
		calculate_move_dir()
		if(!movement_locked && !(next_move_dir_sub & movement))
			next_move_dir_add |= movement

	var/list/click_data = get_loc_from_mousepos(mousepos_x, mousepos_y, sizex, sizey, src)

	var/keycount = 0
	for(var/kb_name in prefs.key_bindings_by_key[full_key])
		keycount++
		var/singleton/keybinding/kb = GLOB.keybindings_by_name[kb_name]
		if(kb.can_use(src) && kb.down(src, click_data[1], click_data[2], click_data[3]))
			if(keys_held[_key])
				LAZYADD(keybindings_held[_key], kb_name)
			if(keycount >= MAX_COMMANDS_PER_KEY)
				break

	holder?.key_down(_key, src, full_key)
	mob.focus?.key_down(_key, src, full_key)
	SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_UPDATE)

/client/verb/keyUp(_key as text, mousepos_x as num, mousepos_y as num, sizex as num, sizey as num)
	set name = "keyUp"
	set hidden = TRUE
	set instant = TRUE

	if(!keys_held[_key])
		return

	var/key_combo = key_combos_held[_key]
	key_combos_held -= _key
	keys_held -= _key
	if(_key == "Shift")
		SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_SHIFT, FALSE)

	var/list/click_data
	//manual calls of keyup
	if(mousepos_x && mousepos_y)
		click_data = get_loc_from_mousepos(mousepos_x, mousepos_y, sizex, sizey, src)
	release_keybindings(_key, click_data?[1])
	if(_key == "Alt" || _key == "Ctrl" || _key == "Shift")
		for(var/held_key in key_combos_held)
			if(findtext(key_combos_held[held_key], _key))
				release_keybindings(held_key, click_data?[1])

	var/movement = intended_direction | movement_keys[key_combo || _key]
	calculate_move_dir()
	movement &= ~intended_direction
	if(!movement_locked && !(next_move_dir_add & movement))
		next_move_dir_sub |= movement
	holder?.key_up(_key, src)
	mob.focus?.key_up(_key, src)
	SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_UPDATE)

/// Release only the actions that ran on key-down, even if bindings or permissions changed meanwhile.
/client/proc/release_keybindings(key, turf/target)
	var/list/activated = keybindings_held[key]
	keybindings_held -= key
	for(var/kb_name in activated)
		var/singleton/keybinding/kb = GLOB.keybindings_by_name[kb_name]
		kb.up(src, target)
