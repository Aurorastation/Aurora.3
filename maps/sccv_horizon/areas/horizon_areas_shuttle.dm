/// SHUTTLE_AREAS
/area/horizon/shuttle
	name = "Shuttle"
	icon_state = "shuttle"
	requires_power = 0
	sound_environment = SOUND_AREA_ROOM
	area_flags = AREA_FLAG_RAD_SHIELDED
	horizon_deck = 1
	department = LOC_SHUTTLE
	area_blurb = "A shuttle compartment: compact and rigidly functional."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_02.ogg'
	ambient_roomtone_vol = 25

/area/horizon/shuttle/intrepid
	name = "Intrepid"
	icon_state = "intrepid"
	requires_power = TRUE

/area/horizon/shuttle/intrepid/main_compartment
	name = "Intrepid Main Compartment"

/area/horizon/shuttle/intrepid/port_nacelle
	name = "Intrepid Port Nacelle"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_rumble.ogg'
	ambient_roomtone_vol = 30
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_ENGINEERING

/area/horizon/shuttle/intrepid/starboard_nacelle
	name = "Intrepid Starboard Nacelle"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_rumble.ogg'
	ambient_roomtone_vol = 30
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_ENGINEERING

/area/horizon/shuttle/intrepid/airlock
	name = "Intrepid Airlock"

/area/horizon/shuttle/intrepid/medical
	name = "Intrepid Medical Compartment"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 10
	sound_environment = SOUND_AREA_ROOM

/area/horizon/shuttle/intrepid/flight_deck
	name = "Intrepid Flight Deck"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/shuttle/escape_pod
	name = "Escape Pod"
	area_blurb = "If you're in here, you've probably had a bad day."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 10
	sound_environment = SOUND_AREA_ROOM

/area/horizon/shuttle/escape_pod/pod1
	name = "Escape Pod - 1"

/area/horizon/shuttle/escape_pod/pod2
	name = "Escape Pod - 2"

/area/horizon/shuttle/escape_pod/pod3
	name = "Escape Pod - 3"

/area/horizon/shuttle/escape_pod/pod4
	name = "Escape Pod - 4"

/area/horizon/shuttle/mining
	name = "Spark"
	requires_power = TRUE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_02.ogg'
	ambient_roomtone_vol = 30
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_ENGINEERING

/area/horizon/shuttle/canary
	name = "Canary"
	requires_power = TRUE

/area/horizon/shuttle/quark/cockpit
	name = "Quark Cockpit"
	requires_power = TRUE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/shuttle/quark/cargo_hold
	name = "Quark Cargo Hold"
	requires_power = TRUE
