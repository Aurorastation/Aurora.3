ABSTRACT_TYPE(/singleton/keybinding/admin)
	category = CATEGORY_ADMIN
	weight = WEIGHT_ADMIN
	admin_only = TRUE

ABSTRACT_TYPE(/singleton/keybinding/storyteller)
	category = CATEGORY_STORYTELLER
	weight = WEIGHT_DEAD
	hotkey_keys = list()

/singleton/keybinding/storyteller/can_use(client/user)
	return ..() && isstoryteller(user.mob)

ABSTRACT_TYPE(/singleton/keybinding/client)
	category = CATEGORY_CLIENT
	weight = WEIGHT_HIGHEST

ABSTRACT_TYPE(/singleton/keybinding/client/communication)
	category = CATEGORY_COMMUNICATION

ABSTRACT_TYPE(/singleton/keybinding/movement)
	category = CATEGORY_MOVEMENT
	weight = WEIGHT_HIGHEST

ABSTRACT_TYPE(/singleton/keybinding/robot)
	category = CATEGORY_ROBOT
	weight = WEIGHT_ROBOT
	robot_only = TRUE

ABSTRACT_TYPE(/singleton/keybinding/mob)
	category = CATEGORY_HUMAN
	weight = WEIGHT_MOB

ABSTRACT_TYPE(/singleton/keybinding/mob/target)

ABSTRACT_TYPE(/singleton/keybinding/living)
	category = CATEGORY_HUMAN
	weight = WEIGHT_MOB

ABSTRACT_TYPE(/singleton/keybinding/human)
	category = CATEGORY_HUMAN
	weight = WEIGHT_MOB

ABSTRACT_TYPE(/singleton/keybinding/dextrous)
	category = CATEGORY_DEXTROUS
	weight = WEIGHT_MOB

ABSTRACT_TYPE(/singleton/keybinding/carbon)
	category = CATEGORY_CARBON
	weight = WEIGHT_MOB

/singleton/keybinding/dextrous/swap_hands_row
	name = "swap_hands_row"
	full_name = "Swap Hands (Horizontal)"
	hotkey_keys = list("X", "CtrlX")
	classic_keys = list("CtrlX")

/singleton/keybinding/dextrous/swap_hands_row/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.swap_hand()
	return TRUE

/singleton/keybinding/dextrous/drop_item
	name = "drop_item"
	full_name = "Drop Item"
	hotkey_keys = list("Q", "CtrlQ", "Northwest")
	classic_keys = list("CtrlQ", "Northwest")
	nonrobot_only = TRUE

/singleton/keybinding/dextrous/drop_item/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.keybind_drop_item()
	return TRUE

/singleton/keybinding/robot/drop_item
	name = "robot_drop_item"
	full_name = "Drop Gripped Item"
	hotkey_keys = list("Northwest")
	classic_keys = list("CtrlQ", "Northwest")
	robot_only = TRUE

/singleton/keybinding/robot/drop_item/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.keybind_drop_item()
	return TRUE

/singleton/keybinding/dextrous/activate_inhand
	name = "activate_inhand"
	full_name = "Activate in-hand"
	hotkey_keys = list("Z", "CtrlZ")
	classic_keys = list("CtrlZ")

/singleton/keybinding/dextrous/activate_inhand/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.mode()
	return TRUE

/singleton/keybinding/human/quick_equip
	name = "quick_equip"
	full_name = "Quick equip"
	hotkey_keys = list("E", "CtrlE")
	classic_keys = list("CtrlE")

/singleton/keybinding/human/quick_equip/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/carbon/human/human = user.mob
	if(ishuman(human))
		human.quick_equip()
	return TRUE

/singleton/keybinding/human/holster
	name = "holster"
	full_name = "Holster / Draw"
	hotkey_keys = list("CtrlH")
	classic_keys = list("CtrlH")

/singleton/keybinding/human/holster/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.keybind_holster()
	return TRUE

/singleton/keybinding/mob/stop_pulling
	name = "stop_pulling"
	full_name = "Stop pulling"
	hotkey_keys = list("H", "Delete")
	classic_keys = list("Delete")

/singleton/keybinding/mob/stop_pulling/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/list/grabs = user.mob.get_active_grabs()
	for(var/obj/item/grab/grab as anything in grabs)
		grab.current_grab.let_go(grab)
	if(!length(grabs))
		to_chat(user, SPAN_NOTICE("You are not pulling anything."))
	return TRUE

/singleton/keybinding/living/toggle_throw_mode
	name = "toggle_throw_mode"
	full_name = "Toggle throw mode"
	hotkey_keys = list("R", "CtrlR", "Southwest")
	classic_keys = list("CtrlR", "Southwest")

/singleton/keybinding/living/toggle_throw_mode/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	if(istype(operator))
		operator.toggle_throw_mode()
	return TRUE

/singleton/keybinding/living/unique_action
	name = "unique_action"
	full_name = "Perform unique action"
	description = "Performs the held gun's special action."
	hotkey_keys = list("Space")
	classic_keys = list("Space")

/singleton/keybinding/living/unique_action/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	if(istype(operator))
		operator.unique_action()
	return TRUE

/singleton/keybinding/living/toggle_firing_mode
	name = "toggle_firing_mode"
	full_name = "Toggle Firing Mode"
	hotkey_keys = list("ShiftSpace")
	classic_keys = list("ShiftSpace")

/singleton/keybinding/living/toggle_firing_mode/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	if(istype(operator))
		operator.toggle_firing_mode()
	return TRUE

/singleton/keybinding/living/aim_mode
	name = "aim_mode"
	full_name = "Toggle Gun Targeting"
	hotkey_keys = list("J", "CtrlJ")
	classic_keys = list()

/singleton/keybinding/living/aim_mode/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.toggle_gun_mode()
	return TRUE

/singleton/keybinding/living/intent_left
	name = "intent_left"
	full_name = "Intent: Previous"
	hotkey_keys = list("F", "CtrlF")
	classic_keys = list("CtrlF")

/singleton/keybinding/living/intent_left/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("left")
	return TRUE

/singleton/keybinding/living/intent_right
	name = "intent_right"
	full_name = "Intent: Next"
	hotkey_keys = list("G", "CtrlG", "Insert")
	classic_keys = list("CtrlG", "Insert")

/singleton/keybinding/living/intent_right/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("right")
	return TRUE

/singleton/keybinding/client/communication/say
	name = SAY_CHANNEL
	full_name = "IC Say"
	hotkey_keys = list("T", "CtrlT")
	classic_keys = list("CtrlT")

/singleton/keybinding/client/communication/say/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_SAY]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(SAY_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/client/communication/ooc
	name = OOC_CHANNEL
	full_name = "Out Of Character Say (OOC)"
	hotkey_keys = list("O", "CtrlO")
	classic_keys = list("CtrlO")

/singleton/keybinding/client/communication/ooc/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_OOC]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(OOC_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/client/communication/me
	name = ME_CHANNEL
	full_name = "Custom Emote (/Me)"
	hotkey_keys = list("M", "5", "F4")
	classic_keys = list("F4")

/singleton/keybinding/client/communication/me/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_ME]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(ME_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/movement/up
	name = "Upwards"
	full_name = "Move Upwards"
	hotkey_keys = list("Northeast", ",", "CtrlNortheast")
	classic_keys = list("Northeast", "CtrlNortheast")

/singleton/keybinding/movement/up/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.up()
	return TRUE

/singleton/keybinding/movement/down
	name = "Downwards"
	full_name = "Move Downwards"
	hotkey_keys = list("Southeast", ".", "CtrlSoutheast")
	classic_keys = list("Southeast", "CtrlSoutheast")

/singleton/keybinding/movement/down/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.down()
	return TRUE

/singleton/keybinding/robot/unequip_module
	name = "unequip_module"
	full_name = "Unequip module"
	hotkey_keys = list("Q", "CtrlQ")
	classic_keys = list()
	robot_only = TRUE

/singleton/keybinding/robot/unequip_module/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.cmd_unequip_module()
	return TRUE

/singleton/keybinding/robot/intent_left
	name = "robot_intent_left"
	full_name = "Intent: Previous (Borg)"
	hotkey_keys = list("4", "Ctrl4")
	classic_keys = list("Ctrl4")
	robot_only = TRUE

/singleton/keybinding/robot/intent_left/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("left")
	return TRUE

/singleton/keybinding/living/intent_help
	name = "intent_help"
	full_name = "Intent: Help"
	hotkey_keys = list("1", "Ctrl1")
	classic_keys = list("Ctrl1")
	nonrobot_only = TRUE

/singleton/keybinding/living/intent_help/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("help")
	return TRUE

/singleton/keybinding/living/intent_disarm
	name = "intent_disarm"
	full_name = "Intent: Disarm"
	hotkey_keys = list("2", "Ctrl2")
	classic_keys = list("Ctrl2")
	nonrobot_only = TRUE

/singleton/keybinding/living/intent_disarm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("disarm")
	return TRUE

/singleton/keybinding/living/intent_grab
	name = "intent_grab"
	full_name = "Intent: Grab"
	hotkey_keys = list("3", "Ctrl3")
	classic_keys = list("Ctrl3")
	nonrobot_only = TRUE

/singleton/keybinding/living/intent_grab/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("grab")
	return TRUE

/singleton/keybinding/living/intent_harm
	name = "intent_harm"
	full_name = "Intent: Harm"
	hotkey_keys = list("4", "Ctrl4")
	classic_keys = list("Ctrl4")
	nonrobot_only = TRUE

/singleton/keybinding/living/intent_harm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.a_intent_change("harm")
	return TRUE

/singleton/keybinding/robot/module1
	name = "module_one"
	full_name = "Toggle module 1"
	hotkey_keys = list("1", "Ctrl1")
	classic_keys = list("Ctrl1")
	robot_only = TRUE

/singleton/keybinding/robot/module1/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.toggle_module(1)
	return TRUE

/singleton/keybinding/robot/module2
	name = "module_two"
	full_name = "Toggle module 2"
	hotkey_keys = list("2", "Ctrl2")
	classic_keys = list("Ctrl2")
	robot_only = TRUE

/singleton/keybinding/robot/module2/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.toggle_module(2)
	return TRUE

/singleton/keybinding/robot/module3
	name = "module_three"
	full_name = "Toggle module 3"
	hotkey_keys = list("3", "Ctrl3")
	classic_keys = list("Ctrl3")
	robot_only = TRUE

/singleton/keybinding/robot/module3/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/silicon/robot/robot = user.mob
	robot.toggle_module(3)
	return TRUE

/singleton/keybinding/mob/target/head_cycle
	name = "target_head_cycle"
	full_name = "Target: Cycle head"
	hotkey_keys = list("Numpad8")
	classic_keys = list("CtrlNumpad8")

/singleton/keybinding/mob/target/head_cycle/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_HEAD, BP_EYES, BP_MOUTH))
	return TRUE

/singleton/keybinding/mob/target/body_chest
	name = "target_body_chest"
	full_name = "Target: Body"
	hotkey_keys = list("Numpad5")
	classic_keys = list("CtrlNumpad5")

/singleton/keybinding/mob/target/body_chest/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_CHEST))
	return TRUE

/singleton/keybinding/mob/target/right_arm
	name = "target_r_arm"
	full_name = "Target: Right arm"
	hotkey_keys = list("Numpad4")
	classic_keys = list("CtrlNumpad4")

/singleton/keybinding/mob/target/right_arm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_R_ARM, BP_R_HAND))
	return TRUE

/singleton/keybinding/mob/target/left_arm
	name = "target_left_arm"
	full_name = "Target: Left arm"
	hotkey_keys = list("Numpad6")
	classic_keys = list("CtrlNumpad6")

/singleton/keybinding/mob/target/left_arm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_L_ARM, BP_L_HAND))
	return TRUE

/singleton/keybinding/mob/target/body_groin
	name = "target_body_groin"
	full_name = "Target: Groin"
	hotkey_keys = list("Numpad2")
	classic_keys = list("CtrlNumpad2")

/singleton/keybinding/mob/target/body_groin/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_GROIN))
	return TRUE

/singleton/keybinding/mob/target/right_leg
	name = "target_right_leg"
	full_name = "Target: Right leg"
	hotkey_keys = list("Numpad1")
	classic_keys = list("CtrlNumpad1")

/singleton/keybinding/mob/target/right_leg/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_R_LEG, BP_R_FOOT))
	return TRUE

/singleton/keybinding/mob/target/left_leg
	name = "target_left_leg"
	full_name = "Target: Left leg"
	hotkey_keys = list("Numpad3")
	classic_keys = list("CtrlNumpad3")

/singleton/keybinding/mob/target/left_leg/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.toggle_zone_sel(list(BP_L_LEG, BP_L_FOOT))
	return TRUE

/singleton/keybinding/movement/north
	name = "North"
	full_name = "Move North"
	hotkey_keys = list("W", "North", "CtrlW")
	classic_keys = list("North", "CtrlW")
	movement_direction = NORTH

/singleton/keybinding/mob/pixel_shift
	name = "pixel_shift"
	full_name = "Pixel shift"
	description = "Displace your sprite within your current tile"
	hotkey_keys = list("`")
	classic_keys = list("`")
	carbon_only = TRUE

/singleton/keybinding/mob/pixel_shift/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.pixel_shift_held = TRUE
	return TRUE

/singleton/keybinding/mob/pixel_shift/up(client/user, turf/target)
	if(..())
		return
	user.pixel_shift_held = FALSE

/singleton/keybinding/mob/face_north
	name = "face_north"
	full_name = "Face North"
	hotkey_keys = list("CtrlNorth")
	classic_keys = list("CtrlNorth")

/singleton/keybinding/mob/face_north/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(NORTH))
	return TRUE

/singleton/keybinding/mob/lock_north
	name = "lock_north"
	full_name = "Lock Facing North"
	hotkey_keys = list("AltNorth")
	classic_keys = list("AltNorth")

/singleton/keybinding/mob/lock_north/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(NORTH))
	return TRUE

/singleton/keybinding/movement/south
	name = "South"
	full_name = "Move South"
	hotkey_keys = list("S", "South", "CtrlS")
	classic_keys = list("South", "CtrlS")
	movement_direction = SOUTH

/singleton/keybinding/mob/face_south
	name = "face_south"
	full_name = "Face South"
	hotkey_keys = list("CtrlSouth")
	classic_keys = list("CtrlSouth")

/singleton/keybinding/mob/face_south/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(SOUTH))
	return TRUE

/singleton/keybinding/mob/lock_south
	name = "lock_south"
	full_name = "Lock Facing South"
	hotkey_keys = list("AltSouth")
	classic_keys = list("AltSouth")

/singleton/keybinding/mob/lock_south/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(SOUTH))
	return TRUE

/singleton/keybinding/movement/west
	name = "West"
	full_name = "Move West"
	hotkey_keys = list("A", "West", "CtrlA")
	classic_keys = list("West", "CtrlA")
	movement_direction = WEST

/singleton/keybinding/mob/face_west
	name = "face_west"
	full_name = "Face West"
	hotkey_keys = list("CtrlWest")
	classic_keys = list("CtrlWest")

/singleton/keybinding/mob/face_west/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(WEST))
	return TRUE

/singleton/keybinding/mob/lock_west
	name = "lock_west"
	full_name = "Lock Facing West"
	hotkey_keys = list("AltWest")
	classic_keys = list("AltWest")

/singleton/keybinding/mob/lock_west/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(WEST))
	return TRUE

/singleton/keybinding/movement/east
	name = "East"
	full_name = "Move East"
	hotkey_keys = list("D", "East", "CtrlD")
	classic_keys = list("East", "CtrlD")
	movement_direction = EAST

/singleton/keybinding/mob/face_east
	name = "face_east"
	full_name = "Face East"
	hotkey_keys = list("CtrlEast")
	classic_keys = list("CtrlEast")

/singleton/keybinding/mob/face_east/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.facedir(user.client_dir(EAST))
	return TRUE

/singleton/keybinding/mob/lock_east
	name = "lock_east"
	full_name = "Lock Facing East"
	hotkey_keys = list("AltEast")
	classic_keys = list("AltEast")

/singleton/keybinding/mob/lock_east/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.set_face_dir(user.client_dir(EAST))
	return TRUE

/singleton/keybinding/living/resist
	name = "resist"
	full_name = "Resist"
	hotkey_keys = list("B")
	classic_keys = list("CtrlB")
	living_only = TRUE

/singleton/keybinding/living/resist/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.resist()
	return TRUE

/singleton/keybinding/living/rest
	name = "rest"
	full_name = "Rest"
	hotkey_keys = list("U")
	classic_keys = list("CtrlU")
	living_only = TRUE

/singleton/keybinding/living/rest/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.lay_down()
	return TRUE

/singleton/keybinding/living/toggle_move_intent
	name = "toggle_move_intent"
	full_name = "Hold to toggle move intent"
	hotkey_keys = list("C")
	classic_keys = list("CtrlC")
	description = "Switch movement intent while held; release to switch back."
	living_only = TRUE

/singleton/keybinding/living/toggle_move_intent/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.toggle_run_intent()
	return TRUE

/singleton/keybinding/living/toggle_move_intent/up(client/user, turf/target)
	if(..())
		return
	if(isliving(user.mob))
		var/mob/living/operator = user.mob
		operator.toggle_run_intent()

/singleton/keybinding/living/toggle_move_intent_alt
	name = "toggle_move_intent_alt"
	full_name = "press to cycle move intent"
	hotkey_keys = list()
	classic_keys = list()
	living_only = TRUE

/singleton/keybinding/living/toggle_move_intent_alt/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/operator = user.mob
	operator.toggle_run_intent()
	return TRUE

/singleton/keybinding/carbon/internals
	name = "internals"
	full_name = "Toggle Internals"
	hotkey_keys = list("I")
	classic_keys = list("CtrlI")
	carbon_only = TRUE

/singleton/keybinding/carbon/internals/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/living/carbon/operator = user.mob
	operator.internals?.Click()
	return TRUE

/singleton/keybinding/living/gun_safety
	name = "gun_safety"
	full_name = "Toggle Gun Safety"
	hotkey_keys = list("CtrlSpace")
	classic_keys = list("CtrlSpace")
	living_only = TRUE

/singleton/keybinding/living/gun_safety/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/obj/item/gun/weapon = user.mob.get_active_hand()
	if(istype(weapon) && weapon.has_safety && !weapon.use_check(user.mob, USE_FORCE_SRC_IN_USER))
		weapon.toggle_safety(user.mob)
	return TRUE

/singleton/keybinding/living/eject_ammunition
	name = "eject_ammunition"
	full_name = "Eject Ammunition"
	hotkey_keys = list("ShiftR")
	classic_keys = list("CtrlShiftR")
	living_only = TRUE

/singleton/keybinding/living/eject_ammunition/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/obj/item/gun/weapon = user.mob.get_active_hand()
	if(istype(weapon) && user.mob.next_move < world.time && weapon.can_use_gun_action(user.mob) && weapon.has_eject_action())
		weapon.eject(user.mob)
		user.mob.hud_used?.update_gun_actions()
	return TRUE

/singleton/keybinding/client/communication/radio
	name = RADIO_CHANNEL
	full_name = "IC Radio (;)"
	hotkey_keys = list("Y")
	classic_keys = list("CtrlY")

/singleton/keybinding/client/communication/radio/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_RADIO]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(RADIO_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/client/communication/whisper
	name = WHISPER_CHANNEL
	full_name = "IC Whisper"
	hotkey_keys = list("ShiftT")
	classic_keys = list("CtrlShiftT")
	living_only = TRUE

/singleton/keybinding/client/communication/whisper/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_WHISPER]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(WHISPER_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/client/communication/looc
	name = LOOC_CHANNEL
	full_name = "Local Out Of Character Say (LOOC)"
	hotkey_keys = list("L")
	classic_keys = list("CtrlL")

/singleton/keybinding/client/communication/looc/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(!user.prefs.tgui_inputs)
		winset(user, null, "command=[VERB_LOOC]")
		return TRUE
	winset(user, null, "command=[user.tgui_say_create_open_command(LOOC_CHANNEL)]")
	winset(user, SKIN_TGUISAY_BROWSER, "focus=true")
	return TRUE

/singleton/keybinding/client/toggle_input_focus
	name = "toggle_input_focus"
	full_name = "Switch Map / Input Focus"
	description = "Switch focus between the map and input bar without changing your control mode."
	hotkey_keys = list("Tab")
	classic_keys = list("Tab")

/singleton/keybinding/client/toggle_input_focus/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.reset_held_keys()
	winset(user, null, "input.focus=true?mapwindow.map.focus=true:input.focus=true")
	return TRUE

/singleton/keybinding/client/release_keys
	name = "release_keys"
	full_name = "Release Held Keys"
	hotkey_keys = list("Escape")
	classic_keys = list("Escape")

/singleton/keybinding/client/release_keys/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.reset_held_keys()
	return TRUE

/singleton/keybinding/client/admin_help
	name = "admin_help"
	full_name = "Admin Help"
	hotkey_keys = list("F1")
	classic_keys = list("F1")

/singleton/keybinding/client/admin_help/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.reset_held_keys()
	user.adminhelp()
	return TRUE

/singleton/keybinding/client/byond_options
	name = "byond_options"
	full_name = "BYOND Options"
	hotkey_keys = list("CtrlShiftF1")
	classic_keys = list("CtrlShiftF1")

/singleton/keybinding/client/byond_options/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	winset(user, null, "command=.options")
	return TRUE

/singleton/keybinding/client/screenshot
	name = "quick screenshot"
	full_name = "Quick Screenshot"
	hotkey_keys = list("F2")
	classic_keys = list("F2")
	description = "Built-in BYOND screenshot shortcut; cannot be rebound."
	can_edit = FALSE

/singleton/keybinding/client/screenshot/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	// BYOND handles this built-in shortcut directly.
	return TRUE

/singleton/keybinding/client/screenshot_as
	name = "screenshot as"
	full_name = "Save Screenshot as"
	hotkey_keys = list("ShiftF2")
	classic_keys = list("ShiftF2")
	description = "Built-in BYOND screenshot shortcut; cannot be rebound."
	can_edit = FALSE

/singleton/keybinding/client/screenshot_as/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	// BYOND handles this built-in shortcut directly.
	return TRUE

/singleton/keybinding/client/minimal_hud
	name = "minimal_hud"
	full_name = "Minimal HUD"
	hotkey_keys = list("F12")
	classic_keys = list("F12")

/singleton/keybinding/client/minimal_hud/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.mob.button_pressed_F12()
	return TRUE

/singleton/keybinding/client/graphics_hardware
	name = "graphics_hardware"
	full_name = "Enable Hardware Graphics"
	hotkey_keys = list("CtrlShiftG")
	classic_keys = list("CtrlShiftG")

/singleton/keybinding/client/graphics_hardware/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	winset(user, null, "command=.configure graphics-hwmode on")
	return TRUE

/singleton/keybinding/admin/admin_say
	name = ADMIN_CHANNEL
	full_name = "Admin say"
	hotkey_keys = list("F3")
	classic_keys = list("F5")
	admin_only = TRUE

/singleton/keybinding/admin/admin_say/can_use(client/user)
	return ..() && (user.holder.rights & R_ADMIN)

/singleton/keybinding/admin/player_panel
	name = "player_panel_new"
	full_name = "Player Panel New"
	hotkey_keys = list("F6")
	classic_keys = list("F6")
	admin_only = TRUE

/singleton/keybinding/admin/player_panel/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.player_panel_modern()
	return TRUE

/singleton/keybinding/admin/admin_pm
	name = "admin_pm"
	full_name = "Admin PM"
	hotkey_keys = list("CtrlF7")
	classic_keys = list("CtrlF7")
	admin_only = TRUE

/singleton/keybinding/admin/admin_pm/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.cmd_admin_pm_panel()
	return TRUE

/singleton/keybinding/admin/invisimin
	name = "invisimin"
	full_name = "Admin invisibility"
	hotkey_keys = list("F8")
	classic_keys = list("F8")
	admin_only = TRUE

/singleton/keybinding/admin/invisimin/can_use(client/user)
	return ..() && (/client/proc/invisimin in user.verbs)

/singleton/keybinding/admin/invisimin/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.invisimin()
	return TRUE

/singleton/keybinding/admin/admin_ghost
	name = "admin_ghost"
	full_name = "Aghost"
	description = "Go ghost"
	hotkey_keys = list("F5")
	classic_keys = list("CtrlF5")

/singleton/keybinding/admin/admin_ghost/can_use(client/user)
	return ..() && (/client/proc/admin_ghost in user.verbs)

/singleton/keybinding/admin/admin_ghost/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.admin_ghost()
	return TRUE

/singleton/keybinding/admin/toggle_buildmode_self
	name = "toggle_buildmode_self"
	full_name = "Toggle Buildmode Self"
	description = "Toggles buildmode"
	hotkey_keys = list("F7")
	admin_only = FALSE

/singleton/keybinding/admin/toggle_buildmode_self/can_use(client/user)
	return ..() && (isstoryteller(user.mob) || (user.holder && (/client/proc/togglebuildmodeself in user.verbs)))

/singleton/keybinding/admin/toggle_buildmode_self/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	if(isstoryteller(user.mob))
		var/mob/abstract/ghost/storyteller/storyteller = user.mob
		storyteller.toggle_build_mode()
	else
		user.togglebuildmodeself()
	return TRUE

/singleton/keybinding/admin/stealthmode
	name = "stealth_mode"
	full_name = "Stealth mode"
	description = "Enters stealth mode"
	hotkey_keys = list("CtrlF8")

/singleton/keybinding/admin/stealthmode/can_use(client/user)
	return ..() && (/client/proc/stealth in user.verbs)

/singleton/keybinding/admin/stealthmode/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.stealth()
	return TRUE

/singleton/keybinding/admin/deadsay
	name = "dsay"
	full_name = "deadsay"
	description = "Allows you to send a message to dead chat"
	hotkey_keys = list("F10")

/singleton/keybinding/admin/deadsay/can_use(client/user)
	return ..() && (/client/proc/dsay in user.verbs)

/singleton/keybinding/admin/deadsay/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	winset(user, null, "command=Dsay")
	return TRUE

/singleton/keybinding/admin/deadmin
	name = "deadmin"
	full_name = "Deadmin"
	description = "Shed your admin powers"
	hotkey_keys = list()

/singleton/keybinding/admin/deadmin/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.deadmin_self()
	return TRUE

/singleton/keybinding/admin/readmin
	name = "readmin"
	full_name = "Readmin"
	description = "Regain your admin powers"
	hotkey_keys = list()
	admin_only = FALSE

/singleton/keybinding/admin/readmin/can_use(client/user)
	return ..() && user.deadmin_holder && (/client/proc/readmin_self in user.verbs)

/singleton/keybinding/admin/readmin/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	user.readmin_self()
	return TRUE

/singleton/keybinding/storyteller/storyteller_panel
	name = "storyteller_panel"
	full_name = "Storyteller Panel"
	description = "Open the object, turf, and mob creation panel."

/singleton/keybinding/storyteller/storyteller_panel/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.storyteller_panel()
	return TRUE

/singleton/keybinding/storyteller/odyssey_panel
	name = "storyteller_odyssey_panel"
	full_name = "Odyssey Panel"
	description = "Open the Odyssey round controls."

/singleton/keybinding/storyteller/odyssey_panel/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.odyssey_panel()
	return TRUE

/singleton/keybinding/storyteller/open_narrate_panel
	name = "storyteller_narrate_panel"
	full_name = "Narrate Panel"
	description = "Open the narration panel."

/singleton/keybinding/storyteller/open_narrate_panel/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.open_narrate_panel()
	return TRUE

/singleton/keybinding/storyteller/direct_narrate
	name = "storyteller_direct_narrate"
	full_name = "Direct Narrate"
	description = "Choose a player to receive a narration message."

/singleton/keybinding/storyteller/direct_narrate/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.storyteller_direct_narrate()
	return TRUE

/singleton/keybinding/storyteller/local_screen_text
	name = "storyteller_local_screen_text"
	full_name = "Local Screen Text"
	description = "Send screen text to nearby players."

/singleton/keybinding/storyteller/local_screen_text/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.local_screen_text()
	return TRUE

/singleton/keybinding/storyteller/global_screen_text
	name = "storyteller_global_screen_text"
	full_name = "Global Screen Text"
	description = "Send screen text to all players."

/singleton/keybinding/storyteller/global_screen_text/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.global_screen_text()
	return TRUE

/singleton/keybinding/storyteller/command_report
	name = "storyteller_command_report"
	full_name = "Create Command Report"
	description = "Write a command report for communication consoles."

/singleton/keybinding/storyteller/command_report/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.command_report()
	return TRUE

/singleton/keybinding/storyteller/send_odyssey_message
	name = "storyteller_send_odyssey_message"
	full_name = "Unrestrict Away Site Landing"
	description = "Send a report and lift the away site landing restrictions."

/singleton/keybinding/storyteller/send_odyssey_message/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.send_odyssey_message()
	return TRUE

/singleton/keybinding/storyteller/switch_hivenet_echoes
	name = "storyteller_switch_hivenet_echoes"
	full_name = "Switch Off/On Hivenet Echoes"
	description = "Toggle whether Vaurcae hear echoes of the greater Hivenet."

/singleton/keybinding/storyteller/switch_hivenet_echoes/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.SwitchHivenetEchoes()
	return TRUE

/singleton/keybinding/storyteller/create_explosion
	name = "storyteller_create_explosion"
	full_name = "Create Explosion"
	description = "Create an explosion at your current location."

/singleton/keybinding/storyteller/create_explosion/down(client/user, turf/target, mouse_x, mouse_y)
	if(..())
		return TRUE
	var/mob/abstract/ghost/storyteller/storyteller = user.mob
	storyteller.create_explosion()
	return TRUE
