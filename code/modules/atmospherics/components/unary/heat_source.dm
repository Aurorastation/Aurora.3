/obj/structure/machinery/atmospherics/unary/temperature/heater
	name = "gas heating system"
	desc = "Heats gas when connected to a pipe network."
	icon = 'icons/obj/machinery/atmospherics/heater.dmi'
	icon_state = "heater"
	max_temperature = T20C + 680
	upgrade_temperature_limit = TRUE

/obj/structure/machinery/atmospherics/unary/temperature/heater/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Heats up the gas of the pipe it is connected to. It uses massive amounts of electricity while on."

/obj/structure/machinery/atmospherics/unary/temperature/heater/upgrade_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Upgraded <b>matter bins</b> will improve heating efficiency, increase the maximum temperature setting, and increase the volume of air it can heat at once."
	. += "Upgraded <b>capacitors</b> will increase maximum power setting and maximum temperature setting."
	. += "Upgraded <b>manipulators</b> will improve heating efficiency."

/obj/structure/machinery/atmospherics/unary/temperature/heater/should_modify_gas()
	return air_contents.temperature < set_temperature

/obj/structure/machinery/atmospherics/unary/temperature/heater/AltClick(mob/user)
	var/tune_result = attempt_skill_tuning(user, ATMOSPHERICS_SYSTEMS_SKILL_COMPONENT, atmos_tuned, "calibrating the heating elements of", "\the [src] for +20% heating capacity")
	if(isnull(tune_result))
		return ..()
	if(tune_result && !atmos_tuned)
		atmos_tuned = TRUE
		max_power_rating = round(max_power_rating * 1.2)
		set_power_level(power_setting)
	return TRUE

/obj/structure/machinery/atmospherics/unary/temperature/heater/modify_gas(seconds_per_tick)
	var/heat_transfer = max(air_contents.get_thermal_energy_change(set_temperature + 5), 0)
	heat_transfer = min(heat_transfer, performance_multiplier * power_rating * seconds_per_tick)
	air_contents.add_thermal_energy(heat_transfer)
