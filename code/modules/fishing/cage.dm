/obj/item/fishing_cage
	name = "fishing cage"
	desc = "A folding wire cage with a funnel entrance for shellfish."
	icon = 'icons/obj/fishing/misc.dmi'
	icon_state = "fishingcage"
	item_state = "box"
	w_class = WEIGHT_CLASS_BULKY
	var/obj/item/bait
	var/obj/item/caught
	var/catch_timer

/obj/item/fishing_cage/Destroy()
	if(catch_timer)
		deltimer(catch_timer)
	QDEL_NULL(bait)
	QDEL_NULL(caught)
	return ..()

/obj/item/fishing_cage/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Click natural water next to you to set the cage. Bait it with a bread slice, cheese wedge, dough, raw shrimp, raw cutlet or fish fillet. Check back in 90 seconds."
	. += "Click with an empty hand to collect a catch or lift an empty cage. Lifting it returns any unused bait."

/obj/item/fishing_cage/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	if(caught)
		. += "Your catch is ready. Click the cage with an empty hand to collect it."
	else if(bait)
		. += "The cage is baited with \the [bait]."

/obj/item/fishing_cage/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!proximity_flag || !isturf(target) || anchored || use_check(user))
		return
	var/turf/water = target
	var/datum/fishing_ground/ground = water.fishing_ground()
	if(!ground || ground.simulated || !water.Adjacent(user))
		to_chat(user, SPAN_WARNING("Set the cage in natural water next to you."))
		return
	if(locate(/obj/item/fishing_cage) in water)
		to_chat(user, SPAN_WARNING("There's already a fishing cage here."))
		return
	to_chat(user, SPAN_NOTICE("You start lowering \the [src] into the water."))
	if(!do_after(user, 3 SECONDS, water) || QDELETED(src) || user.get_active_hand() != src || !water.Adjacent(user))
		return
	if(water.fishing_ground() != ground || (locate(/obj/item/fishing_cage) in water) || !user.unEquip(src, target = water))
		return
	anchored = TRUE
	icon_state = "fishingcage_deployed"
	playsound(src, 'sound/effects/slosh.ogg', 40, TRUE)

/obj/item/fishing_cage/attackby(obj/item/attacking_item, mob/user, params)
	if(!attacking_item.is_fishing_bait())
		return ..()
	if(!anchored)
		to_chat(user, SPAN_WARNING("Set the cage in the water before adding bait."))
		return TRUE
	if(caught)
		to_chat(user, SPAN_WARNING("Collect your catch before adding more bait."))
		return TRUE
	if(bait)
		to_chat(user, SPAN_WARNING("The cage is already baited."))
		return TRUE
	if(use_check(user) || user.get_active_hand() != attacking_item || !user.unEquip(attacking_item, target = src))
		return TRUE
	if(QDELETED(attacking_item) || attacking_item.loc != src)
		return TRUE
	bait = attacking_item
	icon_state = "fishingcage_ready"
	catch_timer = addtimer(CALLBACK(src, PROC_REF(catch_shellfish)), 90 SECONDS, TIMER_STOPPABLE | TIMER_DELETE_ME)
	to_chat(user, SPAN_NOTICE("You bait \the [src] with \the [bait]."))
	return TRUE

/obj/item/fishing_cage/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == bait)
		bait = null
		if(catch_timer)
			deltimer(catch_timer)
			catch_timer = null
	else if(gone == caught)
		caught = null
	else
		return
	if(anchored)
		icon_state = "fishingcage_deployed"

/obj/item/fishing_cage/proc/catch_shellfish()
	catch_timer = null
	var/turf/water = get_turf(src)
	var/datum/fishing_ground/ground = water?.fishing_ground()
	if(!anchored || !ground || ground.simulated || water != loc || QDELETED(bait) || bait.loc != src || caught)
		return
	QDEL_NULL(bait)
	var/catch_type = pick(/obj/item/mollusc/clam, /obj/item/reagent_containers/food/snacks/fish/raw_shrimp, /obj/item/reagent_containers/food/snacks/crabmeat)
	caught = new catch_type(src)
	icon_state = "fishingcage_caught"
	playsound(src, 'sound/effects/bubbles.ogg', 40, TRUE)

/obj/item/fishing_cage/attack_hand(mob/user)
	if(!anchored)
		return ..()
	if(use_check(user) || user.get_active_hand())
		return
	var/obj/item/expected = caught
	if(!do_after(user, 2 SECONDS, src) || QDELETED(src) || !anchored || use_check(user) || caught != expected)
		return
	if(caught)
		var/obj/item/harvest = caught
		user.put_in_hands(harvest)
		to_chat(user, SPAN_NOTICE("You collect \the [harvest] from \the [src]."))
		return
	anchored = FALSE
	icon_state = initial(icon_state)
	if(bait)
		bait.forceMove(get_turf(user))
	return ..()
