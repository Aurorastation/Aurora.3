/datum/computer_file/data/waypoint
	var/list/fields = list()

/obj/structure/machinery/computer/ship/helm
	name = "helm control console"
	icon_screen = "helm"
	icon_keyboard = "cyan_key"
	icon_keyboard_emis = "cyan_key_mask"
	light_color = LIGHT_COLOR_CYAN
	var/autopilot = 0
	var/list/known_sectors = list()
	var/dx		//desitnation
	var/dy		//coordinates
	var/list/autopilot_route = list()
	var/autopilot_warning = null
	var/autopilot_safeties = TRUE
	var/obj/effect/shuttle_landmark/selected_dock_site = null
	var/speedlimit = 1/(20 SECONDS) //top speed for autopilot, 5
	var/accellimit = 0.001 //manual limiter for acceleration

	var/list/linked_helmets = list()
	circuit = /obj/item/circuitboard/ship/helm

/obj/structure/machinery/computer/ship/helm/cockpit
	density = 0
	icon = 'icons/obj/cockpit_console.dmi'
	icon_state = "main"
	icon_screen = "helm"
	icon_keyboard = null
	circuit = null

/obj/structure/machinery/computer/ship/helm/terminal
	name = "helm control terminal"
	icon = 'icons/obj/modular_computers/modular_terminal.dmi'
	icon_screen = "helm"
	icon_keyboard = "security_key"
	icon_keyboard_emis = "security_key_mask"
	is_connected = TRUE
	has_off_keyboards = TRUE
	can_pass_under = FALSE
	light_power_on = 1

/obj/structure/machinery/computer/ship/helm/Initialize()
	. = ..()
	get_known_sectors()

/obj/structure/machinery/computer/ship/helm/Destroy()
	for(var/obj/item/clothing/head/helmet/pilot/PH as anything in linked_helmets)
		PH.linked_helm = null
	return ..()

/obj/structure/machinery/computer/ship/helm/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/clothing/head/helmet/pilot))
		if(!connected)
			to_chat(user, SPAN_WARNING("\The [src] isn't linked to any vessels!"))
			return
		var/obj/item/clothing/head/helmet/pilot/PH = attacking_item
		if(attacking_item in linked_helmets)
			to_chat(user, SPAN_NOTICE("You unlink \the [attacking_item] from \the [src]."))
			PH.set_console(null)
		else
			to_chat(user, SPAN_NOTICE("You link \the [attacking_item] to \the [src]."))
			PH.set_console(src)
			PH.set_hud_maptext("| Ship Status | [connected.x]-[connected.y] |<br>Speed: [connected.get_speed()] | Acceleration: [get_acceleration()]<br>ETA to Next Grid: [get_eta()]")
		check_processing()
		return
	return ..()

/obj/structure/machinery/computer/ship/helm/proc/get_known_sectors()
	var/area/overmap/map = GLOB.map_overmap
	if(!map)
		return
	for(var/obj/effect/overmap/visitable/sector/S in map)
		if (S.known)
			var/datum/computer_file/data/waypoint/R = new()
			R.fields["name"] = S.name
			R.fields["x"] = S.x
			R.fields["y"] = S.y
			known_sectors[S.name] = R

/obj/structure/machinery/computer/ship/helm/proc/check_processing()
	if(autopilot || length(linked_helmets))
		START_PROCESSING(SSprocessing, src)
		return
	STOP_PROCESSING(SSprocessing, src)

/obj/structure/machinery/computer/ship/helm/process()
	..()
	if (autopilot && dx && dy)
		var/list/hazard = autopilot_safeties ? check_route_hazard() : null
		if(hazard)
			connected.adjust_speed(-connected.speed[1], -connected.speed[2])
			autopilot = 0
			autopilot_warning = "Hazard ([hazard["name"]]) detected on route at [hazard["x"]]:[hazard["y"]]! Autopilot disengaged."
			visible_message(SPAN_WARNING("\The [src] chimes urgently: \"[autopilot_warning]\""), visible_message_flags = LOCAL_MESSAGE)
			playsound(src, 'sound/machines/buzz-sigh.ogg', 50, FALSE)
			check_processing()
			SStgui.update_uis(src)
		else
			var/turf/T = locate(dx,dy,SSatlas.current_map.overmap_z)
			if(length(autopilot_route) <= 1 && selected_dock_site && istype(connected, /obj/effect/overmap/visitable/ship/landable))
				var/obj/effect/overmap/visitable/ship/landable/L = connected
				var/datum/shuttle/autodock/overmap/shuttle = SSshuttle.shuttles[L.shuttle]
				if(istype(shuttle) && get_dist(connected, T) <= shuttle.range)
					if(selected_dock_site.is_valid(shuttle) && shuttle.can_launch())
						connected.adjust_speed(-connected.speed[1], -connected.speed[2])
						shuttle.set_destination(selected_dock_site)
						shuttle.launch(src)
						visible_message(SPAN_NOTICE("\The [src] engages auto-docking sequence for [selected_dock_site.name]."), visible_message_flags = LOCAL_MESSAGE)
					else
						autopilot_warning = "Auto-docking failed at [selected_dock_site.name]: landing site invalid or shuttle cannot launch."
						playsound(src, 'sound/machines/buzz-sigh.ogg', 50, FALSE)
					autopilot = 0
					autopilot_route.Cut()
					selected_dock_site = null
					sync_route_target()
					check_processing()
					SStgui.update_uis(src)
					return
			if(connected.loc == T)
				if(length(autopilot_route) > 1)
					autopilot_route.Cut(1, 2)
					sync_route_target()
					SStgui.update_uis(src)
				else if(connected.is_still())
					autopilot = 0
					autopilot_route.Cut()
					sync_route_target()
					check_processing()
					SStgui.update_uis(src)
				else
					connected.decelerate()
			else
				var/brake_path = connected.get_brake_path()
				var/direction = get_dir(connected.loc, T)
				var/acceleration = min(connected.get_acceleration(), accellimit)
				var/speed = connected.get_speed()
				var/heading = connected.get_heading()

				// Destination is current grid or speedlimit is exceeded
				if ((get_dist(connected.loc, T) <= brake_path) || speed > speedlimit)
					connected.decelerate()
				// Heading does not match direction
				else if (heading & ~direction)
					connected.accelerate(turn(heading & ~direction, 180), accellimit)
				// All other cases, move toward direction
				else if (speed + acceleration <= speedlimit)
					connected.accelerate(direction, accellimit)
	for(var/obj/item/clothing/head/helmet/pilot/PH as anything in linked_helmets)
		PH.set_hud_maptext("| Ship Status | [connected.x]-[connected.y] |<br>Speed: [round(connected.get_speed()*1000, 0.01)] | Acceleration: [get_acceleration()]<br>ETA to Next Grid: [get_eta()]")
		PH.check_ship_overlay(PH.loc, connected)

/obj/structure/machinery/computer/ship/helm/relaymove(mob/living/user, direction)
	. = ..()

	if(viewing_overmap(user) && connected)
		var/pilot_level = user.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
		if(!HAS_TRAIT(user, TRAIT_CAN_PILOT_SHIPS) && pilot_level && (pilot_level - connected.pilot_class) <= 0 && prob(35))
			direction = turn(direction, pick(45, -45))
			to_chat(user, SPAN_WARNING("The helm's manual controls buck, veering your burn slightly off-course!"))
		connected.relaymove(user, direction, accellimit)
		return 1

/obj/structure/machinery/computer/ship/helm/ui_interact(mob/user, datum/tgui/ui)
	if(!connected)
		balloon_alert(user, "no connection!")
		return

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Helm", capitalize_first_letters(name))
		RegisterSignal(ui, COMSIG_TGUI_CLOSE, PROC_REF(handle_unlook_signal))
		ui.open()

/obj/structure/machinery/computer/ship/helm/ui_data(mob/user)
	var/list/data = list()

	var/turf/T = get_turf(connected)
	var/obj/effect/overmap/visitable/sector/current_sector = locate() in T

	data["sector"] = current_sector ? current_sector.name : "Deep Space"
	data["sector_info"] = current_sector ? current_sector.desc : "Not Available"
	data["landed"] = connected.get_landed_info()
	data["ship_coord_x"] = connected.x
	data["ship_coord_y"] = connected.y
	var/ship_pos_x = connected.x
	var/ship_pos_y = connected.y
	if(istype(connected, /obj/effect/overmap/visitable/ship))
		ship_pos_x += connected.position[1] / 2.0
		ship_pos_y += connected.position[2] / 2.0
	data["ship_pos_x"] = ship_pos_x
	data["ship_pos_y"] = ship_pos_y
	data["overmap_size"] = SSatlas.current_map?.overmap_size || world.maxx
	data["dest"] = dy && dx
	data["autopilot_x"] = dx
	data["autopilot_y"] = dy
	data["speedlimit"] = speedlimit ? speedlimit*1000 : "Halted"
	data["accel"] = get_acceleration()
	data["heading"] = connected.get_heading() ? dir2angle(connected.get_heading()) : 0
	data["direction"] = dir2angle(connected.dir)
	data["autopilot"] = autopilot
	data["autopilot_safeties"] = autopilot_safeties
	data["autopilot_route"] = autopilot_route
	data["autopilot_warning"] = autopilot_warning
	data["docking_sites"] = get_route_docking_sites()
	data["selected_dock_site"] = selected_dock_site ? "[REF(selected_dock_site)]" : null
	data["manual_control"] = viewing_overmap(user)
	data["canburn"] = autopilot ? FALSE : connected.can_burn()
	data["burn_lock_reason"] = data["canburn"] ? null : get_burn_lock_reason()
	data["sensors_online"] = are_sensors_online()
	data["canturn"] = connected.can_turn()
	data["cancombatroll"] = connected.can_combat_roll()
	data["cancombatturn"] = connected.can_combat_turn()
	data["accellimit"] = accellimit*1000

	var/speed = round(connected.get_speed()*1000, 0.01)
	data["speed"] = speed
	if(connected.get_speed() < SHIP_SPEED_SLOW)
		data["speed_slow"] = TRUE
	if(connected.get_speed() > SHIP_SPEED_FAST)
		data["speed_fast"] = TRUE
	var/list/speed_xy = connected.get_speed_xy()
	data["ship_speed_x"] = speed_xy[1]
	data["ship_speed_y"] = speed_xy[2]

	data["ETAnext"] = get_eta()

	var/list/locations[0]
	for (var/key in known_sectors)
		var/datum/computer_file/data/waypoint/R = known_sectors[key]
		var/list/rdata[0]
		rdata["name"] = R.fields["name"]
		rdata["x"] = R.fields["x"]
		rdata["y"] = R.fields["y"]
		rdata["reference"] = "[REF(R)]"
		locations.Add(list(rdata))

	data["locations"] = locations

	var/list/nearby_objects = list()
	var/list/potential_objects = list()

	for(var/obj/effect/overmap/nearby in range(10, connected))
		if(!nearby.requires_contact)
			potential_objects |= nearby

	for(var/obj/structure/machinery/computer/ship/sensors/sensor in connected.consoles)
		for(var/obj/effect/overmap/identified_contact in sensor.contact_datums)
			potential_objects |= identified_contact

	for(var/obj/effect/overmap/contact in potential_objects)
		if(contact == connected || (!contact.scannable && !istype(contact, /obj/effect/overmap/event)))
			continue
		var/contact_x = contact.x
		var/contact_y = contact.y
		var/contact_type = "object"
		var/contact_dir = 0
		var/contact_landed = FALSE
		var/contact_speed = 0
		var/contact_speed_x = 0
		var/contact_speed_y = 0
		if(istype(contact, /obj/effect/overmap/visitable/ship))
			var/obj/effect/overmap/visitable/ship/contact_ship = contact
			contact_x += contact_ship.position[1] / 2.0
			contact_y += contact_ship.position[2] / 2.0
			contact_type = "ship"
			contact_dir = dir2angle(contact_ship.dir)
			contact_speed = round(contact_ship.get_speed() * 1000, 0.01)
			contact_speed_x = contact_ship.speed[1]
			contact_speed_y = contact_ship.speed[2]
			var/obj/effect/overmap/visitable/ship/landable/contact_landable = contact_ship
			if(istype(contact_landable) && contact_landable.status == SHIP_STATUS_LANDED)
				contact_landed = TRUE
		else if(istype(contact, /obj/effect/overmap/visitable/sector))
			contact_type = "sector"
		else if(istype(contact, /obj/effect/overmap/event))
			contact_type = "hazard"

		nearby_objects.Add(list(list(
			"name" = contact.name,
			"x" = contact_x,
			"y" = contact_y,
			"type" = contact_type,
			"dir" = contact_dir,
			"landed" = contact_landed,
			"speed" = contact_speed,
			"speed_x" = contact_speed_x,
			"speed_y" = contact_speed_y,
		)))

	data["nearby_objects"] = nearby_objects

	return data

/obj/structure/machinery/computer/ship/helm/proc/get_acceleration()
	return min(round(connected.get_acceleration()*1000, 0.01),accellimit*1000)

/obj/structure/machinery/computer/ship/helm/proc/get_eta()
	var/ETA = connected.ETA()
	if(ETA && connected.get_speed())
		return "[round(ETA/7)] seconds"
	else
		return "N/A"

/obj/structure/machinery/computer/ship/helm/proc/get_route_docking_sites()
	var/list/sites = list()
	if(!istype(connected, /obj/effect/overmap/visitable/ship/landable))
		return sites
	var/obj/effect/overmap/visitable/ship/landable/L = connected
	var/datum/shuttle/autodock/overmap/shuttle = SSshuttle.shuttles[L.shuttle]
	if(!istype(shuttle))
		return sites
	var/tx = length(autopilot_route) ? autopilot_route[length(autopilot_route)]["x"] : dx
	var/ty = length(autopilot_route) ? autopilot_route[length(autopilot_route)]["y"] : dy
	if(!tx || !ty || !SSatlas.current_map?.overmap_z)
		return sites
	var/turf/T = locate(tx, ty, SSatlas.current_map.overmap_z)
	if(!T)
		return sites
	for(var/obj/effect/overmap/visitable/V in T)
		if(V == connected)
			continue
		var/list/waypoints = V.get_waypoints(shuttle.name)
		for(var/obj/effect/shuttle_landmark/LZ in waypoints)
			if(LZ.is_valid(shuttle))
				sites.Add(list(list(
					"name" = "[waypoints[LZ]] - [LZ.name]",
					"ref" = "[REF(LZ)]",
				)))
	return sites

/obj/structure/machinery/computer/ship/helm/proc/sync_route_target()
	if(length(autopilot_route))
		dx = autopilot_route[1]["x"]
		dy = autopilot_route[1]["y"]
	else
		dx = 0
		dy = 0

/obj/structure/machinery/computer/ship/helm/proc/check_route_hazard()
	if(!connected || !SSatlas.current_map?.overmap_z)
		return null
	var/list/waypoints = length(autopilot_route) ? autopilot_route : ((dx && dy) ? list(list("x" = dx, "y" = dy)) : list())
	if(!length(waypoints))
		return null

	var/cx = connected.x
	var/cy = connected.y
	var/oz = SSatlas.current_map.overmap_z
	var/max_steps = world.maxx + world.maxy

	for(var/list/wp as anything in waypoints)
		var/tx = wp["x"]
		var/ty = wp["y"]
		var/steps = 0
		while((cx != tx || cy != ty) && steps < max_steps)
			steps++
			if(cx < tx)
				cx++
			else if(cx > tx)
				cx--
			if(cy < ty)
				cy++
			else if(cy > ty)
				cy--
			var/turf/T = locate(cx, cy, oz)
			if(!T)
				continue
			var/obj/effect/overmap/event/E = locate() in T
			if(E)
				return list("name" = E.name, "x" = cx, "y" = cy)
	return null

/obj/structure/machinery/computer/ship/helm/proc/get_burn_lock_reason()
	if(!connected)
		return "No Vessel Linked"
	if(istype(connected, /obj/effect/overmap/visitable/ship/landable))
		var/obj/effect/overmap/visitable/ship/landable/L = connected
		if(L.status == SHIP_STATUS_LANDED)
			return "Docking Clamps Enabled"
		if(L.status == SHIP_STATUS_TRANSIT)
			return "Docking Sequence Initiated"
	if(connected.halted)
		return "Helm Controls Halted"
	if(autopilot)
		return "AUTOPILOT ENGAGED"
	var/engines_ready = FALSE
	var/any_engine_on = FALSE
	for(var/datum/ship_engine/E in connected.engines)
		if(E.can_burn())
			engines_ready = TRUE
			break
		if(E.is_on() == 1)
			any_engine_on = TRUE
	if(!engines_ready)
		return any_engine_on ? "No Fuel Flow" : "Engines Offline"
	if(world.time < connected.last_burn + connected.burn_delay)
		return "Thrusters Cycling"
	return null

/obj/structure/machinery/computer/ship/helm/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE

	if(!connected)
		return TRUE

	if(action == "add")
		var/datum/computer_file/data/waypoint/R = new()
		var/sec_name = input("Input naviation entry name", "New navigation entry", "Sector #[known_sectors.len]") as text
		if(!CanInteract(usr, GLOB.physical_state))
			return FALSE
		if(!sec_name)
			sec_name = "Sector #[known_sectors.len]"
		R.fields["name"] = sec_name
		if(sec_name in known_sectors)
			to_chat(usr, SPAN_WARNING("Sector with that name already exists, please input a different name."))
			return TRUE
		switch(params["add"])
			if("current")
				R.fields["x"] = connected.x
				R.fields["y"] = connected.y
			if("new")
				var/newx = input("Input new entry x coordinate", "Coordinate input", connected.x) as num
				if(!CanInteract(usr, GLOB.physical_state))
					return TRUE
				var/newy = input("Input new entry y coordinate", "Coordinate input", connected.y) as num
				if(!CanInteract(usr, GLOB.physical_state))
					return FALSE
				R.fields["x"] = clamp(newx, 1, world.maxx)
				R.fields["y"] = clamp(newy, 1, world.maxy)
		known_sectors[sec_name] = R

	if (action == "remove")
		var/datum/computer_file/data/waypoint/R = locate(params["remove"])
		if(R)
			known_sectors.Remove(R.fields["name"])
			qdel(R)

	if (action == "setx")
		var/newx = input("Input new destination x coordinate", "Coordinate input", dx) as num|null
		if(!CanInteract(usr, GLOB.physical_state))
			return
		if (newx)
			dx = clamp(newx, 1, world.maxx)
			autopilot_warning = null
			if(length(autopilot_route))
				autopilot_route[1]["x"] = dx
			else if(dy)
				autopilot_route = list(list("x" = dx, "y" = dy))

	if (action == "sety")
		var/newy = input("Input new destination y coordinate", "Coordinate input", dy) as num|null
		if(!CanInteract(usr, GLOB.physical_state))
			return
		if (newy)
			dy = clamp(newy, 1, world.maxy)
			autopilot_warning = null
			if(length(autopilot_route))
				autopilot_route[1]["y"] = dy
			else if(dx)
				autopilot_route = list(list("x" = dx, "y" = dy))

	if (action == "xy")
		dx = text2num(params["x"])
		dy = text2num(params["y"])
		autopilot_warning = null
		if(dx && dy)
			autopilot_route = list(list("x" = dx, "y" = dy))

	if (action == "plot_route")
		var/max_coord = SSatlas.current_map?.overmap_size || world.maxx
		var/wx = clamp(round(text2num(params["x"])), 1, max_coord)
		var/wy = clamp(round(text2num(params["y"])), 1, max_coord)
		autopilot_warning = null
		selected_dock_site = null
		if(text2num(params["append"]))
			autopilot_route += list(list("x" = wx, "y" = wy))
		else
			autopilot_route = list(list("x" = wx, "y" = wy))
		sync_route_target()

	if (action == "select_dock_site")
		var/site_ref = params["ref"]
		if(!site_ref)
			selected_dock_site = null
		else
			var/obj/effect/shuttle_landmark/LZ = locate(site_ref)
			if(istype(LZ))
				selected_dock_site = LZ

	if (action == "reset")
		autopilot_route.Cut()
		selected_dock_site = null
		dx = 0
		dy = 0
		autopilot = 0
		autopilot_warning = null
		check_processing()

	if (action == "roll")
		var/ndir = text2num(params["roll"])
		if(ishuman(usr))
			var/mob/living/carbon/human/H = usr
			var/pilot_level = H.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
			if(!isnull(pilot_level))
				pilot_level = (pilot_level - SKILL_LEVEL_UNFAMILIAR)
			// Soft restriction. You can unconfidently pilot ships a level above with penalties
			var/unconfident = (pilot_level - connected.pilot_class) <= -1 // A difference of 0 means skill level matches pilot class

			var/dir_to_move = turn(connected.dir, ndir == WEST ? 90 : -90)
			var/turf/new_turf = get_step(connected, dir_to_move)
			if(new_turf.x > SSatlas.current_map.overmap_size || new_turf.y > SSatlas.current_map.overmap_size)
				to_chat(H, SPAN_WARNING("Automated piloting safeties prevent you from going into deep space."))
				return
			var/maneuver_delay = get_combat_maneuver_delay(H)
			if((!maneuver_delay || do_after(H, maneuver_delay)) && connected.can_combat_roll())
				visible_message(SPAN_DANGER("[H] tilts the yoke all the way to the [ndir == WEST ? "left" : "right"]!"), visible_message_flags = LOCAL_MESSAGE)
				connected.combat_roll(ndir, get_pilot_burn_modifier(H))
				apply_combat_cooldown_reduction(H, is_roll = TRUE)
				if(!isnull(pilot_level) && unconfident && prob(60))
					ndir = pick(NORTH, SOUTH)
					connected.forceMove(get_step(connected, ndir))
					if(connected.pilot_class != PILOTING_CLASS_TWO && prob(70))
						connected.forceMove(get_step(connected, ndir))
						to_chat(H, SPAN_WARNING("You don't need to be an expert to realize you fumbled that."))
					H.visible_message(SPAN_DANGER("[H]'s grip slips!"), SPAN_DANGER("Your handling slips and the vessel teeters off trajectory!"))
		if(issilicon(usr))
			var/mob/living/silicon/H = usr
			var/dir_to_move = turn(connected.dir, ndir == WEST ? 90 : -90)
			var/turf/new_turf = get_step(connected, dir_to_move)
			if(new_turf.x > SSatlas.current_map.overmap_size || new_turf.y > SSatlas.current_map.overmap_size)
				to_chat(H, SPAN_WARNING("Your integrated safeguards prevent you from going into deep space."))
				return
			if(do_after(H, 1 SECOND) && connected.can_combat_roll())
				visible_message(SPAN_DANGER("[H] remotely tilts the yoke systematically all the way to the [ndir == WEST ? "left" : "right"]!"), visible_message_flags = LOCAL_MESSAGE)
				connected.combat_roll(ndir)

	if (action == "manual")
		viewing_overmap(usr) ? unlook(usr) : look(usr)

	if (action == "speedlimit")
		var/newlimit = input("Input new speed limit for autopilot (0 to brake)", "Autopilot speed limit", speedlimit*1000) as num|null
		if(newlimit)
			speedlimit = clamp(newlimit/1000, 0, 100)

	if (action == "accellimit")
		if(!isnull(params["delta"]))
			var/delta = text2num(params["delta"]) / 1000
			var/max_accel = max(connected.get_acceleration(), 0.1)
			accellimit = clamp(round(accellimit + delta, 0.0001), 0.0001, max_accel)
		else
			var/newlimit = input("Input new acceleration limit", "Acceleration limit", accellimit*1000) as num|null
			if(newlimit)
				accellimit = max(newlimit/1000, 0)

	if(isliving(usr))// AI and robots are allowed to pilot now!
		if (action == "move")
			if(autopilot)
				return TRUE
			var/mob/living/H = usr
			var/pilot_level = H.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
			var/burn_dir = connected.dir
			var/lateral = text2num(params["lateral"])
			if(params["reverse"])
				burn_dir = turn(connected.dir, 180)
			else if(lateral == WEST)
				burn_dir = turn(connected.dir, 90)
			else if(lateral == EAST)
				burn_dir = turn(connected.dir, -90)
			if(!isnull(pilot_level))
				pilot_level = pilot_level - SKILL_LEVEL_UNFAMILIAR
			var/unconfident =  (pilot_level - connected.pilot_class) <= -1

			if(!isnull(pilot_level) && unconfident)
				to_chat(H, SPAN_NOTICE("You begin burning up the vessel's speed..."))
				if((connected.pilot_class != PILOTING_CLASS_TWO && do_after(H, 2 SECONDS)) || (connected.pilot_class == PILOTING_CLASS_TWO && do_after(H, 1 SECOND)))
					connected.relaymove(H, burn_dir, accellimit)
					if(prob(65)) //Can't ignore the 1s burn_delay, so manually do the proc to adjust speed instead
						var/acceleration = min(connected.get_burn_acceleration(), accellimit)
						var/theta = dir2degree(burn_dir)
						if(connected.pilot_class == PILOTING_CLASS_MAX && prob(70))
							acceleration *= 2
							to_chat(H, SPAN_DANGER("Too fast!"))
						connected.adjust_speed(acceleration * cos(theta), acceleration * sin(theta))
						H.visible_message(SPAN_WARNING("[H] motions strongly at \the [src]"), SPAN_WARNING("The speed picks up faster than anticipated."))
				else
					return
			if(prob(H.confused * 5))
				burn_dir = turn(burn_dir, pick(45, -45))
			connected.relaymove(usr, burn_dir, accellimit)
			addtimer(CALLBACK(src, PROC_REF(refresh_ui)), connected.burn_delay + 1)

		if (action == "turn")
			var/ndir = text2num(params["turn"])
			if(ishuman(usr))
				var/mob/living/carbon/human/H = usr
				var/pilot_level = H.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
				if(!isnull(pilot_level))
					pilot_level = pilot_level - SKILL_LEVEL_UNFAMILIAR
				var/unconfident =  (pilot_level - connected.pilot_class) <= -1

				var/burn_mod = get_pilot_burn_modifier(H)
				if(connected.can_turn() && !isnull(pilot_level) && unconfident)
					to_chat(H, SPAN_NOTICE("You feel you can work a turn [ndir == WEST ? "left" : "right"] here..."))
					if((connected.pilot_class != PILOTING_CLASS_TWO && do_after(H, 3 SECONDS))  || (connected.pilot_class == PILOTING_CLASS_TWO && do_after(H, 1 SECOND)))
						connected.turn_ship(ndir, burn_mod)
						if(prob(60))
							connected.turn_ship(ndir, burn_mod)
							if(connected.pilot_class == PILOTING_CLASS_MAX && prob(70))
								connected.turn_ship(ndir, burn_mod)
								to_chat(H, SPAN_DANGER("Too far!"))
							H.visible_message(SPAN_WARNING("[H] swerves inaccurately on \the [src]"), SPAN_WARNING("You're imprecise and make a wider turn."))
						addtimer(CALLBACK(src, PROC_REF(refresh_ui)), min(connected.vessel_mass / 10, 1) SECONDS + 1)

					else // When moving/interrupted mid-action, always get worse result
						connected.turn_ship(ndir, burn_mod)
						connected.turn_ship(ndir, burn_mod)
						if(prob(70))
							connected.turn_ship(ndir, burn_mod)
							to_chat(H, SPAN_DANGER("Damn it!"))
						H.visible_message(SPAN_WARNING("[H] swerves loosely on \the [src]."), SPAN_WARNING("Your negligence overshoots the turning."))
						addtimer(CALLBACK(src, PROC_REF(refresh_ui)), min(connected.vessel_mass / 10, 1) SECONDS + 1)

				else if(connected.can_turn()) // Normal, w/o penalty
					connected.turn_ship(ndir, burn_mod)
					addtimer(CALLBACK(src, PROC_REF(refresh_ui)), min(connected.vessel_mass / 10, 1) SECONDS + 1)
			else if(connected.can_turn()) // For AI and robots
				connected.turn_ship(ndir)
				addtimer(CALLBACK(src, PROC_REF(refresh_ui)), min(connected.vessel_mass / 10, 1) SECONDS + 1)

		if (action == "combat_turn")
			var/ndir = text2num(params["combat_turn"])
			if(ishuman(usr))
				var/mob/living/carbon/human/H = usr
				var/maneuver_delay = get_combat_maneuver_delay(H)
				if((!maneuver_delay || do_after(H, maneuver_delay)) && connected.can_combat_turn())
					visible_message(SPAN_DANGER("[H] twists the yoke all the way to the [ndir == WEST ? "left" : "right"]!"), visible_message_flags = LOCAL_MESSAGE)
					connected.combat_turn(ndir, get_pilot_burn_modifier(H))
					apply_combat_cooldown_reduction(H, is_roll = FALSE)
			if(issilicon(usr))
				var/mob/living/silicon/H = usr
				if(do_after(H, 1 SECOND) && connected.can_combat_turn())
					visible_message(SPAN_DANGER("[H] remotely twists the yoke systematically all the way to the [ndir == WEST ? "left" : "right"]!"), visible_message_flags = LOCAL_MESSAGE)
					connected.combat_turn(ndir)

		if (action == "brake")
			if(autopilot)
				return TRUE
			if(ishuman(usr))
				var/mob/living/carbon/human/H = usr
				var/pilot_level =  H.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
				if(!isnull(pilot_level))
					pilot_level = pilot_level - SKILL_LEVEL_UNFAMILIAR
				var/unconfident = (pilot_level - connected.pilot_class) <= -1

				if(!isnull(pilot_level) && unconfident)
					to_chat(H, SPAN_NOTICE("You begin clamping down the vessel's speed..."))
					if((connected.pilot_class != PILOTING_CLASS_TWO && do_after(H, 2 SECONDS)) || (connected.pilot_class == PILOTING_CLASS_TWO && do_after(H, 1 SECOND)))
						connected.decelerate()
						if(prob(60)) // Can't ignore the 1s burn_delay, so manually do decelerate()'s effects instead
							var/magnitude_velocity = ((connected.speed[1] ** 2) + (connected.speed[2] **2)) ** (1/2)
							var/alpha = min(connected.get_burn_acceleration(), magnitude_velocity)
							var/delta_x = -(connected.speed[1] / magnitude_velocity) * alpha
							var/delta_y = -(connected.speed[2] / magnitude_velocity) * alpha
							if(connected.pilot_class != PILOTING_CLASS_TWO && prob(70))
								delta_x *= 2
								delta_y *= 2
							connected.adjust_speed(delta_x, delta_y)
							to_chat(H, SPAN_WARNING("That clamp was stronger than intended."))
					else
						return
				else // Normal, w/o penalty
					connected.decelerate()
					addtimer(CALLBACK(src, PROC_REF(refresh_ui)), connected.burn_delay + 1)
			else
				connected.decelerate()
				addtimer(CALLBACK(src, PROC_REF(refresh_ui)), connected.burn_delay + 1)

		if (action == "toggle_safeties")
			autopilot_safeties = !autopilot_safeties
			if(!autopilot_safeties)
				autopilot_warning = null

		if (action == "apilot")
			if(!autopilot)
				autopilot_warning = null
				var/list/hazard = autopilot_safeties ? check_route_hazard() : null
				if(hazard)
					autopilot_warning = "Hazard ([hazard["name"]]) detected on route at [hazard["x"]]:[hazard["y"]]! Cannot engage autopilot."
					playsound(src, 'sound/machines/buzz-sigh.ogg', 50, FALSE)
				else
					autopilot = 1
			else
				autopilot = 0
			check_processing()
	else
		return TRUE

	add_fingerprint(usr)
	SStgui.update_uis(src)

/obj/structure/machinery/computer/ship/helm/proc/refresh_ui()
	SStgui.update_uis(src)

/obj/structure/machinery/computer/ship/helm/proc/get_pilot_burn_modifier(mob/user)
	var/pilot_level = user?.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
	if(isnull(pilot_level))
		return 1
	return max(0.5, 1 - (pilot_level - SKILL_LEVEL_FAMILIAR) * 0.15)

/obj/structure/machinery/computer/ship/helm/proc/get_combat_maneuver_delay(mob/user)
	var/pilot_level = user?.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
	if(isnull(pilot_level))
		return 1 SECOND
	return max(0, (SKILL_LEVEL_PROFESSIONAL - pilot_level) * 0.5 SECONDS)

/obj/structure/machinery/computer/ship/helm/proc/apply_combat_cooldown_reduction(mob/user, is_roll = FALSE)
	var/pilot_level = user?.GetComponent(PILOT_SPACECRAFT_SKILL_COMPONENT)?.skill_level
	if(isnull(pilot_level) || pilot_level <= SKILL_LEVEL_UNFAMILIAR)
		return
	var/reduction_ratio = clamp((pilot_level - SKILL_LEVEL_UNFAMILIAR) * 0.1, 0, 0.5)
	if(is_roll)
		var/cooldown = min(connected.vessel_mass / 100, 100) SECONDS
		connected.last_combat_roll -= cooldown * reduction_ratio
	else
		var/cooldown = min(connected.vessel_mass / 200, 20) SECONDS
		connected.last_combat_turn -= cooldown * reduction_ratio

/obj/structure/machinery/computer/ship/navigation
	name = "navigation console"
	icon_screen = "nav"
	icon_keyboard = "cyan_key"
	icon_keyboard_emis = "cyan_key_mask"
	light_color = LIGHT_COLOR_CYAN
	circuit = /obj/item/circuitboard/ship/navigation

/obj/structure/machinery/computer/ship/navigation/cockpit
	density = 0
	icon = 'icons/obj/cockpit_console.dmi'
	icon_state = "right"
	icon_screen = "blue"
	icon_keyboard = null
	circuit = null

/obj/structure/machinery/computer/ship/navigation/terminal
	name = "navigation terminal"
	icon = 'icons/obj/modular_computers/modular_terminal.dmi'
	icon_screen = "nav"
	icon_keyboard = "generic_key"
	icon_keyboard_emis = "generic_key_mask"
	is_connected = TRUE
	has_off_keyboards = TRUE
	can_pass_under = FALSE
	light_power_on = 1

/obj/structure/machinery/computer/ship/navigation/attack_hand(mob/user)
	. = ..()
	if(stat & (NOPOWER|BROKEN))
		return FALSE
	if(use_check_and_message(user))
		return FALSE
	if(!emagged && !allowed(user))
		to_chat(user, SPAN_WARNING("Access denied."))
		return FALSE
	user.set_machine(src)
	ui_interact(user)

/obj/structure/machinery/computer/ship/navigation/ui_interact(mob/user, datum/tgui/ui)
	if(!connected)
		balloon_alert(user, "no connection!")
		return

	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Nav", capitalize_first_letters(name), ui_x=470, ui_y=320)
		RegisterSignal(ui, COMSIG_TGUI_CLOSE, PROC_REF(handle_unlook_signal))
		ui.open()

/obj/structure/machinery/computer/ship/navigation/ui_data(mob/user)
	var/list/data = list()

	var/turf/T = get_turf(connected)
	var/obj/effect/overmap/visitable/sector/current_sector = locate() in T

	data["sector"] = current_sector ? current_sector.name : "Deep Space"
	data["sector_info"] = current_sector ? current_sector.desc : "Not Available"
	data["ship_coord_x"] = connected.x
	data["ship_coord_y"] = connected.y
	var/ship_pos_x = connected.x
	var/ship_pos_y = connected.y
	if(istype(connected, /obj/effect/overmap/visitable/ship))
		ship_pos_x += connected.position[1] / 2.0
		ship_pos_y += connected.position[2] / 2.0
	data["ship_pos_x"] = ship_pos_x
	data["ship_pos_y"] = ship_pos_y
	data["overmap_size"] = SSatlas.current_map?.overmap_size || world.maxx
	data["speed"] = round(connected.get_speed()*1000, 0.01)
	data["accel"] = round(connected.get_acceleration()*1000, 0.01)
	var/list/speed_xy = connected.get_speed_xy()
	data["ship_speed_x"] = speed_xy[1]
	data["ship_speed_y"] = speed_xy[2]
	data["direction"] = dir2angle(connected.dir)
	data["heading"] = connected.get_heading() ? dir2angle(connected.get_heading()) : 0
	data["ETAnext"] = get_eta()
	data["viewing"] = viewing_overmap(user)

	return data

/obj/structure/machinery/computer/ship/navigation/proc/get_eta()
	var/ETA = connected.ETA()
	if(ETA && connected.get_speed())
		return "[round(ETA/7)] seconds"
	else
		return "N/A"

/obj/structure/machinery/computer/ship/navigation/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..())
		return TRUE

	if(!connected)
		return TRUE

	if(action == "viewing")
		viewing_overmap(usr) ? unlook(usr) : look(usr)

	add_fingerprint(usr)
