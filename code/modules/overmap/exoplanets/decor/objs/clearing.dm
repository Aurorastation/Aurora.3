/obj/structure/clearing
	name = "clearing"
	desc = "A small clearing from surrounding terrain or foliage."
	icon = 'icons/obj/flora/clearing.dmi'
	icon_state = "smooth"
	blend_mode = BLEND_MULTIPLY
	density = FALSE
	anchored = TRUE
	smoothing_flags = SMOOTH_MORE
	canSmoothWith = list(
		/obj/structure/clearing,
		/obj/structure/lattice/catwalk,
		/obj/structure/lattice/catwalk/indoor,
		/turf/simulated/floor/concrete,
		/turf/simulated/floor/plating,
		/turf/simulated/floor/tiled,
		/turf/simulated/floor/wood,
		/turf/simulated/wall
	)

/obj/structure/clearing/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/material/minihoe))
		visible_message(SPAN_NOTICE("\The [visual_actor(user)] starts adjusting the \the [src]"), visible_message_flags = LOCAL_MESSAGE)
		if(attacking_item.use_tool(src, user, 50, volume = 50))
			visible_message(SPAN_NOTICE("\The [visual_actor(user)] adjusts \the [src]!"), visible_message_flags = LOCAL_MESSAGE)
			qdel(src)
		else
			to_chat(user, SPAN_NOTICE("You stop adjusting the terrain."))
		return

/obj/structure/clearing/update_icon()
	if(istype(loc,/turf/simulated/floor/exoplanet))
		var/turf/simulated/floor/exoplanet/E = loc
		if(E.dirt_color)
			color = E.dirt_color
