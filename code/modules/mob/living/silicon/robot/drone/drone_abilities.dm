// DRONE ABILITIES

/**
 * Sets a drone's mail tag, allowing it to traverse the mail system like a package would.
 */
/mob/living/silicon/robot/drone/verb/set_mail_tag()
	set name = "Set Mail Tag"
	set desc = "Tag yourself for delivery through the disposals system."
	set category = "Robot Commands"

	var/new_tag = input(usr, "Select the desired destination.", "Set Mail Tag") as null|anything in SSdisposals.tagger_locations

	if(!new_tag)
		mail_destination = ""
		return

	to_chat(src, SPAN_NOTICE("You configure your internal beacon, tagging yourself for delivery to '[new_tag]'."))
	mail_destination = new_tag

	//Auto flush if we use this verb inside a disposal chute.
	var/obj/structure/machinery/disposal/D = src.loc
	if(istype(D))
		to_chat(src, SPAN_NOTICE("\The [D] acknowledges your signal."))
		D.flush_count = D.flush_every_ticks

/// Override to allow us to process our eye cache
/mob/living/silicon/robot/drone/proc/on_hide()
	SIGNAL_HANDLER
	update_emissive_block()
	setup_eye_cache()

/mob/living/silicon/robot/drone/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	var/mob/living/carbon/H = over
	if(!istype(H) || !Adjacent(H))
		return ..()
	if(H.a_intent == "help")
		get_scooped(H) // GET SCOOPED
		return
	else if(H.a_intent == "grab" && hat && H.get_empty_hand_slot())
		hat.forceMove(get_turf(src))
		H.put_in_hands(hat)
		H.visible_message(SPAN_WARNING("\The [visual_actor(H)] removes \the [visual_actor(src)]'s [hat]."))
		hat = null
		CutOverlays(hat_overlay)
		QDEL_NULL(hat_overlay)
		update_icon()
	else
		return ..()
