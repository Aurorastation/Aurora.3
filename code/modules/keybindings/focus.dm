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

/datum/proc/keyLoop(client/user)
	return SEND_SIGNAL(src, COMSIG_INPUT_KEY_LOOP, user, user.intended_direction | user.next_move_dir_add) & COMSIG_KB_ACTIVATED
