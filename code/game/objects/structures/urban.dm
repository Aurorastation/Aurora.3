/obj/structure/automobile
	name = "generic automotive"
	desc = "A newer model of automotive."
	icon = 'icons/obj/structure/urban/cars.dmi'
	icon_state = "car"
	anchored = TRUE
	density = TRUE
	layer = 7

/obj/random/automobile
	name = "random civilian automobile"
	desc = "A random make/model/color of a civilian vehicle"
	icon = 'icons/obj/structure/urban/cars.dmi'
	icon_state = "random_car"
	spawnlist = list(
		/obj/structure/automobile/poplar_boxvan_blue/deluxe = 1,
		/obj/structure/automobile/poplar_boxvan_blue/weathered = 3,
		/obj/structure/automobile/poplar_boxvan_blue/beat_up = 2,
		/obj/structure/automobile/poplar_boxvan_green/deluxe = 1,
		/obj/structure/automobile/poplar_boxvan_green/weathered = 3,
		/obj/structure/automobile/poplar_boxvan_green/beat_up = 2,
		/obj/structure/automobile/shibata_compact_white/deluxe = 1,
		/obj/structure/automobile/shibata_compact_white/weathered = 3,
		/obj/structure/automobile/shibata_compact_white/beat_up = 2,
		/obj/structure/automobile/shibata_compact_teal/deluxe = 1,
		/obj/structure/automobile/shibata_compact_teal/weathered = 3,
		/obj/structure/automobile/shibata_compact_teal/beat_up = 2,
		/obj/structure/automobile/shibata_compact_cyan/deluxe = 1,
		/obj/structure/automobile/shibata_compact_cyan/weathered = 3,
		/obj/structure/automobile/shibata_compact_cyan/beat_up = 2,
		/obj/structure/automobile/shibata_compact_yellow/deluxe = 1,
		/obj/structure/automobile/shibata_compact_yellow/weathered = 3,
		/obj/structure/automobile/shibata_compact_yellow/beat_up = 2,
		/obj/structure/automobile/langenfeld_hybrid_green/deluxe = 1,
		/obj/structure/automobile/langenfeld_hybrid_green/weathered = 3,
		/obj/structure/automobile/langenfeld_hybrid_green/beat_up = 2,
		/obj/structure/automobile/langenfeld_hybrid_red/deluxe = 1,
		/obj/structure/automobile/langenfeld_hybrid_red/weathered = 3,
		/obj/structure/automobile/langenfeld_hybrid_red/beat_up = 2,
		/obj/structure/automobile/langenfeld_hybrid_purple/deluxe = 1,
		/obj/structure/automobile/langenfeld_hybrid_purple/weathered = 3,
		/obj/structure/automobile/langenfeld_hybrid_purple/beat_up = 2,
		/obj/structure/automobile/langenfeld_hybrid_white/deluxe = 1,
		/obj/structure/automobile/langenfeld_hybrid_white/weathered = 3,
		/obj/structure/automobile/langenfeld_hybrid_white/beat_up = 2
	)

/obj/structure/automobile/police
	name = "police cruiser"
	desc = "A police vehicle with all the bells and whistles you'd expect from a decently-funded agency."
	icon_state = "copcar"

/obj/structure/automobile/poplar_boxvan_blue
	name = "blue poplar auto group van"
	desc = "A boxy blue van. Cars in this style are found everywhere in the spur."
	icon_state = "car1"

/obj/structure/automobile/poplar_boxvan_blue/deluxe
	name = "deluxe poplar auto group van"

/obj/structure/automobile/poplar_boxvan_blue/weathered
	name = "weathered poplar auto group van"

/obj/structure/automobile/poplar_boxvan_blue/beat_up
	name = "beat-up poplar auto group van"

/obj/structure/automobile/poplar_boxvan_green
	name = "green poplar auto group van"
	desc = "A boxy green van. Cars in this style are found everywhere in the spur."
	icon_state = "car2"

/obj/structure/automobile/poplar_boxvan_green/deluxe
	name = "deluxe poplar auto group van"

/obj/structure/automobile/poplar_boxvan_green/weathered
	name = "weathered poplar auto group van"

/obj/structure/automobile/poplar_boxvan_green/beat_up
	name = "beat-up poplar auto group van"

/obj/structure/automobile/shibata_compact_white
	name = "white shibata sport compact"
	desc = "A compact electric car with a light cream paint job."
	icon_state = "car3"

/obj/structure/automobile/shibata_compact_white/deluxe
	name = "deluxe shibata sport compact"

/obj/structure/automobile/shibata_compact_white/weathered
	name = "weathered shibata sport compact"

/obj/structure/automobile/shibata_compact_white/beat_up
	name = "beat-up shibata sport compact"

/obj/structure/automobile/shibata_compact_teal
	name = "teal shibata sport compact"
	desc = "A compact electric car with a teal paint job."
	icon_state = "car4"

/obj/structure/automobile/shibata_compact_teal/deluxe
	name = "deluxe shibata sport compact"

/obj/structure/automobile/shibata_compact_teal/weathered
	name = "weathered shibata sport compact"

/obj/structure/automobile/shibata_compact_teal/beat_up
	name = "beat-up shibata sport compact"

/obj/structure/automobile/shibata_compact_cyan
	name = "cyan shibata sport compact"
	desc = "A compact electric car with a cyan paint job."
	icon_state = "car5"

/obj/structure/automobile/shibata_compact_cyan/deluxe
	name = "deluxe shibata sport compact"

/obj/structure/automobile/shibata_compact_cyan/weathered
	name = "weathered shibata sport compact"

/obj/structure/automobile/shibata_compact_cyan/beat_up
	name = "beat-up shibata sport compact"

/obj/structure/automobile/shibata_compact_yellow
	name = "yellow shibata sport compact"
	desc = "A compact electric car with a yellow paint job."
	icon_state = "car6"

/obj/structure/automobile/shibata_compact_yellow/deluxe
	name = "deluxe shibata sport compact"

/obj/structure/automobile/shibata_compact_yellow/weathered
	name = "weathered shibata sport compact"

/obj/structure/automobile/shibata_compact_yellow/beat_up
	name = "beat-up shibata sport compact"

/obj/structure/automobile/langenfeld_hybrid_green
	name = "green langenfeld hybrid"
	desc = "A hybrid combustion-electric car. Popular anywhere where electricity is expensive. This one has an olive green paint job."
	icon_state = "car7"

/obj/structure/automobile/langenfeld_hybrid_green/deluxe
	name = "deluxe langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_green/weathered
	name = "weathered langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_green/beat_up
	name = "beat-up langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_red
	name = "red langenfeld hybrid"
	desc = "A hybrid combustion-electric car. Popular anywhere where electricity is expensive. This one has a darker red paint job."
	icon_state = "car8"

/obj/structure/automobile/langenfeld_hybrid_red/deluxe
	name = "deluxe langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_red/weathered
	name = "weathered langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_red/beat_up
	name = "beat-up langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_purple
	name = "purple langenfeld hybrid"
	desc = "A hybrid combustion-electric car. Popular anywhere where electricity is expensive. This one has a midnight purple paint job."
	icon_state = "car9"

/obj/structure/automobile/langenfeld_hybrid_purple/deluxe
	name = "deluxe langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_purple/weathered
	name = "weathered langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_purple/beat_up
	name = "beat-up langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_white
	name = "white langenfeld hybrid"
	desc = "A hybrid combustion-electric car. Popular anywhere where electricity is expensive. This one has a light cream paint job."
	icon_state = "car10"

/obj/structure/automobile/langenfeld_hybrid_white/deluxe
	name = "deluxe langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_white/weathered
	name = "weathered langenfeld compact"

/obj/structure/automobile/langenfeld_hybrid_white/beat_up
	name = "beat-up langenfeld compact"

// ---------- Adhomian Cars
/obj/structure/automobile/adhomai_car
	name = "red urban half-track"
	desc = "An automobile designed to traverse the icy roads with ease, carrying a rather old-fashion charm."
	icon = 'icons/obj/structure/urban/adhomai_cars.dmi'
	icon_state = "car_red"
	bound_width = 64

/obj/structure/automobile/adhomai_car/Initialize()
	. = ..()
	if(dir in list(NORTH, SOUTH))
		bound_width = 32
		bound_height = 64

/obj/structure/automobile/adhomai_car/blue
	name = "blue urban half-track"
	icon_state = "car_blue"

/obj/structure/automobile/adhomai_car/green
	name = "green urban half-track"
	icon_state = "car_green"

/obj/structure/automobile/adhomai_car/purple
	name = "purple urban half-track"
	icon_state = "car_purple"

/obj/structure/automobile/adhomai_car/taxi
	name = "taxi urban half-track"
	icon_state = "car_taxi"

/obj/structure/automobile/adhomai_car/police
	name = "police urban half-track"
	icon_state = "car_police"

/obj/structure/automobile/adhomai_car/red_van
	name = "red urban half-track van"
	icon_state = "soda_van"

/obj/structure/automobile/adhomai_car/blue_van
	name = "blue urban half-track van"
	icon_state = "milk_van"

/obj/random/adhomai_car
	name = "random urban half-track"
	icon = 'icons/obj/structure/urban/adhomai_cars.dmi'
	icon_state = "car_random"
	has_postspawn = TRUE
	spawnlist = list(
		/obj/structure/automobile/adhomai_car = 1,
		/obj/structure/automobile/adhomai_car/blue = 1,
		/obj/structure/automobile/adhomai_car/green = 1,
		/obj/structure/automobile/adhomai_car/purple = 1,
		/obj/structure/automobile/adhomai_car/taxi = 0.5,
		/obj/structure/automobile/adhomai_car/red_van = 0.5,
		/obj/structure/automobile/adhomai_car/blue_van = 0.5
	)

/obj/random/adhomai_car/post_spawn(obj/thing)
	thing.dir = src.dir

/obj/structure/automobile_filler
	name = "vehicle"
	desc = "A piece of a larger vehicle."
	icon = 'icons/obj/structure/urban/cars.dmi'
	icon_state = "blank"
	anchored = TRUE
	density = TRUE

/obj/structure/road_sign
	name = "stop sign"
	desc = "A stop sign to direct traffic. Sometimes a demand."
	icon = 'icons/obj/structure/urban/road_signs.dmi'
	icon_state = "stop"
	layer = STRUCTURE_LAYER
	anchored = TRUE

/obj/structure/road_sign/yield
	name = "yield sign"
	desc = "A yield sign which tells you to slow down, rather politely. Let's hope you listen."
	icon_state = "yield"

/obj/structure/road_sign/pedestrian
	name = "pedestrian passing sign"
	desc = "A yellow sign which alerts you of bonus points ahead."
	icon_state = "pedestrian"

/obj/structure/road_sign/turn
	name = "turn ahead sign"
	desc = "A sign which warns of an approaching turn to the right. Is it the right choice?"
	icon_state = "right"

/obj/structure/road_sign/turn/left
	desc = "A sign which warns of an approaching turn to the left. Is anything left?"
	icon_state = "left"

/obj/structure/road_sign/no_swimming
	name = "no swimming sign"
	desc = "A sign indicating swimming is prohibited on this stretch of water."
	icon_state = "noswimming"

/obj/structure/road_sign/street
	name = "street sign"
	desc = "A green, wide street sign with words telling you that you are indeed on a street."
	icon_state = "street_big"

	var/street_name = null

/obj/structure/road_sign/street/Initialize(mapload)
	. = ..()
	name = "[street_name]"
	desc = "This sign indicates this crossing street is called [street_name]."

/obj/structure/road_sign/notice
	name = "notice sign"
	desc = "A sign which warns of about something."
	icon_state = "notice"
	layer = ABOVE_ABOVE_HUMAN_LAYER

ABSTRACT_TYPE(/obj/structure/stairs/urban)
	icon = 'icons/turf/flooring/ledges.dmi'
	icon_state = "stairs-single"
	layer = 2.01
	opacity = TRUE

/obj/structure/stairs/urban/right
	dir = EAST
	bound_width = 64
	bound_x = -32

/obj/structure/stairs/urban/left
	dir = WEST
	bound_width = 64

/obj/structure/stairs/urban/north
	dir = NORTH
	bound_height = 64
	bound_y = -32

/obj/structure/stairs/urban/south
	dir = SOUTH
	bound_height = 64

ABSTRACT_TYPE(/obj/structure/stairs/urban/road_ramp)
	name = "inclined asphalt ramp"
	desc = "A solid asphalt ramp to allow your vehicle to traverse inclines with ease."
	icon_state = "road-ramp-center"
	layer = 2.02

/obj/structure/stairs/urban/road_ramp/right
	dir = EAST
	bound_width = 64
	bound_x = -32

/obj/structure/stairs/urban/road_ramp/left
	dir = WEST
	bound_width = 64

/obj/structure/stairs/urban/road_ramp/north
	dir = NORTH
	bound_height = 64
	bound_y = -32

/obj/structure/stairs/urban/road_ramp/south
	dir = SOUTH
	bound_height = 64

ABSTRACT_TYPE(/obj/structure/stairs/urban/road_ramp_assun)
	icon = 'icons/obj/structure/urban/ledges_assun.dmi'
	name = "inclined asphalt ramp"
	desc = "A solid asphalt ramp to allow your vehicle to traverse inclines with ease."
	icon_state = "road-ramp-center"
	layer = 2.02

/obj/structure/stairs/urban/road_ramp_assun/right
	dir = EAST
	bound_width = 64
	bound_x = -32

/obj/structure/stairs/urban/road_ramp_assun/left
	dir = WEST
	bound_width = 64

/obj/structure/stairs/urban/road_ramp_assun/north
	dir = NORTH
	bound_height = 64
	bound_y = -32

/obj/structure/stairs/urban/road_ramp_assun/south
	dir = SOUTH
	bound_height = 64

/obj/structure/closet/crate/bin/urban
	name = "tall garbage can"
	desc = "Garbage day!"
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "bin"

/obj/structure/closet/crate/bin/urban/compact
	name = "discrete garbage can"
	icon_state = "city-bin"
	anchored = TRUE

/obj/structure/closet/crate/bin/urban/dumpster
	name = "extra-wide hefty dumpster"
	desc = "This trunk carries a lot of junk."
	icon_state = "dumpster"
	anchored = TRUE

/obj/structure/structural_support
	name = "support structure"
	desc = "A big, sturdy support beam to hold up a huge mass above your head."
	icon = 'icons/obj/structure/industrial/infrastructure.dmi'
	icon_state = "truss"
	density = TRUE
	anchored = TRUE

/obj/structure/structural_support/side
	icon_state = "truss_side"

/obj/structure/urban/pylon
	name = "vehicle charging pylon"
	desc = "A vehicle-grade charging pylon attached to a nearby port."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "chargepylon"
	light_color = LIGHT_COLOR_CYAN
	light_range = 1.2
	density = TRUE
	anchored = TRUE

/obj/structure/manhole
	name = "sewer access manhole"
	desc = "Probably a bad idea to open this."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "manhole_closed"
	anchored = TRUE
	var/open = 0

/obj/structure/manhole/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_CROWBAR)
		playsound(src.loc, 'sound/effects/stonedoor_openclose.ogg', 50, 1)
		to_chat(user, "You forcibly relocate the manhole, hopefully in the right way.")
	if(!open)
		visible_message(SPAN_WARNING("A horrid smell erupts from the abyss of the manhole, not one any soul should inhale. Some mistakes were made."), visible_message_flags = LOCAL_MESSAGE)
		icon_state = "manhole_open"
		desc = "This looks pretty dangerous, stinks horribly, and doesn't have a ladder inside. Watch out!"
		open = 1
		var/turf/turf = loc
		turf.is_hole = TRUE
		return
	if(open)
		visible_message(SPAN_WARNING("The manhole clunks and seals back into place, safely burying our problems underground for someone else later."), visible_message_flags = LOCAL_MESSAGE)
		icon_state = "manhole_closed"
		desc = "It looks recently opened and sloppily closed."
		open = 0
		var/turf/turf = loc
		turf.is_hole = FALSE
		return

/obj/structure/hydrant
	name = "water line hydrant"
	desc = "An emergency water hydrant for emergency watering of things."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "hydrant"
	anchored = TRUE

/obj/structure/urban_grate
	name = "water drain grate"
	desc = "A grate which funnels water into underground passageways."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "grate"
	layer = 2.01
	anchored = TRUE

/obj/structure/parking_meter
	name = "parking meter"
	desc = "A parking meter that seems to be turned off."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "parking"
	anchored = TRUE

/obj/structure/television
	name = "wide-screen television"
	desc = "A fancy wide-screen television with a wide selection of channels."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "television"
	anchored = TRUE

/obj/structure/television/adhomai
	name = "adhomaian television"
	desc = "A classic box television, manufactured on Adhomai."
	icon = 'icons/obj/computer.dmi'

/obj/structure/dressing_divider
	name = "wardrobe dressing divider"
	desc = "A divider for an environment where you're probably swapping clothes, made with your privacy in mind."
	icon = 'icons/obj/structure/urban/tailoring.dmi'
	icon_state = "divider1"
	anchored = TRUE

/obj/structure/dressing_divider/hospital
	name = "hospital curtain"
	desc = "Usually comes with hospital beds."
	icon_state = "hospitalcurtain"
	layer = ABOVE_HUMAN_LAYER

/obj/structure/neon_sign
	name = "large neon sign"
	desc = "A bright neon sign, an advertisement of some dystopian sort."
	icon = 'icons/obj/structure/urban/konyang_neon.dmi'
	icon_state = "sign1"
	anchored = TRUE
	layer = ABOVE_HUMAN_LAYER

/obj/structure/neon_sign/assunzione/music_shop
	name = "\improper PV AV"
	desc = "The PV AV (Port Volturno Audio / Visual), a trendy hang-out spot for the music-conscious. Local radio DJ, Livia Sabatino, is said to be a regular."
	icon = 'icons/obj/structure/urban/assunzione_neon.dmi'
	icon_state = "PV_AV"
	layer = 5.16 // in the biz, we call this the above above ABOVE human layer

/obj/structure/neon_sign/assunzione/music_shop/Initialize()
	. = ..()
	AddComponent(/datum/component/large_transparency)

/obj/structure/neon_sign/assunzione/liquor_shop
	name = "\improper Assunzione Duty-Free Libations"
	desc = "Spaceports are fine places to make a tidy profit selling alcohol. Don't drink and pilot."
	icon = 'icons/obj/structure/urban/assunzione_neon.dmi'
	icon_state = "duty_free"
	layer = 5.16 // in the biz, we call this the above above ABOVE human layer

/obj/structure/neon_sign/assunzione/repair_shop
	name = "\improper Sybdari Electromechanics"
	desc = "A hybrid mechanics' bay and electronics shop that will fix just anything, from mopeds to laptops. Though not built for serious IPC work, they can help out in a pinch. A subsidiary of Iraklio Shipworks, as it happens."
	icon = 'icons/obj/structure/urban/assunzione_neon.dmi'
	icon_state = "repair_shop_r"
	layer = 5.16 // in the biz, we call this the above above ABOVE human layer

/obj/structure/neon_sign/assunzione/hotel
	name = "\improper H O T E L sign"
	desc = "A design five-hundred years old and still seen all across human space."
	icon = 'icons/obj/structure/urban/assunzione_neon.dmi'
	icon_state = "hotel"

/obj/structure/neon_sign/assunzione/chapel
	name = "\improper Saint Alvisiol Chapel"
	desc = "A local chapel consecrated by the Luceist Church, dedicated to spreading the Light of Ennoia."
	icon = 'icons/obj/structure/urban/assunzione_neon.dmi'
	icon_state = "assunzione"

/obj/structure/neon_sign/assunzione/witch_hand
	name = "\improper WITCH HAND"
	desc = "A massive neon sign for Port Volturno's best underground nightclub. Not for the pious, and <i>especially</i> not for the photosensitive. Like, seriously. They make you sign a waiver."
	icon = 'icons/obj/structure/urban/assunzione_96x160.dmi'
	icon_state = "wh_sign"
	layer = 5.16 // in the biz, we call this the above above ABOVE human layer
	pixel_x = -32
	pixel_y = -32
	light_range = 3.8
	light_power = 0.5
	light_color = LIGHT_COLOR_VIOLET

/obj/structure/neon_sign/assunzione/witch_hand/Initialize()
	. = ..()
	AddComponent(/datum/component/large_transparency)
	AddOverlays(emissive_appearance(icon, "[icon_state]-em", src, alpha = src.alpha))
	set_light_range_power_color(light_range, light_power, light_color)
	set_light_on(TRUE)
	bound_width = 96
	bound_height = 96
	return INITIALIZE_HINT_NORMAL

/obj/structure/shipping_container_old
	name = "freight container"
	desc = "A hulking industrial shipping container, bound for who knows where."
	icon = 'icons/obj/structure/industrial/shipping_containers_old.dmi'
	icon_state = "blue1"
	anchored = TRUE
	density = TRUE
	layer = ABOVE_HUMAN_LAYER

/obj/structure/shipping_container_old/Initialize()
	. = ..()
	AddComponent(/datum/component/large_transparency)

/obj/effect/overlay/container_logo
	name = "Hephaestus Industries emblem"
	icon = 'icons/obj/structure/industrial/shipping_containers_old.dmi'
	icon_state = "heph1"
	layer = ABOVE_HUMAN_LAYER + 0.01

/obj/effect/overlay/container_logo/einstein
	name = "Einstein Engines emblem"
	icon_state = "ee1"

/obj/effect/overlay/container_logo/zenghu
	name = "Zeng-Hu Pharmaceuticals emblem"
	icon_state = "zeng1"

//Special railings for urban environments. These have almost no reason to be seen anywhere else so they exclude all of the complexities of normal railings
/obj/structure/rod_railing
	name = "rod railing"
	desc = "A flimsy rod railing bound together by screws and prayers."
	icon = 'icons/obj/structure/urban/blockers.dmi'
	icon_state = "rod_railing"
	density = TRUE
	anchored = TRUE
	pass_flags_self = PASSSTRUCTURE | LETPASSTHROW
	climbable = TRUE

/obj/structure/rod_railing/Initialize()
	. = ..()
	if(dir != NORTH)
		layer = ABOVE_ABOVE_HUMAN_LAYER

/obj/structure/rod_railing/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(mover?.movement_type & PHASING)
		return TRUE
	if(istype(mover,/obj/projectile))
		return TRUE
	if(!istype(mover) || mover.pass_flags & PASSRAILING)
		return TRUE
	if(mover.throwing)
		return TRUE
	if(get_dir(loc, target) & dir) // since these are bitflags, we can do bitwise &
		return !density
	return TRUE

/obj/structure/rod_railing/CheckExit(var/atom/movable/O, var/turf/target)
	if(istype(O) && CanPass(O, target))
		return TRUE
	if(get_dir(O.loc, target) & dir)
		if(!density)
			return TRUE
		return FALSE
	return TRUE

/obj/structure/rod_railing/bar
	layer = ABOVE_ABOVE_HUMAN_LAYER

// ---------- Jail bars & doors

/obj/structure/rod_railing/jailbar
	name = "bars"
	desc = "Sturdy bars of steel. One can hope not to end up at the wrong side of it."
	maxhealth = OBJECT_HEALTH_EXTREMELY_HIGH
	icon = 'icons/obj/structure/urban/jail_bars.dmi'
	icon_state = "bars"
	pass_flags_self = PASSGRILLE
	climbable = FALSE
	armor = list(
		MELEE = ARMOR_MELEE_RESISTANT,
		BULLET = ARMOR_BALLISTIC_SMALL,
		LASER = ARMOR_LASER_PISTOL
	)

/obj/structure/rod_railing/jailbar/bars_slot
	icon_state = "barsslot"

/obj/structure/machinery/door/urban/jail_door
	name = "barred door"
	desc = "A barred steel door, commonly known as a jail door."
	icon = 'icons/obj/structure/urban/jail_bars.dmi'
	icon_state = "door_closed"
	base_icon = "door"
	opacity = FALSE
	glass = TRUE
	pass_flags = PASSGRILLE
	pixel_x = 0
	pixel_y = 0
	maxhealth = OBJECT_HEALTH_EXTREMELY_HIGH
	open_sound = 'sound/machines/barred_door_openclose.ogg'
	close_sound = 'sound/machines/barred_door_openclose.ogg'

/obj/structure/machinery/door/urban/jail_door/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(mover?.movement_type & PHASING)
		return TRUE
	var/movingdir = get_dir(loc,target)
	if(movingdir == 0)
		movingdir = get_dir(loc,mover)
	if(movingdir & dir)
		if(air_group)
			return FALSE
		return !density
	else
		return TRUE

/obj/structure/machinery/door/urban/jail_door/CheckExit(atom/movable/mover as mob|obj, turf/target as turf)
	if(istype(mover) && mover.pass_flags & PASSGRILLE)
		return TRUE
	if(get_dir(loc, target) == dir)
		return !density
	else
		return TRUE

// rusted variant
/obj/structure/rod_railing/jailbar/rusted
	name = "rusted bars"
	maxhealth = OBJECT_HEALTH_HIGH
	icon_state = "bars_rust"

/obj/structure/rod_railing/jailbar/rusted/bars_slot
	icon_state = "barsslot_rust"

/obj/structure/machinery/door/urban/jail_door/rusted
	name = "rusted barred door"
	icon_state = "door_rust_closed"
	base_icon = "door_rust"
	maxhealth = OBJECT_HEALTH_HIGH

/obj/structure/dam
	name = "concrete dam"
	desc = "A hulking mass of concrete meant to hold in a large reservoir of water from passing downwards."
	icon = 'icons/obj/structure/urban/blockers.dmi'
	icon_state = "dam1"
	density = TRUE
	anchored = TRUE
	pass_flags_self = PASSSTRUCTURE | LETPASSTHROW

/obj/structure/road_barrier
	name = "roadway barrier"
	desc = "A set of expendable plates meant to deflect the impact of vehicles, lest they intend to go into more dangerous areas off the road."
	icon = 'icons/obj/structure/urban/road_edges.dmi'
	icon_state = "guard"
	density = TRUE
	pass_flags_self = PASSSTRUCTURE | LETPASSTHROW
	climbable = TRUE
	anchored = TRUE

//smoothing these things would suck so here you go. i have no idea why you would want these buildable. map them manually
/obj/structure/road_barrier/bot_in
	icon_state = "guard_bot_in"

/obj/structure/road_barrier/top_in
	icon_state = "guard_top_in"

/obj/structure/road_barrier/bot_end
	icon_state = "guard_bot_end"

/obj/structure/road_barrier/top_end
	icon_state = "guard_top_end"

/obj/structure/road_barrier/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(mover?.movement_type & PHASING)
		return TRUE
	if(istype(mover,/obj/projectile))
		return TRUE
	if(!istype(mover) || mover.pass_flags & PASSRAILING)
		return TRUE
	if(mover.throwing)
		return TRUE
	if(get_dir(loc, target) == dir)
		return !density
	return TRUE

/obj/structure/road_barrier/CheckExit(var/atom/movable/O, var/turf/target)
	if(istype(O) && CanPass(O, target))
		return TRUE
	if(get_dir(O.loc, target) == dir)
		if(!density)
			return TRUE
		return FALSE
	return TRUE

/obj/structure/bunk_bed
	name = "bunk bed"
	desc = "A space-saving solution for living space problems. A symbol of roommate concept."
	icon = 'icons/obj/structure/urban/bunk_beds.dmi'
	icon_state = "zbunkbed"
	density = TRUE
	anchored = TRUE

/obj/structure/bunk_bed/blue
	icon_state = "zbunkbed2"

/obj/structure/bunk_bed/green
	icon_state = "zbunkbed3"

/obj/structure/bunk_bed/black
	icon_state = "zbunkbed4"

/obj/structure/bunk_bed/prison
	icon_state = "prisonbed"

/obj/structure/chainlink_fence
	name = "chainlink industrial fencing"
	desc = "A tall, imposing metal fence. Not to be confused with the slightly more popular Chainlink of recent years."
	icon = 'icons/obj/structure/industrial/fencing_tall.dmi'
	density = TRUE
	icon_state = "fence"
	color = null
	anchored = TRUE
	can_be_unanchored = FALSE
	atom_flags = ATOM_FLAG_CHECKS_BORDER
	layer = ABOVE_HUMAN_LAYER //The sprite will be in front of players when positioned correctly.

/obj/structure/chainlink_fence/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)//So bullets will fly over and stuff.
	if(mover?.movement_type & PHASING)
		return TRUE
	if(istype(mover, /obj/projectile))
		if(isliving(mover))
			return FALSE
		return prob(35)
	if(!istype(mover) || mover.pass_flags & PASSGRILLE)
		return TRUE
	if(get_dir(loc, target) == dir)
		return !density
	return TRUE

/obj/structure/chainlink_fence/CheckExit(var/atom/movable/O, var/turf/target)
	if(istype(O) && CanPass(O, target))
		return TRUE
	if(get_dir(O.loc, target) == dir)
		if(!density)
			return TRUE
		return FALSE
	return TRUE

/obj/structure/chainlink_fence/deployable
	name = "portable chainlink fencing"
	desc = "A tall section of chainlink fencing held upright by lightweight support posts."
	climbable = FALSE

/obj/structure/chainlink_fence/deployable/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "It can be cut down with <b>wirecutters</b>, though doing so will take some time."

/obj/structure/chainlink_fence/deployable/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WIRECUTTER)
		user.visible_message(
			SPAN_NOTICE("[user] starts cutting down [src]."),
			SPAN_NOTICE("You start cutting down [src].")
		)
		if(attacking_item.use_tool(src, user, 7 SECONDS, volume = 40))
			if(QDELETED(src))
				return
			user.visible_message(
				SPAN_NOTICE("[user] cuts down and rolls up [src]."),
				SPAN_NOTICE("You cut down and roll up [src].")
			)
			new /obj/item/stack/chainlink_fence(get_turf(src))
			qdel(src)
		return
	return ..()

/obj/structure/rope_railing
	name = "wooden rope"
	desc = "A simple rope tied off to protect against careless trespass."
	icon = 'icons/obj/structure/urban/wood.dmi'
	icon_state = "rope-railing"
	density = TRUE
	color = null
	anchored = TRUE
	can_be_unanchored = FALSE

/obj/structure/rope_railing/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(mover?.movement_type & PHASING)
		return TRUE
	if(istype(mover,/obj/projectile))
		return TRUE
	if(!istype(mover) || mover.pass_flags & PASSRAILING)
		return TRUE
	if(mover.throwing)
		return TRUE
	if(get_dir(loc, target) == dir)
		return !density
	return TRUE

/obj/structure/rope_railing/CheckExit(var/atom/movable/O, var/turf/target)
	if(istype(O) && CanPass(O, target))
		return TRUE
	if(get_dir(O.loc, target) == dir)
		if(!density)
			return TRUE
		return FALSE
	return TRUE

/obj/structure/rope_post
	name = "wooden rope post"
	desc = "A simple pole driven into something, for tying ropes onto."
	icon = 'icons/obj/structure/urban/wood.dmi'
	icon_state = "post"
	density = FALSE
	anchored = TRUE

/obj/structure/statue
	name = "statue of Neopolymus"
	desc = "A statue of Neopolymus, an IPC brought to fame in Tau Ceti as the first to be held to trial for the murder of a Human. A heated debate continues today as to the validity and bias of the court as the positronic ultimately met a memory wipe, followed by deconstruction."
	icon = 'icons/obj/structure/urban/statues.dmi'
	icon_state = "neopolymus"
	density = TRUE
	anchored = TRUE

/obj/structure/statue/buddha
	name = "buddha statue"
	desc = "A bronze statue of the Amitabha Buddha, the Buddha of Limitless Light."
	icon_state = "buddha"

/obj/structure/statue/gusoku
	name = "gusoku"
	desc = "A set of armor modelled after historical designs. Pieces replicating ancient artifacts are common on Konyang and viewed as favored pieces of art."
	icon_state = "gusoku"

/obj/structure/statue/aec/small
	name = "\improper AEC memorial statue"
	desc = "A bronze statue of the Amitabha Buddha, the Buddha of Limitless Light."
	icon_state = "aec_small"

/obj/structure/statue/aec/large
	name = "\improper AEC memorial statue"
	desc = "A towering memorial to all the fatalities incurred over the AEC's operations. Beneath the towering ranger in bronze, a plaque reads:<br>\
			<b>FOR ALL HEROES FALLEN;</b><br>\
			<b>INTREPID AND PIOUS,</b><br>\
			<b>IN THAT HOLIEST OF MISSIONS:</b><br>\
			<b>THE SEARCH OF LIGHT IN DARKNESS.</b><br>\
			The list of names below is terribly long, the font so small as to be barely readable at all."
	icon = 'icons/obj/structure/urban/assunzione_96x160.dmi'
	icon_state = "aec_large"
	layer = 5.16 // in the biz, we call this the above above ABOVE human layer
	pixel_x = -32
	pixel_y = -32
	light_range = 3.8
	light_power = 0.7
	light_color = LIGHT_COLOR_VIOLET

/obj/structure/statue/aec/large/Initialize()
	. = ..()
	AddComponent(/datum/component/large_transparency)
	AddOverlays(emissive_appearance(icon, "[icon_state]-em", src, alpha = src.alpha))
	set_light_range_power_color(light_range, light_power, light_color)
	set_light_on(TRUE)
	bound_width = 32
	bound_height = 64
	return INITIALIZE_HINT_NORMAL

/obj/structure/sign/urban
	name = "exit sign"
	desc = "A sign indicating where you should probably go in a hurry."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "exit"
	layer = ABOVE_HUMAN_LAYER

/obj/structure/sign/billboard
	name = "commercial billboard"
	desc = "A large and typically roadside billboard rented out for advertisement space."
	icon = 'icons/obj/structure/urban/billboard.dmi'
	icon_state = "board-l"
	density = TRUE
	layer = ABOVE_HUMAN_LAYER

/obj/structure/sign/billboard/Initialize()
	. = ..()
	AddComponent(/datum/component/large_transparency)

/obj/structure/sign/billboard/nolegs
	name = "commercial billboard"
	desc = "A large billboard rented out for advertisement space."
	icon = 'icons/obj/structure/urban/billboard.dmi'
	icon_state = "board_nolegs-l"
	density = TRUE
	layer = ABOVE_HUMAN_LAYER

/obj/structure/sign/billboard/advert
	name = "billboard advertisement"
	desc = null
	icon_state = "sign"
	density = TRUE
	/**
	 * Billboard adverts have icon_states named for whether they're generic or location-specific. These variable records the # of a given type for the purpose of populating appropriate adverts.
	 * When new adverts are added to a pool, or a new pool is added, the XYZ_adverts variables should be updated so that billboards at a given location populate their adverts randomly.
	 */
	var/list/advert_pool = list()
	var/generic_adverts = 8
	var/konyang_adverts = 11
	var/assunzione_adverts = 3

/obj/structure/sign/billboard/advert/random/generic/Initialize(mapload)
	. = ..()
	ClearOverlays()
	for(var/x = 1 to generic_adverts)
		advert_pool += "sign_generic[x]"
	icon_state = pick(advert_pool)
	return

/obj/structure/sign/billboard/advert/random/konyang/Initialize(mapload)
	. = ..()
	ClearOverlays()
	for(var/x = 1 to generic_adverts)
		advert_pool += "sign_generic[x]"
	for(var/y = 1 to konyang_adverts)
		advert_pool += "sign_konyang[y]"
	icon_state = pick(advert_pool)
	return

/obj/structure/sign/billboard/advert/random/assunzione/Initialize(mapload)
	. = ..()
	ClearOverlays()
	for(var/x = 1 to generic_adverts)
		advert_pool += "sign_generic[x]"
	for(var/y = 1 to assunzione_adverts)
		advert_pool += "sign_assunzione[y]"
	icon_state = pick(advert_pool)
	return

/obj/structure/sign/urban/drive_thru
	name = "drive thru sign"
	desc = "A drive-thru sign."
	icon = 'icons/obj/structure/urban/restaurant.dmi'
	icon_state = "drivethru"
	density = 1

/obj/structure/sign/urban/restroom
	name = "restroom sign"
	desc = "A sign indicating where you can find a restroom."
	icon_state = "restroom"

/obj/structure/sign/urban/staff
	name = "staff only sign"
	desc = "A sign that warns of this entry being barred to the public."
	icon_state = "staff"

/obj/structure/restaurant_menu
	name = "restaurant menu"
	desc = "A sign displaying a variety of delectable meals."
	icon = 'icons/obj/structure/urban/restaurant.dmi'
	icon_state = "menu_off"
	density = 1
	light_color = LIGHT_COLOR_CYAN
	light_range = 1.8
	var/menu_text = ""
	/// Whether or not the menu text can be updated.
	var/static_menu = FALSE

/obj/structure/restaurant_menu/attack_hand(mob/user)
	. = ..()
	if(static_menu)
		to_chat(user, SPAN_WARNING("This menu sign's text is not configurable."))
	var/new_text = sanitize(tgui_input_text(user, "Enter new text for the hologram to display.", "Hologram Display", html2pencode(menu_text, TRUE), multiline = TRUE, encode = FALSE, preview_context = get_pencode_preview_context(FALSE, TRUE, TRUE, FALSE, MAX_MESSAGE_LEN)))
	if(!isnull(new_text))
		menu_text = pencode2html(new_text)
		update_icon()

/obj/structure/restaurant_menu/attackby(obj/item/attacking_item, mob/user)
	if(static_menu)
		to_chat(user, SPAN_WARNING("This menu sign's text is not configurable."))
		return ..()
	if(istype(attacking_item, /obj/item/paper))
		var/obj/item/paper/P = attacking_item
		to_chat(user, SPAN_NOTICE("You scan \the [attacking_item.name] into \the [name]."))
		menu_text = P.info
		menu_text = replacetext(menu_text, "color=black>", "color=white>")
		icon_state = "menu_active"
		update_icon()
		return TRUE
	return ..()

/obj/structure/restaurant_menu/stafylia
	name = "\improper Stafýlia menu"
	icon_state = "menu_gyro"
	desc = "Welcome to Stafýlia! The real taste of Assunzione!\
	<br><br>\
	<br><b>Mains</b>\
	<br>Signature Stafýlia Gyro - 6电\
	<br>Doner Kebab - 6电\
	<br>Falafel Pita - 6电\
	<br><br>\
	<br><b>Sides</b>\
	<br>Salad - 3电\
	<br>Fries - 3电\
	<br>Chocolate Pita - 4电\
	<br><br>\
	<br><b>Drinks</b>\
	<br>Drosiá Grape - 2电\
	<br>Drosiá Cherry - 2电\
	<br>Comet Cola - 2电\
	<br>Xanu Rush - 2电\
	<br><br>\
	<br>Get the Stafýlia meal combo! Your choice of main, side and drink for only 9.50电!"
	static_menu = TRUE

/obj/structure/sign/urban/konyang
	name = "convenience store sign"
	desc = "A sign labeling the structure as a 24-7 MINI MART. Convenient!"
	icon = 'icons/obj/structure/urban/konyang_signs.dmi'
	icon_state = "shop_sign"

/obj/structure/sign/urban/konyang/police
	name = "police station sign"
	desc = "A sign labeling the structure as a Konyang police department building."
	icon_state = "police_sign"

/obj/structure/sign/urban/konyang/robotics
	name = "robotics clinic sign"
	desc = "A sign labeling the structure as a robotics and clinical support building."
	icon_state = "krc_sign"

/obj/structure/sign/urban/konyang/bar
	name = "club and bar sign"
	desc = "A sign labeling the structure as the Resting Tiger nightclub and bar."
	icon_state = "bar_sign"

/obj/structure/sign/urban/konyang/arcade
	name = "arcade sign"
	desc = "A sign labeling the structure as a very cool arcade."
	icon_state = "arcade_sign"

/obj/structure/sign/urban/konyang/pharmacy
	name = "pharmacy sign"
	desc = "A sign labeling the structure as a Konyang health and supply pharmacy."
	icon_state = "pharmacy_sign"

/obj/structure/sign/urban/assunzione
	name = "convenience store sign"
	desc = "A sign labeling the structure as a 24-7 MINI MART. Convenient!"
	icon = 'icons/obj/structure/urban/assunzione_signs.dmi'
	icon_state = "shop_sign"

/obj/structure/sign/urban/assunzione/police
	name = "police station sign"
	desc = "A sign labeling the structure as an Volturno Spaceport security facility; while the spaceport is administered by the government of Triesto, internal security is Zeng-Hu corporate."
	icon_state = "police_sign"

/obj/structure/sign/urban/assunzione/pharmacy
	name = "pharmacy & clinic sign"
	desc = "A sign labeling the structure as a Zeng-Hu pharmaceutical distributor and medical clinic."
	icon_state = "pharmacy_sign"

/obj/structure/sign/urban/nanotrasen_pharmacy
	name = "pharmacy sign"
	desc = "A sign labeling the structure as a NanoTrasen medicine distributor."
	icon = 'icons/obj/structure/urban/assunzione_signs.dmi'
	icon_state = "nt_pharmacy_sign"

/obj/structure/window/urban
	icon = 'icons/obj/structure/urban/windows_tall.dmi'
	icon_state = "wood"
	basestate = "wood"
	maxhealth = OBJECT_HEALTH_VERY_LOW
	alpha = 255

/obj/structure/window/urban/framed
	icon_state = "wood_framed"
	basestate = "wood_framed"

/obj/structure/window/urban/external
	icon = 'icons/obj/structure/urban/building_external.dmi'
	icon_state = "window_half"
	basestate = "window_half"

/obj/structure/window/urban/full
	icon = 'icons/obj/structure/urban/building_external.dmi'
	icon_state = "window_full"
	basestate = "window_full"

/obj/structure/window_frame/urban
	name = "window frame"
	desc = "A window frame."
	icon = 'icons/obj/structure/urban/building_external.dmi'
	icon_state = "frame_half"
	//basestate = "frame_half"
	color = COLOR_GUNMETAL
	smoothing_flags = null

/obj/structure/window_frame/urban/full
	name = "window frame"
	desc = "A window frame."
	icon = 'icons/obj/structure/urban/building_external.dmi'
	icon_state = "frame_full"
	//basestate = "frame_full"
	color = COLOR_WHITE

/obj/structure/window_frame/urban/red
	color = COLOR_PALE_RED_GRAY

/obj/structure/window_frame/urban/blue
	color = COLOR_COMMAND_BLUE

/obj/structure/blocker/exterior_wall//for planting against urban structure sprites to resemble buildings better. Should be manually mapped over wall types.
	name = "tall building wall"
	desc = "The exterior of a large building."
	color = COLOR_GUNMETAL
	icon = 'icons/obj/structure/urban/building_external.dmi'
	icon_state = "wall_half"
	//basestate = "wall_half"
	maxhealth = OBJECT_HEALTH_HIGH
	layer = ABOVE_HUMAN_LAYER

/obj/structure/blocker/exterior_wall/red
	color = COLOR_PALE_RED_GRAY

/obj/structure/blocker/exterior_wall/blue
	color = COLOR_COMMAND_BLUE

/obj/structure/cash_register
	name = "cash register machine"
	desc = "A retail nightmare object."
	icon = 'icons/obj/structure/urban/infrastructure.dmi'
	icon_state = "cashier"
	layer = 2.99
	density = 0
	anchored = 0
	var/storage_type = /obj/item/storage/toolbox/cash_register_storage
	var/obj/item/storage/storage_compartment

/obj/structure/cash_register/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Drag this onto yourself to open the cash compartment."

/obj/structure/cash_register/Initialize(mapload)
	. = ..()
	if(storage_type)
		storage_compartment = new storage_type(src)

/obj/structure/cash_register/Destroy()
	QDEL_NULL(storage_compartment)
	return ..()

/obj/item/storage/toolbox/cash_register_storage
	name = "cash compartment"

/obj/structure/cash_register/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	if(user == over && ishuman(over) && storage_compartment)
		var/mob/living/carbon/human/H = over
		storage_compartment.open(H)

/**
 * # Urban doors
 *
 * Your average house door, gets locked and unlocked by a [/obj/item/key/door_key] and can optionally support IDs too
 *
 * Once unlocked with a key, it basically becomes a free access door, until locked back with a key
 *
 * Use `req_one_access` and `req_access`, like normal doors, to control which keys can unlock the door
 * Set `support_ids` to TRUE to also use the IDs logic
 *
 * If `support_ids` is TRUE and a door is opened using an ID, it will not become a public door
 */
/obj/structure/machinery/door/urban
	name = "wooden panel door"
	desc = "A delicate wooden door with a pristine bronze knob."
	icon = 'icons/obj/structure/urban/unique_simple_doors.dmi'
	icon_state = "wood_closed"
	pixel_x = -16
	pixel_y = -16

	autoclose = FALSE

	var/base_icon = "wood"

	/// Boolean, if the door also supports normal ID openings (read the ID access), or it's key only
	var/support_ids = FALSE
	/// Stores the previous list of req_one_access, that gets readded when the door is locked with the key
	var/list/previous_req_one_access = list()
	/// Stores the previous list of req_access, that gets readded when the door is locked with the key
	var/list/previous_req_access = list()
	/// Whether the door has an animated sprite or not.
	var/has_open_close_animation = TRUE
	/// Sound to play when the door is opened.
	var/open_sound = 'sound/machines/simple_door_opening.ogg'
	/// Sound to play when the door is closed
	var/close_sound = 'sound/machines/simple_door_closing.ogg'
	/// Sound to play when the door is locked and couldn't be opened.
	var/rattle_sound = 'sound/machines/simple_door_stuck.ogg'
	var/unlocking_sound = 'sound/machines/simple_door_lock_unlock.ogg'

/obj/structure/machinery/door/urban/update_icon()
	if(density)
		icon_state = "[base_icon]_closed"
	else
		icon_state = "[base_icon]_open"
	return

/obj/structure/machinery/door/urban/do_animate(animation)
	switch(animation)
		if("opening")

			//Don't play the animation if it's already open
			if(!src.density)
				return

			if(has_open_close_animation)
				if(p_open)
					flick("[base_icon]c0", src)
				else
					flick("[base_icon]c0", src)

			if(open_sound)
				playsound(src.loc, open_sound, 50, FALSE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)

		if("closing")

			//Don't play the animation if it's already closed
			if(src.density)
				return

			if(has_open_close_animation)
				if(p_open)
					flick("[base_icon]c1", src)
				else
					flick("[base_icon]c1", src)

			if(close_sound)
				playsound(src.loc, close_sound, 50, FALSE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)

		if("deny")
			if(rattle_sound)
				playsound(src.loc, rattle_sound, 50, FALSE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
			balloon_alert_to_hearers("*rattles*")
			shake_animation(1)

	return

/obj/structure/machinery/door/urban/attackby(obj/item/attacking_item, mob/user)

	if(istype(attacking_item, /obj/item/key/door_key))

		if(!density) // door needs to be closed before it can be locked
			close()
			return

		if(check_access(attacking_item))
			if(!(length(previous_req_one_access) || length(previous_req_access)))

				//Only say that it's unlocked if there actually was an access list that did the locking
				if(length(src.req_one_access) || length(src.req_access))
					balloon_alert_to_viewers("*unlocks*")
					to_chat(user, SPAN_NOTICE("You unlock \the [src]."))

				playsound(src.loc, unlocking_sound, 60, TRUE, extrarange = SILENCED_SOUND_EXTRARANGE)

				//Save the list of accesses and empty them up
				if(length(src.req_one_access))
					previous_req_one_access = src.req_one_access.Copy()
					src.req_one_access = list()

				if(length(src.req_access))
					previous_req_access = src.req_access.Copy()
					src.req_access = list()

			else

				//Only say that it's locked if there actually is an access list that does the locking
				if(length(previous_req_one_access) || length(previous_req_access))
					balloon_alert_to_viewers("*locks*")
					to_chat(user, SPAN_NOTICE("You lock \the [src]."))

				playsound(src.loc, unlocking_sound, 30, TRUE, extrarange = SILENCED_SOUND_EXTRARANGE)

				//Readd the list of accesses, and empty up the previous access lists
				if(length(previous_req_one_access))
					src.req_one_access = previous_req_one_access.Copy()
					previous_req_one_access = list()

				if(length(previous_req_access))
					src.req_access = previous_req_access.Copy()
					previous_req_access = list()

		else
			balloon_alert_to_hearers("*rattles*")
			if(rattle_sound)
				playsound(src.loc, rattle_sound, 50, FALSE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)

	//Check with our parent, in case it's not a key
	else

		. = ..()

/obj/structure/machinery/door/urban/allowed(mob/M)
	var/parent_allowed = ..()

	//If we support IDs, or we are a public door, return the result of the parent, otherwise we're locked
	if(support_ids || !(length(src.req_one_access) || length(src.req_access)))
		return parent_allowed
	else
		return FALSE //Keys only

/obj/structure/machinery/door/urban/on_death()
	visible_message(SPAN_WARNING("[src] breaks!"), visible_message_flags = LOCAL_MESSAGE)
	qdel(src)

// ---------- Urban door subtypes

/obj/structure/machinery/door/urban/metal
	name = "metal door"
	desc = "A metal, blue door. Keeps the street away."
	icon_state = "metal_closed"
	base_icon = "metal"
	pixel_y = -8
	open_layer = BASE_ABOVE_OBJ_LAYER
	has_open_close_animation = FALSE

/obj/structure/machinery/door/urban/metal_alt
	name = "metal door"
	desc = "A metal, blue door. Keeps the street away."
	icon_state = "metal_alt_closed"
	base_icon = "metal_alt"
	pixel_y = -8
	open_layer = BASE_ABOVE_OBJ_LAYER
	has_open_close_animation = FALSE

/obj/structure/machinery/door/urban/metal_red
	name = "metal door"
	desc = "A metal, red door. Keeps the street away."
	icon_state = "metal_red_closed"
	base_icon = "metal_red"
	pixel_y = -8
	open_layer = BASE_ABOVE_OBJ_LAYER
	has_open_close_animation = FALSE

/obj/structure/machinery/door/urban/metal_bar
	name = "metal door"
	desc = "A metal barred door."
	icon_state = "metal_bar_closed"
	base_icon = "metal_bar"
	pixel_y = -8
	open_layer = BASE_ABOVE_OBJ_LAYER
	glass = TRUE
	opacity = FALSE
	has_open_close_animation = FALSE

/obj/structure/machinery/door/urban/metal_grate
	name = "metal door"
	desc = "A metal door with grate."
	icon_state = "metal_grate_closed"
	base_icon = "metal_grate"
	pixel_y = -8
	open_layer = BASE_ABOVE_OBJ_LAYER
	glass = TRUE
	opacity = FALSE
	has_open_close_animation = FALSE

// ---------- Sliding door

/obj/structure/machinery/door/urban/glass_sliding
	name = "sliding glass door"
	desc = "An electronic sliding glass door, often seen in cities."
	icon_state = "glass_sliding_closed"
	base_icon = "glass_sliding"
	autoclose = TRUE
	support_ids = TRUE
	glass = TRUE
	opacity = FALSE //otherwise it is opaque until opened/closed for the first time.
	open_sound = 'sound/machines/windowdoor.ogg'
	close_sound = 'sound/machines/windowdoor.ogg'
	rattle_sound = null

/obj/structure/machinery/door/urban/glass_sliding/double //use north state for left side and south state for right side
	icon_state = "double_glass_sliding_closed"
	base_icon = "double_glass_sliding"

/**
 * # Door keys
 *
 * A key that opens a door, you probably use this everyday
 *
 * Locks and unlocks doors of type [/obj/structure/machinery/door/urban]
 *
 * Set in `access_list` a list of IDs that the key has, which in turn determine which doors it can open, based on
 * `req_one_access` and `req_access` logic
 */
/obj/item/key/door_key
	name = "Door key"
	desc = "A key that unlocks a door."

	///A list of IDs that the key can lock/unlock
	var/list/access_list = list()

/**
 * Initializes a door_key
 *
 * * accesses - A list with accesses that the key has, or null if defined in either the map, public access door or other means
 */
/obj/item/key/door_key/Initialize(var/mapload, var/list/accesses)
	SHOULD_CALL_PARENT(TRUE)

	. = ..()

	if(accesses)
		if(islist(access_list))
			src.access_list = accesses.Copy()

		else
			crash_with("Someone is trying to initialize a door_key without a list or null!")


/obj/item/key/door_key/GetAccess()
	return access_list

// Overhead structural arches. Cool as hell.
ABSTRACT_TYPE(/obj/structure/arch)
	icon = 'icons/obj/structure/urban/arches.dmi'
	icon_state = "gothic_arch_single"
	layer = ABOVE_ABOVE_HUMAN_LAYER
	name = "arch"
	anchored = TRUE

/obj/structure/arch/Initialize()
	. = ..()
	AddComponent(/datum/component/large_transparency, 0, 0, 0, 0)

// East/west arch pieces
/obj/structure/arch/gothic/eastwest/_single
	dir = 4
/obj/structure/arch/gothic/eastwest/left
	icon_state = "gothic_arch_end"
	dir = 4
/obj/structure/arch/gothic/eastwest/middle
	icon_state = "gothic_arch_middle"
	dir = 4
/obj/structure/arch/gothic/eastwest/right
	icon_state = "gothic_arch_end"
	dir = 8

// North/south arch pieces
/obj/structure/arch/gothic/northsouth/_single
/obj/structure/arch/gothic/northsouth/upper
	icon_state = "gothic_arch_end"
/obj/structure/arch/gothic/northsouth/center
	icon_state = "gothic_arch_middle"
/obj/structure/arch/gothic/northsouth/lower
	icon_state = "gothic_arch_end"
	dir = 1

// ---------- Quay walls
/obj/structure/quay_wall
	name = "quay wall"
	icon = 'icons/obj/structure/urban/rampart.dmi'
	icon_state = "center"
	anchored = TRUE
	density = TRUE
	bound_height = 64

/obj/structure/quay_wall/center_side
	icon_state = "center-side"

/obj/structure/quay_wall/corner
	icon_state = "corner"

/obj/structure/quay_wall/inner_corner
	icon_state = "inner-corner"

/obj/structure/quay_wall/side
	icon_state = "side"
	bound_height = 32

/obj/structure/quay_wall/edge
	icon_state = "edge"
	bound_height = 32

// ---------- Trashbin
/obj/structure/trashbin
	name = "trashbin"
	desc = "It's a trashbin, where the trash goes."
	icon = 'icons/obj/structure/urban/urban_props.dmi'
	icon_state = "trashbin"
	anchored = TRUE

/obj/structure/trashbin/trashed
	name = "damaged trashbin"
	desc = "It's a trashed trashbin, poetic irony."
	icon_state = "trashbin-1"

/obj/structure/trashbin/trashed/Initialize()
	. = ..()
	icon_state = "trashbin-[rand(1, 3)]"

// ---------- Trashbags
/obj/structure/trashbags
	name = "pile of trash"
	icon = 'icons/obj/structure/urban/urban_props.dmi'
	icon_state = "trashbags_1"
	anchored = TRUE

/obj/structure/trashbags/Initialize()
	. = ..()
	icon_state = "trashbags_[rand(1, 6)]"
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
	)

	AddElement(/datum/element/connect_loc, loc_connections)

/obj/structure/trashbags/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER

	if(istype(arrived, /mob/living))
		var/mob/living/L = arrived
		to_chat(L, SPAN_NOTICE("You stumble through \the [src] really quite loudly."))
		playsound(loc, 'sound/effects/plantshake.ogg', 20, TRUE)
		shake_animation(4)

// ---------- Pile of papers
/obj/structure/paper_pile
	name = "pile of papers"
	icon = 'icons/obj/structure/urban/urban_props.dmi'
	icon_state = "scattered_papers"
	anchored = TRUE
	layer = ABOVE_CATWALK_LAYER

/obj/structure/paper_pile/random
	icon_state = "papers_1"

/obj/structure/paper_pile/random/Initialize()
	. = ..()
	icon_state = "papers_[rand(1, 3)]"
	dir = pick(GLOB.cardinals)

// ---------- Fire barrel
/obj/structure/fire_barrel
	name = "fire barrel"
	desc = "A barrel tucked with firewood, primary sign of poverty."
	icon = 'icons/obj/structure/urban/fires.dmi'
	icon_state = "fire_barrel"
	anchored = TRUE
	density = TRUE

/obj/structure/fire_barrel/lit
	icon_state = "fire_barrel_lit"
