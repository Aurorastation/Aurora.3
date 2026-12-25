/client/proc/clear_toxins()
	set category = "Special Verbs"
	set name = "Clear Toxin/Fire in Area"
	set desc = "Remove hotspots & fires from the connected part of your current area and reset the atmosphere to human-perfect gas mix, pressure, and temp."

	if (!check_rights(R_ADMIN) && !isstoryteller(usr))
		return

	if(!usr.loc) return

	var/turf/simulated/start = get_turf(usr)
	if(!istype(start) || (start.blocks_air & AIR_BLOCKED))
		return
	var/area/A = get_area(start)
	var/list/connected = list(start)
	var/list/visited = list()
	visited[start] = TRUE
	var/index = 1
	while(index <= length(connected))
		var/turf/simulated/T = connected[index++]
		for(var/d in GLOB.gzn_check)
			var/turf/N = get_zstep(T, d)
			if(istype(N, /turf/simulated) && N.loc == A && !visited[N] && SSair.milla_can_flow(T, N, d))
				visited[N] = TRUE
				connected += N
		var/datum/gas_mixture/environment = T.return_air()
		environment.gas = list(GAS_NITROGEN = 82.1472, GAS_OXYGEN = 21.8366)
		environment.temperature = 293.15
		environment.update_values()
		QDEL_NULL(T.hotspot)
		QDEL_NULL(T.turf_fire)
		CHECK_TICK
	log_and_message_admins("cleared air and fire in area [A].")
