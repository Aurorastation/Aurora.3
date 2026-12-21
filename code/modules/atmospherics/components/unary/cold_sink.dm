/obj/structure/machinery/atmospherics/unary/temperature/freezer
	name = "gas cooling system"
	desc = "Cools gas when connected to pipe network."
	icon = 'icons/obj/machinery/atmospherics/freezer.dmi'
	icon_state = "freezer"
	parts_power_mgmt = FALSE
	gas_temperature_display_max = T20C + 500
	gas_temperature_bad_top = T0C - 20
	gas_temperature_average_top = T0C - 20
	gas_temperature_average_bottom = T0C - 100

	/// Temperature of the heat reservoir the freezer transfers energy into.
	var/heatsink_temperature = T20C

	component_types = list(
		/obj/item/circuitboard/unary_atmos/cooler,
		/obj/item/stock_parts/matter_bin,
		/obj/item/stock_parts/capacitor = 2,
		/obj/item/stock_parts/manipulator,
		/obj/item/stack/cable_coil{amount = 2}
	)

/obj/structure/machinery/atmospherics/unary/temperature/freezer/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Cools down the gas of the pipe it is connected to. It uses massive amounts of electricity while on."

/obj/structure/machinery/atmospherics/unary/temperature/freezer/upgrade_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Upgraded <b>matter bins</b> will improve cooling efficiency and increase the volume of air it can cool at once."
	. += "Upgraded <b>capacitors</b> will increase maximum power setting."
	. += "Upgraded <b>manipulators</b> will improve cooling efficiency."

/obj/structure/machinery/atmospherics/unary/temperature/freezer/should_modify_gas()
	return air_contents.temperature > set_temperature

/obj/structure/machinery/atmospherics/unary/temperature/freezer/modify_gas(seconds_per_tick)
	var/heat_transfer = max(-air_contents.get_thermal_energy_change(set_temperature - 5), 0)

	//Assume the heat is being pumped into the hull which is fixed at heatsink_temperature
	//not /really/ proper thermodynamics but whatever
	var/cop = performance_multiplier * air_contents.temperature / heatsink_temperature	//heatpump coefficient of performance from thermodynamics -> power used = heat_transfer/cop
	heat_transfer = min(heat_transfer, cop * power_rating * seconds_per_tick)	//limit heat transfer by available power

	var/removed = -air_contents.add_thermal_energy(-heat_transfer)		//remove the heat
	if(debug)
		visible_message("[src]: Removed [removed] J.", visible_message_flags = LOCAL_MESSAGE)

//upgrading parts
/obj/structure/machinery/atmospherics/unary/temperature/freezer/RefreshParts()
	..()
	var/cap_rating = 0
	var/manip_rating = 0
	var/bin_rating = 0
	for(var/obj/item/stock_parts/P in component_parts)
		if(iscapacitor(P))
			cap_rating += P.rating
		else if(ismanipulator(P))
			manip_rating += P.rating
		else if(ismatterbin(P))
			bin_rating += P.rating

	power_rating = initial(power_rating) * cap_rating / 2			//more powerful
	heatsink_temperature = initial(heatsink_temperature) / ((manip_rating + bin_rating) / 2)	//more efficient
	air_contents.volume = max(initial(internal_volume) - 200, 0) + 200 * bin_rating
	set_power_level(power_setting)
