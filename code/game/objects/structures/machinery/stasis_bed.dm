#define STASIS_TOGGLE_COOLDOWN 50
/obj/structure/machinery/stasis_bed
	name = "lifeform stasis unit"
	desc = "A not so comfortable looking bed with some nozzles at the top and bottom. It will keep someone in stasis."
	icon = 'icons/obj/machinery/sleeper.dmi'
	icon_state = "stasis"
	anchored = TRUE
	surface_height = 6

	buckle_lying = TRUE
	can_buckle = list(/mob/living/carbon/human)

	idle_power_usage = 300
	active_power_usage = 3000

	var/mob/living/carbon/human/occupant

	var/stasis_enabled = FALSE
	var/chilled_occupant = FALSE
	var/last_stasis_sound = FALSE
	var/stasis_can_toggle = 0

	/// The amount of Stasis Value that this machine provides to an occupant.
	var/stasis_power = 6

	/**
	 * The type of stasis this machine provides to an occupant.
	 * Two identical stasis source names do not stack.
	 */
	var/stasis_source_name = "Stasis Bed"

	/// Icon State of the on icon
	VAR_PRIVATE/mattress_state = "stasis_on"

	/// Stores the on effect
	VAR_PRIVATE/obj/effect/overlay/vis/mattress_on

	component_types = list(
		/obj/item/circuitboard/stasis_bed,
		/obj/item/stock_parts/micro_laser = 2,
		/obj/item/stock_parts/capacitor = 2
	)

/obj/structure/machinery/stasis_bed/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "ALT-click this to toggle it on or off."
	. += "Applies a [stasis_power]x stasis effect to any living creature buckled to an active stasis unit."
	. += "This causes effects such as bleeding and brain damage to accumulate [stasis_power]x slower."

/obj/structure/machinery/stasis_bed/upgrade_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Upgraded <b>microlasers</b> increase the unit's stasis strength."
	. += "Upgraded <b>capacitors</b> decrease the unit's power consumption."

/obj/structure/machinery/stasis_bed/Initialize(mapload, d, populate_components)
	. = ..()
	update_icon()

/obj/structure/machinery/stasis_bed/Destroy()
	QDEL_NULL(mattress_on)
	return ..()

/obj/structure/machinery/stasis_bed/on_changed_z_level(turf/old_turf, turf/new_turf, same_z_layer, notify_contents = TRUE)
	. = ..()
	if(!same_z_layer && mattress_on)
		SET_PLANE_EXPLICIT(mattress_on, PLANE_TO_TRUE(mattress_on.plane), src)

/obj/structure/machinery/stasis_bed/attackby(obj/item/attacking_item, mob/user)
	if(default_part_replacement(user, attacking_item))
		return TRUE
	else if(default_deconstruction_screwdriver(user, attacking_item))
		return TRUE
	else if(default_deconstruction_crowbar(user, attacking_item))
		return TRUE
	return ..()

/obj/structure/machinery/stasis_bed/RefreshParts()
	..()
	var/laser_rating = 0
	var/capacitor_rating = 0

	for(var/obj/item/stock_parts/P in component_parts)
		if(ismicrolaser(P))
			laser_rating += P.rating
		if(iscapacitor(P))
			capacitor_rating += P.rating

	stasis_power = initial(stasis_power) * laser_rating / 2
	idle_power_usage = (initial(idle_power_usage) * (laser_rating / 2)) / (capacitor_rating / 2)
	active_power_usage = (initial(active_power_usage) * laser_rating) / (capacitor_rating / 2)
	update_current_power_usage()


/obj/structure/machinery/stasis_bed/proc/play_power_sound()
	var/_running = stasis_running()
	if(last_stasis_sound != _running)
		var/sound_freq = rand(5120, 8800)
		if(_running)
			playsound(src, 'sound/machines/synth_yes.ogg', 50, TRUE, frequency = sound_freq)
		else
			playsound(src, 'sound/machines/synth_no.ogg', 50, TRUE, frequency = sound_freq)
		last_stasis_sound = _running

/obj/structure/machinery/stasis_bed/AltClick(mob/user)
	if((world.time >= stasis_can_toggle) && !use_check_and_message(user) && !(stat & (NOPOWER|BROKEN)))
		stasis_enabled = !stasis_enabled
		stasis_can_toggle = world.time + STASIS_TOGGLE_COOLDOWN
		playsound(src, 'sound/machines/click.ogg', 60, TRUE)
		balloon_alert_to_viewers("turned [stasis_enabled ? "on" : "off"]", vision_distance = 3)
		user.visible_message(SPAN_NOTICE("\The [src] [stasis_enabled ? "powers on" : "shuts down"]."), \
					SPAN_NOTICE("You [stasis_enabled ? "power on" : "shut down"] \the [src]."), \
					SPAN_NOTICE("You hear a nearby machine [stasis_enabled ? "power on" : "shut down"]."))
		play_power_sound()
		update_icon()

/obj/structure/machinery/stasis_bed/Exited(atom/movable/AM, atom/newloc)
	if(AM == occupant)
		var/mob/living/L = AM
		thaw_occupant(L)
		occupant = null
	. = ..()

/obj/structure/machinery/stasis_bed/proc/stasis_running()
	return stasis_enabled && !(stat & (NOPOWER|BROKEN))

/obj/structure/machinery/stasis_bed/update_icon()
	ClearOverlays()
	if(stat & BROKEN)
		icon_state = "[initial(icon_state)]_broken"
		return ..()
	icon_state = initial(icon_state)
	if(panel_open || (stat & MAINT))
		AddOverlays("stasis_maintenance")
	updateVisOverlay()

/obj/structure/machinery/stasis_bed/proc/updateVisOverlay()
	if(!mattress_state)
		remove_vis_contents(mattress_on)
		return
	var/_running = stasis_running()
	if(!mattress_on)
		mattress_on = new()
		mattress_on.icon = icon
		mattress_on.icon_state = mattress_state
		mattress_on.layer = layer
		SET_PLANE_EXPLICIT(mattress_on, PLANE_TO_TRUE(plane), src)
		mattress_on.dir = dir
		mattress_on.alpha = 0

	add_vis_contents(mattress_on)

	if(mattress_on.alpha ? !_running : _running)
		var/new_alpha = _running ? 255 : 0
		var/easing_direction = _running ? EASE_OUT : EASE_IN
		var/anim_time = _running ? 5 SECONDS : 2.5 SECONDS
		animate(mattress_on, time = anim_time, alpha = new_alpha, easing = CUBIC_EASING|easing_direction)

/obj/structure/machinery/stasis_bed/power_change()
	. = ..()
	play_power_sound()

/obj/structure/machinery/stasis_bed/proc/chill_occupant(mob/living/target)
	if(target != occupant)
		return
	var/freq = rand(24750, 26550)
	playsound(src, 'sound/effects/spray.ogg', 5, TRUE, 2, frequency = freq)
	target.ExtinguishMobCompletely()
	update_use_power(POWER_USE_ACTIVE)
	chilled_occupant = TRUE

/obj/structure/machinery/stasis_bed/proc/thaw_occupant(mob/living/target)
	if(target != occupant)
		return

	update_use_power(POWER_USE_IDLE)
	chilled_occupant = FALSE

/obj/structure/machinery/stasis_bed/post_buckle(mob/living/carbon/human/H)
	if(H.buckled_to == src)
		occupant = H
		if(stasis_running())
			chill_occupant(H)
	else
		thaw_occupant(H)
		occupant = null
	update_icon()

/obj/structure/machinery/stasis_bed/process()
	if(stat & (NOPOWER|BROKEN))
		return
	if(!occupant)
		update_use_power(POWER_USE_IDLE)
		return

	if(stasis_running())
		if(!chilled_occupant)
			chill_occupant(occupant)
		occupant.SetStasis(stasis_power, stasis_source_name)
	else if(chilled_occupant)
		thaw_occupant(occupant)

#undef STASIS_TOGGLE_COOLDOWN
