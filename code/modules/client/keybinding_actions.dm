/singleton/keybinding/swap_hands_row
	name = "swap_hands_row"
	full_name = "Swap Hands / Cycle Modules"
	category = "Inventory"
	hotkey_keys = list("X", "CtrlX")
	classic_keys = list("CtrlX")

/singleton/keybinding/swap_hands_row/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.swap_hand()
	return TRUE

/singleton/keybinding/drop_item
	name = "drop_item"
	full_name = "Drop Item"
	category = "Inventory"
	hotkey_keys = list("Q", "CtrlQ", "Northwest")
	classic_keys = list("CtrlQ", "Northwest")
	nonrobot_only = TRUE

/singleton/keybinding/drop_item/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.keybind_drop_item()
	return TRUE

/singleton/keybinding/robot_drop_item
	name = "robot_drop_item"
	full_name = "Drop Gripped Item"
	category = "Silicon"
	hotkey_keys = list("Northwest")
	classic_keys = list("CtrlQ", "Northwest")
	robot_only = TRUE

/singleton/keybinding/robot_drop_item/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.keybind_drop_item()
	return TRUE

/singleton/keybinding/self_activate
	name = "activate_inhand"
	full_name = "Activate Held Object"
	category = "Inventory"
	hotkey_keys = list("Z", "CtrlZ")
	classic_keys = list("CtrlZ")

/singleton/keybinding/self_activate/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.mode()
	return TRUE

/singleton/keybinding/quick_equip
	name = "quick_equip"
	full_name = "Quick Equip"
	category = "Inventory"
	hotkey_keys = list("E", "CtrlE")
	classic_keys = list("CtrlE")

/singleton/keybinding/quick_equip/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/carbon/human/human = user.mob
	if(ishuman(human))
		human.quick_equip()
	return TRUE

/singleton/keybinding/holster
	name = "holster"
	full_name = "Holster / Draw"
	category = "Inventory"
	hotkey_keys = list("CtrlH")
	classic_keys = list("CtrlH")

/singleton/keybinding/holster/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.keybind_holster()
	return TRUE

/singleton/keybinding/pull
	name = "stop_pulling"
	full_name = "Stop Pulling / Release Grabs"
	category = "Inventory"
	hotkey_keys = list("H", "Delete")
	classic_keys = list("Delete")

/singleton/keybinding/pull/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/list/grabs = user.mob.get_active_grabs()
	for(var/obj/item/grab/grab as anything in grabs)
		grab.current_grab.let_go(grab)
	if(!length(grabs))
		to_chat(user, SPAN_NOTICE("You are not pulling anything."))
	return TRUE

/singleton/keybinding/toggle_throw_mode
	name = "toggle_throw_mode"
	full_name = "Toggle Throw Mode"
	category = "Combat"
	hotkey_keys = list("R", "CtrlR", "Southwest")
	classic_keys = list("CtrlR", "Southwest")

/singleton/keybinding/toggle_throw_mode/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	if(istype(operator))
		operator.toggle_throw_mode()
	return TRUE

/singleton/keybinding/unique_gun_action
	name = "unique_gun_action"
	full_name = "Gun Unique Action"
	category = "Combat"
	hotkey_keys = list("V", "CtrlV")
	classic_keys = list("CtrlV")

/singleton/keybinding/unique_gun_action/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	if(istype(operator))
		operator.unique_action()
	return TRUE

/singleton/keybinding/toggle_firing_mode
	name = "toggle_firing_mode"
	full_name = "Toggle Firing Mode"
	category = "Combat"
	hotkey_keys = list("ShiftV")
	classic_keys = list("CtrlShiftV")

/singleton/keybinding/toggle_firing_mode/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	if(istype(operator))
		operator.toggle_firing_mode()
	return TRUE

/singleton/keybinding/aim_mode
	name = "aim_mode"
	full_name = "Toggle Gun Targeting"
	category = "Combat"
	hotkey_keys = list("J", "CtrlJ")
	classic_keys = list()

/singleton/keybinding/aim_mode/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.toggle_gun_mode()
	return TRUE

/singleton/keybinding/intent_left
	name = "intent_left"
	full_name = "Intent: Previous"
	category = "Combat"
	hotkey_keys = list("F", "CtrlF")
	classic_keys = list("CtrlF")

/singleton/keybinding/intent_left/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("left")
	return TRUE

/singleton/keybinding/intent_right
	name = "intent_right"
	full_name = "Intent: Next"
	category = "Combat"
	hotkey_keys = list("G", "CtrlG", "Insert")
	classic_keys = list("CtrlG", "Insert")

/singleton/keybinding/intent_right/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("right")
	return TRUE

/singleton/keybinding/say
	name = SAY_CHANNEL
	full_name = "In-Character Say (IC)"
	category = "Communication"
	hotkey_keys = list("T", "CtrlT")
	classic_keys = list("CtrlT")

/singleton/keybinding/say/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_SAY]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(SAY_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/ooc
	name = OOC_CHANNEL
	full_name = "Out Of Character Say (OOC)"
	category = "Communication"
	hotkey_keys = list("O", "CtrlO")
	classic_keys = list("CtrlO")

/singleton/keybinding/ooc/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_OOC]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(OOC_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/me
	name = ME_CHANNEL
	full_name = "Custom Emote (/Me)"
	category = "Communication"
	hotkey_keys = list("M", "5", "F4")
	classic_keys = list("F4")

/singleton/keybinding/me/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_ME]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(ME_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/move_up
	name = "Upwards"
	full_name = "Move Up a Level"
	category = "Movement"
	hotkey_keys = list("Northeast", ",", "CtrlNortheast")
	classic_keys = list("Northeast", "CtrlNortheast")

/singleton/keybinding/move_up/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.up()
	return TRUE

/singleton/keybinding/move_down
	name = "Downwards"
	full_name = "Move Down a Level"
	category = "Movement"
	hotkey_keys = list("Southeast", ".", "CtrlSoutheast")
	classic_keys = list("Southeast", "CtrlSoutheast")

/singleton/keybinding/move_down/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.down()
	return TRUE

/singleton/keybinding/robot_unequip
	name = "unequip_module"
	full_name = "Deselect Borg Module"
	category = "Silicon"
	hotkey_keys = list("Q", "CtrlQ")
	classic_keys = list()
	robot_only = TRUE

/singleton/keybinding/robot_unequip/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.cmd_unequip_module()
	return TRUE

/singleton/keybinding/robot_intent_left
	name = "robot_intent_left"
	full_name = "Intent: Previous (Borg)"
	category = "Silicon"
	hotkey_keys = list("4", "Ctrl4")
	classic_keys = list("Ctrl4")
	robot_only = TRUE

/singleton/keybinding/robot_intent_left/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("left")
	return TRUE

/singleton/keybinding/intent_help
	name = "intent_help"
	full_name = "Intent: Help"
	category = "Combat"
	hotkey_keys = list("1", "Ctrl1")
	classic_keys = list("Ctrl1")
	nonrobot_only = TRUE

/singleton/keybinding/intent_help/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("help")
	return TRUE

/singleton/keybinding/intent_disarm
	name = "intent_disarm"
	full_name = "Intent: Disarm"
	category = "Combat"
	hotkey_keys = list("2", "Ctrl2")
	classic_keys = list("Ctrl2")
	nonrobot_only = TRUE

/singleton/keybinding/intent_disarm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("disarm")
	return TRUE

/singleton/keybinding/intent_grab
	name = "intent_grab"
	full_name = "Intent: Grab"
	category = "Combat"
	hotkey_keys = list("3", "Ctrl3")
	classic_keys = list("Ctrl3")
	nonrobot_only = TRUE

/singleton/keybinding/intent_grab/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("grab")
	return TRUE

/singleton/keybinding/intent_harm
	name = "intent_harm"
	full_name = "Intent: Harm"
	category = "Combat"
	hotkey_keys = list("4", "Ctrl4")
	classic_keys = list("Ctrl4")
	nonrobot_only = TRUE

/singleton/keybinding/intent_harm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("harm")
	return TRUE

/singleton/keybinding/robot_module_1
	name = "module_one"
	full_name = "Select Borg Module 1"
	category = "Silicon"
	hotkey_keys = list("1", "Ctrl1")
	classic_keys = list("Ctrl1")
	robot_only = TRUE

/singleton/keybinding/robot_module_1/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.toggle_module(1)
	return TRUE

/singleton/keybinding/robot_module_2
	name = "module_two"
	full_name = "Select Borg Module 2"
	category = "Silicon"
	hotkey_keys = list("2", "Ctrl2")
	classic_keys = list("Ctrl2")
	robot_only = TRUE

/singleton/keybinding/robot_module_2/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.toggle_module(2)
	return TRUE

/singleton/keybinding/robot_module_3
	name = "module_three"
	full_name = "Select Borg Module 3"
	category = "Silicon"
	hotkey_keys = list("3", "Ctrl3")
	classic_keys = list("Ctrl3")
	robot_only = TRUE

/singleton/keybinding/robot_module_3/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.toggle_module(3)
	return TRUE

/singleton/keybinding/target_head
	name = "target_head_cycle"
	full_name = "Target head"
	category = "Combat"
	hotkey_keys = list("Numpad8")
	classic_keys = list("CtrlNumpad8")

/singleton/keybinding/target_head/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_HEAD, BP_EYES, BP_MOUTH))
	return TRUE

/singleton/keybinding/target_chest
	name = "target_body_chest"
	full_name = "Target chest"
	category = "Combat"
	hotkey_keys = list("Numpad5")
	classic_keys = list("CtrlNumpad5")

/singleton/keybinding/target_chest/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_CHEST))
	return TRUE

/singleton/keybinding/target_right_arm
	name = "target_r_arm"
	full_name = "Target right arm"
	category = "Combat"
	hotkey_keys = list("Numpad4")
	classic_keys = list("CtrlNumpad4")

/singleton/keybinding/target_right_arm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_R_ARM, BP_R_HAND))
	return TRUE

/singleton/keybinding/target_left_arm
	name = "target_left_arm"
	full_name = "Target left arm"
	category = "Combat"
	hotkey_keys = list("Numpad6")
	classic_keys = list("CtrlNumpad6")

/singleton/keybinding/target_left_arm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_L_ARM, BP_L_HAND))
	return TRUE

/singleton/keybinding/target_groin
	name = "target_body_groin"
	full_name = "Target groin"
	category = "Combat"
	hotkey_keys = list("Numpad2")
	classic_keys = list("CtrlNumpad2")

/singleton/keybinding/target_groin/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_GROIN))
	return TRUE

/singleton/keybinding/target_right_leg
	name = "target_right_leg"
	full_name = "Target right leg"
	category = "Combat"
	hotkey_keys = list("Numpad1")
	classic_keys = list("CtrlNumpad1")

/singleton/keybinding/target_right_leg/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_R_LEG, BP_R_FOOT))
	return TRUE

/singleton/keybinding/target_left_leg
	name = "target_left_leg"
	full_name = "Target left leg"
	category = "Combat"
	hotkey_keys = list("Numpad3")
	classic_keys = list("CtrlNumpad3")

/singleton/keybinding/target_left_leg/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_L_LEG, BP_L_FOOT))
	return TRUE

/singleton/keybinding/move_north
	name = "North"
	full_name = "Move North"
	category = "Movement"
	hotkey_keys = list("W", "North", "CtrlW")
	classic_keys = list("North", "CtrlW")
	movement_direction = NORTH

/singleton/keybinding/face_north
	name = "face_north"
	full_name = "Face North"
	category = "Movement"
	hotkey_keys = list("CtrlNorth")
	classic_keys = list("CtrlNorth")

/singleton/keybinding/face_north/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(NORTH))
	return TRUE

/singleton/keybinding/lock_north
	name = "lock_north"
	full_name = "Lock Facing North"
	category = "Movement"
	hotkey_keys = list("AltNorth")
	classic_keys = list("AltNorth")

/singleton/keybinding/lock_north/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(NORTH))
	return TRUE

/singleton/keybinding/move_south
	name = "South"
	full_name = "Move South"
	category = "Movement"
	hotkey_keys = list("S", "South", "CtrlS")
	classic_keys = list("South", "CtrlS")
	movement_direction = SOUTH

/singleton/keybinding/face_south
	name = "face_south"
	full_name = "Face South"
	category = "Movement"
	hotkey_keys = list("CtrlSouth")
	classic_keys = list("CtrlSouth")

/singleton/keybinding/face_south/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(SOUTH))
	return TRUE

/singleton/keybinding/lock_south
	name = "lock_south"
	full_name = "Lock Facing South"
	category = "Movement"
	hotkey_keys = list("AltSouth")
	classic_keys = list("AltSouth")

/singleton/keybinding/lock_south/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(SOUTH))
	return TRUE

/singleton/keybinding/move_west
	name = "West"
	full_name = "Move West"
	category = "Movement"
	hotkey_keys = list("A", "West", "CtrlA")
	classic_keys = list("West", "CtrlA")
	movement_direction = WEST

/singleton/keybinding/face_west
	name = "face_west"
	full_name = "Face West"
	category = "Movement"
	hotkey_keys = list("CtrlWest")
	classic_keys = list("CtrlWest")

/singleton/keybinding/face_west/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(WEST))
	return TRUE

/singleton/keybinding/lock_west
	name = "lock_west"
	full_name = "Lock Facing West"
	category = "Movement"
	hotkey_keys = list("AltWest")
	classic_keys = list("AltWest")

/singleton/keybinding/lock_west/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(WEST))
	return TRUE

/singleton/keybinding/move_east
	name = "East"
	full_name = "Move East"
	category = "Movement"
	hotkey_keys = list("D", "East", "CtrlD")
	classic_keys = list("East", "CtrlD")
	movement_direction = EAST

/singleton/keybinding/face_east
	name = "face_east"
	full_name = "Face East"
	category = "Movement"
	hotkey_keys = list("CtrlEast")
	classic_keys = list("CtrlEast")

/singleton/keybinding/face_east/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(EAST))
	return TRUE

/singleton/keybinding/lock_east
	name = "lock_east"
	full_name = "Lock Facing East"
	category = "Movement"
	hotkey_keys = list("AltEast")
	classic_keys = list("AltEast")

/singleton/keybinding/lock_east/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(EAST))
	return TRUE

/singleton/keybinding/resist
	name = "resist"
	full_name = "Resist"
	category = "Combat"
	hotkey_keys = list("B")
	classic_keys = list("CtrlB")
	living_only = TRUE

/singleton/keybinding/resist/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.resist()
	return TRUE

/singleton/keybinding/rest
	name = "rest"
	full_name = "Rest / Get Up"
	category = "Movement"
	hotkey_keys = list("U")
	classic_keys = list("CtrlU")
	living_only = TRUE

/singleton/keybinding/rest/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.lay_down()
	return TRUE

/singleton/keybinding/hold_move_intent
	name = "toggle_move_intent"
	full_name = "Hold to Switch Walk / Run"
	category = "Movement"
	hotkey_keys = list("C")
	classic_keys = list("CtrlC")
	description = "Switch movement intent while held; release to switch back."
	living_only = TRUE

/singleton/keybinding/hold_move_intent/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.toggle_run_intent()
	return TRUE

/singleton/keybinding/hold_move_intent/up(client/user, turf/target)
	if(..())
		return
	if(isliving(user.mob))
		var/mob/living/operator = user.mob
		operator.toggle_run_intent()

/singleton/keybinding/toggle_move_intent
	name = "toggle_move_intent_alt"
	full_name = "Toggle Walk / Run"
	category = "Movement"
	hotkey_keys = list()
	classic_keys = list()
	living_only = TRUE

/singleton/keybinding/toggle_move_intent/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.toggle_run_intent()
	return TRUE

/singleton/keybinding/internals
	name = "internals"
	full_name = "Toggle Internals"
	category = "Inventory"
	hotkey_keys = list("I")
	classic_keys = list("CtrlI")
	carbon_only = TRUE

/singleton/keybinding/internals/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/carbon/operator = user.mob
	operator.internals?.Click()
	return TRUE

/singleton/keybinding/gun_safety
	name = "gun_safety"
	full_name = "Toggle Gun Safety"
	category = "Combat"
	hotkey_keys = list("CtrlSpace")
	classic_keys = list("CtrlSpace")
	living_only = TRUE

/singleton/keybinding/gun_safety/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/obj/item/gun/weapon = user.mob.get_active_hand()
	if(istype(weapon) && weapon.has_safety && !weapon.use_check(user.mob, USE_FORCE_SRC_IN_USER))
		weapon.toggle_safety(user.mob)
	return TRUE

/singleton/keybinding/eject_ammunition
	name = "eject_ammunition"
	full_name = "Eject Ammunition"
	category = "Combat"
	hotkey_keys = list("ShiftR")
	classic_keys = list("CtrlShiftR")
	living_only = TRUE

/singleton/keybinding/eject_ammunition/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/obj/item/gun/weapon = user.mob.get_active_hand()
	if(istype(weapon) && weapon.has_eject_action())
		weapon.eject(user.mob)
	return TRUE

/singleton/keybinding/radio
	name = RADIO_CHANNEL
	full_name = "IC Radio (;)"
	category = "Communication"
	hotkey_keys = list("Y")
	classic_keys = list("CtrlY")

/singleton/keybinding/radio/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_RADIO]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(RADIO_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/whisper
	name = "whisper"
	full_name = "Whisper"
	category = "Communication"
	hotkey_keys = list("ShiftT")
	classic_keys = list("CtrlShiftT")
	living_only = TRUE

/singleton/keybinding/whisper/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_WHISPER]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(WHISPER_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/looc
	name = "looc"
	full_name = "Local Out Of Character Say (LOOC)"
	category = "Communication"
	hotkey_keys = list("L")
	classic_keys = list("CtrlL")

/singleton/keybinding/looc/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_LOOC]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(LOOC_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/toggle_input_focus
	name = "toggle_input_focus"
	full_name = "Switch Map / Input Focus"
	description = "Switch focus between the map and input bar without changing your control mode."
	category = "Client"
	hotkey_keys = list("Tab")
	classic_keys = list("Tab")

/singleton/keybinding/toggle_input_focus/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.reset_held_keys()
	winset(user, null, "input.focus=true?mapwindow.map.focus=true:input.focus=true")
	return TRUE

/singleton/keybinding/release_keys
	name = "release_keys"
	full_name = "Release Held Keys"
	category = "Client"
	hotkey_keys = list("Escape")
	classic_keys = list("Escape")

/singleton/keybinding/release_keys/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.reset_held_keys()
	return TRUE

/singleton/keybinding/admin_help
	name = "admin_help"
	full_name = "Admin Help"
	category = "Client"
	hotkey_keys = list("F1")
	classic_keys = list("F1")

/singleton/keybinding/admin_help/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.reset_held_keys()
	user.adminhelp()
	return TRUE

/singleton/keybinding/byond_options
	name = "byond_options"
	full_name = "BYOND Options"
	category = "Client"
	hotkey_keys = list("CtrlShiftF1")
	classic_keys = list("CtrlShiftF1")

/singleton/keybinding/byond_options/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	winset(user, null, "command=.options")
	return TRUE

/singleton/keybinding/screenshot
	name = "quick screenshot"
	full_name = "Quick Screenshot"
	category = "Client"
	hotkey_keys = list("F2")
	classic_keys = list("F2")
	description = "Built-in BYOND screenshot shortcut; cannot be rebound."
	can_edit = FALSE

/singleton/keybinding/screenshot/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	// BYOND handles this built-in shortcut directly.
	return TRUE

/singleton/keybinding/screenshot_as
	name = "screenshot as"
	full_name = "Save Screenshot As"
	category = "Client"
	hotkey_keys = list("ShiftF2")
	classic_keys = list("ShiftF2")
	description = "Built-in BYOND screenshot shortcut; cannot be rebound."
	can_edit = FALSE

/singleton/keybinding/screenshot_as/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	// BYOND handles this built-in shortcut directly.
	return TRUE

/singleton/keybinding/minimal_hud
	name = "minimal_hud"
	full_name = "Cycle HUD Visibility"
	category = "Client"
	hotkey_keys = list("F12")
	classic_keys = list("F12")

/singleton/keybinding/minimal_hud/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.button_pressed_F12()
	return TRUE

/singleton/keybinding/graphics_hardware
	name = "graphics_hardware"
	full_name = "Enable Hardware Graphics"
	category = "Client"
	hotkey_keys = list("CtrlShiftG")
	classic_keys = list("CtrlShiftG")

/singleton/keybinding/graphics_hardware/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	winset(user, null, "command=.configure graphics-hwmode on")
	return TRUE

/singleton/keybinding/admin_say
	name = ADMIN_CHANNEL
	full_name = "Admin Say"
	category = "Admin"
	hotkey_keys = list("F3", "F5")
	classic_keys = list("F3", "F5")
	admin_only = TRUE

/singleton/keybinding/admin_say/can_use(client/user)
	return ..() && (user.holder.rights & R_ADMIN)

/singleton/keybinding/player_panel
	name = "player_panel_new"
	full_name = "Player Panel"
	category = "Admin"
	hotkey_keys = list("F6")
	classic_keys = list("F6")
	admin_only = TRUE

/singleton/keybinding/player_panel/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.player_panel_modern()
	return TRUE

/singleton/keybinding/admin_pm
	name = "admin_pm"
	full_name = "Admin PM"
	category = "Admin"
	hotkey_keys = list("F7")
	classic_keys = list("F7")
	admin_only = TRUE

/singleton/keybinding/admin_pm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.cmd_admin_pm_panel()
	return TRUE

/singleton/keybinding/invisimin
	name = "invisimin"
	full_name = "Admin Invisibility"
	category = "Admin"
	hotkey_keys = list("F8")
	classic_keys = list("F8")
	admin_only = TRUE

/singleton/keybinding/invisimin/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.invisimin()
	return TRUE
