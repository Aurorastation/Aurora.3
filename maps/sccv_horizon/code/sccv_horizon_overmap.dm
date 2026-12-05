
//
// ------------------------------------------- horizon
//

/obj/effect/overmap/visitable/ship/sccv_horizon
	class = "SCCV"
	designation = "Horizon"
	desc = "A line without compare, the Venator-series consists of one vessel so far: the SCCV Horizon, the lead ship of its class. Designed to be an entirely self-sufficient general-purpose surveying ship and to carry multiple replacement crews simultaneously, the Venator is equipped with both a bluespace and a warp drive and two different engines. Defying typical cruiser dimensions, the Venator is home to a sizable residential deck below the operations deck of the ship, where the crew is housed. It also features weapon hardpoints in its prominent wing nacelles. This one's transponder identifies it, obviously, as the SCCV Horizon."
	icon_state = "venator"
	moving_state = "venator_moving"
	pilot_class = PILOTING_CLASS_MAX
	colors = list("#cfd4ff", "#78adf8")
	fore_dir = SOUTH
	vessel_mass = 70000
	burn_delay = 2 SECONDS
	base = TRUE
	var/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/tethered_asteroid
	var/datum/beam/asteroid_beam

	scanimage = "horizon.png"
	designer = "Stellar Corporate Conglomerate, Vickers Shipwright Dock - Valkyrie"
	volume = "97 meters length, 161 meters beam/width, 48 meters vertical height"
	drive = "First-Gen Warp Capable, Hybrid Phoron Bluespace Drive"
	propulsion = "Superheated Composite Gas Thrust"
	weapons = "Two extruding naval ballistic weapon mounts, unidentifiable spinal artillery mount"
	sizeclass = "Venator Class Cruiser"
	shiptype = "Prototype exploration and survey vessel"

	initial_restricted_waypoints = list(
		"Spark" = list("nav_hangar_mining"), 	//can't have random shuttles popping inside the ship
		"Intrepid" = list("nav_hangar_intrepid"),
		"Canary" = list("nav_hangar_canary"),
		"Quark" = list("nav_hangar_quark"),
	)

	initial_generic_waypoints = list(
		"nav_horizon_hangar_1",
		"nav_horizon_hangar_2",
		NAV_HORIZON_DOCK_ALL,
		NAV_HORIZON_EXTERIOR_ALL_DECKS,
	)

	tracked_dock_tags = list(
		"nav_hangar_mining",
		"nav_hangar_intrepid",
		"nav_hangar_canary",
		"nav_hangar_quark",
		"nav_cargo_shuttle_dock",
		"nav_horizon_hangar_1",
		"nav_burglar_hangar",
		"nav_horizon_hangar_2",
		"nav_distress_blue",
		"nav_merchant_dock",
		"nav_ccia_dock",
		NAV_HORIZON_DOCK_ALL,
	)

/obj/effect/overmap/visitable/ship/sccv_horizon/get_skybox_representation()
	var/image/skybox_image = image('icons/skybox/subcapital_ships.dmi', "horizon")
	skybox_image.pixel_x = rand(0,64)
	skybox_image.pixel_y = rand(128,256)
	return skybox_image

/obj/effect/overmap/visitable/ship/sccv_horizon/proc/connect_asteroid_tether(obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/connected_asteroid, obj/structure/machinery/asteroid_tether_beacon/beacon)
	if(!connected_asteroid)
		return FALSE

	if(tethered_asteroid)
		return FALSE

	if(!beacon)
		beacon = connected_asteroid.tether_beacon
	return connected_asteroid.connect_tether(src, beacon)

/obj/effect/overmap/visitable/ship/sccv_horizon/proc/announce_asteroid_tether_loss(obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/asteroid, reason)
	GLOB.global_announcer.autosay("Gravitational tether to [asteroid.name] disengaged: [reason]. Last asteroid overmap position: ([asteroid.x], [asteroid.y]).", "Gravitational Tether Oversight", "Operations")

/obj/effect/overmap/visitable/ship/sccv_horizon/proc/disconnect_asteroid_tether()
	if(!tethered_asteroid)
		return FALSE

	return tethered_asteroid.disconnect_tether()

/obj/effect/overmap/visitable/ship/sccv_horizon/Destroy()
	if(tethered_asteroid)
		tethered_asteroid.disconnect_tether("Horizon no longer available")

	. = ..()

//
// ------------------------------------------- intrepid
//

/obj/effect/overmap/visitable/ship/landable/intrepid
	name = "Intrepid"
	class = "SCCV"
	designation = "Intrepid"
	desc = "A standard-sized exploration shuttle manufactured by Hephaestus, the Pathfinder-class is commonly used by the corporations of the SCC. Featuring well-rounded facilities and equipment, the Pathfinder is excellent, albeit pricey, platform. This one's transponder identifies it as the SCCV Intrepid."
	shuttle = "Intrepid"
	icon_state = "intrepid"
	moving_state = "intrepid_moving"
	colors = list("#cfd4ff", "#78adf8")
	max_speed = 1/(2 SECONDS)
	burn_delay = 1 SECONDS
	vessel_mass = 5000
	fore_dir = SOUTH
	vessel_size = SHIP_SIZE_SMALL
	scanimage = "intrepid.png"
	designer = "Hephaestus Industries"
	volume = "26 meters length, 15 meters beam/width, 6 meters vertical height"
	sizeclass = "Pathfinder Exploration Shuttle"
	shiptype = "Field expeditions and private research uses"

/obj/effect/overmap/visitable/ship/landable/intrepid/get_skybox_representation()
	var/image/skybox_image = image('icons/skybox/subcapital_ships.dmi', "intrepid")
	skybox_image.pixel_x = rand(0,64)
	skybox_image.pixel_y = rand(128,256)
	return skybox_image

/obj/structure/machinery/computer/shuttle_control/explore/terminal/intrepid
	name = "\improper Intrepid control console"
	shuttle_tag = "Intrepid"
	req_access = list(/datum/access/horizon/intrepid::id)
	icon_state = "computer"
	icon_screen = "helm"
	icon_keyboard = null
	circuit = null

//
// ------------------------------------------- spark
//

/obj/effect/overmap/visitable/ship/landable/mining_shuttle
	name = "Spark"
	class = "SCCV"
	designation = "Spark"
	desc = "A common, modestly-sized short-range shuttle manufactured by Hephaestus. Most frequently used as a mining platform, the Pickaxe-class is entirely reliant on a reasonably-sized mothership for anything but short-term functionality. This one's transponder identifies it as belonging to the Stellar Corporate Conglomerate."
	shuttle = "Spark"
	icon_state = "spark"
	moving_state = "spark_moving"
	colors = list("#cfd4ff", "#78adf8")
	scanimage = "spark.png"
	designer = "Hephaestus Industries"
	volume = "11 meters length, 9 meters beam/width, 4 meters vertical height"
	sizeclass = "Pickaxe-Class Mining Shuttle"
	shiptype = "Field survey and specialized prospecting"
	max_speed = 1/(3 SECONDS)
	burn_delay = 2 SECONDS
	vessel_mass = 3000 //very inefficient pod
	fore_dir = SOUTH
	vessel_size = SHIP_SIZE_TINY

/obj/effect/overmap/visitable/ship/landable/mining_shuttle/get_skybox_representation()
	var/image/skybox_image = image('icons/skybox/subcapital_ships.dmi', "spark")
	skybox_image.pixel_x = rand(0,64)
	skybox_image.pixel_y = rand(128,256)
	return skybox_image

/obj/structure/machinery/computer/shuttle_control/explore/mining_shuttle
	name = "\improper Spark control console"
	shuttle_tag = "Spark"
	req_access = list(/datum/access/horizon/mining::id)
	density = 0
	icon = 'icons/obj/cockpit_console.dmi'
	icon_state = "right"
	icon_screen = "blue"
	icon_keyboard = null
	circuit = null

//
// ------------------------------------------- canary
//

/obj/effect/overmap/visitable/ship/landable/canary
	name = "Canary"
	class = "SCCV"
	designation = "Canary"
	desc = "A high-speed scouting craft akin to a less-maneuverable aerospace fighter. The Jester-type was originally an interceptor platform produced to populate the hangars of corporate defense vessels. While outdated, the solid design has found much appeal in long-term voyages due to minimal maintenance and compact size. This one has obvious thruster upgrades from similar obsolete counterparts."
	shuttle = "Canary"
	icon_state = "canary"
	moving_state = "canary_moving"
	colors = list("#cfd4ff", "#78adf8")
	scanimage = "canary.png"
	designer = "Hephaestus Industries, NanoTrasen"
	volume = "14 meters length, 7 meters beam/width, 5 meters vertical height"
	weapons = "Extruding fore-mounted low-caliber ballistic rotary armament"
	sizeclass = "Jester-type Scout Skiff"
	shiptype = "Exploratory survey and scouting, high-speed target interception"
	max_speed = 2/(1 SECONDS)
	burn_delay = 1 SECONDS
	vessel_mass = 2500
	fore_dir = SOUTH
	vessel_size = SHIP_SIZE_TINY

/obj/effect/overmap/visitable/ship/landable/canary/get_skybox_representation()
	var/image/skybox_image = image('icons/skybox/subcapital_ships.dmi', "canary")
	skybox_image.pixel_x = rand(0,64)
	skybox_image.pixel_y = rand(128,256)
	return skybox_image

/obj/structure/machinery/computer/shuttle_control/explore/canary
	name = "\improper Canary control console"
	shuttle_tag = "Canary"
	req_access = list(/datum/access/horizon/intrepid::id)
	density = 0
	icon = 'icons/obj/cockpit_console.dmi'
	icon_state = "right"
	icon_screen = "blue"
	icon_keyboard = null
	circuit = null

/obj/structure/machinery/computer/shuttle_control/explore/canary/left
	name = "\improper Canary control console"
	shuttle_tag = "Canary"
	req_access = list(/datum/access/horizon/intrepid::id)
	density = 0
	icon = 'icons/obj/cockpit_console.dmi'
	icon_state = "left"
	icon_screen = "blue_left"
	icon_keyboard = null
	circuit = null

//
// ------------------------------------------- quark
//

/obj/effect/overmap/visitable/ship/landable/quark
	name = "Quark"
	class = "SCCV"
	designation = "Quark"
	desc = "\
		A small-sized exploration shuttle manufactured by Hephaestus, the Celeste-class is commonly used by the corporations of the SCC. \
		Designed for short-term expeditions, it is entirely reliant on a bigger ship for supply and support. \
		This one's transponder identifies it as the SCCV Quark. \
	"
	shuttle = "Quark"
	icon_state = "pod" // <-------------- temporary, hopefully someone sprites it some day
	moving_state = "pod_moving"
	colors = list("#cfd4ff", "#78adf8")
	// scanimage = "quark.png" // <-------------- hopefully someone sprites it some day
	designer = "Hephaestus Industries"
	volume = "15 meters length, 9 meters beam/width, 6 meters vertical height"
	sizeclass = "Celeste-type Exploration Shuttlecraft"
	shiptype = "Exploratory survey and scouting"
	max_speed = 1/(3 SECONDS)
	burn_delay = 2 SECONDS
	vessel_mass = 3000
	fore_dir = SOUTH
	vessel_size = SHIP_SIZE_TINY

// /obj/effect/overmap/visitable/ship/landable/quark/get_skybox_representation()
// 	var/image/skybox_image = image('icons/skybox/subcapital_ships.dmi', "quark")
// 	skybox_image.pixel_x = rand(0,64)
// 	skybox_image.pixel_y = rand(128,256) // <---------- hopefully someone sprites it some day
// 	return skybox_image

/obj/structure/machinery/computer/shuttle_control/explore/terminal/quark
	name = "\improper Quark control console"
	shuttle_tag = "Quark"
	req_access = list(/datum/access/horizon/xenoarch::id, /datum/access/horizon/research::id)
