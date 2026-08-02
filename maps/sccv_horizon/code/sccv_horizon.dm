/datum/map/sccv_horizon
	name = "SCCV Horizon"
	full_name = "SCCV Horizon"
	path = "sccv_horizon"

	traits = list(
		//Z1
		list(ZTRAIT_STATION = TRUE, ZTRAIT_UP = TRUE, ZTRAIT_DOWN = FALSE),
		//Z2
		list(ZTRAIT_STATION = TRUE, ZTRAIT_UP = TRUE, ZTRAIT_DOWN = TRUE),
		//Z3
		list(ZTRAIT_STATION = TRUE, ZTRAIT_UP = FALSE, ZTRAIT_DOWN = TRUE),
		//Centcomm
		ZTRAITS_CENTCOM
	)

	lobby_icons = list('icons/misc/titlescreens/sccv_horizon/sccv_horizon.dmi', 'icons/misc/titlescreens/aurora/synthetics.dmi', 'icons/misc/titlescreens/aurora/tajara.dmi', 'icons/misc/titlescreens/aurora/vaurca.dmi')

	lobby_transitions = 10 SECONDS

	admin_levels = list(4)
	contact_levels = list(1, 2, 3)
	always_available_network_levels = list(4)
	player_levels = list(1, 2, 3, 5)
	restricted_levels = list()
	accessible_z_levels = list("1" = 5, "2" = 5, "3" = 5, "5" = 75)
	empty_levels = list(5)
	base_turf_by_z = list(
		"1" = /turf/space,
		"2" = /turf/space,
		"3" = /turf/space,
		"4" = /turf/space,
		"5" = /turf/space,
		"6" = /turf/space
	)

	station_name = "SCCV Horizon"
	station_short = "Horizon"
	dock_name = "SCC Sector Liaison Post"
	dock_short = "Sector Liaison Post"
	boss_name = "Stellar Corporate Conglomerate"
	boss_short = "SCC"
	company_name = "Stellar Corporate Conglomerate"
	company_short = "SCC"
	station_type = "ship"

	command_spawn_enabled = TRUE
	command_spawn_message = "Welcome to the SCCV Horizon!"

	use_overmap = TRUE
	num_exoplanets = 2
	overmap_size = 35
	overmap_event_areas = 34
	planet_size = list(255,255)

	away_site_budget = 2
	away_ship_budget = 2
	away_variance = 1

	station_networks = list(
		NETWORK_COMMAND,
		NETWORK_REACTOR,
		NETWORK_ENGINEERING,
		NETWORK_MEDICAL,
		NETWORK_MINE,
		NETWORK_RESEARCH,
		NETWORK_ROBOTS,
		NETWORK_PRISON,
		NETWORK_SECURITY,
		NETWORK_SERVICE,
		NETWORK_SUPPLY,
		NETWORK_FIRST_DECK,
		NETWORK_SECOND_DECK,
		NETWORK_THIRD_DECK,
		NETWORK_INTREPID,
		NETWORK_NEWS,
		NETWORK_EXPEDITION
	)

	shuttle_docked_message = "Attention all hands: the shift change preparations are over. It will start in approximately %ETA%."
	shuttle_leaving_dock = "Attention all hands: the shift change is underway, concluding in %ETA%."
	shuttle_called_message = "Attention all hands: the shift change has been scheduled. The swap will begin in %ETA%."
	shuttle_recall_message = "Attention all hands: the shift change has been cancelled, return to normal operating conditions."
	bluespace_docked_message = "Attention all hands: Bluespace jump preparation complete. The bluespace drive is now spooling up, secure all stations for departure. Time to jump: approximately %ETA%."
	bluespace_leaving_dock = "Attention all hands: Bluespace jump initiated, exiting bluespace in %ETA%."
	bluespace_called_message = "Attention all hands: Bluespace jump sequence initiated. Transit procedures are now in effect. Jump in %ETA%."
	bluespace_recall_message = "Attention all hands: Bluespace jump sequence aborted, return to normal operating conditions."
	emergency_shuttle_docked_message = "Attention all hands: the emergency evacuation has started. You have approximately %ETA% minutes to board the emergency pods."
	emergency_shuttle_leaving_dock = "Attention all hands: the emergency evacuation has been completed."
	emergency_shuttle_recall_message = "Attention all hands: the emergency evacuation has been canceled."
	emergency_shuttle_called_message = "Attention all hands: an emergency evacuation has been called. It will start in approximately %ETA%."

	meteors_detected_message = "A meteor storm has been detected on collision course with the ship. Estimated three minutes until impact, please activate the shielding fields and seek shelter in the central areas."
	meteor_contact_message = "Contact with meteor wave imminent, all hands brace for impact."
	meteor_end_message = "The ship has cleared the meteor shower, please return to your stations."

	ship_meteor_contact_message = "Debris from a nearby derelict are on collision course with the ship. Prepare for impact."
	ship_detected_end_message = "Ship debris colliding now, all hands brace for impact."
	ship_meteor_end_message = "The last of the ship debris has hit or passed by the ship, it is now safe to commence repairs."

	dust_detected_message = "A belt of space dust is approaching the ship."
	dust_contact_message = "The ship is now passing through a belt of space dust."
	dust_end_message = "The ship has now passed through the belt of space dust."

	radiation_detected_message = "High levels of radiation detected near the ship. Please evacuate into one of the shielded maintenance tunnels."
	radiation_contact_message = "The ship has entered the radiation belt. Please remain in a sheltered area until the ship has passed through it and engineering has given the all-clear."
	radiation_end_message = "The ship has passed the radiation belt. Please await an all-clear from engineering staff before exiting maintenance as there may be residual radiation. Immediately make your way to the medbay if you experience any unusual symptoms. Maintenance will lose all-access again shortly."

	rogue_drone_detected_messages = list("Combat drone swarms from a nearby facility have engaged the ship. If any are sighted in the area, approach with caution.",
													"Malfunctioning combat drones have been detected close to the ship. If any are sighted in the area, approach with caution.")
	rogue_drone_end_message = "The hostile drone swarm has left the ship's proximity."
	rogue_drone_destroyed_message = "Sensors indicate the unidentified drone swarm has left the immediate proximity of the ship."

	overmap_visitable_type = /obj/effect/overmap/visitable/ship/sccv_horizon

	ports_of_call = TRUE

	map_shuttles = list(
		/datum/shuttle/autodock/ferry/lift/scc_ship/morgue,
		/datum/shuttle/autodock/multi/lift/operations,
		/datum/shuttle/autodock/multi/lift/robotics,
		/datum/shuttle/autodock/ferry/escape_pod/pod/escape_pod1,
		/datum/shuttle/autodock/ferry/escape_pod/pod/escape_pod2,
		/datum/shuttle/autodock/ferry/escape_pod/pod/escape_pod3,
		/datum/shuttle/autodock/ferry/escape_pod/pod/escape_pod4,
		/datum/shuttle/autodock/ferry/supply/horizon,
		/datum/shuttle/autodock/ferry/specops/ert_aurora,
		/datum/shuttle/autodock/multi/antag/skipjack_ship,
		/datum/shuttle/autodock/multi/antag/burglar_ship,
		/datum/shuttle/autodock/multi/antag/merc_ship,
		/datum/shuttle/autodock/multi/legion,
		/datum/shuttle/autodock/multi/distress,
		/datum/shuttle/autodock/multi/crescent,
		/datum/shuttle/autodock/overmap/intrepid,
		/datum/shuttle/autodock/overmap/mining,
		/datum/shuttle/autodock/overmap/canary,
		/datum/shuttle/autodock/overmap/quark,
		/datum/shuttle/autodock/ferry/merchant_aurora,
		/datum/shuttle/autodock/ferry/autoreturn/ccia,
		/datum/shuttle/autodock/overmap/orion_express_shuttle,
		/datum/shuttle/autodock/overmap/sfa_shuttle,
		/datum/shuttle/autodock/overmap/ee_shuttle,
		/datum/shuttle/autodock/overmap/fsf_shuttle,
		/datum/shuttle/autodock/overmap/freighter_shuttle,
		/datum/shuttle/autodock/overmap/kataphract_transport,
		/datum/shuttle/autodock/overmap/iac_shuttle
	)

	evac_controller_type = /datum/evacuation_controller/starship

	allowed_spawns = list("Living Quarters Lift", "Cryogenic Storage", "Medbay Recovery Ward")
	spawn_types = list(/datum/spawnpoint/living_quarters_lift, /datum/spawnpoint/cryo, /datum/spawnpoint/medbay_recovery)
	default_spawn = "Living Quarters Lift"

	allow_borgs_to_leave = TRUE

	warehouse_basearea = /area/horizon/operations/warehouse
	warehouse_packagearea = /area/horizon/operations/package_conveyors

	shuttle_manifests = list(
		"SCCV Canary" = list("color" = "blue", "icon" = "binoculars"),
		"SCCV Intrepid" = list("color" = "blue", "icon" = "compass"),
		"SCCV Spark" = list("color" = "brown", "icon" = "gem"),
		"SCCV Quark" = list("color" = "purple", "icon" = "microscope"),
	)
	shuttle_missions = list("Exploration", "Research", "Prospecting", "Salvaging", "Transport", "Combat", "Rescue", "Training", "Humanitarian", "Expedition", "Recreation", "Other")

/singleton/persistent_type/generic/horizon_overmap_position/finalization_hook()
	if(SSatlas.current_map.use_overmap)
		var/obj/effect/overmap/visitable/ship/sccv_horizon/ship = locate(/obj/effect/overmap/visitable/ship/sccv_horizon) in GLOB.map_overmap
		if(ship)
			SSpersistence.genericSave(/singleton/persistent_type/generic/horizon_overmap_position, list("x" = ship.x, "y" = ship.y))

/datum/map/sccv_horizon/post_gamemode_setup()
	// ##### Set persistent Horizon position on the overmap
	var/datum/persistent_generic/horizon_location_generic = SSpersistence.genericLoad(/singleton/persistent_type/generic/horizon_overmap_position, skip_caching = TRUE)
	if(horizon_location_generic)
		var/area/overmap/map = GLOB.map_overmap
		// Set Horizon location
		var/obj/effect/overmap/visitable/ship/sccv_horizon/ship = locate(/obj/effect/overmap/visitable/ship/sccv_horizon) in map
		if(ship)
			ship.x = horizon_location_generic.content["x"]
			ship.y = horizon_location_generic.content["y"]

			// Make safe space for the Horizon
			for(var/obj/effect/overmap/hazard in map)
				if(hazard.x == ship.x && hazard.y == ship.y && istype(hazard, /obj/effect/overmap/event/)) // Ions, dust, carps, meteors, etc.
					qdel(hazard)

			// Move mineral asteroid to a nearby location
			var/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/mining_asteroid = locate(/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid) in map
			if(mining_asteroid)
				for(var/dir in shuffle(GLOB.cardinals))
					var/candidate_x = ship.x
					var/candidate_y = ship.y
					if(dir & NORTH)
						candidate_y += 1
					if(dir & SOUTH)
						candidate_y -= 1
					if(dir & EAST)
						candidate_x += 1
					if(dir & WEST)
						candidate_x -= 1

					if(candidate_x < 0 || candidate_y < 0 || candidate_x > overmap_size || candidate_y > overmap_size)
						continue // Location out of bounds

					for(var/obj/effect/overmap/visitable/sector/exoplanet/exoplanet in map)
						if(exoplanet.x == candidate_x && exoplanet.y == candidate_y)
							continue // Location occupied

					mining_asteroid.x = candidate_x
					mining_asteroid.y = candidate_y
					break

				// Make safe space for the asteroid
				for(var/obj/effect/overmap/hazard in map)
					if(hazard.x == mining_asteroid.x && hazard.y == mining_asteroid.y && istype(hazard, /obj/effect/overmap/event/)) // Ions, dust, carps, meteors, etc.
						qdel(hazard)

	// ##### Send different faxes after slight delay
	var/faxes_send_delay = rand(60 SECONDS , 180 SECONDS)
	addtimer(CALLBACK(SSatlas.current_map, TYPE_PROC_REF(/datum/map/sccv_horizon, send_roundstart_faxes)), faxes_send_delay)

/datum/map/sccv_horizon/proc/send_roundstart_faxes()

	// #### Send welcome fax with overmap information

	var/obj/effect/overmap/visitable/ship/horizon = SSshuttle.ship_by_type(overmap_visitable_type)

	var/welcome_text = "<center><img src = scclogo.png><br />[FONT_LARGE("<b>SCCV Horizon</b> Ultra-Range Sensor Readings:")]<br />"
	welcome_text += "Report generated on [worlddate2text()] at [worldtime2text()]</center><br /><br />"
	welcome_text += "<hr>Current sector:<br /><b>[SSatlas.current_sector.name]</b><br /><br />"

	if (horizon) //If the overmap is disabled, it's possible for there to be no Horizon.
		var/list/space_things = list()
		welcome_text += "Current Coordinates:<br /><b>[horizon.x]:[horizon.y]</b><br /><br />"
		welcome_text += "Available Ports of Call: <b>[english_list(SSatlas.current_sector.ports_of_call, "none")]</b><br />"
		if(SSatlas.current_sector.next_port_visit)
			welcome_text += "Next Port Visit: <b>in [SSatlas.current_sector.next_port_visit] days</b><br />"
		else
			welcome_text += "<b>There is no port visit scheduled.</b><br /><br />"
		welcome_text += "<b>It is advised to inform crew of the available ports of call and the date of the next port visit.</b><br /><br />"
		welcome_text += "Scan results show the following points of interest:<br />"

		for(var/zlevel in GLOB.map_sectors)
			var/obj/effect/overmap/visitable/O = get_map_sector(text2num(zlevel))
			if(O.name == horizon.name)
				continue
			if(istype(O, /obj/effect/overmap/visitable/ship/landable)) //Don't show shuttles
				continue
			if (O.hide_from_reports)
				continue
			space_things |= O

		for(var/obj/effect/overmap/visitable/O in space_things)
			var/location_desc = " at present co-ordinates."
			if(O.loc != horizon.loc)
				var/bearing = round(90 - Atan2(O.x - horizon.x, O.y - horizon.y),5) //fucking triangles how do they work
				if(bearing < 0)
					bearing += 360
				location_desc = ", bearing [bearing]."
			welcome_text += "<li>\A <b>[O.name]</b>[location_desc]</li>"

		welcome_text += "<hr>"

	post_comm_message("SCCV Horizon Sensor Report", welcome_text)
	if(!SSticker?.mode || SSticker.mode.announce_roundstart_sensor_report)
		var/report = "The long-range sensor readings have been printed out at all communication consoles."
		priority_announcement.Announce(message = report)

	// #### Mining yield report for operations

	var/list/name_points_kvps = SSpersistence.historyGetAllRecordsForAllAttributes(/singleton/persistent_type/history/character/mining_points)
	if(name_points_kvps && length(name_points_kvps) > 0)
		var/list/leaderboard_kvps = list()
		for(var/kvp in name_points_kvps) // Get name, validate, add to leaderboard
			var/char_name = SSpersistence.historyGetCharnameByID(kvp["attribute"])
			if(!char_name)
				continue
			var/point_sum = 0
			for(var/datum/persistent_record/r in kvp["records"])
				point_sum += text2num(r.value)
			if(point_sum <= 0)
				continue
			leaderboard_kvps += list(list("score" = point_sum, "name" = char_name, "claims" = length(kvp["records"])))

		if(length(leaderboard_kvps))
			var/report_text = ""
			report_text += "<center><H3>7-day mining yield report</H3>"
			report_text += "<table border=1 cellspacing=0 cellpadding=3 style='border: 1px solid black;'></td><tr>"
			report_text += "<td><img src = scclogo_small.png>"
			report_text += "<td><font size = \"1\">7-day history of worker mining yields.<br />Manifest version: [worlddate2text()] [worldtime2text()]</font>"
			report_text += "</td></tr></table><br />"

			leaderboard_kvps = sortByKeyNumber(leaderboard_kvps, "score")

			report_text += "<font size=\"4\"><b>[leaderboard_kvps[1]["name"]]</b> is leading the 7-day<br />yield report with <b>[leaderboard_kvps[1]["score"]]</b> points.</font><br /><br />"

			report_text += "<table border=1 cellspacing=0 cellpadding=3 style='border: 1px solid black;'>"
			for(var/leaderboard_kvp in leaderboard_kvps)
				report_text += "</td><tr><td><font size=\"4\"><B>[leaderboard_kvp["name"]]</font></B><br />Points: <B>[leaderboard_kvp["score"]]</B><br />Claims: [leaderboard_kvp["claims"]]<br />"
			report_text += "</td></tr></table><br />"

			report_text += "<font size = \"1\"><table border=1 cellspacing=0 cellpadding=3 style='border: 1px solid black;'>"
			report_text += "</td><tr><td>Powered by Orion Express logistics software.<br /><center><I>Faster than light.</I></center><td><img src = orionlogo_small.png>"
			report_text += "</td></tr></table></font>"

			report_text += "<br /><I>This report has been generated based of all mining yield claims in the past 7 days. Points are aggregated, claim count does not reflect on shift or trip count. Point claims are authenticated by identification cards.</I>"
			report_text += "</font><br /><font size = \"1\"></center>"
			report_text += "Generated by OE.SCC.MiningOps 1.7<br />Manifest form version 5.87, Hash:<br />576520646F206C6F7665206F7572207061706572776F726B21</font>"

			for(var/obj/structure/machinery/requests_console/console in GLOB.allConsoles)
				var/area/console_area = get_area(console)
				if(console_area.type in typesof(/area/horizon/command/heads/om, /area/horizon/operations/office, /area/horizon/operations/mining_main/refinery, /area/horizon/command/bridge/controlroom))
					if(console.paperstock <= 0)
						continue
					new /obj/item/paper(get_turf(console), report_text, "7-day mining yield report")
					console.audible_message("<b>The Requests Console</b> beeps, \"Fax received.\"")
					console.paperstock -= 1

/datum/map/sccv_horizon/load_holodeck_programs()
	// loads only if at least two engineers are present
	// so as to not drain power on deadpop
	// also only loads if no program is loaded already
	var/list/roles = number_active_with_role()
	if(roles && roles["Ship Engineer"] && roles["Ship Engineer"] >= 2)
		for(var/obj/structure/machinery/computer/holodeck_control/holo in GLOB.holodeck_controls)
			if(!holo.active)
				holo.load_random_program()

/obj/effect/map_effect/marker/mapmanip/submap/extract/sccv_horizon/ops_warehouse_small_storage
	name = "Ops Warehouse, Small Storage"

/obj/effect/map_effect/marker/mapmanip/submap/insert/sccv_horizon/ops_warehouse_small_storage
	name = "Ops Warehouse, Small Storage"
