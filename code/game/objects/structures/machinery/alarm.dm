////////////////////////////////////////
//CONTAINS: Air Alarms//
////////////////////////////////////////

#define AALARM_MODE_SCRUBBING	1
/// Like scrubbing, but faster.
#define AALARM_MODE_REPLACEMENT	2
/// Constantly sucks all air
#define AALARM_MODE_PANIC		3
/// Sucks out all air, then refill and switches to scrubbing
#define AALARM_MODE_CYCLE		4
/// Emergency fill
#define AALARM_MODE_FILL		5
/// Shuts it all down.
#define AALARM_MODE_OFF			6

#define AALARM_REPORT_TIMEOUT 100

#define RCON_NO		1
#define RCON_AUTO	2
#define RCON_YES	3

#define MAX_TEMPERATURE 90
#define MIN_TEMPERATURE -40

/**
 * Get the danger level of a zone
 *
 * * RETURN_VALUE - The variable to store the return value
 * * current_value - The current value to check the danger-ness against
 * * danger_levels - A list with the danger levels
 */
#define ALARM_GET_DANGER_LEVEL(RETURN_VALUE, current_value, danger_levels)\
	if((current_value > danger_levels[4] && danger_levels[4] > 0) || current_value < danger_levels[1]){\
		RETURN_VALUE = 2;\
	}\
	else if((current_value > danger_levels[3] && danger_levels[3] > 0) || current_value < danger_levels[2]){\
		RETURN_VALUE = 1;\
	}\
	else{\
		RETURN_VALUE = 0;\
	}

/**
 * Get the overall danger level of the environment
 *
 * * RETURN_VALUE - The variable to store the return value
 * * environment - A `/datum/gas_mixture` to perform the danger level calculation against
 */
#define ALARM_GET_OVERALL_DANGER_LEVEL(RETURN_VALUE, environment)\
	do {\
		var/partial_pressure = R_IDEAL_GAS_EQUATION*environment.temperature/environment.volume;\
		var/other_moles = 0;\
		for(var/g in trace_gas){\
			other_moles += environment.gas[g];\
		}\
		ALARM_GET_DANGER_LEVEL(pressure_dangerlevel, XGM_PRESSURE(environment), TLV["pressure"]);\
		ALARM_GET_DANGER_LEVEL(oxygen_dangerlevel, environment.gas[GAS_OXYGEN]*partial_pressure, TLV[GAS_OXYGEN]);\
		ALARM_GET_DANGER_LEVEL(co2_dangerlevel, environment.gas[GAS_CO2]*partial_pressure, TLV[GAS_CO2]);\
		ALARM_GET_DANGER_LEVEL(phoron_dangerlevel, environment.gas[GAS_PHORON]*partial_pressure, TLV[GAS_PHORON]);\
		ALARM_GET_DANGER_LEVEL(hydrogen_dangerlevel, environment.gas[GAS_HYDROGEN]*partial_pressure, TLV[GAS_HYDROGEN]);\
		ALARM_GET_DANGER_LEVEL(chlorine_dangerlevel, environment.gas[GAS_CHLORINE]*partial_pressure, TLV[GAS_CHLORINE]);\
		ALARM_GET_DANGER_LEVEL(temperature_dangerlevel, environment.temperature, TLV["temperature"]);\
		ALARM_GET_DANGER_LEVEL(other_dangerlevel, other_moles*partial_pressure, TLV["other"]);\
		\
		RETURN_VALUE = max(\
		pressure_dangerlevel,\
		oxygen_dangerlevel,\
		co2_dangerlevel,\
		phoron_dangerlevel,\
		hydrogen_dangerlevel,\
		chlorine_dangerlevel,\
		other_dangerlevel,\
		temperature_dangerlevel\
		);\
	} while (FALSE)

#define PRESET_NORTH \
dir = NORTH; \
pixel_y = 21;

#define PRESET_SOUTH \
dir = SOUTH; \
pixel_y = -3;

#define PRESET_WEST \
dir = WEST; \
pixel_x = -10;

#define PRESET_EAST \
dir = EAST; \
pixel_x = 10;

/// All air alarms in area are connected via magic
/area
	var/list/air_vent_names = list()
	var/list/air_scrub_names = list()
	var/list/air_vent_info = list()
	var/list/air_scrub_info = list()

/obj/structure/machinery/alarm
	name = "alarm"
	desc = "A device that controls the local air regulation machinery and informs you when you're breathing vacuum."
	icon = 'icons/obj/monitors.dmi'
	icon_state = "alarmp"
	anchored = 1
	idle_power_usage = 90
	active_power_usage = 1500 //For heating/cooling rooms. 1000 joules equates to about 1 degree every 2 seconds for a single tile of air.
	power_channel = AREA_USAGE_ENVIRON
	req_one_access = list(/datum/access/horizon/atmospherics::id, /datum/access/horizon/engine_equip::id)
	clicksound = SFX_BUTTON
	clickvol = 30
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED

	var/alarm_id = null
	var/frequency = 1439
	/// Whether to use automatic breach detection or not
	var/breach_detection = 1
	//var/skipprocess = 0 //Experimenting
	var/alarm_frequency = 1437
	/// If true, RCON is enabled. If false, RCON has been disabled.
	var/rcon_setting = TRUE
	var/locked = 1
	var/aidisabled = 0
	var/shorted = 0
	/// If true, power usage & temperature regulation power is increased
	var/highpower = FALSE

	var/datum/wires/alarm/wires

	var/mode = AALARM_MODE_SCRUBBING
	var/area_uid
	var/area/alarm_area
	/// Display name
	var/alarm_area_name
	/// FULL area name- only used internally in the TGUI for searches, and cached here. Dumb I know but it works.
	var/alarm_area_name_full
	/// 2 is built, 1 is building, 0 is frame.
	var/buildstage = 2

	var/target_temperature = T0C+20
	var/regulating_temperature = 0

	var/datum/radio_frequency/radio_connection

	var/list/TLV = list()
	/// List of other gases that this air alarm is able to detect
	var/list/trace_gas = list(GAS_N2O)

	var/danger_level = 0
	var/pressure_dangerlevel = 0
	var/oxygen_dangerlevel = 0
	var/co2_dangerlevel = 0
	var/phoron_dangerlevel = 0
	var/hydrogen_dangerlevel = 0
	var/chlorine_dangerlevel = 0
	var/temperature_dangerlevel = 0
	var/other_dangerlevel = 0

	var/report_danger_level = 1

	var/global/image/alarm_overlay

	//Used to cache the previous gas mixture result, and evaluate if we can skip processing or not
	var/previous_environment_group_multiplier = null
	var/previous_environment_temperature = null
	var/previous_environment_total_moles = null
	var/previous_environment_volume = null
	var/list/previous_environment_gas = list()

/obj/structure/machinery/alarm/north
	PRESET_NORTH

/obj/structure/machinery/alarm/east
	PRESET_EAST

/obj/structure/machinery/alarm/west
	PRESET_WEST

/obj/structure/machinery/alarm/south
	PRESET_SOUTH

/obj/structure/machinery/alarm/nobreach
	breach_detection = 0
	desc = "A device that controls the local air regulation machinery."

/obj/structure/machinery/alarm/nobreach/north
	PRESET_NORTH

/obj/structure/machinery/alarm/nobreach/east
	PRESET_EAST

/obj/structure/machinery/alarm/nobreach/west
	PRESET_WEST

/obj/structure/machinery/alarm/nobreach/south
	PRESET_SOUTH

/obj/structure/machinery/alarm/monitor
	report_danger_level = 0
	breach_detection = 0
	desc = "A device that controls the local air regulation machinery."

/obj/structure/machinery/alarm/monitor/north
	PRESET_NORTH

/obj/structure/machinery/alarm/monitor/east
	PRESET_EAST

/obj/structure/machinery/alarm/monitor/west
	PRESET_WEST

/obj/structure/machinery/alarm/monitor/south
	PRESET_SOUTH

/obj/structure/machinery/alarm/server
	req_one_access = list(/datum/access/horizon/rd::id, /datum/access/horizon/atmospherics::id, /datum/access/horizon/engine_equip::id)
	target_temperature = 80
	desc = "A device that controls the local air regulation machinery. This one is designed for use in small server compartments."
	highpower = 1

/obj/structure/machinery/alarm/server/north
	PRESET_NORTH

/obj/structure/machinery/alarm/server/east
	PRESET_EAST

/obj/structure/machinery/alarm/server/west
	PRESET_WEST

/obj/structure/machinery/alarm/server/south
	PRESET_SOUTH

/obj/structure/machinery/alarm/tcom
	desc = "A device that controls the local air regulation machinery. This one is designed for use in server halls."
	req_access = list(/datum/access/horizon/tcomsat::id)
	highpower = 1

/obj/structure/machinery/alarm/tcom/north
	PRESET_NORTH

/obj/structure/machinery/alarm/tcom/east
	PRESET_EAST

/obj/structure/machinery/alarm/tcom/west
	PRESET_WEST

/obj/structure/machinery/alarm/tcom/south
	PRESET_SOUTH

/obj/structure/machinery/alarm/freezer
	req_one_access = list(/datum/access/horizon/galley::id, /datum/access/horizon/atmospherics::id, /datum/access/horizon/engine_equip::id)
	highpower = 1
	target_temperature = T0C - 20

/obj/structure/machinery/alarm/freezer/north
	PRESET_NORTH

/obj/structure/machinery/alarm/freezer/east
	PRESET_EAST

/obj/structure/machinery/alarm/freezer/west
	PRESET_WEST

/obj/structure/machinery/alarm/freezer/south
	PRESET_SOUTH

/obj/structure/machinery/alarm/cold
	target_temperature = T0C + 5

/obj/structure/machinery/alarm/cold/north
	PRESET_NORTH

/obj/structure/machinery/alarm/cold/east
	PRESET_EAST

/obj/structure/machinery/alarm/cold/west
	PRESET_WEST

/obj/structure/machinery/alarm/cold/south
	PRESET_SOUTH

/obj/structure/machinery/alarm/warm
	target_temperature = T20C + 10

/obj/structure/machinery/alarm/warm/north
	PRESET_NORTH

/obj/structure/machinery/alarm/warm/east
	PRESET_EAST

/obj/structure/machinery/alarm/warm/west
	PRESET_WEST

/obj/structure/machinery/alarm/warm/south
	PRESET_SOUTH

/// Alarm preset with no access requirement.
/// Intended for offships, away sites, and the like.
/obj/structure/machinery/alarm/noid
	req_access = null
	req_one_access = null

/obj/structure/machinery/alarm/noid/north
	PRESET_NORTH

/obj/structure/machinery/alarm/noid/east
	PRESET_EAST

/obj/structure/machinery/alarm/noid/west
	PRESET_WEST

/obj/structure/machinery/alarm/noid/south
	PRESET_SOUTH

/// Air alarm parent objs for Horizon shuttles. Handles access control without needing to manually override anything in mapping.
/obj/structure/machinery/alarm/shuttle
	desc = "A device that controls the local air regulation machinery. This one is designed for use in shuttles."
	req_access = null
	highpower = 1

/obj/structure/machinery/alarm/shuttle/north
	PRESET_NORTH

/obj/structure/machinery/alarm/shuttle/east
	PRESET_EAST

/obj/structure/machinery/alarm/shuttle/west
	PRESET_WEST

/obj/structure/machinery/alarm/shuttle/south
	PRESET_SOUTH

/// Assigns req_one_access perms associated with the area of the shuttle its mapped in.
/obj/structure/machinery/alarm/shuttle/Initialize()
	. = ..()
	var/area = get_area(src)

	if(istype(area, /area/horizon/shuttle/intrepid))
		req_one_access = list(/datum/access/horizon/engine_equip::id, /datum/access/horizon/atmospherics::id, /datum/access/horizon/intrepid::id)
	if(istype(area, /area/horizon/shuttle/quark))
		req_one_access = list(/datum/access/horizon/engine_equip::id, /datum/access/horizon/atmospherics::id, /datum/access/horizon/quark::id)
	if(istype(area, /area/horizon/shuttle/mining))
		req_one_access = list(/datum/access/horizon/engine_equip::id, /datum/access/horizon/atmospherics::id, /datum/access/horizon/spark::id)
	if(istype(area, /area/horizon/shuttle/canary))
		req_one_access = list(/datum/access/horizon/engine_equip::id, /datum/access/horizon/atmospherics::id, /datum/access/horizon/canary::id)


/obj/structure/machinery/alarm/server/Initialize()
	. = ..()
	TLV[GAS_OXYGEN] =			list(-1.0, -1.0,-1.0,-1.0) // Partial pressure, kpa
	TLV[GAS_CO2] = 				list(-1.0, -1.0,   5,  10) // Partial pressure, kpa
	TLV[GAS_PHORON] =			list(-1.0, -1.0, 0.2, 0.5) // Partial pressure, kpa
	TLV[GAS_HYDROGEN] = 		list(-1.0, -1.0, 0.2, 0.5) // Partial pressure, kpa
	TLV["other"] =			list(-1.0, -1.0, 0.5, 1.0) // Partial pressure, kpa
	TLV["pressure"] =		list(0,ONE_ATMOSPHERE*0.10,ONE_ATMOSPHERE*1.40,ONE_ATMOSPHERE*1.60) /* kpa */
	TLV["temperature"] =	list(20, 40, 140, 160) // K

//For colder alarms, allowing pressure to drop a bit below normal is necessary. Pressure fluctuates downwards
//While temperature stabilises.

/**
 * Kitchen freezer
 */
/obj/structure/machinery/alarm/freezer/Initialize()
	. = ..()
	TLV[GAS_OXYGEN] = list(16, 17, 135, 140) // Partial pressure, kpa
	TLV["pressure"] = list(ONE_ATMOSPHERE*0.50,ONE_ATMOSPHERE*0.70,ONE_ATMOSPHERE*1.10,ONE_ATMOSPHERE*1.20)
	TLV["temperature"] = list(0, 0, 273, T0C+40) // No lower limits. Alarm above 0c. Major alarm at harmful heat

/**
 * Refridgerated area, cold but above-freezing
 */
/obj/structure/machinery/alarm/cold/Initialize()
	. = ..()
	TLV["pressure"] =		list(ONE_ATMOSPHERE*0.70,ONE_ATMOSPHERE*0.80,ONE_ATMOSPHERE*1.10,ONE_ATMOSPHERE*1.20) /* kpa */
	TLV["temperature"] =	list(247, 273, 288, T0C+40) // Shouldn't go below 0

/obj/structure/machinery/alarm/Destroy()
	radio_connection = null
	qdel(wires)
	wires = null
	return ..()

/obj/structure/machinery/alarm/LateInitialize()
	. = ..()
	if(buildstage == 2 && alarm_area)
		apply_mode()

/obj/structure/machinery/alarm/Initialize(mapload, var/dir, var/building = 0)
	. = ..()

	if(building)
		if(dir)
			src.set_dir(dir)
		buildstage = 0
		panel_open = 1
		update_use_power(POWER_USE_OFF)

		update_icon()
		set_pixel_offsets()
		return

	first_run()
	radio_connection = SSradio.return_frequency(frequency)

	if(!mapload)
		set_pixel_offsets()

	update_icon()

	return INITIALIZE_HINT_LATELOAD

/obj/structure/machinery/alarm/set_pixel_offsets()
	pixel_x = ((src.dir & (NORTH|SOUTH)) ? 0 : (src.dir == EAST ? 10 : -10))
	pixel_y = ((src.dir & (NORTH|SOUTH)) ? (src.dir == NORTH ? 21 : -4) : 0)

/obj/structure/machinery/alarm/proc/first_run()
	alarm_area = get_area(src)
	// Just directional indicators, if any
	alarm_area_name = get_area_display_name(alarm_area, FALSE, FALSE, FALSE, TRUE)
	alarm_area_name_full = get_area_display_name(alarm_area)
	area_uid = alarm_area.uid
	if (name == "alarm")
		if (highpower)
			name = "[alarm_area_name] High-Power Air Alarm"
		else
			name = "[alarm_area_name] Air Alarm"

	if(!wires)
		wires = new(src)

	if (highpower)
		change_power_consumption(active_power_usage * 6, POWER_USE_ACTIVE)
		change_power_consumption(idle_power_usage * 3, POWER_USE_IDLE)

	// breathable air according to human/Life()
	TLV[GAS_OXYGEN] =			list(16, 19, 135, 140) // Partial pressure, kpa
	TLV[GAS_CO2] = 				list(-1.0, -1.0, 5, 10) // Partial pressure, kpa
	TLV[GAS_PHORON] =			list(-1.0, -1.0, 0.2, 0.5) // Partial pressure, kpa
	TLV[GAS_HYDROGEN] =			list(-1.0, -1.0, 0.2, 0.5) // Partial pressure, kpa
	TLV[GAS_CHLORINE] =			list(-1.0, -1.0, 0.2, 0.5) // Partial pressure, kpa
	TLV["other"] =			list(-1.0, -1.0, 0.5, 1.0) // Partial pressure, kpa
	TLV["pressure"] =		list(ONE_ATMOSPHERE*0.80,ONE_ATMOSPHERE*0.90,ONE_ATMOSPHERE*1.10,ONE_ATMOSPHERE*1.20) /* kpa */
	TLV["temperature"] =	list(T0C-26, T0C, T0C+40, T0C+66) // K

/obj/structure/machinery/alarm/process(seconds_per_tick)
	if((stat & (NOPOWER|BROKEN)) || shorted || buildstage != 2)
		return

	var/turf/simulated/location = loc
	if(!istype(location))	return//returns if loc is not simulated

	var/datum/gas_mixture/environment = location.return_air()

	var/is_same_environment = TRUE
	for(var/k in environment.gas)
		if(environment.gas[k] != previous_environment_gas[k])
			is_same_environment = FALSE
			previous_environment_gas = environment.gas.Copy()
			break
	if(is_same_environment)
		if(	(environment.temperature != previous_environment_temperature) ||\
			(environment.group_multiplier != previous_environment_group_multiplier) ||\
			(environment.total_moles != previous_environment_total_moles) ||\
			(environment.volume != previous_environment_volume)
		)
			is_same_environment = FALSE
			previous_environment_group_multiplier = environment.group_multiplier
			previous_environment_temperature = environment.temperature
			previous_environment_total_moles = environment.total_moles
			previous_environment_volume = environment.volume

	if(is_same_environment)
		return

	//Handle temperature adjustment here.
	handle_heating_cooling(environment, seconds_per_tick)

	var/old_level = danger_level
	var/old_pressurelevel = pressure_dangerlevel
	ALARM_GET_OVERALL_DANGER_LEVEL(danger_level, environment)

	if (old_level != danger_level)
		apply_danger_level(danger_level)

	if (old_pressurelevel != pressure_dangerlevel)
		if (breach_detected())
			mode = AALARM_MODE_OFF
			apply_mode()

	if (mode==AALARM_MODE_CYCLE && XGM_PRESSURE(environment)<ONE_ATMOSPHERE*0.05)
		mode=AALARM_MODE_FILL
		apply_mode()

	return

/obj/structure/machinery/alarm/proc/handle_heating_cooling(datum/gas_mixture/environment, seconds_per_tick)
	var/danger_level = null
	ALARM_GET_DANGER_LEVEL(danger_level, target_temperature, TLV["temperature"])

	if (!regulating_temperature)
		//check for when we should start adjusting temperature
		if(!danger_level && abs(environment.temperature - target_temperature) > 2.0)
			update_use_power(POWER_USE_ACTIVE)
			regulating_temperature = 1
			visible_message("\The [src] clicks as it starts [environment.temperature > target_temperature ? "cooling" : "heating"] the compartment.",\
			blind_message = "You hear a click and a faint electronic hum.", visible_message_flags = LOCAL_MESSAGE)
			update_icon()
	else
		//check for when we should stop adjusting temperature
		if (danger_level || abs(environment.temperature - target_temperature) <= 0.5)
			update_use_power(POWER_USE_IDLE)
			regulating_temperature = 0
			visible_message("\The [src] clicks quietly as it stops [environment.temperature > target_temperature ? "cooling" : "heating"] the compartment.",\
			blind_message = "You hear a click as a faint electronic humming stops.", visible_message_flags = LOCAL_MESSAGE)
			update_icon()

	if (regulating_temperature)
		//Unnecessary checks removed, duplication of effort

		var/datum/gas_mixture/gas
		gas = environment.remove(seconds_per_tick * 0.25*environment.total_moles)
		if(gas)

			if (gas.temperature <= target_temperature)	//gas heating
				var/energy_used = min( gas.get_thermal_energy_change(target_temperature) , active_power_usage * seconds_per_tick)

				gas.add_thermal_energy(energy_used)
				//use_power(energy_used, AREA_USAGE_ENVIRON) //handle by update_use_power instead
			else	//gas cooling
				var/heat_transfer = min(abs(gas.get_thermal_energy_change(target_temperature)), active_power_usage * seconds_per_tick)

				//Assume the heat is being pumped into the hull which is fixed at 20 C
				//none of this is really proper thermodynamics but whatever

				var/cop = gas.temperature/T20C	//coefficient of performance -> power used = heat_transfer/cop

				heat_transfer = min(heat_transfer, cop * active_power_usage * seconds_per_tick)	//this ensures that we don't use more than active_power_usage amount of power

				heat_transfer = -gas.add_thermal_energy(-heat_transfer)	//get the actual heat transfer

				//use_power(heat_transfer / cop, AREA_USAGE_ENVIRON)	//handle by update_use_power instead

			environment.merge(gas)

/**
 * Returns whether this air alarm thinks there is a breach, given the sensors that are available to it.
 */
/obj/structure/machinery/alarm/proc/breach_detected()
	var/turf/simulated/location = loc

	if(!istype(location))
		return 0

	if(breach_detection	== 0)
		return 0

	var/datum/gas_mixture/environment = location.return_air()
	var/environment_pressure = XGM_PRESSURE(environment)
	var/pressure_levels = TLV["pressure"]

	if (environment_pressure <= pressure_levels[1])		//low pressures
		if (!(mode == AALARM_MODE_PANIC || mode == AALARM_MODE_CYCLE))
			return 1

	return 0

/obj/structure/machinery/alarm/update_icon()
	ClearOverlays()
	if(buildstage < 2)
		icon_state = "alarm_b[buildstage + 1]"
		set_light(0)
		return

	icon_state = "alarmp"

	if(panel_open)
		icon_state = "alarmx"
		set_light(0)
		return

	if((stat & (NOPOWER|BROKEN)) || shorted)
		AddOverlays("alarm_fan_off")
		set_light(0)
		return

	var/icon_level = danger_level
	if(alarm_area?.atmosalm)
		icon_level = max(icon_level, 1)	//if there's an atmos alarm but everything is okay locally, no need to go past yellow

	alarm_overlay = image(icon, "alarm[icon_level]")
	AddOverlays(alarm_overlay)

	emissive_overlay = emissive_appearance(icon, "alarm[icon_level]", src)
	AddOverlays(emissive_overlay)

	var/new_color = null
	switch(icon_level)
		if (0)
			new_color = COLOR_LIME
		if (1)
			new_color = COLOR_SUN
		if (2)
			new_color = COLOR_RED_LIGHT

	if(light_color != new_color)
		set_light(L_WALLMOUNT_RANGE, L_WALLMOUNT_POWER, new_color)

	if(regulating_temperature)
		AddOverlays("alarm_fan_on")
	else
		AddOverlays("alarm_fan_off")

/obj/structure/machinery/alarm/proc/refresh_all()
	for(var/id_tag in alarm_area.air_vent_names)
		var/list/I = alarm_area.air_vent_info[id_tag]
		if (I && I["timestamp"]+AALARM_REPORT_TIMEOUT/2 > world.time)
			continue
		send_signal(id_tag, list("status") )
	for(var/id_tag in alarm_area.air_scrub_names)
		var/list/I = alarm_area.air_scrub_info[id_tag]
		if (I && I["timestamp"]+AALARM_REPORT_TIMEOUT/2 > world.time)
			continue
		send_signal(id_tag, list("status"))

/**
 * Sends signal 'command' to 'target'. Returns 0 if no radio connection, 1 otherwise
 */
/obj/structure/machinery/alarm/proc/send_signal(var/target, var/list/command)
	if(!radio_connection)
		return 0

	var/datum/signal/signal = new
	signal.transmission_method = TRANSMISSION_RADIO
	signal.source = src

	signal.data = command
	signal.data["tag"] = target
	signal.data["sigtype"] = "command"

	radio_connection.post_signal(src, signal, RADIO_FROM_AIRALARM)

	return 1

/obj/structure/machinery/alarm/proc/apply_mode()
	if(!alarm_area)
		return

	//propagate mode to other air alarms in the area
	//TODO: make it so that players can choose between applying the new mode to the room they are in (related area) vs the entire alarm area
	for (var/obj/structure/machinery/alarm/AA in alarm_area)
		AA.mode = mode

	switch(mode)
		if(AALARM_MODE_SCRUBBING)
			for(var/device_id in alarm_area.air_scrub_names)
				send_signal(device_id, list("power"= 1, "co2_scrub"= 1, "scrubbing"= 1, "panic_siphon"= 0) )
			for(var/device_id in alarm_area.air_vent_names)
				send_signal(device_id, list("power"= 1, "checks"= "default", "set_external_pressure"= "default") )

		if(AALARM_MODE_PANIC, AALARM_MODE_CYCLE)
			for(var/device_id in alarm_area.air_scrub_names)
				send_signal(device_id, list("power"= 1, "panic_siphon"= 1) )
			for(var/device_id in alarm_area.air_vent_names)
				send_signal(device_id, list("power"= 0) )

		if(AALARM_MODE_REPLACEMENT)
			for(var/device_id in alarm_area.air_scrub_names)
				send_signal(device_id, list("power"= 1, "panic_siphon"= 1) )
			for(var/device_id in alarm_area.air_vent_names)
				send_signal(device_id, list("power"= 1, "checks"= "default", "set_external_pressure"= "default") )

		if(AALARM_MODE_FILL)
			for(var/device_id in alarm_area.air_scrub_names)
				send_signal(device_id, list("power"= 0) )
			for(var/device_id in alarm_area.air_vent_names)
				send_signal(device_id, list("power"= 1, "checks"= "default", "set_external_pressure"= "default") )

		if(AALARM_MODE_OFF)
			for(var/device_id in alarm_area.air_scrub_names)
				send_signal(device_id, list("power"= 0) )
			for(var/device_id in alarm_area.air_vent_names)
				send_signal(device_id, list("power"= 0) )

/obj/structure/machinery/alarm/proc/apply_danger_level(var/new_danger_level)
	if (report_danger_level && alarm_area.atmosalert(new_danger_level, src))
		post_alert(new_danger_level)

	update_icon()

/obj/structure/machinery/alarm/proc/post_alert(alert_level)
	var/datum/radio_frequency/frequency = SSradio.return_frequency(alarm_frequency)
	if(!frequency)
		return

	var/datum/signal/alert_signal = new
	alert_signal.source = src
	alert_signal.transmission_method = TRANSMISSION_RADIO
	alert_signal.data["zone"] = alarm_area_name
	alert_signal.data["type"] = "Atmospheric"

	if(alert_level==2)
		alert_signal.data["alert"] = "severe"
	else if (alert_level==1)
		alert_signal.data["alert"] = "minor"
	else if (alert_level==0)
		alert_signal.data["alert"] = "clear"

	frequency.post_signal(src, alert_signal)

/obj/structure/machinery/alarm/proc/is_alarming()
	return max(danger_level, alarm_area?.atmosalm) > 0

/obj/structure/machinery/alarm/proc/is_remote_user(mob/user)
	if(!user)
		return FALSE
	for(var/datum/tgui/open_tgui in user.tgui_open_uis)
		if(open_tgui.interface == "AtmosAlarmControl")
			return TRUE
	return FALSE

/obj/structure/machinery/alarm/proc/is_unlocked_for(mob/user)
	if(is_remote_user(user) && rcon_setting)
		return TRUE
	return !locked || issilicon(user)

/obj/structure/machinery/alarm/attack_ai(mob/user)
	if(!ai_can_interact(user))
		return
	ui_interact(user)

/obj/structure/machinery/alarm/attack_hand(mob/user)
	. = ..()
	if (.)
		return
	return interact(user)

/obj/structure/machinery/alarm/interact(mob/user)
	ui_interact(user)
	if (panel_open)
		wires.interact(user)

/obj/structure/machinery/alarm/ui_interact(mob/user, datum/tgui/ui)
	if(buildstage != 2)
		return
	if(aidisabled && isAI(user))
		to_chat(user, SPAN_WARNING("AI control for \the [src] interface has been disabled."))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AirAlarm")
		ui.open()

/obj/structure/machinery/alarm/ui_data(mob/user)
	var/list/data = list()

	// Status
	var/turf/location = get_turf(src)
	var/list/environment_data = list()
	data["has_environment"] = FALSE
	if(istype(location))
		var/datum/gas_mixture/environment = location.return_air()
		var/total = environment.total_moles
		data["has_environment"] = !!total
		if(total)
			var/pressure = XGM_PRESSURE(environment)
			environment_data += list(list("name" = "Pressure",        "value" = pressure,                                  "unit" = "kPa", "danger_level" = pressure_dangerlevel))
			environment_data += list(list("name" = "Oxygen",          "value" = environment.gas[GAS_OXYGEN] / total * 100, "unit" = "%",   "danger_level" = oxygen_dangerlevel))
			environment_data += list(list("name" = "Carbon Dioxide",  "value" = environment.gas[GAS_CO2] / total * 100,    "unit" = "%",   "danger_level" = co2_dangerlevel))
			environment_data += list(list("name" = "Phoron",          "value" = environment.gas[GAS_PHORON] / total * 100, "unit" = "%",   "danger_level" = phoron_dangerlevel))
			environment_data += list(list("name" = "Hydrogen",        "value" = environment.gas[GAS_HYDROGEN] / total * 100,"unit" = "%",  "danger_level" = hydrogen_dangerlevel))
			environment_data += list(list("name" = "Chlorine",        "value" = environment.gas[GAS_CHLORINE] / total * 100,"unit" = "%",  "danger_level" = chlorine_dangerlevel))
			environment_data += list(list("name" = "Temperature",     "value" = environment.temperature,                   "unit" = "K",   "danger_level" = temperature_dangerlevel))
	data["environment"] = environment_data
	data["total_danger"] = danger_level
	data["atmos_alarm"] = alarm_area.atmosalm
	data["target_temperature"] = round(target_temperature - T0C, 0.1)

	// Access
	data["locked"] = !is_unlocked_for(user)
	data["remote_view"] = is_remote_user(user)
	data["shorted"] = shorted
	data["rcon"] = rcon_setting

	// Mode
	data["mode"] = mode
	data["modes"] = list(
		list("name" = "Filtering",    "description" = "Scrubs out contaminants",              "mode" = AALARM_MODE_SCRUBBING,   "danger" = FALSE),
		list("name" = "Replace Air",  "description" = "Siphons out air while replacing",      "mode" = AALARM_MODE_REPLACEMENT, "danger" = FALSE),
		list("name" = "Panic Siphon", "description" = "Siphons air out of the compartment",  "mode" = AALARM_MODE_PANIC,       "danger" = TRUE),
		list("name" = "Cycle",        "description" = "Siphons air before replacing",         "mode" = AALARM_MODE_CYCLE,       "danger" = TRUE),
		list("name" = "Fill",         "description" = "Shuts off scrubbers and opens vents",  "mode" = AALARM_MODE_FILL,        "danger" = FALSE),
		list("name" = "Off",          "description" = "Shuts off vents and scrubbers",        "mode" = AALARM_MODE_OFF,         "danger" = FALSE)
	)

	// Vents
	var/list/vents = list()
	for(var/id_tag in alarm_area.air_vent_names)
		var/list/info = alarm_area.air_vent_info[id_tag]
		if(!info)
			continue
		vents += list(list(
			"id_tag"    = id_tag,
			"long_name" = sanitize(alarm_area.air_vent_names[id_tag]),
			"power"     = info["power"],
			"checks"    = info["checks"],
			"direction" = info["direction"],
			"external"  = info["external"]
		))
	data["vents"] = vents

	// Scrubbers
	var/list/scrubbers = list()
	for(var/id_tag in alarm_area.air_scrub_names)
		var/list/info = alarm_area.air_scrub_info[id_tag]
		if(!info)
			continue
		var/list/scrubber = list(
			"id_tag"    = id_tag,
			"long_name" = sanitize(alarm_area.air_scrub_names[id_tag]),
			"power"     = info["power"],
			"scrubbing" = info["scrubbing"],
			"panic"     = info["panic"],
			"filters"   = list(
				list("name" = "Oxygen",         "command" = "o2_scrub",  "val" = info["filter_o2"]),
				list("name" = "Nitrogen",       "command" = "n2_scrub",  "val" = info["filter_n2"]),
				list("name" = "Carbon Dioxide", "command" = "co2_scrub", "val" = info["filter_co2"]),
				list("name" = "Phoron",         "command" = "tox_scrub", "val" = info["filter_phoron"]),
				list("name" = "Hydrogen",       "command" = "h2_scrub",  "val" = info["filter_h"]),
				list("name" = "Nitrous Oxide",  "command" = "n2o_scrub", "val" = info["filter_n2o"]),
				list("name" = "Chlorine",       "command" = "cl_scrub",  "val" = info["filter_cl"])
			)
		)
		scrubbers += list(scrubber)
	data["scrubbers"] = scrubbers

	// Thresholds
	var/list/thresholds = list()
	var/list/gas_names = list(
		GAS_OXYGEN   = "O\u2082",
		GAS_CO2      = "CO\u2082",
		GAS_PHORON   = "Phoron",
		GAS_HYDROGEN = "Hydrogen",
		GAS_CHLORINE = "Chlorine",
		"other"      = "Other"
	)
	for(var/g in gas_names)
		var/list/tlv = TLV[g]
		var/list/settings = list()
		for(var/i = 1, i <= 4, i++)
			settings += list(list("env" = g, "val" = i, "selected" = tlv[i]))
		thresholds += list(list("name" = gas_names[g], "settings" = settings))

	var/list/pressure_settings = list()
	for(var/i = 1, i <= 4, i++)
		pressure_settings += list(list("env" = "pressure", "val" = i, "selected" = TLV["pressure"][i]))
	thresholds += list(list("name" = "Pressure", "settings" = pressure_settings))

	var/list/temp_settings = list()
	for(var/i = 1, i <= 4, i++)
		temp_settings += list(list("env" = "temperature", "val" = i, "selected" = TLV["temperature"][i]))
	thresholds += list(list("name" = "Temperature", "settings" = temp_settings))

	data["thresholds"] = thresholds

	return data

/obj/structure/machinery/alarm/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(shorted)
		return

	// Actions available without unlocking
	switch(action)
		if("temperature")
			var/list/tlv = TLV["temperature"]
			var/max_temperature = min(tlv[3] - T0C, MAX_TEMPERATURE)
			var/min_temperature = max(tlv[2] - T0C, MIN_TEMPERATURE)
			var/input = tgui_input_number(usr, "What temperature would you like the system to maintain?", "Thermostat Controls", target_temperature - T0C, max_temperature, min_temperature)
			if(isnum(input))
				var/temp = clamp(input, min_temperature, max_temperature)
				if(input > max_temperature || input < min_temperature)
					to_chat(usr, "Temperature must be between [min_temperature]C and [max_temperature]C. Target temperature clamped to [temp]C.")
				target_temperature = clamp(input + T0C, tlv[2], tlv[3])
			else
				to_chat(usr, "Error, input not recognised. Temperature unchanged.")
			return TRUE

	// Actions that require the alarm to be unlocked
	if(!is_unlocked_for(usr))
		return

	switch(action)
		if("command")
			var/device_id = params["id_tag"]
			var/command = params["command"]
			var/list/signal = list()
			switch(command)
				if("set_external_pressure")
					var/input_pressure = tgui_input_number(usr, "What pressure would you like the system to maintain?", "Pressure Controls")
					if(isnum(input_pressure))
						signal[command] = input_pressure
						send_signal(device_id, signal)
				if("reset_external_pressure")
					signal[command] = ONE_ATMOSPHERE
					send_signal(device_id, signal)
				if("power",
					"adjust_external_pressure",
					"checks",
					"o2_scrub",
					"n2_scrub",
					"co2_scrub",
					"tox_scrub",
					"h2_scrub",
					"n2o_scrub",
					"cl_scrub",
					"panic_siphon",
					"scrubbing")
					signal[command] = text2num(params["val"])
					send_signal(device_id, signal)
				if("set_threshold")
					var/env = params["env"]
					var/threshold = text2num(params["threshold"])
					var/list/selected = TLV[env]
					var/list/threshold_names = list("lower bound", "low warning", "high warning", "upper bound")
					var/newval = tgui_input_number(usr, "Enter [threshold_names[threshold]] for [env]. Use -1 to disable.", "Alarm Triggers", selected[threshold], min_value = -1)
					if(isnull(newval))
						return TRUE
					if(!check_atmos_machine_config(usr, src))
						return TRUE
					if(newval < 0)
						selected[threshold] = -1.0
					else if(env == "temperature" && newval > 5000)
						selected[threshold] = 5000
					else if(env == "pressure" && newval > 50 * ONE_ATMOSPHERE)
						selected[threshold] = 50 * ONE_ATMOSPHERE
					else if(env != "temperature" && env != "pressure" && newval > 200)
						selected[threshold] = 200
					else
						selected[threshold] = round(newval, 0.01)
					// Clamp adjacent thresholds to keep ordering valid
					switch(threshold)
						if(1)
							if(selected[1] > selected[2]) selected[2] = selected[1]
							if(selected[1] > selected[3]) selected[3] = selected[1]
							if(selected[1] > selected[4]) selected[4] = selected[1]
						if(2)
							if(selected[1] > selected[2]) selected[1] = selected[2]
							if(selected[2] > selected[3]) selected[3] = selected[2]
							if(selected[2] > selected[4]) selected[4] = selected[2]
						if(3)
							if(selected[1] > selected[3]) selected[1] = selected[3]
							if(selected[2] > selected[3]) selected[2] = selected[3]
							if(selected[3] > selected[4]) selected[4] = selected[3]
						if(4)
							if(selected[1] > selected[4]) selected[1] = selected[4]
							if(selected[2] > selected[4]) selected[2] = selected[4]
							if(selected[3] > selected[4]) selected[3] = selected[4]
					apply_mode()
			return TRUE

		if("atmos_unlock")
			switch(params["value"])
				if("0") alarm_area.air_doors_close()
				if("1") alarm_area.air_doors_open()
			return TRUE

		if("atmos_alarm")
			if(alarm_area.atmosalert(2, src))
				apply_danger_level(2)
			update_icon()
			return TRUE

		if("atmos_reset")
			alarm_reset()
			return TRUE

		if("mode")
			mode = text2num(params["mode"])
			apply_mode()
			return TRUE

/// Lets Atmosphere Control users remotely view alarms.
/obj/structure/machinery/alarm/ui_status(mob/user)
	if(is_remote_user(user) && rcon_setting)
		return UI_INTERACTIVE
	return ..()

/**
 * Resets the area atmospheric alarm. Called by ui_act and directly by atmos_alert computers.
 */
/obj/structure/machinery/alarm/proc/alarm_reset()
	if(alarm_area.atmosalert(0, src))
		apply_danger_level(0)
	update_icon()

/obj/structure/machinery/alarm/attackby(obj/item/attacking_item, mob/user)
	if(!istype(attacking_item, /obj/item/forensics))
		src.add_fingerprint(user)

	switch(buildstage)
		if(2)
			if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)  // Opening that Air Alarm up.
				panel_open = !panel_open
				to_chat(user, SPAN_NOTICE("You [panel_open ? "open" : "close"] the maintenance panel."))
				update_icon()
				return TRUE

			if (panel_open && attacking_item.tool_behaviour == TOOL_WIRECUTTER)
				user.visible_message(SPAN_WARNING("[user] has cut the wires inside \the [src]!"), "You cut the wires inside \the [src].")
				playsound(src.loc, 'sound/items/Wirecutter.ogg', 50, 1)
				new/obj/item/stack/cable_coil(get_turf(src), 5)
				buildstage = 1
				update_use_power(POWER_USE_OFF)
				remove_area_power_relationship()
				update_icon()
				return TRUE

		if(1)
			if(attacking_item.tool_behaviour == TOOL_CABLECOIL)
				var/obj/item/stack/cable_coil/C = attacking_item
				if (C.use(5))
					to_chat(user, SPAN_NOTICE("You wire \the [src]."))
					buildstage = 2
					update_use_power(POWER_USE_IDLE)
					setup_area_power_relationship()
					power_change()
					update_icon()
					first_run()
					radio_connection = SSradio.return_frequency(frequency)
					apply_mode()
				else
					to_chat(user, SPAN_WARNING("You need 5 pieces of cable to do wire \the [src]."))
				return TRUE

			else if(attacking_item.tool_behaviour == TOOL_CROWBAR)
				to_chat(user, "You start prying out the circuit.")
				if(attacking_item.use_tool(src, user, 20, volume = 50))
					to_chat(user, "You pry out the circuit!")
					var/obj/item/airalarm_electronics/circuit = new /obj/item/airalarm_electronics()
					circuit.forceMove(user.loc)
					buildstage = 0
					update_icon()
				return TRUE

		if(0)
			if(istype(attacking_item, /obj/item/airalarm_electronics))
				to_chat(user, "You insert the circuit!")
				qdel(attacking_item)
				buildstage = 1
				update_icon()
				return TRUE

			else if(attacking_item.tool_behaviour == TOOL_WRENCH)
				to_chat(user, "You remove the air alarm assembly from the wall!")
				new /obj/item/frame/air_alarm(get_turf(user))
				attacking_item.play_tool_sound(src.loc, 50)
				qdel(src)
				return TRUE

	return ..()

/obj/structure/machinery/alarm/AltClick(mob/user)
	if(Adjacent(user))
		if(stat & (NOPOWER|BROKEN))
			to_chat(user, SPAN_NOTICE("Nothing happens."))
			return TRUE

		else if(allowed(user))
			locked = !locked
			if(locked)
				playsound(src, 'sound/machines/terminal/terminal_button03.ogg', 35, FALSE)
			else
				playsound(src, 'sound/machines/terminal/terminal_button01.ogg', 35, FALSE)
			balloon_alert(user, locked ? "locked" : "unlocked")
			SStgui.update_uis(src)

		else
			to_chat(user, SPAN_NOTICE("Access denied."))
			playsound(src, 'sound/machines/terminal/terminal_error.ogg', 25, FALSE)
			balloon_alert(user, "access denied!")
		return TRUE

/obj/structure/machinery/alarm/power_change()
	..()
	queue_icon_update()

/obj/structure/machinery/alarm/get_examine_text(mob/user, distance, is_adjacent, infix, suffix)
	. = ..()
	if (buildstage < 2)
		. +=  SPAN_WARNING("It is not wired.")
	if (buildstage < 1)
		. += SPAN_WARNING("The circuit is missing.")
/*
AIR ALARM CIRCUIT
Just a object used in constructing air alarms
*/
/obj/item/airalarm_electronics
	name = "air alarm electronics"
	icon = 'icons/obj/module.dmi'
	icon_state = "door_electronics"
	desc = "Looks like a circuit. Probably is."
	w_class = WEIGHT_CLASS_SMALL
	matter = list(MATERIAL_STEEL = 50, MATERIAL_GLASS = 50)

#undef AALARM_MODE_SCRUBBING
#undef AALARM_MODE_REPLACEMENT
#undef AALARM_MODE_PANIC
#undef AALARM_MODE_CYCLE
#undef AALARM_MODE_FILL
#undef AALARM_MODE_OFF
#undef AALARM_REPORT_TIMEOUT
#undef MAX_TEMPERATURE
#undef MIN_TEMPERATURE

#undef ALARM_GET_DANGER_LEVEL
#undef ALARM_GET_OVERALL_DANGER_LEVEL
#undef PRESET_NORTH
#undef PRESET_SOUTH
#undef PRESET_WEST
#undef PRESET_EAST
