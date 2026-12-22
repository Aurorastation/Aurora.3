/obj/structure/machinery/portable_atmospherics/canister
	CRAFTING_RECIPE(canister, list(MATERIAL_STEEL = 10), time = 15, one_per_turf = TRUE, on_floor = TRUE, tool = /obj/item/weldingtool, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "canister"
	desc = "Holds gas. Has a built-in valve to allow for filling portable tanks."
	icon = 'icons/obj/atmos.dmi'
	icon_state = "yellow"
	density = TRUE
	light_system = MOVABLE_LIGHT
	maxhealth = OBJECT_HEALTH_LOW
	should_use_health = FALSE
	obj_flags = OBJ_FLAG_SIGNALER | OBJ_FLAG_CONDUCTABLE
	w_class = WEIGHT_CLASS_HUGE
	mass = 150

	var/valve_open = 0
	var/release_pressure = ONE_ATMOSPHERE
	var/release_flow_rate = ATMOS_DEFAULT_VOLUME_PUMP //in L/s

	var/canister_color = "yellow"
	var/can_label = 1
	start_pressure = PRESSURE_ONE_THOUSAND * 5
	var/temperature_resistance = 1000 + T0C
	volume = 1000
	use_power = POWER_USE_OFF
	interact_offline = 1 // Allows this to be used when not in powered area.
	var/release_log = ""
	var/update_flag = 0

/obj/structure/machinery/portable_atmospherics/canister/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "The canister can be connected to a connector port with a wrench."
	. += "Tanks of gas (the kind you can hold in your hand) can be filled by the canister by using the tank on the canister, increasing \
	the release pressure, then opening the valve until it is full, and then closing it again. <b>DO NOT</b> remove the tank until the valve is closed."
	. += "A gas analyzer can be used to check the contents of the canister."

/obj/structure/machinery/portable_atmospherics/canister/antagonist_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Canisters can be damaged, spilling their contents into the air, or you can just leave the release valve open."
	. += "You can attach a signaler to \the [src] to remotely toggle its valve opened or closed!"

/obj/structure/machinery/portable_atmospherics/canister/drain_power()
	return -1

/obj/structure/machinery/portable_atmospherics/canister/get_effective_mass()
	. = ..()
	if(air_contents)
		. += air_contents.get_mass()

/obj/structure/machinery/portable_atmospherics/canister/sleeping_agent
	name = "\improper Nitrous Oxide \[N2O\]"
	icon_state = "redws"
	canister_color = "redws"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/sleeping_agent/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_N2O, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/nitrogen
	name = "\improper Nitrogen \[N2\]"
	icon_state = "red"
	canister_color = "red"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/nitrogen/prechilled
	name = "\improper Nitrogen (Liquid) \[N2 (Cryo)\]"

/obj/structure/machinery/portable_atmospherics/canister/oxygen
	name = "\improper Oxygen \[O2\]"
	icon_state = "blue"
	canister_color = "blue"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/oxygen/Initialize()
	. = ..()
	src.air_contents.adjust_gas(GAS_OXYGEN, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/oxygen/prechilled
	name = "\improper Oxygen (Liquid) \[O2 (Cryo)\]"

/obj/structure/machinery/portable_atmospherics/canister/oxygen/prechilled/Initialize()
	. = ..()
	src.air_contents.temperature = 80

/obj/structure/machinery/portable_atmospherics/canister/phoron
	name = "\improper Phoron \[Phoron\]"
	icon_state = "orange"
	canister_color = "orange"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/phoron/Initialize()
	. = ..()
	src.air_contents.adjust_gas(GAS_PHORON, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/phoron_scarce // replacing on-station canisters with this for scarcity - full-capacity canisters are staying to avoid mapping errors in future
	name = "\improper Phoron \[Phoron\]"
	icon_state = "orange"
	canister_color = "orange"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/phoron_scarce/Initialize()
	. = ..()
	src.air_contents.adjust_gas(GAS_PHORON, MolesForPressure()/2) // half of the default value

/obj/structure/machinery/portable_atmospherics/canister/carbon_dioxide
	name = "\improper Carbon Dioxide \[CO2\]"
	icon_state = "black"
	canister_color = "black"
	can_label = 0

/obj/structure/machinery/portable_atmospherics/canister/hydrogen
	name = "\improper Hydrogen \[H\]"
	icon_state = "purple"
	canister_color = "purple"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/hydrogen/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_HYDROGEN, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/deuterium
	name = "\improper Deuterium \[2H\]"
	icon_state = "teal"
	canister_color = "teal"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/deuterium/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_DEUTERIUM, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/tritium
	name = "\improper Tritium \[3H\]"
	icon_state = "pink"
	canister_color = "pink"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/tritium/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_TRITIUM, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/helium
	name = "\improper Helium \[He\]"
	icon_state = "green"
	canister_color = "green"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/helium/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_HELIUM, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/heliumfuel
	name = "\improper Helium-3 \[3He\]"
	icon_state = "helium3"
	canister_color = "helium3"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/heliumfuel/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_HELIUMFUEL, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/chlorine
	name = "\improper Chlorine \[Cl2\]"
	icon_state = "darkyellow"
	canister_color = "darkyellow"
	can_label = 0

/// Keeping the chlorine canister with the skull on it seems fun for antags.
/obj/structure/machinery/portable_atmospherics/canister/chlorine/antag
	name = "\improper Chlorine \[Cl2\]"
	icon_state = "poisonous"
	canister_color = "poisonous"
	desc = "A canister of Chlorine, with a warning label for poisonous gases."
	can_label = 0

/obj/structure/machinery/portable_atmospherics/canister/chlorine/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_CHLORINE, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/sulfur_dioxide
	name = "\improper Sulfur Dioxide \[SO2\]"
	icon_state = "lightgreen"
	canister_color = "lightgreen"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/sulfur_dioxide/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_SULFUR, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/nitrogen_dioxide
	name = "\improper Nitrogen Dioxide \[NO2\]"
	icon_state = "brown"
	canister_color = "brown"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/nitrogen_dioxide/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_NO2, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/watervapor
	name = "\improper Water Vapor \[H2O\]"
	icon_state = "whitebrs"
	canister_color = "whitebrs"
	can_label = 0
/obj/structure/machinery/portable_atmospherics/canister/watervapor/Initialize()
	. = ..()
	air_contents.adjust_gas(GAS_WATERVAPOR, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/air
	name = "\improper Air \[Air\]"
	icon_state = "grey"
	canister_color = "grey"
	can_label = 0

/obj/structure/machinery/portable_atmospherics/canister/air/airlock
	start_pressure = 6 * ONE_ATMOSPHERE

/obj/structure/machinery/portable_atmospherics/canister/empty
	start_pressure = 0
	can_label = 1
/obj/structure/machinery/portable_atmospherics/canister/empty/air
	name = "\improper Air \[Air\]"
	icon_state = "grey"
	canister_color = "grey"
/obj/structure/machinery/portable_atmospherics/canister/empty/oxygen
	name = "\improper Oxygen \[O2\]"
	icon_state = "blue"
	canister_color = "blue"
/obj/structure/machinery/portable_atmospherics/canister/empty/phoron
	name = "\improper Phoron \[Phoron\]"
	icon_state = "orange"
	canister_color = "orange"
/obj/structure/machinery/portable_atmospherics/canister/empty/nitrogen
	name = "\improper Nitrogen \[N2\]"
	icon_state = "red"
	canister_color = "red"
/obj/structure/machinery/portable_atmospherics/canister/empty/carbon_dioxide
	name = "\improper Carbon Dioxide \[CO2\]"
	icon_state = "black"
	canister_color = "black"
/obj/structure/machinery/portable_atmospherics/canister/empty/sleeping_agent
	name = "\improper Nitrous Oxide \[N2O\]"
	icon_state = "redws"
	canister_color = "redws"
/obj/structure/machinery/portable_atmospherics/canister/empty/hydrogen
	name = "\improper Hydrogen \[H\]"
	icon_state = "purple"
	canister_color = "purple"
/obj/structure/machinery/portable_atmospherics/canister/empty/hydrogen/deuterium
	name = "\improper Deuterium \[2H\]"
	icon_state = "teal"
	canister_color = "teal"
/obj/structure/machinery/portable_atmospherics/canister/empty/hydrogen/tritium
	name = "\improper Tritium \[3H\]"
	icon_state = "pink"
	canister_color = "pink"
/obj/structure/machinery/portable_atmospherics/canister/empty/helium
	name = "\improper Helium \[He\]"
	icon_state = "green"
	canister_color = "green"
/obj/structure/machinery/portable_atmospherics/canister/empty/heliumfuel
	name = "\improper Helium-3 \[3He\]"
	icon_state = "helium3"
	canister_color = "helium3"
/obj/structure/machinery/portable_atmospherics/canister/empty/sulfur_dioxide
	name = "\improper Sulfur Dioxide \[SO2\]"
	icon_state = "lightgreen"
	canister_color = "lightgreen"
/obj/structure/machinery/portable_atmospherics/canister/empty/nitrogen_dioxide
	name = "\improper Nitrogen Dioxide \[NO2\]"
	icon_state = "brown"
	canister_color = "brown"
/obj/structure/machinery/portable_atmospherics/canister/empty/chlorine
	name = "\improper Chlorine \[Cl2\]"
	icon_state = "darkyellow"
	canister_color = "darkyellow"
/obj/structure/machinery/portable_atmospherics/canister/empty/watervapor
	name = "\improper Water Vapor \[H2O\]"
	icon_state = "whitebrs"
	canister_color = "whitebrs"

/obj/structure/machinery/portable_atmospherics/canister/deuttrit
	name = "\improper Fusion Reactor Cold Ignition Mix \[2H-3H\]"
	icon_state = "whitebrs"
	canister_color = "whitebrs"

/obj/structure/machinery/portable_atmospherics/canister/proc/check_change()
	var/old_flag = update_flag
	update_flag = 0
	if(holding)
		update_flag |= 1
	if(connected_port)
		update_flag |= 2

	var/tank_pressure = XGM_PRESSURE(air_contents)
	if(tank_pressure < 10)
		update_flag |= 4
	else if(tank_pressure < ONE_ATMOSPHERE)
		update_flag |= 8
	else if(tank_pressure < 15*ONE_ATMOSPHERE)
		update_flag |= 16
	else
		update_flag |= 32

	if(signaler)
		update_flag |= 64

	if(update_flag == old_flag)
		return 1
	else
		return 0

/obj/structure/machinery/portable_atmospherics/canister/update_icon()
/*
update_flag
1 = holding
2 = connected_port
4 = tank_pressure < 10
8 = tank_pressure < ONE_ATMOS
16 = tank_pressure < 15*ONE_ATMOS
32 = tank_pressure go boom.
*/

	if (src.destroyed)
		ClearOverlays()
		set_light_on(FALSE)
		src.icon_state = "[src.canister_color]-1"
		return

	if(icon_state != "[canister_color]")
		icon_state = "[canister_color]"

	if(check_change()) //Returns 1 if no change needed to icons.
		return

	ClearOverlays()

	if(signaler)
		AddOverlays("signaler")

	if(update_flag & 1)
		AddOverlays("can-open")
	if(update_flag & 2)
		AddOverlays("can-connector")
	if(update_flag & 4)
		var/mutable_appearance/indicator_overlay = mutable_appearance(icon, "can-o0", plane = ABOVE_LIGHTING_PLANE)
		AddOverlays(indicator_overlay)
		set_light_range_power_color(0.5, 0.5, COLOR_RED_LIGHT)
		set_light_on(TRUE)
	if(update_flag & 8)
		var/mutable_appearance/indicator_overlay = mutable_appearance(icon, "can-o1", plane = ABOVE_LIGHTING_PLANE)
		AddOverlays(indicator_overlay)
		set_light_range_power_color(0.5, 0.5, COLOR_RED_LIGHT)
		set_light_on(TRUE)
	else if(update_flag & 16)
		var/mutable_appearance/indicator_overlay = mutable_appearance(icon, "can-o2", plane = ABOVE_LIGHTING_PLANE)
		AddOverlays(indicator_overlay)
		set_light_range_power_color(0.5, 0.5, COLOR_YELLOW)
		set_light_on(TRUE)
	else if(update_flag & 32)
		var/mutable_appearance/indicator_overlay = mutable_appearance(icon, "can-o3", plane = ABOVE_LIGHTING_PLANE)
		AddOverlays(indicator_overlay)
		set_light_range_power_color(0.5, 0.5, COLOR_BRIGHT_GREEN)
		set_light_on(TRUE)

/obj/structure/machinery/portable_atmospherics/canister/fire_act(exposed_temperature, exposed_volume)
	. = ..()

	if(exposed_temperature > temperature_resistance)
		add_damage(5, DAMAGE_FLAG_FIRE, DAMAGE_BURN)

/obj/structure/machinery/portable_atmospherics/canister/add_damage(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	. = ..()
	if (health <= maxhealth * 0.1)
		var/turf/simulated/floor/location = loc
		if(air_contents)
			location?.assume_air(air_contents)

		destroyed = TRUE
		obj_flags &= ~OBJ_FLAG_SIGNALER
		playsound(src.loc, 'sound/effects/spray.ogg', 10, 1, -3)
		density = FALSE

		if (holding)
			holding.forceMove(src.loc)
			holding = null

		detach_signaler()

		update_icon()

/obj/structure/machinery/portable_atmospherics/canister/process()
	if (destroyed || (!air_contents.react() && !valve_open && !holding && !connected_port))
		return PROCESS_KILL

	if(valve_open)
		var/datum/gas_mixture/environment
		if(holding)
			environment = holding.air_contents
		else if(loc)
			environment = loc.return_air()
		else return

		var/env_pressure = XGM_PRESSURE(environment)
		var/pressure_delta = release_pressure - env_pressure

		if((air_contents.temperature > 0) && (pressure_delta > 0))
			var/transfer_moles = calculate_transfer_moles(air_contents, environment, pressure_delta)
			transfer_moles = min(transfer_moles, (release_flow_rate/air_contents.volume)*air_contents.total_moles) //flow rate limit

			var/returnval = pump_gas_passive(src, air_contents, environment, transfer_moles)
			if(returnval >= 0)
				src.update_icon()
				SStgui.update_uis(src)

	if(XGM_PRESSURE(air_contents) < 1)
		can_label = 1
	else
		can_label = 0

	if(connected_port)
		update_icon()
		SStgui.update_uis(src)

/obj/structure/machinery/portable_atmospherics/canister/return_air()
	return air_contents

/obj/structure/machinery/portable_atmospherics/canister/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(!(hitting_projectile.damage_type == DAMAGE_BRUTE || hitting_projectile.damage_type == DAMAGE_BURN))
		return BULLET_ACT_BLOCK

	if(hitting_projectile.damage)
		add_damage(round(hitting_projectile.damage / 2))

/obj/structure/machinery/portable_atmospherics/canister/AltClick(var/mob/abstract/ghost/observer/admin)
	if (istype(admin))
		if (admin.client && admin.client.holder && ((R_MOD|R_ADMIN) & admin.client.holder.rights))
			if (valve_open)
				if (holding)
					release_log += "Valve was <b>closed</b> by [key_name(admin)] (aghost), stopping the transfer into the [holding]<br>"
				else
					release_log += "Valve was <b>closed</b> by [key_name(admin)] (aghost), stopping the transfer into the <span class='warning'><b>air</b></span><br>"
			else
				if (tgui_alert(admin, "The release valve is currently closed. Do you want to open it?", "Open the valve?", list("Yes", "No")) == "No")
					return

				if (holding)
					release_log += "Valve was <b>opened</b> by [key_name(admin)] (aghost), starting the transfer into the [holding]<br>"
				else
					release_log += "Valve was <b>opened</b> by [key_name(admin)] (aghost), starting the transfer into the <span class='warning'><b>air</b></span><br>"
					log_open(admin)
			valve_open = !valve_open
			START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

/obj/structure/machinery/portable_atmospherics/canister/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/mecha_equipment/clamp))
		return
	if(attacking_item.tool_behaviour != TOOL_WRENCH && !istype(attacking_item, /obj/item/pipewrench) && !is_type_in_list(attacking_item, list(/obj/item/tank, /obj/item/analyzer, /obj/item/modular_computer)) && !issignaler(attacking_item) && (attacking_item.tool_behaviour != TOOL_WIRECUTTER && signaler))
		if(attacking_item.item_flags & ITEM_FLAG_NO_BLUDGEON)
			return TRUE
		visible_message(SPAN_WARNING("\The [user] hits \the [src] with \the [attacking_item]!"), SPAN_NOTICE("You hit \the [src] with \the [attacking_item]."), visible_message_flags = LOCAL_MESSAGE)
		user.do_attack_animation(src, used_item = attacking_item)
		playsound(src, 'sound/weapons/smash.ogg', 60, 1)
		add_damage(attacking_item.force)
		if(!istype(attacking_item, /obj/item/forensics))
			src.add_fingerprint(user)
		return TRUE

	if(istype(user, /mob/living/silicon/robot) && istype(attacking_item, /obj/item/tank/jetpack))
		var/obj/item/tank/jetpack/jetpack = attacking_item
		var/datum/gas_mixture/thejetpack = jetpack.air_contents
		var/env_pressure = XGM_PRESSURE(thejetpack)
		var/pressure_delta = min(10*ONE_ATMOSPHERE - env_pressure, (XGM_PRESSURE(air_contents) - env_pressure)/2)
		// Cannot have a pressure delta that would cause environment pressure > tank pressure
		var/transfer_moles = 0
		if((air_contents.temperature > 0) && (pressure_delta > 0))
			transfer_moles = pressure_delta*thejetpack.volume/(air_contents.temperature * R_IDEAL_GAS_EQUATION)//Actually transfer the gas
			var/datum/gas_mixture/removed = air_contents.remove(transfer_moles)
			thejetpack.merge(removed)
			to_chat(user, "You pulse-pressurize your jetpack from the tank.")
		START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		return TRUE

	..()

	update_icon()
	SStgui.update_uis(src)

/obj/structure/machinery/portable_atmospherics/canister/attack_ai(var/mob/user as mob)
	if(!ai_can_interact(user))
		return
	return src.attack_hand(user)

/obj/structure/machinery/portable_atmospherics/canister/attack_hand(var/mob/user as mob)
	. = ..()
	return src.ui_interact(user)

/obj/structure/machinery/portable_atmospherics/canister/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Canister", "Canister", 480, 500)
		ui.open()

/obj/structure/machinery/portable_atmospherics/canister/ui_data(mob/user)
	var/list/data = list()

	data["name"] = name
	data["canLabel"] = can_label
	data["portConnected"] = !!connected_port
	data["tankPressure"] = round(XGM_PRESSURE(air_contents) || 0)
	data["releasePressure"] = round(release_pressure || 0)
	data["minReleasePressure"] = round(ONE_ATMOSPHERE/10)
	data["maxReleasePressure"] = round(10*ONE_ATMOSPHERE)
	data["valveOpen"] = valve_open

	data["hasHoldingTank"] = !!holding
	if (holding)
		data["holdingTank"] = list("name" = holding.name, "tankPressure" = round(XGM_PRESSURE(holding.air_contents)))
	return data

/obj/structure/machinery/portable_atmospherics/canister/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("toggle")
			if (valve_open)
				if (holding)
					release_log += "Valve was <b>closed</b> by [usr] ([usr.ckey]), stopping the transfer into [holding]<br>"
				else
					release_log += "Valve was <b>closed</b> by [usr] ([usr.ckey]), stopping the transfer into the <span class='warning'><b>air</b></span><br>"
			else
				if (holding)
					release_log += "Valve was <b>opened</b> by [usr] ([usr.ckey]), starting the transfer into [holding]<br>"
				else
					release_log += "Valve was <b>opened</b> by [usr] ([usr.ckey]), starting the transfer into the <span class='warning'><b>air</b></span><br>"
					log_open()
			valve_open = !valve_open
			START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
			. = TRUE

		if("remove_tank")
			if(holding)
				if (valve_open)
					if(get_atmospherics_skill(usr) <= SKILL_LEVEL_UNFAMILIAR)
						release_log += "Holding tank [holding] was removed by [usr] ([usr.ckey]) <b>without closing the valve</b>, venting into the <span class='warning'><b>air</b></span>!<br>"
						log_open(usr)
						to_chat(usr, SPAN_DANGER("You yank \the [holding] free without closing the release valve first—gas hisses out into the room!"))
						playsound(src.loc, 'sound/effects/spray.ogg', 40, 1, -3)
						START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
					else
						valve_open = 0
						release_log += "Valve was <b>closed</b> by [usr] ([usr.ckey]), stopping the transfer into [holding]<br>"
				if(istype(holding, /obj/item/tank))
					holding.manipulated_by = usr.real_name
				usr.put_in_hands(holding)
				holding = null
				. = TRUE

		if("pressure")
			release_pressure = apply_atmos_pressure_precision(usr, text2num(params["pressure"]), ONE_ATMOSPHERE/10, 10*ONE_ATMOSPHERE)
			. = TRUE

		if("relabel")
			if (can_label)
				var/list/colors = list(
					"\[N2O\]" = "redws",
					"\[N2\]" = "red",
					"\[O2\]" = "blue",
					"\[Phoron\]" = "orange",
					"\[CO2\]" = "black",
					"\[Air\]" = "grey",
					"\[Hydrogen\]" = "purple",
					"\[Deuterium\]" = "teal",
					"\[Tritium\]" = "pink",
					"\[Helium\]" = "green",
					"\[Helium-3\]" = "helium3",
					"\[Sulfur Dioxide\]" = "lightgreen",
					"\[Nitrogen Dioxide\]" = "brown",
					"\[Chlorine\]" = "darkyellow",
					"\[Water Vapor\]" = "whitebrs",
					"\[CAUTION\]" = "yellow"
				)
				var/label = tgui_input_list(usr, "Choose canister label.", "Gas Canister", colors)
				if (label)
					src.canister_color = colors[label]
					src.icon_state = colors[label]
					src.name = "Canister: [label]"
				. = TRUE

	add_fingerprint(usr)
	update_icon()

/obj/structure/machinery/portable_atmospherics/canister/do_signaler()
	valve_open = !valve_open
	if(valve_open)
		if(holding)
			release_log += "Valve was <b>opened</b> by a signaler, starting the transfer into [holding]<br>"
		else
			release_log += "Valve was <b>opened</b> by a signaler, starting the transfer into the <span class='warning'><b>air</b></span><br>"
		log_open_userless("a signaler")
		if(!(processing_flags & MACHINERY_PROCESS_SELF))
			START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		process()
	else
		if(holding)
			release_log += "Valve was <b>closed</b> by a signaler, stopping the transfer into [holding]<br>"
		else
			release_log += "Valve was <b>closed</b> by a signaler, stopping the transfer into the <span class='warning'><b>air</b></span><br>"

	update_connected_network()
	update_icon()
	SStgui.update_uis(src)
	START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

/**
 * Dirty way to fill room with gas. However it is a bit easier to do than creating some floor/engine/n2o -rastaf0
 */
/obj/structure/machinery/portable_atmospherics/canister/sleeping_agent/roomfiller/Initialize()
	. = ..()
	air_contents.gas[GAS_N2O] = 9*4000
	addtimer(CALLBACK(src, PROC_REF(fill_room)), 1 SECONDS)

/obj/structure/machinery/portable_atmospherics/canister/sleeping_agent/roomfiller/proc/fill_room()
	var/turf/simulated/location = src.loc
	if (istype(src.loc))
		while (!location.air)
			sleep(10)
		location.assume_air(air_contents)
		air_contents = new

/obj/structure/machinery/portable_atmospherics/canister/nitrogen/Initialize()
	. = ..()
	src.air_contents.adjust_gas(GAS_NITROGEN, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/nitrogen/prechilled/Initialize()
	. = ..()
	src.air_contents.temperature = 80

/obj/structure/machinery/portable_atmospherics/canister/carbon_dioxide/Initialize()
	. = ..()
	src.air_contents.adjust_gas(GAS_CO2, MolesForPressure())

/obj/structure/machinery/portable_atmospherics/canister/air/Initialize()
	. = ..()
	var/list/air_mix = StandardAirMix()
	src.air_contents.adjust_multi(GAS_OXYGEN, air_mix[GAS_OXYGEN], GAS_NITROGEN, air_mix[GAS_NITROGEN])

/obj/structure/machinery/portable_atmospherics/canister/air/cold/Initialize()
	. = ..()
	src.air_contents.temperature = 283

/obj/structure/machinery/portable_atmospherics/canister/air/warm/Initialize()
	. = ..()
	src.air_contents.temperature = 303.15

/obj/structure/machinery/portable_atmospherics/canister/deuttrit/Initialize()
	. = ..()
	src.air_contents.adjust_gas(GAS_DEUTERIUM, MolesForPressure())
	src.air_contents.adjust_gas(GAS_TRITIUM, MolesForPressure()/3)
