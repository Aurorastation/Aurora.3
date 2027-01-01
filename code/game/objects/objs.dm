/obj
	/// Crafting menu category inherited by products of this type.
	var/crafting_category
	/// Construction and placement rules shared by this product and its subtypes.
	var/stack_recipe_type = /datum/stack_recipe
	layer = OBJ_LAYER
	animate_movement = 2

	/// Used to store information about the contents of the object.
	var/list/matter
	/// Whether the object can be recycled (eaten) by something like the Autolathe.
	var/recyclable = FALSE
	/// Size of the object.
	var/w_class
	/// Used by R&D to determine what research bonuses it grants.
	var/list/origin_tech = null
	/// Universal "unacidabliness" var, here so you can use it in any obj. As xeno acid is gone, this is now only used for chemistry acid.
	var/unacidable = 0

	/// Special flags such as whether or not this object can be rotated.
	var/obj_flags
	/// Integer. Used for varied damage and item volume calculations.
	var/throwforce = 1
	/// Used in attackby() to say how something was attacked "[x] has been [z.attack_verb] by [y] with [z]".
	var/list/attack_verb
	/// Whether this object creates CUT wounds.
	var/sharp = 0
	/// Whether this object is more likely to dismember.
	var/edge = FALSE
	/// If we have a user using us, this will be set on. We will check if the user has stopped using us, and thus stop updating and LAGGING EVERYTHING!
	var/in_use = 0
	/// The type of damage this object deals.
	var/damtype = DAMAGE_BRUTE
	/// The damage this object deals.
	var/force = 0
	/// The armour penetration this object has.
	var/armor_penetration = 0
	/// To make it not able to slice things. Used for curtains, flaps, pumpkins... why aren't you just using edge?
	var/noslice = FALSE
	/// The armor of this object, turned into an armor component.
	var/list/armor
	/// Whether ambient fire damages this object's health through its material's melting point.
	var/uses_material_fire_damage = TRUE
	/// Set to TRUE when shocked by the tesla ball, to not repeatedly shock the object.
	var/being_shocked = FALSE

	/// The slot the object will equip to.
	var/equip_slot = 0
	/// If set, this holds the 3-letter shortname of a species, used for species-specific worn icons
	var/icon_species_tag = ""
	/// If 1, this item will automatically change its species tag to match the wearer's species. Requires that the wearer's species is listed in icon_supported_species_tags.
	var/icon_auto_adapt = 0

	/**
	 * A list of strings used with icon_auto_adapt, a list of species which have differing appearances for this item,
	 * based on the species short name
	 */
	var/list/icon_supported_species_tags

	/// If `TRUE`, will use the `icon_species_tag` var for rendering this item in the left/right hand.
	var/icon_species_in_hand = FALSE

	///Played when the item is used, for example tools
	var/usesound
	/// The speed of the tool. This is generally a divisor.
	var/toolspeed = 1

	/// The sound this tool makes in surgery.
	var/surgerysound

	/* START ACCESS VARS */
	/// Required access.
	/// All of these accesses are required at the same time.
	/// Can be either numeric access ids or `/datum/access/...` paths or a mix of both.
	/// Can be a single item.
	var/list/req_access
	/// Required access.
	/// Only require one of these accesses.
	/// Can be either numeric access ids or `/datum/access/...` paths or a mix of both.
	/// Can be a single item.
	var/list/req_one_access
	/* END ACCESS VARS */

	/* START PERSISTENCE VARS */
	// State check if the subsystem is tracking the object, used for easy state checking without iterating the register
	var/persistent_objects_track_active = FALSE
	// Tracking ID of the object used by the persistence subsystem
	var/persistent_objects_track_id = 0
	// Author ckey of the object used in persistence subsystem
	// Note: Not every type can have an author, like generated dirt for example
	// Additionally, the ckey is only an indicator, for example: A player could pin a paper without having written it
	// This should be considered for any moderation purpose
	var/persistent_objects_author_ckey = null
	// Expiration time used when saving/updating a persistent type, this can be changed depending on the use case by assigning a new value
	var/persistent_objects_expiration_time_days = PERSISTENT_DEFAULT_EXPIRATION_DAYS
	// Database timestamp when the tracked object was created
	var/persistent_objects_created_at = null
	// Database timestamp when the tracked object will expire
	var/persistent_objects_expires_at = null
	/* END PERSISTENCE VARS */

	/// for easy reference of talking atoms
	var/datum/talking_atom/talking_atom

	/// Whether this object has been contaminated by atmos gasses like chlorine or phoron.
	var/contaminated = FALSE

	/// Allow overriding rad resistance.
	var/rad_resistance_modifier = 1

/obj/IsObscured(ignore_window_cover = FALSE)
	if(obj_flags & OBJ_FLAG_IGNORES_ISOBSCURED)
		return FALSE
	return ..()

/obj/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	if(SSpersistence.map_supports_persistence)
		var/persistence_hint = get_persistence_hint()
		if(persistence_hint)
			. += persistence_hint

/// Override to describe a persistence mechanic, including how to enable or disable it.
/// Tracked objects without a specific description still receive a marker.
/obj/proc/get_persistence_hint()
	if(persistent_objects_track_active)
		return persistence_hint("This object remains available between rounds when left aboard the SCCV Horizon.")

/// Shared calendar marker and tooltip for both persistent objects and persistent machine stock.
/obj/proc/persistence_hint(description, expiration_days = null, refreshes_each_round = FALSE)
	if(isnull(expiration_days))
		expiration_days = persistent_objects_expiration_time_days
	var/duration = "[expiration_days] day[(expiration_days != 1) ? "s" : ""]"
	var/label = "<i class='fa-solid [FA_ICON_CALENDAR_DAYS]'></i> [duration]"
	var/expiration_description
	if(refreshes_each_round)
		expiration_description = "The expiry timer resets whenever this stock is saved at round end. It only expires after [duration] without a round-end save, so it can carry over indefinitely during regular rounds."
	else
		expiration_description = "The expiry timer starts when first saved and resets when the saved contents or location change. It expires after [duration] without such an update, rather than after a fixed total lifetime."
	return SPAN_TOOLTIP("This is a persistence mechanic. [description] [expiration_description]", label)

/obj/Initialize(mapload, ...)
	. = ..()

	if(maxhealth)
		if(!health)
			// Allows you to set dynamic health states on initialize.
			health = maxhealth

	if(islist(armor))
		for(var/type in armor)
			if(armor[type])
				AddComponent(/datum/component/armor, armor)
				break
	else if(should_use_health)
		AddComponent(/datum/component/armor, GLOB.default_object_armor, TRUE)

	if(req_access)
		if(!islist(req_access))
			req_access = list(req_access)
		req_access = resolve_access_list(req_access)
	if(req_one_access)
		if(!islist(req_one_access))
			req_one_access = list(req_one_access)
		req_one_access = resolve_access_list(req_one_access)

/obj/Destroy()
	if(persistent_objects_track_active) // Prevent hard deletion of references in the persistence register by removing it preemptively
		SSpersistence.objectsDeregisterTrack(src)
	STOP_PROCESSING(SSprocessing, src)
	unbuckle()
	QDEL_NULL(talking_atom)
	return ..()

/obj/Topic(href, href_list, var/datum/ui_state/state = GLOB.default_state)
	if(..())
		return 1

	// In the far future no checks are made in an overriding Topic() beyond if(..()) return
	// Instead any such checks are made in CanUseTopic()
	if(CanUseTopic(usr, state, href_list) == STATUS_INTERACTIVE)
		CouldUseTopic(usr)
		return 0

	CouldNotUseTopic(usr)
	return 1

/obj/CanUseTopic(var/mob/user, var/datum/ui_state/state)
	if(user.CanUseObjTopic(src))
		return ..()
	to_chat(user, SPAN_DANGER("[icon2html(src, user)]Access denied!"))
	return STATUS_CLOSE

/mob/living/silicon/CanUseObjTopic(var/obj/O)
	var/id = src.GetIdCard()
	return O.check_access(id)

/mob/proc/CanUseObjTopic()
	return 1



/obj/proc/CouldUseTopic(var/mob/user)
	user.AddTopicPrint(src)

/mob/proc/AddTopicPrint(var/obj/target)
	target.add_hiddenprint(src)

/mob/living/AddTopicPrint(var/obj/target)
	if(Adjacent(target))
		target.add_fingerprint(src)
	else
		target.add_hiddenprint(src)

/mob/living/silicon/ai/AddTopicPrint(var/obj/target)
	target.add_hiddenprint(src)

/obj/proc/CouldNotUseTopic(var/mob/user)
	// Nada

/obj/proc/ai_can_interact(var/mob/user)
	if(!Adjacent(user) && within_jamming_range(src, FALSE)) // if not adjacent to it, it uses wireless signal
		to_chat(user, SPAN_WARNING("Something in the area of \the [src] is blocking the remote signal!"))
		return FALSE
	return TRUE

/obj/item/proc/is_used_on(obj/O, mob/user)

/obj/assume_air(datum/gas_mixture/giver)
	if(loc)
		return loc.assume_air(giver)
	else
		return null

/obj/remove_air(amount)
	if(loc)
		return loc.remove_air(amount)
	else
		return null

/obj/return_air()
	if(loc)
		return loc.return_air()

/obj/condition_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(health < maxhealth)
		. += get_damage_condition_hints(user, distance, is_adjacent)

/obj/proc/updateUsrDialog()
	if(in_use)
		var/is_in_use = 0
		var/list/nearby = viewers(1, src)
		var/datum/tgui/ui
		for(var/mob/M in nearby)
			if(M.client)
				if(SStgui.try_update_ui(M, src, ui))
					is_in_use = 1
				else
					if(M.machine == src)
						src.attack_hand(M) //Needed for legacy HTML interfaces, not yet updated to TGUI.

		if(istype(usr, /mob/living/silicon/ai) || istype(usr, /mob/living/silicon/robot))
			if(!(usr in nearby))
				if(usr.client && usr.machine==src) // && M.machine == src is omitted because if we triggered this by using the dialog, it doesn't matter if our machine changed in between triggering it and this - the dialog is probably still supposed to refresh.
					is_in_use = 1
					ui = SStgui.try_update_ui(usr, src, ui)
					if(!ui)
						src.attack_ai(usr) //Needed for legacy HTML interfaces, not yet updated to TGUI.
		in_use = is_in_use

/obj/proc/updateDialog()
	// Check that people are actually using the machine. If not, don't update anymore.
	if(in_use)
		var/list/nearby = viewers(1, src)
		var/is_in_use = 0
		for(var/mob/M in nearby)
			if ((M.client && M.machine == src))
				is_in_use = 1
				src.interact(M)
		var/ai_in_use = AutoUpdateAI(src)

		if(!ai_in_use && !is_in_use)
			in_use = 0

/obj/attack_ghost(mob/user)
	ui_interact(user)
	..()

/obj/proc/interact(mob/user)
	return

/mob/proc/unset_machine()
	var/was_viewing_machine_remote_view = is_viewing_camera() || is_viewing_overmap()
	src.machine = null
	if(was_viewing_machine_remote_view)
		reset_view(null)

/mob/proc/set_machine(var/obj/O)
	if(src.machine)
		unset_machine()
	src.machine = O
	if(istype(O))
		O.in_use = 1

/obj/item/proc/updateSelfDialog()
	var/mob/M = src.loc
	if(istype(M) && M.client && M.machine == src)
		src.attack_self(M)

/obj/proc/hide(var/hide)
	set_invisibility(hide ? INVISIBILITY_MAXIMUM : initial(invisibility))
	level = hide ? 1 : initial(level)

/obj/proc/uses_undertile()
	return FALSE

/obj/proc/hear_talk(atom/movable/M, text, verb, datum/language/speaking, datum/say_message/say_message = null)
	if(ismob(M))
		SEND_SIGNAL(src, COMSIG_OBJ_HEAR_TALK, M, text, verb, speaking)
	if(talking_atom)
		talking_atom.catchMessage(text, M)

/obj/proc/see_emote(mob/M as mob, text, var/emote_type)
	return

/obj/proc/tesla_act(var/power, var/melt = FALSE)
	if(melt)
		visible_message(SPAN_DANGER("\The [src] melts down until ashes are left!"), visible_message_flags = LOCAL_MESSAGE)
		new /obj/effect/decal/cleanable/ash(loc)
		qdel(src)
		return
	being_shocked = 1
	var/power_bounced = power / 2
	tesla_zap(src, 3, power_bounced)
	addtimer(CALLBACK(src, PROC_REF(reset_shocked)), 10)

/obj/proc/reset_shocked()
	being_shocked = 0


/obj/show_message(msg, type, alt, alt_type, avoid_highlighting = FALSE)
	return

//To be called from things that spill objects on the floor.
//Makes an object move around randomly for a couple of tiles
/obj/proc/tumble(var/dist)
	if (dist >= 1)
		spawn()
			dist += rand(0,1)
			for(var/i = 1, i <= dist, i++)
				if(src)
					step(src, pick(NORTH,SOUTH,EAST,WEST))
					sleep(rand(2,4))

/**
 * Sets the `icon_species_tag` on the `/obj` based on the wearer specie, which is
 * then used by the icon generator to select the correct overlay of the object
 *
 * * wearer - A `/mob/living/carbon/human` to adapt the object to the specie of
 *
 * Returns `TRUE` on successful adaptation, `FALSE` otherwise
 */
/obj/proc/auto_adapt_species(mob/living/carbon/human/wearer)
	SHOULD_NOT_SLEEP(TRUE)
	if(icon_auto_adapt)
		icon_species_tag = ""
		if(wearer && length(icon_supported_species_tags))
			if(wearer.species.short_name in icon_supported_species_tags)
				icon_species_tag = wearer.species.short_name
				return TRUE
	return FALSE


//This function should be called on an item when it is:
//Built, autolathed, protolathed, crafted or constructed. At runtime, by players or machines

//It should NOT be called on things that:
//spawn at roundstart, are adminspawned, arrive on shuttles, spawned from vendors, removed from fridges and containers, etc
//This is useful for setting special behaviour for built items that shouldn't apply to those spawned at roundstart
/obj/proc/Created()
	return

/obj/proc/rotate(var/mob/user, var/anchored_ignore = FALSE)
	if(use_check_and_message(user))
		return

	if(anchored && !anchored_ignore)
		to_chat(user, SPAN_WARNING("\The [src] is bolted down to the floor!"))
		return

	set_dir(turn(dir, 90))
	update_icon()
	return TRUE

/obj/AltClick(var/mob/user)
	if(obj_flags & OBJ_FLAG_ROTATABLE)
		rotate(user)
		return
	if(obj_flags & OBJ_FLAG_ROTATABLE_ANCHORED)
		rotate(user, TRUE)
		return
	..()

/obj/get_examine_text(mob/user, distance, is_adjacent, infix, suffix, get_extended = FALSE)
	. = ..()
	if((obj_flags & OBJ_FLAG_ROTATABLE) || (obj_flags & OBJ_FLAG_ROTATABLE_ANCHORED))
		. += SPAN_SUBTLE("Can be rotated with alt-click.")
	if(contaminated)
		. += SPAN_ALIEN("\The [src] has been contaminated!")

// whether mobs can unequip and drop items into us or not
/obj/proc/can_hold_dropped_items()
	return TRUE

/obj/proc/damage_flags()
	. = 0
	if(has_edge(src))
		. |= DAMAGE_FLAG_EDGE
	if(is_sharp(src))
		. |= DAMAGE_FLAG_SHARP
		if(damtype == DAMAGE_BURN)
			. |= DAMAGE_FLAG_LASER

/obj/proc/set_pixel_offsets()
	return

//wash an object
/obj/proc/clean()
	clean_blood()
	color = initial(color)

/// Override this to customize the effects an activated signaler has.
/obj/proc/do_signaler()
	return


/**
 * Called when an access cable - from an IPC or from a roboticist tool - is inserted into an object.
 */
/obj/proc/insert_cable(obj/item/access_cable/cable, mob/user)
	user.drop_from_inventory(cable)
	cable.forceMove(src)
	cable.target = src

/**
 * Called when an access cable is removed from something, forcibly or not.
 * Override as needed to clear variables up.
 */
/obj/proc/remove_cable(obj/item/access_cable/cable)
	SHOULD_CALL_PARENT(TRUE)
	cable.target = null

/**
 * Called when an access cable - from an IPC or from a roboticist tool - is used on an object to interact with it.
 * For example, brings up diagnostics for an access port if it's hooked into one.
 */
/obj/proc/cable_interact(obj/item/access_cable/cable, mob/user)
	return

/*#############################################
				PERSISTENT
#############################################*/

/**
 * Called by the persistence subsystem to retrieve relevant persistent information to be stored in the database.
 * Expected to be overriden by derived objects.
 * RETURN: Associated list with custom information (e.g.: ["test" = "abc", "counter" = 123])
 */
/obj/proc/persistent_objects_get_content()
	return list()

/**
 * Called by the persistence subsystem to apply persistent data on the created object.
 * Expected to be overriden by derived objects.
 * PARAMS:
 * 	content = Associated list with custom information (e.g.: ["test" = "abc", "counter" = 123]).
 *	x,y,z = x-y-z coordinates of object, can be null.
 */
/obj/proc/persistent_objects_apply_content(content, x, y, z)
	return

/obj/get_object_size()
	return w_class

/// Finalize a product made by stack construction after setting its direction and fingerprints.
/obj/proc/on_stack_crafted(quantity, mob/user)
	return

/obj/vv_get_dropdown()
	. = ..()
	VV_DROPDOWN_OPTION("", "--- /obj ---")
	VV_DROPDOWN_OPTION(VV_HK_MASS_DEL_TYPE, "Delete all of type")

/obj/vv_do_topic(client/admin, action)
	if(action == VV_HK_MASS_DEL_TYPE)
		admin.vv_delete_objects_of_type(src)
		return
	return ..()

/client/proc/vv_delete_objects_of_type(obj/O)
	if(!check_rights(R_DEBUG|R_SERVER))	return

	var/O_type = O.type
	var/action_type = tgui_alert(usr, "Strict type ([O_type]) or type and all subtypes?", , list("Strict type", "Type and subtypes", "Cancel"))
	if(action_type == "Cancel" || !action_type)
		return

	var/del_action = tgui_alert(usr, "Are you really sure you want to delete all objects of type [O_type]?", , list("Yes", "No", "Hard Delete"))
	if (del_action == "No" || !del_action)
		return

	if(tgui_alert(usr, "Second confirmation required. Delete?", , list("Yes", "No")) != "Yes")
		return

	if(!check_rights(R_DEBUG|R_SERVER))
		return

	switch(action_type)
		if("Strict type")
			var/i = 0
			for(var/obj/Obj in world)
				if(Obj.type == O_type)
					i++
					if (del_action == "Hard Delete")
						Obj.Destroy(TRUE)
						del(Obj)
					else
						qdel(Obj)
			if(!i)
				to_chat(usr, "No objects of this type exist")
				return
			log_admin("[key_name(usr)] deleted all objects of type [O_type] ([i] objects deleted)")
			message_admins(SPAN_NOTICE("[key_name(usr)] deleted all objects of type [O_type] ([i] objects deleted)"))
		if("Type and subtypes")
			var/i = 0
			for(var/obj/Obj in world)
				if(istype(Obj,O_type))
					i++
					if (del_action == "Hard Delete")
						Obj.Destroy(TRUE)
						del(Obj)
					else
						qdel(Obj, TRUE)
			if(!i)
				to_chat(usr, "No objects of this type exist")
				return
			log_admin("[key_name(usr)] deleted all objects of type or subtype of [O_type] ([i] objects deleted)")
			message_admins(SPAN_NOTICE("[key_name(usr)] deleted all objects of type or subtype of [O_type] ([i] objects deleted)"))
	return TRUE
