ABSTRACT_TYPE(/obj/item/clothing)
	name = "clothing"
	siemens_coefficient = 0.9
	drop_sound = 'sound/items/drop/clothing.ogg'
	pickup_sound = 'sound/items/pickup/clothing.ogg'
	should_use_health = TRUE
	var/flash_protection = FLASH_PROTECTION_NONE	// Sets the item's level of flash protection.
	var/tint = TINT_NONE							// Sets the item's level of visual impairment tint.
	var/list/species_restricted = null 				//Only these species can wear this kit.
	var/list/gunshot_residue //Used by forensics.

	var/list/accessories
	var/list/valid_accessory_slots
	var/list/restricted_accessory_slots
	var/list/starting_accessories
	/// A clip-on radio attached directly to this piece of clothing.
	var/obj/item/radio/headset/wrist/clip/attached_radio
	/*
		Sprites used when the clothing item is refit. This is done by setting icon_override.
		For best results, if this is set then sprite_sheets should be null and vice versa, but that is by no means necessary.
		Ideally, sprite_sheets_refit should be used for "hard" clothing items that can't change shape very well to fit the wearer (e.g. helmets, voidsuits),
		while sprite_sheets should be used for "flexible" clothing items that do not need to be refitted (e.g. special species wearing jumpsuits).
	*/
	var/list/sprite_sheets_refit = null

	var/species_sprite_adaption_type = WORN_UNDER

	var/list/refittable_species //used with modkits, which species it can be refit to

	//material things
	var/singleton/material/material = null
	/// Material used to supply default integrity and armor for this garment.
	var/default_material = MATERIAL_CLOTH
	/// Scales material-derived durability for the garment's construction.
	var/health_material_multiplier = 1
	var/applies_material_color = TRUE
	var/material_armor_modifer = 1 // Adjust if you want seperate types of armor made from the same material to have different protectiveness (e.g. makeshift vs real armor)

	var/unbreakable = FALSE
	var/tearable = FALSE
	var/damaged_clothes = CLOTHING_PRISTINE
	var/name_before_shredding
	var/icon/damage_overlay
	/// Fire armor added to the garment's existing armor profile.
	var/fire_armor = 0

	var/refittable = TRUE // If false doesn't let the clothing be refit in suit cyclers
	var/no_overheat = FALSE  // Checks to see if the clothing is ignored for the purpose of overheating messages.

	var/move_trail = /obj/effect/decal/cleanable/blood/tracks/footprints

	/// Measured in Celsius, when worn, the clothing modifies the baseline temperature by this much
	var/body_temperature_change = 0

	///How protective is this clothing against anomalies? Should be a value from 0 to 1 indicating the percentage of anomaly protection it provides.
	var/anomaly_protection = 0

	///Species to refit the item for on initialize so that we can map in specific items for specific species easier. This should be set to the BODYTYPE of the species in question, not the species name or type itself.
	var/refit_initialize = null

/obj/item/clothing/Initialize(var/mapload, var/material_key)
	var/singleton/material/clothing_material = SSmaterials.get_material_by_id(default_material)
	var/use_material_armor = clothing_material && !material_key && isnull(armor)
	if(clothing_material && !material_key)
		if(should_use_health && isnull(maxhealth))
			maxhealth = get_material_maxhealth(clothing_material)
	. = ..(mapload)
	if(use_material_armor)
		var/datum/component/armor/armor_component = LoadComponent(/datum/component/armor, list())
		armor_component.calculate_material_armor_values(clothing_material, material_armor_modifer, TRUE)
		armor_component.hidden = FALSE
	if(material_key)
		set_material(material_key)
	if(fire_armor)
		var/datum/component/armor/armor_component = LoadComponent(/datum/component/armor, list())
		armor_component.set_value(FIRE, fire_armor)
		armor_component.hidden = FALSE
	if(starting_accessories)
		for(var/T in starting_accessories)
			var/obj/item/clothing/accessory/tie = new T(src)
			src.attach_accessory(null, tie)
	if(refit_initialize)
		if(contained_sprite)
			refit_contained(refit_initialize)
		else
			refit_for_species(refit_initialize)
	update_health()
	update_icon()

/obj/item/clothing/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "You can <b>Alt-Click</b> to adjust \the [src]'s layer, if it's applicable to this item."
	. += "You can <b>Alt-Shift-Click</b> to remove any attached accessories."
	if(ACCESSORY_SLOT_RADIO in valid_accessory_slots)
		. += "A clip-on radio can be attached to this item and removed or configured through the Object.Equipped verbs."

/obj/item/clothing/Destroy()
	STOP_PROCESSING(SSprocessing, src)

	if(IC)
		IC.clothing = null
		action_circuit = null // Will get deleted by qdel-ing the IC assembly.
		qdel(IC)

	QDEL_NULL(attached_radio)
	QDEL_LIST(accessories)
	return ..()

/obj/item/clothing/get_equipped_flash_protection(mob/living/carbon/human/wearer)
	return flash_protection

/obj/item/clothing/examine_descriptor(mob/user)
	return "clothing"

/obj/item/clothing/examine_tags(mob/user)
	. = ..()
	if(item_flags & ITEM_FLAG_THICK_MATERIAL)
		.["thick"] = "Stops or slows minor piercing effects, such as from injectors."
	if(item_flags & ITEM_FLAG_INJECTION_PORT)
		.["port-enabled"] = "Has a dedicated injection port for syringes and hypo-sprays to be used on the wearer."

/obj/item/clothing/condition_hints(mob/user, distance, is_adjacent)
	. = ..()
	if(damaged_clothes == CLOTHING_SHREDDED)
		. += SPAN_DANGER("\The [src] is shredded and provides no protection until it is repaired.")

/obj/item/clothing/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	var/singleton/material/garment_material = get_material()
	if(!garment_material)
		garment_material = SSmaterials.get_material_by_id(default_material, FALSE)
	if(garment_material)
		. += "You see that this garment is made of [garment_material.display_name]."

//Updates the icons of the mob wearing the clothing item, if any.
/obj/item/clothing/remove_thermal_insulation()
	. = ..()
	// Without its insulation it should no longer make the wearer feel overheated
	if(.)
		no_overheat = TRUE

/obj/item/clothing/proc/update_clothing_icon()
	return

/obj/item/clothing/proc/build_and_apply_species_adaption()
	if(!contained_sprite)
		return
	if(type in GLOB.contained_clothing_species_adaption_cache)
		var/list/adaption_cache = GLOB.contained_clothing_species_adaption_cache[type]
		if(length(adaption_cache))
			icon_auto_adapt = TRUE
			icon_supported_species_tags = adaption_cache
		return
	var/list/new_adaption_cache = list()
	var/list/all_icon_states = icon_states(icon)
	for(var/short_name in GLOB.all_species_short_names)
		if((short_name + "_" + item_state + species_sprite_adaption_type) in all_icon_states)
			new_adaption_cache += short_name
	GLOB.contained_clothing_species_adaption_cache[type] = length(new_adaption_cache) ? new_adaption_cache : null
	if(length(new_adaption_cache))
		icon_auto_adapt = TRUE
		icon_supported_species_tags = new_adaption_cache

// Aurora forensics port.
/obj/item/clothing/clean_blood()
	. = ..()
	LAZYCLEARLIST(gunshot_residue)

/obj/item/proc/negates_gravity()
	return 0

//BS12: Species-restricted clothing check.
/obj/item/clothing/mob_can_equip(M as mob, slot, disable_warning = FALSE, bypass_blocked_check = FALSE, is_overlay_check = FALSE)

	//if we can't equip the item anyway, don't bother with species_restricted (cuts down on spam)
	if (!..())
		return 0

	if(species_restricted && ishuman(M))
		var/exclusive = null
		var/wearable = null
		var/mob/living/carbon/human/H = M

		if(slot in H.held_item_slots)
			return TRUE

		if("exclude" in species_restricted)
			exclusive = 1

		if(H.species)
			if(exclusive)
				if(!(H.species.get_bodytype() in species_restricted))
					wearable = 1
			else
				if(H.species.get_bodytype() in species_restricted)
					wearable = 1

			if(!wearable && !(slot in list(slot_l_store_str, slot_r_store_str, slot_s_store_str)))
				if(!disable_warning)
					to_chat(H, SPAN_DANGER("Your species cannot wear [src]."))
				return 0
	return 1

// putting on to a slot
/obj/item/clothing/equipped(mob/user, slot, assisted_equip)
	. = ..()
	if(tint)
		user.handle_vision()

	for(var/obj/item/clothing/accessory/bling in accessories)
		bling.on_clothing_change(user)
	attached_radio?.possibly_deactivate_in_loc()

// taking off
/obj/item/clothing/dropped(mob/user)
	. = ..()
	if(tint)
		user.handle_vision()
	attached_radio?.possibly_deactivate_in_loc()

/obj/item/clothing/handle_middle_mouse_click(mob/user)
	if(Adjacent(user))
		var/obj/item/clothing/accessory/storage/S = locate() in accessories
		if(S?.hold)
			S.hold.open(user)
			return TRUE
	return FALSE

/obj/item/clothing/proc/return_own_image()
	var/image/our_image
	if(icon_override)
		our_image = image(icon_override, icon_state)
	else if(item_icons && (slot_head_str in item_icons))
		our_image = image(item_icons[slot_head_str], icon_state)
	our_image.color = color
	return our_image

/obj/item/clothing/proc/refit_for_species(var/target_species)
	if(!species_restricted)
		return //this item doesn't use the species_restricted system

	//Set species_restricted list
	switch(target_species)
		if(BODYTYPE_HUMAN, BODYTYPE_SKRELL) // Humans and Skrell can share!
			species_restricted = list(BODYTYPE_HUMAN, BODYTYPE_SKRELL)

		if(BODYTYPE_IPC, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_ZENGHU, BODYTYPE_IPC_INDUSTRIAL) // All non-shell IPCs use Machine refittings.
			species_restricted = list(BODYTYPE_IPC, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_ZENGHU, BODYTYPE_IPC_INDUSTRIAL)

		else
			species_restricted = list(target_species)

	//Set icon
	if (sprite_sheets_refit && (target_species in sprite_sheets_refit))
		icon_override = sprite_sheets_refit[target_species]
	else
		icon_override = initial(icon_override)

	if (sprite_sheets_obj && (target_species in sprite_sheets_obj))
		icon = sprite_sheets_obj[target_species]
	else
		icon = initial(icon)

/obj/item/clothing/head/helmet/refit_for_species(var/target_species)
	if(!species_restricted)
		return //this item doesn't use the species_restricted system

	//Set species_restricted list
	switch(target_species)
		if(BODYTYPE_IPC, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_ZENGHU, BODYTYPE_IPC_INDUSTRIAL) // All non-shell IPCs use Machine refittings.
			species_restricted = list(BODYTYPE_IPC, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_ZENGHU, BODYTYPE_IPC_INDUSTRIAL)

		else
			species_restricted = list(target_species)

	//Set icon
	if (sprite_sheets_refit && (target_species in sprite_sheets_refit))
		icon_override = sprite_sheets_refit[target_species]
	else
		icon_override = initial(icon_override)

	if (sprite_sheets_obj && (target_species in sprite_sheets_obj))
		icon = sprite_sheets_obj[target_species]
	else
		icon = initial(icon)

/obj/item/clothing/proc/refit_contained(var/target_species)
	if(!species_restricted || !contained_sprite)
		return

	var/species_short = GLOB.all_species_bodytypes[target_species]
	if(!(species_short in icon_supported_species_tags) && target_species != BODYTYPE_HUMAN) //if it's empty it's for human, but otherwise it needs to be in there
		return

	switch(target_species)
		if(BODYTYPE_HUMAN, BODYTYPE_SKRELL) //humanoid bodies
			species_restricted = list(BODYTYPE_HUMAN, BODYTYPE_SKRELL)

		if(BODYTYPE_IPC, BODYTYPE_IPC_ZENGHU, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_INDUSTRIAL) // All non-shell IPCs use Machine refittings.
			species_restricted = list(BODYTYPE_IPC, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_INDUSTRIAL, BODYTYPE_IPC_ZENGHU)

		else
			species_restricted = list(target_species)

	var/list/all_icon_states = icon_states(icon)
	if(!("[UNDERSCORE_OR_NULL(species_short)][icon_state][WORN_LHAND]" in all_icon_states)) //if no left hand, probably no right hand
		item_state_slots = list( //done in order to prevent inhands from being overridden here
			BP_R_HAND = item_state,
			BP_L_HAND = item_state
		)

	if("[UNDERSCORE_OR_NULL(species_short)][icon_state]" in all_icon_states)
		icon_state = "[UNDERSCORE_OR_NULL(species_short)][icon_state]"
		item_state = icon_state

/obj/item/clothing/head/helmet/refit_contained(var/target_species)
	if(!species_restricted || !contained_sprite)
		return

	var/species_short = GLOB.all_species_bodytypes[target_species]
	if(species_short && !(species_short in icon_supported_species_tags) && target_species != BODYTYPE_HUMAN) //if it's empty it's for human, but otherwise it needs to be in there
		return

	switch(target_species)
		if(BODYTYPE_IPC, BODYTYPE_IPC_ZENGHU, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_INDUSTRIAL) // All non-shell IPCs use Machine refittings.
			species_restricted = list(BODYTYPE_IPC, BODYTYPE_IPC_BISHOP, BODYTYPE_IPC_INDUSTRIAL, BODYTYPE_IPC_ZENGHU)
		else
			species_restricted = list(target_species)

	var/list/all_icon_states = icon_states(icon)
	if(!("[UNDERSCORE_OR_NULL(species_short)][icon_state][WORN_LHAND]" in all_icon_states)) //if no left hand, probably no right hand
		item_state_slots = list( //done in order to prevent inhands from being overridden here
			BP_R_HAND = item_state,
			BP_L_HAND = item_state
		)

	if("[UNDERSCORE_OR_NULL(species_short)][icon_state]" in all_icon_states)
		icon_state = "[UNDERSCORE_OR_NULL(species_short)][icon_state]"
		item_state = icon_state

/obj/item/clothing/add_damage(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	if(damaged_clothes == CLOTHING_SHREDDED)
		return FALSE
	return ..()

/obj/item/clothing/on_death(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	shred_clothing()

/obj/item/clothing/is_destroyed()
	return damaged_clothes == CLOTHING_SHREDDED

/obj/item/clothing/ex_act(severity)
	if(!should_use_health)
		if(severity == 1)
			return ..()
		return
	switch(severity)
		if(1)
			add_damage(rand(1000, 2000), DAMAGE_FLAG_EXPLODE, DAMAGE_BRUTE)
			if(damaged_clothes == CLOTHING_SHREDDED)
				var/turf/T = get_turf(src)
				if(T)
					// Leave debris after the explosion finishes processing this tile.
					addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(leave_clothing_shreds), T), 1)
				qdel(src)
		if(2)
			add_damage(rand(100, 150), DAMAGE_FLAG_EXPLODE, DAMAGE_BRUTE)
		if(3)
			add_damage(rand(10, 90), DAMAGE_FLAG_EXPLODE, DAMAGE_BRUTE)

/proc/leave_clothing_shreds(turf/location)
	if(!QDELETED(location))
		new /obj/effect/decal/cleanable/clothing_shreds(location)

/obj/item/clothing/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit, apply_projectile_effects = TRUE)
	. = ..()
	if(apply_projectile_effects && . == BULLET_ACT_HIT && !QDELETED(src) && !QDELETED(hitting_projectile))
		add_damage(hitting_projectile.damage, hitting_projectile.damage_flags(), hitting_projectile.damage_type, hitting_projectile.armor_penetration, hitting_projectile)

/obj/item/clothing/proc/shred_clothing()
	if(damaged_clothes == CLOTHING_SHREDDED)
		return
	damaged_clothes = CLOTHING_SHREDDED
	name_before_shredding = name
	name = "shredded [name]"
	if(in_inventory && ismob(loc))
		update_destroyed_icon(TRUE)
	refresh_damage_overlay()

/obj/item/clothing/proc/get_repair_maxhealth()
	if(should_use_health || material)
		return maxhealth
	return 0

/obj/item/clothing/proc/rejuvenate()
	var/repair_maxhealth = get_repair_maxhealth()
	if(repair_maxhealth && (health < repair_maxhealth || damaged_clothes != CLOTHING_PRISTINE))
		health = repair_maxhealth
		update_health()
	for(var/obj/item/clothing/accessory/accessory in accessories)
		accessory.rejuvenate()

/obj/item/clothing/proc/get_material_maxhealth(singleton/material/clothing_material)
	return max(1, round(clothing_material.base_clothing_health * health_material_multiplier))

/obj/item/clothing/get_damage_condition_hints(mob/user, distance, is_adjacent)
	if(damaged_clothes != CLOTHING_SHREDDED)
		return ..()

/obj/item/clothing/apply_fire_exposure(temperature, seconds_per_tick = 1)
	if(QDELETED(src) || unbreakable || seconds_per_tick <= 0 || temperature <= max_heat_protection_temperature)
		return

	var/singleton/material/garment_material = material ? material : SSmaterials.get_material_by_id(default_material, FALSE)
	if(!garment_material)
		return
	var/damage_temperature = garment_material.melting_point
	if(!isnull(garment_material.ignition_point))
		damage_temperature = min(damage_temperature, garment_material.ignition_point)
	var/excess_heat = temperature - damage_temperature
	if(excess_heat <= 0)
		return

	// Scale damage with exposure time and cap it so extreme hotspot temperatures do not erase clothing in one tick.
	var/burn_damage = clamp(excess_heat / 50, 1, 20) * seconds_per_tick
	if(damaged_clothes == CLOTHING_SHREDDED)
		if(!isnull(garment_material.ignition_point) && temperature >= garment_material.ignition_point)
			// Once shredded, combustible material can take a further sum of its integrity before burning away.
			health -= burn_damage
			if(health <= -get_repair_maxhealth())
				visible_message(SPAN_WARNING("\The [src] burns to ash!"))
				var/turf/location = get_turf(src)
				if(location)
					new /obj/effect/decal/cleanable/ash(location)
				qdel(src)
		return
	take_worn_fire_damage(burn_damage)

/obj/item/clothing/proc/take_worn_fire_damage(burn_damage)
	if(material && !should_use_health)
		health = max(0, health - burn_damage)
		if(!health)
			shatter()
		else
			update_health()
		return
	add_damage(burn_damage, DAMAGE_FLAG_FIRE, DAMAGE_BURN)

/obj/item/clothing/update_health()
	. = ..()
	var/repair_maxhealth = get_repair_maxhealth()
	if(repair_maxhealth)
		if(health <= 0)
			shred_clothing()
			return
		if(damaged_clothes == CLOTHING_SHREDDED)
			if(health < repair_maxhealth)
				return
			name = name_before_shredding
			name_before_shredding = null
			update_destroyed_icon(FALSE)
		var/damage_threshold = should_use_health ? repair_maxhealth * 0.4 : repair_maxhealth
		damaged_clothes = health < repair_maxhealth && health <= damage_threshold ? CLOTHING_DAMAGED : CLOTHING_PRISTINE
	refresh_damage_overlay()

/obj/item/clothing/add_health(repair_amount)
	. = ..()
	if(.)
		update_health()

/obj/item/clothing/set_health(new_health)
	. = ..()
	if(.)
		update_health()

/obj/item/clothing/set_maxhealth(new_maxhealth, update_current_health)
	. = ..()
	if(.)
		update_health()

/obj/item/clothing/update_icon()
	. = ..()
	refresh_damage_overlay()

/obj/item/clothing/proc/refresh_damage_overlay()
	var/icon/new_overlay
	if(damaged_clothes != CLOTHING_PRISTINE)
		var/static/list/damage_icons = list()
		var/key = "[REF(icon)]-[icon_state]"
		new_overlay = damage_icons[key]
		if(!new_overlay)
			new_overlay = icon(icon, icon_state, , 1)
			new_overlay.Blend("#fff", ICON_ADD)
			new_overlay.Blend(icon('icons/effects/item_damage.dmi', "itemdamaged"), ICON_MULTIPLY)
			damage_icons[key] = new_overlay
	if(new_overlay == damage_overlay)
		return
	CutOverlays(damage_overlay, ATOM_ICON_CACHE_PROTECTED)
	damage_overlay = new_overlay
	AddOverlays(damage_overlay, ATOM_ICON_CACHE_PROTECTED)
	update_clothing_icon()

/obj/item/clothing/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot, main_call = TRUE)
	var/image/result = ..()
	if(damaged_clothes == CLOTHING_PRISTINE || !result?.icon)
		return result
	var/state
	switch(slot)
		if(slot_w_uniform_str)
			state = "damageduniform"
		if(slot_pants_str)
			state = "damagedpants"
		if(slot_wear_suit_str)
			var/obj/item/clothing/suit/suit = src
			state = istype(suit) ? "damaged[suit.blood_overlay_type]" : "damagedsuit"
		if(slot_gloves_str)
			state = "damagedgloves"
		if(slot_head_str)
			state = "damagedhelmet"
		if(slot_wear_mask_str)
			state = "damagedmask"
		if(slot_shoes_str)
			state = "damagedshoe"
	if(state)
		var/static/list/worn_damage_icons = list()
		var/key = "[REF(result.icon)]-[result.icon_state]-[state]"
		// Alpha-masked item sprites may be newly generated on each call.
		var/icon/damage_icon = alpha_mask ? null : worn_damage_icons[key]
		if(!damage_icon)
			damage_icon = new
			for(var/facing in GLOB.cardinals)
				var/icon/silhouette = icon(result.icon, result.icon_state, facing, 1)
				var/icon/marks = icon('icons/effects/item_damage.dmi', state, facing, 1)
				var/width = silhouette.Width()
				var/height = silhouette.Height()
				if(width != marks.Width() || height != marks.Height())
					var/offset_x = floor((width - marks.Width()) / 2)
					var/offset_y = floor((height - marks.Height()) / 2)
					marks.Crop(1 - offset_x, 1 - offset_y, width - offset_x, height - offset_y)
				silhouette.Blend("#fff", ICON_ADD)
				silhouette.Blend(marks, ICON_MULTIPLY)
				damage_icon.Insert(silhouette, dir = facing)
			if(!alpha_mask)
				worn_damage_icons[key] = damage_icon
		result.AddOverlays(overlay_image(damage_icon, flags = RESET_COLOR))
	return result

//material related procs

/obj/item/clothing/get_material()
	return material

/obj/item/clothing/proc/set_material(var/new_material)
	material = SSmaterials.get_material_by_id(new_material)
	if(!material)
		qdel(src)
	else
		should_use_health = FALSE // Material clothing uses hardness and shatters on its own damage path.
		maxhealth = get_material_maxhealth(material)
		health = maxhealth
		update_health()
		name = "[material.display_name] [initial(name)]"
		if(applies_material_color)
			color = material.icon_colour
		if(material.products_need_process())
			START_PROCESSING(SSprocessing, src)
		update_armor()

// This is called when someone wearing the object gets hit in some form (melee, bullet_act(), etc).
// Note that this cannot change if someone gets hurt, as it merely reacts to being hit.
/obj/item/clothing/proc/clothing_impact(var/obj/source, var/damage)
	if(material && damage)
		material_impact(source, damage)

/obj/item/clothing/proc/material_impact(var/obj/source, var/damage)
	if(!material || unbreakable || damaged_clothes == CLOTHING_SHREDDED)
		return

	if(istype(source, /obj/projectile))
		var/obj/projectile/P = source
		if(P.pass_flags & PASSGLASS)
			if(material.opacity - 0.3 <= 0)
				return // Lasers ignore 'fully' transparent material.

	if(material.is_brittle())
		health = 0
	else if(!prob(material.hardness))
		health = max(0, health - damage)

	if(health <= 0)
		shatter()
	else
		update_health()

/obj/item/clothing/proc/shatter()
	if(!material)
		return
	var/turf/T = get_turf(src)
	T.visible_message(SPAN_DANGER("\The [src] [material.destruction_desc]!"), visible_message_flags = LOCAL_MESSAGE)
	if(istype(loc, /mob/living))
		var/mob/living/M = loc
		if(material.shard_type == SHARD_SHARD) // Wearing glass armor is a bad idea.
			var/obj/item/material/shard/S = material.place_shard(T)
			M.embed(S)

	playsound(src.loc, SFX_BREAK_GLASS, 70, 1)
	shred_clothing()

/obj/item/clothing/suit/armor/handle_shield(mob/user, var/on_back, var/damage, atom/damage_source = null, mob/attacker = null, var/def_zone = null, var/attack_text = "the attack")
	if(!material) // No point checking for reflection.
		return ..()

	if(material.reflectivity)
		if(istype(damage_source, /obj/projectile/energy) || istype(damage_source, /obj/projectile/beam))
			var/obj/projectile/P = damage_source

			var/reflectchance = 40 - round(damage/3)
			if(!(def_zone in list(BP_CHEST, BP_GROIN)))
				reflectchance /= 2
			if(P.starting && prob(reflectchance))
				visible_message(SPAN_DANGER("\The [visual_actor(user)]'s [src.name] reflects [attack_text]!"), visible_message_flags = LOCAL_MESSAGE)

				// Find a turf near or on the original location to bounce to
				var/new_x = P.starting.x + pick(0, 0, 0, 0, 0, -1, 1, -2, 2)
				var/new_y = P.starting.y + pick(0, 0, 0, 0, 0, -1, 1, -2, 2)

				// redirect the projectile
				P.firer = user
				P.old_style_target(locate(new_x, new_y, P.z))

				return BULLET_ACT_FORCE_PIERCE // complete projectile permutation

	return BULLET_ACT_HIT

/obj/item/clothing/proc/update_armor()
	if(material)
		var/datum/component/armor/armor_component = LoadComponent(/datum/component/armor, list())
		armor_component.calculate_material_armor_values(material, material_armor_modifer, TRUE)

		if(!isnull(material.conductivity))
			siemens_coefficient = between(0, material.conductivity / 10, 10)
		slowdown = between(0, round(material.weight / 10, 0.1), 6)
		if(ismob(src.loc))
			var/mob/user = src.loc
			user.update_equipment_speed_mods()

/obj/item/clothing/proc/get_accessory(var/typepath)
	if(istype(src, typepath))
		return src
	if(LAZYLEN(accessories))
		var/accessory = locate(typepath) in accessories
		if(accessory)
			return accessory
	return null

/obj/item/clothing/proc/recalculate_body_temperature_change()
	body_temperature_change = initial(body_temperature_change)
	for(var/obj/item/clothing/accessory/accessory as anything in accessories)
		body_temperature_change += accessory.body_temperature_change

/obj/item/clothing/CtrlClick(var/mob/user)
	if(loc == user && (LAZYLEN(accessories) || attached_radio))
		remove_accessory_handler(user, TRUE)
		return
	return ..()

///////////////////////////////////////////////////////////////////////
// Ears: headsets, earmuffs and tiny objects
ABSTRACT_TYPE(/obj/item/clothing/ears)
	name = "ears"
	icon = 'icons/obj/item/clothing/ears.dmi'
	species_sprite_adaption_type = WORN_LEAR
	w_class = WEIGHT_CLASS_TINY
	throwforce = 2
	slot_flags = SLOT_EARS

/obj/item/clothing/ears/attack_hand(mob/user as mob)
	if (!user) return

	if (src.loc != user || !istype(user,/mob/living/carbon/human))
		..()
		return

	var/mob/living/carbon/human/H = user
	if(H.l_ear != src && H.r_ear != src)
		..()
		return

	if(!canremove)
		return

	if(slot_flags & SLOT_TWOEARS)
		var/obj/item/clothing/ears/OE = (H.l_ear == src ? H.r_ear : H.l_ear)
		qdel(OE)

	user.u_equip(src)
	user.put_in_hands(src)
	src.add_fingerprint(user)

/obj/item/clothing/ears/update_clothing_icon()
	if (ismob(src.loc))
		var/mob/M = src.loc
		M.update_inv_l_ear()
		M.update_inv_r_ear()

/obj/item/clothing/ears/offear
	name = "Other ear"
	w_class = WEIGHT_CLASS_HUGE
	icon = 'icons/hud/mob/midnight.dmi'
	icon_state = "blocked"
	slot_flags = SLOT_EARS | SLOT_TWOEARS

	sprite_sheets = list(
		BODYTYPE_TAJARA = 'icons/mob/species/tajaran/r_ear.dmi',
		)

/obj/item/clothing/ears/offear/proc/copy_ear(var/obj/O)
	name = O.name
	desc = O.desc
	icon = O.icon
	icon_state = O.icon_state
	color = O.color
	overlays = O.overlays
	set_dir(O.dir)

/obj/item/clothing/ears/offear/attack_hand(mob/living/carbon/human/H)
	SHOULD_CALL_PARENT(FALSE) // The real ear item handles removing both occupied ear slots.
	if(!istype(H) || loc != H || (H.l_ear != src && H.r_ear != src))
		return
	var/obj/item/OE = (H.l_ear == src ? H.r_ear : H.l_ear)
	return OE?.attack_hand(H)

/obj/item/clothing/ears/offear/attackby(obj/item/attacking_item, mob/user)
	var/mob/living/carbon/human/H = loc // we will never not be on a humanoid
	var/obj/item/clothing/ears/OE = (H.l_ear == src ? H.r_ear : H.l_ear)
	OE.attackby(attacking_item, user)

///////////////////////////////////////////////////////////////////////
//Gloves
/obj/item/clothing/gloves
	name = "gloves"
	gender = PLURAL //Carn: for grammarically correct text-parsing
	w_class = WEIGHT_CLASS_SMALL
	icon = 'icons/obj/item/clothing/gloves/color_gloves.dmi'
	icon_state = "black"
	item_state = "black"
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/clothing/lefthand_gloves.dmi',
		BP_R_HAND = 'icons/mob/items/clothing/righthand_gloves.dmi'
		)
	species_sprite_adaption_type = WORN_GLOVES
	siemens_coefficient = 0.75
	var/wired = FALSE
	var/obj/item/cell/cell = 0
	var/clipped = 0
	var/fingerprint_chance = 0
	var/obj/item/clothing/ring/ring = null		//Covered ring
	var/mob/living/carbon/human/wearer = null	//Used for covered rings when dropping
	var/punch_force = 0			//How much damage do these gloves add to a punch?
	var/punch_damtype = DAMAGE_BRUTE	//What type of damage does this make fists be?
	body_parts_covered = HANDS
	slot_flags = SLOT_GLOVES
	attack_verb = list("challenged")
	species_restricted = list("exclude",BODYTYPE_UNATHI,BODYTYPE_TAJARA,BODYTYPE_VAURCA, BODYTYPE_GOLEM,BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM,BODYTYPE_VAURCA_BULWARK,BODYTYPE_TESLA_BODY)
	drop_sound = 'sound/items/drop/gloves.ogg'
	pickup_sound = 'sound/items/pickup/gloves.ogg'
	equip_sound = 'sound/items/equip/gloves.ogg'

/obj/item/clothing/gloves/Destroy()
	QDEL_NULL(cell)
	if (ring && wearer)
		wearer.equip_to_slot_if_possible(ring, slot_gloves_str)
	ring = null
	wearer = null
	return ..()

/obj/item/clothing/gloves/update_clothing_icon()
	if (ismob(src.loc))
		var/mob/M = src.loc
		M.update_inv_gloves()

/obj/item/clothing/gloves/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/I = ..()
	if(blood_DNA && !(slot in H.held_item_slots))
		var/image/bloodsies = image(H.species.blood_mask, "bloodyhands")
		bloodsies.color = blood_color
		I.AddOverlays(bloodsies)
	return I

/obj/item/clothing/gloves/emp_act(severity)
	. = ..()

	if(cell)
		//why is this not part of the powercell code?
		cell.charge -= 1000 / severity
		if (cell.charge < 0)
			cell.charge = 0
	if(ring)
		ring.emp_act(severity)

// Called just before an attack_hand(), in mob/UnarmedAttack()
/obj/item/clothing/gloves/proc/Touch(var/atom/A, mob/user, var/proximity)
	var/mob/living/target = A
	if(!istype(target))
		return FALSE
	if(cell && user.a_intent == I_HURT)
		. = TRUE
		visible_message(SPAN_DANGER("[visual_actor(user)] touches [src] with \the [src]!"))
		if(!cell.checked_use(2500))
			to_chat(user, SPAN_WARNING("Not enough charge!"))
		else
			user.attack_log += "\[[time_stamp()]\] <span class='warning'>Stungloved [target.name] ([target.ckey])</span>"
			target.attack_log += "\[[time_stamp()]\] <font color='orange'>Has been stungloved by [user.name] ([user.ckey])</font>"

			msg_admin_attack("[key_name_admin(user)] stungloved [target.name] ([target.ckey]) (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[user.x];Y=[user.y];Z=[user.z]'>JMP</a>)",ckey=key_name(user),ckey_target=key_name(target))

			target.apply_effects(5,5,0,0,5,0,0,0,0)
			target.apply_damage(rand(5,25), DAMAGE_BURN, user.zone_sel.selecting)

			if(prob(15))
				playsound(user.loc, 'sound/weapons/flash.ogg', 100, 1)
				user.visible_message(SPAN_WARNING("The power source on [visual_actor(user)]'s [src] overloads in a terrific fashion!"), SPAN_WARNING("Your jury rigged [src] malfunction!"), SPAN_WARNING("You hear a loud sparking."))
				if(prob(50))
					user.apply_damage(rand(1, 5), DAMAGE_BURN)
				for(var/mob/M in viewers(3, user))
					M.flash_act(ignore_inherent = TRUE)

/obj/item/clothing/gloves/mob_can_equip(mob/user, slot, disable_warning = FALSE, bypass_blocked_check = FALSE, is_overlay_check = FALSE)
	var/mob/living/carbon/human/H = user
	if(slot && slot == slot_gloves_str)
		if(istype(H.gloves, /obj/item/clothing/ring))
			ring = H.gloves
			if(!ring.undergloves)
				to_chat(user, "You are unable to wear \the [src] as \the [H.gloves] are in the way.")
				ring = null
				return 0
			H.drop_from_inventory(ring,src)

	if(!..())
		if(ring) //Put the ring back on if the check fails.
			if(H.equip_to_slot_if_possible(ring, slot_gloves_str))
				src.ring = null
		return 0

	if (ring)
		to_chat(user, "You slip \the [src] on over \the [ring].")
	wearer = H
	return 1

/obj/item/clothing/gloves/proc/update_wearer()
	if(!wearer)
		return

	var/mob/living/carbon/human/H = wearer
	if(ring && istype(H))
		H.equip_to_slot(ring, slot_gloves_str)
		ring = null
	wearer = null

/obj/item/clothing/gloves/dropped()
	..()
	INVOKE_ASYNC(src, PROC_REF(update_wearer))

/obj/item/clothing/gloves/mob_can_unequip(mob/M, slot, disable_warning = FALSE, dropping = FALSE)
	. = ..()
	if (.)
		INVOKE_ASYNC(src, PROC_REF(update_wearer))

/obj/item/clothing/gloves/clothing_class()
	return "gloves"

///////////////////////////////////////////////////////////////////////
//Head
ABSTRACT_TYPE(/obj/item/clothing/head)
	name = "head"
	icon = 'icons/obj/item/clothing/hats.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/clothing/lefthand_hats.dmi',
		BP_R_HAND = 'icons/mob/items/clothing/righthand_hats.dmi'
		)
	species_sprite_adaption_type = WORN_HEAD
	body_parts_covered = HEAD
	slot_flags = SLOT_HEAD
	w_class = WEIGHT_CLASS_SMALL
	species_restricted = list("exclude",BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM,BODYTYPE_TESLA_BODY)

	drop_sound = 'sound/items/drop/hat.ogg'
	pickup_sound = 'sound/items/pickup/hat.ogg'

	valid_accessory_slots = list(ACCESSORY_SLOT_HEAD)

	light_system = DIRECTIONAL_LIGHT
	light_on = FALSE

	/// In case if you want to allow someone to switch the BLOCKHEADHAIR var from the helmet or not
	var/allow_hair_covering = TRUE

	var/light_overlay = "helmet_light"
	var/light_applied
	var/on = FALSE
	var/protects_against_weather = FALSE
	/// Boolean. If set, uses `HEAD_LAYER_ALT` for mob sprite layering.
	var/use_alt_layer = FALSE

/obj/item/clothing/head/Initialize(mapload, material_key)
	. = ..()
	if(allow_hair_covering)
		verbs += /obj/item/clothing/head/proc/toggle_block_hair

/obj/item/clothing/head/mechanics_hints(mob/user, distance, is_adjacent)
	. = list()
	. += "You can <b>Alt-Click</b> to adjust hair coverage."

/obj/item/clothing/head/proc/toggle_block_hair()
	set name = "Toggle Hair Coverage"
	set category = "Object.Equipped"
	set src in usr

	handle_toggle_block_hair(usr)

/obj/item/clothing/head/AltClick(user)
	handle_toggle_block_hair(user)

/obj/item/clothing/head/proc/handle_toggle_block_hair(mob/user)
	if(use_check_and_message(user))
		return

	if(allow_hair_covering)
		flags_inv ^= BLOCKHEADHAIR
		to_chat(user, SPAN_NOTICE("[src] will now [flags_inv & BLOCKHEADHAIR ? "hide" : "show"] hair."))
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			H.update_hair()

/obj/item/clothing/head/get_image_key_mod()
	return on

/obj/item/clothing/head/attack_self(mob/user)
	if(light_range)
		if(!isturf(user.loc))
			to_chat(user, "You cannot turn the light on while in this [user.loc]")
			return
		on = !on
		to_chat(user, SPAN_NOTICE("You [on ? "enable" : "disable"] the helmet light."))
		update_flashlight(user)
	else
		return ..(user)

/obj/item/clothing/head/proc/update_flashlight(var/mob/user = null)
	if(on && !light_applied)
		set_light_on(on)
		light_applied = 1
	else if(!on && light_applied)
		set_light_on(on)
		light_applied = 0
	update_icon(user)
	user.update_action_buttons()

/obj/item/clothing/head/attack_ai(var/mob/user)
	if(!mob_wear_hat(user))
		return ..()

/obj/item/clothing/head/attack_generic(mob/user, damage, attack_message, environment_smash, armor_penetration, attack_flags, damage_type)
	if(!mob_wear_hat(user))
		return ..()

#define WEAR_HAT 1
#define ALREADY_WEARING_HAT 2
/obj/item/clothing/head/proc/mob_wear_hat(var/mob/user)
	if(!Adjacent(user))
		return FALSE
	var/success
	if(istype(user, /mob/living/silicon/robot/drone))
		var/mob/living/silicon/robot/drone/D = user
		if(D.hat)
			if(tgui_alert(usr, "You are already wearing a [D.hat]. Swap with [src]?", , list("Yes", "No")) == "Yes")
				D.hat.forceMove(get_turf(src))
				D.hat = null
				D.CutOverlays(D.hat_overlay)
				success = WEAR_HAT
			else
				success = ALREADY_WEARING_HAT
		if(success != ALREADY_WEARING_HAT)
			D.wear_hat(src)
			success = WEAR_HAT
	else if(istype(user, /mob/living/carbon/alien/diona))
		var/mob/living/carbon/alien/diona/D = user
		if(D.hat)
			success = ALREADY_WEARING_HAT
		else
			D.wear_hat(src)
			success = WEAR_HAT

	if(!success)
		return FALSE
	else if(success == WEAR_HAT)
		to_chat(user, SPAN_NOTICE("You crawl under \the [src]."))
	return TRUE
#undef WEAR_HAT
#undef ALREADY_WEARING_HAT

/obj/item/clothing/head/return_own_image()
	var/image/our_image
	if(contained_sprite)
		auto_adapt_species(src)
		var/state = "[icon_state][WORN_HEAD]"
		our_image = image(icon_override || icon, state)
	else if(icon_override)
		our_image = image(icon_override, icon_state)
	else if(item_icons && (slot_head_str in item_icons))
		our_image = image(item_icons[slot_head_str], icon_state)
	else
		our_image = image(INV_HEAD_DEF_ICON, icon_state)
	our_image.color = color
	return our_image

/obj/item/clothing/head/update_icon(var/mob/user)
	ClearOverlays()
	var/mob/living/carbon/human/H
	if(istype(user,/mob/living/carbon/human))
		H = user

	if(on)
		// Generate object icon.
		if(!SSicon_cache.light_overlay_cache["[light_overlay]_icon"])
			SSicon_cache.light_overlay_cache["[light_overlay]_icon"] = image("icon" = 'icons/obj/light_overlays.dmi', "icon_state" = "[light_overlay]")
		AddOverlays(SSicon_cache.light_overlay_cache["[light_overlay]_icon"])

		// Generate and cache the on-mob icon, which is used in update_inv_head().
		var/cache_key = "[light_overlay][H ? "_[H.species.get_bodytype()]" : ""]"
		if(!SSicon_cache.light_overlay_cache[cache_key])
			var/use_icon = 'icons/mob/light_overlays.dmi'
			SSicon_cache.light_overlay_cache[cache_key] = image("icon" = use_icon, "icon_state" = "[light_overlay]")

	..()

	if(H)
		H.update_inv_head()

/obj/item/clothing/head/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/I = ..()
	if(slot in H.held_item_slots)
		for(var/obj/item/clothing/accessory/A in accessories)
			A.accessory_mob_overlay.ClearOverlays()
	else
		for(var/obj/item/clothing/accessory/A in accessories)
			var/image/accessory_image = A.get_accessory_mob_overlay(H, FALSE)
			I.AddOverlays(accessory_image)

	if(blood_DNA && !(slot in H.held_item_slots))
		var/image/bloodsies = image(H.species.blood_mask, icon_state = "helmetblood")
		bloodsies.color = blood_color
		bloodsies.appearance_flags = RESET_ALPHA
		I.AddOverlays(bloodsies)
	return I

/obj/item/clothing/head/build_shifted_additional_parts(mob/living/carbon/human/H, mob_icon, slot, var/icon/canvas, var/list/facing_list, use_dir)
	canvas = ..()
	if(on && slot == slot_head_str)
		var/icon/lights_icon = new('icons/mob/light_overlays.dmi', icon_state = light_overlay, dir = use_dir)
		canvas.Blend(lights_icon, ICON_OVERLAY, facing_list["x"]+1, facing_list["y"]+1)
	return canvas

/obj/item/clothing/head/build_additional_parts(mob/living/carbon/human/H, mob_icon, slot)
	var/image/I = ..()
	if(!I)
		I = image(null)
	var/cache_key = "[light_overlay]_[H.cached_bodytype || (H.cached_bodytype = H.species.get_bodytype())]"
	if(on && SSicon_cache.light_overlay_cache[cache_key] && slot == slot_head_str)
		I.AddOverlays(SSicon_cache.light_overlay_cache[cache_key])
	return I

/obj/item/clothing/head/update_clothing_icon()
	if (ismob(src.loc))
		var/mob/M = src.loc
		M.update_inv_head()

/obj/item/clothing/head/clothing_class()
	return "helmet"

///////////////////////////////////////////////////////////////////////
//Mask
ABSTRACT_TYPE(/obj/item/clothing/mask)
	name = "mask"
	icon = 'icons/obj/item/clothing/masks.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/clothing/lefthand_masks.dmi',
		BP_R_HAND = 'icons/mob/items/clothing/righthand_masks.dmi'
		)
	species_sprite_adaption_type = WORN_MASK
	slot_flags = SLOT_MASK
	drop_sound = 'sound/items/drop/hat.ogg'
	pickup_sound = 'sound/items/pickup/hat.ogg'
	body_parts_covered = FACE|EYES
	sprite_sheets = list(
		BODYTYPE_TAJARA = 'icons/mob/species/tajaran/mask.dmi',
		BODYTYPE_UNATHI = 'icons/mob/species/unathi/mask.dmi'
		)

	species_restricted = list("exclude",BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM,BODYTYPE_VAURCA_BULWARK, BODYTYPE_TESLA_BODY)

	var/voicechange = 0
	var/list/say_messages
	var/list/say_verbs
	var/down_gas_transfer_coefficient = 0
	var/down_body_parts_covered = 0
	var/down_item_flags = 0
	var/down_flags_inv = 0
	var/adjustable = FALSE
	var/hanging = 0

	var/has_blood_overlay = TRUE
	/// Overlay index used when worn in the face slot.
	var/mob_wear_layer = FACEMASK_LAYER

/obj/item/clothing/mask/Initialize()
	. = ..()
	if(adjustable)
		action_button_name = "Adjust Mask"
		verbs += /obj/item/clothing/mask/proc/adjust_mask

/obj/item/clothing/mask/update_clothing_icon()
	if (ismob(src.loc))
		var/mob/M = src.loc
		M.update_inv_wear_mask()

/obj/item/clothing/mask/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "You can <b>Alt-Click</b> to toggle whether it layers under or over your suit."

/obj/item/clothing/mask/verb/change_layer()
	set category = "Object.Equipped"
	set name = "Change Face Layer"
	set src in usr

	handle_change_layer(usr)

/obj/item/clothing/mask/AltClick(mob/user)
	handle_change_layer(user)

/obj/item/clothing/mask/proc/handle_change_layer(mob/user)
	if(use_check_and_message(user))
		return

	if(mob_wear_layer == FACEMASK_LAYER)
		mob_wear_layer = FACEMASK_LAYER_ALT
	else
		mob_wear_layer = FACEMASK_LAYER
	to_chat(user, SPAN_NOTICE("\The [src] will now layer [mob_wear_layer == FACEMASK_LAYER_ALT ? "under" : "over"] your suit."))
	update_clothing_icon()

/obj/item/clothing/mask/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/I = ..()
	if(blood_DNA && has_blood_overlay && !(slot in H.held_item_slots))
		var/image/bloodsies = image(H.species.blood_mask, "maskblood")
		bloodsies.color = blood_color
		bloodsies.appearance_flags = RESET_ALPHA
		I.AddOverlays(bloodsies)
	return I

/obj/item/clothing/mask/proc/filter_air(datum/gas_mixture/air)
	return

/obj/item/clothing/mask/proc/adjust_mask(mob/user, var/self = TRUE)
	set name = "Adjust Mask"
	set category = "Object.Equipped"
	set src in usr

	if(!adjustable)
		return

	if(self)
		if(use_check_and_message(user))
			return
	else
		if(use_check_and_message(user, USE_ALLOW_NON_ADJACENT))
			return

	hanging = !hanging

	if(hanging)
		gas_transfer_coefficient = down_gas_transfer_coefficient
		body_parts_covered = down_body_parts_covered
		adjust_sprites()
		item_flags = down_item_flags
		flags_inv = down_flags_inv
		if(self)
			lower_message(user)
	else
		gas_transfer_coefficient = initial(gas_transfer_coefficient)
		body_parts_covered = initial(body_parts_covered)
		adjust_sprites()
		item_flags = initial(item_flags)
		flags_inv = initial(flags_inv)
		if(self)
			raise_message(user)
	usr.update_action_buttons()
	update_clothing_icon()

/obj/item/clothing/mask/proc/adjust_sprites()
	if(hanging)
		icon_state = "[icon_state]down"
		item_state = "[item_state]down"
	else
		icon_state = initial(icon_state)
		item_state = initial(item_state)

/obj/item/clothing/mask/proc/lower_message(mob/user)
	user.visible_message("<b>[visual_actor(user)]</b> pulls \the [src] down to hang around their neck.", SPAN_NOTICE("You pull \the [src] down to hang around your neck."))

/obj/item/clothing/mask/proc/raise_message(mob/user)
	user.visible_message("<b>[visual_actor(user)]</b> pulls \the [src] up to cover their face.", SPAN_NOTICE("You pull \the [src] up to cover your face."))

/obj/item/clothing/mask/attack_self(mob/user)
	if(adjustable)
		adjust_mask(user)

///////////////////////////////////////////////////////////////////////
//Shoes
ABSTRACT_TYPE(/obj/item/clothing/shoes)
	name = "shoes"
	desc = "Comfortable-looking shoes."
	species_sprite_adaption_type = WORN_SHOES
	gender = PLURAL //Carn: for grammarically correct text-parsing
	siemens_coefficient = 0.9
	body_parts_covered = FEET
	slot_flags = SLOT_FEET
	var/blood_overlay_type = "shoe"
	drop_sound = 'sound/items/drop/shoes.ogg'
	pickup_sound = 'sound/items/pickup/shoes.ogg'
	equip_sound = 'sound/items/equip/sneakers.ogg'

	var/can_hold_knife
	var/footstep = 1
	var/obj/item/holding

	var/shoes_under_pants = 0

	permeability_coefficient = 0.50
	force = 0
	var/overshoes = 0
	species_restricted = list("exclude",BODYTYPE_UNATHI,BODYTYPE_TAJARA,BODYTYPE_VAURCA,BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM, BODYTYPE_TESLA_BODY)
	var/silent = 0
	var/last_trip = 0

/obj/item/clothing/shoes/Destroy()
	QDEL_NULL(holding)
	return ..()

/obj/item/clothing/shoes/proc/draw_knife()
	set name = "Draw Boot Knife"
	set desc = "Pull out your boot knife."
	set category = "Object.Held"
	set src in usr

	if(use_check_and_message(usr))
		return

	holding.forceMove(get_turf(usr))

	if(usr.put_in_hands(holding))
		usr.visible_message(SPAN_DANGER("\The [visual_actor(usr)] pulls \a [holding] out of their boot!"))
		holding = null
		playsound(get_turf(src), 'sound/weapons/holster/unholster_knife.ogg', 25)
	else
		to_chat(usr, SPAN_WARNING("Your need an empty, unbroken hand to do that."))
		holding.forceMove(src)

	if(!holding)
		verbs -= /obj/item/clothing/shoes/proc/draw_knife

	update_icon()
	return


/obj/item/clothing/shoes/attackby(obj/item/attacking_item, mob/user)
	if(can_hold_knife && is_type_in_list(attacking_item, list(/obj/item/material/shard, /obj/item/material/kitchen/utensil, /obj/item/material/knife)))
		if(holding)
			to_chat(user, SPAN_WARNING("\The [src] is already holding \a [holding]."))
			return
		user.unEquip(attacking_item)
		attacking_item.forceMove(src)
		holding = attacking_item
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] shoves \the [attacking_item] into \the [src]."))
		playsound(get_turf(src), 'sound/weapons/holster/holster_knife.ogg', 25)
		verbs |= /obj/item/clothing/shoes/proc/draw_knife
		update_icon()
	else
		return ..()

/obj/item/clothing/shoes/verb/toggle_layer()
	set name = "Switch Shoe Layer"
	set category = "Object.Equipped"
	set src in usr

	handle_toggle_layer(usr)

/obj/item/clothing/shoes/AltClick(user)
	handle_toggle_layer(user)

/obj/item/clothing/shoes/proc/handle_toggle_layer(mob/user)
	if(use_check_and_message(user))
		return

	if(shoes_under_pants == -1)
		to_chat(user, SPAN_NOTICE("[src] cannot be worn above your suit!"))
		return
	shoes_under_pants = !shoes_under_pants
	update_icon()
	update_clothing_icon()

/obj/item/clothing/shoes/update_icon()
	ClearOverlays()
	if(holding)
		AddOverlays(overlay_image(icon, "[initial(icon_state)]_knife", flags=RESET_COLOR))
	if(ismob(usr))
		var/mob/M = usr
		M.update_inv_shoes()
	return ..()

/obj/item/clothing/shoes/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/I = ..()
	if(blood_DNA && !(slot in H.held_item_slots))
		for(var/limb_tag in list(BP_L_FOOT, BP_R_FOOT))
			var/obj/item/organ/external/E = H.get_organ(limb_tag)
			if(E && !E.is_stump())
				var/image/bloodsies = image(H.species.blood_mask, "shoeblood_[E.limb_name]")
				bloodsies.color = blood_color
				bloodsies.appearance_flags = RESET_ALPHA
				I.AddOverlays(bloodsies)
	return I

/obj/item/clothing/shoes/proc/handle_movement(var/turf/walking, var/running)
	return

/obj/item/clothing/shoes/update_clothing_icon()
	if (ismob(src.loc))
		var/mob/M = src.loc
		M.update_inv_shoes()

/obj/item/clothing/shoes/proc/trip_up(var/turf/walking, var/running)
	if(!running)
		if(footstep >= 2)
			footstep = 0
		else
			footstep++
	else
		if(prob(5))
			if(last_trip <= world.time - 20) //So you don't trip immediately after.
				last_trip = world.time
				if(ismob(loc))
					var/mob/M = loc
					M.Weaken(3)
					to_chat(M, SPAN_WARNING("You trip from running in \the [src]!"))
			return

/obj/item/clothing/shoes/clothing_class()
	return "shoes"

/obj/item/clothing/shoes/clean_blood()
	. = ..()
	track_footprint = 0

///////////////////////////////////////////////////////////////////////
//Suit
ABSTRACT_TYPE(/obj/item/clothing/suit)
	icon = 'icons/obj/item/clothing/suits.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/clothing/lefthand_suit.dmi',
		BP_R_HAND = 'icons/mob/items/clothing/righthand_suit.dmi'
		)
	sprite_sheets = list(
		BODYTYPE_VAURCA_BULWARK = 'icons/mob/species/bulwark/suit.dmi'
	)
	name = "suit"
	species_sprite_adaption_type = WORN_SUIT
	body_parts_covered = UPPER_TORSO|LOWER_TORSO|ARMS|LEGS
	allowed = list(/obj/item/tank/emergency_oxygen)
	armor = null
	slot_flags = SLOT_OCLOTHING
	siemens_coefficient = 0.9
	w_class = WEIGHT_CLASS_NORMAL
	species_restricted = list("exclude",BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM,BODYTYPE_TESLA_BODY)
	valid_accessory_slots = list(ACCESSORY_SLOT_ARMBAND, ACCESSORY_SLOT_GENERIC, ACCESSORY_SLOT_CAPE, ACCESSORY_SLOT_UTILITY_MINOR, ACCESSORY_SLOT_RADIO)

	var/fire_resist = T0C+100
	var/blood_overlay_type = "suit"
	var/protects_against_weather = FALSE

/obj/item/clothing/suit/return_own_image()
	var/image/our_image
	if(contained_sprite)
		auto_adapt_species(src)
		var/state = "[icon_state][WORN_SUIT]"
		our_image = image(icon_override || icon, state)
	else if(icon_override)
		our_image = image(icon_override, icon_state)
	else if(item_icons && (slot_head_str in item_icons))
		our_image = image(item_icons[slot_head_str], icon_state)
	else
		our_image = image(INV_SUIT_DEF_ICON, icon_state)
	our_image.color = color
	return our_image

/obj/item/clothing/suit/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/I = ..()
	if(slot in H.held_item_slots)
		for(var/obj/item/clothing/accessory/A in accessories)
			A.accessory_mob_overlay.ClearOverlays()
	else
		for(var/obj/item/clothing/accessory/A in accessories)
			var/image/accessory_image = A.get_accessory_mob_overlay(H, FALSE)
			I.AddOverlays(accessory_image)
		if(attached_radio)
			var/radio_state = attached_radio.item_state ? attached_radio.item_state : attached_radio.icon_state
			I.AddOverlays(attached_radio.get_mob_overlay(H, attached_radio.icon, "[radio_state][WORN_WRISTS]", slot_wrists_str))

		if(blood_DNA)
			var/image/bloodsies = image(icon = H.species.blood_mask, icon_state = "[blood_overlay_type]blood")
			bloodsies.color = blood_color
			I.AddOverlays(bloodsies)
	return I

/obj/item/clothing/suit/update_clothing_icon()
	if (ismob(src.loc))
		var/mob/M = src.loc
		M.update_inv_wear_suit()

/obj/item/clothing/suit/clothing_class()
	return "suit"

///////////////////////////////////////////////////////////////////////
//Under clothing
ABSTRACT_TYPE(/obj/item/clothing/under)
	icon = 'icons/obj/item/clothing/uniforms.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/clothing/lefthand_uniforms.dmi',
		BP_R_HAND = 'icons/mob/items/clothing/righthand_uniforms.dmi'
		)
	sprite_sheets = list(
		BODYTYPE_VAURCA_BULWARK = 'icons/mob/species/bulwark/uniform.dmi'
	)
	name = "under"
	body_parts_covered = UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	permeability_coefficient = 0.90
	slot_flags = SLOT_ICLOTHING
	tearable = TRUE
	armor = null
	w_class = WEIGHT_CLASS_NORMAL
	equip_sound = 'sound/items/equip/jumpsuit.ogg'

	///SUIT_NO_SENSORS = No sensors, SUIT_HAS_SENSORS = Sensors, SUIT_LOCKED_SENSORS = Locked sensors
	var/has_sensor = SUIT_HAS_SENSORS

	///SUIT_SENSOR_OFF = Off, SUIT_SENSOR_BINARY = Report living/dead, SUIT_SENSOR_VITAL = Report detailed damages, SUIT_SENSOR_TRACKING = Report location
	var/sensor_mode = SUIT_SENSOR_OFF

	var/displays_id = 1

	///0 = unrolled, 1 = rolled, -1 = cannot be toggled
	var/rolled_down = -1

	///0 = unrolled, 1 = rolled, -1 = cannot be toggled
	var/rolled_sleeves = -1

	///If set, rolling up sleeves/rolling down will use this icon state instead of initial().
	var/initial_icon_override

	species_restricted = list("exclude",BODYTYPE_VAURCA_BREEDER,BODYTYPE_VAURCA_WARFORM,BODYTYPE_GOLEM, BODYTYPE_TESLA_BODY)

	///Convenience var for defining the icon state for the overlay used when the clothing is worn. Also used by rolling/unrolling.
	var/worn_state = null

	valid_accessory_slots = list(ACCESSORY_SLOT_UTILITY, ACCESSORY_SLOT_UTILITY_MINOR, ACCESSORY_SLOT_ARMBAND, ACCESSORY_SLOT_GENERIC, ACCESSORY_SLOT_CAPE, ACCESSORY_SLOT_PANTS, ACCESSORY_SLOT_RADIO)
	restricted_accessory_slots = list(ACCESSORY_SLOT_UTILITY)

/obj/item/clothing/under/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(has_sensor)
		switch(src.sensor_mode)
			if(SUIT_SENSOR_OFF)
				. += "Its sensors appear to be disabled."
			if(SUIT_SENSOR_BINARY)
				. += "Its binary life sensors appear to be enabled."
			if(SUIT_SENSOR_VITAL)
				. += "Its vitals tracker appears to be enabled."
			if(SUIT_SENSOR_TRACKING)
				. += "Its vitals tracker and tracking beacon appear to be enabled."

/obj/item/clothing/under/attack_hand(var/mob/user)
	if(LAZYLEN(accessories))
		..()
	if ((ishuman(usr) || issmall(usr)) && src.loc == user)
		return
	..()

/obj/item/clothing/under/Initialize()
	. = ..()
	if(has_sensor)
		src.verbs += /obj/item/clothing/under/proc/toggle
	if(worn_state)
		LAZYINITLIST(item_state_slots)
		item_state_slots[slot_w_uniform_str] = worn_state
	else
		worn_state = icon_state

	//autodetect rollability. now working with contained sprites!
	var/icon/under_icon = INV_W_UNIFORM_DEF_ICON
	if(rolled_down < 0 || rolled_sleeves < 0)
		if(contained_sprite)
			under_icon = icon
		else if(icon_override)
			under_icon = icon_override
		else if(item_icons && item_icons[slot_w_uniform_str])
			under_icon = item_icons[slot_w_uniform_str]

	if(rolled_down < 0)
		if("[worn_state]_d[contained_sprite ? "_un" : "_s"]" in icon_states(under_icon))
			rolled_down = 0
			verbs += /obj/item/clothing/under/proc/rollsuit
	if(rolled_sleeves < 0)
		if("[worn_state]_r[contained_sprite ? "_un" : "_s"]" in icon_states(under_icon))
			rolled_sleeves = 0
			verbs += /obj/item/clothing/under/proc/rollsleeves

/obj/item/clothing/under/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/I = ..()
	if(slot in H.held_item_slots)
		for(var/obj/item/clothing/accessory/A in accessories)
			A.accessory_mob_overlay.ClearOverlays()
	else
		for(var/obj/item/clothing/accessory/A in accessories)
			var/image/accessory_image = A.get_accessory_mob_overlay(H, FALSE)
			I.AddOverlays(accessory_image)
		if(attached_radio)
			var/radio_state = attached_radio.item_state ? attached_radio.item_state : attached_radio.icon_state
			I.AddOverlays(attached_radio.get_mob_overlay(H, attached_radio.icon, "[radio_state][WORN_WRISTS]", slot_wrists_str))

		if(blood_DNA)
			var/image/bloodsies = image(icon = H.species.blood_mask, icon_state = "uniformblood")
			bloodsies.color = blood_color
			I.AddOverlays(bloodsies)
	return I

/obj/item/clothing/under/proc/update_rolldown_status()
	var/mob/living/carbon/human/H
	if(istype(src.loc, /mob/living/carbon/human))
		H = src.loc

	var/icon/under_icon
	if(contained_sprite)
		under_icon = icon
	else if(icon_override)
		under_icon = icon_override
	else if(H && sprite_sheets && sprite_sheets[H.species.get_bodytype()])
		under_icon = sprite_sheets[H.species.get_bodytype()]
	else if(item_icons && item_icons[slot_w_uniform_str])
		under_icon = item_icons[slot_w_uniform_str]
	else
		under_icon = INV_W_UNIFORM_DEF_ICON

	// The _s is because the icon update procs append it.
	if(("[worn_state]_d[contained_sprite ? "_un" : "_s"]") in icon_states(under_icon))
		if(rolled_down != 1)
			rolled_down = 0
	else
		rolled_down = -1
	if(H) update_clothing_icon()

/obj/item/clothing/under/proc/update_rollsleeves_status()
	var/mob/living/carbon/human/H
	if(istype(src.loc, /mob/living/carbon/human))
		H = src.loc

	var/icon/under_icon
	if(contained_sprite)
		under_icon = icon
	else if(icon_override)
		under_icon = icon_override
	else if(H && sprite_sheets && sprite_sheets[H.species.get_bodytype(H)])
		under_icon = sprite_sheets[H.species.get_bodytype(H)]
	else if(item_icons && item_icons[slot_w_uniform_str])
		under_icon = item_icons[slot_w_uniform_str]
	else
		under_icon = INV_W_UNIFORM_DEF_ICON

	// The _s is because the icon update procs append it.
	if(("[worn_state]_r[contained_sprite ? "_un" : "_s"]") in icon_states(under_icon))
		if(rolled_sleeves != 1)
			rolled_sleeves = 0
	else
		rolled_sleeves = -1
	if(H) update_clothing_icon()

/obj/item/clothing/under/return_own_image()
	var/image/our_image
	if(contained_sprite)
		auto_adapt_species(src)
		var/state = "[item_state][WORN_UNDER]"
		our_image = image(icon_override || icon, state)
	else if(icon_override)
		our_image = image(icon_override, icon_state)
	else if(item_icons && (slot_head_str in item_icons))
		our_image = image(item_icons[slot_head_str], icon_state)
	else
		our_image = image((icon ? icon : INV_W_UNIFORM_DEF_ICON), icon_state)
	our_image.color = color
	return our_image

/obj/item/clothing/under/update_clothing_icon()
	if(ismob(src.loc))
		var/mob/M = src.loc
		M.update_inv_w_uniform()
		playsound(M, SFX_RUSTLE, 15, TRUE, SILENCED_SOUND_EXTRARANGE, ignore_walls = FALSE)

/obj/item/clothing/under/proc/set_sensors(mob/user as mob, mob/living/carbon/human/strip_target)
	var/mob/M = user
	if (isobserver(M) || user.incapacitated())
		return
	if(has_sensor >= SUIT_LOCKED_SENSORS)
		to_chat(user, "The controls are locked.")
		return 0
	if(has_sensor <= SUIT_NO_SENSORS)
		to_chat(user, "This suit does not have any sensors.")
		return 0

	var/switchMode = tgui_input_list(user, "Select a sensor mode.", "Suit Sensor Mode", SUIT_SENSOR_MODES)
	if(!(switchMode in SUIT_SENSOR_MODES) || QDELETED(src) || user.incapacitated() || has_sensor != SUIT_HAS_SENSORS)
		return
	if(strip_target && (!strip_target.can_strip(user) || strip_target.w_uniform != src || strip_target.is_strip_slot_obscured(slot_w_uniform_str)))
		return
	if(get_dist(user, src) > 1)
		to_chat(user, "You have moved too far away.")
		return
	sensor_mode = SUIT_SENSOR_MODES[switchMode]

	if (src.loc == user)
		switch(sensor_mode)
			if(SUIT_SENSOR_OFF)
				user.visible_message("[visual_actor(user)] adjusts the tracking sensor on [get_pronoun("him")] [src.name].", "You disable your suit's remote sensing equipment.")
			if(SUIT_SENSOR_BINARY)
				user.visible_message("[visual_actor(user)] adjusts the tracking sensor on [get_pronoun("him")] [src.name].", "Your suit will now report your pulse.")
			if(SUIT_SENSOR_VITAL)
				user.visible_message("[visual_actor(user)] adjusts the tracking sensor on [get_pronoun("him")] [src.name].", "Your suit will now report your pulse and vital lifesigns.")
			if(SUIT_SENSOR_TRACKING)
				user.visible_message("[visual_actor(user)] adjusts the tracking sensor on [get_pronoun("him")] [src.name].", "Your suit will now report your pulse, vital lifesigns, and your coordinate position.")
	else if (ismob(src.loc))
		if(sensor_mode == SUIT_SENSOR_OFF)
			user.visible_message(SPAN_WARNING("[visual_actor(user)] disables [visual_actor(src.loc)]'s remote sensing equipment."), "You disable [visual_actor(src.loc)]'s remote sensing equipment.")
		else
			user.visible_message("[visual_actor(user)] adjusts the tracking sensor on [visual_actor(src.loc)]'s [src.name].", "You adjust [visual_actor(src.loc)]'s sensors.")
	else
		user.visible_message("[visual_actor(user)] adjusts the tracking sensor on [src]", "You adjust the sensor on [src].")

/obj/item/clothing/under/emp_act(severity)
	..()
	var/new_mode
	switch(severity)
		if (2)
			new_mode = pick(75;SUIT_SENSOR_OFF, 15;SUIT_SENSOR_BINARY, 10;SUIT_SENSOR_VITAL)
		if (1)
			new_mode = pick(50;SUIT_SENSOR_OFF, 25;SUIT_SENSOR_BINARY, 20;SUIT_SENSOR_VITAL, 5;SUIT_SENSOR_TRACKING)

	sensor_mode = new_mode

/obj/item/clothing/under/proc/toggle()
	set name = "Toggle Suit Sensors"
	set category = "Object.Equipped"
	set src in usr
	set_sensors(usr)

/obj/item/clothing/under/proc/rollsuit()
	set name = "Roll Up/Down Jumpsuit"
	set category = "Object.Equipped"
	set src in usr
	if(!istype(usr, /mob/living)) return
	if(usr.stat) return

	if(rolled_down == -1)
		to_chat(usr, SPAN_NOTICE("You cannot roll down \the [src]!"))
	if((rolled_sleeves == 1) && !(rolled_down))
		rolled_sleeves = 0
	update_rolldown_status()

	rolled_down = !rolled_down
	handle_rollsuit(usr)

/obj/item/clothing/under/proc/handle_rollsuit(mob/user)
	if(rolled_down)
		body_parts_covered &= LOWER_TORSO|LEGS|FEET
		if(contained_sprite || !LAZYLEN(item_state_slots))
			if(initial_icon_override)
				item_state = "[initial_icon_override]_d"
			else
				item_state = "[initial(item_state)]_d"
		else
			item_state_slots[slot_w_uniform_str] = "[worn_state]_d"
		if(user)
			to_chat(user, SPAN_NOTICE("You roll down \the [src]."))
	else
		body_parts_covered = initial(body_parts_covered)
		if(contained_sprite || !LAZYLEN(item_state_slots))
			if(initial_icon_override)
				item_state = initial_icon_override
			else
				item_state = initial(item_state)
		else
			item_state_slots[slot_w_uniform_str] = "[worn_state]"
		if(user)
			to_chat(user, SPAN_NOTICE("You roll up \the [src]."))
	update_clothing_icon()

/obj/item/clothing/under/proc/rollsleeves()
	set name = "Roll Up/Down Sleeves"
	set category = "Object.Equipped"
	set src in usr
	if(!istype(usr, /mob/living)) return
	if(usr.stat) return

	if(rolled_sleeves == -1)
		to_chat(usr, SPAN_NOTICE("You cannot roll up \the [src]'s sleeves!"))
		return
	if(rolled_down == 1)
		to_chat(usr, SPAN_NOTICE("You must roll up \the [src] first!"))
		return
	update_rollsleeves_status()

	rolled_sleeves = !rolled_sleeves
	handle_rollsleeves(usr)

/obj/item/clothing/under/proc/handle_rollsleeves(mob/user)
	if(rolled_sleeves)
		body_parts_covered &= ~(ARMS|HANDS)
		if(contained_sprite || !LAZYLEN(item_state_slots))
			if(initial_icon_override)
				item_state = "[initial_icon_override]_r"
			else
				item_state = "[initial(item_state)]_r"
		else
			item_state_slots[slot_w_uniform_str] = "[worn_state]_r"
		if(user)
			to_chat(user, SPAN_NOTICE("You roll up \the [src]'s sleeves."))
	else
		body_parts_covered = initial(body_parts_covered)
		if(contained_sprite || !LAZYLEN(item_state_slots))
			if(initial_icon_override)
				item_state = initial_icon_override
			else
				item_state = initial(item_state)
		else
			item_state_slots[slot_w_uniform_str] = "[worn_state]"
		if(user)
			to_chat(user, SPAN_NOTICE("You roll down \the [src]'s sleeves."))
	update_clothing_icon()

/obj/item/clothing/under/clothing_class()
	return "uniform"

//Rings

ABSTRACT_TYPE(/obj/item/clothing/ring)
	name = "ring"
	w_class = WEIGHT_CLASS_TINY
	icon = 'icons/obj/item/clothing/gloves/rings.dmi'
	contained_sprite = TRUE
	species_sprite_adaption_type = WORN_GLOVES
	slot_flags = SLOT_GLOVES
	gender = NEUTER
	drop_sound = 'sound/items/drop/ring.ogg'
	pickup_sound = 'sound/items/pickup/ring.ogg'
	var/undergloves = TRUE

/obj/item/clothing/proc/clothing_class()
	return "clothing"
