/area/ecclesiastical_corvette
	name = "Ecclesiastical Authority Patrol Vessel"
	area_blurb = "Cramped. Dim."
	icon_state = "thrust"
	requires_power = TRUE
	no_light_control = FALSE
	base_turf = /turf/space
	area_flags = AREA_FLAG_RAD_SHIELDED
	generate_dirt = 20
	allow_nightmode = TRUE
	starts_with_nightmode = TRUE
	ambience = AMBIENCE_ENGINEERING

/area/ecclesiastical_corvette/bridge
	name = "Ecclesiastical Authority Patrol Vessel - Bridge"
	area_lighting = LIGHT_CLINICAL_COLORS

/area/ecclesiastical_corvette/kitchen
	name = "Ecclesiastical Authority Patrol Vessel - Kitchen"

/area/ecclesiastical_corvette/washroom
	name = "Ecclesiastical Authority Patrol Vessel - Washroom"

/area/ecclesiastical_corvette/captain_office
	name = "Ecclesiastical Authority Patrol Vessel - Captain's Office"

/area/ecclesiastical_corvette/captain_quarters
	name = "Ecclesiastical Authority Patrol Vessel - Captain's Quarters"

/area/ecclesiastical_corvette/captain_quarters
	name = "Ecclesiastical Authority Patrol Vessel - Captain's Quarters"

/area/ecclesiastical_corvette/crew_quarters
	name = "Ecclesiastical Authority Patrol Vessel - Organic Crew Quarters"

/area/ecclesiastical_corvette/infirmary
	name = "Ecclesiastical Authority Patrol Vessel - Infirmary"

/area/ecclesiastical_corvette/equipment
	name = "Ecclesiastical Authority Patrol Vessel - Equipment Storage"

/area/ecclesiastical_corvette/cargo
	name = "Ecclesiastical Authority Patrol Vessel - Cargo Bay"
	area_lighting = LIGHT_ENGINEERING_COLORS

/area/ecclesiastical_corvette/gunnery
	name = "Ecclesiastical Authority Patrol Vessel - Gunnery Nacelle"
	area_lighting = LIGHT_ENGINEERING_COLORS

/area/ecclesiastical_corvette/hydro
	name = "Ecclesiastical Authority Patrol Vessel - Hydroponics Nacelle"
	area_lighting = LIGHT_HIGHSEC_COLORS

/area/ecclesiastical_corvette/atmospherics
	name = "Ecclesiastical Authority Patrol Vessel - Life Support Systems"
	area_lighting = LIGHT_ENGINEERING_COLORS

/area/ecclesiastical_corvette/power
	name = "Ecclesiastical Authority Patrol Vessel - Generator Nacelle"
	area_lighting = LIGHT_ENGINEERING_COLORS

/area/ecclesiastical_corvette/aft
	name = "Ecclesiastical Authority Patrol Vessel - Aft Tunnel"
	area_lighting = LIGHT_ENGINEERING_COLORS

/area/ecclesiastical_corvette/propulsion
	name = "Ecclesiastical Authority Patrol Vessel - Propulsion"
	area_lighting = LIGHT_ENGINEERING_COLORS

// Shuttle area.
/area/shuttle/ecclesiastical
	name = "Ecclesiastical Authority Transport Shuttle"
	requires_power = TRUE

// Exterior area
/area/ecclesiastical_corvette/exterior
	name = "Ecclesiastical Authority Patrol Vessel - Exterior"
	requires_power = FALSE
	icon_state = "exterior"
	has_gravity = FALSE
	needs_starlight = TRUE
