GLOBAL_DATUM_INIT(follow_menu, /datum/tgui_module/follow_menu, new)

/datum/tgui_module/follow_menu/ui_interact(var/mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "FollowMenu", "Follow Menu", 800, 600)
		ui.open()

/datum/tgui_module/follow_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/abstract/ghost/ghost = usr
	if(!istype(ghost))
		return

	if(action == "follow_target")
		if(!ghost.ManualFollow(locate(params["follow_target"]) in GLOB.mob_list))
			to_chat(ghost, SPAN_WARNING("Failed to follow selected target. Refreshing mob list..."))
			ui.send_full_update()
		return TRUE

	if(action == "refresh")
		ui.send_full_update()
		return TRUE

/datum/tgui_module/follow_menu/ui_static_data(mob/user)
	var/list/data = list()
	// Storytellers can see the same special-role badges as staff.
	var/is_mod = check_rights(R_MOD|R_ADMIN, 0, user) || isstoryteller(user)
	data["is_mod"] = is_mod

	var/list/ghosts = list()
	// Keep the same department order as the manifest, followed by non-crew groups.
	var/list/categories = DEPARTMENTS_LIST_INIT
	categories += list("Named Creatures", "Other Characters", "Other Mobs", "Observers", "Storytellers")

	// Only generic NPCs need a nearby player or the viewing observer to be listed.
	var/list/active_z_levels = list()
	var/turf/viewer_turf = get_turf(user)
	if(viewer_turf)
		active_z_levels |= viewer_turf.z
	for(var/mob/living/player in GLOB.player_list)
		if(!player.client || player.stat == DEAD)
			continue
		var/turf/player_turf = get_turf(player)
		if(player_turf)
			active_z_levels |= player_turf.z

	var/list/offship_mobs = SSghostroles.get_ghostrole_mobs()

	var/list/names = list()
	var/list/namecounts = list()
	for(var/mob/M in GLOB.mob_list)
		// An installed positronic's brain is represented by its chassis.
		if(istype(M, /mob/living/carbon/brain))
			var/obj/item/mmi/mmi = M.loc
			if(istype(mmi))
				var/obj/item/organ/internal/machine/posibrain/positronic = mmi.loc
				if(istype(positronic) && positronic.stored_mmi == mmi && positronic.owner && positronic.loc == positronic.owner)
					continue
		var/category
		var/status = M.stat == DEAD ? "dead" : "living"
		var/job_title = M.mind?.role_alt_title || M.mind?.assigned_role || ""
		var/visible_role
		if(isobserver(M))
			category = "Observers"
			status = "observers"
		else if(isstoryteller(M))
			category = "Storytellers"
			status = "observers"
		else if(isliving(M))
			var/mob/living/L = M
			if(ismech(M))
				category = DEPARTMENT_EQUIPMENT
				job_title = "Mech"
			else if(!ishuman(M) && !issilicon(M) && L.named)
				category = "Named Creatures"
			else if(M.client || M.mind?.key || (M.mind && (ishuman(M) || issilicon(M))))
				var/datum/job/job = M.mind?.assigned_job
				if(!job)
					job = SSjobs.GetJob(M.mind?.assigned_role)
				if(M in offship_mobs)
					category = DEPARTMENT_OFFSHIP
				else if(issilicon(M))
					category = DEPARTMENT_EQUIPMENT
				else if(job && length(job.departments))
					// Heads appear once, under Command, rather than in two departments.
					category = (DEPARTMENT_COMMAND in job.departments) ? DEPARTMENT_COMMAND : job.departments[1]
				if(!(category in categories))
					category = "Other Characters"
			else
				var/turf/mob_turf = get_turf(M)
				if(!mob_turf || !(mob_turf.z in active_z_levels))
					continue
				category = "Other Mobs"
		else
			continue

		if(M.mind)
			if(player_is_obvious_antag(M.mind))
				visible_role = M.mind.special_role
			else if(isobserver(user))
				var/mob/abstract/ghost/observer/O = user
				if(O.antagHUD && player_is_antag(M.mind))
					visible_role = M.mind.special_role

		var/name = M.name
		if(!name)
			continue
		if(name in names)
			namecounts[name]++
			name = "[name] ([namecounts[name]])"
		else
			names.Add(name)
			namecounts[name] = 1
		if(M.real_name && M.real_name != M.name)
			name += " \[[M.real_name]\]"
		var/special_char = is_mod ? is_special_character(M) : 0
		ghosts += list(list(
			"name" = name,
			"ref" = REF(M),
			"category" = category,
			"status" = status,
			"has_ckey" = !!M.ckey,
			"job" = job_title,
			"assigned_role" = M.mind?.assigned_role,
			"visible_role" = visible_role,
			"special_character" = special_char
		))

	data["categories"] = list()
	for(var/category in categories)
		data["categories"] += category
	data["ghosts"] = ghosts
	return data
