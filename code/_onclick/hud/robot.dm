/mob/living/silicon/robot/instantiate_hud(datum/hud/HUD)
	HUD.robot_hud()

/datum/hud/proc/robot_hud()

	src.adding = list()
	src.other = list()

	if(!isrobot(mymob))
		return

	var/mob/living/silicon/robot/r = mymob

	mymob.zone_sel = new /atom/movable/screen/zone_sel()
	mymob.zone_sel.icon = 'icons/hud/mob/robot.dmi'
	mymob.zone_sel.ClearOverlays()
	mymob.zone_sel.AddOverlays(image('icons/hud/mob/zone_sel.dmi', "[mymob.zone_sel.selecting]"))

	// Computer device hud
	if(r.computer)
		r.computer.screen_loc = ui_oxygen

	//Handle the gun settings buttons
	mymob.gun_setting_icon = new /atom/movable/screen/gun/mode(null)
	mymob.item_use_icon = new /atom/movable/screen/gun/item(null)
	mymob.gun_move_icon = new /atom/movable/screen/gun/move(null)
	mymob.radio_use_icon = new /atom/movable/screen/gun/radio(null)

	mymob.client.screen = null

	mymob.client.screen += list(
		mymob.zone_sel,
		mymob.gun_setting_icon,
		r.computer
		)


/datum/hud/proc/toggle_show_robot_modules()
	if(!isrobot(mymob))
		return

	var/mob/living/silicon/robot/r = mymob

	r.shown_robot_modules = !r.shown_robot_modules
	update_robot_modules_display()


/datum/hud/proc/update_robot_modules_display()
	if(!isrobot(mymob))
		return

	var/mob/living/silicon/robot/r = mymob

	if(!r.client || !r)
		return

	if(r.shown_robot_modules)
		//Modules display is shown

		if(!r.module)
			to_chat(usr, SPAN_DANGER("No module selected"))
			return

		if(!r.module.modules)
			to_chat(usr, SPAN_DANGER("Selected module has no modules to select"))
			return

		var/x = -4	//Start at CENTER-4,SOUTH+1
		var/y = 1

		//Unfortunately adding the emag module to the list of modules has to be here. This is because a borg can
		//be emagged before they actually select a module. - or some situation can cause them to get a new module
		// - or some situation might cause them to get de-emagged or something.
		if(r.emagged)
			if(!(r.module.emag in r.module.modules))
				r.module.modules += r.module.emag
		else
			if(r.module.emag in r.module.modules)
				r.module.modules -= r.module.emag

		if(r.malf_AI_module)
			if(!((r.module.malf_AI_module in r.module.modules) || r.module.malf_AI_module == null))
				r.module.modules += r.module.malf_AI_module
		else
			if(r.module.malf_AI_module in r.module.modules)
				r.module.modules -= r.module.malf_AI_module

		for(var/atom/movable/A in r.module.modules)
			if( (A != r.module_state_1) && (A != r.module_state_2) && (A != r.module_state_3) )
				//Module is not currently active
				r.client.screen += A
				if(x < 0)
					A.screen_loc = "CENTER[x]:16,SOUTH+[y]:7"
				else
					A.screen_loc = "CENTER+[x]:16,SOUTH+[y]:7"
				A.hud_layerise()
				x++
				if(x == 4)
					x = -4
					y++

	else
		//Modules display is hidden
		for(var/atom/A in r.module?.modules)
			if( (A != r.module_state_1) && (A != r.module_state_2) && (A != r.module_state_3) )
				//Module is not currently active
				r.client.screen -= A
		r.shown_robot_modules = 0

/mob/living/silicon/robot/proc/run_robot_command(command, list/modifiers)
	switch(command)
		if("up hint")
			check_above(modifiers)
		if("module")
			if(istype(src, /mob/living/silicon/robot/shell))
				return
			if(modifiers["shift"])
				if(module)
					to_chat(src, SPAN_NOTICE("You currently have the [module.name] active."))
				else
					to_chat(src, SPAN_WARNING("You don't have a module active currently."))
				return
			pick_module()
		if("Return-to-core")
			if(istype(src, /mob/living/silicon/robot/shell))
				body_return()
		if("health")
			if(modifiers["shift"])
				self_diagnosis_verb()
		if("inventory")
			if(src.module)
				src.hud_used.toggle_show_robot_modules()
				return 1
			else
				to_chat(src, "You haven't selected a module yet.")

		if("radio")
			if(modifiers["shift"])
				if(!src.radio.radio_desc)
					src.radio.setupRadioDescription()
				to_chat(src, SPAN_NOTICE("You analyze your integrated radio:"))
				to_chat(src, src.radio.radio_desc)
				return

			src.radio_menu()

		if("panel")
			src.installed_modules()

		if("store")
			if(!src.module)
				to_chat(src, SPAN_WARNING("You haven't selected a module yet."))
				return
			if(modifiers["alt"])
				src.uneq_all()
				return
			src.uneq_active()
