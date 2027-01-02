// Set a client's focus to an object and override these procs on that object to let it handle keypresses

/datum/proc/key_down(key, client/user, full_key) // Called when a key is pressed down initially
	SHOULD_CALL_PARENT(TRUE)
	SEND_SIGNAL(src, COMSIG_INPUT_KEY_DOWN, key, user, full_key)
	return

/datum/proc/key_up(key, client/user) // Called when a key is released
	SEND_SIGNAL(src, COMSIG_INPUT_KEY_UP, key, user)
	return

/datum/proc/keyLoop(client/user)// Called once every frame
	set waitfor = FALSE
	return SEND_SIGNAL(src, COMSIG_INPUT_KEY_LOOP, user, user.intended_direction | user.next_move_dir_add) & COMSIG_KB_ACTIVATED

/// Removes all existing macros before installing the current input configuration.
/client/proc/erase_all_macros()
	var/erase_output = ""
	var/list/macro_set = params2list(winget(src, "default.*", "command"))
	for(var/key in macro_set)
		var/list/split_name = splittext(key, ".")
		var/macro_name = "[split_name[1]].[split_name[2]]"
		erase_output += ";[macro_name].parent=null"
	winset(src, null, erase_output)
	special_keybind_macros.Cut()

/client/proc/set_macros()
	set waitfor = FALSE

	reset_held_keys()
	erase_all_macros()
	var/list/macro_set = SSinput.macro_set
	for(var/key in macro_set)
		var/command = macro_set[key]
		winset(src, "default-[REF(key)]", "parent=default;name=[key];command=[command]")
	update_special_keybinds()

/// Installs commands that must execute locally, without waiting for KeyDown to reach the server.
/client/proc/update_special_keybinds()
	for(var/macro_id in special_keybind_macros)
		winset(src, macro_id, "parent=null")
	special_keybind_macros.Cut()
	movement_keys = list()
	if(prefs)
		for(var/key in prefs.key_bindings_by_key)
			for(var/id in prefs.key_bindings_by_key[key])
				var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
				if(binding.movement_direction)
					movement_keys[key] = binding.movement_direction
	calculate_move_dir()
	if(!prefs || prefs.show_keybindings)
		return
	var/list/commands = list(
		ADMIN_CHANNEL = tgui_say_create_open_command(ADMIN_CHANNEL),
	)
	var/index = 0
	for(var/id in commands)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
		if(!binding?.can_use(src))
			continue
		var/command = commands[id]
		for(var/key in prefs.get_keybinding_keys(binding, hotkeys))
			var/macro_id = "default-keybinding-special-[++index]"
			winset(src, macro_id, "parent=default;name=[url_encode(format_keybinding_key(key))];command=[command]")
			special_keybind_macros += macro_id

/// Manually clears any held keys, in case due to lag or other undefined behavior a key gets stuck.
/client/verb/reset_held_keys()
	set name = "Reset-Held-Keys"
	set hidden = TRUE
	for(var/key in keys_held.Copy())
		keyUp(key)

	//In case one got stuck and the previous loop didn't clean it, somehow.
	for(var/key in keybindings_held.Copy())
		release_keybindings(key)
	key_combos_held.Cut()
	intended_direction = NONE
	next_move_dir_add = NONE
	next_move_dir_sub = NONE
	last_cardinal_direction = NONE
	pixel_shift_held = FALSE
	if(cursor_shift_held)
		SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_SHIFT, FALSE)


/client/proc/set_hotkey_mode(enabled)
	reset_held_keys()
	hotkeys = enabled
	if(prefs)
		if(prefs.initialize_keybindings() && prefs.path)
			prefs.save_preferences()
		prefs.key_bindings_by_key = prefs.get_key_bindings_by_key(prefs.keybinding_overrides[enabled ? "hotkeys" : "classic"])
	update_special_keybinds()
	winset(src, null, enabled ? "mapwindow.map.focus=true" : "input.focus=true")
