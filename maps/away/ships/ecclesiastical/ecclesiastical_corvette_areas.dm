/area/ship/ecclesiastical_corvette
	name = "Ecclesiastical Authority Patrol Vessel"
	area_blurb = "Cramped. Dim. Living in this ship is, itself, a test of piety."
	icon_state = "thrust"
	requires_power = TRUE
	no_light_control = FALSE
	base_turf = /turf/space
	area_flags = AREA_FLAG_RAD_SHIELDED
	generate_dirt = 20
	allow_nightmode = TRUE
	starts_with_nightmode = TRUE
	area_lighting = LIGHT_ENGINEERING_COLORS
	ambience = AMBIENCE_ENGINEERING

/area/ship/ecclesiastical_corvette/bridge
	name = "Ecclesiastical Authority Patrol Vessel - Bridge"
	area_lighting = LIGHT_CLINICAL_COLORS

/area/ship/ecclesiastical_corvette/kitchen
	name = "Ecclesiastical Authority Patrol Vessel - Kitchen"

/area/ship/ecclesiastical_corvette/washroom
	name = "Ecclesiastical Authority Patrol Vessel - Washroom"

/area/ship/ecclesiastical_corvette/captain_office
	name = "Ecclesiastical Authority Patrol Vessel - Captain's Office"

/area/ship/ecclesiastical_corvette/captain_quarters
	name = "Ecclesiastical Authority Patrol Vessel - Captain's Quarters"

/area/ship/ecclesiastical_corvette/captain_quarters
	name = "Ecclesiastical Authority Patrol Vessel - Captain's Quarters"

/area/ship/ecclesiastical_corvette/crew_quarters
	name = "Ecclesiastical Authority Patrol Vessel - Organic Crew Quarters"

/area/ship/ecclesiastical_corvette/infirmary
	name = "Ecclesiastical Authority Patrol Vessel - Infirmary"

/area/ship/ecclesiastical_corvette/equipment
	name = "Ecclesiastical Authority Patrol Vessel - Equipment Storage"

/area/ship/ecclesiastical_corvette/cargo
	name = "Ecclesiastical Authority Patrol Vessel - Cargo Bay"

/area/ship/ecclesiastical_corvette/gunnery
	name = "Ecclesiastical Authority Patrol Vessel - Gunnery Nacelle"

/area/ship/ecclesiastical_corvette/hydro
	name = "Ecclesiastical Authority Patrol Vessel - Hydroponics Nacelle"
	area_lighting = LIGHT_HIGHSEC_COLORS

/area/ship/ecclesiastical_corvette/atmospherics
	name = "Ecclesiastical Authority Patrol Vessel - Life Support Systems"

/area/ship/ecclesiastical_corvette/power
	name = "Ecclesiastical Authority Patrol Vessel - Generator Nacelle"

/area/ship/ecclesiastical_corvette/aft
	name = "Ecclesiastical Authority Patrol Vessel - Aft Tunnel"

/area/ship/ecclesiastical_corvette/propulsion
	name = "Ecclesiastical Authority Patrol Vessel - Propulsion"

// Shuttle area.
/area/shuttle/ecclesiastical
	name = "Ecclesiastical Authority Transport Shuttle"
	requires_power = TRUE
	area_lighting = LIGHT_ENGINEERING_COLORS

// Exterior area
/area/ship/ecclesiastical_corvette/exterior
	name = "Ecclesiastical Authority Patrol Vessel - Exterior"
	requires_power = FALSE
	icon_state = "exterior"
	has_gravity = FALSE
	needs_starlight = TRUE
