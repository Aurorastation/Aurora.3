ABSTRACT_TYPE(/obj/structure/machinery/atmospherics/unary/temperature)
	name = "gas thermoregulation system"
	desc = DESC_PARENT
	density = TRUE
	anchored = TRUE
	use_power = POWER_USE_OFF
	idle_power_usage = 5			//5 Watts for thermostat related circuitry
	connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_AUX

	var/max_temperature = 1000
	/// Whether better matter bins and capacitors raise the thermostat limit.
	var/upgrade_temperature_limit = FALSE
	var/gas_temperature_display_max = T20C + 600
	var/internal_volume = 600	//L

	var/max_power_rating = 20000	//power rating when the usage is turned up to 100
	var/power_setting = 100
	/// Whether skill tuning has increased this machine's maximum power rating.
	var/atmos_tuned = FALSE

	var/set_temperature = T20C	//thermostat
	var/is_modifying_gas = FALSE //mainly for icon updates

	var/performance_multiplier = 2.5

	var/gas_temperature_bad_bottom = null
	var/gas_temperature_bad_top = (T20C + 40)
	var/gas_temperature_average_bottom = null
	var/gas_temperature_average_top = null

	component_types = list(
		/obj/item/circuitboard/unary_atmos/heater,
		/obj/item/stock_parts/matter_bin,
		/obj/item/stock_parts/capacitor = 2,
		/obj/item/stock_parts/manipulator,
		/obj/item/stack/cable_coil{amount = 5}
	)

/obj/structure/machinery/atmospherics/unary/temperature/atmos_init()
	if(node)
		return

	var/node_connect = dir

	for(var/obj/structure/machinery/atmospherics/target in get_step(src, node_connect))
		if((target.initialize_directions & get_dir(target, src)) && check_connect_types(target, src))
			node = target
			break

	// Circuit-board construction can place the machine on an occupied pipe connection.
	for(var/obj/structure/machinery/atmospherics/other in loc)
		if(other != src && (other.initialize_directions & node_connect) && check_connect_types(other, src))
			node = null
			break

	update_icon()

/obj/structure/machinery/atmospherics/unary/temperature/update_icon()
	ClearOverlays()
	if(node && powered() && use_power)
		if(is_modifying_gas)
			icon_state = "[initial(icon_state)]_1"
		else
			icon_state = "[initial(icon_state)]_0"
		AddOverlays(emissive_appearance(icon, "[icon_state]-emis", src, alpha = alpha))
	else
		icon_state = initial(icon_state)

	if(panel_open)
		var/panel_icon_state = "[initial(icon_state)]-panel"
		AddOverlays(panel_icon_state)
		AddOverlays(emissive_blocker(icon, panel_icon_state, src, alpha = alpha))

// Modify air_contents in this proc.
/obj/structure/machinery/atmospherics/unary/temperature/proc/modify_gas(seconds_per_tick)

/obj/structure/machinery/atmospherics/unary/temperature/proc/should_modify_gas()
	return FALSE

/obj/structure/machinery/atmospherics/unary/temperature/process(seconds_per_tick)
	..()

	is_modifying_gas = FALSE
	if(stat & (NOPOWER|BROKEN) || !use_power)
		update_icon()
		return

	if(network && air_contents.total_moles && should_modify_gas())
		modify_gas(seconds_per_tick)
		is_modifying_gas = TRUE
		use_power_oneoff(power_rating * seconds_per_tick)
		network.update = TRUE

	update_icon()

/obj/structure/machinery/atmospherics/unary/temperature/attack_ai(mob/user)
	if(!ai_can_interact(user))
		return
	ui_interact(user)

/obj/structure/machinery/atmospherics/unary/temperature/attack_hand(mob/user)
	if(..())
		return TRUE
	ui_interact(user)

/obj/structure/machinery/atmospherics/unary/temperature/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Freezer", "[capitalize_first_letters(name)]", 440, 300)
		ui.open()

/obj/structure/machinery/atmospherics/unary/temperature/ui_data(mob/user)
	var/list/data = list()

	data["on"] = !!use_power
	data["gasPressure"] = round(XGM_PRESSURE(air_contents))
	data["gasTemperature"] = round(air_contents.temperature)
	data["minGasTemperature"] = 0
	data["maxGasTemperature"] = round(gas_temperature_display_max)
	data["targetGasTemperature"] = round(set_temperature)
	data["powerSetting"] = power_setting

	data["gasTemperatureBadTop"] = gas_temperature_bad_top
	data["gasTemperatureBadBottom"] = gas_temperature_bad_bottom
	data["gasTemperatureAvgTop"] = gas_temperature_average_top
	data["gasTemperatureAvgBottom"] = gas_temperature_average_bottom

	return data

/obj/structure/machinery/atmospherics/unary/temperature/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return TRUE

	switch(action)
		if("power")
			update_use_power(use_power ? POWER_USE_OFF : POWER_USE_ACTIVE)
			update_icon()
			. = TRUE
		if("temp")
			if(!check_atmos_machine_config(usr, src))
				return TRUE
			var/amount = text2num(params["temp"])
			set_temperature = between(0, amount, max_temperature)
			. = TRUE
		if("setPower") //setting power to 0 is redundant anyways
			if(!check_atmos_machine_config(usr, src))
				return TRUE
			var/new_setting = between(0, text2num(params["setPower"]), 100)
			set_power_level(new_setting)
			. = TRUE

	add_fingerprint(usr)

/obj/structure/machinery/atmospherics/unary/temperature/attackby(obj/item/attacking_item, mob/user)
	if(default_deconstruction_screwdriver(user, attacking_item))
		return TRUE
	if(default_deconstruction_crowbar(user, attacking_item))
		return TRUE
	if(default_part_replacement(user, attacking_item))
		return TRUE

	return ..()

/obj/structure/machinery/atmospherics/unary/temperature/proc/set_power_level(new_power_setting)
	power_setting = new_power_setting
	power_rating = max_power_rating * (power_setting/100)

/obj/structure/machinery/atmospherics/unary/temperature/RefreshParts()
	..()
	var/cap_rating = 0
	var/bin_rating = 0
	var/manip_rating = 0
	for(var/obj/item/stock_parts/part in component_parts)
		if(iscapacitor(part))
			cap_rating += part.rating
		else if(ismatterbin(part))
			bin_rating += part.rating
		else if(ismanipulator(part))
			manip_rating += part.rating

	performance_multiplier = initial(performance_multiplier) * (bin_rating + manip_rating) / 2
	max_power_rating = round(initial(max_power_rating) * cap_rating / 2 * (atmos_tuned ? 1.2 : 1))
	air_contents.volume = max(initial(internal_volume) - 200, 0) + 200 * bin_rating
	if(upgrade_temperature_limit)
		max_temperature = max(initial(max_temperature) - T20C, 0) * ((bin_rating * 4 + cap_rating) / 5) + T20C
	set_power_level(power_setting)
