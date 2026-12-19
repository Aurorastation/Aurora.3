/obj/item/clothing/proc/can_attach_accessory(obj/item/clothing/accessory/A)
	if(valid_accessory_slots && istype(A) && (A.slot in valid_accessory_slots))
		.=1
	else
		return 0
	if(LAZYLEN(accessories))
		var/matching_type_count = 0
		for(var/obj/item/clothing/accessory/AC in accessories)
			// Compare exact types so variants and subtypes retain their own limits.
			if(AC.type == A.type)
				matching_type_count++
				if(matching_type_count >= 2)
					return 0
			if(restricted_accessory_slots && (A.slot in restricted_accessory_slots) && AC.slot == A.slot)
				return 0

/obj/item/clothing/proc/can_attach_radio(obj/item/radio/headset/wrist/clip/radio)
	return istype(radio) && !radio.attached_clothing && (ACCESSORY_SLOT_RADIO in valid_accessory_slots) && !attached_radio

/obj/item/clothing/proc/attach_radio(mob/user, obj/item/radio/headset/wrist/clip/radio)
	if(!can_attach_radio(radio))
		return FALSE

	attached_radio = radio
	radio.attached_clothing = src
	radio.forceMove(src)
	radio.possibly_deactivate_in_loc()
	verbs |= /obj/item/clothing/proc/remove_attached_radio_verb
	verbs |= /obj/item/clothing/proc/configure_attached_radio_verb
	verbs |= /obj/item/clothing/proc/flip_attached_radio_verb
	update_clothing_icon()
	if(user)
		to_chat(user, SPAN_NOTICE("You attach \the [radio] to \the [src]."))
		radio.add_fingerprint(user)
	return TRUE

/obj/item/clothing/proc/remove_attached_radio(mob/user)
	if(!attached_radio)
		return FALSE

	var/obj/item/radio/headset/wrist/clip/radio = attached_radio
	attached_radio = null
	radio.attached_clothing = null
	verbs -= /obj/item/clothing/proc/remove_attached_radio_verb
	verbs -= /obj/item/clothing/proc/configure_attached_radio_verb
	verbs -= /obj/item/clothing/proc/flip_attached_radio_verb
	update_clothing_icon()
	if(user)
		user.put_in_hands(radio)
		to_chat(user, SPAN_NOTICE("You remove \the [radio] from \the [src]."))
		radio.add_fingerprint(user)
	else
		radio.forceMove(get_turf(src))
	radio.possibly_deactivate_in_loc()
	return TRUE

/obj/item/clothing/proc/remove_attached_radio_verb()
	set name = "Remove Clip-on Radio"
	set category = "Object.Equipped"
	set src in usr

	if(use_check_and_message(usr))
		return
	remove_attached_radio(usr)

/obj/item/clothing/proc/configure_attached_radio_verb()
	set name = "Configure Clip-on Radio"
	set category = "Object.Equipped"
	set src in usr

	if(use_check_and_message(usr) || !attached_radio)
		return
	attached_radio.interact(usr)

/obj/item/clothing/proc/flip_attached_radio_verb()
	set name = "Flip Clip-on Radio"
	set category = "Object.Equipped"
	set src in usr

	if(use_check_and_message(usr) || !attached_radio)
		return
	attached_radio.flip_attached_side(usr)

/obj/item/clothing/attackby(obj/item/attacking_item, mob/user)
	if(damaged_clothes != CLOTHING_PRISTINE && get_repair_maxhealth())
		var/can_repair = FALSE
		if(istype(attacking_item, /obj/item/stack/material))
			var/repair_material = material?.stack_type ? material.type : MATERIAL_CLOTH
			var/singleton/material/stack_material = attacking_item.get_material()
			can_repair = stack_material?.type == repair_material
		else if(istype(attacking_item, /obj/item/paper))
			var/singleton/material/paper_material = attacking_item.get_material()
			var/singleton/material/garment_material = material ? material : SSmaterials.get_material_by_id(default_material, FALSE)
			can_repair = paper_material?.type == MATERIAL_PAPER && garment_material?.type == MATERIAL_PAPER
		if(can_repair)
			if(damaged_clothes == CLOTHING_SHREDDED)
				INVOKE_ASYNC(src, PROC_REF(repair_shredded_clothing), attacking_item, user)
			else
				mend_clothing(attacking_item, user, 1)
			return TRUE

	if(tearable && !material && user.a_intent == I_HURT && is_sharp(attacking_item) && !attacking_item.noslice)
		if(length(contents))
			to_chat(user, SPAN_WARNING("Empty \the [src] and remove its attachments first."))
			return TRUE
		if(!isturf(loc) && !(src in user.get_inactive_held_items()))
			to_chat(user, SPAN_WARNING("Hold \the [src] or place it on the ground first."))
			return TRUE
		INVOKE_ASYNC(src, PROC_REF(tear_into_strips), attacking_item, user)
		return TRUE

	if(istype(attacking_item, /obj/item/radio/headset/wrist/clip))
		var/obj/item/radio/headset/wrist/clip/radio = attacking_item
		if(!(ACCESSORY_SLOT_RADIO in valid_accessory_slots))
			to_chat(user, SPAN_WARNING("You cannot attach a clip-on radio to \the [src]."))
			return TRUE
		if(!can_attach_radio(radio))
			to_chat(user, SPAN_WARNING("There is already a clip-on radio attached to \the [src]."))
			return TRUE
		if(user.drop_from_inventory(radio, src))
			attach_radio(user, radio)
		return TRUE

	if(IC)
		if(attacking_item.tool_behaviour == TOOL_CROWBAR)
			IC.attackby(attacking_item, user)
			return TRUE

		if(IC.opened && (istype(attacking_item, /obj/item/integrated_circuit) || attacking_item.tool_behaviour == TOOL_WRENCH || \
				istype(attacking_item, /obj/item/integrated_electronics/wirer) || istype(attacking_item, /obj/item/integrated_electronics/debugger) || \
				attacking_item.tool_behaviour == TOOL_MULTITOOL || attacking_item.tool_behaviour == TOOL_SCREWDRIVER || istype(attacking_item, /obj/item/cell/device)))
			IC.attackby(attacking_item, user)
			return TRUE

	else if(istype(attacking_item, /obj/item/clothing/accessory))

		if(!valid_accessory_slots || !valid_accessory_slots.len)
			to_chat(user, SPAN_WARNING("You cannot attach accessories of any kind to \the [src]."))
			return TRUE

		var/obj/item/clothing/accessory/A = attacking_item
		A.before_attached(src, user)
		if(can_attach_accessory(A))
			user.drop_item()
			attach_accessory(user, A)
			return TRUE
		else
			to_chat(user, SPAN_WARNING("You cannot attach more accessories of this type to [src]."))
		return TRUE

	if(LAZYLEN(accessories))
		for(var/obj/item/clothing/accessory/A in accessories)
			A.attackby(attacking_item, user)
		return TRUE

	return ..()

/obj/item/clothing/attack_hand(var/mob/user)
	//only forward to the attached accessory if the clothing is equipped (not in a storage)
	if(LAZYLEN(accessories) && src.loc == user)
		for(var/obj/item/clothing/accessory/A in accessories)
			A.attack_hand(user)
		return
	return ..()

/obj/item/clothing/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	if(ishuman(user) || issmall(user))
		//makes sure that the clothing is equipped so that we can't drag it into our hand from miles away.
		if(!(src.loc == user))
			return

		if(!over || over == src)
			return

		var/atom/movable/screen/inventory/S = over

		if(!istype(S) || S.slot_id == src.equip_slot)
			return

		if(use_check_and_message(user))
			return

		if(!user.canUnEquip(src))
			return

		var/obj/item/clothing/C = src
		user.unEquip(C)
		user.equip_to_slot_if_possible(src, S.slot_id)
		src.add_fingerprint(user)

/obj/item/clothing/proc/check_two_ears(var/mob/user)
	// if you have to ask, it's earcode
	// var/obj/item/clothing/ears/E
	var/obj/item/clothing/ears/main_ear
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/H = user

	for(var/obj/item/clothing/ears/E in H.contents)
		H.u_equip(E)
		if(istype(E, /obj/item/clothing/ears/offear))
			qdel(E)
		else
			main_ear = E

	return main_ear


/obj/item/clothing/get_examine_text(mob/user, distance, is_adjacent, infix, suffix)
	. = ..()
	if(attached_radio)
		. += SPAN_NOTICE("<a href='byond://?src=[REF(user)];lookitem=[REF(attached_radio)]'>\A [attached_radio]</a> [attached_radio.gender == PLURAL ? "are" : "is"] clipped to it.")
	if(LAZYLEN(accessories))
		for(var/obj/item/clothing/accessory/A in accessories)
			. += SPAN_NOTICE("<a href='byond://?src=[REF(user)];lookitem=[REF(A)]'>\A [A]</a> [A.gender == PLURAL ? "are" : "is"] attached to it.")

/obj/item/clothing/proc/update_accessory_slowdown(mob/user)
	slowdown_accessory = 0
	for(var/obj/item/clothing/accessory/bling in accessories)
		slowdown_accessory += bling.slowdown
	user?.update_equipment_speed_mods()

/obj/item/clothing/proc/attach_accessory(mob/user, obj/item/clothing/accessory/A)
	LAZYADD(accessories, A)

	// sort the accessories so that they render correctly
	var/list/new_accessory_list = list()
	var/list/accessories_by_layer = list()

	for(var/i = ACCESSORY_LOWEST_LAYER, i <= ACCESSORY_HIGHEST_LAYER, i++)
		accessories_by_layer["[i]"] = list()

	for(var/obj/item/clothing/accessory/accessory as anything in accessories)
		accessories_by_layer["[accessory.accessory_layer]"] += accessory

	for(var/i = ACCESSORY_LOWEST_LAYER, i <= ACCESSORY_HIGHEST_LAYER, i++)
		var/list/layered_accessories = accessories_by_layer["[i]"]
		for(var/obj/item/clothing/accessory/accessory as anything in layered_accessories)
			new_accessory_list += accessory

	accessories = new_accessory_list

	A.on_attached(src, user)
	src.verbs |= /obj/item/clothing/proc/remove_accessory_verb

	update_clothing_icon()
	update_accessory_slowdown()
	recalculate_body_temperature_change()

/obj/item/clothing/proc/remove_accessory(mob/wearer, obj/item/clothing/accessory/A)
	if(!(A in accessories))
		return

	A.on_removed(wearer)
	LAZYREMOVE(accessories, A)
	update_clothing_icon()
	update_accessory_slowdown(wearer)
	recalculate_body_temperature_change()

/obj/item/clothing/proc/remove_accessory_verb()
	set name = "Remove Accessory"
	set category = "Object.Equipped"
	set src in usr

	remove_accessory_handler(usr, FALSE)

/obj/item/clothing/AltShiftClick(user)
	remove_accessory_handler(usr, FALSE)

/obj/item/clothing/proc/remove_accessory_handler(var/mob/living/user, var/force_radial = FALSE)
	if(!isliving(user))
		return

	if(use_check_and_message(user))
		return

	var/removable_count = LAZYLEN(accessories) + !!attached_radio
	if(!removable_count)
		return

	var/try_reopen_radial_after_removal = FALSE

	var/obj/item/selected_item
	if(force_radial || removable_count > 1)
		var/list/options = list()
		for (var/obj/item/clothing/accessory/i in accessories)
			var/image/radial_button = image(icon = i.icon, icon_state = i.icon_state)
			if(i.color)
				radial_button.color = i.color
			if(i.build_from_parts && i.worn_overlay)
				radial_button.ClearOverlays()
				radial_button.AddOverlays(overlay_image(i.icon, "[i.icon_state]_[i.worn_overlay]", flags=RESET_COLOR))
			options[i] = radial_button
		if(attached_radio)
			options[attached_radio] = image(icon = attached_radio.icon, icon_state = attached_radio.icon_state)
		selected_item = show_radial_menu(user, user, options, radius = 42, tooltips = TRUE)
		if(!selected_item)
			return
		try_reopen_radial_after_removal = TRUE
	else if(attached_radio)
		selected_item = attached_radio
	else
		selected_item = accessories[1]

	if(use_check_and_message(user))
		return

	if(selected_item == attached_radio)
		remove_attached_radio(user)
	else
		remove_accessory(user, selected_item)

	if(try_reopen_radial_after_removal)
		remove_accessory_handler(user, TRUE)
	else if(!LAZYLEN(accessories))
		verbs -= /obj/item/clothing/proc/remove_accessory_verb

/obj/item/clothing/emp_act(severity)
	. = ..()

	if(IC)
		IC.emp_act(severity)
	attached_radio?.emp_act(severity)

	if(LAZYLEN(accessories))
		for(var/obj/item/clothing/accessory/A in accessories)
			A.emp_act(severity)

/obj/item/clothing/proc/tear_into_strips(obj/item/tool, mob/user)
	var/atom/start_loc = loc
	user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] begins tearing \the [src] into strips."))
	if(!do_after(user, 5 SECONDS, src) || QDELETED(src) || loc != start_loc)
		return
	if(length(contents) || user.get_active_hand() != tool || (!isturf(loc) && !(src in user.get_inactive_held_items())))
		return
	var/singleton/material/textile = SSmaterials.get_material_by_id(default_material)
	var/stack_type = textile?.stack_type
	if(!stack_type)
		return
	new stack_type(get_turf(src), 1)
	user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] tears \the [src] into strips."))
	qdel(src)

/obj/item/clothing/proc/repair_shredded_clothing(obj/item/repair_item, mob/user)
	if(damaged_clothes != CLOTHING_SHREDDED || QDELETED(repair_item) || user.get_active_hand() != repair_item)
		return
	var/obj/item/stack/material/repair_stack = repair_item
	var/units = istype(repair_stack) ? 3 : 1
	if(istype(repair_stack) && repair_stack.get_amount() < units)
		to_chat(user, SPAN_WARNING("You need three units of [repair_stack.name] to mend \the [src]."))
		return
	to_chat(user, SPAN_NOTICE("You begin mending \the [src]."))
	if(!do_after(user, 6 SECONDS, src, DO_UNIQUE))
		return
	if(QDELETED(src) || QDELETED(repair_item) || damaged_clothes != CLOTHING_SHREDDED || user.get_active_hand() != repair_item)
		return
	mend_clothing(repair_item, user, units)

/obj/item/clothing/proc/mend_clothing(obj/item/repair_item, mob/user, units)
	var/repair_maxhealth = get_repair_maxhealth()
	if(!repair_maxhealth)
		return
	var/obj/item/stack/material/repair_stack = repair_item
	if(istype(repair_stack))
		if(!repair_stack.use(units))
			return
	else
		qdel(repair_item)
	health = repair_maxhealth
	update_health()
	to_chat(user, SPAN_NOTICE("You mend \the [src]."))
