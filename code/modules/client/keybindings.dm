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
	var/list/key_bindings_by_key = list()

/datum/preferences/proc/open_keybindings()
	client.reset_held_keys()
	show_keybindings = TRUE
	client.update_special_keybinds()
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
	keybinding_overrides = list("version" = 3, "hotkeys" = list(), "classic" = list())
	if(!islist(saved))
		return
	// Convert earlier action IDs only while loading saved preferences.
	var/static/list/previous_ids = list(
		"activate_inhand" = "self_activate",
		"stop_pulling" = "pull",
		"Say" = "say",
		"OOC" = "ooc",
		"Me" = "me",
		"Radio" = "radio",
		"Admin" = "admin_say",
		"Upwards" = "move_up",
		"Downwards" = "move_down",
		"North" = "move_north",
		"South" = "move_south",
		"East" = "move_east",
		"West" = "move_west",
		"unequip_module" = "robot_unequip",
		"module_one" = "robot_module_1",
		"module_two" = "robot_module_2",
		"module_three" = "robot_module_3",
		"toggle_move_intent" = "hold_move_intent",
		"toggle_move_intent_alt" = "toggle_move_intent",
		"target_head_cycle" = "target_head",
		"target_body_chest" = "target_chest",
		"target_r_arm" = "target_right_arm",
		"target_body_groin" = "target_groin",
		"quick screenshot" = "screenshot",
		"screenshot as" = "screenshot_as",
		"player_panel_new" = "player_panel"
	)
	for(var/mode in list("hotkeys", "classic"))
		// Migrate the original shared overrides into each independent layout once.
		var/list/source_layout = (saved["version"] in list(2, 3)) ? saved[mode] : saved
		if(!islist(source_layout))
			continue
		var/list/layout = keybinding_overrides[mode]
		for(var/id in GLOB.keybindings_by_name)
			var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
			if(!binding.can_edit)
				continue
			var/saved_id = saved["version"] == 3 ? id : (previous_ids[id] || id)
			var/list/keys = sanitize_keybinding_keys(source_layout[saved_id], TRUE)
			if(islist(keys))
				layout[id] = keys

// Preserve known bindings and add new actions only where their defaults are available.
/datum/preferences/proc/initialize_keybindings()
	var/changed = !islist(keybinding_overrides) || keybinding_overrides["version"] != 3
	if(changed)
		sanitize_keybinding_overrides()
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
	var/mode = client.hotkeys ? "hotkeys" : "classic"
	var/list/layout = keybinding_overrides[mode]
	for(var/id in GLOB.keybindings_by_name)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
		if(!binding.can_edit || (binding_id && binding_id != id))
			continue
		var/list/default_keys = client.hotkeys ? binding.hotkey_keys : binding.classic_keys
		layout[id] = default_keys ? default_keys.Copy() : list()

/datum/preferences/proc/set_keybinding_keys(binding_id, list/keys)
	var/list/layout = keybinding_overrides[client.hotkeys ? "hotkeys" : "classic"]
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
		for(var/key in get_keybinding_keys(binding, client.hotkeys))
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
	var/list/bindings_by_key = viewer.prefs.key_bindings_by_key.Copy()
	for(var/key in sortTim(bindings_by_key.Copy(), GLOBAL_PROC_REF(cmp_text_asc)))
		var/list/binding_names = list()
		for(var/id in bindings_by_key[key])
			var/singleton/keybinding/binding = GLOB.keybindings_by_name[id]
			if(binding.can_use(viewer))
				binding_names += list(list("name" = binding.full_name, "desc" = binding.description))
		if(length(binding_names))
			hotkeys += list(list("key" = format_keybinding_key(key), "bindings" = binding_names))
	return list("hotkeys" = hotkeys)

/client/verb/configure_keybindings()
	set hidden = TRUE
	if(prefs && mob)
		prefs.open_keybindings()
		prefs.ui_interact(mob)
		SStgui.update_uis(prefs)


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


/// Inverts the active key bindings for keyboard dispatch and Hotkeys Help.
/datum/preferences/proc/get_key_bindings_by_key(list/key_bindings)
	var/list/output = list()
	for(var/action in GLOB.keybindings_by_name)
		var/singleton/keybinding/binding = GLOB.keybindings_by_name[action]
		var/list/keys = binding.can_edit ? key_bindings[action] : (client.hotkeys ? binding.hotkey_keys : binding.classic_keys)
		for(var/key in keys)
			LAZYADD(output[format_keybinding_key(key)], action)
	return output
