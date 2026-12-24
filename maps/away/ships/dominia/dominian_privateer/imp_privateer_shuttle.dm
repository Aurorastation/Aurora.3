/obj/effect/overmap/visitable/ship/landable/hephsec_shuttle
	name = "Imperial Privateer Shuttle"
	class = "ISV"
	designation = "Fury"
	desc = "A short-range transport shuttle designed by Hephaestus, often seen in the hands of interstellar law enforcement.."
	shuttle = "Imperial Privateer Shuttle"
	icon_state = "shuttle"
	moving_state = "shuttle_moving"
	colors = list( "#8B4000")
	max_speed = 1/(3 SECONDS)
	burn_delay = 2 SECONDS
	vessel_mass = 3000 //very inefficient pod
	fore_dir = NORTH
	vessel_size = SHIP_SIZE_TINY

/obj/structure/machinery/computer/shuttle_control/explore/imp_privateer_shuttle
	name = "shuttle control console"
	shuttle_tag = "Imperial Privateer Shuttle"

/datum/shuttle/autodock/overmap/imp_privateer_shuttle
	name = "Imperial Privateer Shuttle"
	move_time = 20
	shuttle_area = list(/area/shuttle/imp_privateer)
	current_location = "imp_privateer_shuttle"
	landmark_transition = "imp_privateer_shuttle_transit"
	dock_target = "airlock_imp_privateer_shuttle"
	range = 1
	fuel_consumption = 2
	logging_home_tag = "imp_privateer_shuttle"
	defer_initialisation = TRUE

/obj/effect/shuttle_landmark/imp_privateer_shuttle
	name = "Imperial Privateer Shuttle Dock"
	landmark_tag = "imp_privateer_shuttle"
	docking_controller = "imp_privateer_dock"
	base_turf = /turf/space/dynamic
	base_area = /area/space

/obj/effect/shuttle_landmark/imp_privateer_shuttle_transit
	name = "In transit"
	landmark_tag = "imp_privateer_shuttle_transit"
	base_turf = /turf/space/transit/north
	base_area = /area/space
