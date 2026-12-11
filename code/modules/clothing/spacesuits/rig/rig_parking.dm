/obj/item/rig_module/parking
	name = "hardsuit parking module"
	desc = "Locking braces and quick-release latches that let a hardsuit stand upright with its chassis open."
	category = MODULE_GENERAL
	module_type = MODULETYPE_USABLE
	interface_name = "upright parking"
	interface_desc = "Unseals the hardsuit and leaves it standing open. Drag yourself onto the parked hardsuit to climb back in."
	engage_string = "Park Upright"
	disruptive = FALSE

/obj/item/rig_module/parking/get_configuration(mob/user)
	. = ..()
	.["park_upright"] = add_ui_configuration("", "button", engage_string)

/obj/item/rig_module/parking/configure_edit(key, value, mob/user)
	if(key == "park_upright")
		return do_engage(null, user)

/obj/item/rig_module/parking/engage(atom/target, mob/living/carbon/human/user)
	var/obj/item/rig/rig = holder
	if(!istype(user) || !rig || rig.wearer != user || !isturf(user.loc) || user.buckled_to || user.incorporeal_move)
		return FALSE
	if(rig.piece_being_deployed || !rig.suit_is_deployed())
		to_chat(user, SPAN_WARNING("The hardsuit must be fully deployed before you can park it."))
		return FALSE
	if(!..())
		return FALSE

	var/turf/parking_spot = user.loc
	to_chat(user, SPAN_NOTICE("The parking braces engage as the hardsuit begins to unseal."))
	rig.toggle_seals(user, show_progress = TRUE)
	if(QDELETED(src) || QDELETED(rig) || holder != rig || rig.wearer != user || user.back != rig || !rig.canremove)
		return FALSE
	if(user.loc != parking_spot || user.incapacitated() || user.lying || user.buckled_to || user.incorporeal_move)
		to_chat(user, SPAN_WARNING("The hardsuit unseals, but the parking sequence is interrupted."))
		return FALSE
	if(!rig.cell?.charge || !rig.suit_is_deployed() || rig.piece_being_deployed)
		to_chat(user, SPAN_WARNING("The hardsuit is unable to finish parking."))
		return FALSE

	// Retract the equipment while the wearer still has the RIG in their back slot.
	rig.retract(user)
	var/obj/structure/parked_rig/frame = new(parking_spot, rig, user.dir)
	if(!user.drop_from_inventory(rig, frame) || rig.loc != frame || user.back == rig)
		qdel(frame)
		return FALSE

	user.visible_message(SPAN_NOTICE("[user] steps out of \the [frame] as its chassis swings open."), SPAN_NOTICE("You step out of \the [frame] as its chassis swings open."))
	playsound(frame, 'sound/machines/rig/rig_retract.ogg', 40, FALSE)
	return TRUE

/obj/structure/parked_rig
	name = "parked hardsuit"
	desc = "An empty hardsuit standing on its locked braces with the chassis open."
	icon = 'icons/obj/item/clothing/rig/parked.dmi'
	icon_state = "blank"
	// Keep the armor sprites together on the structure layer, behind mobs.
	appearance_flags = DEFAULT_APPEARANCE_FLAGS | KEEP_TOGETHER
	anchored = FALSE
	density = FALSE
	var/obj/item/rig/rig

/obj/structure/parked_rig/Initialize(mapload, obj/item/rig/parked_suit, facing)
	. = ..()
	rig = parked_suit
	if(!rig)
		return INITIALIZE_HINT_QDEL

	name = "parked [rig.suit_type]"
	set_dir(facing)
	add_suit_piece(rig.boots, WORN_SHOES)
	add_suit_piece(rig.chest, WORN_SUIT)
	add_suit_piece(rig.gloves, WORN_GLOVES)
	add_suit_piece(rig.helmet, WORN_HEAD)
	AddOverlays(mutable_appearance(icon, "open"))

/obj/structure/parked_rig/proc/add_suit_piece(obj/item/clothing/piece, worn_suffix)
	if(!piece)
		return
	var/mutable_appearance/plate = mutable_appearance(piece.icon, "[piece.item_state][worn_suffix]")
	plate.color = rig.color || piece.color
	AddOverlays(plate)

/obj/structure/parked_rig/Destroy()
	var/mob/puller = pulledby
	if(istype(puller) && puller.pulling == src)
		puller.stop_pulling()
	if(rig?.loc == src)
		rig.forceMove(get_turf(src))
	rig = null
	return ..()

/obj/structure/parked_rig/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Drag yourself onto the hardsuit to climb in. <b>Ctrl-click</b> to pull it. <b>Alt-click</b> to fold it back into its pack."

/obj/structure/parked_rig/proc/can_reach_rig(mob/living/carbon/human/user)
	return !QDELETED(src) && isturf(loc) && rig?.loc == src && istype(user) && isturf(user.loc) && !user.buckled_to && !user.lying && !user.incorporeal_move && !use_check_and_message(user)

/obj/structure/parked_rig/proc/can_enter(mob/living/carbon/human/user)
	if(!can_reach_rig(user))
		return FALSE
	if(user.back)
		to_chat(user, SPAN_WARNING("Clear your back slot before climbing into the hardsuit."))
		return FALSE
	if(rig.security_check_enabled && rig.locked && !rig.allowed(user))
		to_chat(user, SPAN_WARNING("The hardsuit won't accept your access credentials."))
		return FALSE
	if(!rig.cell?.charge)
		to_chat(user, SPAN_WARNING("The hardsuit needs a charged cell to deploy. You can fold it down to service it."))
		return FALSE
	if(!user.has_organ_for_slot(slot_back) || !rig.mob_can_equip(user, slot_back))
		to_chat(user, SPAN_WARNING("You are unable to wear this hardsuit."))
		return FALSE

	for(var/slot in list(slot_head, slot_gloves, slot_shoes, slot_wear_suit))
		var/obj/item/clothing/piece
		switch(slot)
			if(slot_head)
				piece = rig.helmet
			if(slot_gloves)
				piece = rig.gloves
			if(slot_shoes)
				piece = rig.boots
			if(slot_wear_suit)
				piece = rig.chest
		if(piece && (!user.has_organ_for_slot(slot) || !piece.mob_can_equip(user, slot)))
			to_chat(user, SPAN_WARNING("The hardsuit's [piece.clothing_class()] cannot deploy over your current equipment or body."))
			return FALSE
	return TRUE

/obj/structure/parked_rig/mouse_drop_receive(atom/dropped, mob/living/carbon/human/user, params)
	if(dropped != user || !can_enter(user))
		return
	var/obj/item/rig/parked_suit = rig
	user.visible_message(SPAN_NOTICE("[user] starts climbing into \the [src]."), SPAN_NOTICE("You start climbing into \the [src]."))
	if(!do_after(user, 2 SECONDS, target = src, do_flags = DO_DEFAULT | DO_TARGET_UNIQUE_ACT) || !can_enter(user))
		return

	if(user.loc != loc)
		var/entry_direction = get_dir(user, src)
		var/parked_layer = layer
		layer = ABOVE_HUMAN_LAYER
		step(user, entry_direction)
		if(user.loc != loc)
			layer = parked_layer
			to_chat(user, SPAN_WARNING("Something is blocking your way into the hardsuit."))
			return

		// Movement updates loc before the client finishes drawing the glide.
		var/finished_glide = TRUE
		if(user.animate_movement != NO_STEPS && user.glide_size > 0)
			var/glide_distance = world.icon_size
			if(ISDIAGONALDIR(entry_direction) && !(user.appearance_flags & LONG_GLIDE))
				glide_distance *= sqrt(2)
			var/glide_duration = CEILING(glide_distance / user.glide_size * world.tick_lag, world.tick_lag)
			finished_glide = do_after(user, glide_duration, target = src, do_flags = DO_BOTH_CAN_TURN | DO_TARGET_UNIQUE_ACT)

		if(!QDELETED(src))
			layer = parked_layer
		if(!finished_glide || user.loc != loc || !can_enter(user))
			return

	if(!user.equip_to_slot_if_possible(parked_suit, slot_back, assisted_equip = TRUE) || user.back != parked_suit)
		return

	user.set_dir(dir)
	playsound(user, 'sound/machines/rig/rig_deploy.ogg', 40, FALSE)
	qdel(src)
	if(parked_suit.check_suit_access(user))
		parked_suit.toggle_seals(user, show_progress = TRUE, immediate_deploy = TRUE, interruptible = TRUE)

/obj/structure/parked_rig/AltClick(mob/living/carbon/human/user)
	if(!can_reach_rig(user))
		return ..()

	user.visible_message(SPAN_NOTICE("[user] folds \the [src] back into its pack."), SPAN_NOTICE("You fold \the [src] back into its pack."))
	playsound(src, 'sound/machines/rig/rig_retract.ogg', 40, FALSE)
	qdel(src)
