// Headless tests invoke the real client procs using a datum receiver.
// DreamDaemon cannot construct a connected /client for unit tests.
/datum/keybinding_test_client
	var/mob/living/keybinding_test_mob/mob
	var/datum/preferences/prefs
	var/datum/keybinding_test_holder/holder
	var/list/verbs = list()
	var/hotkeys = TRUE
	var/client_keysend_amount = 0
	var/next_keysend_reset = 0
	var/next_keysend_trip_reset = 0
	var/keysend_tripped = FALSE
	var/list/keys_held = list()
	var/list/key_combos_held = list()
	var/list/keybindings_held = list()
	var/list/movement_keys = list()
	var/movement_locked = FALSE
	var/pixel_shift_held = FALSE
	var/intended_direction = NONE
	var/next_move_dir_add = NONE
	var/next_move_dir_sub = NONE
	var/cursor_shift_held = FALSE
	var/last_cardinal_direction = NONE

/datum/keybinding_test_client/New()
	prefs = new
	mob = new
	mob.set_focus(mob)

/datum/keybinding_test_client/Destroy()
	prefs.vars["client"] = null
	QDEL_NULL(prefs)
	QDEL_NULL(mob)
	QDEL_NULL(holder)
	return ..()

/datum/keybinding_test_client/proc/keyDown(key)
	return call(src, /client/verb/keyDown)(key, 0, 0, 0, 0)

/datum/keybinding_test_client/proc/keyUp(key)
	return call(src, /client/verb/keyUp)(key, 0, 0, 0, 0)

/datum/keybinding_test_client/proc/calculate_move_dir()
	return call(src, /client/proc/calculate_move_dir)()

/datum/keybinding_test_client/proc/release_keybindings(key, turf/target)
	return call(src, /client/proc/release_keybindings)(key, target)

/datum/keybinding_test_holder
	var/rights = 0

/mob/living/keybinding_test_mob
	var/toggle_count = 0
	var/obj/item/held_item
	var/equipped_source = TRUE
	var/fine_manipulation = TRUE
	var/held_item_allowed = TRUE

/mob/living/keybinding_test_mob/toggle_run_intent()
	toggle_count++

/mob/living/keybinding_test_mob/get_active_hand()
	return held_item

/mob/living/keybinding_test_mob/get_inventory_slot(obj/item/item)
	return equipped_source && item.loc == src ? "suit" : null

/mob/living/keybinding_test_mob/can_fine_manipulate(slot)
	return fine_manipulation

/mob/living/keybinding_test_mob/can_use_held_item(obj/item/item)
	return held_item_allowed

/obj/item/gun/keybinding_test
	var/action_allowed = TRUE
	var/ejection_count = 0

/obj/item/gun/keybinding_test/can_use_gun_action(mob/user)
	return action_allowed

/obj/item/gun/keybinding_test/has_eject_action()
	return TRUE

/obj/item/gun/keybinding_test/eject(mob/user)
	ejection_count++

/obj/item/clothing/accessory/holster/keybinding_test
	var/draw_count = 0

/obj/item/clothing/accessory/holster/keybinding_test/unholster(mob/user)
	draw_count++

ABSTRACT_TYPE(/datum/unit_test/keybindings)
	groups = list("generic")
	var/datum/keybinding_test_client/user

/datum/unit_test/keybindings/Destroy()
	QDEL_NULL(user)
	return ..()

/datum/unit_test/keybindings/classic
	name = "INPUT: Classic modifiers reach configured actions"
	var/activation_count = 0

/datum/unit_test/keybindings/classic/proc/on_binding(datum/source)
	SIGNAL_HANDLER
	activation_count++
	return COMSIG_KB_ACTIVATED

/datum/unit_test/keybindings/classic/start_test()
	user = new
	user.hotkeys = FALSE
	user.prefs.initialize_keybindings()
	user.prefs.vars["client"] = user
	user.prefs.key_bindings_by_key = user.prefs.get_key_bindings_by_key(user.prefs.keybinding_overrides["classic"])
	user.movement_keys["CtrlW"] = NORTH
	for(var/key in list("W", "E", "1"))
		var/list/bindings = user.prefs.key_bindings_by_key["Ctrl[key]"]
		TEST_ASSERT(length(bindings), "Ctrl+[key] must have a classic default.")
		for(var/kb_name in bindings)
			var/singleton/keybinding/kb = GLOB.keybindings_by_name[kb_name]
			RegisterSignal(user.mob, kb.keybind_signal, PROC_REF(on_binding))
		var/before = activation_count
		user.keyDown("Ctrl")
		user.keyDown(key)
		TEST_ASSERT(activation_count > before, "Classic Ctrl+[key] was diverted to chat.")
		if(key == "W")
			TEST_ASSERT_EQUAL(user.intended_direction, NORTH, "Ctrl+W must move north.")
		user.keyUp(key)
		user.keyUp("Ctrl")
		for(var/kb_name in bindings)
			var/singleton/keybinding/kb = GLOB.keybindings_by_name[kb_name]
			UnregisterSignal(user.mob, kb.keybind_signal)
	user.keyDown("W")
	TEST_ASSERT(!user.keys_held["W"], "Plain classic typing must not become held gameplay input.")
	TEST_ASSERT_EQUAL(user.intended_direction, NONE, "Plain classic typing must not move the player.")
	user.keyDown("Shift")
	user.keyDown("W")
	TEST_ASSERT(!user.keys_held["W"], "Unbound Shift+letter must still go to classic chat.")
	user.keyUp("Shift")
	return TEST_PASS("Classic shortcuts dispatch while plain typing goes to chat.")

/datum/unit_test/keybindings/releases
	name = "INPUT: Key-up releases only activated actions"

/datum/unit_test/keybindings/releases/start_test()
	user = new
	user.prefs.key_bindings_by_key = list("C" = list("toggle_move_intent"))
	user.keyDown("Shift")
	user.keyDown("C")
	user.keyUp("C")
	user.keyUp("Shift")
	TEST_ASSERT_EQUAL(user.mob.toggle_count, 0, "Unbound Shift+C must not release bare C.")
	user.prefs.key_bindings_by_key = list("ShiftC" = list("toggle_move_intent"))
	for(var/first_release in list("C", "Shift"))
		var/before = user.mob.toggle_count
		user.keyDown("Shift")
		user.keyDown("C")
		user.keyDown("C")
		TEST_ASSERT_EQUAL(user.mob.toggle_count, before + 1, "Repeated presses must not retrigger a held action.")
		user.keyUp(first_release)
		TEST_ASSERT_EQUAL(user.mob.toggle_count, before + 2, "Either release order must end the action.")
		user.keyUp(first_release == "C" ? "Shift" : "C")
		TEST_ASSERT_EQUAL(user.mob.toggle_count, before + 2, "Remaining keys must not release twice.")
	user.prefs.key_bindings_by_key = list("C" = list("toggle_move_intent"))
	var/before = user.mob.toggle_count
	user.keyDown("C")
	user.prefs.key_bindings_by_key = list()
	user.keyUp("C")
	TEST_ASSERT_EQUAL(user.mob.toggle_count, before + 2, "Rebinding must still release the original action.")
	TEST_ASSERT_EQUAL(length(user.keybindings_held), 0, "Released actions must be forgotten.")
	return TEST_PASS("Release order, repeats, and rebinding release only activated actions.")

/datum/unit_test/keybindings/movement_release
	name = "INPUT: Releasing a movement modifier stops its combination"

/datum/unit_test/keybindings/movement_release/start_test()
	user = new
	user.movement_keys["CtrlW"] = NORTH
	user.keyDown("Ctrl")
	user.keyDown("W")
	TEST_ASSERT_EQUAL(user.intended_direction, NORTH, "Ctrl+W must activate movement.")
	// Simulate SSinput consuming the initial tap before the modifier is released.
	user.next_move_dir_add = NONE
	user.keyUp("Ctrl")
	TEST_ASSERT_EQUAL(user.intended_direction, NONE, "Releasing Ctrl must stop Ctrl+W.")
	TEST_ASSERT_EQUAL(user.next_move_dir_add, NONE, "Released combinations must not leave queued movement.")
	user.keyUp("W")
	user.next_move_dir_sub = NONE
	user.keyDown("Ctrl")
	user.keyDown("W")
	user.keyUp("W")
	TEST_ASSERT_EQUAL(user.intended_direction, NONE, "Releasing the base key must stop held movement.")
	TEST_ASSERT_EQUAL(user.next_move_dir_add, NORTH, "A short tap must retain TG's queued initial movement.")
	user.keyUp("Ctrl")
	return TEST_PASS("Releasing the movement modifier stops the held combination.")

/datum/unit_test/keybindings/permissions
	name = "INPUT: Admin shortcuts require their assigned verbs"

/datum/unit_test/keybindings/permissions/start_test()
	user = new
	var/singleton/keybinding/kb = GLOB.keybindings_by_name["invisimin"]
	TEST_ASSERT(!call(kb, "can_use")(user), "Players must not use Invisimin.")
	user.holder = new
	for(var/rights in list(R_MOD, R_DEV, R_CCIAA, R_ADMIN))
		user.holder.rights = rights
		user.verbs = GLOB.admin_verbs_default.Copy()
		if(rights & R_MOD)
			user.verbs |= GLOB.admin_verbs_mod
		if(rights & R_DEV)
			user.verbs |= GLOB.admin_verbs_dev
		if(rights & R_CCIAA)
			user.verbs |= GLOB.admin_verbs_cciaa
		if(rights & R_ADMIN)
			user.verbs |= GLOB.admin_verbs_admin
		TEST_ASSERT_EQUAL(!!call(kb, "can_use")(user), !!(rights & R_ADMIN), "Invisimin must follow native verb grants for rights [rights].")
	user.verbs -= /client/proc/invisimin
	TEST_ASSERT(!call(kb, "can_use")(user), "Removing the verb must disable its keybinding.")
	return TEST_PASS("Invisimin checks native role grants and revoked verbs.")

/datum/unit_test/keybindings/ejection
	name = "INPUT: Eject obeys HUD authorization and cooldown"

/datum/unit_test/keybindings/ejection/start_test()
	user = new
	var/obj/item/gun/keybinding_test/gun = new(user.mob)
	user.mob.held_item = gun
	var/singleton/keybinding/kb = GLOB.keybindings_by_name["eject_ammunition"]
	user.mob.next_move = world.time - 1
	gun.action_allowed = FALSE
	call(kb, "down")(user)
	TEST_ASSERT_EQUAL(gun.ejection_count, 0, "Denied gun actions must not eject ammunition.")
	gun.action_allowed = TRUE
	user.mob.next_move = world.time + 1
	call(kb, "down")(user)
	TEST_ASSERT_EQUAL(gun.ejection_count, 0, "Gun-action cooldown must prevent ejection.")
	user.mob.next_move = world.time - 1
	call(kb, "down")(user)
	TEST_ASSERT_EQUAL(gun.ejection_count, 1, "An authorized, ready gun must eject.")
	qdel(gun)
	return TEST_PASS("Ejection uses the HUD's permission and cooldown checks.")

/datum/unit_test/keybindings/holster
	name = "INPUT: Holster obeys equipped source and hand restrictions"

/datum/unit_test/keybindings/holster/start_test()
	user = new
	var/obj/item/clothing/suit/armor/tactical/clothing = new(user.mob)
	qdel(clothing.holster)
	var/obj/item/clothing/accessory/holster/keybinding_test/holster = new(clothing)
	clothing.holster = holster
	holster.holstered = new /obj/item(holster)
	user.mob.equipped_source = FALSE
	world.push_usr(user.mob, CALLBACK(user.mob, TYPE_PROC_REF(/mob, keybind_holster)))
	TEST_ASSERT_EQUAL(holster.draw_count, 0, "A carried, unequipped source must not draw.")
	user.mob.equipped_source = TRUE
	user.mob.fine_manipulation = FALSE
	world.push_usr(user.mob, CALLBACK(user.mob, TYPE_PROC_REF(/mob, keybind_holster)))
	TEST_ASSERT_EQUAL(holster.draw_count, 0, "Restricted fine manipulation must prevent drawing.")
	user.mob.fine_manipulation = TRUE
	user.mob.held_item_allowed = FALSE
	world.push_usr(user.mob, CALLBACK(user.mob, TYPE_PROC_REF(/mob, keybind_holster)))
	TEST_ASSERT_EQUAL(holster.draw_count, 0, "Restricted held-item use must prevent drawing.")
	user.mob.held_item_allowed = TRUE
	world.push_usr(user.mob, CALLBACK(user.mob, TYPE_PROC_REF(/mob, keybind_holster)))
	TEST_ASSERT_EQUAL(holster.draw_count, 1, "An equipped holster with usable hands must draw.")
	qdel(clothing)
	return TEST_PASS("The shortcut uses the native holster verb and its hand checks.")

/datum/unit_test/keybindings/pixel_shift
	name = "INPUT: Pixel shift is rebindable and releases in classic mode"

/datum/unit_test/keybindings/pixel_shift/start_test()
	user = new
	qdel(user.mob)
	user.vars["mob"] = new /mob/living/carbon/human
	user.mob.set_focus(user.mob)
	user.hotkeys = FALSE
	user.prefs.key_bindings_by_key = list("`" = list("pixel_shift"))
	user.keyDown("`")
	TEST_ASSERT(user.pixel_shift_held, "Classic backtick must activate pixel shifting instead of opening chat.")
	user.keyUp("`")
	TEST_ASSERT(!user.pixel_shift_held, "Releasing backtick must end pixel shifting.")
	user.prefs.key_bindings_by_key = list("CtrlP" = list("pixel_shift"))
	user.keyDown("Ctrl")
	user.keyDown("P")
	TEST_ASSERT(user.pixel_shift_held, "Pixel shift must work on a rebound modifier combination.")
	user.keyUp("Ctrl")
	TEST_ASSERT(!user.pixel_shift_held, "Releasing the modifier must end pixel shifting.")
	user.keyUp("P")
	return TEST_PASS("Pixel shift honors classic controls, rebinding, and modifier release.")
