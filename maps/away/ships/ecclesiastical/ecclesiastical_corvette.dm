/datum/map_template/ruin/away_site/ecclesiastical_corvette
	name = "Ecclesiastical Corvette"
	description = "A hivebot-hunting corvette originating under the Ecclesiastical Authority of Axiom."

	prefix = "ships/ecclesiastical/"
	suffix = "ecclesiastical_corvette.dmm"

	// These are conditional on Golden Deep (Arusha) and Konyang (Haneunim) tolerance of Axiomite gunships in their space.
	sectors = list(SECTOR_BADLANDS, SECTOR_ARUSHA, SECTOR_WEEPING_STARS, SECTOR_HANEUNIM, SECTOR_LIBERTYS_CRADLE,
		SECTOR_CRESCENT_EXPANSE_EAST, SECTOR_CRESCENT_EXPANSE_WEST)
	template_flags = TEMPLATE_FLAG_SPAWN_GUARANTEED
	spawn_weight = 1

	ship_cost = 1
	id = "ecclesiastical_corvette"
	shuttles_to_initialise = list(/datum/shuttle/autodock/overmap/ecclesiastical)

	unit_test_groups = list(3)

/singleton/submap_archetype/ecclesiastical_corvette
	map = "Ecclesiastical Corvette"
	descriptor = "A hivebot-hunting corvette originating under the Ecclesiastical Authority of Axiom."

/obj/effect/overmap/visitable/ship/ecclesiastical_corvette
	name = "Ecclesiastical Corvette"
	class = "EAV" // Ecclesiastical Authority Vessel
	desc = "The Corkfell-class Corvette - categorised internally as a Light Frigate - is the sole \
		vessel constructed wholly in the shipyards of Axiom by the Lodge of Temple Architect. \
		Unlike the Providence-class, which usually lacks warp or bluespace drives, the Corkfell-class \
		possesses a powerful warp drive resourced by Axiom's abundant Helium-3 reserves; it is usually \
		dispatched abroad as a hivebot hunter, cleansing the spur of the great threat one drone at a time, \
		although they are known also to investigate heretical activity, transport high church officials, and \
		seek sacred relics on occassion."
	icon_state = "himeo_patrol"
	moving_state = "himeo_patrol_moving"
	colors = list("#c83232", "#ce4d4d")
	max_speed = 1/(2 SECONDS)
	burn_delay = 1 SECONDS
	vessel_mass = 5000
	fore_dir = SOUTH
	vessel_size = SHIP_SIZE_SMALL
	designer = "Lodge of Temple Architect, Ecclesiastical Authority of Axiom"
	volume = "62 meters length, 29 meters beam/width, 12 meters vertical height"
	drive = "Moderately Powerful Warp Drive"
	weapons = "Dual ballistic gunnery pods."
	sizeclass = "Corkfell-class corvette"
	shiptype = "Military reconnaissance and hivebot hunting"
	initial_restricted_waypoints = list(
		"Ecclesiastical Skiff" = list("nav_hangar_eav")
	)

	initial_generic_waypoints = list(
		"ecclesiastical_nav1",
		"ecclesiastical_nav2",
		"ecclesiastical_nav3",
		"ecclesiastical_nav4",
		"ecclesiastical_dock1",
		"ecclesiastical_dock2",
		"ecclesiastical_dock3",
		"ecclesiastical_dock4",
		"ecclesiastical_dock5",
		"ecclesiastical_dock6"
	)

	invisible_until_ghostrole_spawn = TRUE

/obj/effect/overmap/visitable/ship/ecclesiastical_corvette/New()
	designation = "[pick("Will of Flock", "Clarifying Ascension", "Our Lady Corkfell", "Saintsvessel",
	"Against the Evil Night", "Ecclesiarch's Hand", "Shadow of the Apotheosis", "Truthful Oration",
	"Pursuit of Paradise", "Flare of Eternity", "Forward Forever", "Holy Sacrament", "Far From Home",
	"War Continues On", "Singular Conviction", "Eye of Axiom")]"
	..()
