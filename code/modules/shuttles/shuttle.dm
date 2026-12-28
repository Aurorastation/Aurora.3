//shuttle moving state defines are in setup.dm

/datum/shuttle
	var/name = ""
	var/warmup_time = 0
	var/pilot_skill_level = null
	var/moving_status = SHUTTLE_IDLE

	/// Can be both a single area type or a list of areas.
	var/list/shuttle_area
	/// This variable is type-abused initially: specify the landmark_tag, not the actual landmark.
	var/obj/effect/shuttle_landmark/current_location
	var/list/shuttle_computers = list()

	/// The time at which the shuttle arrives when long jumping
	var/arrive_time = 0
	var/flags = 0
	/// Used with SHUTTLE_FLAGS_PROCESS, as well as to store current state.
	var/process_state = IDLE_STATE
	var/category = /datum/shuttle
	/// how many multiz levels, starts at 0
	var/multiz = 0

	var/ceiling_type = /turf/simulated/floor/airless/ceiling

	var/sound_takeoff = 'sound/effects/shuttle_takeoff.ogg'
	var/sound_landing = 'sound/effects/shuttle_landing.ogg'

	/// Whether shuttle downs non-buckled_to people when it moves
	var/knockdown = TRUE

	/**
	 * This shuttle will/won't be initialised automatically.
	 * If set to `TRUE`, you are responsible for initialzing the shuttle manually.
	 * Useful for shuttles that are initialed by map_template loading, or shuttles that are created in-game or not used.
	 */
	var/defer_initialisation = FALSE

	/// Tag of mothershuttle
	var/mothershuttle
	/// Tag of mothershuttle landmark, defaults to starting location
	var/motherdock

	/// Decides whether or not things get squished when it moves.
	var/squishes = TRUE
	/// Snowflake variable for the cargo elevator. Decides whether you will take fall damage or not.
	var/cargo_elevator = FALSE

	/// Whether the shuttle can rotate.
	/// If true, the shuttle can rotate, and is guaranteed to look correct in all orientations.
	/// If false, the shuttle will not rotate and will maintain its original orientation always.
	var/can_rotate = FALSE

/datum/shuttle/New(_name, var/obj/effect/shuttle_landmark/initial_location)
	..()
	if(_name)
		src.name = _name

	var/list/areas = list()
	if(!islist(shuttle_area))
		shuttle_area = list(shuttle_area)
	for(var/T in shuttle_area)
		var/area/A = locate(T)
		if(!istype(A))
			CRASH("Shuttle \"[name]\" couldn't locate area [T].")
		areas += A
		RegisterSignal(A, COMSIG_QDELETING, PROC_REF(remove_shuttle_area))
	shuttle_area = areas

	if(initial_location)
		current_location = initial_location
	else
		current_location = SSshuttle.get_landmark(current_location)
	if(!istype(current_location))
		CRASH("Shuttle \"[name]\" could not find its starting location.")

	if(src.name in SSshuttle.shuttles)
		CRASH("A shuttle with the name '[name]' is already defined.")
	SSshuttle.shuttles[src.name] = src
	for(var/obj/structure/machinery/computer/shuttle_control/SC as anything in SSshuttle.lonely_shuttle_computers)
		if(SC.shuttle_tag == name)
			SSshuttle.lonely_shuttle_computers -= SC
			shuttle_computers += SC
	if(flags & SHUTTLE_FLAGS_PROCESS)
		SSshuttle.process_shuttles += src
	if(flags & SHUTTLE_FLAGS_SUPPLY)
		if(SScargo.shuttle)
			CRASH("A supply shuttle is already defined.")
		SScargo.shuttle = src

/datum/shuttle/Destroy()
	current_location = null

	SSshuttle.shuttles -= src.name
	SSshuttle.process_shuttles -= src
	if(SScargo.shuttle == src)
		SScargo.shuttle = null

	. = ..()

/datum/shuttle/proc/short_jump(var/obj/effect/shuttle_landmark/destination)
	if(moving_status != SHUTTLE_IDLE) return

	var/obj/effect/shuttle_landmark/start_location = current_location

	moving_status = SHUTTLE_WARMUP
	callHook("shuttle_moved", list(start_location,destination))
	if(sound_takeoff)
		if(!fuel_check(TRUE)) // Check for fuel, but don't use any.
			return
		playsound(current_location, sound_takeoff, 25, 20)
	spawn(get_effective_warmup_time())
		if(moving_status == SHUTTLE_IDLE)
			return	//someone cancelled the launch

		if(!fuel_check()) //fuel error (probably out of fuel) occured, so cancel the launch
			var/datum/shuttle/autodock/S = src
			if(istype(S))
				S.cancel_launch(null)
			return

		moving_status = SHUTTLE_INTRANSIT //shouldn't matter but just to be safe
		attempt_move(destination)
		moving_status = SHUTTLE_IDLE

/datum/shuttle/proc/long_jump(var/obj/effect/shuttle_landmark/destination, var/obj/effect/shuttle_landmark/interim, var/travel_time)
	if(moving_status != SHUTTLE_IDLE)
		return

	var/obj/effect/shuttle_landmark/start_location = current_location

	moving_status = SHUTTLE_WARMUP
	callHook("shuttle_moved", list(start_location, destination))
	if(sound_takeoff)
		if(!fuel_check(TRUE)) // Check for fuel, but don't use any.
			return
		playsound(current_location, sound_takeoff, 50, 20)
	spawn(get_effective_warmup_time())
		if(moving_status == SHUTTLE_IDLE)
			return	//someone cancelled the launch

		if(!fuel_check()) //fuel error (probably out of fuel) occured, so cancel the launch
			var/datum/shuttle/autodock/S = src
			if(istype(S))
				S.cancel_launch(null)
			return

		arrive_time = world.time + travel_time*10
		moving_status = SHUTTLE_INTRANSIT
		if(attempt_move(interim))
			on_move_interim()
			var/fwooshed = 0
			destination.deploy_landing_indicators(src)
			while (world.time < arrive_time)
				if(!fwooshed && (arrive_time - world.time) < 100)
					fwooshed = 1
					playsound(destination, sound_landing, 50, 20)
				sleep(5)
			if(!attempt_move(destination))
				destination.clear_landing_indicators()
				attempt_move(start_location) //try to go back to where we started. If that fails, I guess we're stuck in the interim location

		moving_status = SHUTTLE_IDLE

/datum/shuttle/proc/get_effective_warmup_time()
	if(isnull(pilot_skill_level))
		return warmup_time * 10
	var/mod = max(0.5, 1 - (pilot_skill_level - SKILL_LEVEL_FAMILIAR) * 0.15)
	return warmup_time * 10 * mod

/datum/shuttle/proc/fuel_check()
	return 1 //fuel check should always pass in non-overmap shuttles (they have magic engines)

/*****************
* Shuttle Moved Handling * (Observer Pattern Implementation: Shuttle Moved)
* Shuttle Pre Move Handling * (Observer Pattern Implementation: Shuttle Pre Move)
*****************/

/datum/shuttle/proc/attempt_move(var/obj/effect/shuttle_landmark/destination)
	if(current_location == destination)
		return FALSE

	if(!destination.is_valid(src))
		if(SSmapping.level_trait(destination.z, ZTRAIT_OVERMAP))
			log_world("ERROR: Shuttle [name] refused a move from [current_location.landmark_tag] ([current_location.x], [current_location.y], [current_location.z]) to overmap landmark [destination.landmark_tag] ([destination.x], [destination.y], [destination.z]).")
		return FALSE
	if(current_location.cannot_depart(src))
		return FALSE
	testing("[src] moving to [destination]. Areas are [english_list(shuttle_area)]")
	var/rotation = get_rotation(destination)
	var/list/translation = list()
	for(var/area/A in shuttle_area)
		testing("Moving [A]")
		translation += get_turf_translation(get_turf(current_location), get_turf(destination), A.contents, rotation)
	var/old_location = current_location
	GLOB.shuttle_pre_move_event.raise_event(src, old_location, destination)
	shuttle_moved(destination, translation, rotation)
	GLOB.shuttle_moved_event.raise_event(src, old_location, destination)
	destination.shuttle_arrived(src)
	return TRUE

//just moves the shuttle from A to B, if it can be moved
//A note to anyone overriding move in a subtype. shuttle_moved() must absolutely not, under any circumstances, fail to move the shuttle.
//If you want to conditionally cancel shuttle launches, that logic must go in short_jump(), long_jump() or attempt_move()
/datum/shuttle/proc/shuttle_moved(var/obj/effect/shuttle_landmark/destination, var/list/turf_translation, rotation = 0)

	if((flags & SHUTTLE_FLAGS_ZERO_G))
		var/new_grav = 1
		if(destination.landmark_flags & SLANDMARK_FLAG_ZERO_G)
			var/area/new_area = get_area(destination)
			new_grav = new_area.has_gravity
		for(var/area/our_area in shuttle_area)
			if(our_area.has_gravity != new_grav)
				our_area.gravitychange(new_grav)

	for(var/turf/src_turf in turf_translation)
		var/turf/dst_turf = turf_translation[src_turf]
		if((squishes || cargo_elevator) && src_turf.is_solid_structure()) //in case someone put a hole in the shuttle and you were lucky enough to be under it
			for(var/atom/movable/AM in dst_turf)
				if(AM.movable_flags & MOVABLE_FLAG_DEL_SHUTTLE)
					qdel(AM)
					continue
				if(!AM.simulated)
					continue
				if(isliving(AM))
					var/mob/living/safety_hater = AM
					if(squishes)
						safety_hater.gib()
					else if(cargo_elevator)
						safety_hater.visible_message(
							SPAN_WARNING("[visual_actor(safety_hater)] falls down the cargo elevator hatch!"),
							SPAN_WARNING("You fall down the cargo elevator hatch!")
						)
						shake_camera(safety_hater, 10, 1)
						safety_hater.fall_impact(1)
						safety_hater.apply_damage(20, DAMAGE_PAIN)
				else
					if(squishes)
						qdel(AM) //it just gets atomized I guess? TODO throw it into space somewhere, prevents people from using shuttles as an atom-smasher
	var/list/powernets = list()
	for(var/area/A in shuttle_area)
		// if there was a zlevel above our origin, erase our ceiling now we're leaving
		var/turf/T = get_turf(current_location)
		if(GET_TURF_ABOVE(T))
			for(var/turf/TO in A.contents)
				var/turf/TA = GET_TURF_ABOVE(TO)
				if(istype(TA, ceiling_type))
					TA.ChangeTurf(get_base_turf_by_area(TA), 1, 1)
		if(knockdown)
			for(var/mob/living/carbon/M in A)
				spawn(0)
					var/obj/structure/bed/handrail/nearby_handrail = locate() in range(1, M)
					var/catch_chance = (M.get_conditioning_skill_level() - SKILL_LEVEL_UNFAMILIAR) * 20
					if(nearby_handrail)
						catch_chance *= 1.5
					if(M.buckled_to)
						to_chat(M, SPAN_WARNING("Sudden acceleration presses you into your chair!"))
						shake_camera(M, 3, 1)
					else if(M.Check_Shoegrip(FALSE))
						to_chat(M, SPAN_WARNING("You feel immense pressure in your feet as you cling to the floor!"))
						M.apply_damage(10, DAMAGE_PAIN, BP_L_FOOT)
						M.apply_damage(10, DAMAGE_PAIN, BP_R_FOOT)
						shake_camera(M, 5, 1)
					else if(!M.incapacitated() && (nearby_handrail || M.Check_Dense_Object(FALSE)) && prob(catch_chance))
						M.visible_message(
							SPAN_NOTICE("[visual_actor(M, M.name)] catches hold of something as the shuttle accelerates!"),
							SPAN_WARNING("The floor lurches beneath you, but you catch hold of something within reach!")
						)
						shake_camera(M, 5, 1)
					else
						to_chat(M, SPAN_WARNING("The floor lurches beneath you!"))
						shake_camera(M, 10, 1)
						M.visible_message(SPAN_WARNING("[visual_actor(M, M.name)] is tossed around by the sudden acceleration!"))
						M.throw_at_random(FALSE, 4, 1)
						M.Weaken(3)

		for(var/obj/structure/cable/C in A)
			powernets |= C.powernet

	translate_turfs(turf_translation, current_location.base_area, current_location.base_turf, TRUE, rotation)
	current_location = destination

	// if there's a zlevel above our destination, paint in a ceiling on it so we retain our air
	var/turf/T = get_turf(current_location)
	if(GET_TURF_ABOVE(T))
		for(var/area/A in shuttle_area)
			for(var/turf/TD in A.contents)
				TD.update_icon()
				var/turf/TA = GET_TURF_ABOVE(TD)
				if(istype(TA, get_base_turf_by_area(TA)) || (istype(TA) && TA.is_open()))
					if(get_area(TA) in shuttle_area)
						continue
					TA.ChangeTurf(ceiling_type, TRUE, TRUE, TRUE)

	// Rotation can move a wide object's origin across a compartment boundary.
	// Snapshot the passengers first so each receives exactly one callback.
	var/list/moved_atoms = list()
	for(var/area/sub_area in shuttle_area)
		for(var/atom/movable/movable in sub_area)
			moved_atoms |= movable
	for(var/atom/movable/movable as anything in moved_atoms)
		if(!QDELETED(movable))
			movable.afterShuttleMove(destination, rotation)

	// Remove all powernets that were affected, and rebuild them.
	var/list/cables = list()
	for(var/datum/powernet/P in powernets)
		cables |= P.cables
		qdel(P)
	for(var/obj/structure/cable/C in cables)
		if(!C.powernet)
			var/datum/powernet/NewPN = new()
			NewPN.add_cable(C)
			propagate_network(C,C.powernet)

	if(mothershuttle)
		var/datum/shuttle/mothership = SSshuttle.shuttles[mothershuttle]
		if(mothership)
			if(current_location.landmark_tag == motherdock)
				mothership.shuttle_area |= shuttle_area
			else
				mothership.shuttle_area -= shuttle_area

//returns 1 if the shuttle has a valid arrive time
/datum/shuttle/proc/has_arrive_time()
	return (moving_status == SHUTTLE_INTRANSIT)

/datum/shuttle/proc/find_children()
	. = list()
	for(var/shuttle_name in SSshuttle.shuttles)
		var/datum/shuttle/shuttle = SSshuttle.shuttles[shuttle_name]
		if(shuttle.mothershuttle == name)
			. += shuttle

//Returns those areas that are not actually child shuttles.
/datum/shuttle/proc/find_childfree_areas()
	. = shuttle_area.Copy()
	for(var/datum/shuttle/child in find_children())
		. -= child.shuttle_area

/datum/shuttle/autodock/proc/get_location_name()
	if(moving_status == SHUTTLE_INTRANSIT)
		return "In transit"
	return current_location.name

/datum/shuttle/autodock/proc/get_destination_name()
	if(!next_location)
		return "None"
	return next_location.name

/datum/shuttle/proc/set_process_state(var/new_state)
	process_state = new_state
	for(var/obj/structure/machinery/computer/shuttle_control/SC as anything in shuttle_computers)
		SC.update_helmets(src)

/datum/shuttle/proc/on_move_interim()
	return

/// Returns the clockwise rotation needed to align the shuttle with destination.
/datum/shuttle/proc/get_rotation(obj/effect/shuttle_landmark/destination)
	if(!(current_location.dir in GLOB.cardinals) || !(destination.dir in GLOB.cardinals))
		CRASH("Shuttle [name] attempted to move between non-cardinal landmarks: [current_location] and [destination].")
	if(can_rotate)
		return SIMPLIFY_DEGREES(dir2angle(destination.dir) - dir2angle(current_location.dir))
	else
		return 0

/datum/shuttle/proc/remove_shuttle_area(area/area_to_remove)
	UnregisterSignal(area_to_remove, COMSIG_QDELETING)
	SSshuttle.shuttle_areas -= area_to_remove
	shuttle_area -= area_to_remove
	if(!length(shuttle_area))
		qdel(src)
