ABSTRACT_TYPE(/obj/item/fishing_tackle)
	name = "fishing tackle"
	icon = 'icons/obj/fishing/fishing.dmi'
	w_class = WEIGHT_CLASS_TINY

/obj/item/fishing_tackle/line
	name = "monofilament fishing line"
	desc = "A spool of clear fishing line."
	icon_state = "leatherreel"
	/// Progress lost per second when the bait drifts away from the fish.
	var/drain = 6

/obj/item/fishing_tackle/line/twine
	name = "twine fishing line"
	desc = "Rough twine. A fish can slip free of this line more quickly."
	icon_state = "twinereel"
	drain = 7

/obj/item/fishing_tackle/line/braided
	name = "braided fishing line"
	desc = "Fine braided line. It holds a struggling fish for longer."
	icon_state = "silkreel"
	drain = 5

/obj/item/fishing_tackle/hook
	name = "weighted fishing hook"
	desc = "A weighted steel hook that barely bounces off the bottom."
	icon_state = "ironhook"
	var/bounce = 0.1

/obj/item/fishing_tackle/hook/wood
	name = "wooden gorge hook"
	desc = "A sharpened sliver of wood. Larger fish often shake it loose."
	icon_state = "gorgehook"
	bounce = 0.6

/obj/item/fishing_tackle/hook/minnow
	name = "minnow lure"
	desc = "A lure that attracts large fish. Hold left or right click to move it up or down. Release to hover."
	icon_state = "deluxehook"
	bounce = 0.6

/obj/item/fishing_tackle/rig
	name = "fishing float"
	desc = "A buoyant float slows the descent of the hook and helps reel in a catch."
	icon_state = "bobber"

/obj/item/fishing_tackle/rig/sinker
	name = "fishing sinker"
	desc = "A weight that attracts bottom feeders and helps reel in a catch."
	icon_state = "sinker"

/obj/item/proc/is_fishing_bait()
	var/static/list/bait_types = typecacheof(list(
		/obj/item/reagent_containers/food/snacks/breadslice,
		/obj/item/reagent_containers/food/snacks/cheesewedge,
		/obj/item/reagent_containers/food/snacks/dough,
		/obj/item/reagent_containers/food/snacks/cutlet,
		/obj/item/reagent_containers/food/snacks/fish/fishfillet,
		/obj/item/reagent_containers/food/snacks/fish/raw_shrimp,
	))
	return is_type_in_typecache(src, bait_types)

/obj/item/fishing_rod
	name = "fishing rod"
	desc = "A flexible rod with a small reel and guides along its length."
	icon = 'icons/obj/fishing/tools.dmi'
	icon_state = "rod"
	w_class = WEIGHT_CLASS_BULKY
	force = 5
	var/obj/item/fishing_tackle/line/line
	var/obj/item/fishing_tackle/hook/hook
	var/obj/item/fishing_tackle/rig/rig
	var/obj/item/bait
	var/auto_reel = FALSE
	var/datum/fishing_challenge/challenge
	var/difficulty = 0
	var/cast_range = 7

/obj/item/fishing_rod/improvised
	name = "wooden fishing rod"
	desc = "A springy wooden pole rigged with a simple hand reel."
	difficulty = 5

/obj/item/fishing_rod/Initialize(mapload)
	. = ..()
	item_icons = list(BP_L_HAND = icon, BP_R_HAND = icon)
	fit_starting_tackle()
	update_icon()

/obj/item/fishing_rod/proc/fit_starting_tackle()
	line = new(src)
	hook = new(src)
	rig = new(src)

/obj/item/fishing_rod/improvised/fit_starting_tackle()
	line = new /obj/item/fishing_tackle/line/twine(src)
	hook = new /obj/item/fishing_tackle/hook/wood(src)

/obj/item/fishing_rod/Destroy()
	QDEL_NULL(challenge)
	QDEL_NULL(line)
	QDEL_NULL(hook)
	QDEL_NULL(rig)
	QDEL_NULL(bait)
	return ..()

/obj/item/fishing_rod/update_icon()
	// The idle sprite includes the hanging hook. A cast draws its own line to the float.
	icon_state = (line && hook && !challenge) ? initial(icon_state) : "rod_bare"
	update_held_icon()

/obj/item/fishing_rod/get_mob_overlay(mob/living/carbon/human/holder, mob_icon, mob_state, slot, main_call = TRUE)
	var/image/held = ..()
	if(!held || (slot != BP_L_HAND && slot != BP_R_HAND))
		return held

	// Align the grip at (7, 8) with the palm. Face outwards when viewed head-on.
	var/is_left_hand = slot == BP_L_HAND
	var/offset_x
	switch(holder.dir)
		if(EAST)
			offset_x = is_left_hand ? 13 : 8
		if(WEST)
			offset_x = is_left_hand ? -8 : -13
		if(NORTH)
			offset_x = is_left_hand ? -15 : 15
		else
			offset_x = is_left_hand ? 15 : -15
	if(offset_x < 0)
		held.transform = matrix(-1, 0, 0, 0, 1, 0)
	held.pixel_x += offset_x
	held.pixel_y += 4
	return held

/obj/item/fishing_rod/equipped(mob/user, slot, initial = FALSE)
	. = ..()
	var/mob/living/carbon/human/holder = astype(user)
	if(holder?.get_held_item_slot_side(slot))
		RegisterSignal(holder, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_holder_turn))
	else
		UnregisterSignal(user, COMSIG_ATOM_DIR_CHANGE)

/obj/item/fishing_rod/proc/on_holder_turn(mob/living/carbon/human/holder)
	SIGNAL_HANDLER
	holder.update_inv_hands()
	if(challenge && !QDELETED(challenge.line))
		challenge.update_line()

/obj/item/fishing_rod/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "The reel is set to [auto_reel ? "automatic" : "manual"]."
	if(!line || !hook)
		. += SPAN_WARNING("You need both a fishing line and a hook to cast.")
	var/list/tackle = list()
	for(var/obj/item/fishing_tackle/part in contents)
		tackle += "\a [part]"
	if(length(tackle))
		. += "The rod is fitted with [english_list(tackle)]."
	if(bait)
		. += "The rod is baited with \the [bait]."
	else if(hook)
		. += "There's no bait on the hook."

/obj/item/fishing_rod/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Use bait or tackle on the rod to attach it. Hold the rod in your active hand and use 'Remove Bait' to take off bait or tackle."
	. += "You can use bread slices, dough, cheese wedges, raw cutlets, fish fillets or raw shrimp as bait."
	. += "Click a clear spot in the water within [cast_range] tiles to cast. In manual mode, left-click within three seconds of a bite. For a head start, wait for the 'click now!' prompt."
	. += "Hold the left mouse button to raise the green bar. [istype(hook, /obj/item/fishing_tackle/hook/minnow) ? "Hold the right mouse button to lower it. Release both buttons to hover." : "Release the button to let the bar sink."]"
	. += "Keep the fish inside the green bar until the meter fills. A gold rating means a larger catch."
	. += "Click the rod in your active hand to stop fishing. Before casting, click it to switch reeling modes. Automatic reeling is slower and can't land prized fish."

/obj/item/fishing_rod/attackby(obj/item/attacking_item, mob/user, params)
	if(challenge)
		to_chat(user, SPAN_WARNING("Reel in the line first."))
		return TRUE
	if(!istype(attacking_item, /obj/item/fishing_tackle) && !attacking_item.is_fishing_bait())
		return ..()
	if(use_check(user) || user.get_active_hand() != attacking_item || !user.unEquip(attacking_item, target = src))
		return TRUE
	if(QDELETED(attacking_item) || attacking_item.loc != src)
		return TRUE
	var/obj/item/old
	if(istype(attacking_item, /obj/item/fishing_tackle/line))
		old = line
		line = attacking_item
	else if(istype(attacking_item, /obj/item/fishing_tackle/hook))
		old = hook
		hook = attacking_item
	else if(istype(attacking_item, /obj/item/fishing_tackle/rig))
		old = rig
		rig = attacking_item
	else
		old = bait
		bait = attacking_item
	if(old)
		user.put_in_hands(old)
	to_chat(user, SPAN_NOTICE("You attach \the [attacking_item] to \the [src]."))
	update_icon()
	return TRUE

/obj/item/fishing_rod/verb/remove_bait()
	set name = "Remove Bait"
	set category = "Object"
	set src in usr

	var/mob/user = usr
	if(use_check_and_message(user))
		return
	if(user.get_active_hand() != src)
		to_chat(user, SPAN_NOTICE("Hold the rod in your active hand first."))
		return
	if(challenge)
		to_chat(user, SPAN_WARNING("Reel in the line first."))
		return
	if(!length(contents))
		to_chat(user, SPAN_NOTICE("There's nothing left to remove."))
		return
	var/obj/item/chosen = tgui_input_list(user, "What would you like to remove from the rod?", name, contents.Copy())
	if(!istype(chosen) || QDELETED(src) || QDELETED(chosen) || chosen.loc != src || challenge || use_check(user) || user.get_active_hand() != src)
		return
	user.put_in_hands(chosen)
	to_chat(user, SPAN_NOTICE("You remove \the [chosen]."))

/obj/item/fishing_rod/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == line)
		line = null
	else if(gone == hook)
		hook = null
	else if(gone == rig)
		rig = null
	else if(gone == bait)
		bait = null
	else
		return
	if(!QDELETED(src))
		QDEL_NULL(challenge)
		update_icon()

/obj/item/fishing_rod/attack_self(mob/user, modifiers)
	if(..() || use_check(user) || user.get_active_hand() != src)
		return
	if(challenge)
		to_chat(user, SPAN_NOTICE("You reel in your line."))
		QDEL_NULL(challenge)
		return
	auto_reel = !auto_reel
	to_chat(user, SPAN_NOTICE("You switch to [auto_reel ? "automatic reeling. Prized fish won't take the hook" : "manual reeling"]."))

/obj/item/fishing_rod/dropped(mob/user)
	. = ..()
	if(user)
		UnregisterSignal(user, COMSIG_ATOM_DIR_CHANGE)
	QDEL_NULL(challenge)

/// Trace each segment so glass, closed doors and solid corners block the line.
/obj/item/fishing_rod/proc/can_cast(mob/user, turf/water)
	if(QDELETED(user) || QDELETED(water) || !isturf(user.loc) || user.z != water.z || get_dist(user, water) > cast_range)
		return FALSE
	if(!line || !hook || user.get_active_hand() != src || use_check(user, USE_FORCE_SRC_IN_USER))
		return FALSE
	var/turf/previous = user.loc
	for(var/turf/tile as anything in get_line(user, water))
		if(tile == previous)
			continue
		if(tile.density || !tile.Adjacent(previous) || !tile.ClickCross(get_dir(tile, previous), FALSE))
			return FALSE
		previous = tile
	return TRUE

/obj/item/fishing_rod/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!isturf(target) || challenge)
		return
	var/turf/water = target
	var/datum/fishing_ground/ground = water.fishing_ground()
	if(!ground)
		to_chat(user, SPAN_WARNING("There's nothing to fish for here."))
		return
	if(!line || !hook)
		to_chat(user, SPAN_WARNING("Fit a fishing line and a hook before casting."))
		return
	if(!can_cast(user, water))
		to_chat(user, SPAN_WARNING("Choose a clear spot in the water within [cast_range] tiles."))
		return
	for(var/obj/item/fishing_rod/other in user.get_held_items())
		if(other.challenge)
			to_chat(user, SPAN_WARNING("Reel in your other line first."))
			return
	if(!bait)
		to_chat(user, SPAN_WARNING("You're less likely to catch a fish without bait."))
	challenge = new(user, src, water, ground)
	challenge.start()
