/// Grab Observers also uses this prompt and must finish dressing before transferring the ckey.
/proc/do_dressing(mob/living/carbon/human/target)
	var/mob/user = usr
	if(!istype(target))
		target = tgui_input_list(user, "Select a mob you would like to dress.", "Set Human Outfit", GLOB.human_mob_list)
	if(!istype(target) || QDELETED(target))
		return

	var/datum/outfit_picker/picker = new(user, target)
	picker.ui_interact(user)
	while(!picker.closed && user?.client && !QDELETED(target))
		stoplag(1)
	qdel(picker)

/datum/outfit_picker
	var/mob/owner
	var/mob/living/carbon/human/target
	/// Private outfit with the preview's random choices. Never equip a shared cache entry.
	var/obj/outfit/selected
	/// Rendered front, back and equipment rows for the last completed selection.
	var/list/preview
	var/revision = 0
	var/closed = FALSE

/datum/outfit_picker/New(mob/owner, mob/living/carbon/human/target)
	..()
	src.owner = owner
	src.target = target

/datum/outfit_picker/Destroy()
	SStgui.close_uis(src)
	QDEL_NULL(selected)
	owner = null
	target = null
	preview = null
	return ..()

/datum/outfit_picker/ui_status(mob/user, datum/ui_state/state)
	if(closed || user != owner || !user?.client || QDELETED(target))
		return UI_CLOSE
	return (isstoryteller(user) || check_rights(R_FUN, show_msg = FALSE, user = user)) ? UI_INTERACTIVE : UI_CLOSE

/datum/outfit_picker/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OutfitPicker", "Set Human Outfit")
		ui.set_autoupdate(FALSE)
		if(!ui.open())
			closed = TRUE
			qdel(ui)

/datum/outfit_picker/ui_close(mob/user)
	closed = TRUE
	return ..()

/datum/outfit_picker/ui_static_data(mob/user)
	var/list/outfits = list()
	for(var/outfit_name in GLOB.outfit_cache)
		var/obj/outfit/outfit = GLOB.outfit_cache[outfit_name]
		outfits += list(list("name" = outfit_name, "category" = outfit.picker_category()))
	return list("outfits" = outfits, "current" = render_views(target))

/datum/outfit_picker/ui_data(mob/user)
	return list(
		"target" = target.real_name,
		"species" = target.species.name,
		"preview" = preview,
		"revision" = revision,
	)

/datum/outfit_picker/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui_status(ui.user, state) != UI_INTERACTIVE)
		return

	switch(action)
		if("select")
			var/outfit_name = params["name"]
			if(!istext(outfit_name))
				return
			var/obj/outfit/template = GLOB.outfit_cache[outfit_name]
			if(!istype(template) || QDELETED(template))
				return
			show_preview(template)
			return TRUE
		if("apply")
			if(!preview || QDELETED(selected) || params["revision"] != revision || params["name"] != selected.name)
				return
			var/obj/outfit/template = GLOB.outfit_cache[selected.name]
			if(QDELETED(template) || template.type != selected.type)
				return
			if(preview["species"] != target.species.name)
				show_preview(template)
				return TRUE
			closed = TRUE
			apply_outfit(ui.user)
			ui.close()
		if("cancel")
			ui.close()

/datum/outfit_picker/proc/apply_outfit(mob/user)
	feedback_add_details("admin_verb", "SEQ")
	for(var/obj/item/item in target)
		if(istype(item, /obj/item/implant))
			continue
		target.drop_from_inventory(item)
		if(item.loc != target)
			qdel(item)

	target.preEquipOutfit(selected)
	target.equipOutfit(selected)
	target.regenerate_icons()
	log_admin("[key_name(user)] changed the equipment of [key_name(target)] to [selected.name].")
	message_admins(SPAN_NOTICE("[key_name_admin(user)] changed the equipment of [key_name_admin(target)] to [selected.name]."), 1)
	// ID registration and post_equip callbacks still need the outfit after the window closes.
	QDEL_IN(selected, 1 MINUTE)
	selected = null

/obj/outfit/proc/picker_category()
	var/static/list/categories = list(
		"General" = list(/obj/outfit/admin/generic, /obj/outfit/admin/random, /obj/outfit/admin/random_employee, /obj/outfit/admin/virtual_reality),
		"Response teams" = list(/obj/outfit/admin/ert, /obj/outfit/admin/deathsquad),
		"Antagonists" = list(/obj/outfit/admin/syndicate, /obj/outfit/admin/techomancer, /obj/outfit/admin/highlander, /obj/outfit/admin/killer, /obj/outfit/admin/golem),
		"Corporate" = list(/obj/outfit/admin/nt, /obj/outfit/admin/scc, /obj/outfit/admin/megacorp),
		"Events" = list(/obj/outfit/admin/event, /obj/outfit/admin/tcaf, /obj/outfit/admin/siib, /obj/outfit/admin/oe_enforcer),
	)
	if(name == /obj/outfit::name)
		return "General"
	for(var/category in categories)
		if(is_type_in_list(src, categories[category]))
			return category
	return "Away sites & ships"

/obj/outfit/job/picker_category()
	var/datum/job/job = SSjobs.GetJobType(jobtype)
	return length(job?.departments) ? "Crew · [job.departments[1]]" : "Crew · Other"

/// Render once per selection. Inventory and appearance are taken from the same, isolated fitting.
/datum/outfit_picker/proc/show_preview(obj/outfit/template)
	revision++
	preview = null
	QDEL_NULL(selected)
	selected = new template.type()
	var/mob/living/carbon/human/dummy/mannequin/model = new
	model.anchored = TRUE
	model.copy_outfit_appearance(target)
	var/obj/outfit/sample = selected.preview_on(model)
	// The standard outfit hands out a plastic bag when there is no backpack.
	if(!model.back && !istype(sample, /obj/outfit/admin/syndicate/raider))
		model.put_in_hands_or_del(new /obj/item/storage/bag/plasticbag(model))

	// Count the belt's starting contents before inserting the outfit's extra tools.
	var/list/gear = sample.preview_gear(model)
	if(istype(model.belt, /obj/item/storage/belt))
		sample.equip_belt_contents(model)
	// An exposed ID is visible on some uniforms. A blank card suffices for the overlay.
	if(!sample.pda && ispath(sample.id, /obj/item/card/id))
		var/obj/item/card/id/card_type = sample.id
		var/obj/item/card/id/blank = new(model)
		blank.overlay_state = initial(card_type.overlay_state)
		model.equip_to_slot_or_del(blank, slot_wear_id_str)
	model.regenerate_icons()
	preview = list(
		"name" = selected.name,
		"species" = target.species.name,
		"views" = render_views(model),
		"gear" = gear,
		"role" = istype(selected, /obj/outfit/admin) ? model.job : null,
	)
	qdel(model)
	qdel(sample)

/// Only replace the clothing overlays. Keep the live body layer, including markings and prosthetics.
/datum/outfit_picker/proc/render_views(mob/living/carbon/human/model)
	var/mutable_appearance/portrait = new(model)
	if(target.stand_icon)
		portrait.icon = target.stand_icon
	portrait.dir = SOUTH
	var/front = icon2base64(getFlatIcon(portrait, SOUTH, no_anim = TRUE))
	portrait.dir = NORTH
	return list("front" = front, "back" = icon2base64(getFlatIcon(portrait, NORTH, no_anim = TRUE)))

/// Match the live character, including NPCs and transformations that differ from saved preferences.
/mob/living/carbon/human/dummy/mannequin/proc/copy_outfit_appearance(mob/living/carbon/human/target)
	set_species(target.species.name)
	gender = target.gender
	mutations = target.mutations
	h_style = target.h_style
	r_hair = target.r_hair
	g_hair = target.g_hair
	b_hair = target.b_hair
	f_style = target.f_style
	r_facial = target.r_facial
	g_facial = target.g_facial
	b_facial = target.b_facial
	g_style = target.g_style
	r_grad = target.r_grad
	g_grad = target.g_grad
	b_grad = target.b_grad
	r_skin = target.r_skin
	g_skin = target.g_skin
	b_skin = target.b_skin
	tail_style = target.tail_style
	all_underwear = target.all_underwear.Copy()
	all_underwear_metadata = target.all_underwear_metadata.Copy()
	backbag = target.backbag
	backbag_style = target.backbag_style
	backbag_color = target.backbag_color
	backbag_strap = target.backbag_strap
	pda_choice = target.pda_choice
	headset_choice = target.headset_choice
	for(var/limb in species.has_limbs)
		if(!target.has_organ(limb) && has_organ(limb))
			change_limb(limb, "Amputated")
	held_item_slot_selected = target.held_item_slot_selected

/// Resolve list-valued slots once for both instances. Equipping consumes hands and changes
/// backpack, radio and PDA fields, so the fitting must never consume the actual outfit.
/obj/outfit/proc/preview_on(mob/living/carbon/human/model)
	var/obj/outfit/sample = new type()
	var/static/list/random_slots = list(
		nameof(/obj/outfit::uniform), nameof(/obj/outfit::suit), nameof(/obj/outfit::back), nameof(/obj/outfit::belt),
		nameof(/obj/outfit::gloves), nameof(/obj/outfit::wrist), nameof(/obj/outfit::pants), nameof(/obj/outfit::shoes),
		nameof(/obj/outfit::head), nameof(/obj/outfit::mask), nameof(/obj/outfit::l_ear), nameof(/obj/outfit::r_ear),
		nameof(/obj/outfit::glasses), nameof(/obj/outfit::l_pocket), nameof(/obj/outfit::r_pocket),
		nameof(/obj/outfit::suit_store), nameof(/obj/outfit::accessory),
	)
	for(var/slot in random_slots)
		var/option = vars[slot]
		if(islist(option) && length(option))
			option = pick(option)
		else if(istext(option))
			var/datum/gear/gear = GLOB.gear_datums[option]
			for(var/datum/gear_tweak/path/path_tweak in gear?.gear_tweaks)
				option = path_tweak.valid_paths[path_tweak.get_random()]
				break
		if(ispath(option, /obj/item))
			vars[slot] = option
			sample.vars[slot] = option
	for(var/index in 1 to length(hands))
		if(islist(hands[index]))
			hands[index] = pick(hands[index])
			sample.hands[index] = hands[index]

	model.job = name
	model.preEquipOutfit(sample, visualsOnly = TRUE)
	if(istype(sample, /obj/outfit/job))
		// Job previews include species-specific footwear and gloves in post_equip.
		model.equipOutfit(sample, visualsOnly = TRUE)
	else
		// Some admin hooks spawn loot on the turf or replace organs even in visuals-only mode.
		// A map spawner is not an item to put in a mannequin's holster.
		var/list/contents_to_show = sample.accessory_contents
		if(length(contents_to_show) && ispath(contents_to_show[1], /obj/random))
			sample.accessory_contents = list()
		sample.equip_clothing(model)
		sample.accessory_contents = contents_to_show
	return sample

/obj/outfit/admin/random/preview_on(mob/living/carbon/human/model)
	. = ..()
	extras = roll_extras()
	equip_extras(model, extras)

/// Random employees are assigned their job by pre_equip, which normally skips visual previews.
/obj/outfit/admin/random_employee/preview_on(mob/living/carbon/human/model)
	choose_job()
	model.job = alt_title || job.title
	var/outfit_type = job.get_outfit(model, alt_title)
	if(!ispath(outfit_type, /obj/outfit))
		return new /obj/outfit
	var/obj/outfit/sample = new outfit_type()
	model.equipOutfit(sample, visualsOnly = TRUE)
	return sample

/obj/outfit/admin/syndicate/raider_techno/preview_on(mob/living/carbon/human/model)
	model.job = name
	var/obj/outfit/admin/syndicate/raider_techno/sample = new
	chosen_loadout = pick_loadout(model)
	sample.set_loadout(chosen_loadout)
	sample.equip_clothing(model)
	return sample

/// Worn items reflect slot and species checks. Non-visual grants come from the resolved
/// outfit definition so browsing never issues PDAs, credentials, implants or pocket contents.
/obj/outfit/proc/preview_gear(mob/living/carbon/human/model)
	var/list/gear = list()
	var/list/slots = model.get_strip_slots(include_pockets = TRUE)
	for(var/slot in slots)
		var/obj/item/item = model.get_equipped_item(slot)
		if(!item || istype(item, /obj/item/clothing/ears/offear))
			continue
		gear += list(list("slot" = capitalize(slots[slot]), "name" = item.name))
		if(istype(item, /obj/item/clothing))
			var/obj/item/clothing/clothing = item
			for(var/obj/item/accessory_item in clothing.accessories)
				gear += list(list("slot" = "Accessory", "name" = accessory_item.name))

	var/list/grants = list("ID" = id, "PDA" = pda, "Left pocket" = l_pocket, "Right pocket" = r_pocket)
	for(var/slot in grants)
		var/obj/item/item_type = grants[slot]
		if(ispath(item_type, /obj/item))
			gear += list(list("slot" = slot, "name" = initial(item_type.name)))
	for(var/obj/item/implant/implant_type as anything in implants)
		gear += list(list("slot" = "Implant", "name" = initial(implant_type.name)))

	var/list/storage = list("Backpack" = backpack_contents.Copy(), "Belt" = belt_contents.Copy(), "Accessory" = accessory_contents)
	// Include items that come pre-packed in a full belt or bag.
	for(var/slot in list("Backpack", "Belt"))
		var/obj/item/storage/container = slot == "Backpack" ? model.back : model.belt
		if(!istype(container))
			continue
		var/list/items = storage[slot]
		for(var/obj/item/stored in container)
			items[stored.type]++
	for(var/container in storage)
		var/list/items = storage[container]
		for(var/obj/item_type as anything in items)
			if(!ispath(item_type, /obj))
				continue
			gear += list(list("slot" = container, "name" = initial(item_type.name), "count" = items[item_type]))
	return gear
