/obj/structure/machinery/portable_atmospherics/powered/pump
	name = "portable air pump"
	desc = "Used to fill or drain rooms without differentiating between gases. Invaluable for filling air in a compartment rapidly after a breach repair."
	icon = 'icons/obj/atmos.dmi'
	icon_state = "psiphon:0"
	density = TRUE
	w_class = WEIGHT_CLASS_NORMAL
	movable_flags = MOVABLE_FLAG_WHEELED

	var/on = FALSE
	var/direction_out = 0 //0 = siphoning, 1 = releasing
	var/target_pressure = ONE_ATMOSPHERE

	var/pressuremin = 0
	var/pressuremax = PRESSURE_ONE_THOUSAND

	volume = 1000

	power_rating = 7500 //7500 W ~ 10 HP
	power_losses = 150
	connect_automatically = FALSE
	var/atmos_tuned = FALSE

/obj/structure/machinery/portable_atmospherics/powered/pump/AltClick(mob/user)
	var/tune_result = attempt_skill_tuning(user, ATMOSPHERICS_SYSTEMS_SKILL_COMPONENT, atmos_tuned, "tuning the impeller seals of", "\the [src] for +20% pump power and 15% lower power loss")
	if(isnull(tune_result))
		return ..()
	if(tune_result && !atmos_tuned)
		atmos_tuned = TRUE
		power_rating = round(power_rating * 1.2)
		power_losses = round(power_losses * 0.85)
	return TRUE

/obj/structure/machinery/portable_atmospherics/powered/pump/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "The internal gas container can be filled by connecting it to a connector port.  The pump can pump the air in (sucking) \
	or out (blowing), at a specific target pressure."
	. += "The power cell inside can be replaced by using a screwdriver, then adding a new cell. Screw it closed again afterwards."
	. += "A tank of gas can also be attached to the air pump."

/obj/structure/machinery/portable_atmospherics/powered/pump/filled
	start_pressure = PRESSURE_ONE_THOUSAND * 5

/obj/structure/machinery/portable_atmospherics/powered/pump/Initialize()
	. = ..()
	cell = new/obj/item/cell/apc(src)

	var/list/air_mix = StandardAirMix()
	src.air_contents.adjust_multi(GAS_OXYGEN, air_mix[GAS_OXYGEN], GAS_NITROGEN, air_mix[GAS_NITROGEN])

/obj/structure/machinery/portable_atmospherics/powered/pump/update_icon()
	ClearOverlays()

	if(on && cell && cell.charge)
		icon_state = "psiphon:1"
	else
		icon_state = "psiphon:0"

	if(holding)
		AddOverlays("siphon-open")

	if(connected_port)
		AddOverlays("siphon-connector")

	return

/obj/structure/machinery/portable_atmospherics/powered/pump/emp_act(severity)
	. = ..()

	if(stat & (BROKEN|NOPOWER))
		return

	if(prob(50/severity))
		on = !on

	if(prob(100/severity))
		direction_out = !direction_out

	target_pressure = rand(0,1300)
	update_icon()
	SStgui.update_uis(src)

/obj/structure/machinery/portable_atmospherics/powered/pump/process()
	. = ..()
	// A majority of all pumps are completely idle for an overwhelming majority of the round.
	// If a pump falls down in a forest and nobody is around to hear it, does it make a sound?
	if (!connected_port && !holding && (!on || !cell || !cell.charge))
		last_flow_rate = 0
		last_power_draw = 0
		last_mole_transfer = 0
		update_icon()
		src.updateDialog()
		SStgui.update_uis(src)
		return PROCESS_KILL

	var/power_draw = -1

	if(on && cell && cell.charge)
		var/datum/gas_mixture/environment
		if(holding)
			environment = holding.air_contents
		else if(loc)
			environment = loc.return_air()
		else return

		var/pressure_delta
		var/output_volume
		var/air_temperature
		if(direction_out)
			pressure_delta = target_pressure - XGM_PRESSURE(environment)
			output_volume = environment.volume * environment.group_multiplier
			air_temperature = environment.temperature? environment.temperature : air_contents.temperature
		else
			pressure_delta = XGM_PRESSURE(environment) - target_pressure
			output_volume = air_contents.volume * air_contents.group_multiplier
			air_temperature = air_contents.temperature? air_contents.temperature : environment.temperature

		var/transfer_moles = pressure_delta*output_volume/(air_temperature * R_IDEAL_GAS_EQUATION)

		if (pressure_delta > 0.01)
			if (direction_out)
				power_draw = pump_gas(src, air_contents, environment, transfer_moles, power_rating)
			else
				power_draw = pump_gas(src, environment, air_contents, transfer_moles, power_rating)

	if (power_draw < 0)
		last_flow_rate = 0
		last_power_draw = 0
		last_mole_transfer = 0
	else
		power_draw = max(power_draw, power_losses)
		cell.use(power_draw * CELLRATE)
		last_power_draw = power_draw

		update_connected_network()

		//ran out of charge
		if (!cell.charge)
			power_change()
			update_icon()

	src.updateDialog()
	SStgui.update_uis(src)

/obj/structure/machinery/portable_atmospherics/powered/pump/return_air()
	return air_contents

/obj/structure/machinery/portable_atmospherics/powered/pump/attack_ai(var/mob/user)
	if(!ai_can_interact(user))
		return
	src.add_hiddenprint(user)
	return src.attack_hand(user)

/obj/structure/machinery/portable_atmospherics/powered/pump/attack_ghost(var/mob/user)
	return src.attack_hand(user)

/obj/structure/machinery/portable_atmospherics/powered/pump/attack_hand(var/mob/user)
	. = ..()
	ui_interact(user)

/obj/structure/machinery/portable_atmospherics/powered/pump/ui_data(mob/user)
	var/air_pressure = XGM_PRESSURE(air_contents)
	var/list/data = list()
	data["portConnected"] = connected_port ? 1 : 0
	data["tankPressure"] = round(air_pressure)
	data["targetpressure"] = round(target_pressure)
	data["pump_dir"] = direction_out
	data["minpressure"] = round(pressuremin)
	data["maxpressure"] = round(pressuremax)
	data["powerDraw"] = round(last_power_draw)
	data["cellCharge"] = cell ? cell.charge : 0
	data["cellMaxCharge"] = cell ? cell.maxcharge : 1
	data["on"] = on ? 1 : 0

	data["hasHoldingTank"] = holding ? 1 : 0
	if (holding)
		data["holdingTank"] = list("name" = holding.name, "tankPressure" = round(XGM_PRESSURE(holding.air_contents)))
	return data

/obj/structure/machinery/portable_atmospherics/powered/pump/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "PortablePump", "Portable Pump", 480, 450)
		ui.open()

/obj/structure/machinery/portable_atmospherics/powered/pump/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("power")
			on = !on
			. = TRUE
			if (on)
				START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		if("direction")
			direction_out = !direction_out
			. = TRUE
		if ("remove_tank")
			if(holding)
				holding.forceMove(loc)
				holding = null
			. = TRUE
		if ("pressure_set")
			target_pressure = apply_atmos_pressure_precision(usr, text2num(params["pressure_set"]), pressuremin, pressuremax)
			. = TRUE

	if(.)
		update_icon()
