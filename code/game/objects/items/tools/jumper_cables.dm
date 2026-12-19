/obj/item/jumper_cables
	name = "jumper cables"
	desc = "Insulated leads for running a single machine from a power cell or a power cell backpack."
	icon = 'icons/obj/power.dmi'
	icon_state = "coil"
	item_state = "coil"
	contained_sprite = TRUE
	w_class = WEIGHT_CLASS_NORMAL
	slot_flags = SLOT_BELT
	drop_sound = 'sound/items/drop/accessory.ogg'
	pickup_sound = 'sound/items/pickup/accessory.ogg'

	/// Maximum distance from the machine in tiles.
	var/cable_length = 3
	var/obj/structure/machinery/connected
	var/mob/operator
	/// Either the operator's cell backpack or the cables themselves with a single cell clipped in.
	var/obj/item/cell_holder
	var/datum/beam/cable_beam

/obj/item/jumper_cables/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Use a power cell on the cables, or carry a power cell backpack and leave the clips empty."
	. += "Use the cables on a machine, then switch hands to operate it. Keep holding the cables within [cable_length] tiles."
	. += "Use the cables in hand to disconnect, or to release a clipped cell when disconnected."

/obj/item/jumper_cables/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	if(connected)
		. += SPAN_NOTICE("The leads are connected to \the [connected].")
	var/obj/item/cell/cell = get_cell()
	if(cell)
		. += SPAN_NOTICE("\The [cell] is clipped in at [round(cell.percent())]% charge.")

/obj/item/jumper_cables/get_cell()
	var/obj/item/cell/clipped = locate() in contents
	return clipped

/obj/item/jumper_cables/attackby(obj/item/attacking_item, mob/user, params)
	if(!istype(attacking_item, /obj/item/cell))
		return ..()
	if(connected || get_cell())
		to_chat(user, SPAN_WARNING("Disconnect the cables and free the clips first."))
		return TRUE
	if(user.unEquip(attacking_item, target = src) && attacking_item.loc == src)
		to_chat(user, SPAN_NOTICE("You clip the leads onto \the [attacking_item]."))
		playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	return TRUE

/obj/item/jumper_cables/attack_self(mob/user, modifiers)
	if(..())
		return TRUE
	if(connected)
		disconnect()
		return TRUE
	var/obj/item/cell/cell = get_cell()
	if(cell)
		cell.forceMove(get_turf(user))
		user.put_in_hands(cell)
		to_chat(user, SPAN_NOTICE("You unclip \the [cell]."))
	else
		to_chat(user, SPAN_NOTICE("Use the cables on a machine to connect them."))
	return TRUE

/obj/item/jumper_cables/resolve_attackby(atom/A, mob/user, click_parameters)
	if(!istype(A, /obj/structure/machinery))
		return ..()
	var/obj/structure/machinery/machine = A
	if(!user.is_holding(src) || !user.can_use_held_item(src) || !user.Adjacent(machine) || machine.IsObscured() || QDELETED(machine))
		return TRUE
	if(connected == machine)
		disconnect()
		return TRUE
	if(connected || machine.jumper_cables)
		to_chat(user, SPAN_WARNING("Disconnect the existing leads first."))
		return TRUE
	if(!isturf(machine.loc) || machine.internal || !machine.accepts_jumper_cables())
		to_chat(user, SPAN_WARNING("\The [machine] has no compatible power input."))
		return TRUE
	if(machine.stat & BROKEN)
		to_chat(user, SPAN_WARNING("\The [machine] needs repairs first."))
		return TRUE

	if(get_cell())
		cell_holder = src
	else
		cell_holder = locate(/obj/item/storage/backpack/cell) in user
	if(!cell_holder || available_power() <= 0)
		cell_holder = null
		to_chat(user, SPAN_WARNING("Clip on a charged cell or carry a power cell backpack with charged cells."))
		return TRUE

	operator = user
	connected = machine
	add_fingerprint(user)
	machine.add_fingerprint(user)
	RegisterSignal(operator, COMSIG_MOVABLE_MOVED, PROC_REF(check_connection))
	RegisterSignal(operator, COMSIG_QDELETING, PROC_REF(disconnect))
	RegisterSignals(connected, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(disconnect))
	RegisterSignal(cell_holder, COMSIG_ATOM_EXITED, PROC_REF(on_cell_removed))
	RegisterSignals(cell_holder, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING), PROC_REF(disconnect))
	cable_beam = user.Beam(machine, "cable", time = -1, maxdistance = cable_length + 1, beam_datum_type = /datum/beam/access_cable)
	START_PROCESSING(SSprocessing, src)
	user.visible_message(SPAN_NOTICE("\The [user] connects \the [src] to \the [machine]."), SPAN_NOTICE("You connect \the [src] to \the [machine]."))
	playsound(src, 'sound/machines/click.ogg', 30, TRUE)
	machine.set_jumper_cables(src)
	return TRUE

/obj/item/jumper_cables/dropped(mob/user)
	disconnect()
	return ..()

/obj/item/jumper_cables/Destroy()
	disconnect()
	return ..()

/// Release both ends before refreshing power. A power change can itself cause a one-off draw.
/obj/item/jumper_cables/proc/disconnect()
	SIGNAL_HANDLER
	if(!connected)
		return
	STOP_PROCESSING(SSprocessing, src)
	QDEL_NULL(cable_beam)
	UnregisterSignal(operator, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	UnregisterSignal(connected, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING))
	UnregisterSignal(cell_holder, list(COMSIG_MOVABLE_MOVED, COMSIG_QDELETING, COMSIG_ATOM_EXITED))
	to_chat(operator, SPAN_NOTICE("The jumper cables disconnect from \the [connected]."))
	var/obj/structure/machinery/machine = connected
	connected = null
	operator = null
	cell_holder = null
	machine.set_jumper_cables(null)

/// forceMove calls Exited before changing loc, so the departing cell can still be in contents.
/obj/item/jumper_cables/proc/on_cell_removed(datum/source, atom/movable/leaving)
	SIGNAL_HANDLER
	if(!available_power(leaving))
		disconnect()

/obj/item/jumper_cables/proc/check_connection()
	SIGNAL_HANDLER
	if(!connected)
		return
	if(QDELETED(operator) || QDELETED(cell_holder) || !operator.is_holding(src) || cell_holder.loc != operator || !isturf(operator.loc))
		disconnect()
		return
	if((connected.stat & BROKEN) || operator.z != connected.z || get_dist(operator, connected) > cable_length || !available_power())
		disconnect()

/obj/item/jumper_cables/process(seconds_per_tick)
	check_connection()
	// Powernet machines bill their own draws, even when they track an active/idle state.
	if(connected && !istype(connected, /obj/structure/machinery/power))
		supply_power(connected.get_power_usage(include_external = TRUE) * seconds_per_tick)

/// Return how many watts the connected cells can still deliver this tick.
/obj/item/jumper_cables/proc/available_power(atom/movable/exclude = null)
	var/charge = 0
	for(var/obj/item/cell/cell in cell_holder)
		if(cell != exclude && !QDELETED(cell))
			charge += max(0, cell.charge)
	return charge / CELLRATE

/// Draw across cells in storage order, including partial cells. Return the wattage actually delivered.
/obj/item/jumper_cables/proc/supply_power(amount)
	if(!connected || amount <= 0)
		return 0
	var/remaining = amount * CELLRATE
	for(var/obj/item/cell/cell in cell_holder)
		if(QDELETED(cell) || cell.charge <= 0)
			continue
		if(istype(cell, /obj/item/cell/infinite))
			remaining = 0
			break
		var/used = cell.use(remaining)
		if(!used)
			break
		remaining -= used
		cell.update_icon()
		if(remaining <= 0)
			break
	if(!connected)
		return 0
	if(istype(cell_holder, /obj/item/storage/backpack/cell))
		var/obj/item/storage/backpack/cell/pack = cell_holder
		pack.update_storage_ui()
	if(remaining > 0 || !available_power())
		to_chat(operator, SPAN_WARNING("The cells can no longer power \the [connected]."))
		disconnect()
		if(remaining > 0)
			return max(0, amount - remaining / CELLRATE)
	return amount
