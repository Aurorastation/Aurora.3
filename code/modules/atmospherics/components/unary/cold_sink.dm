/obj/structure/machinery/atmospherics/unary/temperature/freezer
	name = "gas cooling system"
	desc = "Cools gas when connected to pipe network."
	icon = 'icons/obj/machinery/atmospherics/freezer.dmi'
	icon_state = "freezer"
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
		/obj/item/stack/cable_coil{amount = 5}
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

/obj/structure/machinery/atmospherics/unary/temperature/freezer/AltClick(mob/user)
	var/tune_result = attempt_skill_tuning(user, ATMOSPHERICS_SYSTEMS_SKILL_COMPONENT, atmos_tuned, "calibrating the thermal exchangers of", "\the [src] for +20% cooling capacity")
	if(isnull(tune_result))
		return ..()
	if(tune_result && !atmos_tuned)
		atmos_tuned = TRUE
		max_power_rating = round(max_power_rating * 1.2)
		set_power_level(power_setting)
	return TRUE

/obj/structure/machinery/atmospherics/unary/temperature/freezer/modify_gas(seconds_per_tick)
	var/heat_transfer = max(-air_contents.get_thermal_energy_change(set_temperature - 5), 0)

	// Model the hull as a heat reservoir at a fixed temperature.
	var/cop = performance_multiplier * air_contents.temperature / heatsink_temperature
	heat_transfer = min(heat_transfer, cop * power_rating * seconds_per_tick)
	air_contents.add_thermal_energy(-heat_transfer)
