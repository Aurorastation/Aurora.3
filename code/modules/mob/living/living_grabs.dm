/// Pays for initiating a grab. Upgrading or maintaining a grab does not use this.
/mob/living/proc/pay_grab_cost()
	if(isipc(src))
		var/mob/living/carbon/human/H = src
		var/obj/item/cell/cell = astype(H.internal_organs_by_name[BP_CELL], /obj/item/organ/internal/machine/power_core)?.cell
		if(!cell || cell.charge < cell.maxcharge / 40)
			to_chat(src, SPAN_WARNING("You don't have enough power to grab someone!"))
			return FALSE
		cell.use(cell.maxcharge / 40)
		return TRUE
	if(max_stamina <= 0)
		var/nutrition_cost = max_nutrition / 10
		if(nutrition < nutrition_cost)
			to_chat(src, SPAN_WARNING("You don't have enough energy to grab someone!"))
			return FALSE
		nutrition -= nutrition_cost
		return TRUE
	var/stamina_cost = GRAB_STAMINA_COST
	if(iscarbon(src))
		var/mob/living/carbon/C = src
		if(C.is_drowsy())
			stamina_cost *= 1.25
	if(stamina < stamina_cost)
		to_chat(src, SPAN_WARNING("You're too tired to grab someone!"))
		return FALSE
	stamina -= stamina_cost
	return TRUE

/mob/living/proc/check_grab_hand(defer_hand)
	// Drones and other mobs without hand slots keep one grab directly in contents.
	// Their active tools are modules, not occupied anatomical hands.
	if(!has_had_gripper)
		if(length(get_active_grabs()))
			to_chat(src, SPAN_WARNING("You already have a grip on something!"))
			return FALSE
		return TRUE
	if(defer_hand)
		if(!get_empty_hand_slot())
			to_chat(src, SPAN_WARNING("Your hands are full!"))
			return FALSE
	else if(get_active_hand())
		var/mob/living/carbon/human/H = src
		var/body_part_name = "hand"
		if(istype(H))
			body_part_name = LAZYACCESS(H.organs_by_name, get_active_held_item_slot())
		to_chat(src, SPAN_WARNING("Your [body_part_name] is full!"))
		return FALSE
	return TRUE

/// Fires when a mob attempts to grab a target. Must return TRUE if the mob is capable of grabbing, and FALSE with a warning message otherwise.
/mob/living/proc/can_grab(atom/movable/target, target_zone, defer_hand = FALSE)
	if(!ismob(target) && target.anchored)
		to_chat(src, SPAN_WARNING("\The [target] won't budge!"))
		return FALSE
	if(!check_grab_hand(defer_hand))
		return FALSE
	if(LAZYLEN(grabbed_by))
		to_chat(src, SPAN_WARNING("You're already being grappled!"))
		return FALSE
	for(var/obj/item/grab/G as anything in get_active_grabs())
		if(G.grabbed != target || G.has_grab_flags(GRAB_WIELDED))
			continue
		if(!target_zone || !ismob(target))
			to_chat(src, SPAN_WARNING("You already have a grip on \the [target]!"))
			return FALSE
		if(G.target_zone == target_zone)
			var/obj/O = G.get_targeted_organ()
			if(O)
				to_chat(src, SPAN_WARNING("You already have a grip on \the [target]'s [O.name]!"))
				return FALSE
	return TRUE

/mob/try_make_grab(mob/living/user, grab_tag = /singleton/grab/normal/passive, defer_hand = FALSE)
	return ..(user, grab_tag, defer_hand)

/mob/living/proc/make_grab(atom/movable/target, grab_tag = null, defer_hand = FALSE, grab_type = /obj/item/grab)
	if(!can_fine_manipulate())
		return
	var/atom/movable/original_target = target
	var/mob/grabbing_mob = (ismob(target) && target)
	while(istype(grabbing_mob) && grabbing_mob.buckled_to)
		grabbing_mob = grabbing_mob.buckled_to
	if(grabbing_mob && grabbing_mob != original_target)
		target = grabbing_mob
		to_chat(src, SPAN_WARNING("As \the [original_target] is buckled to \the [target], you try to grab that instead!"))

	if(!istype(target) || !Adjacent(target))
		return

	if(!grab_tag && ismob(target))
		var/datum/species/my_species = get_species(TRUE)
		if(istype(my_species) && my_species.grab_type)
			grab_tag = my_species.grab_type

	if(!grab_tag)
		grab_tag = /singleton/grab/simple

	if(HAS_TRAIT(src, TRAIT_AGGRESSIVE_GRAB) && grab_tag == /singleton/grab/normal/passive)
		grab_tag = /singleton/grab/normal/aggressive

	face_atom(target, TRUE)
	var/obj/item/grab/G
	if(ispath(grab_tag, /singleton/grab) && can_grab(target, get_target_zone(), defer_hand = defer_hand) && target.can_be_grabbed(src, get_target_zone(), defer_hand))
		// Pulling objects stays free; initiating a mob grapple pays once, not on upgrades.
		if(ismob(original_target) && !pay_grab_cost())
			return
		G = new grab_type(src, target, grab_tag, defer_hand)
		if(!QDELETED(G) && grabbing_mob)
			grabbing_mob.LAssailant = WEAKREF(src)

	if(QDELETED(G))
		if(original_target != src && ismob(original_target))
			to_chat(original_target, SPAN_WARNING("\The [src] fails to grab you!"))
	return G

/mob/living/add_grab(obj/item/grab/G, defer_hand = FALSE)
	if(has_had_gripper)
		if(defer_hand)
			. = put_in_hands(G)
		else
			. = put_in_active_hand(G)
		return

	for(var/obj/item/grab/other_grab in contents)
		if(other_grab != G)
			return FALSE
	G.forceMove(src)
	return TRUE

/mob/living/give_control_grab(mob/living/M)
	return(isliving(M) && M == buckled) ? M.make_grab(src, /singleton/grab/simple/control) : ..()

/mob/living/proc/process_grabs()
	for(var/obj/item/grab/G as anything in get_active_grabs())
		if(!QDELETED(G) && G.validate_grab())
			INVOKE_ASYNC(G, TYPE_PROC_REF(/datum, process))

/// Both occupied slots must belong to this passenger's primary grab reservation.
/mob/living/can_buckle_target(atom/movable/buckling_atom)
	if(..())
		return TRUE
	if(!ishuman(buckling_atom))
		return FALSE
	for(var/obj/item/grab/G as anything in get_active_grabs())
		if(G.grabber != src || G.grabbed != buckling_atom || !istype(G.current_grab, /singleton/grab/fireman))
			continue
		var/datum/hand_reservation/R = G.hand_reservation
		if(R && R.holder == src && R.primary == G && istype(R.support, /obj/item/offhand/carry) && R.validate())
			return TRUE
	return FALSE

/// Account for a physical load once even when several hands grip different body parts.
/mob/living/proc/get_grab_load_movement_delay()
	. = 0
	var/list/loads = list()
	for(var/obj/item/grab/G as anything in get_active_grabs())
		if(QDELETED(G.grabbed) || G.grabbed == src || (G.grabbed in loads))
			continue
		loads += G.grabbed
		. += get_load_movement_delay(G.grabbed)

/mob/living/set_dir(ndir)
	var/old_dir = dir
	. = ..()
	if(old_dir == dir)
		return
	for(var/obj/item/grab/G as anything in get_active_grabs())
		if(QDELETED(G) || QDELETED(G.grabbed) || !G.has_grab_flags(GRAB_SHARE_TILE))
			continue
		G.grabbed.set_dir(dir)
		if(!G.bench_pressing)
			G.grabbed.reset_offsets()
		G.grabbed.reset_plane_and_layer()
