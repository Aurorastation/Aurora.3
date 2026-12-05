// Screen objects hereon out.
/atom/movable/screen/mecha
	name = "hardpoint"
	icon = 'icons/hud/mecha/mecha_hud.dmi'
	icon_state = "hardpoint"
	var/mob/living/heavy_vehicle/owner
	maptext_y = 11
	maptext_width = 32

/atom/movable/screen/mecha/proc/notify_user(var/mob/user, var/text)
	if(user && user.loc == owner)
		to_chat(user, text)

/atom/movable/screen/mecha/radio
	name = "radio"
	icon_state = "base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'>RADIO</span></span></div>"
	maptext_x = 0
	maptext_y = 11

/atom/movable/screen/mecha/radio/Click()
	if(..())
		if(owner.radio)
			owner.radio.attack_self(usr)

/atom/movable/screen/mecha/Initialize()
	. = ..()
	var/mob/living/heavy_vehicle/newowner = loc
	if(!istype(newowner))
		return INITIALIZE_HINT_QDEL
	owner = newowner

/atom/movable/screen/mecha/Destroy(force)
	owner = null
	. = ..()

/atom/movable/screen/mecha/Click()
	return (!owner || !usr.incapacitated() && (usr == owner || usr.loc == owner))

/atom/movable/screen/mecha/hardpoint
	name = "hardpoint"
	var/hardpoint_tag
	var/obj/item/holding

	maptext_x = 34
	maptext_y = 3
	maptext_width = 120

/atom/movable/screen/mecha/hardpoint/Destroy()
	holding = null
	hardpoint_tag = null
	. = ..()

/atom/movable/screen/mecha/hardpoint/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	..()
	if(holding)
		holding.screen_loc = screen_loc

/atom/movable/screen/mecha/hardpoint/proc/update_system_info()
	// No point drawing it if we have no item to use or nobody to see it.
	if(!holding || !owner)
		return

	var/has_pilot_with_client = owner.client
	if(!has_pilot_with_client && LAZYLEN(owner.pilots))
		for(var/thing in owner.pilots)
			var/mob/pilot = thing
			if(pilot.client)
				has_pilot_with_client = TRUE
				break

	if(!has_pilot_with_client)
		return

	var/list/new_overlays = list()
	if(!owner.get_cell() || (owner.get_cell().charge <= 0))
		overlays.Cut()
		maptext = ""
		return

	maptext = MAPTEXT_SPESSFONT("[holding.get_hardpoint_maptext()]")

	var/ui_damage = (!owner.body.diagnostics || !owner.body.diagnostics.is_functional() || ((owner.emp_damage>EMP_GUI_DISRUPT) && prob(owner.emp_damage)))

	var/value = holding.get_hardpoint_status_value()
	if(isnull(value))
		overlays.Cut()
		return

	if(ui_damage)
		value = -1
		maptext = "ERROR"
	else
		if((owner.emp_damage>EMP_GUI_DISRUPT) && prob(owner.emp_damage*2))
			if(prob(10))
				value = -1
			else
				value = rand(1,BAR_CAP)
		else
			value = round(value * BAR_CAP)

	// Draw background.
	if(!GLOB.default_hardpoint_background)
		GLOB.default_hardpoint_background = image(icon = 'icons/hud/mecha/mecha_hud.dmi', icon_state = "bar_bkg")
		GLOB.default_hardpoint_background.pixel_x = 34
	new_overlays |= GLOB.default_hardpoint_background

	if(value == 0)
		if(!GLOB.hardpoint_bar_empty)
			GLOB.hardpoint_bar_empty = image(icon='icons/hud/mecha/mecha_hud.dmi',icon_state="bar_flash")
			GLOB.hardpoint_bar_empty.pixel_x = 24
			GLOB.hardpoint_bar_empty.color = "#FF0000"
		new_overlays |= GLOB.hardpoint_bar_empty
	else if(value < 0)
		if(!GLOB.hardpoint_error_icon)
			GLOB.hardpoint_error_icon = image(icon='icons/hud/mecha/mecha_hud.dmi',icon_state="bar_error")
			GLOB.hardpoint_error_icon.pixel_x = 34
		new_overlays |= GLOB.hardpoint_error_icon
	else
		value = min(value, BAR_CAP)
		// Draw statbar.
		if(!LAZYLEN(GLOB.hardpoint_bar_cache))
			for(var/i=0;i<BAR_CAP;i++)
				var/image/bar = image(icon='icons/hud/mecha/mecha_hud.dmi',icon_state="bar")
				bar.pixel_x = 24+(i*2)
				if(i>5)
					bar.color = "#00ff00"
				else if(i>1)
					bar.color = "#ffff00"
				else
					bar.color = "#ff0000"
				GLOB.hardpoint_bar_cache += bar
		for(var/i = 1; i <= value; i++)
			new_overlays += GLOB.hardpoint_bar_cache[i]
	overlays = new_overlays

/atom/movable/screen/mecha/hardpoint/Initialize(mapload, var/newtag)
	. = ..()
	hardpoint_tag = newtag
	name = "hardpoint ([hardpoint_tag])"

/atom/movable/screen/mecha/hardpoint/Click(var/location, var/control, var/params)

	if(!(..()))
		return

	var/modifiers = params2list(params)
	if(modifiers["ctrl"])
		if(owner.hardpoints_locked)
			notify_user(usr, SPAN_WARNING("The hardpoint ejection system is locked."))
			return
		if(owner.remove_system(hardpoint_tag))
			notify_user(usr, SPAN_NOTICE("You disengage and discard the system mounted to your [hardpoint_tag] hardpoint."))
		else
			notify_user(usr, SPAN_DANGER("You fail to remove the system mounted to your [hardpoint_tag] hardpoint."))
		return

	if(owner.selected_hardpoint == hardpoint_tag)
		icon_state = "hardpoint"
		owner.clear_selected_hardpoint()
	else
		if(owner.set_hardpoint(hardpoint_tag))
			icon_state = "hardpoint_selected"
	playsound(owner, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))

/atom/movable/screen/mecha/eject
	name = "eject"
	icon_state = "large_base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'>EJECT</span></span></div>"
	maptext_x = 0
	maptext_y = 10

/atom/movable/screen/mecha/eject/Click()
	if(..())
		owner.eject(usr)

/atom/movable/screen/mecha/rename
	name = "rename"
	icon_state = "base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'>RENAME</span></span></div>"
	maptext_x = 0
	maptext_y = 12

/atom/movable/screen/mecha/rename/Click()
	if(..())
		owner.rename(usr)

/atom/movable/screen/mecha/power
	name = "power"
	icon_state = null

	maptext_width = 64
	maptext_y = 2

/atom/movable/screen/mecha/toggle
	name = "toggle"
	var/toggled

/atom/movable/screen/mecha/toggle/Click()
	if(..()) toggled()

/atom/movable/screen/mecha/toggle/proc/toggled()
	toggled = !toggled
	icon_state = "[initial(icon_state)][toggled ? "_enabled" : ""]"
	return toggled

/atom/movable/screen/mecha/toggle/air
	name = "air"
	icon_state = "base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'><span class='mecha_inactive'>AIR</span></span></span></div>"
	maptext_x = 0

/atom/movable/screen/mecha/toggle/air/toggled()
	toggled = !toggled
	owner.use_air = toggled
	if (owner.use_air)
		playsound(owner.loc, 'sound/effects/internals.ogg', 75, 1)
	var/main_style = owner.use_air ? "mecha_active" : "mecha_inactive"
	maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA(span(main_style, "AIR"))) + "</div>"
	notify_user(usr, SPAN_NOTICE("Auxiliary atmospheric system [owner.use_air ? "enabled" : "disabled"]."))
	playsound(owner, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))

/atom/movable/screen/mecha/toggle/maint
	name = "toggle maintenance protocol"
	icon_state = "large_base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'><span class='mecha_inactive'>MAINT</span></span></span></div>"
	maptext_x = 0
	maptext_y = 10

/atom/movable/screen/mecha/toggle/maint/toggled()
	toggled = !toggled
	owner.maintenance_protocols = toggled
	var/main_style = owner.maintenance_protocols ? "mecha_active" : "mecha_inactive"
	maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA(span(main_style, "MAINT"))) + "</div>"
	notify_user(usr, SPAN_NOTICE("Maintenance protocols [owner.maintenance_protocols ? "enabled" : "disabled"]."))
	playsound(owner, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))

/atom/movable/screen/mecha/toggle/power_control
	name = "power control"
	icon_state = "large_base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'><span class='mecha_inactive'>POWER</span></span></span></div>"
	maptext_x = 0
	maptext_y = 11

/atom/movable/screen/mecha/toggle/power_control/toggled(var/remote = FALSE)
	toggled = !toggled
	owner.toggle_power(usr, remote)
	var/main_style = toggled ? "mecha_active" : "mecha_inactive"
	maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA(span(main_style, "POWER"))) + "</div>"

/atom/movable/screen/mecha/toggle/power_control/update_icon()
	toggled = (owner.power == MECH_POWER_ON)
	return ..()

/atom/movable/screen/mecha/toggle/hardpoint
	name = "toggle hardpoint lock"
	icon_state = "base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'><span class='mecha_inactive'>GEAR</span></span></span></div>"
	maptext_x = 0

/atom/movable/screen/mecha/toggle/hardpoint/toggled()
	if(owner.force_locked)
		notify_user(usr, SPAN_WARNING("The locking system cannot be operated due to software restriction. Contact the manufacturer for more details."))
		return
	toggled = !toggled
	owner.hardpoints_locked = toggled
	var/main_style = owner.hardpoints_locked ? "mecha_active" : "mecha_inactive"
	maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA(span(main_style, "GEAR"))) + "</div>"
	notify_user(usr, SPAN_NOTICE("Hardpoint system access is now [owner.hardpoints_locked ? "disabled" : "enabled"]."))
	playsound(owner, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))

/atom/movable/screen/mecha/toggle/hatch
	name = "toggle hatch lock"
	icon_state = "base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'>LOCK</span></span></div>"
	maptext_x = 0

/atom/movable/screen/mecha/toggle/hatch/toggled()
	if(!owner.hatch_locked && !owner.hatch_closed)
		notify_user(usr, SPAN_WARNING("You cannot lock the hatch while it is open."))
		return
	if(owner.force_locked)
		notify_user(usr, SPAN_WARNING("The locking system cannot be operated due to software restriction. Contact the manufacturer for more details."))
		return
	toggled = !toggled
	owner.hatch_locked = toggled
	if(owner.hatch_locked)
		maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA("UNLOCK")) + "</div>"
		maptext_y = 12
		maptext_x = 0
	else
		maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA("LOCK")) + "</div>"
		maptext_y = 11
		maptext_x = 0
	notify_user(usr, SPAN_NOTICE("The [owner.body.hatch_descriptor] is [owner.hatch_locked ? "now" : "no longer" ] locked."))
	playsound(owner.loc, 'sound/effects/magnetclamp.ogg', 100, 1)

/atom/movable/screen/mecha/toggle/hatch_open
	name = "open or close hatch"
	icon_state = "base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'>CLOSE</span></span></div>"
	maptext_x = 0

/atom/movable/screen/mecha/toggle/hatch_open/update_icon()
	maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA("[owner.hatch_closed ? "OPEN" : "CLOSE"]")) + "</div>"
	maptext_x = 0

/atom/movable/screen/mecha/toggle/hatch_open/toggled(var/notify_user = TRUE)
	var/obj/item/mech_component/chassis/body = owner.body
	if(!body) // Edge case for the mech SOMEHOW not having a body. Players shouldn't ever see this. A mech without a body should be in the process of exploding.
		notify_user(usr, SPAN_WARNING("What hatch? There's nothing left to open. If you're seeing this, please submit a bug report to our github issue tracker and tell us how!"))
		return FALSE

	if(owner.hatch_locked && owner.hatch_closed)
		notify_user(usr, SPAN_WARNING("You cannot open the hatch while it is locked."))
		return FALSE

	if(owner.hatch_closed && body.total_damage > 1 && prob((body.total_damage / body.max_damage) * body.ejection_fail_chance))
		to_chat(usr, SPAN_WARNING("You pull the hatch release. The hatch bolts hiss and clang with a deafening screech, but the hatch fails to open!"))
		spark(owner, 6, GLOB.alldirs)
		playsound(owner.loc, 'sound/effects/metalhit.ogg', 75, 1)
		return FALSE

	toggled = !toggled
	owner.hatch_closed = toggled
	playsound(owner.loc, owner.hatch_closed ? 'sound/mecha/hatch-door-close.ogg' : 'sound/effects/air_seal.ogg', 75, 1)
	if(notify_user)
		notify_user(usr, SPAN_NOTICE("The [owner.body.hatch_descriptor] is now [owner.hatch_closed ? "closed" : "open" ]."))
	update_icon()
	owner.update_icon()
	return TRUE

// This is basically just a holder for the updates the mech does.
/atom/movable/screen/mecha/health
	name = "exosuit integrity"
	icon_state = "health"

/atom/movable/screen/mecha/toggle/sensor
	name = "toggle sensor matrix"
	icon_state = "base"
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'><span class='mecha_inactive'>SENSOR</span></span></span></div>"
	maptext_x = 0
	maptext_y = 12

/atom/movable/screen/mecha/toggle/sensor/toggled()
	if(!owner.head)
		notify_user(usr, SPAN_WARNING("I/O Error: Sensor systems not found."))
		return
	if(!owner.head.vision_flags)
		notify_user(usr, SPAN_WARNING("\The [owner.head] does not have any special sensor configurations."))
		return
	toggled = !toggled
	owner.head.active_sensors = toggled
	var/main_style = owner.head.active_sensors ? "mecha_active" : "mecha_inactive"
	maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA(span(main_style, "SENSOR"))) + "</div>"
	notify_user(usr, SPAN_NOTICE("[capitalize_first_letters(owner.head.name)] Advanced Sensor mode is [owner.head.active_sensors ? "now" : "no longer" ] active."))

/atom/movable/screen/mecha/toggle/megaspeakers
	name = "toggle integrated megaspeakers"
	icon_state = "base" // based
	maptext = "<div style='text-align: center'><span style='font-family: \"Spess Font\"; font-size: 6pt; line-height: 1.4; -dm-text-outline: 1px black'><span class='mecha_label'><span class='mecha_inactive'>VOLUME</span></span></span></div>"
	maptext_x = 0
	maptext_y = 12

/atom/movable/screen/mecha/toggle/megaspeakers/toggled()
	toggled = !toggled
	owner.loudening = toggled
	var/main_style = owner.loudening ? "mecha_active" : "mecha_inactive"
	maptext = "<div style='text-align: center'>" + MAPTEXT_SPESSFONT(SPAN_MECHA(span(main_style, "VOLUME"))) + "</div>"
	notify_user(usr, SPAN_NOTICE("You [owner.loudening ? "activate" : "deactivate"] \the [owner]'s integrated megaspeakers."))

#undef BAR_CAP
