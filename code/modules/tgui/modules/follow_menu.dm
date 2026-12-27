GLOBAL_DATUM_INIT(follow_menu, /datum/tgui_module/follow_menu, new)

/datum/tgui_module/follow_menu/ui_interact(var/mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "FollowMenu", "Follow Menu", 800, 400)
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
			return TRUE

	if(action == "refresh")
		ui.send_full_update()
		return TRUE

/datum/tgui_module/follow_menu/ui_static_data(mob/user)
	var/list/data = list()
	// Don't worry about this is_mod check being for storytellers as well - all it does is highlight antags in red.
	var/is_mod = check_rights(R_MOD|R_ADMIN, 0, user) || isstoryteller(user)
	data["is_mod"] = is_mod

	var/list/ghosts = list()
	var/list/categories = list()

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
		var/name = M.name
		if(name in names)
			namecounts[name]++
			name = "[name] ([namecounts[name]])"
		else
			names.Add(name)
			namecounts[name] = 1
		if(M.real_name && M.real_name != M.name)
			name += " \[[M.real_name]\]"
		if(!M.mind)
			if(M.stat == DEAD)
				category = "Dead NPCs"
			else
				category = "NPCs"
		else if(M.stat == DEAD)
			if(isobserver(M))
				name += " \[Ghost\]"
				category = "Observer"
			else if(isstoryteller(M))
				name += "\[Storyteller\]"
				category = "Storytellers"
			else
				name += " \[Dead\]"
				category = "Dead"
		else
			if(player_is_obvious_antag(M.mind))
				category = M.mind.special_role
			else if(isobserver(user))
				var/mob/abstract/ghost/observer/O = user
				if(O.antagHUD && player_is_antag(M.mind))
					category = M.mind.special_role
		if(!category)
			category = "Alive"
		var/special_char = is_special_character(M)
		if(!name)
			continue

		ghosts += list(list("name" = name, "ref" = REF(M), "category" = category, "special_character" = special_char))
		categories |= category

	data["categories"] = categories
	data["ghosts"] = ghosts
	return data

/datum/tgui_module/follow_menu/proc/sort_categories(var/list/menu_info)
	var/static/list/ordered_categories = list("Alive", "Dead", "Observer", "NPCs", "Dead NPCs")
	var/list/sorted_menu_info = list()

	// antags first
	for(var/category in menu_info)
		if(!(category in ordered_categories))
			sorted_menu_info[category] = menu_info[category]

	// set categories in the order people probably want to look at them
	for(var/ordered_category in ordered_categories)
		if(menu_info[ordered_category])
			sorted_menu_info[ordered_category] = menu_info[ordered_category]

	return sorted_menu_info
