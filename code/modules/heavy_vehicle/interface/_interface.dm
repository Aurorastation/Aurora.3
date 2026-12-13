/mob/living/heavy_vehicle/instantiate_hud()
	if(!zone_sel)
		zone_sel = new

/// Resolve on every action so a stale sidebar cannot operate a previous vehicle.
/mob/proc/piloted_mech()
	RETURN_TYPE(/mob/living/heavy_vehicle)
	if(istype(src, /mob/living/heavy_vehicle))
		return src
	var/mob/living/heavy_vehicle/mech = loc
	if(istype(mech) && (src in mech.pilots))
		return mech

/mob/proc/refresh_cockpit()
	if(!client || !hud_used)
		return
	if(hud_used.toolbar)
		hud_used.toolbar.queue_update()
	else if(hud_used.mob_sidebar)
		SStgui.update_uis(hud_used.mob_sidebar)

/mob/living/heavy_vehicle/proc/refresh_hud()
	refresh_cockpit()
	for(var/mob/pilot in pilots)
		pilot.refresh_cockpit()

/mob/living/heavy_vehicle/handle_hud_icons()
	refresh_hud()

/mob/living/heavy_vehicle
	var/list/cockpit_appearances = list()
	var/list/cockpit_sprites = list()

/mob/living/heavy_vehicle/proc/cockpit_data()
	// All chassis use the same native HUD layers. Encode each only once.
	var/static/list/health_sprites
	if(!health_sprites)
		health_sprites = list()
		var/list/states = list("base" = "health", "error" = "dam_error", "Head" = "dam_head", "Chassis" = "dam_body", "Arms" = "dam_arms", "Legs" = "dam_legs")
		for(var/key in states)
			health_sprites[key] = icon2base64html(icon('icons/hud/mecha/mecha_hud.dmi', states[key], SOUTH, 1), TRUE)

	var/obj/item/cell/cell = get_cell(TRUE)
	var/powered = power == MECH_POWER_ON && cell?.charge > 0
	var/disrupted = emp_damage > EMP_GUI_DISRUPT
	var/online = powered && body?.diagnostics?.is_functional() && !(disrupted && prob(emp_damage * 2))
	var/list/parts = list("Head" = head, "Chassis" = body, "Arms" = arms, "Legs" = legs)
	var/list/damage = list()
	for(var/label in parts)
		var/obj/item/mech_component/part = parts[label]
		if(online && part)
			damage[label] = disrupted && prob(emp_damage * 3) ? rand(0, 4) : part.damage_state
		else
			damage[label] = null

	var/list/mounts = list()
	for(var/tag in hardpoints)
		var/obj/item/module = hardpoints[tag]
		var/list/row = list("tag" = tag, "selected" = tag == selected_hardpoint)
		if(module)
			row["name"] = module.name
			row["ref"] = REF(module)
			if(cockpit_appearances[tag] != module.appearance)
				cockpit_appearances[tag] = module.appearance
				cockpit_sprites[tag] = icon2base64html(getFlatIcon(image(module.appearance), no_anim = TRUE), TRUE)
			row["sprite"] = cockpit_sprites[tag]
			if(powered)
				var/info = module.get_hardpoint_maptext()
				if(info)
					row["info"] = strip_html_properly("[info]")
				var/value = module.get_hardpoint_status_value()
				if(!isnull(value))
					if(!online || (disrupted && prob(emp_damage)))
						row["error"] = TRUE
					else
						row["percent"] = disrupted && prob(emp_damage * 2) ? rand(1, 100) : clamp(round(value * 100), 0, 100)
		mounts += list(row)

	return list(
		"ref" = REF(src),
		"name" = name,
		"charge" = cell ? round(cell.percent()) : null,
		"power" = power == MECH_POWER_ON ? "On" : (power == MECH_POWER_TRANSITION ? "Starting" : "Off"),
		"diagnostics" = online ? null : (powered ? "Sensor fault" : "Offline"),
		"damage" = damage,
		"healthSprites" = health_sprites,
		"mounts" = mounts,
		"busy" = next_move > world.time,
		"locked" = !!hardpoints_locked,
		"hatchLocked" = !!hatch_locked,
		"closed" = !!hatch_closed,
		"sealed" = body?.pilot_coverage >= 100,
		"air" = !!use_air,
		"sensors" = !!head?.active_sensors,
		"speakers" = !!loudening,
		"maintenance" = !!maintenance_protocols,
		"remote" = !!remote
	)

/mob/living/heavy_vehicle/proc/cockpit_action(mob/user, list/params)
	if(user.piloted_mech() != src || user.incapacitated() || params["mech"] != REF(src))
		return FALSE
	switch(params["command"])
		if("mount")
			var/tag = params["tag"]
			if(!istext(tag) || !hardpoints[tag] || REF(hardpoints[tag]) != params["module"])
				return FALSE
			var/modifier = params["modifier"]
			if(modifier in list("shift", "alt", "ctrl"))
				ClickOn(hardpoints[tag], "[modifier]=1", user)
			else if(params["detach"])
				if(hardpoints_locked)
					to_chat(user, SPAN_WARNING("The hardpoint ejection system is locked."))
				else if(remove_system(tag))
					to_chat(user, SPAN_NOTICE("You disengage and discard the system mounted to your [tag] hardpoint."))
				else
					to_chat(user, SPAN_WARNING("You fail to remove the system mounted to your [tag] hardpoint."))
			else
				if(selected_hardpoint == tag)
					clear_selected_hardpoint()
				else
					set_hardpoint(tag)
				playsound(src, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))
		if("power")
			toggle_power(user)
		if("maintenance")
			toggle_maintenance_protocols()
		if("eject")
			eject(user)
		if("lock")
			toggle_hardpoint_lock()
		if("hatchLock")
			toggle_lock()
		if("hatch")
			toggle_hatch()
		if("radio")
			radio?.attack_self(user)
		if("sensors")
			toggle_sensor_matrix()
		if("speakers")
			toggle_megaspeakers()
		if("rename")
			rename(user)
		if("air")
			if(body?.pilot_coverage >= 100)
				toggle_auxiliary_air()
		else
			return FALSE
	if(!QDELETED(src))
		refresh_hud()
	return TRUE
