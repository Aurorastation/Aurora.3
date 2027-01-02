/turf
	icon = 'icons/turf/flooring/plating.dmi'
	icon_state = "plating"
	level = 1
	luminosity = 1

	layer = TURF_LAYER
	vis_flags = VIS_INHERIT_ID // Important for interaction with and visualization of openspace.

	var/holy = 0

	// Initial air contents (in moles)
	var/list/initial_gas

	//Properties for airtight tiles (/wall)
	var/thermal_conductivity = 0.05
	var/heat_capacity = 1

	//Properties for both
	var/temperature = T20C      // Initial turf temperature.
	var/blocks_air = 0          // Does this turf contain air/let air through?

	// General properties.
	var/icon_old = null
	/// How much does it cost to pathfind over this turf?
	var/pathweight = 1
	/// Has the turf been blessed?
	var/blessed = 0

	var/footstep_sound = SFX_FOOTSTEP_TILES

	var/list/decals
	var/list/blueprints
	/// Cellular automata currently occupying this turf.
	var/list/datum/automata_cell/autocells

	/// If true, turf will be treated as space or a hole
	var/is_hole
	var/tmp/turf/baseturf
	/// Cached open turf above this turf.
	var/tmp/turf/above
	/// Cached turf below this turf.
	var/tmp/turf/below
	/// If this Z-turf leads to space, uninterrupted.
	var/tmp/z_eventually_space = FALSE
	/// Multiz turf flags used by nonvisual systems such as ZAS.
	var/z_flags

	/// The turf type we spawn as a roof.
	var/roof_type = null
	var/tmp/roof_flags = 0

	/// How much the turf slows down movement, if any.
	var/movement_cost = 0

	// Footprint info
	/// Whether footprints will appear on this turf
	var/tracks_footprint = TRUE
	/// Whether stepping on this turf will dirty your shoes or feet with the below
	var/does_footprint = FALSE
	/// The hex color produced by the turf
	var/footprint_color
	/// How far the tracks last
	var/track_distance = 12

	/// tgstation-style underfloor visibility and interaction state for this turf's contents.
	var/underfloor_accessibility = UNDERFLOOR_HIDDEN

	//Mining resources (for the large drills).
	var/has_resources
	var/list/resources
	var/image/resource_indicator

	// Plating data.
	var/base_name = "plating"
	var/base_desc = "The naked hull."
	var/base_icon = 'icons/turf/flooring/plating.dmi'
	var/base_icon_state = "plating"
	var/base_color = null

	///Lumcount added by sources other than lighting datum objects, such as the overlay lighting component.
	var/dynamic_lumcount = 0

	/// Hybrid masks affecting this turf; each mask holds a reverse link.
	var/tmp/list/hybrid_lights_affecting

	///List of light sources affecting this turf.
	///Which directions does this turf block the vision of, taking into account both the turf's opacity and the movable opacity_sources.
	var/directional_opacity = NONE
	///Lazylist of movable atoms providing opacity sources.
	var/list/atom/movable/opacity_sources

	///for clean log spam.
	var/last_clean

	/// Should this turf ever possibly have starlight rendered on it? If it definitely never ever should, set to false.
	/// Check update_starlight for possible situations wherein starlight may be rendered on a turf in the first place.
	var/use_starlight = TRUE

	///what /mob/oranges_ear instance is already assigned to us as there should only ever be one.
	///used for guaranteeing there is only one oranges_ear per turf when assigned, speeds up view() iteration
	var/mob/oranges_ear/assigned_oranges_ear

	/// Turf bitflags, see code/__DEFINES/flags.dm
	var/turf_flags = NONE

	/// How pathing algorithm will check if this turf is passable by itself (not including content checks). By default it's just density check.
	/// WARNING: Currently to use a density shortcircuiting this does not support dense turfs with special allow through function
	var/pathing_pass_method = TURF_PATHING_PASS_DENSITY

	// Some quick notes on the vars below: is_outside should be left set to OUTSIDE_AREA unless you
	// EXPLICITLY NEED a turf to have a different outside state to its area (ie. you have used a
	// roofing tile). By default, it will ask the area for the state to use, and will update on
	// area change. When dealing with weather, it will check the entire z-column for interruptions
	// that will prevent it from using its own state, so a floor above a level will generally
	// override both area is_outside, and turf is_outside. The only time the base value will be used
	// by itself is if you are dealing with a non-multiz level, or the top level of a multiz chunk.

	// Weather relies on is_outside to determine if it should apply to a turf or not and will be
	// automatically updated on ChangeTurf set_outside etc. Don't bother setting it manually, it will
	// get overridden almost immediately.

	// TL;DR: just leave these vars alone.
	var/tmp/obj/abstract/weather_system/weather
	var/tmp/is_outside = OUTSIDE_AREA
	var/tmp/last_outside_check = OUTSIDE_UNCERTAIN

/turf/proc/update_plane_from_z()
	if(!SSmapping.max_plane_offset || z < 1 || !SSmapping.z_level_to_plane_offset || z > length(SSmapping.z_level_to_plane_offset))
		return

	var/plane_offset = SSmapping.z_level_to_plane_offset[z]
	if(isnull(plane_offset))
		return

	var/true_plane = PLANE_TO_TRUE(plane)
	if(!isnull(true_plane))
		SET_PLANE_W_SCALAR(src, true_plane, plane_offset)

/turf/reset_plane_and_layer()
	. = ..()
	update_plane_from_z()
	return .

// Parent code is duplicated in here instead of ..() for performance reasons.
// There's ALSO a copy of this in mine_turfs.dm!
/turf/Initialize(mapload, ...)
	SHOULD_CALL_PARENT(FALSE)

	if(flags_1 & INITIALIZED_1)
		stack_trace("Warning: [src]([type]) initialized multiple times!")
	flags_1 |= INITIALIZED_1

	update_plane_from_z()

	if(SSmapping.max_plane_offset)
		notify_multiz_turf_new()

	// By default, vis_contents is inherited from the turf that was here before.
	if(length(vis_contents))
		vis_contents.Cut()

	for(var/atom/movable/content as anything in src)
		Entered(content, src)

	if (is_station_level(z))
		GLOB.station_turfs += src

	if (smoothing_flags)
		QUEUE_SMOOTH(src)

	var/area/A = loc

	if(A.base_turf)
		baseturf = A.base_turf
	else if(!baseturf)
		// Hard-coding this for performance reasons.
		baseturf = SSatlas.current_map.base_turf_by_z["[z]"] || /turf/space

	update_starlight()

	if (light_range && light_power)
		update_light()

	//Get area light
	var/area/current_area = loc
	var/offset = GET_TURF_PLANE_OFFSET(src)
	if(offset && current_area?.lighting_effects && length(current_area.lighting_effects) >= offset + 1)
		overlays += current_area.lighting_effects[offset + 1]

	if(opacity)
		directional_opacity = ALL_CARDINALS

	if (A.area_flags & AREA_FLAG_SPAWN_ROOF)
		spawn_roof()

	return INITIALIZE_HINT_NORMAL

/turf/Destroy()
	for(var/atom/movable/lighting_mask/mask as anything in hybrid_lights_affecting?.Copy())
		mask.unlink_turf_from_light(src)
		mask.queue_mask_update()
	hybrid_lights_affecting = null
	if (!changing_turf)
		crash_with("Improper turf qdeletion.")

	changing_turf = FALSE

	if(SSmapping.max_plane_offset)
		var/turf/above_turf = GET_TURF_ABOVE(src)
		if(above_turf)
			above_turf.multiz_turf_del(src, DOWN)
		var/turf/below_turf = GET_TURF_BELOW(src)
		if(below_turf)
			below_turf.multiz_turf_del(src, UP)

	if (is_station_level(z))
		GLOB.station_turfs -= src

	remove_cleanables(TRUE)
	cleanup_roof()

	resource_indicator = null

	..()
	if(length(vis_contents))
		vis_contents.Cut()
	return QDEL_HINT_IWILLGC

/turf/proc/get_smooth_underlay_icon(mutable_appearance/underlay_appearance, turf/asking_turf, adjacency_dir)
	underlay_appearance.appearance = src
	underlay_appearance.dir = adjacency_dir
	return TRUE

/// Handles starlight for turfs for whose area's needs_starlight var is set to true.
/// Logic unique to space turfs is set within a child proc of this!
/// If this proc handles starlight, its child doesn't have to - therefore, we return TRUE.
/// If it has failed to handle starlight, we return FALSE so the subsequent logic for space turfs can run.
/turf/proc/update_starlight()
	// We don't render starlight if config says we shouldn't.
	if(!GLOB.config.starlight)
		return TRUE

	// If this turf specifically shouldn't be receiving starlight, we cut it here.
	if(!use_starlight)
		return TRUE

	// All area turfs are covered here - they should be starlit if their area's needs_starlight var is true, otherwise they
	// are set to their default lighting. Areas can change in-game, so this needs to support removing starlight from a turf too.
	// We do this prior to the unique space logic so this also covers space turfs within a needs_starlight area.
	var/area/A = get_area(src)
	if(A.needs_starlight)
		set_light(SSatlas.current_sector.starlight_range, SSatlas.current_sector.starlight_power, SSparallax.starlight_color)
		return TRUE
	else // If we aren't assigning starlight lighting, set the lighting to default so it's possible to undo starlight lighting if an area changes.
		set_default_lighting()
		return FALSE

/// Restores the default lighting of a turf.
/turf/proc/set_default_lighting()
	set_light(initial(light_range), initial(light_power), initial(light_color))

/turf/ex_act(severity)
	return 0

/turf/IsObscured(ignore_window_cover = FALSE)
	for(var/atom/movable/cover as anything in contents)
		if(ignore_window_cover && istype(cover, /obj/structure/window))
			continue
		if(cover.density && (cover.atom_flags & ATOM_FLAG_OBSCURES_BELOW))
			return TRUE
	return FALSE

/turf/proc/is_solid_structure()
	return !(turf_flags & TURF_FLAG_BACKGROUND) || locate(/obj/structure/lattice, src)

/turf/proc/is_space()
	return 0

/turf/proc/is_intact()
	return 0

/turf/grab_attack(obj/item/grab/G, mob/user)
	if(G.grabbed != user && !G.has_grab_flags(GRAB_SHARE_TILE))
		user.setClickCooldown(DEFAULT_QUICK_COOLDOWN)
		step(G.grabbed, get_dir(G.grabbed.loc, src))
	return TRUE

/turf/attack_hand(mob/user)
	. = ..()
	if(!(user.canmove) || user.restrained())
		return FALSE

	// Check if objects in the turf want to intercept the click.
	var/datum/component/turf_hand/best_interceptor
	for(var/atom/A in src)
		var/datum/component/turf_hand/TH = A.GetComponent(/datum/component/turf_hand)
		if(TH && (!best_interceptor || TH.priority > best_interceptor.priority))
			best_interceptor = TH

	if(best_interceptor)
		best_interceptor.OnHandInterception(user)
	else if(isliving(user) && is_fortification_snow())
		gather_snow_by_hand(user)

	return TRUE

/// Call to move a turf from its current area to a new one
/turf/proc/change_area(area/old_area, area/new_area)
	//don't waste our time
	if(old_area == new_area)
		return

	//move the turf

	old_area?.remove_turf_from_z_cache(src)
	new_area.contents += src
	new_area?.add_turf_to_z_cache(src)

	/* START AURORA SNOWFLAKE */
	var/old_outside = is_outside()

	var/is_old_area_valid = !QDELETED(old_area) && istype(old_area)
	var/is_new_area_valid = !QDELETED(new_area) && istype(new_area)

	for(var/atom/movable/AM in src)
		if(is_old_area_valid)
			old_area.Exited(AM)

		if(is_new_area_valid)
			new_area.Entered(AM)
			// The loc is due to multi-tile doors moving otherwise because they occupy multiple places.
			if(AM.loc == src && istype(AM, /obj/structure/machinery))
				var/obj/structure/machinery/M = AM
				M.shuttle_move(src)

	last_outside_check = OUTSIDE_UNCERTAIN
	if(is_outside == OUTSIDE_AREA && (is_outside() != old_outside))
		update_weather()
	/* END AURORA SNOWFLAKE */

	//changes to make after turf has moved
	on_change_area(old_area, new_area)

/// Allows for reactions to an area change without inherently requiring change_area() be called (I hate maploading)
/turf/proc/on_change_area(area/old_area, area/new_area)
	transfer_area_lighting(old_area, new_area)
	last_outside_check = OUTSIDE_UNCERTAIN
	update_outdoor_atmosphere()

/turf/proc/multiz_turf_del(turf/changed_turf, direction)
	SEND_SIGNAL(src, COMSIG_TURF_MULTIZ_DEL, changed_turf, direction)

/// During world expansion get_step() can return a turf reference before BYOND
/// constructs its target. It passes a truth check and isturf(), but fails istype().
/turf/proc/notify_multiz_turf_new()
	var/turf/above_turf = GET_TURF_ABOVE(src)
	if(istype(above_turf))
		above_turf.multiz_turf_new(src, DOWN)
	var/turf/below_turf = GET_TURF_BELOW(src)
	if(istype(below_turf))
		below_turf.multiz_turf_new(src, UP)

/turf/proc/multiz_turf_new(turf/changed_turf, direction)
	SEND_SIGNAL(src, COMSIG_TURF_MULTIZ_NEW, changed_turf, direction)

// /turf/Enter(atom/movable/mover as mob|obj, atom/forget as mob|obj|turf|area)
// 	if(movement_disabled && usr.ckey != movement_disabled_exception)
// 		to_chat(usr, SPAN_WARNING("Movement is admin-disabled.")) //This is to identify lag problems)
// 		return

// 	..()

// 	if (!mover || !isturf(mover.loc) || isobserver(mover))
// 		return 1

// 	//First, check objects to block exit that are not on the border
// 	for(var/obj/obstacle in mover.loc)
// 		if(!(obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (mover != obstacle) && (forget != obstacle))
// 			if(!obstacle.CheckExit(mover, src))
// 				mover.Collide(obstacle)
// 				return 0

// 	//Now, check objects to block exit that are on the border
// 	for(var/obj/border_obstacle in mover.loc)
// 		if((border_obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (mover != border_obstacle) && (forget != border_obstacle))
// 			if(!border_obstacle.CheckExit(mover, src))
// 				mover.Collide(border_obstacle)
// 				return 0

// 	//Next, check objects to block entry that are on the border
// 	for(var/obj/border_obstacle in src)
// 		if(border_obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER)
// 			if(!border_obstacle.CanPass(mover, mover.loc, 1, 0) && (forget != border_obstacle))
// 				mover.Collide(border_obstacle)
// 				return 0

// 	//Then, check the turf itself
// 	if (!src.CanPass(mover, src))
// 		mover.Collide(src)
// 		return 0

// 	//Finally, check objects/mobs to block entry that are not on the border
// 	for(var/atom/movable/obstacle in src)
// 		if(!(obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER))
// 			if(!obstacle.CanPass(mover, mover.loc, 1, 0) && (forget != obstacle))
// 				mover.Collide(obstacle)
// 				return 0
// 	return 1 //Nothing found to block so return success!

//There's a lot of QDELETED() calls here if someone can figure out how to optimize this but not runtime when something gets deleted by a Bump/CanPass/Cross call, lemme know or go ahead and fix this mess - kevinz000
/turf/Enter(atom/movable/mover)
	// Do not call ..()
	// Byond's default turf/Enter() doesn't have the behaviour we want with Bump()
	// By default byond will call Bump() on the first dense object in contents
	// Here's hoping it doesn't stay like this for years before we finish conversion to step_
	var/atom/first_bump
	// var/can_pass_self = CanPass(mover, get_dir(src, mover))
	var/can_pass_self = CanPass(mover, get_step(src, get_dir(src, mover)), 1, 0)

	/* START AURORA SNOWFLAKE CHECK EXIT BS*/

	//Objects to block exit that are not on the border
	for(var/obj/obstacle in mover.loc)
		if(!(obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (mover != obstacle))
			if(!obstacle.CheckExit(mover, src))
				mover.Collide(obstacle)
				return FALSE

	//Objects to block exit that are on the border
	for(var/obj/obstacle in mover.loc)
		if((obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) && (mover != obstacle))
			if(!obstacle.CheckExit(mover, src))
				mover.Collide(obstacle)
				return FALSE

	/* END AURORA SNOWFLAKE CHECK EXIT BS*/

	if(can_pass_self)
		var/atom/mover_loc = mover.loc
		// var/mover_is_phasing = mover.movement_type & PHASING
		var/mover_is_phasing = FALSE
		for(var/atom/movable/thing as anything in contents)
			if(thing == mover || thing == mover_loc) // Multi tile objects and moving out of other objects
				continue
			if(!thing.Cross(mover))
				if(QDELETED(mover)) //deleted from Cross() (CanPass is pure so it cant delete, Cross shouldnt be doing this either though, but it can happen)
					return FALSE
				//if(mover_is_phasing)
				if(mover_is_phasing)
					mover.Bump(thing)
					mover.Collide(thing) //Aurora snowflake
					if(QDELETED(mover)) //deleted from Bump()
						return FALSE
					continue
				else
					// if(!first_bump || ((thing.layer > first_bump.layer || thing.flags_1 & ON_BORDER_1) && !(first_bump.flags_1 & ON_BORDER_1)))
					if(!first_bump || ((thing.layer > first_bump.layer || thing.atom_flags & ATOM_FLAG_CHECKS_BORDER) && !(first_bump.atom_flags & ATOM_FLAG_CHECKS_BORDER)))
						first_bump = thing
	if(QDELETED(mover)) //Mover deleted from Cross/CanPass/Bump, do not proceed.
		return FALSE
	if(!can_pass_self) //Even if mover is unstoppable they need to bump us.
		first_bump = src
	if(first_bump)
		mover.Bump(first_bump)
		mover.Collide(first_bump) //Aurora snowflake
		// return (mover.movement_type & PHASING)
		return FALSE
	return TRUE

/turf/Entered(atom/movable/arrived, atom/old_loc)
	SEND_SIGNAL(arrived, COMSIG_TURF_ENTERED, src, old_loc)
	if(movement_disabled)
		to_chat(usr, SPAN_WARNING("Movement is admin-disabled.")) //This is to identify lag problems)
		return

	ASSERT(istype(arrived))

	var/obj/arrived_obj = arrived
	if(istype(arrived_obj) && arrived_obj.uses_undertile())
		arrived_obj.update_underfloor_from_turf()

	if(ismob(arrived))
		var/mob/M = arrived
		if(!M.lastarea)
			M.lastarea = get_area(M.loc)

		var/has_gravity = M.lastarea.has_gravity()
		if(!has_gravity)
			inertial_drift(M)

		// Footstep SFX logic moved to human_movement.dm - Move().

		else if(!is_hole)
			M.inertia_dir = 0

		if(!M.is_floating && (is_hole || !has_gravity))
			M.update_floating()
		else if(M.is_floating && !is_hole && has_gravity)
			M.update_floating()

	if(does_footprint && footprint_color && ishuman(arrived))
		var/mob/living/carbon/human/H = arrived
		if(H.can_make_footfall())
			if(H.shoes) //Adding ash to shoes
				var/obj/item/clothing/shoes/S = H.shoes
				if(istype(S))
					S.blood_color = footprint_color
					S.track_footprint = max(track_distance, S.track_footprint)

					if(!S.blood_overlay)
						S.generate_blood_overlay()
					if(S.blood_overlay?.color != footprint_color)
						S.CutOverlays(S.blood_overlay, ATOM_ICON_CACHE_PROTECTED)

					S.blood_overlay.color = footprint_color
					S.AddOverlays(S.blood_overlay, ATOM_ICON_CACHE_PROTECTED)
			else
				H.footprint_color = footprint_color
				H.track_footprint = max(track_distance, H.track_footprint)

		H.update_inv_shoes(TRUE)

	if(tracks_footprint && ishuman(arrived))
		var/mob/living/carbon/human/H = arrived
		// Prone movement can still leave a body trail without producing a footfall.
		if(H.can_make_footfall() || (H.lying && !H.buckled_to && !HAS_TRAIT(H, TRAIT_NO_FOOTFALL)))
			H.species?.deploy_trail(H, src)

	..()

	var/objects = 0
	if(arrived && (arrived.movable_flags & MOVABLE_FLAG_PROXMOVE) && arrived.simulated)
		for(var/atom/movable/oAM in range(1, src))
			if(objects > 100)
				break
			objects++

			if (oAM.simulated && (oAM.movable_flags & MOVABLE_FLAG_PROXMOVE))
				arrived.proximity_callback(oAM)

	//Items that are in phoron, but not on a mob, can still be contaminated.
	var/obj/item/I = arrived
	if(istype(I) && GLOB.vsc.plc.CLOTH_CONTAMINATION && I.can_contaminate())
		var/datum/gas_mixture/env = return_air(1)
		if(!env)
			return
		for(var/g in env.gas)
			if(gas_data.flags[g] & XGM_GAS_CONTAMINANT && env.gas[g] > gas_data.overlay_limit[g] + 1)
				I.contaminate()
				break

/turf/hitby(atom/movable/hitting_atom, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	. = ..()
	if(src.density)
		if(isliving(hitting_atom))
			var/mob/living/M = hitting_atom
			M.turf_collision(src, throwingdatum.speed)

/turf/proc/add_tracks(var/typepath, var/footprint_DNA, var/comingdir, var/goingdir, var/footprint_color=COLOR_HUMAN_BLOOD)
	var/obj/effect/decal/cleanable/blood/tracks/tracks = locate(typepath) in src
	if(!tracks)
		tracks = new typepath(src)
	tracks.add_tracks(footprint_DNA, comingdir, goingdir, footprint_color)

/atom/movable/proc/proximity_callback(atom/movable/AM)
	SHOULD_NOT_SLEEP(TRUE)

	HasProximity(AM, TRUE)
	if (!QDELETED(AM) && !QDELETED(src) && (AM.movable_flags & MOVABLE_FLAG_PROXMOVE))
		AM.HasProximity(src, TRUE)

/turf/proc/adjacent_fire_act(turf/simulated/floor/source, temperature, volume)
	return

/turf/proc/is_plating()
	return 0

/turf/proc/can_have_cabling()
	return FALSE

/turf/proc/can_lay_cable()
	return can_have_cabling() && underfloor_accessibility >= UNDERFLOOR_INTERACTABLE

/turf/proc/get_base_underfloor_accessibility()
	return is_plating() ? UNDERFLOOR_INTERACTABLE : UNDERFLOOR_HIDDEN

/turf/proc/get_cover_underfloor_accessibility()
	for(var/obj/structure/lattice/catwalk/indoor/cover in src)
		if(QDELETED(cover))
			continue
		var/obj/structure/lattice/catwalk/indoor/grate/grate = cover
		if(istype(grate))
			if(grate.cover_open)
				return UNDERFLOOR_INTERACTABLE
			// Mesh blocks tools, but leaves pipes and wires on exposed plating visible.
			return min(get_base_underfloor_accessibility(), UNDERFLOOR_VISIBLE)
		return UNDERFLOOR_VISIBLE

/turf/proc/recalculate_underfloor_accessibility()
	var/cover_accessibility = get_cover_underfloor_accessibility()
	if(!isnull(cover_accessibility))
		underfloor_accessibility = cover_accessibility
	else
		underfloor_accessibility = get_base_underfloor_accessibility()
	return underfloor_accessibility

/turf/attackby(obj/item/attacking_item, mob/user)
	if (can_lay_cable() && attacking_item.tool_behaviour == TOOL_CABLECOIL)
		var/obj/item/stack/cable_coil/coil = attacking_item
		coil.turf_place(src, user)
	else
		..()

/turf/proc/inertial_drift(atom/movable/A as mob|obj)
	if(!(A.last_move))
		return
	if((istype(A, /mob/) && src.x > 2 && src.x < (world.maxx - 1) && src.y > 2 && src.y < (world.maxy-1)))
		var/mob/M = A
		if(M.Allow_Spacemove(1))
			M.inertia_dir = 0
			return
		spawn(5)
			if((M && !(M.anchored) && !(LAZYLEN(M.grabbed_by)) && (M.loc == src)))
				if(M.inertia_dir)
					step(M, M.inertia_dir)
					return
				M.inertia_dir = M.last_move
				step(M, M.inertia_dir)
	return

/turf/proc/levelupdate()
	recalculate_underfloor_accessibility()
	for(var/obj/O in src)
		SEND_SIGNAL(O, COMSIG_OBJ_HIDE, underfloor_accessibility)

/turf/proc/AdjacentTurfs(var/check_blockage = TRUE)
	. = list()
	for(var/turf/t in orange(src,1))
		if(check_blockage)
			if(!t.density)
				if(!LinkBlocked(src, t) && !TurfBlockedNonWindow(t))
					. += t
		else
			. += t

/turf/proc/CardinalTurfs(var/check_blockage = TRUE)
	. = list()
	for(var/ad in AdjacentTurfs(check_blockage))
		var/turf/T = ad
		if(T.x == src.x || T.y == src.y)
			. += T

/turf/proc/Distance(turf/t)
	if(get_dist(src,t) == 1)
		var/cost = (src.x - t.x) * (src.x - t.x) + (src.y - t.y) * (src.y - t.y)
		cost *= (pathweight+t.pathweight)/2
		return cost
	else
		return get_dist(src,t)

/turf/proc/AdjacentTurfsSpace()
	var/L[] = new()
	for(var/turf/t in oview(src,1))
		if(!t.density)
			if(!LinkBlocked(src, t) && !TurfBlockedNonWindow(t))
				L.Add(t)
	return L

/turf/process()
	STOP_PROCESSING(SSprocessing, src)

/turf/proc/contains_dense_objects()
	if(density)
		return 1
	for(var/atom/A in src)
		if(A.density && !(A.atom_flags & ATOM_FLAG_CHECKS_BORDER))
			return 1
	return 0

//expects an atom containing the reagents used to clean the turf
/turf/proc/clean(atom/source, mob/user)
	if(source.reagents.has_reagent(/singleton/reagent/water, 1) || source.reagents.has_reagent(/singleton/reagent/spacecleaner, 1))
		clean_blood()

		for(var/obj/effect/O in src)
			if(istype(O, /obj/effect/decal/cleanable))
				var/obj/effect/decal/cleanable/cleanable = O
				cleanable.clean_with_basic_cleaner()

			if(istype(O, /obj/effect/overlay))
				var/obj/effect/overlay/OV = O
				if(OV.no_clean)
					continue
				else
					qdel(OV)

			if(istype(O, /obj/effect/rune))
				var/obj/effect/rune/R = O
				// Only show message for visible runes
				if(!R.invisibility)
					to_chat(user, SPAN_WARNING("No matter how well you wash, the bloody symbols remain!"))
	else
		if(!(last_clean && world.time < last_clean + 100))
			to_chat(user, SPAN_WARNING("\The [source] is too dry to wash that."))
			last_clean = world.time
	source.reagents.trans_to_turf(src, 1, 10)	//10 is the multiplier for the reaction effect. probably needed to wet the floor properly.

/turf/proc/update_blood_overlays()
	return

/**
 * Will spawn a roof above the turf if it needs one.
 *
 * @param  flags The flags to assign to the turf which control roof spawning and
 * deletion by this turf. Refer to _defines/turfs.dm for a full list.
 *
 * @return TRUE if a roof has been spawned, FALSE if not.
 */
/turf/proc/spawn_roof(flags = 0)
	var/turf/above = GET_TURF_ABOVE(src)
	if (!above)
		return FALSE

	if ((isopenturf(above) || (flags & ROOF_FORCE_SPAWN)) && get_roof_type() && above)
		above.ChangeTurf(get_roof_type())
		roof_flags |= flags
		return TRUE

	return FALSE

/**
 * Returns the roof type of the current turf
 */
/turf/proc/get_roof_type()
	return roof_type

/**
 * Cleans up the roof above a tile if there is one spawned and the ROOF_CLEANUP
 * flag is present on the source turf.
 */
/turf/proc/cleanup_roof()
	if (!SSmapping.multiz_levels[z][Z_LEVEL_UP])
		return

	if (roof_flags & ROOF_CLEANUP)
		var/turf/above = GET_TURF_ABOVE(src)
		if (!above || isopenturf(above))
			return

		above.ChangeToOpenturf()

/turf/proc/AdjacentTurfsRanged()
	var/static/list/allowed = typecacheof(list(
		/obj/structure/table,
		/obj/structure/closet,
		/obj/structure/target_stake,
		/obj/structure/cable,
		/obj/structure/disposalpipe,
		/obj/structure/machinery,
		/mob
	))

	var/L[] = new()
	for(var/turf/simulated/t in oview(src,1))
		var/add = 1
		if(t.density)
			add = 0
		if(add && LinkBlocked(src,t))
			add = 0
		if(add && TurfBlockedNonWindow(t))
			add = 0
			for(var/obj/O in t)
				if(!O.density)
					add = 1
					break
				if(istype(O, /obj/structure/machinery/door))
					//not sure why this doesn't fire on LinkBlocked()
					add = 0
					break
				if(is_type_in_typecache(O, allowed))
					add = 1
					break
				if(!add)
					break
		if(add)
			L.Add(t)
	return L

/turf/proc/is_wall()
	return FALSE

/turf/proc/is_open()
	return FALSE

/turf/proc/is_floor()
	return FALSE

/turf/proc/is_outside()

	// Can't rain inside or through solid walls.
	if(density)
		return OUTSIDE_NO

	for(var/obj/structure/S in src)
		if(istype(S, /obj/structure/component/tent_canvas))
			return OUTSIDE_NO

	if(last_outside_check != OUTSIDE_UNCERTAIN)
		return last_outside_check

	// What is our local outside value?
	// Some turfs can be roofed irrespective of the turf above them in multiz.
	// I have the feeling this is redundat as a roofed turf below max z will
	// have a floor above it, but ah well.
	. = is_outside
	if(. == OUTSIDE_AREA)
		var/area/A = get_area(src)
		. = A ? A.is_outside : OUTSIDE_NO

	// If we are in a multiz volume and not already inside, we return
	// the outside value of the highest unenclosed turf in the stack.
	if(SSmapping.multiz_levels[z][Z_LEVEL_UP])
		. =  OUTSIDE_YES // assume for the moment we're unroofed until we learn otherwise.
		var/turf/top_of_stack = src
		while(GET_TURF_ABOVE(top_of_stack))
			var/turf/next_turf = GET_TURF_ABOVE(top_of_stack)
			if(!next_turf.is_open())
				return OUTSIDE_NO
			top_of_stack = next_turf
		// If we hit the top of the stack without finding a roof, we ask the upmost turf if we're outside.
		. = top_of_stack.is_outside()
	last_outside_check = . // Cache this for later calls.

/turf/proc/set_outside(var/new_outside, var/skip_weather_update = FALSE)
	if(is_outside == new_outside)
		return FALSE

	is_outside = new_outside
	if(!skip_weather_update)
		update_weather()

	last_outside_check = OUTSIDE_UNCERTAIN
	update_outdoor_atmosphere()

	if(!GET_TURF_BELOW(src))
		return TRUE

	// Invalidate the outside check cache for turfs below us.
	var/turf/checking = src
	while(GET_TURF_BELOW(checking))
		checking = GET_TURF_BELOW(checking)
		if(!isturf(checking))
			break
		checking.last_outside_check = OUTSIDE_UNCERTAIN
		checking.update_outdoor_atmosphere()
		if(!checking.is_open())
			break
	return TRUE

/turf/proc/update_weather(var/obj/abstract/weather_system/new_weather, var/force_update_below = FALSE)
	// Roof and tent changes also reach this path; refresh exposure before updating the zone.
	last_outside_check = OUTSIDE_UNCERTAIN
	update_outdoor_atmosphere()

	if(isnull(new_weather))
		new_weather = SSweather.weather_by_z["[z]"]

	// We have a weather system and we are exposed to it; update our vis contents.
	if(istype(new_weather) && is_outside())
		if(weather != new_weather)
			if(weather)
				remove_vis_contents(weather.get_vis_contents_additions(src))
			weather = new_weather
			add_vis_contents(weather.get_vis_contents_additions(src))
			. = TRUE

	// We are indoors or there is no local weather system, clear our vis contents.
	else if(weather)
		remove_vis_contents(weather.get_vis_contents_additions(src))
		weather = null
		. = TRUE

	// Propagate our weather downwards if we permit it.
	if(force_update_below || (is_open() && .))
		var/turf/below = GET_TURF_BELOW(src)
		if(below)
			below.update_weather(new_weather)

/turf/proc/remove_cleanables(var/force = FALSE)
	for(var/obj/effect/O in src)
		if(istype(O, /obj/effect/decal/cleanable))
			var/obj/effect/decal/cleanable/cleanable = O
			if(force)
				qdel(cleanable)
			else
				cleanable.clean_with_basic_cleaner()
			continue
		if(istype(O,/obj/effect/rune))
			qdel(O)
	clean_blood()

/turf/proc/IgniteTurf(power, fire_color)
	return

/// A snow-covered tile has enough loose material for one berm.
/turf/var/fortification_snow_remaining = 5

/turf/proc/is_fortification_snow()
	return istype(src, /turf/simulated/floor/exoplanet/snow) || istype(src, /turf/simulated/floor/exoplanet/plating/snow) || istype(src, /turf/simulated/floor/snow) || istype(src, /turf/simulated/floor/plating/snow) || istype(src, /turf/unsimulated/floor/xmas)

/turf/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(is_fortification_snow())
		. += "Click with an empty hand to scoop up a pile of snow, or gather it in bulk with a shovel."

/turf/proc/can_gather_snow_by_hand(mob/living/user)
	if(!Adjacent(user) || !user.canmove || user.restrained() || !user.can_use_hands() || !user.can_use_hand() || !user.can_fine_manipulate() || user.get_held_type(/obj/item/grab))
		return FALSE
	var/list/empty_slots = user.get_empty_hand_slots(active_pair_only = TRUE)
	return (user.get_active_held_item_slot() in empty_slots)

/turf/proc/gather_snow_by_hand(mob/living/user)
	if(!can_gather_snow_by_hand(user))
		return FALSE
	if(!is_fortification_snow() || fortification_snow_remaining <= 0)
		balloon_alert(user, "no loose snow left")
		return FALSE
	balloon_alert_to_viewers("scooping snow...")
	if(!do_after(user, 1 SECOND, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || QDELETED(user) || !is_fortification_snow() || !can_gather_snow_by_hand(user))
		return FALSE
	if(fortification_snow_remaining <= 0)
		balloon_alert(user, "no loose snow left")
		return FALSE
	fortification_snow_remaining--
	var/obj/item/stack/snow/pile = new(get_turf(user))
	pile.add_fingerprint(user)
	for(var/obj/item/stack/snow/held_snow in user.get_inactive_held_items())
		if(pile.transfer_to(held_snow))
			return TRUE
	user.put_in_hands(pile)
	return TRUE

/turf/proc/is_fortification_fill()
	if(is_fortification_snow())
		return TRUE
	if(istype(src, /turf/simulated/floor/beach/sand))
		return TRUE
	if(istype(src, /turf/simulated/floor/exoplanet))
		var/turf/simulated/floor/exoplanet/terrain = src
		return terrain.diggable && (istype(src, /turf/simulated/floor/exoplanet/desert) || istype(src, /turf/simulated/floor/exoplanet/grass) || istype(src, /turf/simulated/floor/exoplanet/dirt_konyang))
	return FALSE
