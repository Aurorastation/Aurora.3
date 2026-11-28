/singleton/grab/fireman
	desc = "Carrying uses both hands. Releasing either grip puts the passenger down."
	name = "fireman carry"
	action_cooldown = 0

	grab_color = "#00DD00"
	grab_text_state = null

	shift = 2
	shift_y = 4

	grab_flags = GRAB_STOP_MOVE | GRAB_FORCE_LYING | GRAB_CAN_THROW | GRAB_SHARE_TILE | GRAB_WIELDED | GRAB_WALK_FORWARD

	action_verb = "carrying"

/// Carries use the same reservation owner and cleanup as other two-handed items.
/obj/item/offhand/carry
	icon = 'icons/mob/screen/grab.dmi'
	icon_state = "grab_base"
	color = "#00DD00"

/singleton/grab/fireman/on_exit(obj/item/grab/G, singleton/grab/next_grab)
	if(istype(next_grab, /singleton/grab/fireman))
		return
	G.release_support_hand()
	if(G.grabber && !QDELETED(G.grabbed) && G.grabbed.buckled_to == G.grabber)
		G.grabber.unbuckle()
