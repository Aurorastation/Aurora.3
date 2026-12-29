/// Showing the hand-drawn image of the current sector.
#define STARGAZER_MODE_SECTOR "sector"
/// Showing the galactic starmap around the current position, rendered by bapi.
#define STARGAZER_MODE_STARMAP "starmap"

/obj/structure/machinery/stargazer
	name = "stargazer system"
	icon = 'icons/obj/machinery/stargazer.dmi'
	icon_state = "stargazer_off"
	anchored = TRUE
	density = TRUE
	pixel_x = -32
	pixel_y = -24
	/// Hologram of the current sector.
	var/image/star_system_image
	/// Hologram of the starmap; rebuilt when the position changes. Null if rendering failed.
	var/image/starmap_image
	/// Render params `starmap_image` was made with, to know when it needs re-rendering.
	var/starmap_image_key
	/// Which hologram is currently shown, one of the STARGAZER_MODE_* defines.
	var/display_mode = STARGAZER_MODE_SECTOR
	/// How long the sector hologram is shown before automatically switching to the starmap.
	var/sector_display_time = 2 MINUTES
	/// How long the starmap hologram is shown before automatically switching back to the sector.
	var/starmap_display_time = 1 MINUTE
	/// Timer for the next automatic hologram switch.
	var/display_timer_id
	/// Bumped every time the hologram is updated. The switch timer carries the value it was made with,
	/// and does nothing if it no longer matches, so a timer that outlived its deltimer() can't flip the hologram back.
	var/display_timer_token = 0

	/// How many light-years around the current position the starmap hologram shows.
	var/starmap_radius = 14
	/// Overrides the galactic position on the starmap, in light-years (Tau Ceti is 0,0), when both are set. For testing.
	/// Otherwise the position of the current space sector is used. See get_starmap_position().
	var/starmap_x
	var/starmap_y

/obj/structure/machinery/stargazer/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(!(stat & BROKEN) && !(stat & NOPOWER))
		. += SPAN_NOTICE("\The [src] shows the current sector to be <a href='byond://?src=[REF(src)];examine=1'>[SSatlas.current_sector.name]</a>.")
		. += SPAN_NOTICE("You can <a href='byond://?src=[REF(src)];starmap=1'>view the galactic starmap</a>. Touching \the [src] switches what it projects.")

/obj/structure/machinery/stargazer/Initialize(mapload, d, populate_components)
	. = ..()
	star_system_image = image(icon, null, "stargazer_[SSatlas.current_sector.name]")
	SET_PLANE_EXPLICIT(star_system_image, ABOVE_LIGHTING_PLANE, src)
	star_system_image.layer = SUPERMATTER_WALL_LAYER
	power_change()

/obj/structure/machinery/stargazer/Destroy()
	deltimer(display_timer_id)
	star_system_image = null
	starmap_image = null
	return ..()

/obj/structure/machinery/stargazer/power_change()
	..()
	update_hologram()

/obj/structure/machinery/stargazer/attack_hand(mob/user)
	if(..())
		return TRUE
	if(!is_powered())
		return TRUE
	set_display_mode(display_mode == STARGAZER_MODE_SECTOR ? STARGAZER_MODE_STARMAP : STARGAZER_MODE_SECTOR)
	user.visible_message(
		SPAN_NOTICE("[user] taps \the [src], and the hologram shifts."),
		SPAN_NOTICE("You tap \the [src], switching it to show [display_mode == STARGAZER_MODE_STARMAP ? "the galactic starmap" : "the current sector"].")
	)
	return TRUE

/// Whether the stargazer is working and should project a hologram.
/obj/structure/machinery/stargazer/proc/is_powered()
	return !(stat & (BROKEN|NOPOWER))

/// Switches to the given hologram, and restarts the automatic switching timer.
/obj/structure/machinery/stargazer/proc/set_display_mode(new_mode)
	display_mode = new_mode
	update_hologram()

/// Called by the timer to automatically switch to the other hologram.
/obj/structure/machinery/stargazer/proc/cycle_display_mode(token)
	if(token != display_timer_token)
		return // Stale timer, the hologram was updated since it was made.
	display_timer_id = null
	set_display_mode(display_mode == STARGAZER_MODE_SECTOR ? STARGAZER_MODE_STARMAP : STARGAZER_MODE_SECTOR)

/// Updates the icon, overlays, light and switching timer to match the current power state and display mode.
/obj/structure/machinery/stargazer/proc/update_hologram()
	ClearOverlays()
	deltimer(display_timer_id)
	display_timer_id = null
	display_timer_token++

	if(!is_powered())
		icon_state = "stargazer_off"
		set_light(0)
		return

	icon_state = "stargazer_on"
	var/image/hologram = star_system_image
	if(display_mode == STARGAZER_MODE_STARMAP)
		hologram = get_starmap_image()
		if(!hologram) // Rendering failed, fall back to the sector.
			display_mode = STARGAZER_MODE_SECTOR
			hologram = star_system_image
	AddOverlays(hologram)

	var/stargazer_light_color = LIGHT_COLOR_HALOGEN
	if(SSatlas.current_sector.starlight_color)
		stargazer_light_color = SSatlas.current_sector.starlight_color
	set_light(6, 2, stargazer_light_color)

	var/display_time = display_mode == STARGAZER_MODE_STARMAP ? starmap_display_time : sector_display_time
	display_timer_id = addtimer(CALLBACK(src, PROC_REF(cycle_display_mode), display_timer_token), display_time, TIMER_STOPPABLE)

/**
 * Returns the starmap hologram for the current position, rendering it if needed.
 * It is layered the same way as the hand-drawn sector holograms:
 * the empty hologram dome, the rendered map (masked to the dome by bapi), then the animated scan line on top.
 */
/obj/structure/machinery/stargazer/proc/get_starmap_image()
	var/list/params = list(
		"center" = get_starmap_position(src),
		"radius_ly" = starmap_radius,
		"radius_px" = 40,
		"width" = 96,
		"height" = 96,
		"origin_px" = list(48, 44),
		"squash" = 0.85,
		"mask" = "icons/obj/machinery/stargazer_starmap_mask.png",
		"title_y" = 9,
	)
	// Compared as JSON, as `~=` does not compare nested lists by value.
	var/key = json_encode(params)
	if(starmap_image && starmap_image_key == key)
		return starmap_image

	var/datum/starmap/starmap = get_starmap()
	var/icon/map_icon = starmap.render_icon(params)
	if(!map_icon)
		return null

	starmap_image = image(icon, null, "template_full")
	starmap_image.plane = ABOVE_LIGHTING_PLANE
	starmap_image.layer = SUPERMATTER_WALL_LAYER
	starmap_image.overlays += image(map_icon)
	starmap_image.overlays += image(icon, null, "template_line")
	starmap_image_key = key
	return starmap_image

/obj/structure/machinery/stargazer/vv_edit_var(var_name, var_value)
	. = ..()
	switch(var_name)
		if(NAMEOF(src, starmap_x), NAMEOF(src, starmap_y), NAMEOF(src, starmap_radius))
			update_hologram()
		if(NAMEOF(src, display_mode))
			if(var_value != STARGAZER_MODE_SECTOR && var_value != STARGAZER_MODE_STARMAP)
				display_mode = STARGAZER_MODE_SECTOR
			update_hologram()

/obj/structure/machinery/stargazer/Topic(href, href_list, datum/ui_state/state)
	if((stat & BROKEN) || (stat & NOPOWER))
		return TRUE
	if(!is_in_sight(usr, src))
		return TRUE
	if(usr.incapacitated(INCAPACITATION_KNOCKOUT))
		return TRUE

	if(href_list["examine"])
		to_chat(usr, SSatlas.current_sector.get_chat_description())

	if(href_list["starmap"])
		ui_interact(usr)

/obj/structure/machinery/stargazer/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/machinery/stargazer/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "StarmapViewer", "Galactic Starmap", 760, 880)
		ui.open()

/obj/structure/machinery/stargazer/ui_data(mob/user)
	var/list/data = list()
	var/list/position = get_starmap_position(src)
	data["starmap_x"] = position[1]
	data["starmap_y"] = position[2]
	return data

/obj/structure/machinery/stargazer/ui_static_data(mob/user)
	var/list/data = list()
	var/datum/starmap/starmap = get_starmap()
	data["starmap"] = starmap.data
	data["starmap_error"] = starmap.load_error
	return data

/obj/structure/machinery/stargazer/ui_assets(mob/user)
	return list(get_asset_datum(/datum/asset/simple/starmap))

#undef STARGAZER_MODE_SECTOR
#undef STARGAZER_MODE_STARMAP
