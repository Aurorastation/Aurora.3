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

	place_near_main = 1

	unit_test_groups = list(2)

	soil_data = list("Rich aluminium oxide layer", "Rich iron oxide layer", "Rich silver dust layer", "Rich gold dust layer", "Low density silicon dioxide layer", "Large rock particle layer")

	tractorable = TRUE

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/move_to_starting_location()
	if(place_near_main == 1 && place_near_ship(SSshuttle.ship_by_type(SSatlas.current_map.overmap_visitable_type)))
		return
	return ..()

/// Used both at initial placement and after the Horizon returns to its saved position.
/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/place_near_ship(obj/effect/overmap/visitable/ship/ship)
	var/turf/unsimulated/map/origin = ship?.loc
	if(!istype(origin))
		return FALSE

	var/turf/destination = origin.find_asteroid_spawn()
	if(!destination)
		return FALSE

	start_x = destination.x
	start_y = destination.y
	return forceMove(destination)

/// Prefer a cardinal neighbor, then diagonals, then the next ring if the ship is surrounded.
/turf/unsimulated/map/proc/find_asteroid_spawn()
	var/list/candidates = shuffle(CardinalTurfs(FALSE)) | spiral_range_turfs(2, src, orange = TRUE)
	for(var/turf/unsimulated/map/candidate in candidates)
		if(candidate.density || (locate(/obj/effect/overmap/visitable) in candidate))
			continue
		return candidate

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
