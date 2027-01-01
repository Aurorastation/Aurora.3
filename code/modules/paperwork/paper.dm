/*
 * Paper
 * also scraps of paper
 */

/obj/item/paper
	name = "paper"
	desc = "A piece of paper."
	gender = NEUTER
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper"
	var/base_state = "paper"
	item_state = "paper"
	contained_sprite = 1
	throwforce = 0
	w_class = WEIGHT_CLASS_TINY
	throw_range = 1
	throw_speed = 1
	layer = ABOVE_OBJ_LAYER
	slot_flags = SLOT_HEAD
	body_parts_covered = HEAD
	attack_verb = list("bapped")

	///What's actually written on the paper.
	var/info
	///A different version of the paper which includes html links at fields and EOF
	var/info_links
	///The (text for the) stamps on the paper.
	var/stamps
	///Amount of user created fields
	var/fields

	var/free_space = MAX_PAPER_MESSAGE_LEN
	var/list/stamped

	///Icons and
	var/list/ico[0]
	///offsets stored for later
	var/list/offset_x[0]
	///usage by the photocopier
	var/list/offset_y[0]

	var/rigged = 0
	var/last_honk = 0
	/// Is the paper ripped from a book?
	var/ripped = FALSE

	/// The name of the paper before it was folded into a plane.
	var/old_name
	/// If it can be folded into a plane or swan
	var/can_fold = TRUE
	/// Is it made of paper and/or burnable material?
	var/paper_like = TRUE
	// Is the paper crumpled up?
	var/crumpled = FALSE

	var/const/deffont = "Verdana"
	var/const/signfont = "Times New Roman"
	var/const/crayonfont = "Comic Sans MS"
	var/const/fountainfont = "Segoe Script"
	var/const/typewriterfont = "Typewriter"

	drop_sound = 'sound/items/drop/paper.ogg'
	pickup_sound = 'sound/items/pickup/paper.ogg'

	var/can_change_icon_state = TRUE
	var/set_unsafe_on_init = FALSE
	/// Stable ID of the filing cabinet whose long-term storage contains this paper.
	var/tmp/persistent_filing_cabinet_id

	persistent_objects_expiration_time_days = 180

/obj/item/paper/get_material()
	if(paper_like)
		return GET_SINGLETON(MATERIAL_PAPER)
	return ..()

/obj/item/paper/Destroy()
	info = null
	info_links = null
	stamps = null
	ico = null
	offset_x = null
	offset_y = null
	stamped = null
	return ..()

/obj/item/paper/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if (old_name && (icon_state == "paper_plane" || icon_state == "paper_swan"))
		. += SPAN_NOTICE("You're going to have to unfold it before you can read it.")
		return
	if(name != initial(name))
		. += "It's titled '[name]'."
	if(distance <= 1 || in_slide_projector(user))
		show_content(user)
	else
		. += SPAN_NOTICE("You have to go closer if you want to read it.")

/obj/item/paper/Initialize(mapload, text, title)
	. = ..()
	base_state = initial(icon_state)
	if (text || title)
		if(set_unsafe_on_init)
			set_content_unsafe(title, text ? text : info)
		else
			set_content(title, text ? text : info)
	else
		updateinfolinks()
		if (mapload)
			update_icon()
		else
			addtimer(CALLBACK(src, TYPE_PROC_REF(/atom, update_icon)), 1, TIMER_STOPPABLE | TIMER_DELETE_ME)

/obj/item/paper/proc/set_content(title, text, adddefaultfont = TRUE)
	if(title)
		name = title
	if (text && length(text))
		info = parsepencode(text, skipdefaultfont = !adddefaultfont)
	else
		info = ""

	update_icon()
	update_space(info)
	updateinfolinks()

// DO NOT USE THIS FOR UNTRUSTED PLAYER INPUT. IT DOES NOT SANITIZE.
/obj/item/paper/proc/set_content_unsafe(title, text)
	if (title)
		name = title
	if (text && length(text))
		info = text
	else
		info = ""

	update_icon()
	update_space(info)
	updateinfolinks()

/// Whether this paper has any player-authored content worth persisting.
/obj/item/paper/proc/is_blank()
	return name == initial(name) && !length(info) && !length(stamps) && !length(stamped)

/// Whether this paper is blank and undamaged enough to return to a paper dispenser.
/obj/item/paper/proc/is_unused()
	return is_blank() && !crumpled && !old_name && !rigged

/// Serializes this paper for storage inside another persistent paperwork object.
/obj/item/paper/proc/get_persistent_document_data()
	if(is_blank())
		return
	var/list/paper_content = persistent_objects_get_content()
	paper_content["filing_cabinet_id"] = null
	return list(
		"type" = "[type]",
		"content" = paper_content
	)

/// Restores a paper serialized by get_persistent_document_data() inside a paperwork container.
/proc/restore_persistent_document_paper(list/data, atom/location)
	if(!islist(data) || !islist(data["content"]))
		return
	var/paper_type = text2path(data["type"])
	if(!ispath(paper_type, /obj/item/paper))
		return
	var/list/paper_content = data["content"]
	var/obj/item/paper/paper = new paper_type(location)
	paper.set_content(paper_content["title"], paper_content["text"], adddefaultfont = FALSE)
	if("color" in paper_content)
		paper.color = paper_content["color"]
	paper.persistent_filing_cabinet_id = null
	if(isnum(paper_content["pixel_x"]))
		paper.pixel_x = paper_content["pixel_x"]
	if(isnum(paper_content["pixel_y"]))
		paper.pixel_y = paper_content["pixel_y"]
	if(istype(paper, /obj/item/paper/stickynotes))
		var/obj/item/paper/stickynotes/sticky_note = paper
		sticky_note.persistent_placement = FALSE
	return paper

/obj/item/paper/get_persistence_hint()
	return persistence_hint("Written paper carries over between rounds aboard the SCCV Horizon when pinned to a notice board or placed in a filing cabinet's Long-Term storage. Blank paper is not saved. Removing the paper from persistent storage cancels persistence.")

/// Updates tracking after this paper's contents change while it is in a persistence-supporting location.
/obj/item/paper/proc/update_persistence_tracking(mob/user)
	if(is_blank())
		SSpersistence.objectsDeregisterTrack(src)
		return

	if(persistent_filing_cabinet_id || istype(loc, /obj/structure/noticeboard))
		SSpersistence.objectsRegisterTrack(src, user ? ckey(user.key) : null)
		return

	if(istype(src, /obj/item/paper/stickynotes))
		var/obj/item/paper/stickynotes/sticky_note = src
		if(sticky_note.persistent_placement)
			SSpersistence.objectsRegisterTrack(src, user ? ckey(user.key) : null)

/obj/item/paper/update_icon()
	if(!can_change_icon_state)
		return
	if (crumpled)
		icon_state = "scrap"
		return
	if (info && length(trim(info)))
		icon_state = "[base_state]_words"
	else
		icon_state = "[base_state]"
	if(ripped)
		icon_state = "[icon_state]_r"

/**
 * Updates the amount of free space in the paper
 *
 * * new_text - The new text the paper contains (supposedly), text
 */
/obj/item/paper/proc/update_space(new_text)
	if(new_text)
		free_space -= length(strip_html_properly(new_text))

/obj/item/paper/proc/show_content(mob/user, forceshow)
	simple_asset_ensure_is_sent(user, /datum/asset/simple/paper)
	var/datum/browser/paper_win = new(user, name, null, 450, 500, null, TRUE)
	paper_win.set_content(get_content(user, can_read(user, forceshow), forceshow))
	paper_win.add_stylesheet("paper_languages", 'html/browser/paper_languages.css')
	paper_win.open()

/obj/item/paper/proc/can_read(var/mob/user, var/forceshow = FALSE)
	var/can_read = (istype(user, /mob/living/carbon/human) || isghost(user) || istype(user, /mob/living/silicon)) || forceshow
	if(!forceshow && istype(user,/mob/living/silicon/ai))
		var/mob/living/silicon/ai/AI = user
		can_read = get_dist(src, AI.camera) < 2
	return can_read

/obj/item/paper/proc/get_content(var/mob/user, var/can_read = TRUE, var/ignore_languages = FALSE)
	return "<head><title>[capitalize_first_letters(name)]</title><style>body {background-color: [color];}</style></head><body>[can_read ? parse_languages(user, info, FALSE, ignore_languages) : stars(info)][stamps]</body>"

/obj/item/paper/verb/rename()
	set name = "Rename paper"
	set category = "Object"
	set src in usr

	if(use_check_and_message(usr, USE_ALLOW_NON_ADJACENT))
		return

	if((usr.is_clumsy()) && prob(50))
		to_chat(usr, SPAN_WARNING("You cut yourself on the paper."))
		return

	var/n_name = sanitizeSafe(input(usr, "What would you like to label the paper?", "Paper Labelling", null) as text, MAX_NAME_LEN)

	if(use_check_and_message(usr, USE_ALLOW_NON_ADJACENT))
		return

	var/atom/surface_atom = recursive_loc_turf_check(src, 3, usr)
	if(surface_atom == usr || surface_atom.Adjacent(usr))
		if(n_name)
			name = "[initial(name)] ([n_name])"
		else
			name = initial(name)
		add_fingerprint(usr)

/obj/item/paper/attack_self(mob/living/user as mob)
	if(user.a_intent == I_HURT && paper_like)
		if(crumpled)
			user.show_message(SPAN_WARNING("\The [src] is already crumpled."))
			return
		//crumple dat paper
		crumple(user)
		return

	if (user.a_intent == I_GRAB && !crumpled && can_fold)
		if (icon_state == "paper_plane")
			user.show_message(SPAN_ALERT("The paper is already folded into a plane."))
			return
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] carefully folds \the [src] into a plane."),
			SPAN_NOTICE("You carefully fold \the [src] into a plane."), "\The [user] folds \the [src] into a plane.")
		playsound(src, 'sound/items/bureaucracy/paperfold.ogg', 50, 1)
		icon_state = "paper_plane"
		throw_range = 8
		old_name = name
		name = "paper plane"
		ClearOverlays() //Removes stamp icons
		return

	if (user.a_intent == I_DISARM && !crumpled && can_fold)
		if (icon_state == "paper_swan")
			user.show_message(SPAN_ALERT("The paper is already folded into a swan."))
			return
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] carefully folds \the [src] into an origami swan."),
			SPAN_NOTICE("You carefully fold \the [src] into a swan."), "\The [user] folds \the [src] into a swan.")
		playsound(src, 'sound/items/bureaucracy/paperfold.ogg', 50, 1)
		icon_state = "paper_swan"
		old_name = name
		name = "origami swan"
		ClearOverlays() //Removes stamp icons
		return

	if (user.a_intent == I_HELP && old_name && (icon_state == "paper_plane" || icon_state == "paper_swan"))
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] unfolds \the [src]."), SPAN_NOTICE("You unfold \the [src]."), "You hear paper rustling.")
		playsound(src, 'sound/items/bureaucracy/paperfold.ogg', 50, 1)
		icon_state = base_state
		throw_range = initial(throw_range)
		name = old_name
		old_name = null
		restore_stamps()
		update_icon()
		return

	examinate(user, src)
	if(rigged && (Holiday == "April Fool's Day"))
		if(last_honk <= world.time - 20) //Spam limiter.
			last_honk = world.time
			playsound(src.loc, 'sound/items/bikehorn.ogg', 50, 1)
		src.add_fingerprint(user)

/**
 * Turns a paper into a crumpled ball. Only prints a message and makes a sound if user is present.
 */
/obj/item/paper/proc/crumple(mob/user)
	info = stars(info,85)
	if(user)
		user.visible_message("\The [visual_actor(user)] crumples \the [src] into a ball!", "You crumple \the [src] into a ball.")
		playsound(src, 'sound/items/bureaucracy/papercrumple.ogg', 50, 1)
	icon_state = "scrap"
	throw_range = 4

/obj/item/paper/attack_ai(var/mob/living/silicon/ai/user)
	show_content(user)

/obj/item/paper/attack(mob/living/target_mob, mob/living/user, target_zone)
	var/mob/living/carbon/M = target_mob
	if(!istype(M))
		return ..()

	if(target_zone == BP_EYES)
		user.visible_message(SPAN_NOTICE("You show \the [src] to [visual_actor(M)]."), \
			SPAN_NOTICE("[visual_actor(user)] holds up \the [src] and shows it to [visual_actor(M)]."))
		examinate(M, src)

	else if(target_zone == BP_MOUTH && paper_like) // lipstick wiping
		if(ishuman(M))
			var/mob/living/carbon/human/H = M
			if(H == user)
				to_chat(user, SPAN_NOTICE("You wipe off the lipstick with [src]."))
				H.lipstick_color = null
				H.update_body()
			else
				user.visible_message(SPAN_WARNING("[visual_actor(user)] begins to wipe [visual_actor(H)]'s lipstick off with \the [src]."), \
										SPAN_NOTICE("You begin to wipe off [visual_actor(H)]'s lipstick."))
				if(do_after(user, 1 SECOND, H, do_flags = (DO_DEFAULT | DO_USER_UNIQUE_ACT) & ~DO_BOTH_CAN_TURN))
					user.visible_message(SPAN_NOTICE("[visual_actor(user)] wipes [visual_actor(H)]'s lipstick off with \the [src]."), \
											SPAN_NOTICE("You wipe off [visual_actor(H)]'s lipstick."))
					H.lipstick_color = null
					H.update_body()

/obj/item/paper/proc/addtofield(var/id, var/text, var/links = 0)
	var/locid = 0
	var/laststart = 1
	var/textindex = 1
	while(1) // I know this can cause infinite loops and fuck up the whole server, but the if(istart==0) should be safe as fuck
		var/istart = 0
		if(links)
			istart = findtext(info_links, "<span class=\"paper_field\">", laststart)
		else
			istart = findtext(info, "<span class=\"paper_field\">", laststart)

		if(istart==0)
			return // No field found with matching id

		laststart = istart+1
		locid++
		if(locid == id)
			var/iend = 1
			if(links)
				iend = findtext(info_links, "</span>", istart)
			else
				iend = findtext(info, "</span>", istart)

			textindex = iend
			break

	if(links)
		var/before = copytext(info_links, 1, textindex)
		var/after = copytext(info_links, textindex)
		info_links = before + text + after
	else
		var/before = copytext(info, 1, textindex)
		var/after = copytext(info, textindex)
		info = before + text + after
		updateinfolinks()

/obj/item/paper/proc/updateinfolinks()
	info_links = info
	for (var/i = 1, i <= min(fields, 35), i++)
		addtofield(i, "<font face=\"[deffont]\"><A href='byond://?src=[REF(src)];write=[i]'>write</A></font>", 1)
	info_links = info_links + "<font face=\"[deffont]\"><A href='byond://?src=[REF(src)];write=end'>write</A></font>"


/obj/item/paper/proc/clearpaper()
	info = null
	stamps = null
	free_space = MAX_PAPER_MESSAGE_LEN
	stamped = list()
	ClearOverlays()
	updateinfolinks()
	update_icon()

/obj/item/paper/proc/get_signature(var/obj/item/pen/P, mob/user as mob)
	if(P && P.tool_behaviour == TOOL_PEN)
		return P.get_signature(user)

	if (user)
		if (user.mind && user.mind.signature)
			return user.mind.signature
		else if (user.real_name)
			return "<i>[user.real_name]</i>"

	return "<i>Anonymous</i>"

/obj/item/paper/proc/get_signfont(var/obj/item/pen/P, var/mob/user)
	if (!istype(P, /obj/item/pen/chameleon))
		if (user && user.mind && user.mind.signfont)
			return user.mind.signfont

	return signfont

/obj/item/paper/proc/parsepencode(t, obj/item/pen/P, mob/user, iscrayon, isfountain, istypewriter, skipdefaultfont = FALSE)
	if(user)
		t = parse_languages(user, t, TRUE)
	if(P)
		t = replacetext(t, "\[sign\]", "<font face=\"[get_signfont(P, user)]\">[get_signature(P, user)]</font>")

	if(iscrayon) // If it is a crayon, and he still tries to use these, make them empty!
		t = replacetext(t, "\[*\]", "")
		t = replacetext(t, "\[hr\]", "")
		t = replacetext(t, "\[small\]", "")
		t = replacetext(t, "\[/small\]", "")
		t = replacetext(t, "\[list\]", "")
		t = replacetext(t, "\[/list\]", "")
		t = replacetext(t, "\[table\]", "")
		t = replacetext(t, "\[/table\]", "")
		t = replacetext(t, "\[row\]", "")
		t = replacetext(t, "\[cell\]", "")
		t = replacetext(t, "\[logo_scc\]", "")
		t = replacetext(t, "\[logo_scc_small\]", "")
		t = replacetext(t, "\[logo_nt\]", "")
		t = replacetext(t, "\[logo_nt_small\]", "")
		t = replacetext(t, "\[logo_zh\]", "")
		t = replacetext(t, "\[logo_zh_small\]", "")
		t = replacetext(t, "\[logo_idris\]", "")
		t = replacetext(t, "\[logo_idris_small\]", "")
		t = replacetext(t, "\[logo_eridani\]", "")
		t = replacetext(t, "\[logo_eridani_small\]", "")
		t = replacetext(t, "\[logo_zavod\]", "")
		t = replacetext(t, "\[logo_zavod_small\]", "")
		t = replacetext(t, "\[logo_hp\]", "")
		t = replacetext(t, "\[logo_hp_small\]", "")
		t = replacetext(t, "\[logo_be\]", "")
		t = replacetext(t, "\[logo_golden\]", "")
		t = replacetext(t, "\[logo_pvpolice\]", "")
		t = replacetext(t, "\[logo_pvpolice_small\]", "")
		t = replacetext(t, "\[logo_outereyes\]", "")
		t = replacetext(t, "\[logo_outereyes_small\]", "")
		t = replacetext(t, "\[twinsuns\]", "")
		t = replacetext(t, "\[twinsuns_small\]", "")
		t = replacetext(t, "\[raskara_sigil\]", "")
		t = replacetext(t, "\[raskara_sigil_small\]", "")
		t = replacetext(t, "\[barcode\]", "")

	if(istypewriter)
		t = replacetext(t, "\[*\]", "")
		t = replacetext(t, "\[hr\]", "")
		t = replacetext(t, "\[small\]", "")
		t = replacetext(t, "\[/small\]", "")
		t = replacetext(t, "\[list\]", "")
		t = replacetext(t, "\[/list\]", "")
		t = replacetext(t, "\[table\]", "")
		t = replacetext(t, "\[/table\]", "")
		t = replacetext(t, "\[row\]", "")
		t = replacetext(t, "\[cell\]", "")
		t = replacetext(t, "\[barcode\]", "")

	if(!skipdefaultfont)
		if(iscrayon)
			t = "<font face=\"[crayonfont]\" color=[P ? P.colour : "black"]><b>[t]</b></font>"
		else if(isfountain)
			t = "<font face=\"[fountainfont]\" color=[P ? P.colour : "black"]><i>[t]</i></font>"
		else if(istypewriter)
			t = "<font face=\"[typewriterfont]\" color=[P ? P.colour : "black"]><i>[t]</i></font>"
		else
			t = "<font face=\"[deffont]\" color=[P ? P.colour : "black"]>[t]</font>"

	t = pencode2html(t)

	//Count the fields
	var/laststart = 1
	while(1)
		var/i = findtext(t, "<span class=\"paper_field\">", laststart)	//</span>
		if(i==0)
			break
		laststart = i+1
		fields++

	return t


/obj/item/paper/proc/burnpaper(obj/item/P, mob/user)
	var/class = "warning"
	if(!use_check_and_message(user) && paper_like)
		if(istype(P, /obj/item/flame/lighter/zippo))
			class = "rose"

		user.visible_message("<span class='[class]'>[visual_actor(user)] holds \the [P] up to \the [src], it looks like [user.get_pronoun("he")]'s trying to burn it!</span>", \
		"<span class='[class]'>You hold \the [P] up to \the [src], burning it slowly.</span>")
		playsound(src.loc, 'sound/items/bureaucracy/paperburn.ogg', 50, 1)
		if(icon_state == "scrap")
			flick("scrap_onfire", src)
		else if(icon_state == "stickynote_scrap")
			flick("stickynote_scrap_onfire", src)
		else
			flick("paper_onfire", src)

		addtimer(CALLBACK(src, PROC_REF(burnpaper_callback), P, user, class), 20, TIMER_UNIQUE | TIMER_STOPPABLE | TIMER_DELETE_ME)

/obj/item/paper/proc/burnpaper_callback(obj/item/P, mob/user, class = "warning")
	if (QDELETED(user) || QDELETED(src))
		return

	if(get_dist(src, user) < 2 && user.get_active_hand() == P)
		user.visible_message("<span class='[class]'>[visual_actor(user)] burns right through \the [src], turning it to ash. It flutters through the air before settling on the floor in a heap.</span>", \
		"<span class='[class]'>You burn right through \the [src], turning it to ash. It flutters through the air before settling on the floor in a heap.</span>")

		if(user.is_holding_offhand(src))
			user.drop_from_inventory(src)

		new /obj/effect/decal/cleanable/ash(src.loc)
		qdel(src)

	else
		to_chat(user, SPAN_WARNING("You must hold \the [P] steady to burn \the [src]."))


/obj/item/paper/proc/restore_stamps() //Used when unfolding paper from cranes or planes, restores the stamp overlays.
	for(var/i = 1, i <= ico.len, i++)
		var/image/S = image('icons/obj/bureaucracy.dmi', ico[i])
		S.pixel_x = offset_x[i]
		S.pixel_y = offset_y[i]
		AddOverlays(S)
/**
 * Takes the paper's info variable, a user, and parses language markers that exist
 * in it. It returns an HTML string which represents the languages properly.
 *
 * @param	user The mob we're parsing the text for.
 *
 * @return	An HTML string where all of the [lang][/lang] marker contents are replaced
 * with scrambled and properly fonted content depending on what languages the user knows.
 */
/obj/item/paper/proc/parse_languages(mob/user, input, language_check = FALSE, ignore_languages = FALSE)
	// Just a safety fallback.
	if (!user)
		return input

	var/static/regex/written_lang_regex
	if (!written_lang_regex)
		written_lang_regex = new(@"(\[lang=([#_a-zA-Z0-9\^]{1})])(.*?)(\[\/lang])", "g")

	. = input

	while (written_lang_regex.Find(.))
		var/datum/language/L = GLOB.language_keys[written_lang_regex.group[2]]
		// Unknown language.
		if (!L || !L.written_style)
			continue

		var/content = written_lang_regex.group[3]
		var/reader_understands = ignore_languages || user.say_understands(null, L)

		// Replace the content with <p>content here</p>
		if(!reader_understands)
			if(language_check)
				. = replacetext(., written_lang_regex.match, "")
			else
				content = L.scramble(content)

		if(!language_check)
			// Refer to paper/proc/show_content to edit the spans here.
			. = replacetext(., written_lang_regex.match, "<span class='[L.written_style] [reader_understands ? "understood" : "scramble"]'>[L.short && reader_understands ? "([L.short]) [content]" : content]</span>")

/// Finds the implement that would be used if this user wrote on the paper now.
/obj/item/paper/proc/get_writing_implement(mob/user)
	var/obj/item/implement = user.get_active_hand()

	if(!implement && istype(loc, /obj/item/portable_typewriter))
		var/obj/item/portable_typewriter/located_typewriter = loc
		implement = located_typewriter.pen

	if(istype(implement, /obj/item/portable_typewriter))
		var/obj/item/portable_typewriter/held_typewriter = implement
		implement = held_typewriter.pen

	if(!implement || implement.tool_behaviour != TOOL_PEN)
		implement = user.get_held_tool(TOOL_PEN)

	if(implement && implement.tool_behaviour == TOOL_PEN)
		return implement

	if(user.back && istype(user.back, /obj/item/rig))
		var/obj/item/rig/rig = user.back
		var/obj/item/rig_module/device/pen/module = locate(/obj/item/rig_module/device/pen) in rig.installed_modules
		if(!rig.offline && module)
			return module.device

	if(istype(loc, /obj/item/clipboard))
		var/obj/item/clipboard/clipboard = loc
		return clipboard.haspen

/// Snapshots the current writing context for TGUI's local papercode preview.
/obj/item/paper/proc/get_writing_preview_context(mob/user)
	var/list/context = get_pencode_preview_context(FALSE, TRUE, TRUE, TRUE, free_space)
	context["background_color"] = color || COLOR_WHITE
	var/obj/item/implement = get_writing_implement(user)
	if(!implement)
		return context
	var/obj/item/pen/writing_pen = implement

	var/is_crayon = istype(implement, /obj/item/pen/crayon)
	var/is_typewriter = istype(implement, /obj/item/pen/typewriter)
	var/is_fountain = FALSE
	if(istype(implement, /obj/item/pen/fountain) || istype(implement, /obj/item/pen/augment))
		var/obj/item/pen/fountain_pen = implement
		is_fountain = fountain_pen.cursive

	context["signature"] = get_signature(writing_pen, user)
	context["signature_font"] = get_signfont(writing_pen, user)
	context["font_color"] = writing_pen.colour
	if(is_crayon)
		context["font_face"] = crayonfont
		context["font_style"] = "bold"
		context["disabled_tags"] = list("*", "hr", "small", "list", "table", "row", "cell", "logo_scc", "logo_scc_small", "logo_nt", "logo_nt_small", "logo_zh", "logo_zh_small", "logo_idris", "logo_idris_small", "logo_eridani", "logo_eridani_small", "logo_zavod", "logo_zavod_small", "logo_hp", "logo_hp_small", "logo_be", "logo_golden", "logo_pvpolice", "logo_pvpolice_small", "logo_outereyes", "logo_outereyes_small", "twinsuns", "twinsuns_small", "raskara_sigil", "raskara_sigil_small", "barcode")
	else if(is_fountain)
		context["font_face"] = fountainfont
		context["font_style"] = "italic"
	else if(is_typewriter)
		context["font_face"] = typewriterfont
		context["font_style"] = "italic"
		context["disabled_tags"] = list("*", "hr", "small", "list", "table", "row", "cell", "barcode")
	else
		context["font_face"] = deffont

	var/list/languages = list()
	for(var/key in GLOB.language_keys)
		var/datum/language/language = GLOB.language_keys[key]
		if(language?.written_style && user.say_understands(null, language))
			languages += list(list(
				"key" = key,
				"short" = language.short,
				"style" = language.written_style
			))
	context["languages"] = languages
	return context

/obj/item/paper/Topic(href, href_list)
	..()
	if(!usr || (usr.stat || usr.restrained()))
		return

	if(href_list["write"])
		var/id = href_list["write"]
		//var/t = strip_html_simple(input(usr, "What text do you wish to add to " + (id=="end" ? "the end of the paper" : "field "+id) + "?", "[name]", null),8192) as message

		if(free_space <= 0)
			to_chat(usr, SPAN_INFO("There isn't enough space left on \the [src] to write anything."))
			return

		var/t = sanitize(tgui_input_text(usr, "Enter what you want to write:", "Write", max_length = free_space, multiline = TRUE, encode = FALSE, preview_context = get_writing_preview_context(usr)), free_space, extra = FALSE)

		if(!t)
			return

		var/obj/item/i = get_writing_implement(usr)
		if(!i)
			return
		var/obj/item/clipboard/c
		var/iscrayon = FALSE
		var/isfountain = FALSE
		var/istypewriter = FALSE
		if(istype(src.loc, /obj/item/clipboard))
			c = src.loc

		if(istype(i, /obj/item/pen/crayon))
			iscrayon = TRUE

		if(istype(i, /obj/item/pen/fountain) || istype(i, /obj/item/pen/augment))
			var/obj/item/pen/f = i
			if(f.cursive)
				isfountain = TRUE
			else
				isfountain = FALSE

		if(istype(i, /obj/item/pen/typewriter))
			istypewriter = TRUE

		if(!write_check(usr))
			return

		var/last_fields_value = fields

		t = parsepencode(t, i, usr, iscrayon, isfountain, istypewriter) // Encode everything from pencode to html

		if(fields > 50)//large amount of fields creates a heavy load on the server, see updateinfolinks() and addtofield()
			to_chat(usr, SPAN_WARNING("Too many fields. Sorry, you can't do this."))
			fields = last_fields_value
			return

		if(id!="end")
			addtofield(text2num(id), t) // He wants to edit a field, let him.
		else
			info += t // Oh, he wants to edit to the end of the file, let him.
			updateinfolinks()

		update_space(t)

		var/datum/browser/paper_win = new(usr, name, null, 450, 500, null, TRUE)
		paper_win.set_content("<head><title>[capitalize_first_letters(name)]</title><style>body {background-color: [color];}</style></head><body>[parse_languages(usr, info_links)][stamps]</body>")
		paper_win.add_stylesheet("paper_languages", 'html/browser/paper_languages.css')
		paper_win.open()

		if(istype(i, /obj/item/pen/typewriter))
			playsound(src, ('sound/machines/typewriter.ogg'), 40)
		else
			if(istype(src, /obj/item/paper/stickynotes))
				usr.visible_message(SPAN_NOTICE("\The [visual_actor(usr)] jots a note down on \the [src]."))
			playsound(src, pick('sound/items/bureaucracy/pen1.ogg','sound/items/bureaucracy/pen2.ogg'), 20)

		update_icon()
		update_persistence_tracking(usr)
		if(c)
			c.update_icon()

/obj/item/paper/proc/write_check(var/mob/user)
	. = TRUE
	// if paper is not in usr, then it must be near them, or in a clipboard or folder, which must be in or near usr
	if(loc != user && !Adjacent(user))
		. = FALSE
	if(!. && istype(loc, /obj/item/clipboard))
		var/obj/item/clipboard/C = loc
		if(C.loc == user || C.Adjacent(user))
			. = TRUE
	if(!. && istype(loc, /obj/item/folder))
		var/obj/item/folder/F = loc
		if(F.loc_check(user) || F.Adjacent(user))
			. = TRUE
	if(!. && istype(loc, /obj/item/portable_typewriter))
		var/obj/item/portable_typewriter/T = loc
		if(T.loc == user || T.Adjacent(user))
			. = TRUE

/obj/item/paper/attackby(obj/item/attacking_item, mob/user)
	..()

	if(istype(attacking_item, /obj/item/tape_roll) && (!istype(src, /obj/item/paper/business_card) || !istype(src, /obj/item/paper/stickynotes)))
		var/obj/item/tape_roll/tape = attacking_item
		tape.stick(src, user)
		return

	if(istype(attacking_item, /obj/item/paper) || istype(attacking_item, /obj/item/photo))
		if (istype(attacking_item, /obj/item/paper/carbon))
			var/obj/item/paper/carbon/C = attacking_item
			if (!C.iscopy && !C.copied)
				to_chat(user, SPAN_NOTICE("Take off the carbon copy first."))
				add_fingerprint(user)
				return
		var/obj/item/paper_bundle/B = new(src.loc)
		if (name != initial(name))
			B.name = name
		else if (attacking_item.name != initial(attacking_item.name))
			B.name = attacking_item.name
		user.drop_from_inventory(attacking_item,B)
		//TODO: Look into this stuff
		if (istype(user, /mob/living/carbon/human))
			var/mob/living/carbon/human/h_user = user
			if (src in h_user.get_held_items())
				for(var/slot in h_user.held_item_slots)
					var/datum/inventory_slot/inv_slot = h_user.held_item_slots[slot]
					if((src == inv_slot?.holding))
						h_user.drop_from_inventory(src)
						h_user.equip_to_slot_if_possible(B, slot)
						break
			else if (h_user.l_store == src)
				h_user.drop_from_inventory(src)
				B.forceMove(h_user)
				B.hud_layerise()
				h_user.l_store = B
				h_user.update_inv_pockets()
			else if (h_user.r_store == src)
				h_user.drop_from_inventory(src)
				B.forceMove(h_user)
				B.hud_layerise()
				h_user.r_store = B
				h_user.update_inv_pockets()
			else if (h_user.head == src)
				h_user.u_equip(src)
				h_user.put_in_hands(B)
			else if (!istype(src.loc, /turf))
				src.forceMove(get_turf(h_user))
				if(h_user.client)	h_user.client.screen -= src
				h_user.put_in_hands(B)
		var/obj/item/paper/stickynotes/sticky = astype(attacking_item)
		if(istype(attacking_item, /obj/item/paper))
			to_chat(user, SPAN_NOTICE("You [sticky ? "stick" : "clip"] \the [attacking_item] to \the [src]."))

		src.forceMove(B)

		B.pages.Add(src)
		B.pages.Add(attacking_item)
		B.amount = 2
		B.update_icon()

	else if(attacking_item.tool_behaviour == TOOL_PEN)
		if(crumpled)
			to_chat(user, SPAN_WARNING("The [src] is too crumpled to write on."))
			return

		var/obj/item/pen/robopen/RP = attacking_item
		if(istype(RP) && RP.mode == RENAME_PAPER)
			RP.RenamePaper(user,src)
			update_persistence_tracking(user)
		else
			var/datum/browser/paper_win = new(user, name, null, 450, 500, null, TRUE)
			paper_win.set_content("<head><title>[capitalize_first_letters(name)]</title><style>body {background-color: [color];}</style></head><body>[info_links][stamps]</body>")
			paper_win.add_stylesheet("paper_languages", 'html/browser/paper_languages.css')
			paper_win.open()
		return

	else if(istype(attacking_item, /obj/item/stamp) || istype(attacking_item, /obj/item/clothing/ring/seal))
		if((!in_range(src, usr) && loc != user && !( istype(loc, /obj/item/clipboard) ) && loc.loc != user && user.get_active_hand() != attacking_item))
			return

		stamps += (stamps=="" ? "<HR>" : "<BR>") + "<i>This paper has been stamped with the [attacking_item.name].</i>"

		var/image/stampoverlay = image('icons/obj/bureaucracy.dmi')
		var/x
		var/y
		if(istype(attacking_item, /obj/item/stamp/captain) || istype(attacking_item, /obj/item/stamp/centcomm))
			x = rand(-2, 0)
			y = rand(-1, 2)
		else
			x = rand(-2, 2)
			y = rand(-3, 2)
		offset_x += x
		offset_y += y
		stampoverlay.pixel_x = x
		stampoverlay.pixel_y = y

		if(!ico)
			ico = new
		ico += "paper_[attacking_item.icon_state]"
		stampoverlay.icon_state = "paper_[attacking_item.icon_state]"

		if(!stamped)
			stamped = new
		stamped += attacking_item.type
		AddOverlays(stampoverlay)

		playsound(src, 'sound/items/bureaucracy/stamp.ogg', 50, 1)
		to_chat(user, SPAN_NOTICE("You stamp the paper with \the [attacking_item]."))

	else if(attacking_item.isFlameSource())
		burnpaper(attacking_item, user)

	update_icon()
	update_persistence_tracking(user)
	add_fingerprint(user)
	return

/*
 * Premade paper
 */
/obj/item/paper/Court
	name = "Judgement"
	info = "For crimes against the station, the offender is sentenced to:<BR>\n<BR>\n"

/obj/item/paper/crumpled
	name = "paper scrap"
	icon_state = "scrap"
	crumpled = TRUE

/obj/item/paper/crumpled/update_icon()
	return

/obj/item/paper/crumpled/bloody
	icon_state = "scrap_bloodied"

/obj/item/paper/incident
	name = "incident form receipt"
	var/datum/crime_incident/incident
	var/sentence = 1 // Is this form contain a sentence of guilty?

/obj/item/paper/incident/New()
	var/T = parsepencode({"\[center\]\[logo_scc\]\[/center\]
		\[center\]\[b\]\[i\]Encoded SCC Security Incident Report\[/b\]\[/i\]\[hr\]
		\[small\]FOR USE BY <b>SCCV HORIZON</b> SECURITY ONLY\[/small\]\[br\]
		\[barcode\]\[/center\]"})
	info = T

	..()

/obj/item/paper/sentencing
	name = "Sentencing and You"
	icon_state = "pamphlet"

/obj/item/paper/sentencing/New()
	var/T = parsepencode(
		{"\[center\]\[logo_scc_small\]\[/center\]
		\[center\]\[b\]\[i\]Operation of Sentencing Consoles\[/b\]\[/i\]\[hr\]
		\[small\]In compliance with SCC criminal regulations, the \[b\][station_name()]\[/b\] has been equipped with state of the art sentencing consoles. The operation of these consoles, or computers, is quite simple:
		While preparing a convicted individual, remove their ID and have the console scan it.\[br\]
		Next, select all applicable charges from the menu available. The console will calculate the sentence based on the minimum recommended sentence - any variables such as repeat offense will need to be manually accounted for.\[br\]
		After all the charges have been applied, the processing officer is invited to add a short description of the incident, any related evidence, and any witness testimonies.\[br\]
		Simply press the option "Render Guilty", and the sentence is complete! The convict's records will be automatically updated to reflect their crimes. You should now insert the printed receipt into the cell timer, and begin processing.\[br\]
		\[hr\]Please note: Cell timers will \[b\]NOT\[/b\] function without a valid incident form report inserted into them."}
	)
	info = T

	..()

/obj/item/paper/sentencing/update_icon()
	return

/obj/item/paper/nka_pledge
	name = "imperial volunteer Alam'ardii corps pledge"
	info = "<center><b><u>Imperial Volunteer Alam'ardii Corps Pledge</u></b></center> <hr> <center><i><u>May the Gods bless his Kingdom and Dynasty</u></i></center> <hr> I, <field>, hereby declare, under a vow of loyalty and compromise, that I shall serve as a volunteer in the Imperial Volunteer Alam'ardii Corps, for the mininum duration of three years or until discharge. I accept the duty of aiding the New Kingdom of Adhomai and His Majesty, King Vahzirthaamro Azunja, in this struggle and I shall not relinquish this pledge. <hr> Volunteer Signature: <field> <hr> Recruiting Officer Stamp:"

/obj/item/paper/medscan
	icon_state = "medscan"
	color = "#eeffe8"
	set_unsafe_on_init = TRUE
	var/datum/weakref/scan_target
	/// Patient name and station time retained even if the weakref later expires.
	var/scan_subject_name
	var/scan_time

/obj/item/paper/medscan/Initialize(mapload, text, title, var/atom/set_scan_target)
	. = ..()
	scan_target = WEAKREF(set_scan_target)
	if(set_scan_target)
		scan_subject_name = set_scan_target.name
		scan_time = worldtime2text()

/obj/item/paper/notepad
	name = "notepad paper"
	desc = "A piece of paper from a notepad."
	icon_state = "notepad"
	slot_flags = NONE
	color = "#DBDBAE"

/obj/item/paper/notepad/receipt
	name = "receipt paper"
	desc = "A receipt."
	color = null

/*#############################################
				PERSISTENT
#############################################*/

/obj/item/paper/persistent_objects_get_content()
	var/list/content = list()
	content["title"] = name
	content["text"] = info
	content["color"] = color
	content["pixel_x"] = pixel_x
	content["pixel_y"] = pixel_y
	if(persistent_filing_cabinet_id)
		content["filing_cabinet_id"] = persistent_filing_cabinet_id
	return content

/obj/item/paper/persistent_objects_apply_content(content, x, y, z)
	set_content(content["title"], content["text"], adddefaultfont = FALSE)
	if("color" in content)
		color = content["color"]
	persistent_filing_cabinet_id = content["filing_cabinet_id"]
	src.x = x
	src.y = y
	src.z = z
	if(isnum(content["pixel_x"]))
		pixel_x = content["pixel_x"]
	if(isnum(content["pixel_y"]))
		pixel_y = content["pixel_y"]
	if(!persistent_filing_cabinet_id)
		for(var/obj/object in loc) // Pin to noticeboard
			if(istype(object, /obj/structure/noticeboard))
				var/obj/structure/noticeboard/notice_board = object
				notice_board.add_papers_from_turf()

/*
* Sticky notes
*
* Small pieces of paper that can be applied to walls and objects like stickers, or like taped paper.
*/

/obj/item/paper/stickynotes
	name = "sticky note"
	desc = "A small paper with adhesive on the back. Useful to keep track of things, or annoy your coworkers."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "stickynote"
	item_state = "stickynote"
	w_class = WEIGHT_CLASS_TINY
	color = COLOR_PALE_YELLOW
	free_space = MAX_MESSAGE_LEN //Smaller piece of paper means less space to write.
	slot_flags = 0
	item_flags = ITEM_FLAG_NO_BLUDGEON
	/// Whether this note was deliberately stuck to something and should begin persisting once written on.
	var/tmp/persistent_placement = FALSE

/obj/item/paper/stickynotes/update_icon()
	if(icon_state == "stickynote_scrap")
		return
	if(crumpled)
		icon_state = "stickynote_scrap"
		return

	icon_state = info ? "stickynote_words" : "stickynote"

/obj/item/paper/stickynotes/persistent_objects_get_content()
	var/list/content = ..()
	content["pixel_x"] = pixel_x
	content["pixel_y"] = pixel_y
	return content

/obj/item/paper/stickynotes/persistent_objects_apply_content(content, x, y, z)
	src.name = content["title"]
	src.info = content["text"]
	src.persistent_filing_cabinet_id = content["filing_cabinet_id"]
	if("color" in content)
		src.color = content["color"]
	src.pixel_x = content["pixel_x"]
	src.pixel_y = content["pixel_y"]
	persistent_placement = TRUE
	src.x = x
	src.y = y
	src.z = z

/obj/item/paper/stickynotes/get_persistence_hint()
	return persistence_hint("Written sticky notes placed in the world aboard the SCCV Horizon remain between rounds. Blank notes are not saved. Picking a note up cancels persistence. Written notes can also be archived in a filing cabinet's Long-Term storage.")

/obj/item/paper/stickynotes/pickup()
	persistent_placement = FALSE
	SSpersistence.objectsDeregisterTrack(src)
	..()

/obj/item/paper/stickynotes/afterattack(var/A, mob/user, var/prox, var/params)
	if(!in_range(user, A) || istype(A, /obj/structure/machinery) || istype(A, /obj/item/paper) || crumpled)
		return

	var/turf/target_turf = get_turf(A)
	var/turf/source_turf = get_turf(user)

	var/dir_offset = 0
	if(target_turf != source_turf)
		dir_offset = get_dir(source_turf, target_turf)

	if(!params || !prox)
		return

	persistent_placement = TRUE
	if(!is_blank())
		SSpersistence.objectsRegisterTrack(src, ckey(user.key))
	user.drop_from_inventory(src,source_turf)
	if(params) //Parallels taped paper placement method, and avoids seeing stickynotes through walls
		var/list/mouse_control = mouse_safe_xy(params)
		if(mouse_control["icon-x"])
			pixel_x = mouse_control["icon-x"] - 16
			if(dir_offset & EAST)
				pixel_x += 32
			else if(dir_offset & WEST)
				pixel_x -= 32
		if(mouse_control["icon-y"])
			pixel_y = mouse_control["icon-y"] - 16
			if(dir_offset & NORTH)
				pixel_y += 32
			else if(dir_offset & SOUTH)
				pixel_y -= 32

/obj/item/stickynote_pad
	name = "sticky note pad"
	desc = "A pad of densely packed sticky notes."
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "stickypad_full"
	item_state = "stickynote"
	contained_sprite = TRUE
	throwforce = 0
	w_class = WEIGHT_CLASS_SMALL
	throw_range = 1
	throw_speed = 1
	layer = ABOVE_OBJ_LAYER
	attack_verb = list("bapped")
	color = COLOR_PALE_YELLOW
	item_flags = ITEM_FLAG_NO_BLUDGEON
	drop_sound = 'sound/items/drop/paper.ogg'
	pickup_sound = 'sound/items/pickup/paper.ogg'
	/// The number of sticky notes remaining in the pad.
	var/papers = 25
	/// The sticky note type dispensed by the pad.
	var/paper_type = /obj/item/paper/stickynotes

/obj/item/stickynote_pad/Initialize(mapload)
	var/obj/item/paper/paper_path = /obj/item/paper
	persistent_objects_expiration_time_days = initial(paper_path.persistent_objects_expiration_time_days)
	. = ..()
	update_icon()

/obj/item/stickynote_pad/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(!isturf(loc))
		SSpersistence.objectsDeregisterTrack(src)

/obj/item/stickynote_pad/update_icon()
	if(papers <= 15)
		icon_state = "stickypad_empty"
	else if(papers < initial(papers))
		icon_state = "stickypad_used"
	else
		icon_state = "stickypad_full"

/obj/item/stickynote_pad/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "It has [papers] sticky note\s left."

/obj/item/stickynote_pad/mechanics_hints()
	. += ..()
	. += "You can click it on grab intent to pick it up."
	. += "You can return an unused sticky note to the pad by clicking the pad with it."

/obj/item/stickynote_pad/get_persistence_hint()
	return persistence_hint("When left on the SCCV Horizon, this pad and its remaining sticky notes remain available between rounds. Picking it up or storing it removes it from persistence.")

/obj/item/stickynote_pad/pickup(mob/user)
	SSpersistence.objectsDeregisterTrack(src)
	return ..()

/obj/item/stickynote_pad/dropped(mob/user)
	. = ..()
	var/turf/pad_turf = get_turf(src)
	if(isturf(loc) && pad_turf && is_station_level(pad_turf.z))
		SSpersistence.objectsRegisterTrack(src, user ? ckey(user.key) : null)
	else
		SSpersistence.objectsDeregisterTrack(src)

/obj/item/stickynote_pad/on_enter_storage(obj/item/storage/storage)
	. = ..()
	SSpersistence.objectsDeregisterTrack(src)

/obj/item/stickynote_pad/attackby(obj/item/attacking_item, mob/user)
	if(!istype(attacking_item, /obj/item/paper/stickynotes))
		return ..()

	var/obj/item/paper/stickynotes/sticky_note = attacking_item
	if(!sticky_note.is_unused())
		to_chat(user, SPAN_WARNING("You can only return an unused sticky note to [src]."))
		return
	if(papers >= initial(papers))
		to_chat(user, SPAN_NOTICE("[src] is already full."))
		return

	user.drop_from_inventory(sticky_note, get_turf(src))
	papers++
	to_chat(user, SPAN_NOTICE("You return [sticky_note] to [src]."))
	qdel(sticky_note)
	update_icon()

/obj/item/stickynote_pad/attack_hand(mob/user)
	if(user.a_intent == I_GRAB)
		return ..()

	var/obj/item/paper/stickynotes/paper = new paper_type(get_turf(src))
	paper.color = color
	user.put_in_hands(paper)
	to_chat(user, SPAN_NOTICE("You pull \the [paper] off \the [src]."))
	papers--
	if(papers <= 0)
		qdel(src)
		return

	update_icon()

/obj/item/stickynote_pad/persistent_objects_get_content()
	var/list/content = ..()
	content["papers"] = papers
	content["color"] = color
	content["pixel_x"] = pixel_x
	content["pixel_y"] = pixel_y
	return content

/obj/item/stickynote_pad/persistent_objects_apply_content(content, x, y, z)
	src.x = x
	src.y = y
	src.z = z
	if(isnum(content["papers"]))
		papers = clamp(content["papers"], 1, initial(papers))
	if(content["color"])
		color = content["color"]
	if(isnum(content["pixel_x"]))
		pixel_x = content["pixel_x"]
	if(isnum(content["pixel_y"]))
		pixel_y = content["pixel_y"]
	update_icon()

/obj/item/stickynote_pad/random/Initialize()
	. = ..()
	color = pick(COLOR_YELLOW_GRAY , COLOR_GREEN_GRAY, COLOR_BLUE_GRAY , COLOR_ORANGE, COLOR_PALE_PINK)


/*#############################################
			FLUFF PAPERS SUBTYPE
#############################################*/

/**
 * # Fluff papers
 *
 * Fluff papers that you can map in, used in mapping
 *
 * You **have** to create a subtype for the map you're using it in, and have the info/name variables set in code, **not in map** ie:
 *
 * ```
 * /obj/item/paper/fluff/<mapname>/(<paper_name>(/)?)+
 * ```
 *
 * This subtype will take care of updating the free space on the paper on initialization, and can be written in different languages
 */
ABSTRACT_TYPE(/obj/item/paper/fluff)
	/// The language to translate the paper into, one of the `LANGUAGE_*` in `code\__DEFINES\species_languages.dm`
	var/language

/obj/item/paper/fluff/Initialize(mapload, text, title)
	. = ..()

	if(src.language)
		var/datum/language/L = GLOB.all_languages[src.language]
		if(istype(L) && L.written_style) //Don't want to try and write in Hivenet or something
			var/key = L.key
			var/languagetext = "\[lang=[key]]"
			languagetext += "[info]\[/lang]"
			src.info = parsepencode(languagetext)
			update_icon()

	update_space(src.info)

/// Used in the bunker on the SCCV Horizon.
/obj/item/paper/fluff/bunker
	name = "bunker evacuation route instructions"
	desc = "A paper. It has evacuation route instructions printed on it."
	info = "<font face=\"Verdana\"><center>SCCV Horizon Command Bunker<br>Evacuation Route Instructions</center><font size=\"2\"><ol><li>Put on the emergency \
		welding goggles.</li><li>Grasp the emergency welding tool firmly in your hands, turn it on, and start cutting a hole in the floor.</li><li>Wait for \
		the newly created hole to cool.<li>Use the emergency crowbar to pry away the metal.</li><li>Deploy the emergency ladder.</li><li>Dispose of the used \
		equipment, if necessary.</li></ol></font></font>"

/// Used in the bridge on the SCCV Horizon
/obj/item/paper/fluff/bridge
	name = "bridge evacuation route instructions"
	desc = "A paper. It has evacuation route instructions printed on it."
	info = "<font face=\"Verdana\"><center>SCCV Horizon Command <br>Evacuation Route Instructions</center><font size=\"2\"><ol><li>Put on the emergency \
		welding goggles.</li><li>Grasp the emergency welding tool firmly in your hands, turn it on, and start cutting a hole in the floor.</li><li>Wait for \
		the newly created hole to cool.<li>Use the emergency crowbar to pry away the metal.</li><li>Deploy the emergency ladder.</li><li>Dispose of the used \
		equipment, if necessary.</li></ol></font></font>"

/// Used on the IAC ship, meant for distribution.
/obj/item/paper/fluff/iac
	name = "interstellar aid corps info pamphlet"
	desc = "A paper. It has an IAC logo stamped right on front of it."
	info = "<font face=\"Verdana\"><center><b>The Interstellar Aid Corps Needs YOUR Help!</b></center><br>With the crisis in the Wildlands still affecting billions \
	of people, now more than ever the IAC needs your help to provide relief to those worst affected by Phoron shortages, Warlord attacks, and even a lack of \
	basic necessities, such as food and water.<br>The IAC and its personnel have been able to provide relief to hundreds of colonies, but this can only happen \
	with your support. As such, local IAC vessels and stations are accepting donations of non-perishable foods and water, as well as medical supplies of any type. \
	Additionally, at the behest of the IAC coordinator in your area of space, you can join for a blood drive or apply to volunteer in the IAC. <br> \
	<center><i>Remember - it's up to all of us to look after our galaxy!</i></center></font>"
