/obj/item/paper_bundle
	name = "paper bundle"
	gender = NEUTER
	icon = 'icons/obj/bureaucracy.dmi'
	icon_state = "paper"
	item_state = "paper"
	throwforce = 0
	w_class = WEIGHT_CLASS_SMALL
	throw_range = 2
	throw_speed = 1
	layer = ABOVE_OBJ_LAYER
	attack_verb = list("bapped")

	/// current page
	var/page = 1

	/// Ordered list of pages as they are to be displayed. Can be different order than src.contents.
	var/list/pages = list()

	/// How many sheet
	var/amount = 0
	/// Stable ID of the filing cabinet whose long-term storage contains this bundle.
	var/tmp/persistent_filing_cabinet_id

	drop_sound = 'sound/items/drop/paper.ogg'
	pickup_sound = 'sound/items/pickup/paper.ogg'

/obj/item/paper_bundle/Initialize(mapload)
	var/obj/item/paper/paper_type = /obj/item/paper
	persistent_objects_expiration_time_days = initial(paper_type.persistent_objects_expiration_time_days)
	return ..()

/obj/item/paper_bundle/Destroy()
	pages.Cut()
	pages = null
	return ..()

/obj/item/paper_bundle/get_persistence_hint()
	return persistence_hint("Bundles containing supported nonblank paperwork can be saved between rounds in a filing cabinet's Long-Term storage aboard the SCCV Horizon. Only supported paperwork is preserved. Removing the bundle from Long-Term storage cancels persistence.")

/obj/item/paper_bundle/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Both papers and photos can be added to a paper bundle."

/obj/item/paper_bundle/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(is_adjacent)
		src.show_content(user)
	else
		. += SPAN_NOTICE("It is too far away to read.")

/obj/item/paper_bundle/attackby(obj/item/attacking_item, mob/user)
	..()
	if (istype(attacking_item, /obj/item/paper/carbon))
		var/obj/item/paper/carbon/C = attacking_item
		if (!C.iscopy && !C.copied)
			to_chat(user, SPAN_NOTICE("Take off the carbon copy first."))
			add_fingerprint(user)
			return
	// adding sheets
	if(istype(attacking_item, /obj/item/paper) || istype(attacking_item, /obj/item/photo))
		insert_sheet_at(user, pages.len+1, attacking_item)
		amount++
		attack_self(usr) //Update the browsed page.

	// burning
	else if(istype(attacking_item, /obj/item/flame))
		burnpaper(attacking_item, user)

	// merging bundles
	else if(istype(attacking_item, /obj/item/paper_bundle))
		for(var/obj/O in attacking_item)
			O.forceMove(src)
			O.add_fingerprint(usr)
			pages.Add(O)
			amount++

		to_chat(user, SPAN_NOTICE("You add \the [attacking_item.name] to [(src.name == "paper bundle") ? "the paper bundle" : src.name]."))
		attack_self(usr) //Update the browsed page.
		qdel(attacking_item)
	else
		if(istype(attacking_item, /obj/item/tape_roll))
			return 0
		// if(istype(attacking_item, /obj/item/pen))
			// usr << browse("", "window=[name]") // TODO: actually does nothing, either fix it so you can write directly to the bundle screen or actually prevent the window from opening until you're done
		var/obj/P = pages[page]
		P.attackby(attacking_item, user)

	update_icon()
	add_fingerprint(usr)
	return

/obj/item/paper_bundle/proc/insert_sheet_at(mob/user, var/index, obj/item/sheet)
	if(!is_type_in_list(sheet, list(/obj/item/paper, /obj/item/photo)))
		return
	to_chat(user, SPAN_NOTICE("You stick \the [sheet] to \the [src]."))
	if(istype(sheet, /obj/item/paper))
		var/obj/item/paper/paper = sheet
		paper.persistent_filing_cabinet_id = null
		SSpersistence.objectsDeregisterTrack(paper)

	user.drop_from_inventory(sheet,src)

	pages.Insert(index, sheet)

	if(index <= page)
		page++

/obj/item/paper_bundle/proc/burnpaper(obj/item/flame/P, mob/user)
	var/class = "warning"

	if(P.lit && !user.restrained())
		if(istype(P, /obj/item/flame/lighter/zippo))
			class = "rose>"

		user.visible_message("<span class='[class]'>[visual_actor(user)] holds \the [P] up to \the [src], it looks like [user.get_pronoun("he")]'s trying to burn it!</span>", \
		"<span class='[class]'>You hold \the [P] up to \the [src], burning it slowly.</span>")

		spawn(20)
			if(get_dist(src, user) < 2 && user.get_active_hand() == P && P.lit)
				user.visible_message("<span class='[class]'>[visual_actor(user)] burns right through \the [src], turning it to ash. It flutters through the air before settling on the floor in a heap.</span>", \
				"<span class='[class]'>You burn right through \the [src], turning it to ash. It flutters through the air before settling on the floor in a heap.</span>")
				new /obj/effect/decal/cleanable/ash(src.loc)
				qdel(src)

			else
				to_chat(user, SPAN_WARNING("You must hold \the [P] steady to burn \the [src]."))

/obj/item/paper_bundle/proc/show_content(mob/user as mob)
	var/dat
	var/obj/item/W = pages[page]

	// first
	if(page == 1)
		dat+= "<DIV STYLE='float:left; text-align:left; width:33.33333%'>Front</DIV>"
		dat+= "<DIV STYLE='float:left; text-align:center; width:33.33333%'><A href='byond://?src=[REF(src)];remove=1'>Remove [(istype(W, /obj/item/paper)) ? "paper" : "photo"]</A></DIV>"
		dat+= "<DIV STYLE='float:left; text-align:right; width:33.33333%'><A href='byond://?src=[REF(src)];next_page=1'>Next Page</A></DIV><BR><HR>"
	// last
	else if(page == pages.len)
		dat+= "<DIV STYLE='float:left; text-align:left; width:33.33333%'><A href='byond://?src=[REF(src)];prev_page=1'>Previous Page</A></DIV>"
		dat+= "<DIV STYLE='float:left; text-align:center; width:33.33333%'><A href='byond://?src=[REF(src)];remove=1'>Remove [(istype(W, /obj/item/paper)) ? "paper" : "photo"]</A></DIV>"
		dat+= "<DIV STYLE='float:left; text-align:right; width:33.33333%'>Back</DIV><BR><HR>"
	// middle pages
	else
		dat+= "<DIV STYLE='float:left; text-align:left; width:33.33333%'><A href='byond://?src=[REF(src)];prev_page=1'>Previous Page</A></DIV>"
		dat+= "<DIV STYLE='float:left; text-align:center; width:33.33333%'><A href='byond://?src=[REF(src)];remove=1'>Remove [(istype(W, /obj/item/paper)) ? "paper" : "photo"]</A></DIV>"
		dat+= "<DIV STYLE='float:left; text-align:right; width:33.33333%'><A href='byond://?src=[REF(src)];next_page=1'>Next Page</A></DIV><BR><HR>"

	if(istype(pages[page], /obj/item/paper))
		var/obj/item/paper/P = W
		dat += P.get_content(user, P.can_read(user))

		var/datum/browser/paper_win
		if(istype(pages[page], /obj/item/paper/business_card))
			paper_win = new(user, name, null, 525, 300, null, TRUE)
		else
			paper_win = new(user, name, null, 450, 500, null, TRUE)
		paper_win.set_content(dat)
		paper_win.add_stylesheet("paper_languages", 'html/browser/paper_languages.css')
		paper_win.open()

	else if(istype(pages[page], /obj/item/photo))
		var/obj/item/photo/P = W
		send_rsc(user, P.img, "tmp_photo.png")

		dat += "<html><head><title>[P.name]</title></head>" \
		+ "<body style='overflow:hidden'>" \
		+ "<div> <img src='tmp_photo.png' width = '180'" \
		+ "[P.scribble ? "<div> Written on the back:<br><i>[P.scribble]</i>" : null]" \
		+ "</body></html>"

		show_browser(user, HTML_SKELETON(dat), "window=[name]")

/obj/item/paper_bundle/attack_self(mob/user as mob)
	src.show_content(user)
	add_fingerprint(usr)
	update_icon()
	return

/obj/item/paper_bundle/proc/gripper_check(var/mob/user)
	var/obj/item/gripper/paperwork/PW = user.get_active_hand()
	if(istype(PW))
		if(loc == PW || (istype(loc, /obj/item/folder) && (loc.loc == PW)))
			return TRUE
	return FALSE

/obj/item/paper_bundle/proc/hand_check(var/mob/user)
	if(loc == user)
		return TRUE
	var/obj/item/folder/F = loc
	if(istype(F) && F.loc_check(user))
		return TRUE

/obj/item/paper_bundle/Topic(href, href_list)
	..()

	var/in_hand = FALSE
	if(isrobot(usr))
		in_hand = gripper_check(usr)
	else
		in_hand = hand_check(usr)

	if(!in_hand)
		to_chat(usr, SPAN_WARNING("You need to hold it in hands!"))
		return

	usr.set_machine(src)

	if(href_list["next_page"])
		if(page != length(pages))
			var/obj/P = pages[page]
			page++
			var/obj/A = pages[page]
			playsound(src.loc, SFX_PAGE_TURN, 50, 1)
			if(A.type != P.type)
				show_browser(usr, null, "window=[name]")
	if(href_list["prev_page"])
		if(page > 1)
			var/obj/P = pages[page]
			page--
			var/obj/A = pages[page]
			playsound(src.loc, SFX_PAGE_TURN, 50, 1)
			if(A.type != P.type)
				show_browser(usr, null, "window=[name]")
	if(href_list["remove"])
		var/obj/item/W = pages[page]
		usr.put_in_hands(W)
		pages.Remove(pages[page])

		to_chat(usr, SPAN_NOTICE("You remove the [W.name] from the bundle."))


		if(pages.len <= 1)
			var/obj/item/paper/P = src.pages[1]
			if(istype(loc, /obj/item/gripper)) //Hacky but without it there's a ghost icon with grippers and it all spills on the floor.
				var/obj/item/gripper/G = loc
				G.drop(get_turf(src), usr, FALSE)
				G.grip_item(P, usr, FALSE)
			else
				usr.put_in_hands(P)
			usr.unset_machine(src)
			show_browser(usr, null, "window=[name]")
			qdel(src)
			return

		if(page > pages.len)
			page = pages.len

		update_icon()

	var/atom/surface_atom = recursive_loc_turf_check(src, 3, usr)
	if(surface_atom == usr || surface_atom.Adjacent(usr))
		attack_self(usr)

/obj/item/paper_bundle/verb/rename()
	set name = "Rename bundle"
	set category = "Object"
	set src in usr

	if(use_check_and_message(usr, USE_ALLOW_NON_ADJACENT))
		return

	var/n_name = sanitizeSafe(input(usr, "What would you like to label the bundle?", "Bundle Labelling", null)  as text, MAX_NAME_LEN)

	if(use_check_and_message(usr, USE_ALLOW_NON_ADJACENT))
		return

	var/mob/M = recursive_loc_turf_check(src, 3, usr)
	if(M == usr)
		if(n_name)
			name = "[initial(name)] ([n_name])"
		else
			name = initial(name)
		add_fingerprint(usr)


/obj/item/paper_bundle/verb/remove_all()
	set name = "Loose bundle"
	set category = "Object"
	set src in usr

	to_chat(usr, SPAN_NOTICE("You loosen the bundle."))
	for(var/obj/O in src)
		O.forceMove(usr.loc)
		O.reset_plane_and_layer()
		O.add_fingerprint(usr)
	qdel(src)
	return


/obj/item/paper_bundle/update_icon()
	var/obj/item/paper/P = pages[1]
	icon_state = P.icon_state
	CopyOverlays(P, TRUE)
	underlays = 0
	var/i = 0
	var/photo
	for(var/obj/O in src)
		if(istype(O, /obj/item/paper))
			var/image/img = image('icons/obj/bureaucracy.dmi', O.icon_state)
			img.pixel_x -= min(1*i, 2)
			// On SIDE_MAP, pixel_y would sort the lower sheets in front of the clip.
			img.pixel_z = -min(i, 2)
			pixel_x = min(0.5*i, 1)
			pixel_y = min(  1*i, 2)
			underlays += img
			i++
		else if(istype(O, /obj/item/photo))
			var/obj/item/photo/Ph = O
			photo = 1
			AddOverlays(Ph.tiny)
	if(i>1)
		desc = "[i] papers clipped to each other."
	else
		desc = "A single sheet of paper."
	if(photo)
		desc += "\nThere is a photo attached to it."
	AddOverlays("clip")

/// Whether this bundle contains anything which cannot safely be serialized as paperwork.
/obj/item/paper_bundle/proc/has_unsupported_persistent_content()
	for(var/obj/item/item as anything in pages)
		if(!istype(item, /obj/item/paper))
			return TRUE
	return FALSE

/// Whether this bundle contains at least one nonblank paper and can enter long-term storage.
/obj/item/paper_bundle/can_persist_in_filing_cabinet()
	if(has_unsupported_persistent_content())
		return FALSE
	for(var/obj/item/paper/paper as anything in pages)
		if(!paper.is_blank())
			return TRUE
	return FALSE

/// Serializes the bundle and its ordered nonblank pages.
/obj/item/paper_bundle/proc/get_persistent_document_content()
	var/list/content = list(
		"name" = name,
		"color" = color,
		"filing_cabinet_id" = persistent_filing_cabinet_id,
		"page" = page
	)
	var/list/saved_pages = list()
	for(var/obj/item/paper/paper as anything in pages)
		var/list/paper_data = paper.get_persistent_document_data()
		if(paper_data)
			saved_pages += list(paper_data)
	content["pages"] = saved_pages
	return content

/// Applies bundle data without assigning a world location, allowing bundles to be nested in folders.
/obj/item/paper_bundle/proc/apply_persistent_document_content(list/content)
	if(!islist(content))
		return
	for(var/obj/item/item in src)
		qdel(item)
	pages.Cut()

	if(istext(content["name"]))
		name = content["name"]
	color = content["color"]
	persistent_filing_cabinet_id = content["filing_cabinet_id"]
	for(var/list/paper_data as anything in content["pages"])
		var/obj/item/paper/paper = restore_persistent_document_paper(paper_data, src)
		if(paper)
			pages += paper
	amount = length(pages)
	page = amount ? clamp(content["page"], 1, amount) : 1
	if(amount)
		update_icon()

/obj/item/paper_bundle/persistent_objects_get_content()
	return get_persistent_document_content()

/obj/item/paper_bundle/persistent_objects_apply_content(content, x, y, z)
	apply_persistent_document_content(content)
	src.x = x
	src.y = y
	src.z = z
