/obj/structure/machinery/computer/ship/targeting
	name = "targeting systems console"
	desc = "A targeting systems console using Zavodskoi software."
	icon_screen = "teleport"
	icon_keyboard = "teal_key"
	icon_keyboard_emis = "teal_key_mask"
	light_color = LIGHT_COLOR_CYAN
	circuit = /obj/item/circuitboard/ship/targeting
	var/obj/structure/machinery/ship_weapon/cannon
	var/selected_entrypoint
	var/platform_direction
	var/selected_z = 0
	var/dumbfire_mode = FALSE
	var/list/names_to_guns = list()
	var/list/names_to_entries = list()

/obj/structure/machinery/computer/ship/targeting/terminal
	name = "targeting systems terminal"
	desc = "A targeting systems terminal using Zavodskoi software."
	icon = 'icons/obj/modular_computers/modular_terminal.dmi'
	icon_screen = "hostile"
	icon_keyboard = "red_key"
	icon_keyboard_emis = "red_key_mask"
	is_connected = TRUE
	has_off_keyboards = TRUE
	can_pass_under = FALSE
	light_power_on = 1

/obj/structure/machinery/computer/ship/targeting/Initialize()
	..()
	return INITIALIZE_HINT_LATELOAD

/obj/structure/machinery/computer/ship/targeting/LateInitialize()
	. = ..()
	if(SSatlas.current_map.use_overmap && !linked)
		var/my_sector = get_map_sector(src)
		if(istype(my_sector, /obj/effect/overmap/visitable))
			attempt_hook_up(my_sector)

/obj/structure/machinery/computer/ship/targeting/Destroy()
	cannon = null
	names_to_guns.Cut()
	names_to_entries.Cut()
	return ..()

/obj/structure/machinery/computer/ship/targeting/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Gunnery", "Ajax Targeting Console", 750, 620)
		RegisterSignal(ui, COMSIG_TGUI_CLOSE, PROC_REF(handle_unlook_signal))
		ui.open()

/obj/structure/machinery/computer/ship/targeting/ui_data(mob/user)
	var/list/data = list()
	data["guns"] = list()
	data["viewing"] = viewing_overmap(user)
	data["is_calibrating"] = targeting
	data["sensors_online"] = are_sensors_online()
	data["selected_entrypoint"] = selected_entrypoint
	data["mobile_platform"] = cannon ? cannon.mobile_platform : null
	if(data["mobile_platform"])
		data["platform_direction"] = platform_direction
		data["platform_directions"] = list("NORTH", "NORTHEAST", "EAST", "SOUTHEAST", "SOUTH", "SOUTHWEST", "WEST", "NORTHWEST")
	if(linked)
		for(var/obj/structure/machinery/ship_weapon/SW in linked.ship_weapons)
			if(!SW.special_firing_mechanism)
				data["guns"] += list(get_gun_data(SW))
		if(cannon)
			data["cannon"] = get_gun_data(cannon)

		var/ship_pos_x = linked.x
		var/ship_pos_y = linked.y
		if(istype(linked, /obj/effect/overmap/visitable/ship))
			var/obj/effect/overmap/visitable/ship/linked_ship = linked
			ship_pos_x += linked_ship.position[1] / 2.0
			ship_pos_y += linked_ship.position[2] / 2.0
		data["ship_pos_x"] = ship_pos_x
		data["ship_pos_y"] = ship_pos_y
		data["ship_dir"] = dir2angle(linked.dir)
		data["overmap_size"] = SSatlas.current_map?.overmap_size || world.maxx

		var/list/nearby_objects = list()
		var/list/potential_objects = list()

		for(var/obj/effect/overmap/nearby in range(7, linked))
			if(!nearby.requires_contact)
				potential_objects |= nearby

		for(var/obj/structure/machinery/computer/ship/sensors/sensor in linked.consoles)
			for(var/obj/effect/overmap/identified_contact in sensor.contact_datums)
				if(get_dist(linked, identified_contact) <= 7)
					potential_objects |= identified_contact

		for(var/obj/effect/overmap/contact in potential_objects)
			if(contact == linked || (!contact.scannable && !istype(contact, /obj/effect/overmap/event)))
				continue
			var/contact_x = contact.x
			var/contact_y = contact.y
			var/contact_type = "object"
			var/contact_dir = 0
			var/contact_landed = FALSE
			if(istype(contact, /obj/effect/overmap/visitable/ship))
				var/obj/effect/overmap/visitable/ship/contact_ship = contact
				contact_x += contact_ship.position[1] / 2.0
				contact_y += contact_ship.position[2] / 2.0
				contact_type = "ship"
				contact_dir = dir2angle(contact_ship.dir)
				var/obj/effect/overmap/visitable/ship/landable/contact_landable = contact_ship
				if(istype(contact_landable) && contact_landable.status == SHIP_STATUS_LANDED)
					contact_landed = TRUE
			else if(istype(contact, /obj/effect/overmap/visitable/sector))
				contact_type = "sector"
			else if(istype(contact, /obj/effect/overmap/event))
				contact_type = "hazard"

			nearby_objects.Add(list(list(
				"ref" = "[REF(contact)]",
				"name" = contact.name,
				"x" = contact_x,
				"y" = contact_y,
				"type" = contact_type,
				"dir" = contact_dir,
				"landed" = contact_landed,
				"distance" = get_dist(linked, contact),
				"targeted" = (linked.targeting == contact),
			)))

		data["nearby_objects"] = nearby_objects
	if(linked?.targeting)
		var/bearing = round(90 - Atan2(linked.targeting.x - linked.x, linked.targeting.y - linked.y), 5)
		if(bearing < 0)
			bearing += 360
		data["targeting"] = list(
			"ref" = "[REF(linked.targeting)]",
			"name" = linked.targeting.name,
			"shiptype" = linked.targeting.shiptype,
			"distance" = get_dist(linked, linked.targeting),
			"bearing" = bearing,
		)
		data["show_z_list"] = FALSE
		data["selected_z"] = selected_z
		if(istype(linked.targeting, /obj/effect/overmap/visitable))
			var/obj/effect/overmap/visitable/V = linked.targeting
			if(length(V.map_z) > 1)
				data["show_z_list"] = TRUE
				if(length(V.map_z) > 1)
					var/list/string_z_levels = list()
					for(var/z in V.map_z)
						string_z_levels += "[z]"
					data["z_levels"] = string_z_levels
				else
					selected_z = 0
					data["selected_z"] = 0
			var/obj/effect/entry_point = selected_entrypoint
			if(istype(entry_point) && entry_point.z)
				data["entry_point_map_image"] = SSholomap.minimaps_scan_base64[entry_point.z]
				data["entry_point_x"] = entry_point.x
				data["entry_point_y"] = entry_point.y
		data["entry_points"] = copy_entrypoints(selected_z)
		data["firing_solution"] = calculate_firing_solution()
	else
		data["targeting"] = null
		data["firing_solution"] = null
	data["dumbfire_mode"] = dumbfire_mode
	return data

/obj/structure/machinery/computer/ship/targeting/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	playsound(src, clicksound, clickvol)

	. = FALSE
	switch(action)
		if("fire")
			if(!cannon)
				return
			if(!istype(linked.loc, /turf/unsimulated/map))
				to_chat(usr, SPAN_WARNING("The safeties are engaged! You need to be undocked in order to fire."))
				return

			var/use_dumbfire = dumbfire_mode || !linked.targeting
			var/obj/effect/landmark/LM
			var/atom/fire_target
			var/fire_dir

			if(use_dumbfire)
				fire_target = null
				LM = null
				fire_dir = platform_direction ? text2dir(platform_direction) : linked.dir
			else
				if(!selected_entrypoint)
					return
				var/list/solution = calculate_firing_solution()
				if(!solution || !solution["in_arc"])
					to_chat(usr, SPAN_WARNING("Target firing solution is outside the forward firing arc (±45°)!"))
					return
				if(selected_entrypoint == SHIP_HAZARD_TARGET || !selected_entrypoint)
					LM = null
				else
					LM = selected_entrypoint
				fire_target = linked.targeting
				fire_dir = solution["dir"]

			var/result = cannon.firing_command(fire_target, LM, fire_dir)
			if(isliving(usr) && !isAI(usr) && usr.Adjacent(src))
				visible_message(SPAN_WARNING("[usr] presses the fire button!"), visible_message_flags = LOCAL_MESSAGE)
				playsound(src, 'sound/machines/compbeep1.ogg', 60)
			switch(result)
				if(SHIP_GUN_ERROR_NO_AMMO)
					to_chat(usr, SPAN_WARNING("The console shows an error screen: the weapon isn't loaded!"))
				if(SHIP_GUN_FIRING_SUCCESSFUL)
					if(use_dumbfire)
						log_and_message_admins("[usr] has dumbfired [cannon] on heading [dir2text(fire_dir)]!", location = get_turf(usr))
					else
						log_and_message_admins("[usr] has fired [cannon] with target [linked.targeting] and entry point [LM]!", location = get_turf(usr))
					. = TRUE
					if(issilicon(usr))
						to_chat(usr,SPAN_WARNING("The targeting systems register, showing a successful firing sequence."))
						visible_message(SPAN_WARNING("The console shows a neutral message: firing sequence successful, Silicon unit registered firing: [usr]"), visible_message_flags = LOCAL_MESSAGE)
					else
						visible_message(SPAN_WARNING("The console shows a positive message: firing sequence successful!"), visible_message_flags = LOCAL_MESSAGE)

		if("toggle_dumbfire")
			dumbfire_mode = !dumbfire_mode
			. = TRUE

		if("viewing")
			if(usr)
				viewing_overmap(usr) ? unlook(usr) : look(usr)
				. = TRUE

		if("target")
			if(!linked || targeting)
				return
			if(!istype(linked.loc, /turf/unsimulated/map))
				to_chat(usr, SPAN_WARNING("The safeties won't let you target while you're not on the Overmap!"))
				return
			if(!length(linked.ship_weapons))
				to_chat(usr, SPAN_WARNING("No ship weapons linked to target with."))
				return
			var/obj/effect/overmap/target_obj = locate(params["ref"])
			if(!istype(target_obj) || target_obj == linked)
				return
			if(get_dist(linked, target_obj) > 7)
				to_chat(usr, SPAN_WARNING("Target is out of range!"))
				return
			selected_entrypoint = null
			selected_z = 0
			if(linked.targeting == target_obj)
				linked.detarget(target_obj, src)
			else
				if(linked.targeting)
					linked.detarget(linked.targeting, src)
				linked.target(target_obj, src)
				if(linked.targeting == target_obj && !istype(target_obj, /obj/effect/overmap/visitable))
					selected_entrypoint = SHIP_HAZARD_TARGET
			. = TRUE

		if("detarget")
			if(linked?.targeting)
				linked.detarget(linked.targeting, src)
				selected_entrypoint = null
				selected_z = 0
				. = TRUE

		if("select_entrypoint")
			if(!params["entrypoint"])
				return
			var/our_entrypoint = params["entrypoint"]
			if(our_entrypoint == SHIP_HAZARD_TARGET)
				selected_entrypoint = our_entrypoint
			else
				selected_entrypoint = names_to_entries[our_entrypoint]
			. = TRUE

		if("select_gun")
			if(!params["gun"])
				return
			var/gun_name = lowertext(params["gun"])
			for(var/obj/structure/machinery/ship_weapon/SW in linked.ship_weapons)
				if(lowertext(SW.name) == gun_name)
					cannon = SW
					. = TRUE

		if("select_z")
			if(!params["z"])
				return
			selected_z = text2num(params["z"])
			. = TRUE

		if("platform_direction")
			if(!params["dir"])
				return
			platform_direction = text2num(params["dir"])
			. = TRUE

/obj/structure/machinery/computer/ship/targeting/proc/get_gun_data(var/obj/structure/machinery/ship_weapon/SW)
	var/ammo_status = length(SW.ammunition) ? "Loaded, [length(SW.ammunition)] shots" : "Unloaded"
	var/obj/item/ship_ammunition/SA
	if(length(SW.ammunition))
		SA = SW.ammunition[1]
	. = list(
		"name" = SW.name,
		"caliber" = SW.caliber,
		"ammunition" = ammo_status,
		"ammunition_type" = capitalize_first_letters(SA ? SA.impact_type : "None Loaded")
	)

/obj/structure/machinery/computer/ship/targeting/proc/copy_entrypoints(var/z_level_filter = 0)
	. = list()
	if(istype(linked.targeting, /obj/effect/overmap/visitable))
		var/obj/effect/overmap/visitable/V = linked.targeting
		if(V.targeting_flags & TARGETING_FLAG_ENTRYPOINTS)
			for(var/obj/effect/O in V.entry_points)
				if(!z_level_filter || (z_level_filter && O.z == z_level_filter))
					. += capitalize_first_letters(O.name)
					names_to_entries[capitalize_first_letters(O.name)] = O
		if(V.targeting_flags & TARGETING_FLAG_GENERIC_WAYPOINTS)
			for(var/obj/effect/O in V.generic_waypoints)
				. += capitalize_first_letters(O.name)
				names_to_entries[capitalize_first_letters(O.name)] = O
		. = sortList(.)
	if(!length(.))
		. += SHIP_HAZARD_TARGET //No entrypoints == hazard

/obj/structure/machinery/computer/ship/targeting/proc/calculate_firing_solution()
	if(!linked?.targeting)
		return null

	var/sx = linked.x
	var/sy = linked.y
	if(istype(linked, /obj/effect/overmap/visitable/ship))
		var/obj/effect/overmap/visitable/ship/own_ship = linked
		sx += own_ship.position[1] / 2.0
		sy += own_ship.position[2] / 2.0

	var/tx = linked.targeting.x
	var/ty = linked.targeting.y
	var/vx = 0
	var/vy = 0
	if(istype(linked.targeting, /obj/effect/overmap/visitable/ship))
		var/obj/effect/overmap/visitable/ship/target_ship = linked.targeting
		tx += target_ship.position[1] / 2.0
		ty += target_ship.position[2] / 2.0
		vx = target_ship.speed[1] * 5 // tiles per second (speed * 10 / 2)
		vy = target_ship.speed[2] * 5

	var/proj_lag = 30
	if(cannon && length(cannon.ammunition))
		var/obj/item/ship_ammunition/SA = cannon.ammunition[1]
		proj_lag = max(SA.get_speed(), 1)
	var/proj_speed = 10 / proj_lag // tiles per second

	var/dx = tx - sx
	var/dy = ty - sy
	var/a = (vx * vx + vy * vy) - (proj_speed * proj_speed)
	var/b = 2 * (dx * vx + dy * vy)
	var/c = dx * dx + dy * dy

	var/intercept_t = 0
	if(abs(a) < 0.0001)
		if(abs(b) > 0.0001)
			intercept_t = max(-c / b, 0)
	else
		var/disc = b * b - 4 * a * c
		if(disc >= 0)
			var/sqrt_disc = sqrt(disc)
			var/t1 = (-b - sqrt_disc) / (2 * a)
			var/t2 = (-b + sqrt_disc) / (2 * a)
			if(t1 > 0 && t2 > 0)
				intercept_t = min(t1, t2)
			else if(t1 > 0)
				intercept_t = t1
			else if(t2 > 0)
				intercept_t = t2

	if(intercept_t <= 0)
		intercept_t = sqrt(c) / proj_speed
	intercept_t = min(intercept_t, 60)

	var/pred_x = tx + vx * intercept_t
	var/pred_y = ty + vy * intercept_t

	var/sol_bearing = round(90 - Atan2(pred_x - sx, pred_y - sy), 1)
	if(sol_bearing < 0)
		sol_bearing += 360

	var/ship_bearing = dir2angle(linked.dir)
	var/angle_diff = abs(((sol_bearing - ship_bearing + 540) % 360) - 180)
	var/in_arc = (angle_diff <= 45)

	var/snapped = (round(sol_bearing / 45) * 45) % 360
	var/sol_dir = NORTH
	switch(snapped)
		if(0)
			sol_dir = NORTH
		if(45)
			sol_dir = NORTHEAST
		if(90)
			sol_dir = EAST
		if(135)
			sol_dir = SOUTHEAST
		if(180)
			sol_dir = SOUTH
		if(225)
			sol_dir = SOUTHWEST
		if(270)
			sol_dir = WEST
		if(315)
			sol_dir = NORTHWEST

	return list(
		"pred_x" = pred_x,
		"pred_y" = pred_y,
		"bearing" = sol_bearing,
		"dir" = sol_dir,
		"dir_name" = uppertext(dir2text(sol_dir)),
		"in_arc" = in_arc,
		"intercept_time" = round(intercept_t, 0.1),
	)
