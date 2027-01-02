/mob/living/heavy_vehicle/handle_disabilities()
	return

/mob/living/heavy_vehicle/handle_status_effects()
	return

/mob/living/heavy_vehicle/Life(seconds_per_tick, times_fired)

	// Size offsets for large mechs.
	if(offset_x && pixel_x != offset_x)
		pixel_x = offset_x
	if(offset_y && pixel_y != offset_y)
		pixel_y = offset_y

	for(var/thing in pilots)
		var/mob/pilot = thing
		if(pilot.loc != src) // Admin jump or teleport/grab.
			remove_pilot(pilot)

	if(radio)
		var/radio_check = head?.radio && head.radio.is_functional() && get_cell()
		if(radio.is_on() != radio_check)
			radio.set_on(radio_check)

	if(camera)
		var/camera_status = camera_enabled && head?.camera && head.camera.is_functional()
		if(camera.status != camera_status)
			camera.set_status(camera_status)

	if(body)
		body.update_air(hatch_closed && use_air)

	var/powered = FALSE
	var/obj/item/cell/C = get_cell()
	if(C)
		powered = drain_cell_power(calc_power_draw()) > 0
		if(powered && C.percent() <= 15)
			queue_voice_alarm('sound/mecha/lowpowernano.ogg', 1.9 SECONDS, 30 SECONDS)

	// A hover that stopped a fall is no longer queued for gravity checks.
	if(legs?.hover && isopenturf(loc) && !can_ztravel())
		ADD_FALLING_ATOM(src)

	if(!powered)
		//Shut down all systems
		if (!power && sound_looping) // This is stupid why is this a second var?
			soundloop.stop()
			sound_looping = FALSE
		if(head)
			head.active_sensors = FALSE
		for(var/hardpoint in hardpoints)
			var/obj/item/mecha_equipment/M = hardpoints[hardpoint]
			if(istype(M) && M.active && M.passive_power_use)
				M.deactivate()

	updatehealth()
	if(health <= 0 && stat != DEAD)
		death()
	else if(damage_visual_tier >= MECH_COMPONENT_DAMAGE_DAMAGED_TOTAL && prob(8))
		spark(src, 2)

	..()

	lying = 0 // Fuck off, carp.
	handle_vision(powered)
	handle_hud_icons()

/mob/living/heavy_vehicle/think()
	var/mob/resolved_following
	if(following)
		resolved_following = following.resolve()

	if(length(pilots))
		if(resolved_following && !(resolved_following in pilots)) // if the person we're following is our pilot, we keep following them, otherwise we drop them
			unassign_following()
		return

	if(following)
		if(isturf(loc) && can_move())
			if(resolved_following)
				GLOB.move_manager.move_to(src, resolved_following, follow_distance, legs.move_delay)
			else
				unassign_following()
		else
			GLOB.move_manager.stop_looping(src)

/mob/living/heavy_vehicle/get_cell(force)
	RETURN_TYPE(/obj/item/cell)
	if(power == MECH_POWER_ON || force) //For most intents we can assume that a powered off exosuit acts as if it lacked a cell
		return body ? body.cell : null
	return null

/mob/living/heavy_vehicle/proc/calc_power_draw()
	var/total_draw = 0
	for(var/hardpoint in hardpoints)
		var/obj/item/mecha_equipment/I = hardpoints[hardpoint]
		if(!istype(I))
			continue
		total_draw += I.passive_power_use

	if(head && head.active_sensors)
		total_draw += head.power_use

	if(body)
		total_draw += body.power_use

	return total_draw

/mob/living/heavy_vehicle/handle_environment(var/datum/gas_mixture/environment)
	..()
	if(!environment) return
	//Mechs and vehicles in general can be assumed to just tend to whatever ambient temperature
	if(abs(environment.temperature - bodytemperature) > 10 )
		bodytemperature += ((environment.temperature - bodytemperature) / 3)

	if(environment.temperature >= T0C+1400) //A bit higher because I like to assume there's a difference between a mech and a wall
		apply_damage(damage = environment.temperature /5 , damagetype = DAMAGE_BURN)
	//A possibility is to hook up interface icons here. But this works pretty well in my experience
		if(prob(5))
			visible_message(SPAN_DANGER("\The [src]'s hull bends and buckles under the intense heat!"))

/mob/living/heavy_vehicle/death(var/gibbed)
	// Salvage moves into the wreck unless we're exploding violently.
	var/obj/wreck = new wreckage_path(get_turf(src), src, gibbed)
	wreck.name = "wreckage of \the [name]"
	if(!gibbed)
		if(arms && (arms.loc != src))
			arms = null
		if(legs && (legs.loc != src))
			legs = null
		if(head && (head.loc != src))
			head = null
		if(body && (body.loc != src))
			body = null

	explosion(get_turf(loc), 0, 0, 1, 3)

	// Eject the pilot.
	spill_cockpit_blood()
	if(LAZYLEN(pilots))
		hatch_locked = 0 // So they can get out.
		for(var/mob/pilot in pilots)
			pilot.body_return()
			eject(pilot, silent=1)
			if(remote_network && istype(pilot, /mob/living/simple_animal/spiderbot))
				pilot.gib()
				pilots.Remove(pilot)

	// Handle the rest of things.
	..(gibbed, (gibbed ? "explodes!" : "grinds to a halt before collapsing!"))
	if(!gibbed)
		qdel(src)

/mob/living/heavy_vehicle/gib()
	death(1)

	// Get a turf to play with.
	var/turf/T = get_turf(src)
	if(!T)
		qdel(src)
		return

	// Hurl our component pieces about.
	var/list/stuff_to_throw = list()
	for(var/obj/item/thing in list(arms, legs, head, body))
		if(thing) stuff_to_throw += thing
	for(var/hardpoint in hardpoints)
		if(hardpoints[hardpoint])
			var/obj/item/thing = hardpoints[hardpoint]
			thing.screen_loc = null
			stuff_to_throw += thing
	for(var/obj/item/thing in stuff_to_throw)
		thing.forceMove(T)
		thing.throw_at(get_edge_target_turf(src,pick(GLOB.alldirs)),rand(3,6),40)
	explosion(T, -1, 0, 2)
	qdel(src)
	return

/mob/living/heavy_vehicle/handle_vision(powered)
	var/was_blind = sight & BLIND
	var/new_sight = sight
	if(head)
		new_sight = head.get_sight(powered)
		see_invisible = head.get_invisible(powered)
		lighting_cutoff = head.get_lighting_cutoff(power_profiled_time)
	if(!hatch_closed || (body && (body.pilot_coverage < 100 || body.transparent_cabin)))
		new_sight &= ~BLIND

	set_sight(new_sight)
	sync_lighting_plane_cutoff()

	if(sight & BLIND && !was_blind)
		for(var/mob/pilot in pilots)
			to_chat(pilot, SPAN_WARNING("The camera sensors flicker out and you lose sight of the outside world!"))

/mob/living/heavy_vehicle/additional_sight_flags()
	return sight

/mob/living/heavy_vehicle/additional_see_invisible()
	return see_invisible
