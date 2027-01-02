/mob/living/silicon/robot/Life(seconds_per_tick, times_fired)
	SHOULD_CALL_PARENT(FALSE)

	if(transforming)
		return

	blinded = null

	//Status updates, death etc.
	clamp_values()
	handle_regular_status_updates(seconds_per_tick)
	handle_actions()

	if(client)
		handle_regular_hud_updates()
		update_items()
	if(stat)
		CutOverlays(eye_overlay)
		has_cut_eye_overlay = TRUE
		if(stat == DEAD) // Leave a bit of glow in the eyes while we're on backup power
			CutOverlays(eye_emissive)
			has_cut_eye_emissive = TRUE
	else if(has_cut_eye_overlay)
		eye_overlay = cached_eye_overlays[a_intent]
		AddOverlays(eye_overlay)
		has_cut_eye_overlay = FALSE
		if(has_cut_eye_emissive)
			AddOverlays(eye_emissive)
			has_cut_eye_emissive = FALSE
	if(stat != DEAD) //still using power
		use_power()
		process_killswitch()
		process_locks()
		process_queued_alarms()
		process_level_restrictions()
	update_thermal_signature()
	update_canmove()

	return TRUE

/mob/living/silicon/robot/update_body_signature(datum/gas_mixture/environment)
	if(stat == DEAD || !cell?.charge || used_power_this_tick <= 0)
		set_thermal_signature(null)
		return
	set_thermal_signature(T20C + 5 + min(used_power_this_tick / 8, 55), thermal_ambient(environment))

/mob/living/silicon/robot/proc/clamp_values()
	SetParalysis(min(paralysis, 30))
	sleeping = FALSE
	adjustBruteLoss(0)
	adjustToxLoss(0)
	adjustOxyLoss(0)
	adjustFireLoss(0)

/mob/living/silicon/robot/proc/use_power()
	used_power_this_tick = 0
	for(var/V in components)
		var/datum/robot_component/C = components[V]
		C.update_power_state()

	if(cell?.charge > 0 && is_component_functioning("power cell"))
		if(module_state_1)
			cell_use_power(50) // 50W load for every enabled tool TODO: tool-specific loads
		if(module_state_2)
			cell_use_power(50)
		if(module_state_3)
			cell_use_power(50)

		if(lights_on)
			if(intense_light)
				cell_use_power(100)	// Upgraded light. Double intensity, much larger power usage.
			else
				cell_use_power(30) 	// 30W light. Normal lights would use ~15W, but increased for balance reasons.
		has_power = TRUE
	else
		if(has_power)
			to_chat(src, SPAN_WARNING("You are now running on emergency backup power."))
		has_power = 0
		if(lights_on) // Light is on but there is no power!
			lights_on = 0
			set_light(0)

/mob/living/silicon/robot/handle_regular_status_updates(seconds_per_tick)
	if(camera && !scrambled_codes)
		if(stat == DEAD || wires.is_cut(WIRE_CAMERA))
			camera.set_status(0)
		else
			camera.set_status(1)

	updatehealth()

	if(sleeping)
		Paralyse(3)
		sleeping--

	if(resting)
		Weaken(5)

	if(health < GLOB.config.health_threshold_dead && stat != DEAD) //die only once
		death()

	if(stat != DEAD)
		if(paralysis || stunned || weakened || !has_power) //Stunned etc.
			set_stat(UNCONSCIOUS)
			if(stunned > 0)
				AdjustStunned(-1)
			if(weakened > 0)
				AdjustWeakened(-1)
			if(paralysis > 0)
				AdjustParalysis(-1)
				blinded = TRUE
			else
				blinded = FALSE

		else //Not stunned.
			set_stat(CONSCIOUS)

	else //Dead.
		blinded = TRUE
		set_stat(DEAD)

	if(stuttering)
		stuttering--

	if(eye_blind)
		eye_blind--
		blinded = 1

	if(ear_deaf > 0)
		ear_deaf--
	if(ear_damage < 25)
		ear_damage -= 0.05
		ear_damage = max(ear_damage, 0)

	if((sdisabilities & BLIND))
		blinded = TRUE
	if((sdisabilities & DEAF))
		ear_deaf = TRUE

	if(eye_blurry > 0)
		eye_blurry--
		eye_blurry = max(0, eye_blurry)

	if(druggy > 0)
		druggy--
		druggy = max(0, druggy)

	//update the state of modules and components here
	if(stat != CONSCIOUS)
		uneq_all()

	if(common_radio)
		if(common_radio.is_on() != is_component_functioning("radio"))
			common_radio.set_on(!common_radio.is_on())

	if(is_component_functioning("camera"))
		blinded = FALSE
	else
		blinded = TRUE

	return TRUE

/mob/living/silicon/robot/handle_regular_hud_updates()
	..()
	lighting_cutoff = default_lighting_cutoff()
	if(stat == DEAD || (mutations & XRAY) || (sight_mode & BORGXRAY))
		set_sight(sight|SEE_TURFS|SEE_MOBS|SEE_OBJS)
		set_see_invisible(SEE_INVISIBLE_LEVEL_TWO)
	else
		// Switching from X-ray to combined thermal and meson sensors must also clear SEE_MOBS.
		var/sensor_sight = sight & ~(SEE_TURFS|SEE_MOBS|SEE_OBJS)
		if(sight_mode & BORGMESON)
			sensor_sight |= SEE_TURFS
			lighting_cutoff = LIGHTING_CUTOFF_ALMOST_FULLBRIGHT
		else if(sight_mode & BORGMATERIAL)
			sensor_sight |= SEE_OBJS
		set_sight(sensor_sight)
		set_see_invisible(SEE_INVISIBLE_LIVING)

	set_thermal_vision(stat != DEAD && (sight_mode & BORGTHERM) && (!client || client.eye == src))
	if(thermal_vision)
		lighting_cutoff = max(lighting_cutoff, LIGHTING_CUTOFF_MEDIUM)
	sync_lighting_plane_cutoff()

	switch(sensor_mode)
		if(SEC_HUD)
			process_sec_hud(src, TRUE)
		if(MED_HUD)
			process_med_hud(src, TRUE)

	if(healths)
		if(stat != DEAD)
			if(istype(src, /mob/living/silicon/robot/drone))
				switch(health)
					if(35 to INFINITY)
						healths.icon_state = "health0"
					if(25 to 34)
						healths.icon_state = "health1"
					if(15 to 24)
						healths.icon_state = "health2"
					if(5 to 14)
						healths.icon_state = "health3"
					if(0 to 4)
						healths.icon_state = "health4"
					if(-35 to 0)
						healths.icon_state = "health5"
					else
						healths.icon_state = "health6"
			else
				if(health >= 200)
					healths.icon_state = "health0"
				else if(health >= 150)
					healths.icon_state = "health1"
				else if(health >= 100)
					healths.icon_state = "health2"
				else if(health >= 50)
					healths.icon_state = "health3"
				else if(health >= 0)
					healths.icon_state = "health4"
				else if(health >= GLOB.config.health_threshold_dead)
					healths.icon_state = "health5"
				else
					healths.icon_state = "health6"
		else
			healths.icon_state = "health7"

	if(syndicate && client)
		for(var/datum/mind/tra in GLOB.traitors.current_antagonists)
			if(tra.current)
				// TODO: Update to new antagonist system.
				var/I = image('icons/mob/mob.dmi', loc = tra.current, icon_state = "traitor")
				client.images += I
		disconnect_from_ai()
		if(mind)
			// TODO: Update to new antagonist system.
			if(!mind.special_role)
				mind.special_role = "traitor"
				GLOB.traitors.current_antagonists |= mind

	if(cells)
		if(cell)
			var/cellcharge = cell.charge / cell.maxcharge
			switch(cellcharge)
				if(0.75 to INFINITY)
					cells.icon_state = "charge4"
				if(0.5 to 0.75)
					cells.icon_state = "charge3"
				if(0.25 to 0.5)
					cells.icon_state = "charge2"
				if(0 to 0.25)
					cells.icon_state = "charge1"
				else
					cells.icon_state = "charge0"
		else
			cells.icon_state = "charge-empty"

	if(bodytemp)
		switch(bodytemperature) //310.055 optimal body temp
			if(335 to INFINITY)
				bodytemp.icon_state = "temp2"
			if(320 to 335)
				bodytemp.icon_state = "temp1"
			if(300 to 320)
				bodytemp.icon_state = "temp0"
			if(260 to 300)
				bodytemp.icon_state = "temp-1"
			else
				bodytemp.icon_state = "temp-2"

	if(stat != DEAD)
		if(blinded)
			overlay_fullscreen("blind", /atom/movable/screen/fullscreen/blind)
		else
			clear_fullscreen("blind")
			set_fullscreen(disabilities & NEARSIGHTED, "impaired", /atom/movable/screen/fullscreen/impaired, 1)
			set_fullscreen(eye_blurry, "blurry", /atom/movable/screen/fullscreen/blurry)

		if (machine)
			if (machine.check_eye(src) < 0)
				reset_view(null)
		else
			if(client && !client.adminobs)
				reset_view(null)

	return TRUE

/mob/living/silicon/robot/proc/update_items()
	if(client)
		client.screen -= contents
		for(var/obj/I in contents)
			if(I && !(istype(I, /obj/item/cell) || istype(I, /obj/item/radio) || istype(I, /obj/structure/machinery/camera) || istype(I, /obj/item/mmi)))
				client.screen += I
	if(module_state_1)
		module_state_1.screen_loc = ui_inv1
	if(module_state_2)
		module_state_2.screen_loc = ui_inv2
	if(module_state_3)
		module_state_3.screen_loc = ui_inv3
	update_icon()

/mob/living/silicon/robot/proc/process_killswitch()
	if(killswitch)
		killswitch_time --
		if(killswitch_time <= 0)
			if(client)
				to_chat(src, SPAN_DANGER("Killswitch Activated!"))
			killswitch = FALSE
			spawn(5)
				gib()

/mob/living/silicon/robot/proc/process_locks()
	if(weapon_lock)
		uneq_all()
		weapon_lock_time --
		if(weapon_lock_time <= 0)
			if(client)
				to_chat(src, SPAN_WARNING("Weapon Lock Timed Out!"))
			weapon_lock = FALSE
			weapon_lock_time = 120

/mob/living/silicon/robot/update_canmove()
	if(paralysis || stunned || weakened || buckled_to || lock_charge || !is_component_functioning("actuator"))
		canmove = FALSE
	else
		canmove = TRUE
	return canmove

/mob/living/silicon/robot/proc/process_level_restrictions()
	//Abort if they should not get blown
	if(lock_charge || scrambled_codes || emagged || SSatlas.current_map.allow_borgs_to_leave)
		return FALSE
	//Check if they are on a player level -> abort
	var/turf/T = get_turf(src)
	if(!T || is_station_level(T.z))
		return FALSE
	//If they are on centcom -> abort
	if(istype(get_area(src), /area/centcom) || istype(get_area(src), /area/shuttle/escape) || istype(get_area(src), /area/shuttle/arrival))
		return FALSE
	if(!self_destructing)
		INVOKE_ASYNC(src, PROC_REF(start_self_destruct), TRUE)
	return TRUE

/mob/living/silicon/robot/update_fire()
	CutOverlays(image("icon" = 'icons/mob/burning/burning_generic.dmi', "icon_state" = "upper"))
	CutOverlays(image("icon" = 'icons/mob/burning/burning_generic.dmi', "icon_state" = "lower"))

	if(on_fire)
		AddOverlays(image("icon" = 'icons/mob/burning/burning_generic.dmi', "icon_state" = "upper"))
		AddOverlays(image("icon" = 'icons/mob/burning/burning_generic.dmi', "icon_state" = "lower"))
		throw_alert(ALERT_FIRE, /atom/movable/screen/alert/fire)
	else
		clear_alert(ALERT_FIRE)

/mob/living/silicon/robot/fire_act(exposed_temperature, exposed_volume)
	. = ..()

	if(!on_fire) // Silicons don't gain stacks from hotspots, but hotspots can ignite them.
		IgniteMob()
