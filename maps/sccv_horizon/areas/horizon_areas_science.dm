/// SCIENCE_AREAS
/area/horizon/rnd
	area_lighting = LIGHT_RESEARCH_COLORS
	holomap_color = HOLOMAP_AREACOLOR_SCIENCE
	department = LOC_SCIENCE
	horizon_deck = 2
	icon_state = "research"
	area_flags = AREA_FLAG_FIRING_RANGE //Lets science shoot guns inside their own department.
	area_blurb = "The science sectors of the ship lend themselves to a clean, functional sterility; at least when everything is going well."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/conference
	name = "Conference Room"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 10
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	ambience = list()

/area/horizon/rnd/hallway
	name = "Hallway"
	holomap_color = HOLOMAP_AREACOLOR_CIVILIAN
	lightswitch = TRUE
	area_flags = null //Shouldn't be shooting in the public hallway.
	location_ew = LOC_PORT
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_HALLWAY

/area/horizon/rnd/hallway/secondary
	name = "Hallway"
	lightswitch = TRUE
	location_ns = LOC_AFT

/area/horizon/rnd/telesci
	name = "Telescience"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_03.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_TECH_RUINS

/area/horizon/rnd/chemistry
	name = "Exploratory Chemistry"
	icon_state = "chem"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_02.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_ENGINEERING

/area/horizon/rnd/lab
	name = "Research & Development"
	icon_state = "toxlab"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_ENGINEERING

/area/horizon/rnd/server
	name = "Server Room"
	icon_state = "server"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_01.ogg'
	ambient_roomtone_vol = 30
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_AI

/area/horizon/rnd/xenological
	name = "Xenological Studies"
	icon_state = "xeno_log"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/xenobiology
	name = "Primary Laboratory"
	icon_state = "xeno_lab"
	subdepartment = SUBLOC_XENOBIO
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/xenobiology/dissection
	name = "Dissection"

/area/horizon/rnd/xenobiology/foyer
	name = "Foyer"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/xenobiology/xenoflora
	name = "Grow Lab"
	icon_state = "xeno_f_lab"
	no_light_control = TRUE
	subdepartment = SUBLOC_XENOBOT
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_02.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/test_range
	name = "Weapons Testing Range"
	area_flags = AREA_FLAG_FIRING_RANGE
	horizon_deck = 1
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_HANGAR
	ambience = AMBIENCE_HIGHSEC

/area/horizon/rnd/eva
	name = "EVA Preparation"
	icon_state = "blue"
	horizon_deck = 1
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/xenoarch
	name = "Xenoarchaology - PARENT AREA DO NOT USE"
	icon_state = "research"
	horizon_deck = 1
	subdepartment = SUBLOC_XENOARCH

/area/horizon/rnd/xenoarch/atrium
	name = "Atrium"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_HALLWAY

/area/horizon/rnd/xenoarch/storage
	name = "General Storage"
	icon_state = "purple"
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/xenoarch/presentation
	name = "Xenoarchaeology Presentation"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 10
	sound_environment = SOUND_AREA_AUDITORIUM
	ambience = list()

/area/horizon/rnd/xenoarch/hallway/elevator
	name = "Xenoarchaeology Hallway"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_HALLWAY

/area/horizon/rnd/xenoarch/hallway/hangar
	name = "Xenoarchaeology Hanger Hallway"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_HALLWAY

/area/horizon/rnd/xenoarch/anomaly_storage
	name = "Artifact Storage"
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_rumble.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_OTHERWORLDLY

/area/horizon/rnd/xenoarch/spectrometry
	name = "Spectrometry"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/rnd/xenoarch/isolation_a
	name = "Anomaly Isolation A"
	icon_state = "blue"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_rumble.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_OTHERWORLDLY

/area/horizon/rnd/xenoarch/isolation_b
	name = "Anomaly Isolation B"
	icon_state = "red"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_rumble.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_OTHERWORLDLY

/area/horizon/rnd/xenoarch/isolation_c
	name = "Anomaly Isolation C"
	icon_state = "green"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_rumble.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_OTHERWORLDLY
