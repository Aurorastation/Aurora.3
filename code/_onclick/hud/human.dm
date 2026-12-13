/mob/living/carbon/human/instantiate_hud(datum/hud/HUD, ui_style, ui_color, ui_alpha)
	HUD.human_hud(ui_style, ui_color, ui_alpha, src)

/datum/hud/proc/human_hud(var/ui_style='icons/hud/mob/white.dmi', var/ui_color = "#ffffff", var/ui_alpha = 255, var/mob/living/carbon/human/target)
	var/datum/hud_data/hud_data = istype(target) ? target.species.hud : new()

	if(hud_data.icon)
		ui_style = hud_data.icon

	src.adding = list()
	src.other = list()
	src.hotkeybuttons = list()

	var/list/hud_elements = list()
	vital_states = list()
	if(hud_data.has_warnings)
		vital_states["oxygen"] = "oxy0"
		vital_states["toxin"] = "tox0"
		vital_states["paralysis"] = "paralysis0"
	if(hud_data.has_pressure)
		vital_states["pressure"] = "pressure0"
	if(hud_data.has_bodytemp)
		vital_states["body temperature"] = "temp0"
	if(hud_data.has_nutrition)
		vital_states["nutrition"] = "nutrition0"
	if(hud_data.has_hydration)
		vital_states["thirst"] = "thirst0"
	if(hud_data.has_up_hint)
		vital_states["up hint"] = "uphint0"
	if(hud_data.has_warnings)
		mymob.healths = new /atom/movable/screen()
		mymob.healths.icon = ui_style
		mymob.healths.icon_state = "health0"
		mymob.healths.name = "health"
		mymob.healths.screen_loc = ui_health
		if(target.species.healths_x)
			var/ui_health_loc = replacetext(ui_health, ui_health_east_loc, "[ui_health_east_template][target.species.healths_x]")
			mymob.healths.screen_loc = ui_health_loc

	if(hud_data.has_robot_pain)
		mymob.robot_pain = new /atom/movable/screen/fullscreen/robot_pain()
		hud_elements |= mymob.robot_pain

	mymob.pain = new /atom/movable/screen/fullscreen/pain(null)
	hud_elements |= mymob.pain

	mymob.zone_sel = new /atom/movable/screen/zone_sel(null)
	mymob.zone_sel.icon = ui_style
	mymob.zone_sel.color = ui_color
	mymob.zone_sel.alpha = ui_alpha
	mymob.zone_sel.ClearOverlays()
	mymob.zone_sel.AddOverlays(image('icons/hud/mob/zone_sel.dmi', "[mymob.zone_sel.selecting]"))

	//Handle the gun settings buttons
	mymob.gun_setting_icon = new /atom/movable/screen/gun/mode(null)
	mymob.gun_setting_icon.icon = ui_style
	mymob.gun_setting_icon.color = ui_color
	mymob.gun_setting_icon.alpha = ui_alpha
	hud_elements |= mymob.gun_setting_icon

	mymob.item_use_icon = new /atom/movable/screen/gun/item(null)
	mymob.item_use_icon.icon = ui_style
	mymob.item_use_icon.color = ui_color
	mymob.item_use_icon.alpha = ui_alpha

	mymob.gun_move_icon = new /atom/movable/screen/gun/move(null)
	mymob.gun_move_icon.icon = ui_style
	mymob.gun_move_icon.color = ui_color
	mymob.gun_move_icon.alpha = ui_alpha

	mymob.radio_use_icon = new /atom/movable/screen/gun/radio(null)
	mymob.radio_use_icon.icon = ui_style
	mymob.radio_use_icon.color = ui_color
	mymob.radio_use_icon.alpha = ui_alpha

	mymob.client.screen = null

	if(length(hud_elements))
		mymob.client.screen += hud_elements
	inventory_shown = FALSE
	// The owner assigns hud_used after the HUD constructor returns.
	addtimer(CALLBACK(src, PROC_REF(open_toolbar)), 0)

/// Readings published to the sidebar for this species.
/datum/hud/var/list/vital_states

/datum/hud/proc/set_vital(key, state)
	if(!vital_states || !(key in vital_states) || vital_states[key] == state)
		return FALSE
	vital_states[key] = state
	return TRUE

//Used for new human mobs created by cloning/goleming/etc.
/mob/living/carbon/human/proc/set_cloned_appearance()
	f_style = "Shaved"
	if(dna.species == SPECIES_HUMAN) //no more xenos losing ears/tentacles
		h_style = pick("Bedhead", "Bedhead 2", "Bedhead 3")
	all_underwear.Cut()
	regenerate_icons()

/// Describe the reading currently shown in the sidebar.
/mob/living/carbon/human/proc/describe_vital(key)
	var/reading = LAZYACCESS(hud_used?.vital_states, key)
	if(!reading)
		return
	switch(key)
		if("oxygen")
			if(reading == "oxy0")
				to_chat(src, SPAN_NOTICE("You are breathing easy."))
			else
				to_chat(src, SPAN_DANGER("You cannot breathe!"))
		if("toxin")
			if(reading == "tox0")
				to_chat(src, SPAN_NOTICE("The air is clear of toxins."))
			else
				to_chat(src, SPAN_DANGER("The air is eating away at your skin!"))
		if("paralysis")
			if(paralysis)
				to_chat(src, SPAN_WARNING("You are completely paralyzed and cannot move!"))
			else
				to_chat(src, SPAN_NOTICE("You are walking around completely fine."))
		if("pressure")
			switch(reading)
				if("pressure2")
					to_chat(src, SPAN_DANGER("The air pressure here is crushing!"))
				if("pressure1")
					to_chat(src, SPAN_WARNING("The air pressure here is dangerously high."))
				if("pressure-1")
					to_chat(src, SPAN_WARNING("The air pressure here is dangerously low."))
				if("pressure-2")
					to_chat(src, SPAN_DANGER("There is nearly no air pressure here!"))
				else
					to_chat(src, SPAN_NOTICE("The local air pressure is comfortable."))
		if("body temperature")
			switch(reading)
				if("temp4")
					to_chat(src, SPAN_DANGER("You are being cooked alive!"))
				if("temp3")
					to_chat(src, SPAN_DANGER("Your body is burning up!"))
				if("temp2")
					to_chat(src, SPAN_DANGER("You are overheating."))
				if("temp1")
					to_chat(src, SPAN_WARNING("You are uncomfortably hot."))
				if("temp-4")
					to_chat(src, SPAN_DANGER("You are being frozen solid!"))
				if("temp-3")
					to_chat(src, SPAN_DANGER("You are freezing cold!"))
				if("temp-2")
					to_chat(src, SPAN_WARNING("You are dangerously chilled"))
				if("temp-1")
					to_chat(src, SPAN_NOTICE("You are uncomfortably cold."))
				else
					to_chat(src, SPAN_NOTICE("Your body is at a comfortable temperature."))
		if("nutrition")
			switch(reading)
				if("nutrition0")
					to_chat(src, SPAN_WARNING("You are completely stuffed."))
				if("nutrition1")
					to_chat(src, SPAN_NOTICE("You are not hungry."))
				if("nutrition2")
					to_chat(src, SPAN_NOTICE("You are a bit peckish."))
				if("nutrition3")
					to_chat(src, SPAN_WARNING("You are quite hungry."))
				if("nutrition4")
					to_chat(src, SPAN_WARNING("You are really hungry."))
				if("nutrition5")
					to_chat(src, SPAN_DANGER("You are starving!"))
				if("charge0")
					to_chat(src, SPAN_GOOD("You are fully charged."))
				if("charge1")
					to_chat(src, SPAN_NOTICE("You're almost topped up."))
				if("charge2")
					to_chat(src, SPAN_NOTICE("You could go for a recharge."))
				if("charge3")
					to_chat(src, SPAN_WARNING("You're running a bit low."))
				if("charge4")
					to_chat(src, SPAN_WARNING("You're getting close to running out."))
				if("charge5")
					to_chat(src, SPAN_DANGER("You have almost no charge left!"))
		if("thirst")
			switch(reading)
				if("thirst0")
					to_chat(src, SPAN_WARNING("You are completely hydrated."))
				if("thirst1")
					to_chat(src, SPAN_NOTICE("You are not thirsty"))
				if("thirst2")
					to_chat(src, SPAN_NOTICE("You are a bit thirsty."))
				if("thirst3")
					to_chat(src, SPAN_WARNING("You are quite thirsty."))
				if("thirst4")
					to_chat(src, SPAN_DANGER("You are entirely dehydrated!"))
