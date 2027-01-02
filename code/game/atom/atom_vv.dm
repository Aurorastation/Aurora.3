/**
 * Return the markup for the dropdown list for the VV panel for this atom.
 *
 * Override in subtypes to add custom VV handling in the VV panel.
 */
/atom/vv_get_dropdown()
	. = ..()
	VV_DROPDOWN_OPTION("", "--- /atom ---")
	if(!ismovable(src) && check_rights(R_ADMIN|R_MOD, FALSE))
		var/turf/curturf = get_turf(src)
		if(curturf)
			. += "<a href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[curturf.x];Y=[curturf.y];Z=[curturf.z]' style='display:none;'>Jump To</a>"
	if(can_view_appearance_debugger(usr))
		VV_DROPDOWN_OPTION(VV_HK_DEBUG_APPEARANCE, "Debug Appearance")
	if(check_rights(R_VAREDIT|R_DEV, FALSE))
		VV_DROPDOWN_OPTION(VV_HK_MODIFY_TRANSFORM, "Modify Transform")
		VV_DROPDOWN_OPTION(VV_HK_DOWNLOAD_SPRITE, "Download Sprite")
		VV_DROPDOWN_OPTION(VV_HK_SPIN_ANIMATION, "SpinAnimation")
		VV_DROPDOWN_OPTION(VV_HK_STOP_ALL_ANIMATIONS, "Stop All Animations")
		VV_DROPDOWN_OPTION(VV_HK_ADD_REAGENT, "Add Reagent")
		VV_DROPDOWN_OPTION(VV_HK_ARMOR_MOD, "Modify Armor")
		VV_DROPDOWN_OPTION(VV_HK_EDIT_FILTERS, "Edit Filters")
		VV_DROPDOWN_OPTION(VV_HK_EDIT_COLOR_MATRIX, "Edit Color as Matrix")
		VV_DROPDOWN_OPTION(VV_HK_TEST_MATRIXES, "Test Matrices")
	if(check_rights(R_ADMIN, FALSE))
		VV_DROPDOWN_OPTION(VV_HK_SHOW_HIDDENPRINTS, "Show Hiddenprint log")
	if(check_rights(R_DEBUG|R_FUN, FALSE) && (ismovable(src) || isturf(src)))
		VV_DROPDOWN_OPTION(VV_HK_TRIGGER_EMP, "EMP Pulse")
		VV_DROPDOWN_OPTION(VV_HK_TRIGGER_EXPLOSION, "Explosion")

/atom/vv_do_topic(client/admin, action)
	if(!(action in list(VV_HK_MODIFY_TRANSFORM, VV_HK_DOWNLOAD_SPRITE, VV_HK_SPIN_ANIMATION, VV_HK_STOP_ALL_ANIMATIONS, VV_HK_SHOW_HIDDENPRINTS, VV_HK_ADD_REAGENT, VV_HK_ARMOR_MOD, VV_HK_AUTO_RENAME, VV_HK_EDIT_FILTERS, VV_HK_EDIT_COLOR_MATRIX, VV_HK_TEST_MATRIXES, VV_HK_TRIGGER_EXPLOSION, VV_HK_TRIGGER_EMP)))
		return ..()
	if(action == VV_HK_TRIGGER_EXPLOSION || action == VV_HK_TRIGGER_EMP)
		if(check_rights(R_DEBUG|R_FUN) && (isobj(src) || ismob(src) || isturf(src)))
			if(action == VV_HK_TRIGGER_EXPLOSION)
				admin.cmd_admin_explosion(src)
			else
				admin.cmd_admin_emp(src)
			admin.debug_variables_open(src)
		return TRUE
	if(action == VV_HK_SHOW_HIDDENPRINTS)
		if(check_rights(R_ADMIN, FALSE, admin.mob))
			admin.vv_show_hiddenprints(src)
		return TRUE
	if(!check_rights(R_VAREDIT|R_DEV, FALSE, admin.mob))
		return TRUE
	switch(action)
		if(VV_HK_EDIT_FILTERS)
			admin.open_filter_editor(src)
		if(VV_HK_EDIT_COLOR_MATRIX)
			admin.open_color_matrix_editor(src)
		if(VV_HK_TEST_MATRIXES)
			admin.open_matrix_tester(src)
		if(VV_HK_MODIFY_TRANSFORM)
			admin.vv_modify_transform(src)
		if(VV_HK_DOWNLOAD_SPRITE)
			var/icon/target_icon = getFlatIcon(src)
			if(target_icon && !QDELETED(src) && check_rights(R_VAREDIT|R_DEV, FALSE, admin.mob))
				admin << ftp(target_icon, "[sanitize_filename(src.name)].png")
		if(VV_HK_SPIN_ANIMATION)
			admin.vv_spin_animation(src)
		if(VV_HK_STOP_ALL_ANIMATIONS)
			// Critical: Needs to be accessible in case of animation spam breaking shit
			// Do not TGUIfy
			var/result = input(admin.mob, "Are you sure?", "Stop Animating") as null|anything in list("Yes", "No")
			if(result == "Yes" && !QDELETED(src) && check_rights(R_VAREDIT|R_DEV, FALSE, admin.mob))
				animate(src, transform = null, flags = ANIMATION_END_NOW) // Literally just fucking stop animating entirely because admin said so
				admin.vv_log_datum_action(src, "stopped animations on")
		if(VV_HK_ADD_REAGENT)
			admin.vv_add_reagent(src)
		if(VV_HK_ARMOR_MOD)
			var/datum/vv_armor_editor/editor = new(admin, src)
			editor.ui_interact(admin.mob)
		if(VV_HK_AUTO_RENAME)
			var/new_name = input(admin.mob, "What do you want to rename this to?", "Automatic Rename", src.name) as null|text
			new_name = sanitizeSafe(new_name, MAX_NAME_LEN, encode = FALSE)
			if(new_name && !QDELETED(src) && check_rights(R_VAREDIT|R_DEV, FALSE, admin.mob))
				var/old_name = src.name
				if(src.vv_edit_var("name", new_name))
					admin.vv_log_datum_action(src, "renamed [old_name] to")
					admin.vv_update_variable(src, "name")
	return TRUE

/client/proc/vv_modify_transform(atom/target)
	var/result = input(mob, "Choose the transformation to apply", "Transform Mod") as null|anything in list("Scale", "Translate", "Rotate", "Shear")
	if(!result)
		return
	var/x
	var/y
	var/angle
	if(result == "Rotate")
		angle = input(mob, "Choose angle to rotate", "Transform Mod") as null|num
		if(isnull(angle))
			return
	else
		x = input(mob, result == "Translate" ? "Choose x mod (negative = left, positive = right)" : "Choose x mod", "Transform Mod") as null|num
		if(isnull(x))
			return
		y = input(mob, result == "Translate" ? "Choose y mod (negative = down, positive = up)" : "Choose y mod", "Transform Mod") as null|num
		if(isnull(y))
			return
	if(QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	var/matrix/transform = matrix(target.transform)
	switch(result)
		if("Scale")
			transform.Scale(x, y)
		if("Translate")
			transform.Translate(x, y)
		if("Shear")
			transform.Shear(x, y)
		if("Rotate")
			transform.Turn(angle)
	if(target.vv_edit_var("transform", transform))
		vv_log_datum_action(target, "modified the transform of")
		vv_update_variable(target, "transform")

/client/proc/vv_spin_animation(atom/target)
	var/infinite = input(mob, "Do you want infinite spins?", "Spin Animation") as null|anything in list("Yes", "No")
	if(!infinite)
		return
	var/num_spins = -1
	if(infinite == "No")
		num_spins = input(mob, "How many spins?", "Spin Animation") as null|num
		if(!num_spins || num_spins < 1 || num_spins != round(num_spins))
			return
	var/spins_per_sec = input(mob, "How many spins per second?", "Spin Animation") as null|num
	if(spins_per_sec <= 0)
		return
	var/direction = input(mob, "Which direction?", "Spin Animation") as null|anything in list("Clockwise", "Counter-clockwise")
	if(!direction || QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	target.SpinAnimation(1 SECONDS / spins_per_sec, num_spins, direction == "Clockwise")
	vv_log_datum_action(target, "started a spin animation on")

/client/proc/vv_add_reagent(atom/target)
	var/capacity = target.reagents?.maximum_volume
	if(!target.reagents)
		capacity = tgui_input_number(mob, "Specify the reagent size of [target]", "Set Reagent Size", 50, min_value = 1)
		if(!capacity)
			return
	var/list/reagent_types = GET_SINGLETON_SUBTYPE_MAP(/singleton/reagent)
	var/chosen_id
	switch(tgui_alert(mob, "Choose a method.", "Add Reagents", list("Search", "Choose from a list", "I'm feeling lucky")))
		if("Search")
			while(!chosen_id)
				var/query = tgui_input_text(mob, "Enter the ID of the reagent you want to add.", "Search Reagents", encode = FALSE)
				if(isnull(query) || QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
					return
				query = trim(query)
				var/exact_id = text2path(query)
				if(reagent_types[exact_id])
					chosen_id = exact_id
					break
				var/list/matches = list()
				if(length(query))
					for(var/path in reagent_types)
						var/singleton/reagent/reagent = reagent_types[path]
						if(findtext("[path]", query) || findtext(reagent.name, query))
							matches += path
				if(!length(matches))
					to_chat(src, SPAN_WARNING("A reagent with that ID doesn't exist!"))
					continue
				chosen_id = length(matches) == 1 ? matches[1] : tgui_input_list(mob, "Choose a reagent to add.", "Choose a Reagent", sortList(matches))
				if(!chosen_id)
					return
		if("Choose from a list")
			chosen_id = tgui_input_list(mob, "Choose a reagent to add.", "Choose a Reagent", sortList(reagent_types))
		if("I'm feeling lucky")
			chosen_id = pick(reagent_types)
	if(!reagent_types[chosen_id] || QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	var/free_space = target.reagents ? REAGENTS_FREE_SPACE(target.reagents) : capacity
	if(free_space <= 0)
		to_chat(src, SPAN_WARNING("[target] has no free reagent capacity."))
		return
	var/amount = tgui_input_number(mob, "Choose the amount to add.", "Choose the Amount", free_space, max_value = free_space, round_value = FALSE)
	if(!amount || amount <= 0 || QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, mob))
		return
	if(!target.reagents)
		target.create_reagents(capacity)
	amount = min(amount, REAGENTS_FREE_SPACE(target.reagents))
	if(amount > 0 && target.reagents.add_reagent(chosen_id, amount))
		vv_log_datum_action(target, "added [amount] units of [chosen_id] to")

/datum/vv_armor_editor
	var/client/owner
	var/datum/weakref/target_ref
	var/datum/component/armor/original_armor
	var/list/ratings

/datum/vv_armor_editor/New(client/user, atom/target)
	owner = user
	target_ref = WEAKREF(target)
	original_armor = target.GetComponent(/datum/component/armor)
	ratings = list(MELEE = 0, BULLET = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0, RAD = 0, ACID = 0, FIRE = 0)
	for(var/rating in original_armor?.armor_values)
		ratings[rating] = original_armor.armor_values[rating] || 0

/datum/vv_armor_editor/ui_state(mob/user)
	return GLOB.staff_state

/datum/vv_armor_editor/ui_status(mob/user, datum/ui_state/state)
	var/atom/target = target_ref.resolve()
	if(!target || !user?.client || user.client != owner || !(isstoryteller(user) || check_rights(R_VAREDIT|R_DEV, FALSE, user)) || target.GetComponent(/datum/component/armor) != original_armor)
		return UI_CLOSE
	return ..()

/datum/vv_armor_editor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "VVArmorEditor")
		if(!ui.open())
			qdel(ui)
			qdel(src)

/datum/vv_armor_editor/ui_static_data(mob/user)
	var/atom/target = target_ref.resolve()
	return list("targetName" = target.name, "ratings" = ratings, "maxRating" = ARMOR_RATING_MAX)

/datum/vv_armor_editor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(ui.user, state) != UI_INTERACTIVE)
		return
	if(action == "cancel")
		ui.close()
		return TRUE
	if(action != "save")
		return FALSE
	var/list/values = params["values"]
	if(!islist(values) || !length(values))
		return FALSE
	for(var/rating in values)
		if(!(rating in ratings) || !isnum(values[rating]))
			return FALSE
		if((original_armor?.armor_values?[rating] || 0) != ratings[rating])
			to_chat(ui.user, SPAN_WARNING("This armor rating changed while the editor was open. Open the editor again to see its current value."))
			return FALSE
	var/atom/target = target_ref.resolve()
	var/datum/component/armor/armor = original_armor || target.AddComponent(/datum/component/armor, list())
	if(!istype(armor))
		return FALSE
	LAZYINITLIST(armor.armor_values)
	var/list/changed = list()
	for(var/rating in values)
		armor.set_value(rating, values[rating])
		changed += "[rating]=[armor.armor_values[rating]]"
	owner.vv_log_datum_action(target, "modified armor ([jointext(changed, ", ")]) on")
	ui.close()
	return TRUE

/datum/vv_armor_editor/ui_close(mob/user)
	. = ..()
	qdel(src)

/client/proc/vv_show_hiddenprints(atom/target)
	var/list/output = list("<h3>[html_encode(target.name)]</h3><p>Hiddenprint log, most recent entry first.</p><ol>")
	for(var/index = length(target.fingerprintshidden); index >= 1; index--)
		output += "<li>[html_encode("[target.fingerprintshidden[index]]")]</li>"
	if(!length(target.fingerprintshidden))
		output += "<li>Nobody has touched this yet!</li>"
	output += "</ol>"
	src << browse(jointext(output, ""), "window=view_hiddenprints_[REF(target)];size=600x680")

/atom/vv_get_header()
	. = ..()
	. += {"
		<a href='[VV_HREF_TARGET_INTERNAL(src, VV_HK_AUTO_RENAME)]'><b id='name'>[html_encode("[src]")]</b></a>
		<br><font size='1'>
		<a href='[VV_HREF_TARGET_INTERNAL(src, VV_HK_ROTATE)];rotatedir=left'><<</a>
		[VV_HREF_TARGET_1V(src, VV_HK_BASIC_EDIT, "<span id='dir'>[dir2text(dir) || dir]</span>", "dir")]
		<a href='[VV_HREF_TARGET_INTERNAL(src, VV_HK_ROTATE)];rotatedir=right'>>></a>
		</font>
		"}

/client/proc/vv_rotate_atom(list/href_list)
	if(!check_rights(0))	return

	var/atom/A = GET_VV_TARGET
	if(!istype(A))
		to_chat(usr, "This can only be done to instances of type /atom")
		return

	switch(href_list["rotatedir"])
		if("right")	A.set_dir(turn(A.dir, -45))
		if("left")	A.set_dir(turn(A.dir, 45))
	vv_update_variable(A, "dir")
	return TRUE
