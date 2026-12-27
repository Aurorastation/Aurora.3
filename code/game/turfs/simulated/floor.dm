/turf/simulated/floor
	name = "plating"
	desc = "The naked hull."
	icon = 'icons/turf/flooring/plating.dmi'
	icon_state = "plating"
	is_outside = OUTSIDE_AREA
	plane = FLOOR_PLANE
	layer = LOW_FLOOR_LAYER
	underfloor_accessibility = UNDERFLOOR_INTERACTABLE

	explosion_resistance = 1

	// Damage to flooring.
	var/broken
	var/burnt
	var/broken_overlay
	var/burned_overlay
	/// Whether the installed flooring has a surface rust overlay.
	var/floor_rusted = FALSE
	/// Rust coverage on the installed flooring, from 1 (light) to 3 (heavy).
	var/floor_rust_severity = 3
	/// Optional single-mask override for mapped rust effects.
	var/floor_rust_pattern
	/// Optional rust overlay tint. Defaults to the rust material color.
	var/floor_rust_color

	// Flooring data.
	var/flooring_override
	var/initial_flooring
	var/singleton/flooring/flooring
	/// Open turf that was covered by the installed flooring, or null if it was built on plating.
	var/turf/flooring_open_base
	var/mineral = MATERIAL_STEEL
	/// Player-applied tint on the installed flooring.
	var/floor_paint_color

	thermal_conductivity = 0.040
	heat_capacity = 10000
	var/lava = 0

	/// Used for simple turf icon smoothing, which just adds edges to the turf if it's adjacent to a different type turf.
	/// See `update_icon()` for the use case.
	// ideally this shouldn't be true by default, not all turfs have edges
	var/has_edge_icon = TRUE

/turf/simulated/floor/examine_descriptor(mob/user)
	return "floor"

/turf/simulated/floor/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(flooring)
		var/list/can_remove_with = list()
		if(flooring.flags & TURF_REMOVE_CROWBAR)
			can_remove_with += "crowbars"
		if(flooring.flags & TURF_IS_FRAGILE)
			can_remove_with += SPAN_WARNING("crowbars")
		if(flooring.flags & TURF_REMOVE_SCREWDRIVER)
			can_remove_with += "screwdrivers"
		if(flooring.flags & TURF_REMOVE_SHOVEL)
			can_remove_with += "shovels"
		if(flooring.flags & TURF_REMOVE_WRENCH)
			can_remove_with += "wrenches"
		if(flooring.flags & TURF_REMOVE_WELDER)
			can_remove_with += "welding tools"

		if(!length(can_remove_with))
			can_remove_with = "nothing!"

		. += SPAN_NOTICE("\The [src] can be removed with: [english_list(can_remove_with)].")

/turf/simulated/floor/is_plating()
	return !flooring

/turf/simulated/floor/Initialize(mapload, var/floortype)
	. = ..()

	if(!floortype && initial_flooring)
		floortype = initial_flooring
	if(floortype)
		set_flooring(GET_SINGLETON(floortype), mapload)

	var/area/area = loc
	if(area.generate_dirt > 0)
		var/dirt_to_spawn = round(area.generate_dirt / 100)
		if(prob(area.generate_dirt % 100))
			dirt_to_spawn++
		while(dirt_to_spawn > 0)
			new /obj/effect/decal/cleanable/dirt(src)
			dirt_to_spawn--
	else if(area.persistent_dirt_chance > 0 && is_station_level(z) && !density && !is_open())
		if(!(locate(/obj/structure/grille) in src) && !(locate(/obj/structure/window/full) in src) && !(locate(/obj/structure/window_frame) in src))
			if(prob(area.persistent_dirt_chance))
				dirt = clamp(area.persistent_dirt_level + rand(-4, 4), 51, 100)
				update_dirt()

/turf/simulated/floor/proc/set_flooring(singleton/flooring/newflooring, mapload)
	if (!mapload)
		make_plating(defer_icon_update = 1)
	change_flooring(newflooring)
	if(!mapload || newflooring?.starts_rusted)
		floor_rusted = newflooring?.starts_rusted || FALSE
	if (mapload)
		queue_icon_update()
	else
		SSicon_update.add_to_queue(src, TRUE)
	levelupdate()

/// Apply flooring effects when building, stripping, or copying a floor.
/turf/simulated/floor/proc/change_flooring(singleton/flooring/newflooring)
	if(flooring == newflooring)
		return
	flooring?.on_remove(src)
	flooring = newflooring
	flooring?.on_install(src)

//This proc will set floor_type to null and the update_icon() proc will then change the icon_state of the turf
//This proc auto corrects the grass tiles' siding.
/turf/simulated/floor/proc/make_plating(var/place_product, var/defer_icon_update)

	ClearOverlays()

	if(islist(decals))
		decals.Cut()
		decals = null

	name = base_name
	desc = base_desc
	icon = base_icon
	icon_state = base_icon_state
	color = base_color

	if(flooring)
		if(place_product)
			flooring.drop_build_stack(src)
		change_flooring(null)
	flooring_open_base = null

	broken = null
	burnt = null
	floor_rusted = FALSE
	floor_rust_severity = initial(floor_rust_severity)
	floor_rust_pattern = initial(floor_rust_pattern)
	floor_rust_color = initial(floor_rust_color)
	flooring_override = null
	floor_paint_color = null
	levelupdate()

	// Set light to zero, so glowing turfs cease to glow if turned into plating.
	set_light(0)
	// Check if this still needs to have starlight - if it does, it'll be given back its starlight.
	update_starlight()

	if(!defer_icon_update)
		update_icon(1)

/turf/simulated/floor/levelupdate()
	..()
	if(flooring)
		layer = flooring.floor_layer
	else
		layer = LOW_FLOOR_LAYER

/turf/simulated/floor/get_cover_underfloor_accessibility()
	var/cover_accessibility = ..()
	if(!isnull(cover_accessibility))
		return cover_accessibility
	if(flooring && !isnull(flooring.underfloor_accessibility_override))
		return flooring.underfloor_accessibility_override

/turf/simulated/floor/is_floor()
	return TRUE

/turf/simulated/floor/get_baseturf_underlay(area/floor_area = loc)
	if(!GET_TURF_BELOW(src))
		var/mutable_appearance/backdrop = flooring?.get_transparency_backdrop(src, floor_area)
		if(backdrop)
			return backdrop
	return ..()

/turf/simulated/floor/on_change_area(area/old_area, area/new_area)
	..()
	if(istransparentturf(src) && !GET_TURF_BELOW(src))
		underlays -= get_baseturf_underlay(old_area)
		underlays |= get_baseturf_underlay(new_area)

/turf/simulated/floor/reset_color()
	if(flooring)
		color = get_flooring_color()
	else
		..()

/turf/simulated/floor/proc/get_flooring_color()
	if(!isnull(floor_paint_color))
		return floor_paint_color
	return flooring.get_default_color()

/turf/simulated/floor/shuttle_ceiling
	name = "hull plating"
	icon = 'icons/turf/flooring/tiles.dmi'
	icon_state = "reinforced_light"

/turf/simulated/IgniteTurf(power, fire_color)
	if(turf_fire)
		turf_fire.AddPower(power)
		return
	new /obj/turf_fire(src, power, fire_color)
