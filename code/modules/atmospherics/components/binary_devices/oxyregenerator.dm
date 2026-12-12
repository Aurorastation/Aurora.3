/obj/structure/machinery/atmospherics/binary/oxyregenerator
	name ="oxygen regenerator"
	desc = "A machine for breaking bonds in carbon dioxide and releasing pure oxygen."
	icon = 'icons/atmos/oxyregenerator.dmi'
	icon_state = "off"
	level = 1
	density = TRUE
	use_power = POWER_USE_OFF
	obj_flags = OBJ_FLAG_ROTATABLE
	idle_power_usage = 200		//internal circuitry, friction losses and stuff
	power_rating = 10000

	component_types = list(
		/obj/item/circuitboard/oxyregenerator,
		/obj/item/stock_parts/matter_bin,
		/obj/item/stock_parts/manipulator,
		/obj/item/stock_parts/micro_laser,
	)

	var/target_pressure = 10*ONE_ATMOSPHERE
	var/id = null
	var/power_setting = 1 //power consumption setting, 1 through five
	var/carbon_stored = 0
	var/carbon_efficiency = 0.5
	var/intake_power_efficiency = 1
	var/const/carbon_moles_per_piece = 50 //One 12g per mole * 50 = 600 g chunk of coal
	var/phase = "filling"//"filling", "processing", "releasing"
	var/datum/gas_mixture/inner_tank = new
	var/tank_volume = 400//Litres
	var/atmos_tuned = FALSE

/obj/structure/machinery/atmospherics/binary/oxyregenerator/CtrlShiftClick(mob/user)
	var/tune_result = attempt_skill_tuning(user, ATMOSPHERICS_SYSTEMS_SKILL_COMPONENT, atmos_tuned, "calibrating the CO2-splitting catalysts of", "\the [src] for +15% carbon efficiency and 15% lower intake power draw")
	if(isnull(tune_result))
		return ..()
	if(tune_result && !atmos_tuned)
		atmos_tuned = TRUE
		RefreshParts()
	return TRUE

/obj/structure/machinery/atmospherics/binary/oxyregenerator/Initialize()
	. = ..()
	anchored = TRUE
	RefreshParts()
	anchor_helper()

/obj/structure/machinery/atmospherics/binary/oxyregenerator/RefreshParts()
	carbon_efficiency = initial(carbon_efficiency)
	intake_power_efficiency = initial(intake_power_efficiency)
	power_rating = 1

	for(var/obj/item/stock_parts/P in component_parts)
		if(ismatterbin(P))
			carbon_efficiency += (0.25 * P.rating) - 0.25
		else if(ismanipulator(P))
			intake_power_efficiency -= (0.1 * P.rating) - 0.1
		else if(ismicrolaser(P))
			power_rating -= (0.05 * P.rating) - 0.05

	carbon_efficiency = clamp(carbon_efficiency, initial(carbon_efficiency), 5)
	if(atmos_tuned)
		carbon_efficiency *= 1.15
		intake_power_efficiency *= 0.85
	intake_power_efficiency = clamp(intake_power_efficiency, 0.1, initial(intake_power_efficiency))
	power_rating = clamp(power_rating, 0.1, 1)
	power_rating *= initial(power_rating)
	..()

/obj/structure/machinery/atmospherics/binary/oxyregenerator/get_examine_text(mob/user, distance, is_adjacent, infix, suffix)
	. = ..()
	. +=  "Its outlet port is to the [dir2text(dir)]."

/obj/structure/machinery/atmospherics/binary/oxyregenerator/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		playsound(src.loc, 'sound/items/Ratchet.ogg', 75, 1)
		anchored = !anchored
		user.visible_message("[user.name] [anchored ? "secures" : "unsecures"] the bolts holding [src.name] to the floor.", \
					"You [anchored ? "secure" : "unsecure"] the bolts holding [src] to the floor.", \
					"You hear a ratchet")

		anchor_helper()

/obj/structure/machinery/atmospherics/binary/oxyregenerator/proc/anchor_helper()
	if(anchored)
		if(dir & (NORTH|SOUTH))
			initialize_directions = NORTH|SOUTH
		else if(dir & (EAST|WEST))
			initialize_directions = EAST|WEST

		atmos_init()
		build_network()
		if (node1)
			node1.atmos_init()
			node1.build_network()
		if (node2)
			node2.atmos_init()
			node2.build_network()
	else
		if(node1)
			node1.disconnect(src)
			qdel(network1)
		if(node2)
			node2.disconnect(src)
			qdel(network2)

/obj/structure/machinery/atmospherics/binary/oxyregenerator/attack_hand(mob/user)
	. = ..()
	ui_interact(user)

/obj/structure/machinery/atmospherics/binary/oxyregenerator/process()
	. = ..()
	if((!operable()) || !use_power)
		return

	var/power_draw = -1
	last_power_draw = 0
	//TODO Add overlay with F-P-R letter to display current state
	if (phase == "filling")//filling tank
		var/pressure_delta = target_pressure - XGM_PRESSURE(inner_tank)
		if (pressure_delta > 0.01 && air1.temperature > 0)
			var/transfer_moles = calculate_transfer_moles(air1, inner_tank, pressure_delta)
			power_draw = pump_gas(src, air1, inner_tank, transfer_moles, power_rating*power_setting) * intake_power_efficiency
			if (power_draw >= 0)
				last_power_draw = power_draw
				use_power_oneoff(power_draw)
				if(network1)
					network1.update = 1
		if (XGM_PRESSURE(air1) < 0.1 * ONE_ATMOSPHERE || XGM_PRESSURE(inner_tank) >= target_pressure * 0.95)//if pipe is good as empty or tank is full
			phase = "processing"

	if (phase == "processing")//processing CO2 in tank
		if (inner_tank.gas[GAS_CO2])
			var/co2_intake = clamp(inner_tank.gas[GAS_CO2], 0, power_setting * 0.1)
			last_flow_rate = co2_intake
			inner_tank.adjust_gas(GAS_CO2, -co2_intake, 1)
			var/datum/gas_mixture/new_oxygen = new
			new_oxygen.adjust_gas(GAS_OXYGEN,  co2_intake)
			new_oxygen.temperature = T20C+30 //it's sort of hot after molecular bond breaking
			inner_tank.merge(new_oxygen)
			carbon_stored += co2_intake * carbon_efficiency
			while (carbon_stored >= carbon_moles_per_piece)
				carbon_stored -= carbon_moles_per_piece
				var/singleton/material/M = GET_SINGLETON(MATERIAL_GRAPHITE)
				M.place_sheet(get_turf(src), 1, M.name)
			power_draw = power_rating * co2_intake
			last_power_draw = power_draw
			use_power_oneoff(power_draw)
		else
			phase = "releasing"

	if (phase == "releasing")//releasing processed gas mix
		power_draw = -1
		var/pressure_delta = target_pressure - XGM_PRESSURE(air2)
		if (pressure_delta > 0.01 && inner_tank.temperature > 0)
			var/transfer_moles = calculate_transfer_moles(inner_tank, air2, pressure_delta, (network2)? network2.volume : 0)
			power_draw = pump_gas(src, inner_tank, air2, transfer_moles, power_rating*power_setting)
			if (power_draw >= 0)
				last_power_draw = power_draw
				use_power_oneoff(power_draw)
				if(network2)
					network2.update = 1
		else//can't push outside harder than target pressure. Device is not intended to be used as a pump after all
			phase = "filling"
		if (XGM_PRESSURE(inner_tank) <= 0.1)
			phase = "filling"

/obj/structure/machinery/atmospherics/binary/oxyregenerator/update_icon()
	if(stat & (BROKEN|NOPOWER))
		icon_state = "off"
	else
		icon_state = "[use_power ? "on" : "off"]"

/obj/structure/machinery/atmospherics/binary/oxyregenerator/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OxyRegenerator")
		ui.open()

/obj/structure/machinery/atmospherics/binary/oxyregenerator/ui_data(mob/user)
	var/list/data = list()
	data["on"] = use_power ? 1 : 0
	data["powerSetting"] = power_setting
	data["gasProcessed"] = last_flow_rate
	data["air1Pressure"] = round(XGM_PRESSURE(air1))
	data["air2Pressure"] = round(XGM_PRESSURE(air2))
	data["tankPressure"] = round(XGM_PRESSURE(inner_tank))
	data["targetPressure"] = round(target_pressure)
	data["phase"] = phase
	if(inner_tank.total_moles > 0)
		data["co2"] = round(100 * inner_tank.gas[GAS_CO2] / inner_tank.total_moles)
		data["o2"] = round(100 * inner_tank.gas[GAS_OXYGEN] / inner_tank.total_moles)
	else
		data["co2"] = 0
		data["o2"] = 0
	return data

/obj/structure/machinery/atmospherics/binary/oxyregenerator/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	switch(action)
		if("power")
			update_use_power(!use_power)
			update_icon()
			return TRUE
		if("set_power")
			if(!check_atmos_machine_config(usr, src))
				return TRUE
			power_setting = clamp(text2num(params["value"]), 1, 5)
			return TRUE
