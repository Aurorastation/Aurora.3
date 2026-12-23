/* Beds... get your mind out of the gutter, they're for sleeping!
 * Contains:
 * * Beds
 * * Roller beds
 */

/*
 * Beds
 */

#define CACHE_TYPE_PADDING "padding"
#define CACHE_TYPE_OVER "over"
#define CACHE_TYPE_PADDING_OVER "padding_over"
#define CACHE_TYPE_ARMREST "armrest"
#define CACHE_TYPE_PADDING_ARMREST "padding_armrest"
#define CACHE_TYPE_SPECIAL "special" // Currently being used for shuttle chair special buckles.

/obj/structure/bed
	name = "bed"
	desc = "This is used to lie in, sleep in or strap on."
	icon = 'icons/obj/structure/beds.dmi'
	icon_state = "bed"
	anchored = TRUE
	buckle_dir = SOUTH
	buckle_lying = 1
	surface_height = 8
	build_amt = 2
	supports_painting = TRUE
	pass_flags_self = PASSTABLE
	var/singleton/material/padding_material

	var/base_icon = "bed"
	var/buckling_sound = 'sound/effects/buckle.ogg'

	/// Used for paint gun and preset colours. I know this name sucks.
	var/painted_colour

	var/can_dismantle = TRUE
	var/can_pad = TRUE

	var/makes_rolling_sound = FALSE
	/// Set to null if you don't want people to pick this up.
	var/held_item = null
	slowdown = 2.5

	var/driving = FALSE // Shit for wheelchairs. Doesn't really get used here, but it's for code cleanliness.
	var/propelled = 0 // Check for fire-extinguisher-driven chairs

/obj/structure/bed/mechanics_hints()
	. = list()
	. += ..()
	. += "Click-drag yourself (or anyone) to this to buckle in."
	. += "Click on this with an empty hand to undo the buckles."
	. += "Anyone with restraints, such as handcuffs, will not be able to unbuckle themselves. They must use the Resist button, or verb, to break free of \
	the buckles instead."
	. += "To unbuckle people as a stationbound, click the bed with an empty gripper."
	if(held_item)
		. += "Click-drag this onto yourself to pick it up, remove an attached item, or to change the IV flow rate."
		. += "Vitals monitors, blood bags, beakers, bottles, and medical scans can be attached by clicking this with the object in your active hand."
		. += "ALT+click this to lock or unlock it in place."

/obj/structure/bed/assembly_hints()
	. = list()
	. += ..()
	if(!padding_material)
		. += "It could be padded with <b>cloth or leather</b>."

/obj/structure/bed/disassembly_hints()
	. = list()
	. += ..()
	if(padding_material)
		. += "Its padding has visible seams that could be <b>cut</b>."
	. += "It is held together by a couple of <b>bolts</b>."

/obj/structure/bed/Initialize()
	. = ..()
	LAZYADD(can_buckle, /mob/living)
	generate_strings()

/obj/structure/bed/New(newloc, new_material = MATERIAL_STEEL, new_padding_material, new_painted_colour)
	..(newloc)
	material = SSmaterials.get_material_by_id(new_material)
	if(!istype(material))
		qdel(src)
		return
	if(new_padding_material)
		padding_material = SSmaterials.get_material_by_id(new_padding_material)
	if(new_painted_colour)
		painted_colour = new_painted_colour
	update_icon()

/obj/structure/bed/unbuckle()
	. = ..()
	var/mob/living/occupant = .
	if(istype(occupant) && occupant.has_body_heat() && !occupant.cloaked)
		var/temperature = occupant.stat == DEAD ? occupant.corpse_temperature : occupant.bodytemperature
		var/ambient = thermal_ambient()
		if(temperature > ambient)
			leave_thermal_trace(ambient + (temperature - ambient) * 0.5, 25 SECONDS, 0.45)

/obj/structure/bed/buckle(mob/living/M)
	. = ..()
	if(. && buckling_sound)
		playsound(src, buckling_sound, 20)

// Reuse the cache/code from stools, todo maybe unify.
/obj/structure/bed/update_icon()
	// Prep icon.
	icon_state = ""
	ClearOverlays()
	// Base icon.

	generate_overlay_cache(material) //Generate base icon cache
	// Padding overlay.
	if(padding_material)
		generate_overlay_cache(padding_material, CACHE_TYPE_PADDING, apply_painted_colour = TRUE)
	update_emissive_block()

/obj/structure/bed/proc/generate_overlay_cache(var/new_material, var/cache_type, var/cache_layer = layer, var/apply_painted_colour = FALSE) // Cache type refers to what cache we're making. Material type refers if we're taking from the padding or the chair material itself.
	var/singleton/material/overlay_material = new_material
	var/list/furniture_cache = SSicon_cache.furniture_cache
	var/cache_key = "[base_icon]-[overlay_material.name]" // Basically, generates a cache key for an overlay.
	if(cache_type)
		cache_key += "-[cache_type]"
		if(painted_colour && apply_painted_colour)
			cache_key += "-[painted_colour]"
		else if(overlay_material.icon_colour)
			cache_key += "-[overlay_material.icon_colour]"
	if(!furniture_cache[cache_key]) // Check for cache key. Generate if image does not exist yet.
		var/cache_icon_state = cache_type ? "[base_icon]_[cache_type]" : "[base_icon]" // Modularized. Just change cache_type when calling the proc if you ever wanted to add a different overlay. Not like you'd need to.
		var/image/I =  image(icon, cache_icon_state, layer = cache_layer) // Generate the icon.
		if(material_alteration & MATERIAL_ALTERATION_COLOR)
			if(painted_colour && apply_painted_colour) // apply_painted_color, when you only want the padding to be painted, NOT the chair itself.
				I.color = painted_colour
			else if(overlay_material.icon_colour) // Either that, or just fall back on the regular material color.
				I.color = overlay_material.icon_colour
		furniture_cache[cache_key] = I
	AddOverlaysWithEmissiveBlocker(furniture_cache[cache_key]) // Use image from cache key!

/obj/structure/bed/proc/generate_strings(padding_update = FALSE)
	if(material_alteration & MATERIAL_ALTERATION_NAME)
		// pad addition/removal is the only instance we change the name after initialize, in which case we'll need the initial name to avoid "steel steel steel chair"s
		var/base_name = padding_update ? initial(name) : name
		name = "[padding_material ? "[padding_material.adjective_name] padded " : ""][material?.adjective_name] [base_name]"

	if(material_alteration & MATERIAL_ALTERATION_DESC)
		desc = initial(desc)
		desc += padding_material ? " It's made of [material?.use_name] and covered with [padding_material.use_name][painted_colour ? ", colored in <font color='[painted_colour]'>[painted_colour]</font>" : ""]." : " It's made of [material?.use_name]." //Yeah plain hex codes suck but at least it's a little funny and less of a headache for players.

/obj/structure/bed/proc/set_colour(new_colour)
	if(padding_material)
		var/last_colour = painted_colour
		painted_colour = new_colour
		return painted_colour != last_colour

/obj/structure/bed/forceMove(atom/destination)
	. = ..()
	if(buckled)
		buckled.forceMove(destination)

/obj/structure/bed/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
			return
		if(2.0)
			if (prob(50))
				qdel(src)
				return
		if(3.0)
			if (prob(5))
				qdel(src)
				return

/obj/structure/bed/grab_attack(obj/item/grab/G, mob/user)
	var/mob/living/grabbed = G.grabbed
	if(!istype(grabbed))
		return FALSE
	user.visible_message(SPAN_NOTICE("[user] attempts to buckle [grabbed] into \the [src]!"))
	if(do_after(user, 2 SECONDS, grabbed, DO_UNIQUE))
		if(grabbed != G.grabbed)
			return FALSE
		grabbed.forceMove(loc)
		spawn(0)
			if(buckle(grabbed, user))
				grabbed.visible_message(\
					SPAN_DANGER("[grabbed.name] is buckled to [src] by [user.name]!"),\
					SPAN_DANGER("You are buckled to [src] by [user.name]!"),\
					SPAN_NOTICE("You hear metal clanking."))
		qdel(G)
		return TRUE
	return FALSE

/obj/structure/bed/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(can_dismantle)
			dismantle(attacking_item, user)
	else if(istype(attacking_item,/obj/item/stack))
		if(!can_pad)
			return
		if(padding_material)
			to_chat(user, "\The [src] is already padded.")
			return
		var/obj/item/stack/C = attacking_item
		if(C.get_amount() < 1) // How??
			to_chat(user, SPAN_WARNING("You don't have enough [C]!"))
			qdel(C)
			return
		var/padding_type //This is awful but it needs to be like this until tiles are given a material var.
		if(istype(attacking_item,/obj/item/stack/tile/carpet))
			padding_type = "carpet"
		else if(istype(attacking_item,/obj/item/stack/material))
			var/obj/item/stack/material/M = attacking_item
			if(M.material && (M.material.flags & MATERIAL_PADDING))
				padding_type = M.material.type
		if(!padding_type)
			to_chat(user, "You cannot pad \the [src] with that.")
			return
		C.use(1)
		if(!istype(src.loc, /turf))
			user.drop_from_inventory(src)
			src.forceMove(get_turf(src))
		to_chat(user, "You add padding to \the [src].")
		add_padding(padding_type)
		return

	else if (attacking_item.tool_behaviour == TOOL_WIRECUTTER)
		if(!can_pad)
			return
		if(!padding_material)
			to_chat(user, "\The [src] has no padding to remove.")
			return
		to_chat(user, "You remove the padding from \the [src].")
		playsound(src, 'sound/items/Wirecutter.ogg', 100, 1)
		painted_colour = null
		remove_padding()

	else if (attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(anchored)
			anchored = FALSE
			to_chat(user, "You unfasten \the [src] from floor.")
		else
			anchored = TRUE
			to_chat(user, "You fasten \the [src] to the floor.")
		playsound(src, 'sound/items/Screwdriver.ogg', 100, 1)

	else if(istype(attacking_item, /obj/item/gripper) && buckled)
		var/obj/item/gripper/G = attacking_item
		if(!G.wrapped)
			user_unbuckle(user)

	else if(istype(attacking_item, /obj/item/disk))
		user.drop_from_inventory(attacking_item, get_turf(src))
		attacking_item.pixel_x = 10 //make sure they reach the pillow
		attacking_item.pixel_y = -6

	else if(istype(attacking_item, /obj/item/paint_sprayer))
		return

	else if(!istype(attacking_item, /obj/item/bedsheet))
		..()

/obj/structure/bed/proc/remove_padding()
	if(padding_material)
		padding_material.place_sheet(get_turf(src))
		padding_material = null
		generate_strings(TRUE)
	update_icon()

/obj/structure/bed/proc/add_padding(var/padding_type)
	padding_material = SSmaterials.get_material_by_id(padding_type)
	generate_strings(TRUE)
	update_icon()

/obj/structure/bed/dismantle(obj/item/W, mob/user)
	if(user)
		user.visible_message("<b>[user]</b> begins dismantling \the [src].", SPAN_NOTICE("You begin dismantling \the [src]."))
		if(W.use_tool(src, user, 20, volume = 50))
			user.visible_message("\The [user] dismantles \the [src].", SPAN_NOTICE("You dismantle \the [src]."))
		else
			return FALSE
	if(padding_material)
		padding_material.place_sheet(get_turf(src))
	..()

/obj/structure/bed/Move()
	. = ..()
	if(makes_rolling_sound && has_gravity())
		playsound(src, 'sound/effects/roll.ogg', 50, 1)
	if(buckled && !istype(src, /obj/structure/bed/roller))
		var/mob/living/occupant = buckled
		if(!driving)
			var/footfall_trait_source = REF(src)
			ADD_TRAIT(occupant, TRAIT_NO_FOOTFALL, footfall_trait_source)
			occupant.buckled_to = null
			occupant.Move(src.loc)
			occupant.buckled_to = src
			REMOVE_TRAIT(occupant, TRAIT_NO_FOOTFALL, footfall_trait_source)
			if (occupant && (src.loc != occupant.loc))
				if (propelled)
					for (var/mob/O in src.loc)
						if (O != occupant)
							Collide(O)
				else
					unbuckle()
		else
			if (occupant && (src.loc != occupant.loc))
				src.forceMove(occupant.loc) // Failsafe to make sure the wheelchair stays beneath the occupant after driving

/obj/structure/bed/Collide(atom/A)
	. = ..()
	if(!buckled)
		return

	var/harm_intent = FALSE
	var/obj/item/grab/harm_grab

	if(!propelled && LAZYLEN(grabbed_by))
		for(var/obj/item/grab/G as anything in grabbed_by)
			if(G.grabber.a_intent == I_HURT)
				harm_intent = TRUE
				harm_grab = G
				break

	if(propelled || harm_intent)
		var/mob/living/occupant = unbuckle()
		var/mob/living/grabber = harm_grab.grabber

		if (harm_intent)
			occupant.throw_at(A, 3, 3, grabber)
		else if (propelled)
			occupant.throw_at(A, 3, propelled)

		var/def_zone = ran_zone(occupant)
		occupant.throw_at(A, 3, propelled)
		occupant.apply_effect(6, STUN)
		occupant.apply_effect(6, WEAKEN)
		occupant.apply_effect(6, STUTTER)
		occupant.apply_damage(10, DAMAGE_BRUTE, def_zone)
		playsound(src.loc, "punch", 50, 1, -1)
		if(isliving(A))
			var/mob/living/victim = A
			def_zone = ran_zone(victim)
			victim.apply_effect(6, STUN)
			victim.apply_effect(6, WEAKEN)
			victim.apply_effect(6, STUTTER)
			victim.apply_damage(10, DAMAGE_BRUTE, def_zone)

		if(harm_intent)
			occupant.visible_message(SPAN_DANGER("[grabber] has thrusted \the [name] into \the [A], throwing \the [occupant] out of it!"))
			grabber.attack_log += "\[[time_stamp()]\]<span class='warning'> Crashed [occupant.name]'s ([occupant.ckey]) [name] into \a [A]</span>"
			occupant.attack_log += "\[[time_stamp()]\]<font color='orange'> Thrusted into \a [A] by [grabber.name] ([grabber.ckey]) with \the [name]</font>"
			msg_admin_attack("[grabber.name] ([grabber.ckey]) has thrusted [occupant.name]'s ([occupant.ckey]) [name] into \a [A] (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[grabber.x];Y=[grabber.y];Z=[grabber.z]'>JMP</a>)",ckey=key_name(grabber),ckey_target=key_name(occupant))
		else
			occupant.visible_message(SPAN_DANGER("[occupant] crashed into \the [A]!"))

/obj/structure/bed/psych
	name = "psychiatrist's couch"
	desc = "For prime comfort during psychiatric evaluations."
	icon_state = "psychbed"
	base_icon = "psychbed"

/obj/structure/bed/bunk
	icon_state = "bunkbed"
	base_icon = "bunkbed"

/obj/structure/bed/psych/New(var/newloc)
	..(newloc, MATERIAL_WOOD, MATERIAL_LEATHER)

/obj/structure/bed/padded/New(var/newloc)
	..(newloc, MATERIAL_PLASTIC, MATERIAL_CLOTH)

/obj/structure/bed/padded/bunk
	pixel_y = 16
	var/sleeby_shift = 16

/obj/structure/bed/padded/bunk/post_buckle(atom/movable/MA)
	. = ..()
	if(MA == buckled)
		if(istype(MA, /mob/living))
			var/mob/living/M = MA
			M.old_y = sleeby_shift
		buckled.pixel_y = sleeby_shift
		update_icon()
	else
		if(istype(MA, /mob/living))
			var/mob/living/M = MA
			M.old_y = 0
		MA.pixel_y = 0
		update_icon()

/obj/structure/bed/aqua
	name = "aquabed"
	icon_state = "aquabed"

/obj/structure/bed/aqua/Initialize()
	.=..()
	set_light(1,1,LIGHT_COLOR_CYAN)

/obj/structure/bed/aqua/update_icon()
	return

/*
 * Roller beds
 */
/obj/structure/bed/roller
	name = "roller bed"
	icon = 'icons/obj/rollerbed.dmi'
	icon_state = "standard_down"
	item_state = "rollerbed"
	anchored = FALSE
	surface_height = 0
	makes_rolling_sound = TRUE
	base_icon = "standard"
	held_item = /obj/item/roller
	movable_flags = MOVABLE_FLAG_WHEELED
	var/obj/item/reagent_containers/beaker
	var/obj/item/vitals_monitor/vitals
	var/obj/item/paper/medscan
	var/iv_attached = 0
	var/iv_stand = TRUE
	var/iv_transfer_rate = 4 //Same as max for regular IV drips
	var/iv_transfer_rate_lowerlimit = 0.001
	var/iv_transfer_rate_upperlimit = 4
	var/has_iv_light = TRUE
	var/medscan_view_distance = 2
	var/scan_pixel_offset_y = -7
	var/scan_pixel_offset_x = 0
	var/iv_pixel_offset_y = 7
	var/iv_pixel_offset_x = 0
	//Items that can be attached to an IV
	var/list/accepted_containers = list(
		/obj/item/reagent_containers/blood,
		/obj/item/reagent_containers/glass/beaker,
		/obj/item/reagent_containers/glass/bottle)
	var/patient_shift = 9 //How much are mobs moved up when they are buckled_to.
	/// Fraction of a buckled occupant's effective mass that counts toward pulling load.
	var/buckled_mass_multiplier = 0.5
	slowdown = 0
	surgery_surface = TRUE
	surgery_odds_modifier = -20

/obj/structure/bed/roller/Initialize()
	. = ..()
	LAZYADD(can_buckle, /obj/structure/closet/body_bag)

/obj/structure/bed/roller/Destroy()
	QDEL_NULL(beaker)
	QDEL_NULL(vitals)
	QDEL_NULL(medscan)
	return ..()

/obj/structure/bed/roller/update_icon()
	ClearOverlays()
	vis_contents = list()
	if(density)
		if(anchored)
			icon_state = "[base_icon]_br"
		else
			icon_state = "[base_icon]_up"
	else
		icon_state = "[base_icon]_down"
	if(beaker)
		var/image/iv = image(icon, "iv[iv_attached]")
		var/percentage = round((beaker.reagents.total_volume / beaker.volume) * 100, 25)
		var/image/filling = image(icon, "iv_filling[percentage]")
		filling.color = beaker.reagents.get_color()
		iv.AddOverlays(filling)
		if(percentage < 25)
			iv.AddOverlays(image(icon, "light_low"))
		if(density)
			iv.pixel_y = iv_pixel_offset_y
		AddOverlaysWithEmissiveBlocker(iv)
		if(has_iv_light)
			var/image/light = image(icon, "iv[iv_attached]_l")
			AddOverlaysWithEmissiveBlocker(light)
	if(vitals)
		vitals.update_monitor()
		add_vis_contents(vitals)
	if(medscan)
		var/image/scan = image(icon, "holder_medscan")
		if(!density)
			scan.pixel_y = scan_pixel_offset_y
		AddOverlaysWithEmissiveBlocker(scan)
	update_emissive_block()

/obj/structure/bed/roller/feedback_hints(mob/user, distance, show_extended)
	if(medscan && distance<=medscan_view_distance)
		var/obj/item/paper/H = medscan
		H.show_content(usr)
	.=..()

/obj/structure/bed/roller/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WRENCH || istype(attacking_item, /obj/item/stack) || attacking_item.tool_behaviour == TOOL_WIRECUTTER)
		return 1
	if(istype(attacking_item, /obj/item/vitals_monitor))
		if(vitals)
			to_chat(user, SPAN_WARNING("\The [src] already has a vitals monitor attached!"))
			return
		to_chat(user, SPAN_NOTICE("You attach \the [attacking_item] to \the [src]."))
		user.drop_from_inventory(attacking_item, src)
		vitals = attacking_item
		vitals.bed = src
		update_icon()
		return
	if(iv_stand && !beaker && is_type_in_list(attacking_item, accepted_containers))
		if(!user.unEquip(attacking_item, target = src))
			return
		to_chat(user, SPAN_NOTICE("You attach \the [attacking_item] to \the [src]."))
		beaker = attacking_item
		update_icon()
		return 1
	if(istype(attacking_item, /obj/item/paper/medscan))
		if(medscan)
			to_chat(user, SPAN_WARNING("\The [src] already has a medical scan attached!"))
			return
		to_chat(user, SPAN_NOTICE("You attach \the [attacking_item] to \the [src]."))
		user.drop_from_inventory(attacking_item, src)
		medscan = attacking_item
		update_icon()
		return 1
	..()

/obj/structure/bed/roller/attack_hand(mob/living/user)
	if(beaker && !buckled)
		remove_beaker(user)
	else
		..()

/obj/structure/bed/roller/AltClick(mob/user)
	if(density && !use_check_and_message(user))
		anchored = !anchored
		user.visible_message(SPAN_NOTICE("[user] [anchored ? "locks" : "releases"] \the [src]'s brakes."))
		update_icon()

/obj/structure/bed/roller/proc/collapse()
	if(buckled)
		to_chat(usr, SPAN_WARNING("\The [buckled] is on \the [src]. Remove them first."))
		return
	usr.visible_message(SPAN_NOTICE("<b>[usr]</b> collapses \the [src]."), SPAN_NOTICE("You collapse \the [src]"))
	new held_item(get_turf(src))
	qdel(src)

/obj/structure/bed/roller/process()
	if(!iv_attached || !buckled || !beaker)
		return PROCESS_KILL

	if(SSprocessing.times_fired % 2)
		return

	if(beaker.volume > 0)
		beaker.reagents.trans_to_mob(buckled, min(iv_transfer_rate, beaker.amount_per_transfer_from_this), CHEM_BLOOD)
		update_icon()

/obj/structure/bed/roller/proc/remove_beaker(mob/user)
	to_chat(user, SPAN_NOTICE("You detach \the [beaker] from \the [src]."))
	iv_attached = FALSE
	beaker.dropInto(loc)
	beaker = null
	update_icon()

/obj/structure/bed/roller/proc/remove_vitals(mob/user)
	to_chat(user, SPAN_NOTICE("You detach \the [vitals] from \the [src]."))
	var/obj/item/vitals_monitor/detached_monitor = vitals
	vitals.bed = null
	vitals.update_monitor()
	vitals.dropInto(get_turf(src))
	vitals = null
	update_icon()
	if(!user.get_active_hand() && length(user.get_empty_hand_slots()) >= 2)
		detached_monitor.attack_hand(user)
	else
		to_chat(user, SPAN_NOTICE("You set \the [detached_monitor] down because you need two free hands to lift it."))

/obj/structure/bed/roller/proc/remove_paper(mob/user)
	to_chat(user, SPAN_NOTICE("You detach \the [medscan] from \the [src]."))
	user.put_in_hands(medscan)
	medscan = null
	update_icon()

/obj/structure/bed/roller/proc/attach_iv(mob/living/carbon/human/target, mob/user)
	if(!beaker)
		return
	if(do_mob(user, target, 1 SECOND))
		user.visible_message(SPAN_NOTICE("<b>[user]</b> attaches [target] to the IV on \the [src]."), SPAN_NOTICE("You attach the IV to \the [target]."))
		iv_attached = TRUE
		update_icon()
		START_PROCESSING(SSprocessing, src)

/obj/structure/bed/roller/proc/detach_iv(mob/living/carbon/human/target, mob/user)
	user.visible_message(SPAN_NOTICE("<b>[user]</b> takes [target] off the IV on \the [src]."), SPAN_NOTICE("You take the IV off \the [target]."))
	iv_attached = FALSE
	update_icon()
	STOP_PROCESSING(SSprocessing, src)

/obj/structure/bed/roller/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	..()
	if(use_check(user) || !Adjacent(user))
		return
	if(!ishuman(user) && (!isrobot(user) || isDrone(user))) //Humans and borgs can collapse, but not drones
		return
	if(over == buckled && beaker)
		if(iv_attached)
			detach_iv(buckled, user)
		else
			attach_iv(buckled, user)
		return
	if(user != over && ishuman(over))
		if(user_buckle(over, user))
			attach_iv(buckled, user)
			return
	if(buckled)
		var/list/options = list(
			"Transfer Rate" = image('icons/hud/mob/radial.dmi', "radial_transrate"),
			"Remove Container" = image('icons/hud/mob/radial.dmi', "iv_beaker"),
			"Remove Vitals Monitor" = image('icons/hud/mob/radial.dmi', "vitals_monitor"),
			"Remove Scan" = image('icons/hud/mob/radial.dmi', "med_scan"))
		var/chosen_action = show_radial_menu(user, src, options, require_near = TRUE, radius = 42, tooltips = TRUE)
		if(!chosen_action)
			return
		switch(chosen_action)
			if("Transfer Rate")
				transfer_rate()
			if("Remove Container")
				if(!beaker)
					to_chat(user, SPAN_NOTICE("There is no reagent container to remove."))
					return
				remove_beaker(user)
				return
			if("Remove Vitals Monitor")
				if(!vitals)
					to_chat(user, SPAN_NOTICE("There is no vitals monitor to remove."))
					return
				remove_vitals(user)
				return
			if("Remove Scan")
				if(!medscan)
					to_chat(user, SPAN_NOTICE("There is no medical scan to remove."))
					return
				remove_paper(user)
				return
	if(!buckled)
		if(medscan)
			remove_paper(user)
		if(vitals)
			remove_vitals(user)
		if(beaker)
			remove_beaker(user)
		collapse()

/obj/structure/bed/roller/verb/transfer_rate()
	set category = "Object.IV Drip"
	set name = "Set Transfer Rate"
	set src in view(1)

	if(use_check_and_message(usr))
		return

	iv_transfer_rate = tgui_input_number( \
		usr, \
		"Set the IV drip's transfer rate between [iv_transfer_rate_lowerlimit] and [iv_transfer_rate_upperlimit].", \
		"IV Drip", \
		iv_transfer_rate, \
		iv_transfer_rate_upperlimit, \
		iv_transfer_rate_lowerlimit, \
		round_value = FALSE)
	to_chat(usr, SPAN_NOTICE("Transfer rate set to [src.iv_transfer_rate] u/sec."))

/obj/structure/bed/roller/get_effective_mass()
	. = ..()
	if(buckled)
		. += buckled.get_effective_mass() * buckled_mass_multiplier

/obj/structure/bed/roller/Move()
	. = ..()
	if(buckled)
		if(buckled.buckled_to == src)
			buckled.set_glide_size(glide_size)
			buckled.forceMove(src.loc)
		else
			buckled = null

/obj/structure/bed/roller/post_buckle(atom/movable/MA)
	. = ..()
	if(MA == buckled)
		if(istype(MA, /mob/living))
			var/mob/living/M = MA
			M.old_y = patient_shift
		density = TRUE
		buckled.pixel_y = patient_shift
		update_icon()
	else
		if(istype(MA, /mob/living))
			var/mob/living/M = MA
			M.old_y = 0
			if(iv_attached)
				detach_iv(M, usr)
		density = FALSE
		anchored = FALSE
		MA.pixel_y = 0
		update_icon()


/obj/structure/bed/roller/hover
	name = "medical hoverbed"
	icon_state = "hover_down"
	base_icon = "hover"
	makes_rolling_sound = FALSE
	held_item = /obj/item/roller/hover
	has_iv_light = FALSE
	buckled_mass_multiplier = 0.25

/obj/structure/bed/roller/hover/Initialize()
	.=..()
	set_light(2,1,LIGHT_COLOR_CYAN)

/obj/item/roller
	name = "roller bed"
	desc = "A collapsed roller bed that can be carried around."
	icon = 'icons/obj/rollerbed.dmi'
	icon_state = "standard_folded"
	base_icon = "standard"
	item_state = "rbed"
	contained_sprite = TRUE
	drop_sound = 'sound/items/drop/axe.ogg'
	pickup_sound = 'sound/items/pickup/axe.ogg'
	center_of_mass = list("x" = 17,"y" = 7)
	var/origin_type = /obj/structure/bed/roller
	w_class = WEIGHT_CLASS_NORMAL

/obj/item/roller/hover
	name = "medical hoverbed"
	desc = "A collapsed hoverbed that can be carried around."
	icon_state = "hover_folded"
	base_icon = "hover"
	item_state = "rbed_hover"
	origin_type = /obj/structure/bed/roller/hover

/obj/item/roller/attack_self(mob/user)
	..()
	deploy_roller(user, user.loc)

/obj/item/roller/afterattack(obj/target, mob/user, proximity)
	if(!proximity)
		return
	var/turf/T = target
	if(is_type_in_list(target, list(/obj/effect, /obj/structure/lattice)))
		T = get_turf(target)
	if(istype(T))
		if(!T.density)
			deploy_roller(user, T)

/obj/item/roller/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/roller_holder))
		var/obj/item/roller_holder/RH = attacking_item
		if(!RH.held)
			to_chat(user, SPAN_NOTICE("You collect the roller bed."))
			src.forceMove(RH)
			RH.held = src
		return TRUE

/obj/item/roller/proc/deploy_roller(mob/user, atom/location)
	var/obj/structure/bed/roller/R = new origin_type(location)
	R.add_fingerprint(user)
	qdel(src)

/obj/item/roller_holder
	name = "roller bed rack"
	desc = "A rack for carrying a collapsed roller bed."
	icon = 'icons/obj/rollerbed.dmi'
	icon_state = "standard_folded"
	var/obj/item/roller/held

/obj/item/roller_holder/New()
	..()
	held = new /obj/item/roller(src)

/obj/item/roller_holder/attack_self(mob/user as mob)
	if(!held)
		to_chat(user, SPAN_NOTICE("The rack is empty."))
		return
	to_chat(user, SPAN_NOTICE("You deploy the roller bed."))
	var/obj/structure/bed/roller/R = new /obj/structure/bed/roller(user.loc)
	R.add_fingerprint(user)
	qdel(held)
	held = null

/**
 * # Roller Rack
 *
 * A rack structure that can hold up to four roller bed items (Or subtypes i.e. Hoverbeds), stored in the `held` list.
 *
 * The `initial_beds` variable controls the number of beds the rack will spawn with.
*/
/obj/structure/roller_rack
	name = "roller bed rack"
	desc = "A rack for holding collapsed roller beds."
	icon = 'icons/obj/rollerbed.dmi'
	icon_state = "holder"

	/**
	 * List of held roller bed items.
	 */
	var/list/obj/item/roller/held = list()

	/**
	 * The number of beds the rack spawns with
	 */
	var/initial_beds = 4

/obj/structure/roller_rack/feedback_hints(mob/user, distance, is_adjacent)
	. = list()
	. += "[initial(desc)] \nIt is holding [LAZYLEN(held)] beds."

/obj/structure/roller_rack/assembly_hints(mob/user, distance, is_adjacent)
	. = list()
	. += "It [anchored ? "is" : "could be"] anchored to the floor with a couple of <b>screws</b>."

/obj/structure/roller_rack/Initialize()
	. = ..()
	for(var/_ in 1 to initial_beds)
		var/obj/item/roller/RB = new /obj/item/roller(src)
		held += RB
	update_icon()

/obj/structure/roller_rack/Destroy()
	QDEL_LIST(held)
	return ..()

/obj/structure/roller_rack/update_icon()
	. = ..()
	ClearOverlays()
	var/beds = 0
	for(var/obj/item/roller/RB in held)
		var/image/I = overlay_image(icon, "[icon_state]_bed_[RB.base_icon]")
		I.pixel_x = (5 * beds)
		beds++
		AddOverlays(I)

/obj/structure/roller_rack/attack_hand(mob/user)
	. = ..()
	if(!LAZYLEN(held))
		to_chat(user, SPAN_NOTICE("The rack is empty."))
		return

	var/obj/item/roller/RB = held[LAZYLEN(held)]
	user.put_in_hands(RB)
	held -= RB
	to_chat(user, SPAN_NOTICE("You retrieve \the [RB] from the rack."))
	update_icon()

/obj/structure/roller_rack/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		anchored = !anchored
		to_chat(user, SPAN_NOTICE("You [anchored ? "bolt" : "unbolt"] \the [src] [anchored ? "to" : "from"] the ground."))

	if(istype(attacking_item, /obj/item/roller))
		var/obj/item/roller/RB = attacking_item

		if(LAZYLEN(held) >= 4)
			to_chat(user, SPAN_NOTICE("The rack has no space for \the [RB]"))
			return

		user.drop_from_inventory(RB, src)
		held += RB
		to_chat(user, SPAN_NOTICE("You place \the [RB] on the rack."))
		update_icon()

/obj/structure/roller_rack/two
	initial_beds = 2

/obj/structure/roller_rack/three
	initial_beds = 3
