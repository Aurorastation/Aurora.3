//	Observer Pattern Implementation: See Invisible Set
//		Registration type: /mob
//
//		Raised when: A mob's see_invisible value changes.
//
//		Arguments that the called proc should expect:
//			/mob/sightee:  The mob that had its sight set
//			/old_see_invisible: see_invisible before the change
//			/new_see_invisible: see_invisible after the change

GLOBAL_DATUM_INIT(see_invisible_set_event, /singleton/observ/see_invisible_set, new)

/singleton/observ/see_invisible_set
	name = "See Invisible Set"
	expected_type = /mob

/*****************************
* See Invisible Set Handling *
*****************************/

/mob/proc/set_see_invisible(var/new_see_invisible)
	if(length(see_invisible_modifiers))
		base_see_invisible = new_see_invisible
		for(var/source in see_invisible_modifiers)
			new_see_invisible = max(new_see_invisible, see_invisible_modifiers[source])
	var/old_see_invisible = see_invisible
	if(old_see_invisible != new_see_invisible)
		see_invisible = new_see_invisible
		GLOB.see_invisible_set_event.raise_event(src, old_see_invisible, new_see_invisible)
		SEND_SIGNAL(src, COMSIG_MOB_SEE_INVIS_CHANGE, new_see_invisible, old_see_invisible)

/// Recurring sight updates must not feed temporary modifiers back into base vision.
/mob/proc/get_base_see_invisible()
	return length(see_invisible_modifiers) ? base_see_invisible : see_invisible

/mob/proc/add_see_invisible_modifier(datum/source, visibility)
	var/base_visibility = get_base_see_invisible()
	LAZYSET(see_invisible_modifiers, source, visibility)
	set_see_invisible(base_visibility)

/mob/proc/remove_see_invisible_modifier(datum/source)
	if(!(source in see_invisible_modifiers))
		return
	var/base_visibility = base_see_invisible
	LAZYREMOVE(see_invisible_modifiers, source)
	set_see_invisible(base_visibility)
