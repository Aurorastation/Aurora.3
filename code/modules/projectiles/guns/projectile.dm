ABSTRACT_TYPE(/obj/item/gun/projectile)
	name = "gun"
	desc = "A gun that fires bullets."
	origin_tech = list(TECH_COMBAT = 2, TECH_MATERIAL = 2)
	w_class = WEIGHT_CLASS_NORMAL
	matter = list(MATERIAL_STEEL = 1000)
	recoil = 1

	var/caliber = "357"		//determines which casings will fit
	var/handle_casings = EJECT_CASINGS	//determines how spent casings should be handled
	var/load_method = SINGLE_CASING|SPEEDLOADER //1 = Single shells, 2 = box or quick loader, 3 = magazine

/**
 * Chambering Vars
 */

	var/obj/item/ammo_casing/chambered = null
	/// Enabled for detachable-magazine guns with self-loading receivers. Custom feeds can opt out.
	var/persistent_chamber = TRUE
	/// Allow a self-loading gun to chamber from its internal ammunition supply.
	var/chamber_from_internal_feed = FALSE
	var/chamber_rack_sound = SFX_RELOAD_RIFLE_SLIDE
	var/chamber_locks_open = FALSE
	var/chamber_locked_open = FALSE
	/// A seated empty magazine blocks racking when there is no live chambered round.
	var/block_empty_magazine_rack = FALSE
	/// Prevent racking or starting another trigger request while this one is running.
	var/chamber_firing = FALSE

	//For SINGLE_CASING or SPEEDLOADER guns
	var/max_shells = 0			//the number of casings that will fit inside
	var/ammo_type = null		//the type of ammo that the gun comes preloaded with
	var/list/loaded = list()	//stored ammo

	//For MAGAZINE guns
	var/magazine_type = null	//the type of magazine that the gun comes preloaded with
	var/obj/item/ammo_magazine/ammo_magazine = null //stored magazine
	var/list/allowed_magazines		//determines list of which magazines will fit in the gun
	var/auto_eject = 0			//if the magazine should automatically eject itself when empty.
	var/auto_eject_sound = null

	var/jam_num = 0             //Whether this gun is jammed and how many self-uses until it's unjammed
	var/unjam_cooldown = 0      //Gives the unjammer some time after spamming unjam to not eject their mag
	var/jam_chance = 0          //Chance it jams on fire
	/// Turf used for the most recent casing gravity query.
	var/turf/cached_casing_gravity_turf
	/// Casing type used for the most recent casing gravity query.
	var/cached_casing_gravity_type
	/// Result of the most recent casing gravity query.
	var/cached_casing_gravity
	/// World time at which the cached casing gravity result expires.
	var/cached_casing_gravity_expires = 0

	///Pixel offset for the suppressor overlay on the x axis.
	var/suppressor_x_offset
	///Pixel offset for the suppressor overlay on the y axis.
	var/suppressor_y_offset

	//TODO generalize ammo icon states for guns
	//var/magazine_states = 0
	//var/list/icon_keys = list()		//keys
	//var/list/ammo_states = list()	//values

/obj/item/gun/projectile/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "This is a ballistic weapon. It fires [caliber] ammunition."
	if(has_eject_action())
		. += "Use Eject Ammo to unload. A seated magazine comes out before any round in the chamber."
	if(persistent_chamber)
		. += "Use Rack (Unique Action) to cycle the chamber."
		if(!chamber_from_internal_feed)
			. += "Removing the magazine leaves any chambered round in the gun."

/obj/item/gun/projectile/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance > 1)
		return
	if(jam_num)
		. += SPAN_WARNING("It looks jammed.")
	if(ammo_magazine)
		. += "It has \a [ammo_magazine] loaded."
	if(persistent_chamber)
		if(chamber_locked_open)
			. += "The action is locked open."
		else if(!QDELETED(chambered?.BB))
			. += "There is a round chambered."
		else
			. += "There is no live round chambered."
	if(suppressed)
		. += "It has a suppressor attached."
	. += "Has [get_ammo()] round\s remaining."

/obj/item/gun/projectile/Initialize()
	chamber_from_internal_feed = chamber_from_internal_feed && load_method != MAGAZINE
	persistent_chamber = persistent_chamber && (load_method == MAGAZINE || chamber_from_internal_feed) && (handle_casings == EJECT_CASINGS || handle_casings == DELETE_CASINGS)
	. = ..()
	RegisterSignal(src, COMSIG_GUN_ALLOW_RELOAD_HANDS, PROC_REF(check_reload_hands))
	if(persistent_chamber)
		has_unique_gun_action = TRUE
	if(ispath(ammo_type) && (load_method & (SINGLE_CASING|SPEEDLOADER)))
		for(var/i in 1 to max_shells)
			loaded += new ammo_type(src)
	if(ispath(magazine_type) && (load_method & MAGAZINE))
		ammo_magazine = new magazine_type(src)
	if(persistent_chamber)
		feed_chamber()
		update_maptext()
	update_icon()

/obj/item/gun/projectile/proc/check_reload_hands(datum/source, mob/user, obj/item/proposed_item)
	SIGNAL_HANDLER
	PRIVATE_PROC(TRUE)
	var/list/held_items = user.get_held_items()
	if(proposed_item)
		LAZYADD(held_items, proposed_item)
	for(var/obj/item/held_item in held_items)
		var/obj/item/ammo_magazine/magazine = held_item
		if(!istype(magazine) || caliber != magazine.caliber || !(load_method & magazine.mag_type) || (allowed_magazines && !is_type_in_list(magazine, allowed_magazines)))
			return NONE
	return COMPONENT_ALLOW_RELOAD_HANDS

/obj/item/gun/projectile/Destroy()
	if(persistent_chamber)
		QDEL_NULL(chambered)
	else
		chambered = null
	QDEL_NULL(ammo_magazine)
	QDEL_LIST(loaded)
	. = ..()

/obj/item/gun/projectile/update_icon()
	..()
	if(suppressed)
		var/mutable_appearance/MA = mutable_appearance('icons/obj/guns/attachments/suppressor.dmi', "suppressor")
		if(suppressor_x_offset)
			MA.pixel_x = suppressor_x_offset
		if(suppressor_y_offset)
			MA.pixel_y = suppressor_y_offset
		underlays += MA

/// Inspect the next round without drawing it from the feed.
/obj/item/gun/projectile/proc/peek_next_projectile()
	RETURN_TYPE(/obj/projectile)
	if(persistent_chamber)
		return chambered?.BB
	var/obj/item/ammo_casing/casing = loaded.len ? loaded[1] : ammo_magazine?.stored_ammo?[1]
	return casing?.BB

/obj/item/gun/projectile/consume_next_projectile()
	if(jam_num)
		return FALSE
	if(persistent_chamber)
		if(!QDELETED(chambered?.BB))
			return chambered.BB
		return null
	//get the next casing
	if(loaded.len)
		chambered = loaded[1] //load next casing.
		if(handle_casings != HOLD_CASINGS)
			loaded -= chambered
	else if(ammo_magazine && ammo_magazine.stored_ammo.len)
		chambered = ammo_magazine.stored_ammo[1]
		if(handle_casings != HOLD_CASINGS)
			ammo_magazine.stored_ammo -= chambered

	if(chambered)
		return chambered.BB
	return null

/// Transfer the next casing from the gun's feed into its chamber.
/obj/item/gun/projectile/proc/feed_chamber()
	if(chambered)
		return
	var/list/feed = loaded
	if(!chamber_from_internal_feed)
		if(ammo_magazine?.loc != src)
			return
		feed = ammo_magazine.stored_ammo
	if(!length(feed))
		return
	chambered = feed[1]
	feed.Cut(1, 2)
	if(!chamber_from_internal_feed)
		chambered.forceMove(src)
		ammo_magazine.update_icon()

/obj/item/gun/projectile/fire_gun(atom/target, mob/living/user, clickparams, pointblank = 0, reflex = 0, accuracy_decrease = 0, is_offhand = FALSE, atom/controller)
	if(!persistent_chamber)
		return ..()
	if(chamber_firing)
		return FALSE
	chamber_firing = TRUE
	. = ..()
	if(!QDELETED(src))
		chamber_firing = FALSE

/obj/item/gun/projectile/process_projectile(obj/projectile, mob/user, atom/target, target_zone, params, pointblank = FALSE, reflex = FALSE)
	. = ..()
	if(. || !persistent_chamber || QDELETED(src) || !chambered || chambered.BB != projectile)
		return
	if(QDELETED(projectile))
		chambered.expend()
		update_maptext()
	else if(projectile.loc != chambered)
		projectile.forceMove(chambered)

/obj/item/gun/projectile/post_fire(mob/user)
	..()
	if(chambered)
		chambered.expend()
		process_chambered(user)
	if(persistent_chamber)
		feed_chamber()
		if(chamber_locks_open && !chambered && ammo_magazine?.loc == src && !length(ammo_magazine.stored_ammo))
			chamber_locked_open = TRUE
			update_icon()
	if(ammo_magazine && !length(ammo_magazine.stored_ammo) && (!persistent_chamber || !chambered))
		if(ishuman(user))
			var/mob/living/carbon/human/H = user
			if(H.check_weapon_affinity(src))
				unload_ammo(user, TRUE, TRUE)
		if(persistent_chamber && auto_eject && ammo_magazine)
			eject_empty_magazine(user)
	update_maptext()

/obj/item/gun/projectile/handle_click_empty(mob/user, reason, trigger_empty = FALSE, notify_empty = TRUE)
	if(persistent_chamber)
		if(trigger_empty && !reason && !jam_num && (length(loaded) || length(ammo_magazine?.stored_ammo)))
			reason = "rack first!"
		return ..(user, reason, trigger_empty, notify_empty && trigger_empty && !jam_num && !get_ammo())
	..()
	process_chambered()

/obj/item/gun/projectile/special_check(var/mob/user)
	if(!..())
		return FALSE
	if(!jam_num && jam_chance && (persistent_chamber ? !QDELETED(chambered?.BB) : get_ammo()))
		var/effective_jam_chance = jam_chance
		if(user)
			SEND_SIGNAL(user, COMSIG_GUN_JAM_CHECK, src, &effective_jam_chance)
		if(effective_jam_chance > 0 && prob(effective_jam_chance))
			playsound(src.loc, 'sound/items/trayhit2.ogg', 50, TRUE)
			balloon_alert(user, "jammed!")
			jam_num = rand(2, 5) // gotta attackself two to five times to unjam
			return FALSE
	return TRUE

/obj/item/gun/projectile/proc/process_chambered(mob/shooter)
	if (!chambered) return

	// Aurora forensics port, gunpowder residue.
	if(chambered.leaves_residue)
		var/mob/living/carbon/human/H = loc
		if(istype(H))
			if(!istype(H.gloves, /obj/item/clothing))
				LAZYDISTINCTADD(H.gunshot_residue, chambered.caliber)
			else
				var/obj/item/clothing/G = H.gloves
				LAZYDISTINCTADD(G.gunshot_residue, chambered.caliber)

	switch(handle_casings)
		if(DELETE_CASINGS)
			qdel(chambered)
		if(EJECT_CASINGS) //eject casing onto ground.
			chambered.forceMove(get_turf(src))
			var/ejection_direction = shooter ? turn(shooter.dir, 270) : pick(GLOB.cardinals)
			if(casing_has_gravity(chambered))
				chambered.pixel_x = rand(-4, 4)
				chambered.pixel_y = rand(-4, 4)
				chambered.pixel_z = 8
				var/ejection_angle = SIMPLIFY_DEGREES(dir2degree(ejection_direction) + rand(-30, 30))
				// Vary horizontal speed from 60 to 140 pixels per second for a closer, broader landing spread.
				chambered.AddComponent(/datum/component/movable_physics, rand(60, 140), rand(400, 450) / 5, rand(30, 36) * 4, 196.133, 0, ejection_angle, MOVABLE_PHYSICS_QDEL_WHEN_STOPPED, chambered.drop_sound)
			else
				chambered.pixel_z = 0
				chambered.throw_at(get_edge_target_turf(chambered, ejection_direction), 1, 1, shooter)
		if(CYCLE_CASINGS) //cycle the casing back to the end.
			if(ammo_magazine)
				ammo_magazine.stored_ammo += chambered
			else
				loaded += chambered

	if(handle_casings != HOLD_CASINGS)
		chambered = null

/// Returns whether a casing is affected by gravity, caching identical queries briefly for automatic fire.
/obj/item/gun/projectile/proc/casing_has_gravity(obj/item/ammo_casing/casing)
	var/turf/casing_turf = get_turf(casing)
	if(casing_turf == cached_casing_gravity_turf && casing.type == cached_casing_gravity_type && world.time < cached_casing_gravity_expires)
		return cached_casing_gravity

	cached_casing_gravity_turf = casing_turf
	cached_casing_gravity_type = casing.type
	cached_casing_gravity = casing.has_gravity(casing_turf)
	cached_casing_gravity_expires = world.time + 1 SECOND
	return cached_casing_gravity


/// Checks magazine or speedloader compatibility independently of the current ammo count.
/obj/item/gun/projectile/proc/accepts_ammo_magazine(obj/item/ammo_magazine/magazine)
	return (load_method & magazine.mag_type) && caliber == magazine.caliber && (!allowed_magazines || is_type_in_list(magazine, allowed_magazines))

/obj/item/gun/projectile/proc/accepts_loose_rounds()
	return (load_method & SINGLE_CASING) != 0

/// Finds a compatible, nonempty detachable magazine in the supplied inventory.
/obj/item/gun/projectile/proc/find_reload_magazine(list/inventory)
	for(var/obj/item/ammo_magazine/magazine in inventory)
		if(magazine.mag_type == MAGAZINE && length(magazine.stored_ammo) && accepts_ammo_magazine(magazine))
			return magazine
	return null

/// Returns the default detachable magazine type if it spawns loaded and fits this gun.
/obj/item/gun/projectile/proc/get_default_reload_magazine_type()
	var/obj/item/ammo_magazine/default_magazine = magazine_type
	if(!(load_method & MAGAZINE) || !ispath(default_magazine, /obj/item/ammo_magazine))
		return null
	if(initial(default_magazine.mag_type) != MAGAZINE || initial(default_magazine.caliber) != caliber)
		return null
	if(allowed_magazines && !is_path_in_list(default_magazine, allowed_magazines))
		return null
	var/round_count = initial(default_magazine.initial_ammo)
	if(isnull(round_count))
		round_count = initial(default_magazine.max_ammo)
	if(round_count <= 0 || !ispath(initial(default_magazine.ammo_type), /obj/item/ammo_casing))
		return null
	return default_magazine

//Attempts to load A into src, depending on the type of thing being loaded and the load_method
//Maybe this should be broken up into separate procs for each load method?
/obj/item/gun/projectile/proc/load_ammo(var/obj/item/A, mob/user)
	var/internal_capacity = max_shells - (persistent_chamber && chamber_from_internal_feed && chambered ? 1 : 0)
	if(istype(A, /obj/item/ammo_magazine))
		var/obj/item/ammo_magazine/AM = A
		if(!accepts_ammo_magazine(AM))
			to_chat(user,SPAN_WARNING("[AM] won't load into [src]!"))
			return
		switch(AM.mag_type)
			if(MAGAZINE)
				if(ammo_magazine)
					var/turf/drop_turf = get_turf(src)
					if(AM == ammo_magazine || !drop_turf)
						return
					var/tactical_reload = FALSE
					var/retention_mode = MAG_RETENTION_HOLD
					if(user)
						SEND_SIGNAL(user, COMSIG_GUN_TACTICAL_RELOAD, src, AM, &tactical_reload, &retention_mode)
					if(!tactical_reload)
						to_chat(user,SPAN_WARNING("[src] already has a magazine loaded.")) //already a magazine here
						return
					var/obj/item/ammo_magazine/old_mag = ammo_magazine
					user.remove_from_mob(AM)
					AM.forceMove(src)
					ammo_magazine = AM
					dispose_ejected_magazine(old_mag, user, retention_mode, drop_turf)
					old_mag.update_icon()
					playsound(src.loc, old_mag.eject_sound, 50, extrarange = SHORT_RANGE_SOUND_EXTRARANGE, falloff_exponent = (SOUND_FALLOFF_EXPONENT+2))
					playsound(src.loc, AM.insert_sound, 50, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
					user.visible_message("[user] tactically swaps [old_mag] for [AM] in [src]!", SPAN_NOTICE("You tactically swap [old_mag] for [AM] in [src]!"))
					balloon_alert(user, "Tactical reload!")
				else
					user.remove_from_mob(AM)
					AM.forceMove(src)
					ammo_magazine = AM
					user.visible_message("[user] inserts [AM] into [src].", SPAN_NOTICE("You insert [AM] into [src]."))
					playsound(src.loc, AM.insert_sound, 50, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
			if(SPEEDLOADER)
				if(loaded.len >= internal_capacity)
					to_chat(user,SPAN_WARNING("[src] is full!"))
					return
				var/count = 0
				for(var/obj/item/ammo_casing/C in AM.stored_ammo)
					if(loaded.len >= internal_capacity)
						break
					if(C.caliber == caliber)
						C.forceMove(src)
						loaded += C
						AM.stored_ammo -= C //should probably go inside an ammo_magazine proc, but I guess less proc calls this way...
						count++
				if(count)
					user.visible_message("[user] reloads [src].", SPAN_NOTICE("You load [count] round\s into [src] using \the [AM]."))
					playsound(src.loc, AM.insert_sound, 50, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
		AM.update_icon()
	else if(istype(A, /obj/item/ammo_casing))
		var/obj/item/ammo_casing/C = A
		if(!(load_method & SINGLE_CASING))
			to_chat(user,SPAN_WARNING("[src] can not be loaded with single casings."))
			return //incompatible
		if(caliber != C.caliber)
			to_chat(user,SPAN_WARNING("\The [C] does not fit."))
			return //incompatible
		if(loaded.len >= internal_capacity)
			to_chat(user,SPAN_WARNING("[src] is full."))
			return

		user.remove_from_mob(C)
		C.forceMove(src)
		loaded.Insert(1, C) //add to the head of the list
		user.visible_message("[user] inserts \a [C] into [src].", SPAN_NOTICE("You insert \a [C] into [src]."))
		playsound(src.loc, C.reload_sound, 50, extrarange = SILENCED_SOUND_EXTRARANGE) //Casings, aka single bullets, are extremely quiet
	update_maptext()
	update_icon()
	if(user)
		SEND_SIGNAL(user, COMSIG_GUN_LOAD, src, A)

/obj/item/gun/projectile/proc/dispose_ejected_magazine(obj/item/ammo_magazine/mag, mob/user, retention_mode, turf/drop_turf)
	switch(retention_mode)
		if(MAG_RETENTION_DROP)
			mag.forceMove(drop_turf)
		if(MAG_RETENTION_TOSS)
			mag.forceMove(drop_turf)
			var/turf/target_turf = get_edge_target_turf(drop_turf, pick(GLOB.alldirs))
			if(target_turf)
				mag.throw_at(target_turf, rand(2, 4), 1, user)
		if(MAG_RETENTION_RETAIN)
			if(!user?.equip_to_storage(mag))
				user?.put_in_hands(mag)
		else
			user?.put_in_hands(mag)
	if(mag.loc == src)
		mag.forceMove(drop_turf)

//attempts to unload src. If allow_dump is set to 0, the speedloader unloading method will be disabled
/obj/item/gun/projectile/proc/unload_ammo(mob/user, allow_dump = TRUE, drop_mag = FALSE)
	var/retention_mode = MAG_RETENTION_HOLD
	if(user)
		SEND_SIGNAL(user, COMSIG_GUN_UNLOAD, src, &drop_mag, &retention_mode)
	if(drop_mag)
		retention_mode = MAG_RETENTION_DROP
	if(ammo_magazine)
		var/turf/drop_turf = get_turf(src)
		if(!drop_turf)
			return
		var/obj/item/ammo_magazine/ejected_magazine = ammo_magazine
		ammo_magazine = null
		dispose_ejected_magazine(ejected_magazine, user, retention_mode, drop_turf)
		balloon_alert_to_viewers("magazine ejected!")
		playsound(src.loc, ejected_magazine.eject_sound, 50, extrarange = SHORT_RANGE_SOUND_EXTRARANGE, falloff_exponent = (SOUND_FALLOFF_EXPONENT+2))
		ejected_magazine.update_icon()
	else if(loaded.len)
		//presumably, if it can be speed-loaded, it can be speed-unloaded.
		if(allow_dump && (load_method & SPEEDLOADER))
			var/count = 0
			var/turf/T = get_turf(user)
			if(T)
				for(var/obj/item/ammo_casing/C in loaded)
					C.forceMove(T)
					var/unload_direction = turn(user.dir, 180)
					if(casing_has_gravity(C))
						var/unload_angle = SIMPLIFY_DEGREES(dir2degree(unload_direction) + rand(-30, 30))
						C.AddComponent(/datum/component/movable_physics, rand(60, 140), rand(400, 450) / 5, rand(30, 36) * 4, 196.133, 0, unload_angle, MOVABLE_PHYSICS_QDEL_WHEN_STOPPED, C.drop_sound)
					else
						C.throw_at(get_edge_target_turf(C, unload_direction), 1, 1, user)
					count++
				loaded.Cut()
			if(count)
				balloon_alert_to_viewers("weapon unloaded!", ignored_mobs = list(user))
				balloon_alert(user, "[count] round\s ejected!")
		else if(load_method & SINGLE_CASING)
			var/obj/item/ammo_casing/C = loaded[loaded.len]
			loaded.len--
			if(drop_mag)
				C.forceMove(get_turf(src))
			else
				user.put_in_hands(C)
			balloon_alert_to_viewers("casing ejected!")
	else
		balloon_alert(user, "already empty!")
	update_maptext()
	update_icon()

/obj/item/gun/projectile/attackby(obj/item/attacking_item, mob/user)
	. = ..()
	if(.)
		return
	load_ammo(attacking_item, user)
	if(istype(attacking_item, /obj/item/suppressor))
		var/obj/item/suppressor/S = attacking_item
		if(!can_suppress)
			balloon_alert(user, "doesn't fit!")
			return

		if(suppressed)
			balloon_alert(user, "already has a suppressor!")
			return

		if(!user.is_holding(attacking_item))
			balloon_alert(user, "not in hand!")
			return

		user.drop_from_inventory(suppressor, src)
		balloon_alert(user, "[S.name] attached")
		install_suppressor(S)
		return

/obj/item/gun/projectile/toggle_firing_mode(mob/user)
	if(jam_num)
		var/clear_amount = 1
		var/cancelled = FALSE
		if(user)
			SEND_SIGNAL(user, COMSIG_GUN_UNJAM_ATTEMPT, src, &clear_amount, &cancelled)
		if(cancelled)
			playsound(src.loc, 'sound/weapons/click.ogg', 50, TRUE)
			return
		playsound(src.loc, 'sound/weapons/click.ogg', 50, TRUE)
		jam_num = max(0, jam_num - clear_amount)
		if(!jam_num)
			visible_message(SPAN_DANGER("\The [user] unjams \the [src]!"), visible_message_flags = LOCAL_MESSAGE)
			balloon_alert(user, SPAN_GREEN("CLEAR"))
			playsound(src.loc, 'sound/weapons/unjam.ogg', 100, TRUE)
			unjam_cooldown = world.time
		else
			balloon_alert(user, SPAN_YELLOW("CLICK"))
	else if(unjam_cooldown + 2 SECONDS > world.time)
		return
	else if(firemodes.len > 1)
		..()

/obj/item/gun/projectile/unique_action(mob/user)
	if(!persistent_chamber)
		return
	if(!can_use_gun_action(user))
		return
	if(chamber_firing)
		return
	if(jam_num)
		balloon_alert(user, "jammed!")
		return
	if(block_empty_magazine_rack && ammo_magazine?.loc == src && !length(ammo_magazine.stored_ammo) && QDELETED(chambered?.BB))
		balloon_alert(user, "magazine empty!")
		return
	var/turf/drop_turf = get_turf(src)
	if(!drop_turf)
		return
	playsound(src, chamber_rack_sound, 50, TRUE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
	balloon_alert_to_viewers("*rack*")
	eject_chambered_casing(user, drop_turf)
	chamber_locked_open = FALSE
	feed_chamber()
	update_maptext()
	update_icon()

/obj/item/gun/projectile/has_eject_action()
	return (load_method & MAGAZINE) || max_shells > 0

/obj/item/gun/projectile/eject(mob/user)
	if(chamber_firing)
		balloon_alert(user, "still firing!")
		return
	var/turf/drop_turf = get_turf(src)
	if(!drop_turf)
		return
	if(ammo_magazine)
		unload_ammo(user)
	else if(chambered && persistent_chamber && !(chambered in loaded))
		eject_chambered_casing(user, drop_turf)
		balloon_alert_to_viewers("round ejected!")
		update_maptext()
		update_icon()
	else
		unload_ammo(user)

/// Eject the casing intact without feeding another round.
/obj/item/gun/projectile/proc/eject_chambered_casing(mob/user, turf/drop_turf)
	if(!chambered || !drop_turf)
		return
	var/obj/item/ammo_casing/extracted = chambered
	chambered = null
	extracted.forceMove(drop_turf)
	if(casing_has_gravity(extracted))
		extracted.pixel_x = rand(-3, 3)
		extracted.pixel_y = rand(-3, 3)
		extracted.pixel_z = 6
		var/ejection_angle = SIMPLIFY_DEGREES(dir2degree(turn(user.dir, 270)) + rand(-15, 15))
		extracted.AddComponent(/datum/component/movable_physics, rand(24, 36), rand(32, 42), 132, 196.133, 0, ejection_angle, MOVABLE_PHYSICS_QDEL_WHEN_STOPPED, extracted.drop_sound)
	else
		playsound(extracted, extracted.drop_sound, 30, TRUE)

/obj/item/gun/projectile/attack_hand(mob/user)
	if(user.is_holding_offhand(src))
		unload_ammo(user, allow_dump=0)
	else
		return ..()

/obj/item/gun/projectile/afterattack(atom/A, mob/living/user)
	..()
	if(!persistent_chamber && auto_eject && ammo_magazine && ammo_magazine.stored_ammo && !ammo_magazine.stored_ammo.len)
		eject_empty_magazine(user)

/obj/item/gun/projectile/proc/eject_empty_magazine(mob/user)
	var/turf/drop_turf = get_turf(src)
	if(!drop_turf)
		return
	var/obj/item/ammo_magazine/ejected_magazine = ammo_magazine
	ammo_magazine = null
	ejected_magazine.forceMove(drop_turf)
	if(user)
		user.visible_message(
			"[ejected_magazine] falls out and clatters on the floor!",
			SPAN_NOTICE("[ejected_magazine] falls out and clatters on the floor!")
			)
	playsound(user || src, ejected_magazine.eject_sound, 40, FALSE)
	ejected_magazine.update_icon()
	update_icon()

/obj/item/gun/projectile/get_ammo()
	var/bullets = 0
	if(loaded)
		bullets += loaded.len
	if(ammo_magazine && ammo_magazine.stored_ammo)
		bullets += ammo_magazine.stored_ammo.len
	if(chambered && (!persistent_chamber || !QDELETED(chambered.BB)))
		bullets += 1
	return bullets

/obj/item/gun/projectile/get_print_info()
	. = ""
	if(load_method & (SINGLE_CASING|SPEEDLOADER))
		. += "Load Type: Single Casing or Speedloader<br>"
		. += "Max Shots: [max_shells]<br>"
		if(length(loaded))
			var/obj/item/ammo_casing/casing = loaded[1]
			var/obj/projectile/P = new casing.projectile_type
			. += "<br><b>Projectile</b><br>"
			. += P.get_print_info()
		else
			. += "No ammunition loaded.<br>"
	else
		. += "Load Type: Magazine<br>"
		if(ammo_magazine)
			var/obj/item/ammo_casing/casing = new ammo_magazine.ammo_type
			var/obj/projectile/P = new casing.projectile_type
			. += "<br><b>Projectile</b><br>"
			. += P.get_print_info()
		else
			. += "No magazine inserted.<br>"
	. += ..(FALSE)

///Installs a new suppressor, assumes that the suppressor is already in the contents of src
/obj/item/gun/projectile/proc/install_suppressor(obj/item/suppressor/S)
	suppressed = TRUE
	w_class += S.w_class //Add our weight class to the item's weight class
	suppressor = S
	update_icon()

/obj/item/gun/projectile/clear_suppressor()
	if(!can_unsuppress)
		return
	if(istype(suppressor))
		w_class -= suppressor.w_class
	return ..()

/obj/item/gun/projectile/AltClick(mob/user)
	if(use_check_and_message(user))
		return
	if(suppressed && can_unsuppress)
		balloon_alert(user, "[suppressor.name] removed")
		user.put_in_hands(suppressor)
		clear_suppressor()
	return ..()
