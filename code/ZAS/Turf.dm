/turf/simulated/var/open_directions

/turf/var/needs_air_update = 0
/turf/var/datum/gas_mixture/air

/turf/simulated/proc/update_graphic(list/graphic_add = null, list/graphic_remove = null)
	if(graphic_add && LAZYLEN(graphic_add))
		if(SSair.suppress_nonhorizon_temperature_graphics && !is_station_level(z))
			for(var/obj/gas_overlay/graphic in graphic_add)
				if(graphic.gas_id == GAS_HEAT || graphic.gas_id == GAS_COLD)
					continue
				add_vis_contents(graphic)
		else
			add_vis_contents(graphic_add)
	if(graphic_remove && LAZYLEN(graphic_remove))
		remove_vis_contents(graphic_remove)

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

/turf/simulated/return_air()
	if(!air)
		make_air()
	milla_watch_air(air)
	return air

/turf/simulated/proc/milla_watch_air(datum/gas_mixture/mix)
	if(air != mix)
		return
	if(SSair.milla_publishing && milla_epoch != SSair.milla_epoch)
		SSair.milla_pull(src)
	SSair.milla_watch(src)

/turf/proc/make_air()
	air = new/datum/gas_mixture
	air.temperature = temperature
	if(initial_gas)
		air.gas = initial_gas.Copy()
	air.update_values()
	if(istype(src, /turf/simulated))
		air.milla_turf = src
