/obj/structure/machinery/photocopier
	name = "photocopier"
	icon = 'icons/obj/library.dmi'
	icon_state = "photocopier"
	anchored = 1
	density = 1
	surface_height = 8
	idle_power_usage = 30
	active_power_usage = 200
	power_channel = AREA_USAGE_EQUIP
	maxhealth = OBJECT_HEALTH_VERY_LOW
	armor = list(MELEE = ARMOR_MELEE_SMALL, BULLET = ARMOR_BALLISTIC_MINOR)

	/// Item to copy.
	var/obj/item/copy_item
	/// How much toner is left.
	var/toner = 30
	/// Maximum amount of toner that can be stored at once.
	var/max_toner = 30
	/// How many copies can be copied at once.
	var/max_copies = 10
	/// How many copies will be printed with one click of the 'copy' button.
	var/num_copies = 1
	/// Item insert animation.
	var/insert_anim = "photocopier_scan"
	/// Print animation.
	var/print_animation = "photocopier_print"
	/// Whether this photocopier's toner level persists when initially mapped onto the Horizon.
	var/persistent_toner = TRUE
	/// Original map identity used to persist toner without persisting the photocopier itself.
	var/tmp/toner_persistence_id

/datum/persistent_photocopier_toner
	/// The initially mapped photocopier. Its current location is deliberately irrelevant.
	var/obj/structure/machinery/photocopier/copier

/** Returns current toner, or null when the photocopier no longer exists so its prior generic is left untouched. */
/datum/persistent_photocopier_toner/proc/get_final_toner()
	if(QDELETED(copier))
		return
	return list("toner" = copier.toner)

/singleton/persistent_type/generic/photocopier_toner
	/// Persistent photocopiers present on the Horizon, keyed by their generic attribute.
	var/list/photocopier_register = list()
	/// Whether initialization completed successfully. Prevents a failed load from overwriting saved toner.
	var/toner_initialized = FALSE

/** Loads saved toner into photocopiers mapped onto the Horizon. */
/singleton/persistent_type/generic/photocopier_toner/initialization_hook()
	photocopier_register = list()
	toner_initialized = FALSE
	if(!SSpersistence.map_supports_persistence)
		return

	for(var/obj/structure/machinery/photocopier/copier in world)
		CHECK_TICK
		var/turf/copier_turf = get_turf(copier)
		if(!copier_turf || !is_station_level(copier_turf.z) || !copier.persistent_toner)
			continue

		var/toner_persistence_id = "[copier.type]-[copier_turf.x]-[copier_turf.y]-[copier_turf.z]"
		copier.toner_persistence_id = toner_persistence_id
		var/datum/persistent_photocopier_toner/toner_record = new
		toner_record.copier = copier
		if(photocopier_register[toner_persistence_id])
			log_subsystem_persistence_error("Duplicate persistent photocopier toner attribute '[toner_persistence_id]' at [copier_turf].")
			continue
		photocopier_register[toner_persistence_id] = toner_record

	var/list/saved_attributes = SSpersistence.genericGetAllAttributesForType(/singleton/persistent_type/generic/photocopier_toner)
	for(var/toner_persistence_id in saved_attributes)
		CHECK_TICK
		if(!length(toner_persistence_id))
			continue
		var/datum/persistent_photocopier_toner/toner_record = photocopier_register[toner_persistence_id]
		if(!toner_record)
			continue
		var/datum/persistent_generic/saved_generic = SSpersistence.genericLoad(/singleton/persistent_type/generic/photocopier_toner, toner_persistence_id, skip_caching = TRUE)
		var/list/saved_toner = saved_generic?.content
		var/saved_level = saved_toner?["toner"]
		if(isnum(saved_level))
			toner_record.copier.toner = clamp(saved_level, 0, toner_record.copier.max_toner)
	toner_initialized = TRUE

/** Saves toner for the initially mapped photocopiers without considering their current locations. */
/singleton/persistent_type/generic/photocopier_toner/finalization_hook()
	if(!toner_initialized)
		return

	for(var/toner_persistence_id in photocopier_register)
		CHECK_TICK
		var/datum/persistent_photocopier_toner/toner_record = photocopier_register[toner_persistence_id]
		var/list/toner_content = toner_record.get_final_toner()
		if(islist(toner_content))
			SSpersistence.genericSave(/singleton/persistent_type/generic/photocopier_toner, toner_content, toner_persistence_id)

/obj/structure/machinery/photocopier/attack_ai(mob/user as mob)
	if(!ai_can_interact(user))
		return
	return attack_hand(user)

/obj/structure/machinery/photocopier/ui_data(mob/user)
	var/list/data = list()
	data["toner"] = toner
	data["max_toner"] = max_toner
	data["max_copies"] = max_copies
	data["gotitem"] = !!copy_item
	data["is_silicon"] = issilicon(user)
	data["num_copies"] = num_copies
	return data

/obj/structure/machinery/photocopier/attack_hand(mob/user)
	user.set_machine(src)
	ui_interact(user)

/obj/structure/machinery/photocopier/ui_interact(mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Photocopier", "Nanocopier", 300, 300)
		ui.open()

/obj/structure/machinery/photocopier/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("copy")
			if(stat & (BROKEN|NOPOWER))
				return

			for(var/i = 0, i < num_copies, i++)
				if(toner <= 0)
					break

				var/c_type = copy_type(src, copy_item, toner, user = ishuman(usr) ? usr : null)

				if(!c_type) // if there's something that can't be copied
					break

				use_power_oneoff(active_power_usage)
			return TRUE

		if("remove")
			if(copy_item)
				copy_item.forceMove(usr.loc)
				usr.put_in_hands(copy_item)
				to_chat(usr, SPAN_NOTICE("You take \the [copy_item] out of \the [src]."))
				copy_item = null
				return TRUE

		if("aipic")
			if(!istype(usr,/mob/living/silicon)) return
			if(stat & (BROKEN|NOPOWER)) return

			if(toner >= 5)
				var/mob/living/silicon/tempAI = usr
				var/obj/item/camera/siliconcam/camera = tempAI.ai_camera

				if(!camera)
					return
				var/obj/item/photo/selection = camera.selectpicture()
				if (!selection)
					return

				var/obj/item/photo/p = photocopy(src, selection)
				if (p.desc == "")
					p.desc += "Copied by [tempAI.name]"
				else
					p.desc += " - Copied by [tempAI.name]"
				sleep(15)
				return TRUE

		if("set_copies")
			num_copies = clamp(text2num(params["num_copies"]), 1, max_copies)
			return TRUE

/obj/structure/machinery/photocopier/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/paper) || istype(attacking_item, /obj/item/photo) || istype(attacking_item, /obj/item/paper_bundle))
		if(!copy_item)
			user.drop_from_inventory(attacking_item,src)
			copy_item = attacking_item
			to_chat(user, SPAN_NOTICE("You insert \the [attacking_item] into \the [src]."))
			flick(insert_anim, src)
			playsound(loc, 'sound/items/bureaucracy/scan.ogg', 75, 1)
			SStgui.update_uis(src)
		else
			to_chat(user, SPAN_NOTICE("There is already something in \the [src]."))
	else if(istype(attacking_item, /obj/item/toner))
		if(toner <= 10) //allow replacing when low toner is affecting the print darkness
			to_chat(user, SPAN_NOTICE("You insert \the [attacking_item] into \the [src]."))
			flick("photocopier_toner", src)
			playsound(loc, SFX_SWITCH, 50, 1)
			var/obj/item/toner/T = attacking_item
			toner = min(toner + T.toner_amount, max_toner)
			user.drop_from_inventory(attacking_item, get_turf(src))
			qdel(attacking_item)
			SStgui.update_uis(src)
		else
			to_chat(user, SPAN_NOTICE("This cartridge is not yet ready for replacement! Use up the rest of the toner."))
			flick("photocopier_notoner", src)
			playsound(loc, 'sound/machines/buzz-two.ogg', 75, 1)
	else if(attacking_item.tool_behaviour == TOOL_WRENCH)
		attacking_item.play_tool_sound(get_turf(src), 50)
		anchored = !anchored
		to_chat(user, SPAN_NOTICE("You [anchored ? "wrench" : "unwrench"] \the [src]."))
	return ..()

/proc/copy_type(var/obj/structure/machinery/target, var/c_item, var/toner, var/do_print = TRUE, var/mob/user) // helper proc to reduce ctrl+c ctrl+v
	if (istype(c_item, /obj/item/paper))
		var/obj/item/paper/C = copy(target, c_item, do_print, do_print, 1 SECOND, toner, user)
		sleep(20)
		return C
	else if (istype(c_item, /obj/item/photo))
		var/obj/item/photo/P = photocopy(target, c_item, toner)
		sleep(20)
		return P
	else if (istype(c_item, /obj/item/paper_bundle))
		var/obj/item/paper_bundle/B = bundlecopy(target, c_item, TRUE, toner)
		if (!B)
			return FALSE
		sleep(15 * length(B.pages))
		return B
	else
		to_chat(usr, SPAN_WARNING("\The [c_item] can't be copied by \the [target]."))
		return FALSE

/obj/structure/machinery/photocopier/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
		if(2.0)
			if(prob(50))
				qdel(src)
			else
				if(toner > 0)
					new /obj/effect/decal/cleanable/blood/oil(get_turf(src))
					toner = 0
		else
			if(prob(50))
				if(toner > 0)
					new /obj/effect/decal/cleanable/blood/oil(get_turf(src))
					toner = 0
	return

/proc/copy(var/obj/structure/machinery/target, var/obj/item/paper/copy, var/print = TRUE, var/use_sound = TRUE, var/delay = 10, var/toner, mob/user) // note: var/delay is the delay from copy to print, it should be less than the sleep in copy_type()
	var/obj/item/paper/c = new copy.type(target)
	var/info
	var/pname
	if (toner > 10)	//lots of toner, make it dark
		info = "<font color = #101010>"
	else			//no toner? shitty copies for you!
		info = "<font color = #808080>"
	var/copied = html_decode(copy.info)
	copied = replacetext(copied, "<font face=\"[c.deffont]\" color=", "<font face=\"[c.deffont]\" nocolor=")	//state of the art techniques in action
	copied = replacetext(copied, "<font face=\"[c.crayonfont]\" color=", "<font face=\"[c.crayonfont]\" nocolor=")	//This basically just breaks the existing color tag, which we need to do because the innermost tag takes priority.
	info += copied
	info += "</font>"//</font>
	pname = copy.name // -- Doohl
	c.desc = copy.desc
	if(istype(copy, /obj/item/paper/business_card))
		c.color = copy.color
	else
		c.color = "#f0f0f0"
	c.fields = copy.fields
	c.stamps = copy.stamps
	c.stamped = copy.stamped
	c.ico = copy.ico
	c.offset_x = copy.offset_x
	c.offset_y = copy.offset_y
	var/list/temp_overlays = copy.overlays       //Iterates through stamps
	var/image/img                                //and puts a matching
	for (var/j = 1, j <= min(length(temp_overlays), length(copy.ico)), j++) //gray overlay onto the copy
		if (findtext(copy.ico[j], "cap") || findtext(copy.ico[j], "cent"))
			img = image('icons/obj/bureaucracy.dmi', "paper_stamp-circle")
		else if (findtext(copy.ico[j], "deny"))
			img = image('icons/obj/bureaucracy.dmi', "paper_stamp-x")
		else
			img = image('icons/obj/bureaucracy.dmi', "paper_stamp-dots")
		img.pixel_x = copy.offset_x[j]
		img.pixel_y = copy.offset_y[j]
		c.AddOverlays(img)

	if(!toner)
		target.visible_message(SPAN_NOTICE("A red light on \the [target] flashes, indicating that it is out of toner."), visible_message_flags = LOCAL_MESSAGE)
		if(target.type == /obj/structure/machinery/photocopier)
			flick("photocopier_notoner", target)
		playsound(target.loc, 'sound/machines/buzz-two.ogg', 75, 1)
		return

	c.set_content_unsafe(pname, info)
	if (print)
		if(istype(target, /obj/structure/machinery/photocopier))
			var/obj/structure/machinery/photocopier/T = target
			flick(T.print_animation, target)
			--T.toner
		target.print(c, use_sound, 'sound/items/bureaucracy/print.ogg', delay, user = user)
	return c

/proc/photocopy(var/obj/structure/machinery/target, var/obj/item/photo/photocopy, var/toner)
	var/obj/item/photo/p = photocopy.copy()
	p.forceMove(target.loc)

	var/icon/I = icon(photocopy.icon, photocopy.icon_state)
	if(toner > 10)	//plenty of toner, go straight greyscale
		I.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(0,0,0))		//I'm not sure how expensive this is, but given the many limitations of photocopying, it shouldn't be an issue.
		p.img.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(0,0,0))
		p.tiny.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(0,0,0))
	else			//not much toner left, lighten the photo
		I.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(100,100,100))
		p.img.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(100,100,100))
		p.tiny.MapColors(rgb(77,77,77), rgb(150,150,150), rgb(28,28,28), rgb(100,100,100))
	p.icon = I
	toner -= 5	//photos use a lot of ink!
	if(toner < 0)
		toner = 0
		target.visible_message(SPAN_NOTICE("A red light on \the [target] flashes, indicating that it is out of toner."), visible_message_flags = LOCAL_MESSAGE)
		if(target.type == /obj/structure/machinery/photocopier)
			flick("photocopier_notoner", target)
		playsound(target.loc, 'sound/machines/buzz-two.ogg', 75, 1)
	if(target.type == /obj/structure/machinery/photocopier)
		var/obj/structure/machinery/photocopier/T = target
		T.toner -= 5
		flick("photocopier_print", target)
		playsound(target.loc, 'sound/items/bureaucracy/print.ogg', 75, 1)
	return p

//If need_toner is 0, the copies will still be lightened when low on toner, however it will not be prevented from printing. TODO: Implement print queues for fax machines and get rid of need_toner
/proc/bundlecopy(var/obj/structure/machinery/target, var/obj/item/paper_bundle/bundle, var/need_toner = TRUE, var/toner, var/do_print = TRUE)
	var/obj/item/paper_bundle/p = new /obj/item/paper_bundle(target)
	for(var/obj/item/W in bundle.pages)
		if(toner <= 0 && need_toner)
			toner = 0
			target.visible_message(SPAN_NOTICE("A red light on \the [target] flashes, indicating that it is out of toner."), visible_message_flags = LOCAL_MESSAGE)
			if(target.type == /obj/structure/machinery/photocopier)
				var/obj/structure/machinery/photocopier/T = target
				flick("photocopier_notoner", target)
				--T.toner
			playsound(target.loc, 'sound/machines/buzz-two.ogg', 75, 1)
			break


		W = copy_type(target, W, need_toner ? toner : 15, do_print)
		if (!W)
			continue
		W.forceMove(p)
		p.pages += W

	p.forceMove(target.loc)
	p.update_icon()
	p.icon_state = "paper_words"
	p.name = bundle.name
	p.pixel_y = rand(-8, 8)
	p.pixel_x = rand(-9, 9)
	return p

/obj/item/toner
	name = "toner cartridge"
	desc = "A high-definition toner for colour photocopying and printer machines. Good thing it's a business expense."
	icon = 'icons/obj/item/toner.dmi'
	icon_state = "tonercartridge"
	var/toner_amount = 30

/obj/item/toner/Initialize(mapload)
	. = ..()
	SSpersistence.objectsRegisterTrack(src)

/obj/item/toner/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	var/persistence_duration = "[persistent_objects_expiration_time_days] day[(persistent_objects_expiration_time_days != 1) ? "s" : ""]"
	var/persistence_label = "<i class='fa-solid [FA_ICON_CALENDAR_DAYS]'></i> [persistence_duration]"
	. += SPAN_TOOLTIP("This is a persistence mechanic. This cartridge and its remaining toner remain available between rounds while aboard the SCCV Horizon and expire after [persistence_duration].", persistence_label)

/obj/item/toner/persistent_objects_get_content()
	var/list/content = ..()
	content["toner_amount"] = toner_amount
	content["pixel_x"] = pixel_x
	content["pixel_y"] = pixel_y
	return content

/obj/item/toner/persistent_objects_apply_content(content, x, y, z)
	src.x = x
	src.y = y
	src.z = z
	if(isnum(content["toner_amount"]))
		toner_amount = clamp(content["toner_amount"], 0, initial(toner_amount))
	if(isnum(content["pixel_x"]))
		pixel_x = content["pixel_x"]
	if(isnum(content["pixel_y"]))
		pixel_y = content["pixel_y"]
