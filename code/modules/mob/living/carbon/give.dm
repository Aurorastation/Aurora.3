/mob/living/carbon/verb/give(var/mob/living/target in view(1)-usr)
	set category = "IC"
	set name = "Give"

	do_give(target)

/mob/living/carbon/proc/do_give(var/mob/living/carbon/human/target)
	if(use_check(target))
		to_chat(src, SPAN_WARNING("[target.get_name_for(src)] is in no condition to handle items!"))
		return

	var/obj/item/I = get_active_hand()
	if(!I)
		to_chat(src, SPAN_WARNING("You don't have anything in your hand to give to \the [target.get_name_for(src)]."))
		return

	if(I.too_heavy_to_throw(src))
		to_chat(src, SPAN_WARNING("You can barely lift \the [I] up, how do you expect to hand it over to someone?"))
		return FALSE

	face_atom(target, TRUE)
	usr.visible_message(SPAN_NOTICE("\The [visual_actor(src)] holds out \the [I] to \the [visual_actor(target)]."), SPAN_NOTICE("You hold out \the [I] to \the [visual_actor(target)], waiting for them to accept it."))

	if(tgui_alert(target, "[src.get_name_for(target)] wants to give you \a [I]. Will you accept it?", "Give", list("Yes","No")) == "No")
		target.visible_message("<b>[visual_actor(target)]</b> pushes [visual_actor(src)]'s hand away.")
		return

	if(!I)
		return

	if(!Adjacent(target))
		to_chat(src, SPAN_WARNING("You need to stay in reaching distance while giving an object."))
		to_chat(target, SPAN_WARNING("\The [src.get_name_for(target)] moved too far away."))
		return

	if(I.loc != src || !src.is_holding(I))
		to_chat(src, SPAN_WARNING("You need to keep the item in your hands."))
		to_chat(target, SPAN_WARNING("\The [src.get_name_for(target)] seems to have given up on passing \the [I] to you."))
		return

	if(!target.get_empty_hand_slot())
		to_chat(target, SPAN_WARNING("Your hands are full."))
		to_chat(src, SPAN_WARNING("Their hands are full."))
		return

	if(src.unEquip(I))
		face_atom(target, TRUE)
		I.on_give(src, target)
		if(!QDELETED(I)) // if on_give deletes the item, we don't want runtimes below
			target.put_in_hands(I) // If this fails it will just end up on the floor, but that's fitting for things like dionaea.
			src.visible_message("<b>[visual_actor(src)]</b> hands \the [visual_actor(target)] \a [I].", SPAN_NOTICE("You give \the [visual_actor(target)] \a [I]."))
