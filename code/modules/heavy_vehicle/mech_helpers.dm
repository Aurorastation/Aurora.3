/mob/living/heavy_vehicle/proc/can_move(var/mob/user, delay_modifier)
	if(world.time < next_mecha_move)
		return

	if(incapacitated() || (user && user.incapacitated()) || lockdown)
		return

	if(!legs)
		if(user)
			to_chat(user, SPAN_WARNING("\The [src] has no means of propulsion!"))
		next_mecha_move = world.time + 3 // Just to stop them from getting spammed with messages.
		return

	if(!legs.motivator || legs.total_damage != 0 && legs.total_damage >= legs.max_damage)
		if(user)
			to_chat(user, SPAN_WARNING("Your motivators are destroyed! You can't move!"))
		next_mecha_move = world.time + 15
		return

	if(maintenance_protocols)
		if(user)
			to_chat(user, SPAN_WARNING("Maintenance protocols are in effect."))
		return

	var/obj/item/cell/C = get_cell()
	if(!C || !C.check_charge(legs.power_use * CELLRATE))
		if(user)
			to_chat(user, SPAN_WARNING("The power indicator flashes briefly."))
		return


	next_mecha_move = world.time + max(legs.move_delay, delay_modifier + (incorporeal_move ? legs.move_delay / 2 : legs.move_delay) + (legs.damaged_delay * (legs.total_damage / legs.max_damage) * legs.damaged_delay_slope))
	return TRUE

/mob/living/heavy_vehicle/proc/can_turn(var/mob/user, delay_modifier)
	if(world.time < next_mecha_turn)
		return

	if(incapacitated() || (user && user.incapacitated()) || lockdown)
		return

	if(!legs)
		if(user)
			to_chat(user, SPAN_WARNING("\The [src] has no means of propulsion!"))
		next_mecha_turn = world.time + 3 // Just to stop them from getting spammed with messages.
		return

	if(!legs.motivator || legs.total_damage != 0 && legs.total_damage >= legs.max_damage)
		if(user)
			to_chat(user, SPAN_WARNING("Your motivators are destroyed! You can't turn!"))
		next_mecha_turn = world.time + 15
		return

	if(maintenance_protocols)
		if(user)
			to_chat(user, SPAN_WARNING("Maintenance protocols are in effect."))
		return

	var/obj/item/cell/C = get_cell()
	if(!C || !C.check_charge(legs.power_use * CELLRATE))
		if(user)
			to_chat(user, SPAN_WARNING("The power indicator flashes briefly."))
		return


	next_mecha_turn = world.time + max(legs.move_delay, delay_modifier + legs.turn_delay + (legs.damaged_delay * (legs.total_damage / legs.max_damage) * legs.damaged_delay_slope))
	return TRUE

/mob/living/heavy_vehicle/proc/can_strafe(var/mob/user, delay_modifier)
	if (world.time < next_mecha_move)
		return

	if(incapacitated() || (user && user.incapacitated()) || lockdown)
		return

	if(!legs)
		if(user)
			to_chat(user, SPAN_WARNING("\The [src] has no means of propulsion!"))
		next_mecha_move = world.time + 3 // Just to stop them from getting spammed with messages.
		return

	if(!legs.can_strafe)
		if(user)
			to_chat(user, SPAN_WARNING("Your motivators are not capable of strafing!"))
		next_mecha_move = world.time + 15
		return

	if(!legs.motivator || legs.total_damage != 0 && legs.total_damage >= legs.max_damage)
		if(user)
			to_chat(user, SPAN_WARNING("Your motivators are destroyed! You can't strafe!"))
		next_mecha_move = world.time + 15
		return

	if(maintenance_protocols)
		if(user)
			to_chat(user, SPAN_WARNING("Maintenance protocols are in effect."))
		return

	var/obj/item/cell/C = get_cell()
	if(!C || !C.check_charge(legs.power_use * CELLRATE))
		if(user)
			to_chat(user, SPAN_WARNING("The power indicator flashes briefly."))
		return

	next_mecha_move = world.time + max(legs.move_delay, delay_modifier + ((legs.move_delay + (legs.damaged_delay * (legs.total_damage / legs.max_damage) * legs.damaged_delay_slope)) * legs.strafe_delay_modifier))
	return TRUE

/mob/living/heavy_vehicle/get_standard_pixel_x()
	return offset_x

/mob/living/heavy_vehicle/proc/toggle_maintenance_protocols()
	var/atom/movable/screen/mecha/toggle/maint/M = locate() in hud_elements
	if(M)
		M.toggled()
		return TRUE

/mob/living/heavy_vehicle/proc/toggle_hatch()
	var/atom/movable/screen/mecha/toggle/hatch_open/H = locate() in hud_elements
	if(H)
		H.toggled()
		return TRUE

/// Called by voice command
/// Ensures the hud element for power is updated, and sends special condition to have messages not be sent to the user
/mob/living/heavy_vehicle/proc/toggle_power_remote()
	var/atom/movable/screen/mecha/toggle/power_control/P = locate() in hud_elements
	if(P)
		P.toggled(TRUE)
		return TRUE

/mob/living/heavy_vehicle/proc/toggle_lock()
	var/atom/movable/screen/mecha/toggle/hatch/L = locate() in hud_elements
	if(L)
		L.toggled()
		return TRUE

/mob/living/heavy_vehicle/proc/can_listen()
	return TRUE

/mob/living/heavy_vehicle/proc/assign_leader(var/mob/living/carbon/human/H)
	leader_name = H.name
	leader = WEAKREF(H)

/mob/living/heavy_vehicle/proc/unassign_leader()
	leader = null
	leader_name = null

/mob/living/heavy_vehicle/proc/assign_following(var/mob/living/carbon/human/H)
	following_name = H.name
	following = WEAKREF(H)

/mob/living/heavy_vehicle/proc/unassign_following()
	following = null
	following_name = null

/mob/living/heavy_vehicle/proc/prepare_nickname(var/text)
	text = replacemany(text, list("\"" = "", "." = "", "," = ""))
	text = trim_left(text)
	text = trim_right(text)
	return text

/mob/living/heavy_vehicle/proc/use_cell_power(var/power_to_use)
	var/power_used = get_cell()?.use(power_to_use)
	if(power_used < power_to_use - 1) //Self recharging cells would otherwise allow a mech to run indefinately at full functionality with 0.1% charge.
		for(var/hardpoint in hardpoints)
			var/obj/item/mecha_equipment/ME = hardpoints[hardpoint]
			if(ME)
				ME.deactivate()
			if(power == MECH_POWER_ON)
				queue_voice_alarm('sound/mecha/mech-shutdown.ogg', 2 SECONDS, 6 SECONDS)
				power = MECH_POWER_OFF
				update_emp_protection()
				if(hud_power_control)
					SSicon_update.add_to_queue(hud_power_control)
	return power_used

/mob/living/heavy_vehicle/proc/drain_cell_power(var/power_to_drain)
	var/power_used = get_cell()?.drain_power(0, 0, power_to_drain)
	if(power_used < power_to_drain - 1) //Self recharging cells would otherwise allow a mech to run indefinately at full functionality with 0.1% charge.
		for(var/hardpoint in hardpoints)
			var/obj/item/mecha_equipment/ME = hardpoints[hardpoint]
			if(ME)
				ME.deactivate()
			if(power == MECH_POWER_ON)
				queue_voice_alarm('sound/mecha/mech-shutdown.ogg', 2 SECONDS, 6 SECONDS)
				power = MECH_POWER_OFF
				update_emp_protection()
				if(hud_power_control)
					SSicon_update.add_to_queue(hud_power_control)
	return power_used

/mob/living/heavy_vehicle/proc/checked_use_cell(var/power_to_drain)
	var/can_use = get_cell()?.checked_use(0, 0, power_to_drain)
	if(!get_cell()?.charge)
		for(var/hardpoint in hardpoints)
			var/obj/item/mecha_equipment/ME = hardpoints[hardpoint]
			if(ME)
				ME.deactivate()
	return can_use

/** Phazon ignores obstacles, but must still respect connections between decks. */
/mob/living/heavy_vehicle/proc/phase_step(direction)
	var/turf/start = get_turf(src)
	if(!start)
		return FALSE
	var/turf/destination
	if(direction & (UP|DOWN))
		if(direction != UP && direction != DOWN)
			return FALSE
		destination = direction == UP ? GET_TURF_ABOVE(start) : GET_TURF_BELOW(start)
	else
		destination = get_step(src, direction)
	if(!destination)
		return FALSE
	new /obj/effect/temp_visual/incorporeal_mech(start, dir, src)
	return forceMove(destination)

/mob/living/heavy_vehicle/proc/set_mech_incorporeal(var/incorporeal_state)
	var/old_corporeal_state = incorporeal_move
	incorporeal_move = incorporeal_state
	if(old_corporeal_state != incorporeal_move)
		if(incorporeal_move)
			add_filter("INCORPBLUR", 1, list("type" = "blur"))
			animate(src, time = 1 SECOND, alpha = 150, flags = ANIMATION_PARALLEL)
			animate(get_filter("INCORPBLUR"), time = 1 SECOND, size = 1.5, flags = ANIMATION_PARALLEL)
		else
			animate(get_filter("INCORPBLUR"), time = 1 SECOND, size = 1, flags = ANIMATION_PARALLEL)
			animate(src, time = 1 SECOND, alpha = initial(alpha), flags = ANIMATION_PARALLEL)
			remove_filter("INCORPBLUR")

/mob/living/heavy_vehicle/get_organ_name_from_zone(var/def_zone)
	var/obj/item/mech_component/MC = zoneToComponent(def_zone)
	if(MC)
		return MC.name
	return ..()

/// Queues a Bitchin' Betty voice alarm clip with per-alarm cooldown and max queue length.
/mob/living/heavy_vehicle/proc/queue_voice_alarm(var/sound_file, var/duration = 2 SECONDS, var/cooldown = 10 SECONDS, var/cooldown_key)
	if(QDELETED(src) || stat == DEAD || !sound_file)
		return FALSE

	if(!cooldown_key)
		cooldown_key = "[sound_file]"

	if(voice_alarm_cooldowns && voice_alarm_cooldowns[cooldown_key] > world.time)
		return FALSE

	if(LAZYLEN(voice_alarm_queue) >= MAX_MECH_VOICE_QUEUE)
		return FALSE

	LAZYSET(voice_alarm_cooldowns, cooldown_key, world.time + cooldown)
	LAZYADD(voice_alarm_queue, list(list("sound" = sound_file, "duration" = duration)))

	if(!voice_alarm_playing)
		play_next_voice_alarm()

	return TRUE

/// Plays the next queued voice alarm clip and schedules the subsequent one.
/mob/living/heavy_vehicle/proc/play_next_voice_alarm()
	if(QDELETED(src) || stat == DEAD || !LAZYLEN(voice_alarm_queue))
		voice_alarm_playing = FALSE
		voice_alarm_timer_id = null
		return

	var/list/entry = voice_alarm_queue[1]
	voice_alarm_queue.Cut(1, 2)
	voice_alarm_playing = TRUE

	playsound(src, entry["sound"], 100, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT + 4))
	voice_alarm_timer_id = addtimer(CALLBACK(src, PROC_REF(play_next_voice_alarm)), entry["duration"], TIMER_STOPPABLE)

/// Stores pilot blood inside a closed cockpit until it is opened or ejected.
/mob/living/heavy_vehicle/proc/store_cockpit_blood(var/amt, var/mob/living/carbon/human/donor)
	if(!amt || !istype(donor))
		return
	stored_cockpit_blood += amt
	stored_cockpit_blood_is_synth = donor.isSynthetic()
	if(!stored_cockpit_blood_is_synth)
		var/list/bdata = donor.get_blood_data()
		if(islist(bdata))
			stored_cockpit_blood_data = bdata

/// Spills any pooled cockpit blood onto the turf when the hatch opens or the pilot ejects.
/mob/living/heavy_vehicle/proc/spill_cockpit_blood()
	if(stored_cockpit_blood <= 0)
		return
	var/turf/T = get_turf(src)
	if(!T)
		return

	var/amount = stored_cockpit_blood
	var/list/bdata = stored_cockpit_blood_data
	var/is_synth = stored_cockpit_blood_is_synth
	stored_cockpit_blood = 0
	stored_cockpit_blood_data = null
	stored_cockpit_blood_is_synth = FALSE

	var/sourceless = is_synth ? COLOR_OIL : null
	var/source_arg = is_synth ? null : bdata
	blood_splatter(T, source_arg, large = (amount >= 10), sourceless_color = sourceless)

	if(amount >= 30)
		var/turf/front = get_step(T, dir)
		if(front && !front.density)
			blood_splatter(front, source_arg, large = TRUE, spray_dir = dir, sourceless_color = sourceless)

	var/hatch_name = body ? body.hatch_descriptor : "cockpit"
	var/fluid_name = is_synth ? "hydraulic fluid" : "blood"
	visible_message(SPAN_DANGER("A pool of [fluid_name] spills out of \the [src]'s [hatch_name]!"))
