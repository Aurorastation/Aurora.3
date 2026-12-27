// Public spark helpers retain their existing calling convention.
/proc/spark(atom/movable/loc, amount = 1, spread_dirs = GLOB.cardinals)
	new /datum/effect_system/sparks(get_turf(loc), TRUE, amount, spread_dirs)

/proc/bind_spark(atom/movable/loc, amount = 1, spread_dirs = GLOB.cardinals)
	var/datum/effect_system/sparks/emitter = new(loc, FALSE, amount, spread_dirs)
	emitter.bind(loc)
	return emitter

/proc/single_spark(turf/loc)
	spark(loc, spread_dirs = list())
