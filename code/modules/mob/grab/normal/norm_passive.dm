/singleton/grab/normal/passive
	desc = "A loose hold allows the target to move. Click the grip to start tightening it."
	name = "passive hold"
	upgrade = /singleton/grab/normal/struggle
	shift = 8
	point_blank_mult = 1.1
	break_chance_table = list(15, 60, 100)

	action_verb = "holding"

/singleton/grab/normal/passive/on_hit_disarm(var/obj/item/grab/G, var/atom/A, var/proximity)
	if(proximity)
		to_chat(G.grabber, SPAN_WARNING("Your grip isn't strong enough to pin."))
	return FALSE

/singleton/grab/normal/passive/on_hit_grab(var/obj/item/grab/G, var/atom/A, var/proximity)
	if(proximity)
		to_chat(G.grabber, SPAN_WARNING("Your grip isn't strong enough to jointlock."))
	return FALSE

/singleton/grab/normal/passive/on_hit_harm(var/obj/item/grab/G, var/atom/A, var/proximity)
	if(proximity)
		to_chat(G.grabber, SPAN_WARNING("Your grip isn't strong enough to dislocate."))
	return FALSE

/singleton/grab/normal/passive/resolve_openhand_attack(var/obj/item/grab/G)
	return FALSE
