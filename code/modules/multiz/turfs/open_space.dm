/**
 * Open turf class.
 *
 * All atoms are able to pass through this, and also to see under it.
 */
/turf/simulated/open
	name = "open space"
	icon = 'icons/turf/space.dmi'
	// This plane feeds the light mask. Every pixel needs alpha to reveal the deck below.
	icon_state = "opendebug"
	density = 0
	pathweight = 100000 //Seriously, don't try and path over this one numbnuts
	is_hole = TRUE
	underfloor_accessibility = UNDERFLOOR_INTERACTABLE
	roof_type = null
	footstep_sound = null
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	plane = TRANSPARENT_FLOOR_PLANE
	layer = SPACE_LAYER
	explosion_resistance = 3
	z_flags = ZM_ALLOW_ATMOS
	turf_flags = TURF_FLAG_BACKGROUND
	pathing_pass_method = TURF_PATHING_PASS_NO //You'll fall down most likely, unless no gravity, but not worth the processing just for this special case

	// A lazy list to contain a list of mobs who are currently scaling
	// up this turf. Used in human/can_fall.

	var/tmp/list/climbers

/**
 * An override of turf/Enter() to make it so that magboots allow you to stop
 * falling off the damned rock.
 */
/turf/simulated/open/Enter(mob/living/carbon/human/mover, atom/oldloc)
	if (istype(mover) && isturf(oldloc))
		if (mover.Check_Shoegrip(FALSE) && mover.can_fall(below, src))
			to_chat(mover, SPAN_NOTICE("You are stopped from falling off the edge by \the [mover.shoes] you're wearing!"))
			return FALSE

	return ..()

/turf/proc/CanZPass(atom/A, direction, climbing = FALSE)
	if(z == A.z) //moving FROM this turf
		return direction == UP //can't go below
	else
		if(direction == UP) //on a turf below, trying to enter
			return 0
		if(direction == DOWN) //on a turf above, trying to enter
			return !density

/turf/proc/GetZPassBlocker()
	return src

/turf/simulated/open/CanZPass(atom/A, direction, climbing = FALSE)
	// Climbers can pull themselves over a catwalk's edge; falling and flight still treat it as a floor.
	if(!climbing && locate(/obj/structure/lattice/catwalk, src))
		if(z == A.z)
			if(direction == DOWN)
				return FALSE
		else if(direction == UP)
			return FALSE
	return 1

/turf/simulated/open/GetZPassBlocker()
	var/obj/structure/lattice/catwalk/catwalk = locate(/obj/structure/lattice/catwalk, src)
	if(catwalk)
		return catwalk
	return src

/turf/space/CanZPass(atom/A, direction, climbing = FALSE)
	if(!climbing && locate(/obj/structure/lattice/catwalk, src))
		if(z == A.z)
			if(direction == DOWN)
				return 0
		else if(direction == UP)
			return 0
	return 1

/turf/space/GetZPassBlocker()
	var/obj/structure/lattice/catwalk/catwalk = locate(/obj/structure/lattice/catwalk, src)
	if(catwalk)
		return catwalk
	return src

/**
 * Add a falling atom by default. Even if it's not an atom that can actually fall.
 * SSfalling will check this on its own and remove if necessary. This is saner, as it
 * centralizes control to SSfalling.
 */
/turf/simulated/open/Entered(atom/movable/mover)
	..()
	if (is_hole)
		ADD_FALLING_ATOM(mover)

// Override to deny a climber exit if they're set to adhere to CLIMBER_NO_EXIT
/turf/simulated/open/Exit(atom/movable/mover, atom/newloc)
	// A blocked step must not release a wall grip. Exited handles successful movement.
	if (LAZYACCESS(climbers, mover) & CLIMBER_NO_EXIT)
		remove_climber(mover)
		if (is_hole)
			ADD_FALLING_ATOM(mover)
		return FALSE

	return ..()

// Remove from climbers just in case.
/turf/simulated/open/Exited(atom/movable/mover, atom/newloc)
	..()
	LAZYREMOVE(climbers, mover)

/// A ladder supports mobs, while stairs and lattices also support loose objects.
/turf/proc/has_footing(atom/movable/mover)
	return has_lattice() || locate(/obj/structure/stairs, src) || (ismob(mover) && locate(/obj/structure/ladder, src))

/turf/simulated/open/Destroy()
	if(below?.above == src)
		below.above = null
	below = null
	LAZYCLEARLIST(climbers)
	UNSETEMPTY(climbers)
	return ..()

/**
 * Used to add a climber to the climbers list. Climbers do not fall down this specific tile.
 *
 * @param climber The atom to be added as a climber.
 * @param flags Bitflags to control the status of the climber. Should always be non-0!
 *
 * @return TRUE if a climber was successfully added. FALSE if the climber is already
 * present or an error occured.
 */
/turf/simulated/open/proc/add_climber(atom/climber, flags = CLIMBER_DEFAULT)
	if (!flags)
		return FALSE

	if (LAZYACCESS(climbers, climber))
		return FALSE

	LAZYINITLIST(climbers)
	climbers[climber] = flags
	return TRUE

/**
 * Used to remove a climber from the climbers list. Returns the flags the climber
 * was assigned.
 *
 * @param climber The atom to be removed from climbers.
 *
 * @return The flags assigned to the climber if it was present in the list. 0 otherwise.
 */
/turf/simulated/open/proc/remove_climber(atom/climber)
	. = 0

	if (LAZYACCESS(climbers, climber))
		. = climbers[climber]
		LAZYREMOVE(climbers, climber)

/turf/simulated/open/airless
	initial_gas = null
	temperature = TCMB

/turf/simulated/open/chasm
	icon = 'icons/turf/smooth/chasms_seethrough.dmi'
	icon_state = "debug"
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	plane = FLOOR_PLANE
	layer = LOW_FLOOR_LAYER
	smoothing_flags = SMOOTH_TRUE | SMOOTH_BORDER | SMOOTH_NO_CLEAR_ICON
	smoothing_hints = SMOOTHHINT_CUT_F | SMOOTHHINT_ONLY_MATCH_TURF | SMOOTHHINT_TARGETS_NOT_UNIQUE
	name = "hole"

/turf/simulated/open/chasm/airless
	initial_gas = null
	temperature = TCMB
	icon_state = "debug_airless"

/turf/simulated/open/chasm/Initialize()
	. = ..()
	icon_state = "Fill"

/turf/simulated/open/chasm/get_smooth_underlay_icon(mutable_appearance/underlay_appearance, turf/asking_turf, adjacency_dir)
	underlay_appearance.icon = 'icons/turf/basalt.dmi'
	underlay_appearance.icon_state = "basalt"
	if (prob(20))
		underlay_appearance.icon_state += "[rand(0,12)]"
	return TRUE

/turf/simulated/open/post_change()
	..()
	update()

/turf/simulated/open/Initialize(mapload)
	. = ..()
	update(mapload)
	return INITIALIZE_HINT_LATELOAD

/turf/simulated/open/LateInitialize()
	ADD_TURF_TRANSPARENCY(src, TRAIT_SOURCE_INHERENT)

	// atmos override, similar to how it's done in exoplanet type turfs
	if(SSatlas.current_map.use_overmap)
		var/datum/site = GLOB.map_sectors["[z]"]
		var/datum/template = GLOB.map_templates["[z]"]

		// we don't use open turfs in auto generated exoplanets as of the date of this commit, but incase that changes in future, this will save you from a minor headache!
		if(istype(site, /obj/effect/overmap/visitable/sector/exoplanet))
			var/obj/effect/overmap/visitable/sector/exoplanet/exoplanet = site
			if(exoplanet.atmosphere)
				initial_gas = exoplanet.atmosphere.gas.Copy()
				temperature = exoplanet.atmosphere.temperature

		// for away sites, only applied if we're in an outside area
		else if(istype(template, /datum/map_template/ruin/away_site))
			var/datum/map_template/ruin/away_site/away_site = template
			var/area/A = get_area(src)
			if(away_site.exoplanet_atmosphere && A.is_outside)
				initial_gas = away_site.exoplanet_atmosphere.gas.Copy()
				temperature = away_site.exoplanet_atmosphere.temperature


/**
 * Updates the turf with open turf's variables and basically resets it properly.
 */
/turf/simulated/open/proc/update(mapload = FALSE)
	var/turf/T = get_turf(src)
	var/turf/old_below = below
	below = GET_TURF_BELOW(T)

	// Edge case for when an open turf is above space on the lowest level.
	if (old_below && old_below != below && old_below.above == src)
		old_below.above = null
	if (below)
		below.above = src

	if (mapload)
		for (var/obj/O in src)	// We're not going to try to make mobs fall here for performance reasons - they shouldn't be mapped in on openturfs anyways.
			if (is_hole && O.simulated)
				ADD_FALLING_ATOM(O)
	else
		for (var/thing in src)
			var/obj/O = thing	// This might not be an obj.
			if (isobj(O))
				SEND_SIGNAL(O, COMSIG_OBJ_HIDE, underfloor_accessibility)
			if (is_hole && O.simulated)
				ADD_FALLING_ATOM(O)

/turf/simulated/open/update_dirt()
	return 0

/turf/simulated/open/get_base_underfloor_accessibility()
	return UNDERFLOOR_INTERACTABLE

/turf/simulated/open/examine(mob/user, distance, is_adjacent, infix, suffix, show_extended)
	. = ..()
	if(isliving(user))
		var/mob/living/looker = user
		if(looker.Adjacent(src) && !looker.incapacitated())
			looker.look_down_open_space(src)

/turf/simulated/open/get_examine_text(mob/user, distance, is_adjacent, infix, suffix)
	. = ..()
	if(distance <= 2)
		var/depth = 1
		var/turf/current_turf = get_turf(src)
		for(var/turf/T = GET_TURF_BELOW(current_turf); isopenspace(T); T = GET_TURF_BELOW(T))
			depth += 1
		. += "It is about [depth] level\s deep."
	if(ishuman(user))
		var/mob/living/carbon/human/climber = user
		if(climber.has_climb_route(src, DOWN))
			var/climb_tooltip = SPAN_TOOLTIP("Face the opening from the ledge or cling to a wall over the drop. Use Move Downwards (.) to descend one level.", "climb")
			. += "You can [climb_tooltip] down this safely."


/turf/simulated/open/is_open()
	return TRUE

/turf/simulated/open/update_icon(mapload)
	return

/turf/simulated/open/attackby(obj/item/attacking_item, mob/user)
	var/obj/item/stack/material/glass/sheets = attacking_item
	if(istype(sheets))
		var/singleton/flooring/pane = sheets.get_build_flooring()
		if(pane?.covers_open_space)
			return pane.try_build(src, sheets, user)

	if (istype(attacking_item, /obj/item/stack/rods))
		var/obj/structure/lattice/L = locate(/obj/structure/lattice, src)
		if(L)
			return
		var/obj/item/stack/rods/R = attacking_item
		if (R.use(1))
			to_chat(user, SPAN_NOTICE("You lay down the support lattice."))
			playsound(src, 'sound/weapons/Genhit.ogg', 50, 1)
			new /obj/structure/lattice(locate(src.x, src.y, src.z))
		return

	if (istype(attacking_item, /obj/item/stack/tile))
		var/obj/structure/lattice/L = locate(/obj/structure/lattice, src)
		if(L)
			var/obj/item/stack/tile/floor/S = attacking_item
			if (S.get_amount() < 1)
				return
			qdel(L)
			playsound(src, 'sound/weapons/Genhit.ogg', 50, 1)
			S.use(1)
			ChangeTurf(/turf/simulated/floor/airless)
			return
		else
			to_chat(user, SPAN_WARNING("The plating is going to need some support."))

	//To lay cable.
	if(attacking_item.tool_behaviour == TOOL_CABLECOIL)
		var/obj/item/stack/cable_coil/coil = attacking_item
		coil.turf_place(src, user)
		return
	return

/turf/simulated/open/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Face the opening from the ledge and use Move Downwards to climb down one level. If there's a wall below, you can hang on to it."
	. += "Drag yourself onto adjacent open space beside a wall to cling to it. You need a free hand and, under gravity, light gear."
	. += "While hanging, use Move Upwards or Move Downwards to climb. Move along the wall, step onto solid ground, or drop the grip to fall."

//Most things use is_plating to test if there is a cover tile on top (like regular floors)
/turf/simulated/open/is_plating()
	return TRUE

/turf/simulated/open/add_tracks(var/list/DNA, var/comingdir, var/goingdir, var/bloodcolor=COLOR_HUMAN_BLOOD)
	return

//Returns the roof type of the turf below
/turf/simulated/open/get_roof_type()
	var/turf/t = GET_TURF_BELOW(src)
	if(!t)
		return null
	return t.roof_type
