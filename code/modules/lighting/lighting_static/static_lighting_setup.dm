/proc/create_all_lighting_objects()
	for(var/area/A as anything in GLOB.areas)
		if(!A.static_lighting)
			continue
		for(var/list/zlevel_turfs as anything in A.get_zlevel_turf_lists())
			SSlighting.setup_static_lighting_if_needed(zlevel_turfs)
			CHECK_TICK
		CHECK_TICK
