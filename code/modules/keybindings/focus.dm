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
