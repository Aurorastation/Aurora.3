/client/proc/MILLA_Tile_Info(turf/T as null|turf)
	set category = "Debug"
	if(T)
		var/datum/gas_mixture/mix = T.return_air()
		to_chat(mob, "[XGM_PRESSURE(mix)] kPa, [mix.temperature] K")
		for(var/g in mix.gas)
			to_chat(mob, "[g]: [mix.gas[g]] mol")

/client/proc/Test_MILLA_Connection(var/turf/simulated/T as turf)
	set category = "Debug"
	if(!istype(T))
		return

	var/direction_list = list(
		"North" = NORTH,
		"South" = SOUTH,
		"East" = EAST,
		"West" = WEST,
		"Up" = UP,
		"Down" = DOWN,
		"N/A" = null
	)
	var/direction = input("What direction do you wish to test?","Set direction") as null|anything in direction_list
	if(!direction)
		return

	if(direction == "N/A")
		if(!(T.blocks_air & AIR_BLOCKED) && T.milla_obstacle_conductivity(T) == 1)
			to_chat(mob, "The turf can pass air! :D")
		else
			to_chat(mob, "No air passage :x")
		return

	var/d = direction_list[direction]
	var/turf/other_turf = get_zstep(T, d)
	to_chat(mob, other_turf && SSair.milla_can_flow(T, other_turf, d) ? "Air can pass." : "Air is blocked.")

/client/proc/MILLA_Settings()
	set category = "Debug"

	GLOB.vsc.SetDefault(mob)
