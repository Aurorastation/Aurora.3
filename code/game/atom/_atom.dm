/**
 * The base type for nearly all physical objects in SS13

 * Lots and lots of functionality lives here, although in general we are striving to move
 * as much as possible to the components/elements system
 */

/atom
	plane = GAME_PLANE
	layer = TURF_LAYER
	appearance_flags = DEFAULT_APPEARANCE_FLAGS

	/// pass_flags that we are. If any of this matches a pass_flag on a moving thing, by default, we let them through.
	var/pass_flags_self = NONE

	///First atom flags var
	var/flags_1 = NONE
	///Intearaction flags
	var/interaction_flags_atom = NONE
	/// Simple physical controls usable by tails and coarse graspers.
	var/allow_restricted_hand_interaction = FALSE

	var/update_icon_on_init	= FALSE // Default to 'no'.

	var/level = 2
	var/atom_flags = 0
	var/init_flags = 0
	var/list/fingerprints
	var/list/fingerprintshidden
	var/fingerprintslast = null
	var/list/blood_DNA
	var/list/other_DNA
	var/other_DNA_type = null
	var/was_bloodied
	var/blood_color
	var/last_bumped = 0
	var/pass_flags = 0
	/// The higher the germ level, the more germ on the atom.
	var/germ_level = GERM_LEVEL_AMBIENT
	/// Filter for actions. Used by lighting overlays.
	var/simulated = 1
	/// Shows up under a UV light.
	var/fluorescent

	/// Images or atoms to re-offset when this atom changes z-level plane offsets.
	var/list/image/update_on_z
	/// Overlays attached to this atom that need to be cut, re-offset, and re-added when this atom changes z-level plane offsets.
	var/list/image/update_overlays_on_z

	var/explosion_resistance

	/// Chemistry.
	var/datum/reagents/reagents = null
	var/list/reagents_to_add
	var/list/reagent_data

	//light stuff

	///Light systems, only one should be active at a time.
	var/light_system = STATIC_LIGHT
	///Range of the light in tiles. Zero means no light.
	var/light_range = 0
	///Intensity of the light. The stronger, the less shadows you will see on the lit area.
	var/light_power = 1
	///Hexadecimal RGB string representing the colour of the light. White by default.
	var/light_color = COLOR_WHITE
	///Boolean variable for toggleable lights. Has no effect without the proper light_system, light_range and light_power values.
	var/light_on = FALSE
	///Bitflags to determine lighting-related atom properties.
	var/light_flags = NONE
	/// Owned hybrid mask source.
	var/tmp/datum/dynamic_light_source/light
	/// Hybrid sources owned by or contained in this atom.
	var/tmp/list/hybrid_light_sources
	/// Owned static source.
	var/tmp/datum/static_light_source/static_light
	/// Static sources owned by or contained in this atom.
	var/tmp/list/static_light_sources
	/// Optional hybrid mask subtype; null selects the normal mask.
	var/light_mask_type
	/// Batch aggregate setters so producer work runs once after all fields change.
	var/tmp/light_update_in_progress = FALSE

	//Values should avoid being close to -16, 16, -48, 48 etc.
	//Best keep them within 10 units of a multiple of 32, as when the light is closer to a wall, the probability
	//that a shadow extends to opposite corners of the light mask square is increased, resulting in more shadow
	//overlays.
	///x offset for dynamic lights on this atom
	var/light_pixel_x
	///y offset for dynamic lights on this atom
	var/light_pixel_y

	var/tmp/default_pixel_x
	var/tmp/default_pixel_y
	var/tmp/default_pixel_z
	var/tmp/default_pixel_w

	/*
	 * EXTRA DESCRIPTIONS
	 * Adds additional information of different types about a given object.
	 * get_examine_text() in "obj\game\code\atom\atom_examine.dm" handles structure, formatting, etc.
	 *
	 * Most of these vars only concern objs, but they are initialized here in case any functionality
	 * is migrated elsewhere.
	 *
	 * These vars should not be set in the object definition, but in defined funcs just beneath definition.
	 */

	/// Text about the atom's damage/condition. Gets built by children of /atom/proc/condition_hints()
	var/desc_damagecondition = null

	/// Text about the atom's extended description, if any exists. Should be a regular string.
	var/desc_extended = null

	/// Informs the user about how to use the item or about game controls. Gets built by children of /atom/proc/mechanics_hints()
	var/desc_mechanics = null

	/// Informs the user about how to assemble or disassemble the item. Gets built by children of /atom/proc/build_hints()
	var/desc_build = null

	/// Blue text (SPAN_NOTICE()), informing the user about what upgrades the item has and what they do. Gets built by children of /atom/proc/upgrade_hints()
	var/desc_upgrade = null

	/// Informs the user about how they can use an object to antagonize. Gets built by children of /atom/proc/antag_hints()
	var/desc_antag = null

	/// Feedback text. Gets built by children of /atom/proc/feedback_hints()
	var/desc_feedback = null

	/* SSicon_update VARS */

	/// When was the last time (in `world.time`) that the icon of this atom was updated via `SSicon_update`
	var/tmp/last_icon_update = null

	/// If the atom is currently queued to have it's icon updated in `SSicon_update`
	var/tmp/icon_update_queued = FALSE

	/// How this atom should react to having its astar blocking checked
	var/can_astar_pass = CANASTARPASS_DENSITY

	/// This atom's cache of non-protected overlays, used for normal icon additions. Do not manipulate directly- See SSoverlays.
	var/list/atom_overlay_cache

	/// This atom's cache of overlays that can only be removed explicitly, like C4. Do not manipulate directly- See SSoverlays.
	var/list/atom_protected_overlay_cache

	/// The mob currently interacting with the atom during a `do_after` timer. Used to validate `DO_TARGET_UNIQUE_ACT` flag checks.
	var/mob/do_unique_target_user

	/// The armor of this object, turned into an armor datum.
	var/list/armor
	/// The type of armor we should create whenever armor is made.
	var/armor_type = /datum/armor
	/// The armor datum. Contains all the armor-related goodies.
	var/datum/armor/armor_datum

/atom/Destroy(force)
	if(opacity)
		updateVisibility(src)

	QDEL_NULL(reagents)

	// Checking length(overlays) before cutting has significant speed benefits
	if(length(overlays))
		overlays.Cut()

	if (length(underlays))
		underlays.Cut()

	QDEL_NULL(light)
	QDEL_NULL(static_light)
	LAZYNULL(static_light_sources)
	LAZYNULL(hybrid_light_sources)

	if(smoothing_flags & SMOOTH_QUEUED)
		SSicon_smooth.remove_from_queues(src)

	// We're being destroyed, no need to update the icon
	if(icon_update_queued)
		SSicon_update.remove_from_queue(src)

	LAZYNULL(atom_overlay_cache)
	if(length(atom_protected_overlay_cache))
		LAZYCLEARLIST(atom_protected_overlay_cache)
	LAZYNULL(atom_colours)
	LAZYNULL(cached_color_filter)
	LAZYNULL(update_on_z)
	LAZYNULL(update_overlays_on_z)

	// The component is attached to us normaly and will be deleted elsewhere
	orbiters = null
	do_unique_target_user = null
	for(var/datum/langchat_bubble/entry as anything in langchat_images)
		for(var/mob/listener as anything in entry.listeners)
			if(listener.client)
				listener.client.images -= entry.bubble
	langchat_images = null
	QDEL_NULL(armor_datum)
	return ..()

/atom/proc/handle_ricochet(obj/projectile/ricocheting_projectile)
	var/turf/p_turf = get_turf(ricocheting_projectile)
	var/face_direction = get_dir(src, p_turf) || get_dir(src, ricocheting_projectile)
	var/face_angle = dir2angle(face_direction)
	var/incidence_s = GET_ANGLE_OF_INCIDENCE(face_angle, (ricocheting_projectile.Angle + 180))
	var/a_incidence_s = abs(incidence_s)
	if(a_incidence_s > 90 && a_incidence_s < 270)
		return FALSE
	// if((ricocheting_projectile.armor_flag in list(BULLET, BOMB)) && ricocheting_projectile.ricochet_incidence_leeway)
	// 	if((a_incidence_s < 90 && a_incidence_s < 90 - ricocheting_projectile.ricochet_incidence_leeway) || (a_incidence_s > 270 && a_incidence_s -270 > ricocheting_projectile.ricochet_incidence_leeway))
	// 		return FALSE
	var/new_angle_s = SIMPLIFY_DEGREES(face_angle + incidence_s)
	ricocheting_projectile.set_angle(new_angle_s)
	return TRUE

/atom/proc/CanMoveOnto(atom/movable/mover, turf/target, height=1.5, direction = 0)
	//Purpose: Determines if the object can move through this
	//Uses regular limitations plus whatever we think is an exception for the purpose of
	//moving up and down z levles
	return CanPass(mover, target, height, 0)

/**
 * Purpose: Determines if the object (or airflow) can pass this atom.
 * Called by: Movement, airflow.
 *
 * **PLEASE STOP USING THIS PROC, use the `pass_flags_self` flags to determine what can pass unless you literally have no other choice**
 *
 * * atom/movable/mover - The moving atom (can be null)
 * * turf/target - Target turf
 * * height - "height", whatever that means.
 * * air_group - air group (ZAS bullshit)
 *
 * Returns Boolean if can pass.
 */
/atom/proc/CanPass(atom/movable/mover, turf/target, height=1.5, air_group = 0)
	// I have condensed TG's `CanAllowThrough()` into this proc
	// Because some procs send null as a mover
	if(mover)
		if(mover.movement_type & PHASING)
			return TRUE
		if(mover.pass_flags & pass_flags_self)
			return TRUE
		if(mover.throwing && (pass_flags_self & LETPASSTHROW))
			return TRUE

	return (!density || !height || air_group)

/// Whether a dense object above this atom covers it on the same turf.
/atom/proc/IsObscured(ignore_window_cover = FALSE)
	if(!isturf(loc))
		return FALSE
	var/turf/target_turf = loc
	for(var/atom/movable/cover as anything in target_turf.contents)
		if(ignore_window_cover && istype(cover, /obj/structure/window))
			continue
		if(cover.density && (cover.atom_flags & ATOM_FLAG_OBSCURES_BELOW) && cover.layer > layer)
			return TRUE
	return FALSE

/**
 * An atom we have buckled or is contained within us has tried to move.
 */
/atom/proc/relaymove(mob/living/user, direction)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_CALL_PARENT(TRUE)

	if(SEND_SIGNAL(src, COMSIG_ATOM_RELAYMOVE, user, direction) & COMSIG_BLOCK_RELAYMOVE)
		return
	return


/**
 * An atom has entered this atom's contents
 *
 * Default behaviour is to send the [COMSIG_ATOM_ENTERED]
 *
 * Aurora note: old_locs is not populated currently, and will always be null
 */
/atom/Entered(atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SEND_SIGNAL(src, COMSIG_ATOM_ENTERED, arrived, old_loc, old_locs)
	SEND_SIGNAL(arrived, COMSIG_ATOM_ENTERING, src, old_loc, old_locs)

	//Observables event, Aurora snowflake code
	GLOB.entered_event.raise_event(src, arrived, old_loc)

/**
 * An atom is attempting to exit this atom's contents
 *
 * Default behaviour is to send the [COMSIG_ATOM_EXIT]
 */
/atom/Exit(atom/movable/leaving, direction)
	// Don't call `..()` here, otherwise `Uncross()` gets called.
	// See the doc comment on `Uncross()` to learn why this is bad.

	if(SEND_SIGNAL(src, COMSIG_ATOM_EXIT, leaving, direction) & COMPONENT_ATOM_BLOCK_EXIT)
		return FALSE

	//Observables event, Aurora snowflake code
	GLOB.exited_event.raise_event(src, leaving, get_step_towards(src, direction))

	return TRUE

/**
 * An atom has exited this atom's contents
 *
 * Default behaviour is to send the [COMSIG_ATOM_EXITED]
 */
/atom/Exited(atom/movable/gone, direction)
	SEND_SIGNAL(src, COMSIG_ATOM_EXITED, gone, direction)

/**
 * Returns true if this atom has gravity for the passed in turf
 *
 * Sends signals [COMSIG_ATOM_HAS_GRAVITY] and [COMSIG_TURF_HAS_GRAVITY], both can force gravity with
 * the forced gravity var.
 *
 * micro-optimized to hell because this proc is very hot, being called several times per movement every movement.
 *
 * This is slightly different from TG's version due to Aurora reasons.
 */
/atom/proc/has_gravity(turf/gravity_turf)
	if(!isturf(gravity_turf))
		gravity_turf = get_turf(src)

		if(!gravity_turf)//no gravity in nullspace
			return FALSE

	var/list/forced_gravity = list()
	SEND_SIGNAL(src, COMSIG_ATOM_HAS_GRAVITY, gravity_turf, forced_gravity)
	SEND_SIGNAL(gravity_turf, COMSIG_TURF_HAS_GRAVITY, src, forced_gravity)
	if(length(forced_gravity))
		var/positive_grav = max(forced_gravity)
		var/negative_grav = min(min(forced_gravity), 0) //negative grav needs to be below or equal to 0

		//our gravity is sum of the most massive positive and negative numbers returned by the signal
		//so that adding two forced_gravity elements with an effect size of 1 each doesnt add to 2 gravity
		//but negative force gravity effects can cancel out positive ones

		return (positive_grav + negative_grav)

	var/area/turf_area = gravity_turf.loc

	return turf_area.has_gravity()

/**
 * This proc is used for telling whether something can pass by this atom in a given direction, for use by the pathfinding system.
 *
 * Trying to generate one long path across the station will call this proc on every single object on every single tile that we're seeing if we can move through, likely
 * multiple times per tile since we're likely checking if we can access said tile from multiple directions, so keep these as lightweight as possible.
 *
 * For turfs this will only be used if pathing_pass_method is TURF_PATHING_PASS_PROC
 *
 * Arguments:
 * * to_dir - What direction we're trying to move in, relevant for things like directional windows that only block movement in certain directions
 * * pass_info - Datum that stores info about the thing that's trying to pass us
 *
 * IMPORTANT NOTE: /turf/proc/LinkBlockedWithAccess assumes that overrides of CanAStarPass will always return true if density is FALSE
 * If this is NOT you, ensure you edit your can_astar_pass variable. Check __DEFINES/path.dm
 **/
/atom/proc/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(pass_info.pass_flags & pass_flags_self)
		return TRUE
	. = !density

///Setter for the `density` variable to append behavior related to its changing.
/atom/proc/set_density(new_value)
	SHOULD_CALL_PARENT(TRUE)
	if(density == new_value)
		return
	. = density
	density = new_value
	SEND_SIGNAL(src, COMSIG_ATOM_DENSITY_CHANGED)

/**
 * Generic wrapper for setting an atom's armor. Can be overridden if needed.
 */
/atom/proc/set_armor(list/armor_values, armor_flags, hidden, force_armor_type)
	SHOULD_CALL_PARENT(TRUE)

	if(force_armor_type)
		armor_datum = new force_armor_type(src, armor_values, armor_flags, hidden)
	else
		armor_datum = new armor_type(src, armor_values, armor_flags, hidden)

	if(istype(armor_datum))
		return TRUE

	return FALSE

/**
 * Generic wrapper to get an atom's armor. Mostly here to be overridden if needed.
 */
/atom/proc/get_armor()
	return armor_datum
