/turf/simulated/floor/asphalt
	name = "asphalt"
	desc = "Once-hot asphalt."
	icon = 'icons/turf/flooring/urban_turfs.dmi'
	icon_state = "asphalt0"
	initial_flooring = /singleton/flooring/urban/asphalt

/turf/simulated/floor/asphalt/Initialize(mapload)
	. = ..()
	icon_state = "asphalt[rand(0,3)]"

// ---------- Sidewalk start

/turf/simulated/floor/sidewalk
	name = "weathered tiling"
	desc = "Great for speeding on."
	icon = 'icons/turf/flooring/urban_turfs.dmi'
	icon_state = "colorable-sidewalk"
	color = "#7f7574"
	layer = TURF_LAYER
	initial_flooring = /singleton/flooring/urban/sidewalk

/turf/simulated/floor/sidewalk/Initialize(mapload, floortype)
	// Remember the icon_state this type was defined with, as installing the flooring can reset it.
	var/defined_icon_state = icon_state
	. = ..()
	icon_state = defined_icon_state

/// Sidewalk tints come from the turf definition, so keep them instead of the flooring's default color.
/turf/simulated/floor/sidewalk/get_flooring_color()
	if(!isnull(floor_paint_color))
		return floor_paint_color
	return initial(color)

/turf/simulated/floor/sidewalk/detail
	icon_state = "preview-colorable-sidewalk-detail"
	var/detail_color = COLOR_ASTEROID_ROCK

/turf/simulated/floor/sidewalk/detail/Initialize()
	. = ..()
	icon_state = "colorable-sidewalk"

/turf/simulated/floor/sidewalk/detail/update_icon(update_neighbors)
	. = ..()
	// update_icon() clears overlays, so the detail has to be re-applied afterwards.
	var/image/detail = new(icon, "colorable-sidewalk-detail-center")
	detail.appearance_flags |= RESET_COLOR
	detail.color = detail_color
	AddOverlays(detail.appearance)

/turf/simulated/floor/sidewalk/paved
	name = "paved tiles"
	icon_state = "colorable-brick-paver"
	initial_flooring = /singleton/flooring/urban/sidewalk/paved

/turf/simulated/floor/sidewalk/flat
	name = "flat paved tiles"
	icon_state = "flat"
	initial_flooring = /singleton/flooring/urban/sidewalk/flat

/turf/simulated/floor/sidewalk/flat/Initialize(mapload)
	. = ..()
	icon_state = "flat[rand(1,3)]"

/turf/simulated/floor/sidewalk/blocks
	name = "blocked sidewalk tiles"
	icon_state = "blocks"
	initial_flooring = /singleton/flooring/urban/sidewalk/blocks

/turf/simulated/floor/sidewalk/blocks/Initialize(mapload)
	. = ..()
	icon_state = "blocks[rand(1,3)]"

/turf/simulated/floor/sidewalk/dark
	icon_state = "sidewalk_alt"

/turf/simulated/floor/sidewalk/dark/detail
	icon_state = "sidewalk_alt_detail"

/turf/simulated/floor/sidewalk/dark/grid
	icon_state = "sidewalk_alt_grid"

// Concrete gray

/turf/simulated/floor/sidewalk/concrete
	color = "#908f89"

/turf/simulated/floor/sidewalk/paved/concrete
	color = "#908f89"

/turf/simulated/floor/sidewalk/flat/concrete
	color = "#908f89"

/turf/simulated/floor/sidewalk/detail/concrete
	color = "#908f89"
	detail_color = "#696863"

// Concrete dark gray

/turf/simulated/floor/sidewalk/concrete/dark
	color = "#76756f"

/turf/simulated/floor/sidewalk/detail/concrete/dark
	color = "#76756f"

/turf/simulated/floor/sidewalk/paved/concrete/dark
	color = "#76756f"

/turf/simulated/floor/sidewalk/flat/concrete/dark
	color = "#76756f"

// ---------- Sidewalk end

/turf/simulated/floor/foundation
	name = "foundation"
	desc = "The unclean but highly compacted solid foundation for a building or structure."
	icon = 'icons/turf/flooring/urban_turfs.dmi'
	icon_state = "rust"

/turf/simulated/floor/foundation/Initialize(mapload)
	. = ..()
	icon_state = "rust[rand(1,12)]"

/turf/simulated/floor/roofing_tiles
	name = "roofing tiles"
	desc = "You're on top of the world!"
	icon = 'icons/turf/flooring/urban_turfs.dmi'
	icon_state = "rooftop"

/turf/simulated/floor/roofing_tiles/Initialize(mapload)
	. = ..()
	icon_state = "rooftop[rand(1,3)]"

/obj/structure/ledge
	name = "tall ledge"
	desc = "A tall ledge that seems difficult to surpass. You'd need some effort to get over this!"
	icon = 'icons/turf/flooring/ledges.dmi'
	icon_state = "half-height"
	layer = 2
	anchored = TRUE
	density = FALSE
	climbable = TRUE

/obj/structure/ledge/corner
	icon_state = "half-corner"

/obj/structure/ledge/quarter
	name = "short ledge"
	desc = "A short ledge that an adult-sized Human wouldn't have much trouble traversing. At best, an oversized step."
	icon_state = "quarter-height"

/obj/structure/ledge/quarter/above_decals
	layer = ABOVE_TILE_LAYER // Forgive me.

/obj/structure/ledge/quarter/corner
	icon_state = "quarter-corner"

/obj/structure/ledge/quarter/corner/above_decals
	layer = ABOVE_TILE_LAYER // Forgive me.

/obj/structure/ledge/roof
	name = "roof ledge"
	desc = "A basic roofing ledge to mark the edge of a rooftop. Don't trip!"
	icon_state = "roof_ledge"
	layer = ABOVE_HUMAN_LAYER

/obj/structure/ledge/roof/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(mover?.movement_type & PHASING)
		return TRUE
	if(istype(mover,/obj/projectile))
		return TRUE
	if(!istype(mover) || mover.pass_flags & PASSRAILING)
		return TRUE
	if(mover.throwing)
		return TRUE
	if(get_dir(loc, target) == dir)
		return !density
	return TRUE

/obj/structure/ledge/roof/CheckExit(var/atom/movable/O, var/turf/target)
	if(istype(O) && CanPass(O, target))
		return TRUE
	if(get_dir(O.loc, target) == dir)
		if(!density)
			return TRUE
		return FALSE
	return TRUE

/obj/structure/ledge/roof/corner
	icon_state = "roof_ledge_corner"

/turf/simulated/floor/concrete // The more conk they crete the more brutalismer it is
	name = "concrete"
	icon = 'icons/turf/flooring/concrete.dmi'
	icon_state = "concrete0"
	initial_flooring = /singleton/flooring/concrete

/turf/simulated/floor/concrete/square
	icon_state = "concrete3"
	tile_outline = "tiled"
	tile_decal_state = "tiled_light"
	tile_outline_alpha = 125
	broken_overlay = "tiled"
	burned_overlay = "tiled"
	initial_flooring = /singleton/flooring/concrete/square

// Assunzione variants.

/turf/simulated/floor/asphalt/assunzione
	name = "asphalt"
	desc = "Once-hot asphalt."
	icon = 'icons/turf/flooring/urban_turfs_assun.dmi'
	icon_state = "asphalt0"

/turf/simulated/floor/sidewalk/assunzione
	name = "weathered tiling"
	desc = "Great for speeding on."
	icon = 'icons/turf/flooring/urban_turfs_assun.dmi'
	icon_state = "sidewalk-tile"
	initial_flooring = /singleton/flooring/urban/sidewalk/assunzione

/turf/simulated/floor/sidewalk/assunzione/detail
	icon_state = "sidewalk-tile-detail"

/turf/simulated/floor/sidewalk/assunzione/paved
	name = "paved tiles"
	icon_state = "brick-paver"
	initial_flooring = /singleton/flooring/urban/sidewalk/assunzione/paved

/turf/simulated/floor/sidewalk/assunzione/flat
	name = "flat paved tiles"
	icon_state = "flat"
	initial_flooring = /singleton/flooring/urban/sidewalk/assunzione/flat

/turf/simulated/floor/sidewalk/assunzione/flat/Initialize(mapload)
	. = ..()
	icon_state = "flat[rand(1,3)]"

/turf/simulated/floor/sidewalk/assunzione/blocks
	name = "blocked sidewalk tiles"
	icon_state = "blocks"
	initial_flooring = /singleton/flooring/urban/sidewalk/assunzione/blocks

/turf/simulated/floor/sidewalk/assunzione/blocks/Initialize(mapload)
	. = ..()
	icon_state = "blocks[rand(1,3)]"

/turf/simulated/floor/roofing_tiles/assunzione
	name = "roofing tiles"
	desc = "You're on top of the world!"
	icon = 'icons/turf/flooring/urban_turfs_assun.dmi'
	icon_state = "rooftop"

/turf/simulated/floor/roofing_tiles/assunzione/Initialize(mapload)
	. = ..()
	icon_state = "rooftop[rand(1,3)]"
