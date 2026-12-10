/*
	var/station_area = FALSE
	/// Only used for the Horizon, and mostly for mapping checks.
	var/horizon_deck = null
	/// Only used for the Horizon, and mostly for mapping checks.
	var/department = null
	/// Only used for the Horizon, and mostly for mapping checks.
	var/subdepartment = null
*/

/area/horizon/command
	department = LOC_COMMAND
	holomap_color = HOLOMAP_AREACOLOR_COMMAND

/// Head of Staff offices
/area/horizon/command/heads
	name = "Head of Staff's Office (PARENT AREA - DON'T USE)"
	area_lighting = LIGHT_HIGHSEC_COLORS
	area_flags = AREA_FLAG_RAD_SHIELDED
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 20
	ambient_vent_vol = 10

/area/horizon/command/heads/captain
	name = "Captain's Office"
	icon_state = "captain"
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	area_blurb = "The most daunting office on the entire ship. Except for CCIA's. Theirs is still a little scarier."
	horizon_deck = 3

/area/horizon/command/heads/xo_office
	name = "Executive Officer's Office"
	icon_state = "head_quarters"
	area_blurb = "No one really knows what goes on in here, but Ian usually seems pretty happy so it's got that going for it.."
	horizon_deck = 3

/area/horizon/command/heads/xo_desk
	name = "Executive Officer's Desk"
	icon_state = "head_quarters"
	area_blurb = "No one really knows what goes on in here, but Ian usually seems pretty happy so it's got that going for it.."
	horizon_deck = 3

/area/horizon/command/heads/hos
	name = "Head of Security's Office"
	icon_state = "head_quarters"
	area_flags = AREA_FLAG_HIDE_FROM_HOLOMAP
	ambience = AMBIENCE_HIGHSEC
	area_blurb = "This office is possessed of an austere, vaguely threatening atmosphere. Why does it smell like black powder? None of the guns use black powder?"
	horizon_deck = 2
	sound_environment = SOUND_AREA_ROOM

/area/horizon/command/heads/rd
	name = "RD's Office"
	icon_state = "head_quarters"
	area_blurb = "There are nagging subtle scents of ink, chemicals, ozone, machine oil, alien blood, and a dozen more in the air here that the scrubbers seem simply incapable of finally purging."
	horizon_deck = 2

/area/horizon/command/heads/chief
	name = "CE's Office"
	icon_state = "head_quarters"
	area_blurb = "This office can't seem to decide if it smells like welding fumes or expensive cologne. Several bulkhead walls are covered in buttons and toggles that exude an air of dangerous importance."
	horizon_deck = 2

/area/horizon/command/heads/cmo
	name = "CMO's Office"
	icon_state = "head_quarters"
	area_blurb = "There's a peculiar serenity to this office completely at odds with the often frenetic atmosphere of the rest of Medical. Maybe it's the cat."
	horizon_deck = 3
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 12
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	ambience = list()

/area/horizon/command/heads/om
	name = "OM's Office"
	icon_state = "head_quarters"
	area_blurb = "Just stepping through the threshold imparts the nagging feeling that there's someone  out there that owes you money."
	horizon_deck = 2

/// Bridge areas
/area/horizon/command/bridge
	name = "Bridge"
	icon_state = "bridge"
	area_lighting = LIGHT_CLINICAL_COLORS
	department = LOC_COMMAND
	no_light_control = 1
	area_blurb = "The sound here seems to carry more than others, every click of a shoe or clearing of a throat amplified. \
	The smell of ink, written and printed, wafts notably through the air."
	horizon_deck = 3
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_03.ogg'
	ambient_roomtone_vol = 20
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_HARD_ROOM

/area/horizon/command/bridge/bridge_crew
	name = "Bridge Crew Preparation"
	icon_state = "bridge_crew"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 15
	sound_environment = SOUND_AREA_ROOM

/area/horizon/command/bridge/supply
	name = "Bridge Supply Closet"
	icon_state = "bridge_crew"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 10
	sound_environment = SOUND_AREA_ROOM

/area/horizon/command/bridge/upperdeck
	name = "Bridge Atrium"
	icon_state = "bridge"

/area/horizon/command/bridge/minibar
	name = "Bridge Wardoom"
	icon_state = "bridge"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 12
	ambient_vent_vol = 10
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR

/area/horizon/command/bridge/aibunker
	name = "Command Bunker"
	icon_state = "ai_foyer"
	area_lighting = LIGHT_HIGHSEC_COLORS
	area_flags = AREA_FLAG_RAD_SHIELDED | AREA_FLAG_HIDE_FROM_HOLOMAP
	area_blurb = "Heavily armored and internal, the Combat Information Center is the secondary nerve center of the ship; the responsibility of the place weighs heavily."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_vent_vol = 30

/area/horizon/command/bridge/meeting_room
	name = "Bridge Conference Room"
	icon_state = "bridge"
	ambience = list()
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	area_blurb = "A place for behind-closed-doors meetings to get things done (or to argue for hours)."
	area_flags = AREA_FLAG_RAD_SHIELDED
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 10
	ambient_vent_vol = 10

/area/horizon/command/bridge/cciaroom
	name = "Human Resources Meeting Room"
	icon_state = "hr"
	area_lighting = LIGHT_HIGHSEC_COLORS
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	area_blurb = "You might feel dread when you enter this meeting room."
	area_flags = AREA_FLAG_RAD_SHIELDED
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 10
	ambient_vent_vol = 10
	ambience = list()

/area/horizon/command/bridge/cciaroom/lounge
	name = "Human Resources Lounge"
	icon_state = "hrlounge"
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	area_blurb = "A place that may worsen any anxiety surrounding meetings with your bosses' bosses."
	area_flags = AREA_FLAG_RAD_SHIELDED
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 8

/area/horizon/command/bridge/selfdestruct
	name = "Authentication Terminal Safe"
	icon_state = "bridge"
	area_lighting = LIGHT_HIGHSEC_COLORS
	area_flags = AREA_FLAG_RAD_SHIELDED | AREA_FLAG_HIDE_FROM_HOLOMAP
	area_blurb = "The air veritably throbs with doom."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_rumble.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 30
	sound_environment = SOUND_AREA_ROOM

/area/horizon/command/bridge/controlroom
	name = "Bridge Control Room"
	area_blurb = "The full expanse of space lies beyond a thick pane of reinforced glass, all that protects you from a cold and painful death. The computers hum, showing various displays and holographic signs. The sight would be overwhelming to one unused to such an environment. Even at full power, the sensors fail to map even a fraction of the dots of light making up the cosmic filament."
	area_flags = AREA_FLAG_RAD_SHIELDED
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

//Teleporter
/area/horizon/command/teleporter
	name = "Teleporter"
	area_lighting = LIGHT_CLINICAL_COLORS
	icon_state = "teleporter"
	horizon_deck = 1
	area_blurb = "The air in here always feels charged with the subdued crackle of electricity, tasting faintly of ozone."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

/// GUNNERY_AREAS
/area/horizon/gunnery
	name = "Gunnery Wing"
	icon_state = "bridge_weapon"
	horizon_deck = 2
	area_lighting = LIGHT_ENGINEERING_COLORS
	sound_environment = SOUND_AREA_HANGAR
	ambience = AMBIENCE_HIGHSEC
	holomap_color = HOLOMAP_AREACOLOR_OPERATIONS
	department = SUBLOC_WEAPON_SYSTEMS
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 35

/area/horizon/gunnery/waste_station
	name = "Gunnery Wing -  Waste Station"
	sound_environment = SOUND_AREA_ROOM
	ambience = list(AMBIENCE_ENGINEERING, AMBIENCE_ATMOS)
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_03.ogg'
	ambient_roomtone_vol = 25

/area/horizon/gunnery/hallway
	name = "Gunnery Wing - Hallway"
	icon_state = "hallS"
	holomap_color = HOLOMAP_AREACOLOR_HALLWAYS
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_HALLWAY

/area/horizon/gunnery/ammunition_magazine
	name = "Gunnery Wing - Ammunition Magazine"
	icon_state = "ammo"
	sound_environment = SOUND_AREA_ROOM
	area_blurb = "Armor-piercing, bunker-busting, high-explosive... Don't sneeze!"
	area_flags = AREA_FLAG_RAD_SHIELDED
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_01.ogg'
	ambient_roomtone_vol = 20

/area/horizon/gunnery/weapon_systems
	name = "Gunnery Wing - Weapon Systems"
	area_blurb = "One of the SCCV Horizon's daunting weapons bays."
	area_flags = AREA_FLAG_RAD_SHIELDED

/area/horizon/gunnery/weapon_systems/fire_control
	name = "Gunnery Wing - Fire Control Compartment"
	sound_environment = SOUND_AREA_ROOM
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_scifi_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20

/area/horizon/gunnery/weapon_systems/casemate/grauwolf
	name = "Gunnery Wing - Grauwolf Weapon System"

/area/horizon/gunnery/weapon_systems/casemate/longbow
	name = "Gunnery Wing - Longbow Weapon System"
