// Input capture and shared keybinding definitions.
GLOBAL_LIST_INIT(keybindings_by_name, init_keybindings())
GLOBAL_DATUM_INIT(hotkeys_help, /datum/hotkeys_help, new)

/proc/init_keybindings()
	var/list/bindings = list()
	for(var/singleton/keybinding/binding as anything in GET_SINGLETON_SUBTYPE_LIST(/singleton/keybinding))
		if(!binding.name || bindings[binding.name])
			CRASH("Missing or duplicate keybinding ID on [binding.type]")
		bindings[binding.name] = binding
	return bindings

ABSTRACT_TYPE(/singleton/keybinding)
	var/name
	var/full_name
	var/description
	var/category
	var/list/hotkey_keys
	var/list/classic_keys
	var/movement_direction
	var/robot_only = FALSE
	var/nonrobot_only = FALSE
	var/living_only = FALSE
	var/carbon_only = FALSE
	var/admin_only = FALSE
	/// Built-in BYOND shortcuts can be listed, but cannot be rebound by the server.
	var/can_edit = TRUE
	var/keybind_signal

/singleton/keybinding/proc/can_use(client/user)
	if(!user.mob || (admin_only && !user.holder))
		return FALSE
	if((robot_only && !isrobot(user.mob)) || (nonrobot_only && isrobot(user.mob)))
		return FALSE
	return (!living_only || isliving(user.mob)) && (!carbon_only || iscarbon(user.mob))

/singleton/keybinding/Initialize()
	. = ..()
	keybind_signal = COMSIG_KB_DOWN(name)
	if(isnull(classic_keys) && islist(hotkey_keys))
		classic_keys = hotkey_keys.Copy()

/singleton/keybinding/proc/down(client/user, turf/target, mouse_x, mouse_y)
	SHOULD_CALL_PARENT(TRUE)
	var/client_action = category == "Client" || category == "Admin"
	var/mob/receiver = user.mob
	if(QDELETED(receiver))
		return TRUE
	if(SEND_SIGNAL(receiver, keybind_signal, target) & COMSIG_KB_ACTIVATED)
		return TRUE
	if(QDELETED(receiver) || user.mob != receiver)
		return TRUE
	// A separate focus owns gameplay input; client controls remain available.
	return !client_action && !movement_direction && receiver.focus != receiver

/singleton/keybinding/proc/up(client/user, turf/target)
	SHOULD_CALL_PARENT(TRUE)
	var/client_action = category == "Client" || category == "Admin"
	var/mob/receiver = user.mob
	if(!QDELETED(receiver))
		if(SEND_SIGNAL(receiver, DEACTIVATE_KEYBIND(keybind_signal), target) & COMSIG_KB_ACTIVATED)
			return TRUE
	return !client_action && (QDELETED(receiver) || receiver.focus != receiver)

/client
	var/hotkey_mode = FALSE
	var/list/keybindings_by_key = list()
	var/list/keys_held = list()
	var/list/key_combos_held = list()
	var/list/held_keybindings = list()
	var/list/held_movement_keys = list()
	var/pressed_movement_direction = 0
	/// Last cardinal input used to resolve simultaneous movement keys.
	VAR_PRIVATE/last_cardinal_direction = 0

/client/proc/set_hotkey_mode(enabled)
	reset_held_keys()
	hotkey_mode = enabled
	refresh_keybindings()
	winset(src, null, enabled ? "mapwindow.map.focus=true" : "input.focus=true")

/client/verb/configure_keybindings()
	set hidden = TRUE
	if(prefs && mob)
		prefs.open_keybindings()
		prefs.ui_interact(mob)
		SStgui.update_uis(prefs)

/client/proc/refresh_keybindings()
	reset_held_keys()
	keybindings_by_key = list()
	if(!prefs)
		return
	if(prefs.initialize_keybindings() && prefs.path)
		prefs.save_preferences()
	for(var/id in GLOB.keybindings_by_name)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
		for(var/bound_key in prefs.get_keybinding_keys(binding, hotkey_mode))
			LAZYADD(keybindings_by_key[normalize_keybinding_key(bound_key)], binding)
	var/datum/tgui/hotkeys_ui = SStgui.get_open_ui(mob, GLOB.hotkeys_help)
	hotkeys_ui?.send_update()

/// Normalize browser and BYOND key names, including modifier-only combinations.
/proc/normalize_keybinding_key(raw_key)
	if(!istext(raw_key) || !length(raw_key) || length(raw_key) > 48)
		return
	var/key_name = lowertext(raw_key)
	if(key_name == "control")
		key_name = "ctrl"
	var/prefix = ""
	for(var/modifier in list("alt", "ctrl", "shift", "numpad"))
		if(findtext(key_name, modifier, 1, length(modifier) + 1) == 1)
			prefix += modifier
			key_name = copytext(key_name, length(modifier) + 1)
	var/static/list/aliases = list("backspace" = "back", "esc" = "escape", "home" = "northwest", "end" = "southwest", "pageup" = "northeast", "pagedown" = "southeast", "arrowup" = "north", "arrowdown" = "south", "arrowleft" = "west", "arrowright" = "east", " " = "space")
	key_name = aliases[key_name] || key_name
	var/static/regex/valid_key = regex(@"^([!-~]|f([1-9]|1[0-9]|2[0-4])|north|south|east|west|northeast|northwest|southeast|southwest|center|back|enter|return|space|tab|escape|delete|insert)$")
	if((!length(key_name) && length(prefix) && prefix != "numpad") || valid_key.Find(key_name))
		return prefix + key_name

/client/verb/KeyDown(raw_key as text, mouse_x as num, mouse_y as num, view_x as num, view_y as num)
	set hidden = TRUE
	set instant = TRUE
	if(!prefs || !mob || prefs.show_keybindings)
		return
	var/key_name = normalize_keybinding_key(raw_key)
	if(!key_name || (key_name in keys_held))
		return
	// Plain text must reach the input bar before any gameplay bindings run.
	if(!hotkey_mode && length(raw_key) == 1 && !keys_held["alt"] && !keys_held["ctrl"] && !keys_held["shift"])
		winset(src, null, "input.focus=true;input.text=[url_encode(raw_key)]")
		return
	if(length(keys_held) >= MAX_HELD_KEYS)
		release_keybinding(keys_held[1])
	keys_held[key_name] = TRUE
	if(key_name == "shift")
		SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_SHIFT, TRUE)
	var/full_key = "[("alt" in keys_held) ? "alt" : ""][("ctrl" in keys_held) ? "ctrl" : ""][("shift" in keys_held) ? "shift" : ""]"
	if(!(key_name in list("alt", "ctrl", "shift")))
		full_key += key_name
	key_combos_held[key_name] = full_key
	var/list/click_data = get_keybinding_target(mouse_x, mouse_y, view_x, view_y)
	var/datum/input_focus = mob.focus
	for(var/singleton/keybinding/binding in keybindings_by_key[full_key])
		if(!binding.can_use(src))
			continue
		LAZYADD(held_keybindings[key_name], binding)
		var/handled = binding.down(src, click_data[1], click_data[2], click_data[3])
		if(handled || !(key_name in keys_held))
			break
		if(binding.movement_direction)
			held_movement_keys[key_name] = binding.movement_direction
			pressed_movement_direction |= binding.movement_direction
			break
	if(!QDELETED(input_focus) && mob?.focus == input_focus)
		input_focus.key_down(key_name, src, full_key)
	if(length(keys_held) || pressed_movement_direction)
		SSkeyboard_input.keyloop_clients |= src

/client/verb/KeyUp(raw_key as text, mouse_x as num, mouse_y as num, view_x as num, view_y as num)
	set hidden = TRUE
	set instant = TRUE
	var/key_name = normalize_keybinding_key(raw_key)
	if(key_name)
		var/list/click_data = get_keybinding_target(mouse_x, mouse_y, view_x, view_y)
		release_keybinding(key_name, click_data[1])

/client/proc/release_keybinding(key_name, turf/target)
	if(!(key_name in keys_held))
		return
	keys_held -= key_name
	if(key_name == "shift")
		SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_SHIFT, FALSE)
	var/modifier = key_name in list("alt", "ctrl", "shift")
	for(var/held_key in key_combos_held.Copy())
		var/full_key = key_combos_held[held_key]
		var/prefix = copytext(full_key, 1, length(full_key) - length(held_key) + 1)
		if(held_key != key_name && !(modifier && findtext(prefix, key_name)))
			continue
		var/list/bindings = held_keybindings[held_key]
		held_keybindings -= held_key
		key_combos_held -= held_key
		held_movement_keys -= held_key
		for(var/singleton/keybinding/binding as anything in bindings)
			binding.up(src, target)
	var/datum/input_focus = mob?.focus
	if(!QDELETED(input_focus))
		input_focus.key_up(key_name, src)
	if(!length(keys_held) && !pressed_movement_direction)
		last_cardinal_direction = 0
		SSkeyboard_input.keyloop_clients -= src

/client/verb/reset_held_keys()
	set hidden = TRUE
	pressed_movement_direction = 0
	last_cardinal_direction = 0
	for(var/key_name in keys_held.Copy())
		release_keybinding(key_name)
	if(cursor_shift_held)
		SEND_SIGNAL(src, COMSIG_CLIENT_CURSOR_SHIFT, FALSE)
	SSkeyboard_input.keyloop_clients -= src

/client/proc/process_held_keys()
	var/datum/input_focus = mob?.focus
	if(QDELETED(input_focus))
		reset_held_keys()
		return
	if(input_focus == mob && world.time < move_delay)
		return
	var/direction = pressed_movement_direction
	pressed_movement_direction = 0
	for(var/key_name in held_movement_keys)
		direction |= held_movement_keys[key_name]
	if((direction & NORTH) && (direction & SOUTH))
		direction &= ~(NORTH | SOUTH)
	if((direction & WEST) && (direction & EAST))
		direction &= ~(WEST | EAST)
	// Keep player input cardinal-only. Prefer the other axis when a second direction is pressed.
	if(!(NSCOMPONENT(direction) && EWCOMPONENT(direction)))
		last_cardinal_direction = direction
	else
		var/vertical = NSCOMPONENT(direction)
		var/horizontal = EWCOMPONENT(direction)
		if(last_cardinal_direction == vertical)
			direction = horizontal
		else if(last_cardinal_direction == horizontal)
			direction = vertical
		else
			direction = pick(vertical, horizontal)
			last_cardinal_direction = direction
	input_focus.keyLoop(src, direction)
	if(!length(keys_held) && !pressed_movement_direction)
		SSkeyboard_input.keyloop_clients -= src

/mob
	/// Receives gameplay keyboard input. Changed through set_focus().
	var/datum/focus

/mob/proc/set_focus(datum/new_focus)
	if(focus == new_focus)
		return
	client?.reset_held_keys()
	if(focus && focus != src)
		UnregisterSignal(focus, COMSIG_QDELETING)
	focus = new_focus
	if(focus && focus != src)
		RegisterSignal(focus, COMSIG_QDELETING, PROC_REF(on_focus_deleted))

/mob/proc/on_focus_deleted(datum/source)
	SIGNAL_HANDLER
	PRIVATE_PROC(TRUE)
	set_focus(src)

/datum/proc/key_down(key, client/user, full_key)
	SEND_SIGNAL(src, COMSIG_INPUT_KEY_DOWN, key, user, full_key)

/datum/proc/key_up(key, client/user)
	SEND_SIGNAL(src, COMSIG_INPUT_KEY_UP, key, user)

/datum/proc/keyLoop(client/user, direction)
	return SEND_SIGNAL(src, COMSIG_INPUT_KEY_LOOP, user, direction) & COMSIG_KB_ACTIVATED

/mob/keyLoop(client/user, direction)
	if(..())
		return TRUE
	if(user.mob == src && direction && loc)
		direction = user.client_dir(direction)
		return user.Move(get_step(src, direction), direction)

// Resolve cursor coordinates for bindings without introducing a global mouse helper.
/client/proc/get_keybinding_target(mouse_x, mouse_y, width, height)
	var/turf/origin = get_turf(eye)
	if(!origin || width <= 0 || height <= 0)
		return list(null, 0, 0)
	var/list/view_size = getviewsize(view)
	var/map_width = view_size[1] * world.icon_size
	var/map_height = view_size[2] * world.icon_size
	var/scale = min(width / map_width, height / map_height)
	var/x = (mouse_x - (width - map_width * scale) / 2) / scale - map_width / 2 + world.icon_size / 2 + pixel_x + pixel_w
	var/y = map_height / 2 - (mouse_y - (height - map_height * scale) / 2) / scale + world.icon_size / 2 - 1 + pixel_y + pixel_z
	var/turf/target = locate(clamp(origin.x + FLOOR(x / world.icon_size, 1), 1, world.maxx), clamp(origin.y + FLOOR(y / world.icon_size, 1), 1, world.maxy), origin.z)
	return list(target, MODULUS(x, world.icon_size), MODULUS(y, world.icon_size))

/client/proc/open_keybound_chat(channel)
	set waitfor = FALSE
	reset_held_keys()
	if(!mob || !prefs)
		return
	if(prefs.tgui_inputs)
		winset(src, null, "command=[tgui_say_create_open_command(channel)]")
		return
	var/mob/speaker = mob
	var/message = input(src, "Enter your message.", channel) as null|text
	if(!length(message) || QDELETED(speaker) || mob != speaker)
		return
	tgui_say.delegate_speech(message, channel)

SUBSYSTEM_DEF(keyboard_input)
	name = "Keyboard Input"
	flags = SS_TICKER | SS_NO_INIT
	wait = 1
	runlevels = RUNLEVEL_LOBBY | RUNLEVELS_DEFAULT
	var/list/keyloop_clients = list()
	var/list/currentrun = list()

/datum/controller/subsystem/keyboard_input/fire(resumed)
	if(!resumed)
		currentrun = keyloop_clients.Copy()
	while(length(currentrun))
		var/client/user = currentrun[length(currentrun)]
		currentrun.len--
		if(!QDELETED(user))
			user.process_held_keys()
		if(MC_TICK_CHECK)
			return

/client/proc/keybind_drop_item()
	var/cancelled = FALSE
	SEND_SIGNAL(mob, COMSIG_INPUT_KEY_DROP, &cancelled)
	if(cancelled)
		return
	if(iscarbon(mob))
		if(!mob.get_active_hand())
			to_chat(src, SPAN_WARNING("You have nothing to drop in your hand."))
			return
		drop_item()
	else if(isrobot(mob))
		var/obj/item/gripper/gripper = mob.get_active_hand()
		if(istype(gripper))
			gripper.drop_item()
	else
		to_chat(src, SPAN_WARNING("This mob type cannot drop items."))

/mob/proc/keybind_holster()
	if(!isliving(src) || stat)
		return

	for(var/obj/item/clothing/clothing in contents)
		var/obj/item/clothing/accessory/holster/holster
		if(istype(clothing, /obj/item/clothing/suit/armor/tactical))
			var/obj/item/clothing/suit/armor/tactical/tactical = clothing
			holster = tactical.holster
		else if(/obj/item/clothing/accessory/holster/verb/holster_verb in clothing.verbs)
			holster = clothing.get_accessory(/obj/item/clothing/accessory/holster)
		if(!holster)
			continue
		if(holster.holstered)
			holster.unholster(src)
		else
			var/obj/item/held = get_active_hand()
			if(held)
				holster.holster(held, src)
		return

/datum/preferences
	/// Versioned modern/classic layouts stored in player preferences. Empty action lists explicitly unbind them.
	var/list/keybinding_overrides = list()
	var/show_keybindings = FALSE

/datum/preferences/proc/open_keybindings()
	client.reset_held_keys()
	show_keybindings = TRUE
	hide_character_previews()

/datum/preferences/proc/get_keybinding_keys(singleton/keybinding/binding, hotkeys)
	if(!binding.can_edit)
		return hotkeys ? binding.hotkey_keys : binding.classic_keys
	var/list/layout = keybinding_overrides[hotkeys ? "hotkeys" : "classic"]
	var/list/keys = layout?[binding.name]
	return islist(keys) ? keys : list()

/datum/preferences/proc/sanitize_keybinding_overrides()
	var/list/saved
	if(istext(keybinding_overrides))
		try
			saved = json_decode(keybinding_overrides)
		catch
			saved = null
	else
		saved = keybinding_overrides
	keybinding_overrides = list("version" = 2, "hotkeys" = list(), "classic" = list())
	if(!islist(saved))
		return
	for(var/mode in list("hotkeys", "classic"))
		// Migrate the original shared overrides into each independent layout once.
		var/list/source_layout = saved["version"] == 2 ? saved[mode] : saved
		if(!islist(source_layout))
			continue
		var/list/layout = keybinding_overrides[mode]
		for(var/id in GLOB.keybindings_by_name)
			var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
			if(!binding.can_edit)
				continue
			var/list/keys = sanitize_keybinding_keys(source_layout[id], TRUE)
			if(islist(keys))
				layout[id] = keys

// Preserve known bindings and add new actions only where their defaults are available.
/datum/preferences/proc/initialize_keybindings()
	if(!islist(keybinding_overrides) || keybinding_overrides["version"] != 2)
		sanitize_keybinding_overrides()
	var/changed = FALSE
	var/list/conflicts = list()
	for(var/mode in list("hotkeys", "classic"))
		var/list/layout = keybinding_overrides[mode]
		var/list/occupied = list()
		for(var/id in GLOB.keybindings_by_name)
			var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
			var/list/keys = binding.can_edit ? layout[id] : (mode == "hotkeys" ? binding.hotkey_keys : binding.classic_keys)
			for(var/key in keys)
				LAZYADD(occupied[normalize_keybinding_key(key)], binding)
		for(var/id in GLOB.keybindings_by_name)
			var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
			if(!binding.can_edit || (id in layout))
				continue
			var/list/keys = list()
			var/list/default_keys = mode == "hotkeys" ? binding.hotkey_keys : binding.classic_keys
			for(var/default_key in default_keys)
				var/key = normalize_keybinding_key(default_key)
				var/available = TRUE
				for(var/singleton/keybinding/other in occupied[key])
					if(binding.conflicts_with(other))
						available = FALSE
						break
				if(!available)
					conflicts |= "[binding.full_name] ([mode])"
					continue
				keys |= key
				LAZYADD(occupied[key], binding)
			layout[id] = keys
			changed = TRUE
	if(length(conflicts) && client)
		to_chat(client, SPAN_WARNING("Some new keybinding defaults conflict with your saved controls and were left unbound: [english_list(conflicts)]. Open Keybindings in Preferences to assign them."))
	return changed

/singleton/keybinding/proc/conflicts_with(singleton/keybinding/other)
	if((robot_only && other.nonrobot_only) || (nonrobot_only && other.robot_only))
		return FALSE
	if((carbon_only && other.robot_only) || (robot_only && other.carbon_only))
		return FALSE
	return TRUE

/datum/preferences/proc/reset_keybindings(binding_id)
	var/mode = client.hotkey_mode ? "hotkeys" : "classic"
	var/list/layout = keybinding_overrides[mode]
	for(var/id in GLOB.keybindings_by_name)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
		if(!binding.can_edit || (binding_id && binding_id != id))
			continue
		var/list/default_keys = client.hotkey_mode ? binding.hotkey_keys : binding.classic_keys
		layout[id] = default_keys ? default_keys.Copy() : list()

/datum/preferences/proc/set_keybinding_keys(binding_id, list/keys)
	var/list/layout = keybinding_overrides[client.hotkey_mode ? "hotkeys" : "classic"]
	layout[binding_id] = keys

/datum/preferences/proc/sanitize_keybinding_keys(list/keys, truncate = FALSE)
	if(!islist(keys) || (!truncate && length(keys) > MAX_KEYBINDING_KEYS))
		return
	var/list/reserved_keys = list()
	for(var/id in GLOB.keybindings_by_name)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
		if(binding.can_edit)
			continue
		for(var/key in (binding.hotkey_keys | binding.classic_keys))
			reserved_keys |= normalize_keybinding_key(key)
	var/list/valid_keys = list()
	for(var/raw_key in keys)
		var/key_name = normalize_keybinding_key(raw_key)
		if(!key_name || !isnull(keys[raw_key]) || (key_name in reserved_keys))
			return
		valid_keys |= key_name
		if(length(valid_keys) >= MAX_KEYBINDING_KEYS)
			break
	return valid_keys

/datum/preferences/proc/keybinding_ui_data()
	var/list/bindings = list()
	for(var/id in GLOB.keybindings_by_name)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
		var/list/keys = list()
		for(var/key in get_keybinding_keys(binding, client.hotkey_mode))
			keys += format_keybinding_key(key)
		bindings[id] = keys
	return bindings

/// Display BYOND key names with their modifier prefixes intact for tgstation's TGUI.
/proc/format_keybinding_key(key)
	var/remainder = lowertext(key)
	var/prefixes = ""
	var/static/list/key_names = list("Alt", "Ctrl", "Shift", "Numpad", "North", "South", "East", "West", "Northeast", "Northwest", "Southeast", "Southwest", "Center", "Back", "Enter", "Return", "Space", "Tab", "Escape", "Delete", "Insert")
	for(var/index in 1 to 4)
		var/prefix = key_names[index]
		if(findtext(remainder, prefix, 1, length(prefix) + 1) == 1)
			prefixes += prefix
			remainder = copytext(remainder, length(prefix) + 1)
	for(var/index in 5 to length(key_names))
		var/key_name = key_names[index]
		if(remainder == lowertext(key_name))
			return prefixes + key_name
	return prefixes + uppertext(remainder)

// The tgstation Keybindings page loads its registry metadata as an asset.
/datum/asset/simple/keybindings

/datum/asset/simple/keybindings/register()
	var/list/keybindings = list()
	for(var/id in GLOB.keybindings_by_name)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
		var/category = uppertext(binding.category)
		if(!keybindings[category])
			keybindings[category] = list()
		keybindings[category][id] = list(
			"name" = binding.full_name,
			"description" = binding.description,
			"can_edit" = binding.can_edit,
			"default" = binding.hotkey_keys || list(),
		)
	var/filename = "data/keybindings.json"
	fdel(filename)
	rustg_file_write(json_encode(keybindings), filename)
	assets = list("keybindings.json" = fcopy_rsc(filename))
	fdel(filename)
	return ..()

// Hotkeys Help window ported from tgstation.
/datum/hotkeys_help/ui_state(mob/user)
	return GLOB.always_state

/datum/hotkeys_help/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HotkeysHelp", "Hotkeys", ui_x = 500, ui_y = 800)
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/hotkeys_help/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action == "open_keybindings" && ui.user?.client?.prefs)
		ui.user.client.configure_keybindings()
		ui.close()
		return TRUE

/datum/hotkeys_help/ui_data(mob/user)
	var/list/hotkeys = list()
	var/client/viewer = user.client
	if(!viewer)
		return list("hotkeys" = hotkeys)
	var/list/bindings_by_key = viewer.keybindings_by_key.Copy()
	for(var/key in sortTim(bindings_by_key.Copy(), GLOBAL_PROC_REF(cmp_text_asc)))
		var/list/binding_names = list()
		for(var/singleton/keybinding/binding in bindings_by_key[key])
			if(binding.can_use(viewer))
				binding_names += list(list("name" = binding.full_name, "desc" = binding.description))
		if(length(binding_names))
			hotkeys += list(list("key" = format_keybinding_key(key), "bindings" = binding_names))
	return list("hotkeys" = hotkeys)
