#define FIRE_LIGHT_1 2
#define FIRE_LIGHT_2 4
#define FIRE_LIGHT_3 5

//Some legacy definitions so fires can be started.
/atom/proc/temperature_expose(datum/gas_mixture/air, exposed_temperature, exposed_volume)
	return null


/turf/proc/hotspot_expose(exposed_temperature, exposed_volume, soh = 0)
	return

/**
 * Create a temporary ignition source at turf. Think sparks/igniters.
 *
 * Checks for flammable materials at its location.
 *
 * * exposed_temperature - ignition source temp (K)
 * * exposed_volume - gas volume (passed to fire_act() for locs)
 *
 * Returns boolean and/or executes create_fire(exposed_temperature).
 */
/turf/simulated/hotspot_expose(exposed_temperature, exposed_volume)
	if(fire_protection && fire_protection > world.time-300)
		return FALSE
	if(locate(/obj/hotspot) in src)
		return TRUE
	var/datum/gas_mixture/air_contents = return_air()
	if(!air_contents || exposed_temperature < PHORON_MINIMUM_BURN_TEMPERATURE)
		return FALSE

	var/igniting = FALSE
	var/obj/effect/decal/cleanable/liquid_fuel/liquid = locate() in src
	var/has_oxidizer = air_contents.get_by_flag(XGM_GAS_OXIDIZER) * MILLA_FIRE_CONSUMPTION_RATE >= 0.1
	if(liquid && has_oxidizer)
		IgniteTurf(liquid.amount * 10)
		igniting = TRUE
		QDEL_NULL(liquid)

	var/obj/effect/decal/cleanable/napalm/napalm = locate() in src
	if(napalm)
		igniting = TRUE
		napalm.Ignite()

	if(has_oxidizer && air_contents.get_by_flag(XGM_GAS_FUEL) * MILLA_FIRE_CONSUMPTION_RATE >= 0.005)
		igniting = TRUE
		create_fire(exposed_temperature)

	return igniting

/turf/proc/create_fire(fl)
	return FALSE

/turf/simulated/create_fire(fl)

	if(!QDELETED(hotspot))
		hotspot.firelevel = max(fl, hotspot.firelevel)
		return TRUE

	if((blocks_air & AIR_BLOCKED) || milla_ignition() < 0)
		return FALSE

	hotspot = new(src, fl)

	var/obj/effect/decal/cleanable/foam/extinguisher_foam = locate() in src
	if(extinguisher_foam && extinguisher_foam.reagents)
		hotspot.firelevel *= max(0,1 - (extinguisher_foam.reagents.total_volume*0.04))
		//25 units will eliminate the fire completely


	return FALSE

// Future low-quality heat effect
/obj/heat
	icon = 'icons/effects/fire.dmi'
	icon_state = "3"
	appearance_flags = PIXEL_SCALE | NO_CLIENT_COLOR
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	render_target = HEAT_EFFECT_PLATE_RENDER_TARGET

/obj/heat/Initialize(mapload)
	. = ..()
	render_target = OFFSET_RENDER_TARGET(HEAT_EFFECT_PLATE_RENDER_TARGET, GET_TURF_PLANE_OFFSET(src))

/obj/hotspot
	//Icon for fire on turfs.
	//Different from turf fires
	anchored = 1
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

	blend_mode = BLEND_ADD

	icon = 'icons/effects/fire.dmi'
	icon_state = "wavey_fire"
	light_color = LIGHT_COLOR_FIRE
	layer = FIRE_LAYER

	var/firelevel = 1 // Reaction intensity reported by MILLA.
	var/milla_created_epoch

/obj/hotspot/process()
	. = 1

	var/turf/simulated/my_tile = loc
	if(!istype(my_tile) || (my_tile.blocks_air & AIR_BLOCKED))
		if(my_tile && my_tile.hotspot == src)
			my_tile.hotspot = null
		qdel(src)
		return PROCESS_KILL

	var/datum/gas_mixture/air_contents = my_tile.return_air()

	if(firelevel > 6)
		set_light(9, FIRE_LIGHT_3)	// We set color later in the proc, that should trigger an update.
	else if(firelevel > 2.5)
		set_light(7, FIRE_LIGHT_2)
	else
		set_light(5, FIRE_LIGHT_1)

	loc.fire_act(air_contents.temperature, air_contents.volume)
	for(var/atom/A in loc)
		var/mob/living/L = astype(A)
		L?.FireBurn(firelevel, air_contents.temperature, XGM_PRESSURE(air_contents))
		A.fire_act(air_contents.temperature, air_contents.volume)

	// Apply contact damage to structures on the far side of a hot face.
	for(var/d in GLOB.cardinals)
		if(!(my_tile.open_directions & d))
			var/turf/simulated/N = get_step(my_tile, d)
			if(istype(N))
				N.adjacent_fire_act(my_tile, air_contents, air_contents.temperature, air_contents.volume)

	set_light(l_color = fire_color(air_contents.temperature, TRUE))
	animate(src, color = fire_color(air_contents.temperature), 5)

/obj/hotspot/Initialize(mapload, fl)
	. = ..()

	if(!isturf(loc))
		return INITIALIZE_HINT_QDEL

	milla_created_epoch = SSair.milla_epoch
	set_dir(pick(GLOB.cardinals))

	var/datum/gas_mixture/air_contents = loc.return_air()
	color = fire_color(air_contents.temperature)
	set_light(3, 1, color)

	firelevel = fl
	SSair.active_hotspots.Add(src)

	//If this is a turf and it can burn maybe it should be ignited too - Lingering fire effect of sorts
	var/turf/simulated/floor/F = loc
	if(istype(F) && F.flooring && F.flooring.flags & TURF_CAN_BURN)
		if(prob(30))
			F.IgniteTurf(rand(8,22))

/obj/hotspot/proc/fire_color(var/env_temperature)
	var/temperature = max(4000*sqrt(firelevel/MILLA_FIRE_LEVEL_MULTIPLIER), env_temperature)
	return heat2color(temperature)

/obj/hotspot/Destroy()
	var/turf/T = loc
	if(istype(T) && T.hotspot == src)
		if(istype(T, /turf/simulated))
			var/turf/simulated/S = T
			S.milla_read_air()
			SSair.milla_dirty[T] = TRUE
		set_light(0)
		T.hotspot = null
	SSair.active_hotspots.Remove(src)
	. = ..()

/turf/simulated
	var/tmp/fire_protection = 0 //Protects newly extinguished tiles from being overrun again.

/turf/proc/apply_fire_protection()
	return

/turf/simulated/apply_fire_protection()
	return_air()
	QDEL_NULL(hotspot)
	fire_protection = world.time
	SSair.milla_dirty[src] = TRUE
	SSair.milla_protected[src] = TRUE

// Enclosed mixtures (tanks, canisters and pipe networks) use the native reaction
// immediately, since machinery uses the resulting pressure in the same proc.
/datum/gas_mixture/proc/react(burning_tiles, force_burn, no_check = FALSE)
	if(!force_burn && temperature <= PHORON_MINIMUM_BURN_TEMPERATURE)
		return 0
	if(!get_by_flag(XGM_GAS_FUEL) || !get_by_flag(XGM_GAS_OXIDIZER))
		return 0
	return SSair.milla_react_mixture("react", src, 1, MILLA_FIRE_FUEL_ENERGY_RELEASE)

/datum/gas_mixture/proc/check_recombustability(list/fuel_objs)
	. = 0
	for(var/g in gas)
		if(gas_data.flags[g] & XGM_GAS_OXIDIZER && gas[g] >= 0.1)
			. = 1
			break

	if(!.)
		return 0

	if(fuel_objs && length(fuel_objs))
		return 1

	. = 0
	for(var/g in gas)
		if(gas_data.flags[g] & XGM_GAS_FUEL && gas[g] >= 0.1)
			. = 1
			break

/mob/living/proc/FireBurn(firelevel, last_temperature, pressure)
	var/mx = 5 * firelevel/MILLA_FIRE_LEVEL_MULTIPLIER * min(pressure / ONE_ATMOSPHERE, 1)
	apply_damage(2.5*mx, DAMAGE_BURN, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)

/**
 * Applies direct damage to human mobs to fire.
 * On the chopping block depending on how we feel.
 * We can decide its fate in future reworks.
 */
/mob/living/carbon/human/FireBurn(firelevel, last_temperature, pressure)
	//Burns mobs due to fire. Respects heat transfer coefficients on various body parts.
	//Due to TG reworking how fireprotection works, this is kinda less meaningful.

	var/head_exposure = 1
	var/chest_exposure = 1
	var/groin_exposure = 1
	var/legs_exposure = 1
	var/arms_exposure = 1

	//Get heat transfer coefficients for clothing.

	for(var/obj/item/clothing/C in get_equipped_items())
		if( C.max_heat_protection_temperature >= last_temperature )
			if(C.body_parts_covered & HEAD)
				head_exposure = 0
			if(C.body_parts_covered & UPPER_TORSO)
				chest_exposure = 0
			if(C.body_parts_covered & LOWER_TORSO)
				groin_exposure = 0
			if(C.body_parts_covered & LEGS)
				legs_exposure = 0
			if(C.body_parts_covered & ARMS)
				arms_exposure = 0
	//minimize this for low-pressure enviroments
	var/mx = 5 * firelevel/MILLA_FIRE_LEVEL_MULTIPLIER * min(pressure / ONE_ATMOSPHERE, 1)

	//Always check these damage procs first if fire damage isn't working. They're probably what's wrong.

	apply_damage(2.5*mx*head_exposure, DAMAGE_BURN, BP_HEAD, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)
	apply_damage(2.5*mx*chest_exposure, DAMAGE_BURN, BP_CHEST, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)
	apply_damage(2.0*mx*groin_exposure, DAMAGE_BURN, BP_GROIN, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)
	apply_damage(0.6*mx*legs_exposure, DAMAGE_BURN, BP_L_LEG, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)
	apply_damage(0.6*mx*legs_exposure, DAMAGE_BURN, BP_R_LEG, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)
	apply_damage(0.4*mx*arms_exposure, DAMAGE_BURN, BP_L_ARM, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)
	apply_damage(0.4*mx*arms_exposure, DAMAGE_BURN, BP_R_ARM, used_weapon = "Fire", damage_flags = DAMAGE_FLAG_FIRE)

#undef FIRE_LIGHT_1
#undef FIRE_LIGHT_2
#undef FIRE_LIGHT_3
