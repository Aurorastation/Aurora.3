// Used for creating the exchange areas.
/area/turbolift
	name = "Turbolift"
	icon_state = "turbolift"
	base_turf = /turf/simulated/open
	requires_power = 0
	station_area = TRUE
	sound_environment = SOUND_AREA_SMALL_ENCLOSED
	ambience = list()
	forced_ambience = AMBIENCE_ELEVATOR

	var/lift_floor_label = null
	var/lift_floor_name = null
	var/lift_announce_str = "Ding!"
	var/arrival_sound = 'sound/machines/ding.ogg'
