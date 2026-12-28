/obj/structure/machinery/portable_atmospherics
	name = "atmoalter"
	climbable = TRUE
	climb_action_time = 3 SECONDS
	climb_landing_stun = 2
	surface_height = 8
	use_power = POWER_USE_OFF
	var/datum/gas_mixture/air_contents = new

	var/obj/structure/machinery/atmospherics/portables_connector/connected_port
	var/obj/item/tank/holding

	var/volume = 0
	var/destroyed = 0

	var/start_pressure = ONE_ATMOSPHERE
	var/maximum_pressure = 90 * ONE_ATMOSPHERE
	var/connect_automatically = TRUE

/obj/structure/machinery/portable_atmospherics/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance <= 1)
		. += get_portable_atmos_feedback(src, user)

/obj/structure/machinery/portable_atmospherics/Destroy()
	disconnect()
	QDEL_NULL(air_contents)
	QDEL_NULL(holding)
	return ..()

/obj/structure/machinery/portable_atmospherics/Initialize()
	. = ..()

	air_contents.volume = volume
	air_contents.temperature = T20C

	if (connect_automatically)
		var/obj/structure/machinery/atmospherics/portables_connector/port = locate() in loc
		if(port)
			connect(port)

/obj/structure/machinery/portable_atmospherics/canister/Initialize()
	..()

	return INITIALIZE_HINT_LATELOAD

/obj/structure/machinery/portable_atmospherics/canister/LateInitialize()
	. = ..()
	update_icon()

/obj/structure/machinery/portable_atmospherics/process()
	if(!connected_port) //only react when pipe_network will ont it do it for you
		//Allow for reactions
		air_contents.react()
	else
		update_icon()
		SStgui.update_uis(src)

/obj/structure/machinery/portable_atmospherics/proc/StandardAirMix()
	return list(
		GAS_OXYGEN = O2STANDARD * MolesForPressure(),
		GAS_NITROGEN = N2STANDARD *  MolesForPressure())

/obj/structure/machinery/portable_atmospherics/proc/MolesForPressure(var/target_pressure = start_pressure)
	return (target_pressure * air_contents.volume) / (R_IDEAL_GAS_EQUATION * air_contents.temperature)

/obj/structure/machinery/portable_atmospherics/update_icon()
	return null

/obj/structure/machinery/portable_atmospherics/proc/connect(obj/structure/machinery/atmospherics/portables_connector/new_port)
	//Make sure not already connected to something else
	if(connected_port || !new_port || new_port.connected_device)
		return 0

	//Make sure are close enough for a valid connection
	if(new_port.loc != loc)
		return 0

	//Perform the connection
	connected_port = new_port
	connected_port.connected_device = src
	connected_port.toggle_process()
	START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)

	anchored = 1 //Prevent movement

	//Actually enforce the air sharing
	var/datum/pipe_network/network = connected_port.return_network(src)
	if(network && !network.gases.Find(air_contents))
		network.gases += air_contents
		network.update = 1

	return 1

/obj/structure/machinery/portable_atmospherics/proc/disconnect()
	if(!connected_port)
		return 0

	var/datum/pipe_network/network = connected_port.return_network(src)
	if(network)
		network.gases -= air_contents

	anchored = 0
	if(connected_port)
		connected_port.connected_device = null
		connected_port.toggle_process()

	connected_port = null

	return 1

/obj/structure/machinery/portable_atmospherics/proc/update_connected_network()
	if(!connected_port)
		return

	var/datum/pipe_network/network = connected_port.return_network(src)
	if (network)
		network.update = 1

// This exists because for stupid reasons these machines touch air directly instead of respecting an air tank's procs.
/obj/structure/machinery/portable_atmospherics/Exited(atom/movable/gone, direction)
	. = ..()
	if(gone == holding)
		if(istype(gone, /obj/item/tank))
			var/obj/item/tank/T = gone
			T.update_icon()
		holding = null

/obj/structure/machinery/portable_atmospherics/attackby(obj/item/attacking_item, mob/user)
	if ((istype(attacking_item, /obj/item/tank) && !( src.destroyed )))
		if (src.holding)
			return TRUE
		var/obj/item/tank/T = attacking_item
		user.drop_from_inventory(T,src)
		src.holding = T
		update_icon()
		SStgui.update_uis(src)
		START_PROCESSING_MACHINE(src, MACHINERY_PROCESS_SELF)
		return TRUE

	else if (attacking_item.tool_behaviour == TOOL_WRENCH || istype(attacking_item, /obj/item/pipewrench))
		var/connect_delay = get_portable_connect_delay(user)
		if(connected_port)
			if(connect_delay > 0)
				if(!attacking_item.use_tool(src, user, connect_delay, volume = 50))
					return TRUE
				if(QDELETED(src) || !connected_port)
					return TRUE
			else
				attacking_item.play_tool_sound(get_turf(src), 50)
			disconnect()
			to_chat(user, SPAN_NOTICE("You disconnect \the [src] from the port."))
			update_icon()
			SStgui.update_uis(src)
			return TRUE
		else
			var/obj/structure/machinery/atmospherics/portables_connector/possible_port = locate(/obj/structure/machinery/atmospherics/portables_connector/) in loc
			if(possible_port)
				if(connect_delay > 0)
					if(!attacking_item.use_tool(src, user, connect_delay, volume = 50))
						return TRUE
					if(QDELETED(src) || QDELETED(possible_port) || possible_port.loc != loc)
						return TRUE
				else
					attacking_item.play_tool_sound(get_turf(src), 50)
				if(connect(possible_port))
					to_chat(user, SPAN_NOTICE("You connect \the [src] to the port."))
					update_icon()
					SStgui.update_uis(src)
					return TRUE
				else
					to_chat(user, SPAN_NOTICE("\The [src] failed to connect to the port."))
					return TRUE
			else
				to_chat(user, SPAN_NOTICE("Nothing happens."))
				return TRUE

	else if ((istype(attacking_item, /obj/item/analyzer)) && Adjacent(user))
		var/obj/item/analyzer/A = attacking_item
		A.analyze_gases(src, user)
		return TRUE

	return ..()


/obj/structure/machinery/portable_atmospherics/powered
	var/power_rating
	var/power_losses
	var/last_power_draw = 0
	var/obj/item/cell/cell

/obj/structure/machinery/portable_atmospherics/powered/Destroy()
	QDEL_NULL(cell)
	return ..()

/obj/structure/machinery/portable_atmospherics/powered/powered()
	if(use_power) //using area power
		return ..()
	if(cell && cell.charge)
		return 1
	return 0

/obj/structure/machinery/portable_atmospherics/powered/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/cell))
		if(cell)
			to_chat(user, "There is already a power cell installed.")
			return TRUE

		var/obj/item/cell/C = attacking_item

		user.drop_from_inventory(C,src)
		C.add_fingerprint(user)
		cell = C
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] opens the panel on [src] and inserts [C]."),
								SPAN_NOTICE("You open the panel on [src] and insert [C]."))

		power_change()
		SStgui.update_uis(src)
		return TRUE

	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(!cell)
			to_chat(user, SPAN_WARNING("There is no power cell installed."))
			return TRUE

		user.visible_message(SPAN_NOTICE("[visual_actor(user)] opens the panel on [src] and removes [cell]."),
								SPAN_NOTICE("You open the panel on [src] and remove [cell]."))

		cell.add_fingerprint(user)
		cell.forceMove(src.loc)
		cell = null
		power_change()
		SStgui.update_uis(src)
		return TRUE
	return ..()

/obj/structure/machinery/portable_atmospherics/proc/log_open(var/mob/user)
	if(air_contents.gas.len == 0)
		return

	var/gases = ""
	for(var/gas in air_contents.gas)
		if(gases)
			gases += ", [gas]"
		else
			gases = gas

	if (!user && usr)
		user = usr

	log_admin("[user] ([user.ckey]) opened '[src.name]' containing [gases].")
	message_admins("[key_name_admin(user)] opened '[src.name]' containing [gases]. (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[x];Y=[y];Z=[z]'>JMP</a>)")

/obj/structure/machinery/portable_atmospherics/proc/log_open_userless(var/cause)
	if(air_contents.gas.len == 0)
		return

	message_admins("'[src.name]' was opened[cause ? " by [cause]" : ""], containing [english_list(air_contents.gas)]. (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[x];Y=[y];Z=[z]'>JMP</a>)")
