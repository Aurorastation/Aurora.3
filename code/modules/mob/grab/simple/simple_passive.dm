/singleton/grab/simple
	desc = "A loose grip lets you drag the target. Click a loose item's current turf to reposition it on the table placement grid. Drop the grip to let go."
	name = "simple grab"
	shift = 8
	point_blank_mult = 1
	break_chance_table = list(15, 60, 100)

	action_cooldown = 0

	grab_color = "#CCCCCC"
	grab_text_state = null
	action_verb = "pulling"

/singleton/grab/simple/hit_with_grab(obj/item/grab/G, atom/A, proximity_flag)
	if(QDELETED(G) || !istype(G) || G.resolving_hit || !proximity_flag)
		return FALSE

	// Activating a crate/locker grip uses the same interaction as clicking its target.
	if(istype(A, /obj/structure/closet))
		return A.grab_attack(G, G.grabber)

	G.resolving_hit = TRUE
	A.attack_hand(G.grabber)
	G.resolving_hit = FALSE
	return TRUE

/singleton/grab/simple/upgrade(obj/item/grab/G)
	return

/singleton/grab/simple/on_hit_disarm(obj/item/grab/G, atom/A, proximity)
	return FALSE

/singleton/grab/simple/on_hit_grab(obj/item/grab/G, atom/A, proximity)
	return FALSE

/singleton/grab/simple/on_hit_harm(obj/item/grab/G, atom/A, proximity)
	return FALSE

/singleton/grab/simple/resolve_openhand_attack(obj/item/grab/G)
	return FALSE
