// Dock the mob's own controls in the same browser pane used by the human HUD.
/datum/mob_sidebar
	var/datum/hud/hud
	var/client/viewer
	var/list/hidden_controls = list()
	var/list/item_positions = list()
	var/list/intent_choices
	var/last_snapshot

	var/static/list/ai_commands = list(
		"core" = "AI Core",
		"camera_list" = "Show Camera List",
		"camera_track" = "Track With Camera",
		"camera_light" = "Toggle Camera Light",
		"crew_manifest" = "Show Crew Manifest",
		"announcement" = "Announcement",
		"call_shuttle" = "Call Evacuation",
		"state_laws" = "State Laws",
		"take_image" = "Take Image",
		"view_image" = "View Images",
		"sensor_aug" = "Set Sensor Augmentation",
		"remote_mech" = "Remote Control Shell",
		"move_up" = "Move Up",
		"move_down" = "Move Down",
	)
	var/static/list/robot_commands = list("inventory", "radio", "panel", "store", "up hint")

/datum/mob_sidebar/New(datum/hud/owner)
	..()
	hud = owner
	if(isrobot(owner.mymob))
		intent_choices = list(I_HELP, I_HURT)
	else if(istype(owner.mymob, /mob/living/simple_animal/spiderbot/remote_mech))
		intent_choices = list(I_HELP, I_DISARM, I_GRAB, I_HURT)
	if(intent_choices)
		RegisterSignal(owner.mymob, COMSIG_INTENT_CHANGE, PROC_REF(update_intent))

/datum/mob_sidebar/Destroy()
	if(intent_choices && hud?.mymob)
		UnregisterSignal(hud.mymob, COMSIG_INTENT_CHANGE)
	SStgui.close_uis(src)
	undock()
	for(var/atom/movable/control as anything in (hidden_controls | item_positions))
		restore(control)
	hud = null
	return ..()

/datum/mob_sidebar/proc/update_intent(mob/user, intent)
	SIGNAL_HANDLER
	if(viewer && user.client == viewer)
		var/datum/tgui/ui = SStgui.get_open_ui(user, src)
		ui?.send_update(list("activeIntent" = intent))

/datum/mob_sidebar/ui_host(mob/user)
	return hud?.mymob

/datum/mob_sidebar/ui_status(mob/user, datum/ui_state/state)
	return user?.client && user == hud?.mymob && user.hud_used == hud ? UI_INTERACTIVE : UI_CLOSE

/datum/mob_sidebar/ui_interact(mob/user, datum/tgui/ui)
	if(ui_status(user) == UI_CLOSE)
		ui?.close()
		return
	if(ui)
		var/list/data = ui_data(user)
		var/snapshot = json_encode(data)
		if(snapshot != last_snapshot)
			last_snapshot = snapshot
			ui.send_update(data)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new /datum/tgui/equipment/toolbar(user, src, "MobSidebar", "HUD")
		if(isnewplayer(user))
			ui.set_autoupdate(FALSE)
		ui.open()

/datum/mob_sidebar/ui_close(mob/user)
	undock()

/datum/mob_sidebar/proc/restore(atom/movable/control)
	if(!QDELETED(control))
		if((control in hidden_controls) && control.invisibility == INVISIBILITY_ABSTRACT)
			control.invisibility = hidden_controls[control]
		if((control in item_positions) && !control.screen_loc)
			control.screen_loc = item_positions[control]
	hidden_controls -= control
	item_positions -= control

/datum/mob_sidebar/proc/undock()
	if(viewer?.toolbar_layout_owner == src)
		viewer.layout_human_toolbar(null)
	viewer = null
	last_snapshot = null

/datum/mob_sidebar/proc/control_groups(mob/user)
	var/list/groups = list()
	var/mob/living/simple_animal/borer/borer = user
	if(istype(borer) && borer.host?.healths)
		groups[borer.host.healths] = "Host"
	var/list/standard = list(user.healths, user.zone_sel, user.purged, user.throw_icon, hud.move_intent, user.gun_setting_icon, user.gun_move_icon, user.item_use_icon, user.radio_use_icon)
	standard |= hud.adding || list()
	standard |= hud.other || list()
	standard |= hud.hotkeybuttons || list()
	if(issilicon(user))
		var/mob/living/silicon/silicon = user
		standard |= list(silicon.computer)
	var/mob/living/silicon/robot/robot = user
	for(var/atom/movable/control as anything in user.client.screen)
		if(control in standard)
			groups[control] = "Controls"
		else if(istype(control, /atom/movable/screen/alert))
			groups[control] = "Alerts"
		else if(istype(control, /atom/movable/screen/movable/action_button))
			groups[control] = "Actions"
		else if(istype(robot) && robot.module && (control in robot.module.modules))
			// The equipped tools have their own three interactive slots.
			groups[control] = control == robot.module_state_1 || control == robot.module_state_2 || control == robot.module_state_3 ? "Hidden" : "Modules"
	for(var/atom/movable/screen/movable/spell_master/master in user.spell_masters)
		if(master.spell_holder != user)
			continue
		groups[master] = "Hidden"
		for(var/atom/movable/screen/spell/button in master.spell_objects)
			groups[button] = "Spells"
	if(user.ability_master?.my_mob == user)
		groups[user.ability_master] = "Hidden"
		for(var/atom/movable/screen/ability/button in user.ability_master.ability_objects)
			groups[button] = "Abilities"
	return groups

/// Keep the clickable destinations and the lobby reading list in sync.
/datum/mob_sidebar/proc/lobby_articles()
	return list(
		"SCCV_Horizon" = list("title" = "SCCV Horizon", "summary" = "Your ship, its crew and their mission.", "art" = "icons/misc/titlescreens/space/undocking.png"),
		"New_Player_Lore_Guide" = list("title" = "The Orion Spur", "summary" = "Start here for a quick guide to the setting.", "art" = "icons/misc/titlescreens/space/starmap.png"),
		"Megacorporations" = list("title" = "Mega Corporations", "summary" = "Meet the companies behind your paycheck.", "art" = "icons/misc/titlescreens/mendell/mendell_city.dmi"),
		"Interstellar_Travel" = list("title" = "Interstellar Travel", "summary" = "How ships cross the Orion Spur.", "art" = "icons/misc/titlescreens/space/voyage.png"),
		"Timeline" = list("title" = "Timeline", "summary" = "Explore the events that shaped the Spur.", "art" = "icons/misc/titlescreens/space/odin.png"),
		"Character_Creation" = list("title" = "Character Creation", "summary" = "Choose your background and role aboard the Horizon.", "art" = "icons/misc/titlescreens/synths/shell.png"),
	)

/datum/mob_sidebar/ui_static_data(mob/user)
	if(isnewplayer(user))
		var/list/articles = lobby_articles()
		var/list/cards = list()
		var/list/assets = list()
		for(var/page in articles)
			var/list/article = articles[page]
			var/asset_name = "lore-[page].png"
			if(!SSassets.cache[asset_name])
				SSassets.transport.register_asset(asset_name, file(article["art"]))
			assets += asset_name
			cards += list(list(
				"page" = page,
				"title" = article["title"],
				"summary" = article["summary"],
				"image" = SSassets.transport.get_asset_url(asset_name)
			))
		if(SSassets.transport.send_assets(user.client, assets))
			user.client.browse_queue_flush()
		return list("articles" = cards)
	if(user.zone_sel)
		return list("zoneMap" = user.zone_sel.sidebar_zone_map(), "targetParts" = sidebar_doll_parts('icons/mob/human_races/masks/dam_mask_human.dmi'))

/datum/mob_sidebar/proc/robot_button_names(mob/living/silicon/robot/R)
	var/list/names = robot_commands.Copy()
	names += istype(R, /mob/living/silicon/robot/shell) ? "Return-to-core" : "module"
	if(!(/mob/living/silicon/robot/verb/self_diagnosis_verb in R.verbs))
		names += "health"
	return names

/datum/mob_sidebar/proc/sidebar_buttons(mob/user)
	var/list/rows = list()
	if(isAI(user))
		var/mob/living/silicon/ai/ai = user
		for(var/kind in ai_commands)
			var/list/row = list("name" = ai_commands[kind], "ref" = kind, "group" = "Controls")
			if(kind == "camera_light")
				row["active"] = !!ai.camera_light_on
			else if(kind == "take_image")
				row["active"] = !!ai.ai_camera?.in_camera_mode
			rows += list(row)
	else if(isrobot(user))
		var/mob/living/silicon/robot/R = user
		rows += list(list("name" = "act_intent", "ref" = "intent", "group" = "Controls", "intents" = intent_choices))
		for(var/key in robot_button_names(R))
			var/list/row = list("ref" = key, "name" = key, "group" = "Controls")
			if(key == "inventory")
				row["active"] = R.shown_robot_modules
			rows += list(row)
		var/list/slots = list(R.module_state_1, R.module_state_2, R.module_state_3)
		for(var/index in 1 to 3)
			var/obj/item/tool = slots[index]
			var/id = "Slot [index]"
			var/list/row = list("ref" = id, "name" = id, "group" = "Module slots", "value" = tool?.name || "Empty", "active" = !!tool && R.module_active == tool)
			if(tool)
				row["sprite"] = hud_sprite(tool, user)
			rows += list(row)
	else if(istype(user, /mob/living/simple_animal/hostile/morph) || istype(user, /mob/living/carbon/alien))
		rows += list(list("name" = "mov_intent", "ref" = "pace", "group" = "Controls", "value" = user.m_intent == M_RUN ? "Running" : "Walking"))
		rows += list(list("name" = "resist", "ref" = "resist", "group" = "Controls"))
	return rows

/datum/mob_sidebar/ui_data(mob/user)
	if(isnewplayer(user))
		// Lobby actions stay on the native title screen.
		return list("role" = "Lobby", "controls" = list(), "commands" = list(), "meters" = list())
	var/list/groups = control_groups(user)
	var/list/rows = sidebar_buttons(user)
	var/mob/living/silicon/robot/robot = user
	for(var/atom/movable/old as anything in ((hidden_controls | item_positions) - groups))
		restore(old)
	for(var/atom/movable/control as anything in groups)
		if(QDELETED(control))
			continue
		if(viewer)
			if(groups[control] == "Host")
				// The host owns this screen object and may still be displaying it.
				viewer.screen -= control
			else if(istype(control, /atom/movable/screen))
				if(!(control in hidden_controls) || control.invisibility != INVISIBILITY_ABSTRACT)
					hidden_controls[control] = control.invisibility
					control.invisibility = INVISIBILITY_ABSTRACT
			else if(control.screen_loc)
				item_positions[control] = control.screen_loc
				control.screen_loc = null
		if(groups[control] == "Hidden")
			continue
		var/list/row = list("ref" = REF(control), "name" = control.name, "group" = groups[control], "value" = control.maptext ? strip_html_properly(control.maptext) : null)
		if(control == hud.action_intent && intent_choices)
			row["intents"] = intent_choices
		else if(control == user.zone_sel)
			row["targetSelector"] = TRUE
			row["value"] = capitalize_first_letters(parse_zone(user.zone_sel.selecting))
		else if(control == hud.move_intent)
			row["value"] = user.m_intent == M_RUN ? "Running" : "Walking"
		if(isanimal(user) && control == user.healths)
			continue
		if(control.icon || length(control.overlays) || length(control.underlays))
			row["sprite"] = hud_sprite(control, user)
		rows += list(row)
	var/list/commands = list()
	for(var/procpath/command as anything in (user.verbs | user.client.verbs))
		if(ispAI(user) && !show_pai_command(user, command))
			continue
		if(command.hidden || !command.name || !command.category || (isanimal(user) && command == /mob/living/simple_animal/verb/change_name))
			continue
		var/is_admin_command = isobserver(user) && user.client.holder && (command.category == "Admin" || findtext(command.category, "Admin.") == 1)
		var/is_mob_command = findtext("[command]", "/mob/living/carbon/alien/") == 1 || findtext("[command]", "/mob/living/simple_animal/") == 1 || findtext("[command]", "/mob/living/silicon/") == 1
		if(is_admin_command || is_mob_command || (command.category in list("Ghost", "Abilities", "Robot Commands", "AI Commands", "pAI Commands", "IC.Maneuver")))
			var/category = (isanimal(user) || istype(user, /mob/living/carbon/alien)) && is_mob_command && command.category != "IC.Maneuver" ? "Abilities" : command.category
			var/list/entry = list("name" = command.name, "group" = category)
			if(isobserver(user) && category == "Ghost")
				var/mob/abstract/ghost/observer/observer = user
				switch(command)
					if(/mob/abstract/ghost/verb/toggle_darkness)
						entry["active"] = observer.lighting_cutoff != LIGHTING_CUTOFF_VISIBLE
					if(/mob/abstract/ghost/verb/toggle_ghostsee)
						entry["active"] = observer.ghostvision
					if(/mob/abstract/ghost/observer/verb/toggle_medHUD)
						entry["active"] = observer.medHUD
					if(/mob/abstract/ghost/observer/verb/toggle_antagHUD)
						entry["active"] = observer.antagHUD
					if(/mob/abstract/ghost/observer/verb/toggle_inquisition)
						entry["active"] = observer.client.inquisitive_ghost
					if(/mob/abstract/ghost/verb/follow)
						if(observer.orbiting && observer.orbit_target)
							entry["value"] = observer.orbit_target.name
							entry["active"] = TRUE
			commands += list(entry)
	var/role = "Creature"
	var/list/meters = list()
	var/mob/living/living = user
	if(isobserver(user))
		var/mob/abstract/ghost/observer/ghost = user
		role = ghost.admin_ghosted ? "Admin observer" : "Observer"
	else if(isAI(user))
		role = "Station AI"
	else if(ispAI(user))
		role = "Personal AI"
	else if(istype(robot))
		role = istype(robot, /mob/living/silicon/robot/drone) ? "Maintenance drone" : "Cyborg"
	var/mob/living/simple_animal/animal = user
	if(istype(living) && living.maxhealth > 0 && (!istype(animal) || animal.show_stat_health))
		meters += list(list("label" = issilicon(user) ? "Integrity" : "Health", "percent" = clamp(round(100 * living.health / living.maxhealth), 0, 100)))
	if(istype(robot))
		meters += list(list("label" = "Cell charge", "percent" = robot.cell ? round(robot.cell.percent()) : null))
	var/list/data = list("activeIntent" = user.a_intent, "role" = role, "morph" = istype(user, /mob/living/simple_animal/hostile/morph), "meters" = meters, "controls" = rows, "commands" = commands)
	data["zone"] = user.zone_sel?.selecting
	data["cockpit"] = user.piloted_mech()?.cockpit_data(user)

	if(isobserver(user))
		data["spectating"] = spectating_data(user)
		var/list/tickets = list()
		if(can_view_staff_tickets(user))
			for(var/datum/ticket/ticket in GLOB.tickets)
				if(ticket.status != TICKET_CLOSED && ticket.has_staff_participant(user.ckey))
					var/datum/ticket_msg/first = length(ticket.msgs) ? ticket.msgs[1] : null
					tickets += list(list("id" = ticket.id, "owner" = ticket.owner, "excerpt" = first ? copytext_char(strip_html_properly(first.msg), 1, 101) : null))
		data["tickets"] = tickets
	return data

/datum/mob_sidebar/proc/can_view_staff_tickets(mob/abstract/ghost/observer/ghost)
	return istype(ghost) && ghost.admin_ghosted && check_rights(R_MOD|R_ADMIN, FALSE, ghost)

/mob/abstract/ghost/observer/var/list/recent_follow_targets

/mob/abstract/ghost/observer/ManualFollow(atom/movable/target)
	. = ..()
	if(. && ismob(target) && orbit_target == target && orbiting)
		var/datum/weakref/target_ref = WEAKREF(target)
		LAZYINITLIST(recent_follow_targets)
		recent_follow_targets -= target_ref
		recent_follow_targets.Insert(1, target_ref)
		// Keep the current target plus three previous targets.
		if(length(recent_follow_targets) > 4)
			recent_follow_targets.Cut(5)

/datum/mob_sidebar/proc/can_list_target(mob/abstract/ghost/observer/ghost, mob/target)
	if(!ismob(target) || QDELETED(target) || target == ghost || !target.name || target.invisibility > ghost.see_invisible)
		return FALSE
	var/turf/T = get_turf(target)
	return T && (!ghost.has_ghost_restrictions || (!ghost.on_restricted_level(T.z) && !ghost.check_holy(T)))

/datum/mob_sidebar/proc/nearby_targets(mob/abstract/ghost/observer/ghost)
	var/list/nearby = list()
	if(can_list_target(ghost, ghost.orbit_target))
		nearby += ghost.orbit_target
	for(var/mob/target in view(ghost.client.view, ghost))
		if(can_list_target(ghost, target))
			nearby |= target
			if(length(nearby) == 4)
				break
	return nearby

/datum/mob_sidebar/proc/recent_targets(mob/abstract/ghost/observer/ghost)
	var/list/recent = list()
	for(var/datum/weakref/target_ref as anything in ghost.recent_follow_targets)
		var/mob/target = target_ref.resolve()
		if(target != ghost.orbit_target && can_list_target(ghost, target))
			recent += target
			if(length(recent) == 3)
				break
	return recent

/datum/mob_sidebar/proc/follow_rows(list/targets, mob/abstract/ghost/observer/ghost)
	var/list/rows = list()
	for(var/mob/target as anything in targets)
		rows += list(list("ref" = REF(target), "name" = target.name, "sprite" = hud_sprite(target, ghost), "following" = target == ghost.orbit_target))
	return rows

/datum/mob_sidebar/proc/spectating_data(mob/abstract/ghost/observer/ghost)
	var/list/nearby = nearby_targets(ghost)
	var/list/recent = recent_targets(ghost)
	return list("nearby" = follow_rows(nearby, ghost), "recent" = follow_rows(recent, ghost))

/datum/mob_sidebar/proc/show_pai_command(mob/living/silicon/pai/user, command)
	switch(command)
		if(/mob/living/silicon/pai/verb/fold_out)
			return user.card && user.loc == user.card
		if(/mob/living/silicon/pai/verb/fold_up)
			return user.card && user.loc != user.card
		if(/mob/living/silicon/pai/verb/personal_computer_interact)
			return !!user.parent_computer
	return TRUE

/datum/mob_sidebar/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui_status(usr) != UI_INTERACTIVE)
		return
	if(action == "dockSide")
		usr.client.set_toolbar_side(src, !!params["right"])
		return TRUE
	if(action == "mounted")
		viewer = usr.client
		viewer.layout_human_toolbar(src)
		return TRUE
	if(isnewplayer(usr))
		if(action == "readLore" && istext(params["page"]) && (params["page"] in lobby_articles()))
			usr.client.wiki(params["page"])
		return FALSE
	if(action == "cockpit")
		return usr.piloted_mech()?.cockpit_action(usr, params)
	if(action == "open_ticket")
		if(!can_view_staff_tickets(usr))
			return
		var/datum/ticket/ticket = get_ticket_by_id(params["id"])
		if(!ticket || ticket.status == TICKET_CLOSED || !ticket.has_staff_participant(usr.ckey))
			return
		usr.client.open_ticket_panel(ticket)
		return TRUE
	if(action == "follow" || action == "stop_following")
		var/mob/abstract/ghost/observer/ghost = usr
		if(!istype(ghost))
			return
		var/mob/target = locate(params["ref"])
		if(!ismob(target))
			return
		if(action == "stop_following")
			if(ghost.orbit_target == target)
				ghost.orbiting?.end_orbit(ghost)
		else if((target in nearby_targets(ghost)) || (target in recent_targets(ghost)))
			ghost.ManualFollow(target)
		return TRUE
	if(action == "intent")
		if(!intent_choices || !(params["intent"] in intent_choices))
			return
		usr.a_intent_change(params["intent"])
		return TRUE
	if(action == "press")
		var/id = params["ref"]
		if(!istext(id))
			return
		if(isAI(usr))
			var/mob/living/silicon/ai/ai = usr
			if(id in ai_commands)
				ai.run_ai_command(id)
				return TRUE
		else if(isrobot(usr))
			var/mob/living/silicon/robot/R = usr
			if(id in robot_button_names(R))
				R.run_robot_command(id, params)
				return TRUE
			for(var/index in 1 to 3)
				if(id == "Slot [index]")
					R.toggle_module(index)
					return TRUE
		else if(istype(usr, /mob/living/simple_animal/hostile/morph) || istype(usr, /mob/living/carbon/alien))
			var/mob/living/M = usr
			if(id == "pace")
				M.change_movement_intent(params["alt"])
				return TRUE
			if(id == "resist")
				M.resist()
				return TRUE
		var/atom/movable/control = locate(id)
		var/list/groups = control_groups(usr)
		if(QDELETED(control) || !(control in groups) || groups[control] == "Hidden" || !isnum(params["x"]) || !isnum(params["y"]))
			return
		var/list/modifiers = list("left" = 1, "icon-x" = clamp(round(params["x"]), 1, 32), "icon-y" = clamp(round(params["y"]), 1, 32))
		if(params["shift"])
			modifiers["shift"] = 1
		if(params["alt"])
			modifiers["alt"] = 1
		if(params["ctrl"])
			modifiers["ctrl"] = 1
		control.Click(null, "mapwindow.map", list2params(modifiers))
		return TRUE
