/obj/item/organ/internal/heart/skrell
	icon = 'icons/obj/organs/skrell_organs.dmi'

/obj/item/organ/internal/lungs/skrell
	icon = 'icons/obj/organs/skrell_organs.dmi'

/obj/item/organ/internal/kidneys/skrell
	icon = 'icons/obj/organs/skrell_organs.dmi'

/obj/item/organ/internal/eyes/skrell
	icon = 'icons/obj/organs/skrell_organs.dmi'

/obj/item/organ/internal/liver/skrell
	icon = 'icons/obj/organs/skrell_organs.dmi'

/obj/item/organ/internal/brain/skrell
	icon = 'icons/obj/organs/skrell_organs.dmi'

/obj/item/organ/external/head/skrell
	var/obj/item/storage/internal/skrell/storage

/obj/item/organ/external/head/skrell/Initialize(mapload)
	. = ..()
	addtimer(CALLBACK(src, PROC_REF(setup_storage)), 3 SECONDS)

/obj/item/organ/external/head/skrell/Destroy()
	QDEL_NULL(storage)
	return ..()

/obj/item/organ/external/head/skrell/proc/setup_storage()
	storage = new /obj/item/storage/internal/skrell(src)
	if(owner)
		storage.color = rgb(owner.r_hair, owner.g_hair, owner.b_hair)
		owner.hud_used?.toolbar?.queue_update()

/obj/item/organ/external/head/skrell/removed()
	. = ..()
	storage?.close_all()
	for(var/thing in storage)
		storage.remove_from_storage(thing, get_turf(src))

/mob/living/carbon/human/proc/get_headtail_storage()
	var/obj/item/organ/external/head/skrell/headtails = get_organ(BP_HEAD)
	if(!istype(headtails) || QDELETED(headtails) || headtails.owner != src || headtails.loc != src)
		return
	var/obj/item/storage/internal/skrell/storage = headtails.storage
	if(!QDELETED(storage) && storage.loc == headtails)
		return storage

/mob/living/carbon/human/proc/access_headtail_pocket(list/params)
	var/obj/item/storage/internal/skrell/storage = get_headtail_storage()
	if(!storage || REF(storage) != params["pocketOwnerRef"] || storage.ui_status(src) != UI_INTERACTIVE)
		return
	var/obj/item/stored = locate(/obj/item) in storage
	var/obj/item/held = get_active_hand()
	if(params["itemRef"] != (stored ? REF(stored) : null) || params["heldRef"] != (held ? REF(held) : null))
		return
	var/obj/item/organ/external/active_hand = get_active_hand_organ()
	if(!active_hand?.is_usable() || active_hand.is_malfunctioning())
		return
	if(!stored && held && !(held.item_flags & ITEM_FLAG_NO_MOVE))
		storage.store_from_hand(src, held)
	else if(stored && !held && stored.canremove && !(stored.item_flags & ITEM_FLAG_NO_MOVE))
		if(!stored.mob_can_equip(src, get_active_held_item_slot()))
			return
		if(storage.remove_from_storage(stored, src))
			put_in_active_hand(stored)
			if(get_active_hand() != stored)
				storage.handle_item_insertion(stored, TRUE)
			else
				stored.add_fingerprint(src)
	hud_used?.toolbar?.queue_update()

/obj/item/organ/internal/heart/skrell/neaera

/obj/item/organ/internal/lungs/skrell/neaera

/obj/item/organ/internal/kidneys/skrell/neaera

/obj/item/organ/internal/eyes/skrell/neaera

/obj/item/organ/internal/liver/skrell/neaera

/obj/item/organ/internal/brain/skrell/neaera
