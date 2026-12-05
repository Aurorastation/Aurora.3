/datum/map_template/ruin/exoplanet/raskara_wreck
	name = "Ship Wreck"
	id = "raskara_wreck"
	description = "The wreck of a smuggler ship."

	template_flags = TEMPLATE_FLAG_NO_RUINS|TEMPLATE_FLAG_RUIN_STARTS_DISALLOWED
	sectors = list(SECTOR_SRANDMARR)

	prefix = "raskara/"
	suffix = "raskara_wreck.dmm"
	turfs_airless = TRUE

	unit_test_groups = list(1)
