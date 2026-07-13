/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid
	name = "mineral asteroid"
	desc = "A large, resource rich asteroid."
	massvolume = "~0.02"
	surfacegravity = "0.04~"
	surface_color = COLOR_GRAY
	scanimage = "asteroid.png"
	possible_themes = list(/datum/exoplanet_theme/barren/asteroid)
	rock_colors = list(COLOR_ASTEROID_ROCK)
	planetary_area = /area/exoplanet/barren/asteroid
	ruin_planet_type = PLANET_ASTEROID
	ruin_allowed_tags = RUIN_AIRLESS|RUIN_LOWPOP|RUIN_MINING|RUIN_SCIENCE|RUIN_HOSTILE|RUIN_WRECK|RUIN_NATURAL

	place_near_main = list(1, 1)

	unit_test_groups = list(2)

	soil_data = list("Rich aluminium oxide layer", "Rich iron oxide layer", "Rich silver dust layer", "Rich gold dust layer", "Low density silicon dioxide layer", "Large rock particle layer")

	var/obj/effect/overmap/visitable/ship/tethered_to

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/update_icon()
	icon_state = "asteroid[rand(1,3)]"

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/generate_planet_image()
	skybox_image = image('icons/skybox/skybox_rock_128.dmi', "bigrock")
	skybox_image.color = pick(rock_colors)
	skybox_image.pixel_x = rand(0,64)
	skybox_image.pixel_y = rand(128,256)
	skybox_image.appearance_flags = DEFAULT_APPEARANCE_FLAGS | RESET_COLOR
	skybox_image.blend_mode = BLEND_OVERLAY

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/generate_atmosphere()
	atmosphere = null

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/connect_tether(obj/effect/overmap/visitable/ship/sccv_horizon/horizon)
	if(!horizon)
		return FALSE

	if(tethered_to)
		return FALSE

	if(horizon.tethered_asteroid)
		return FALSE

	if((get_dist(src, horizon) > 1))
		return FALSE

	tethered_to = horizon
	horizon.tethered_asteroid = src

	RegisterSignal(horizon,	COMSIG_MOVABLE_MOVED, PROC_REF(on_horizon_moved))
	horizon.asteroid_beam = horizon.Beam(src, "explore_beam", 'icons/effects/beam.dmi', -1, 2)

	return TRUE

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/on_horizon_moved(obj/effect/overmap/visitable/ship/sccv_horizon/source,	atom/old_location)
	SIGNAL_HANDLER

	if(source != tethered_to)
		return

	if(!old_location)
		return

	// var/movement_direction = get_dir(old_location, source.loc)
	var/movement_direction = get_dir(src, old_location)

	if(!movement_direction)
		return

	step(src, movement_direction)

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/disconnect_tether()
	var/obj/effect/overmap/visitable/ship/sccv_horizon/horizon = tethered_to

	if(!horizon)
		return FALSE

	horizon.asteroid_beam.End()
	horizon.asteroid_beam = null
	UnregisterSignal(horizon, COMSIG_MOVABLE_MOVED)

	if(horizon.tethered_asteroid == src)
		horizon.tethered_asteroid = null

	tethered_to = null

	return TRUE

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/Destroy()
	disconnect_tether()
	. = ..()

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/romanovich
	name = "romanovich cloud asteroid"
	desc = "A phoron rich asteroid."
	possible_themes = list(/datum/exoplanet_theme/barren/asteroid/phoron)

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/ice
	name = "ice asteroid"
	desc = "A large, mineral-rich asteroid covered in frozen water deposits."
	surface_color = COLOR_BLUE_GRAY
	scanimage = "asteroid.png"
	possible_themes = list(/datum/exoplanet_theme/barren/asteroid/ice)
	has_icy_weather = TRUE
	rock_colors = list(COLOR_ASH)
	planetary_area = /area/exoplanet/barren/asteroid
	ruin_planet_type = PLANET_ASTEROID
	ruin_allowed_tags = RUIN_AIRLESS|RUIN_LOWPOP|RUIN_MINING|RUIN_SCIENCE|RUIN_HOSTILE|RUIN_WRECK|RUIN_NATURAL
