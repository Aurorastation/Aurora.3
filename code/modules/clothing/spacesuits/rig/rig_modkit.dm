ABSTRACT_TYPE(/obj/item/voidsuit_modkit/rig)

/obj/item/voidsuit_modkit/rig
	name = "hardsuit appearance modkit"
	desc = "A kit for changing the appearance of a hardsuit."
	suit_options = null
	/// The RIG type and subtypes this kit fits.
	var/target_rig_type
	/// Whether to use the kit's description on the finished control module.
	var/apply_description = FALSE
	/// Contained sprite sheet and base state for the control module and its pieces.
	var/appearance_icon
	var/appearance_state
	/// Species prefixes available for the worn pieces on this sprite sheet.
	var/list/appearance_species_tags

/obj/item/voidsuit_modkit/rig/mechanics_hints(mob/user, distance, is_adjacent)
	return list("Use this single-use kit on a compatible control module, either on the ground or in your back slot.")

/obj/item/voidsuit_modkit/rig/afterattack(atom/target, mob/user, proximity)
	if(proximity && isliving(user))
		apply_to_rig(target, user)

/obj/item/voidsuit_modkit/rig/proc/apply_to_rig(atom/target, mob/user)
	if(QDELETED(src))
		return

	var/obj/item/rig/suit = target
	if(!istype(suit) || !istype(suit, target_rig_type))
		to_chat(user, SPAN_WARNING("\The [src] does not fit \the [target]."))
		return

	if(suit.appearance_modkit == type)
		to_chat(user, SPAN_NOTICE("\The [suit] already has this finish."))
		return

	suit.set_modkit_appearance(type, user, apply_description ? desc : null)
	to_chat(user, SPAN_NOTICE("You apply \the [src] to \the [suit]."))
	playsound(suit, 'sound/weapons/blade_open.ogg', 50, TRUE)
	qdel(src)

/obj/item/rig/proc/set_modkit_appearance(obj/item/voidsuit_modkit/rig/modkit_type, mob/applier, modkit_desc)
	var/datum/previous_applier = modkit_applier?.resolve()
	if(previous_applier)
		UnregisterSignal(previous_applier, COMSIG_ROUND_DEPARTURE)
	modkit_applier = null

	if(modkit_type && reset_modkit_on_round_departure && applier)
		var/datum/departure_source = applier.mind ? applier.mind : applier
		modkit_applier = WEAKREF(departure_source)
		RegisterSignal(departure_source, COMSIG_ROUND_DEPARTURE, PROC_REF(on_modkit_applier_departure))

	if(!appearance_modkit)
		modkit_original_desc = desc
	desc = isnull(modkit_desc) ? modkit_original_desc : modkit_desc
	if(!modkit_type)
		modkit_original_desc = null

	appearance_modkit = modkit_type
	icon = modkit_type ? initial(modkit_type.appearance_icon) : initial(icon)
	item_state = modkit_type ? initial(modkit_type.appearance_state) : initial(icon_state)
	icon_state = has_sealed_state && !canremove ? "[item_state]_sealed" : item_state
	for(var/obj/item/clothing/piece as anything in list(helmet, chest, gloves, boots))
		if(!piece)
			continue
		piece.icon = icon
		piece.icon_species_tag = null
		if(modkit_type)
			piece.icon_supported_species_tags = initial(modkit_type.appearance_species_tags)
			piece.icon_auto_adapt = !!length(piece.icon_supported_species_tags)
		else
			piece.icon_supported_species_tags = initial(piece.icon_supported_species_tags)
			piece.icon_auto_adapt = initial(piece.icon_auto_adapt)
			if(length(icon_supported_species_tags))
				set_piece_adaptation(piece)
		update_sealed_piece_icon(piece, canremove)
	update_icon(TRUE)

/obj/item/rig/proc/on_modkit_applier_departure()
	SIGNAL_HANDLER
	set_modkit_appearance(null)
