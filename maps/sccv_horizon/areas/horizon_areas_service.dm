/// SERVICE_AREAS
/area/horizon/service
	name = "Service (PARENT AREA - DON'T USE)"
	holomap_color = HOLOMAP_AREACOLOR_CIVILIAN
	department = LOC_SERVICE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_ROOM

/// Hydroponics areas
/area/horizon/service/hydroponics
	name = "Hydroponics"
	icon_state = "hydro"
	horizon_deck = 2
	area_blurb = "The humid air carries more than a strong whiff of assorted plant odors and fertilizing compounds, a complex admixture that is nonetheless quite pleasant."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_02.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM

/area/horizon/service/hydroponics/lower
	name = "Hydroponics"
	horizon_deck = 1

/area/horizon/service/hydroponics/hazard
	name = "Hydroponics - Hazardous Specimens Unit"
	horizon_deck = 1
	area_blurb = "Harsh, discordant lighting bears down upon you in the cramped confines of your surroundings. The air is stale and musty."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_01.ogg'
	ambient_roomtone_vol = 20
	sound_environment = SOUND_AREA_ROOM
	ambience = AMBIENCE_ENGINEERING

/area/horizon/service/hydroponics/garden
	name = "Public Garden"
	icon_state = "garden"
	horizon_deck = 2
	area_blurb = "The smell of rich, dark soil and pleasant intermixed plant odors lends the compartment an air of serenity."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 10
	ambient_vent_vol = 10
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	ambience = list()

/// Library areas
/area/horizon/service/library
	name = "Library"
	icon_state = "library"
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	horizon_deck = 2
	area_blurb = "The soft rustling of actual paper and rich book-smell fill this compartment. Whoever designed the acoustics did a great job: sounds seem softened and subdued in here."
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 8
	ambient_vent_vol = 10
	ambience = list()

/// Galley areas
/area/horizon/service/kitchen
	name = "Galley"
	icon_state = "kitchen"
	allow_nightmode = FALSE
	horizon_deck = 2
	area_blurb = "The clattering of cookware and dinnerware, the smells of every variety of meal; it's rare the crew who doesn't find something deeply ingrained and familiar about a bustling galley."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_02.ogg'
	ambient_roomtone_vol = 25
	sound_environment = SOUND_AREA_ROOM

/area/horizon/service/kitchen/freezer
	name = "Galley - Freezer"
	sound_environment = SOUND_AREA_ROOM
	area_blurb = "It's really cold in here!"
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_01.ogg'
	ambient_roomtone_vol = 20
	ambience = AMBIENCE_ENGINEERING

/// Bar areas
/area/horizon/service/bar
	name = "Bar"
	icon_state = "bar"
	horizon_deck = 2
	area_blurb = "The Horizon's signature watering hole. The ever-rotating roster of bartenders and mixers enforces no certainties here. If bulkhead walls could talk."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 20
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR

/area/horizon/service/bar/backroom
	name = "Bar - Backroom"
	area_flags = AREA_FLAG_RAD_SHIELDED
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 12
	ambient_vent_vol = 10
	sound_environment = SOUND_AREA_ROOM

// Mess Hall
/area/horizon/service/mess_hall
	name = "Mess Hall"
	icon_state = "lounge"
	sound_environment = SOUND_AREA_LARGE_SOFTFLOOR
	horizon_deck = 2
	area_blurb = "One of the largest compartments on the SCCV Horizon and lavishly appointed to boot. The source of many accusations of excess, but nonetheless popular among the crew. "
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 25
	ambient_vent_vol = 20

// Cafeteria
/area/horizon/service/cafeteria
	name = "Cafe"
	icon_state = "cafeteria"
	area_blurb = "The smell of coffee wafts over from the cafe. Patience, the tree, stands proudly in the centre of the atrium."
	horizon_deck = 3
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_01.ogg'
	ambient_roomtone_vol = 20
	ambient_vent_vol = 20
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR

// Custodial areas
/area/horizon/service/custodial
	name = "Custodial Closet"
	icon_state = "janitor"
	allow_nightmode = FALSE
	sound_environment = SOUND_AREA_ROOM
	ambience = list(AMBIENCE_FOREBODING, AMBIENCE_ENGINEERING)
	area_blurb = "A strong, concentrated smell of many cleaning supplies linger within this room."
	horizon_deck = 1
	area_flags = AREA_FLAG_PREVENT_PERSISTENT_TRASH
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_hum_02.ogg'
	ambient_roomtone_vol = 20

/area/horizon/service/custodial/disposals
	name = "Disposals and Recycling (PARENT AREA - DON'T USE)"
	icon_state = "disposal"
	ambience = list(AMBIENCE_ENGINEERING, AMBIENCE_ATMOS) // Industrial sounds.
	area_blurb = "A large trash compactor takes up much of the room, ready to crush the ship's rubbish."
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_boilerroom.ogg'
	ambient_roomtone_vol = 30
	sound_environment = SOUND_AREA_HARD_ROOM

/area/horizon/service/custodial/disposals/deck_1
	name = "Disposals and Recycling"
	horizon_deck = 1

/area/horizon/service/custodial/disposals/deck_2
	name = "Disposals and Recycling"
	horizon_deck = 2

/area/horizon/service/custodial/auxiliary
	name = "Auxiliary Custodial Closet"
	sound_environment = SOUND_AREA_ROOM
	horizon_deck = 2
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 15
	ambient_vent_vol = 20

/area/horizon/service/chapel
	sound_environment = SOUND_AREA_AUDITORIUM
	ambience = AMBIENCE_CHAPEL
	horizon_deck = 2
	lightswitch = TRUE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 12
	ambient_vent_vol = 10

/area/horizon/service/chapel/main
	name = "Chapel"
	icon_state = "chapel"
	area_blurb = "An impressive, spacious compartment nonetheless kept somewhat bland to accommodate the many disparate faiths whose practice may be attended here."

/area/horizon/service/chapel/corpse_storage
	name = "Chapel Storage"
	icon_state = "chapel"
	sound_environment = SOUND_AREA_ROOM
	area_blurb = "The air is damp, and smells faintly of long-burned ash."
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 10
	ambient_vent_vol = 10
	ambience = AMBIENCE_GHOSTLY

/area/horizon/service/chapel/office
	name = "Chapel Office"
	icon_state = "chapeloffice"
	sound_environment = SOUND_AREA_MEDIUM_SOFTFLOOR
	area_blurb = "The atmosphere here is subdued and solemn."
	lightswitch = FALSE
	ambient_roomtone = 'sound/ambience/roomtones/roomtone_generic_02.ogg'
	ambient_roomtone_vol = 8
	ambience = list()
