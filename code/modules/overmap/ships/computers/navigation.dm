
/obj/structure/machinery/computer/ship/navigation
	name = "navigation console"
	icon_screen = "nav"
	icon_keyboard = "cyan_key"
	icon_keyboard_emis = "cyan_key_mask"
	light_color = LIGHT_COLOR_CYAN
	circuit = /obj/item/circuitboard/ship/navigation
	/// Overrides the galactic position on the starmap, in light-years (Tau Ceti is 0,0), when both are set. For testing.
	/// Otherwise the position of the current space sector is used. See get_starmap_position().
	var/starmap_x
	var/starmap_y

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
		ui = new(user, src, "Nav", capitalize_first_letters(name), ui_x=760, ui_y=880)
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
	data["speed"] = round(connected.get_speed()*1000, 0.01)
	data["accel"] = round(connected.get_acceleration()*1000, 0.01)
	var/list/speed_xy = connected.get_speed_xy()
	data["ship_speed_x"] = speed_xy[1]
	data["ship_speed_y"] = speed_xy[2]
	data["direction"] = dir2angle(connected.dir)
	data["heading"] = connected.get_heading() ? dir2angle(connected.get_heading()) : 0
	data["ETAnext"] = get_eta()
	data["viewing"] = viewing_overmap(user)
	var/list/starmap_position = get_starmap_position(src)
	data["starmap_x"] = starmap_position[1]
	data["starmap_y"] = starmap_position[2]

	return data

/obj/structure/machinery/computer/ship/navigation/ui_static_data(mob/user)
	var/list/data = list()
	var/datum/starmap/starmap = get_starmap()
	data["starmap"] = starmap.data
	data["starmap_error"] = starmap.load_error
	return data

/obj/structure/machinery/computer/ship/navigation/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/starmap))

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
