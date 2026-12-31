/turf/simulated/var/open_directions

/turf/var/needs_air_update = 0
/turf/var/datum/gas_mixture/air

/turf/simulated/proc/update_graphic(list/graphic_add = null, list/graphic_remove = null)
	if(graphic_remove && LAZYLEN(graphic_remove))
		remove_vis_contents(get_offset_gas_graphics(graphic_remove))
	if(graphic_add && LAZYLEN(graphic_add))
		// Test the tile itself so a pane on one edge doesn't hide the entire room.
		if((blocks_air & AIR_BLOCKED) || milla_obstacle_conductivity(src) < 1)
			remove_vis_contents(get_offset_gas_graphics(graphic_add))
			return
		if(SSair.suppress_nonhorizon_temperature_graphics && !is_station_level(z))
			for(var/obj/gas_overlay/graphic in graphic_add)
				if(graphic.gas_id == GAS_HEAT || graphic.gas_id == GAS_COLD)
					continue
				add_vis_contents(graphic.get_offset_overlay(src))
		else
			add_vis_contents(get_offset_gas_graphics(graphic_add))

/turf/simulated/proc/get_offset_gas_graphics(list/graphics)
	var/list/offset_graphics = list()
	for(var/graphic in graphics)
		if(istype(graphic, /obj/gas_overlay))
			var/obj/gas_overlay/gas_overlay = graphic
			offset_graphics += gas_overlay.get_offset_overlay(src)
		else
			offset_graphics += graphic
	return offset_graphics

/turf/proc/update_air_properties()
	SSair.mark_for_update(src)

/turf/assume_air(datum/gas_mixture/giver) //use this for machines to adjust air
	return 0

/turf/proc/assume_gas(gasid, moles, temp = 0)
	return 0

/turf/return_air()
	//Create gas mixture to hold data for passing
	var/datum/gas_mixture/GM = new

	if(initial_gas)
		GM.gas = initial_gas.Copy()
	GM.temperature = temperature
	GM.update_values()

	return GM

/turf/remove_air(amount as num)
	var/datum/gas_mixture/GM = return_air()
	return GM.remove(amount)

/turf/simulated/assume_air(datum/gas_mixture/giver)
	var/datum/gas_mixture/my_air = return_air()
	my_air.merge(giver)

/turf/simulated/assume_gas(gasid, moles, temp = null)
	var/datum/gas_mixture/my_air = return_air()

	if(isnull(temp))
		my_air.adjust_gas(gasid, moles)
	else
		my_air.adjust_gas_temp(gasid, moles, temp)

	return 1

/atom/proc/return_air_for_machinery()
	return return_air()

/turf/simulated/return_air_for_machinery()
	SSair.milla_machine_reads[src] = TRUE
	return milla_read_air()

/// Non-turf containers retain their own breathing and pressure behavior.
/atom/proc/milla_read_air()
	return return_air()

/// Read pressure without materializing a persistent gas mixture for every mapped tile.
/turf/proc/milla_pressure()
	var/datum/gas_mixture/mixture = milla_read_air()
	return XGM_PRESSURE(mixture)

/turf/simulated/milla_pressure()
	if(air)
		return ..()
	if(milla_registered)
		var/response = SSair.milla_call("pressure", milla_key())
		if(response != "seed")
			return text2num(response)
	var/moles = 0
	for(var/gas_id in initial_gas)
		moles += initial_gas[gas_id]
	return moles * R_IDEAL_GAS_EQUATION * temperature / CELL_VOLUME

/turf/simulated/milla_read_air()
	if(!air)
		make_air()
	if(milla_epoch != SSair.milla_epoch)
		SSair.milla_pull(src)
	return air

/turf/simulated/return_air_for_internal_lifeform(mob/living/lifeform)
	// remove_volume/merge register the actual breath withdrawal and exhalation.
	return milla_read_air()

/turf/simulated/return_air()
	milla_read_air()
	SSair.milla_watch(src)
	return air

/turf/simulated/proc/milla_watch_air(datum/gas_mixture/mix)
	if(air == mix)
		milla_read_air()
		SSair.milla_watch(src)

/turf/proc/make_air()
	air = new/datum/gas_mixture
	air.temperature = temperature
	if(initial_gas)
		air.gas = initial_gas.Copy()
	air.update_values()
	if(istype(src, /turf/simulated))
		air.milla_turf = src
