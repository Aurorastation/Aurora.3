/**
 * A directional cellular-automata blast wave, adapted from CMSS13.
 *
 * Each cell damages one turf, loses power to that turf and its contents, then
 * branches forward. Waves meeting on a turf merge, while an obstruction which
 * survives the blast reflects a weakened wave.
 */
/datum/automata_cell/explosion
	var/power = 0
	var/initial_power = 0
	var/power_falloff = 1
	/// Distance along the path from the epicenter, used to preserve legacy blast radii.
	var/distance_travelled = 0
	var/devastation_range
	var/heavy_impact_range
	var/light_impact_range
	var/max_damage_range
	var/reflection_power_multiplier = 0.4
	var/direction
	/// Only epicenter cells may seed adjacent decks, after the separating floor is open.
	var/z_transfer = 0
	var/delay = 0
	var/should_merge = TRUE
	var/list/exploded_atoms = list()
	var/mob/source_mob
	var/source_name = "an explosion"
	var/obj/effect/cellular_explosion_wave/wave_visual
	var/list/completion_trackers

/datum/automata_cell/explosion/birth()
	RegisterSignal(in_turf, COMSIG_ATOM_ENTERED, PROC_REF(on_turf_entered))
	wave_visual = SScellular_automata.acquire_wave_visual(in_turf)

/datum/automata_cell/explosion/death()
	if(in_turf)
		UnregisterSignal(in_turf, COMSIG_ATOM_ENTERED)
	if(wave_visual)
		SScellular_automata.release_wave_visual(wave_visual)
		wave_visual = null
	for(var/datum/explosion_completion/completion as anything in completion_trackers)
		completion.finish_work()
	completion_trackers = null

/// A merged wave must retain the completion groups of both contributing blasts.
/datum/automata_cell/explosion/proc/inherit_completions(list/trackers)
	for(var/datum/explosion_completion/completion as anything in trackers)
		if(completion in completion_trackers)
			continue
		LAZYADD(completion_trackers, completion)
		completion.pending_work++

/datum/automata_cell/explosion/proc/update_wave_visual()
	if(wave_visual)
		animate(wave_visual, alpha = clamp(round(power), 50, 180), time = 0, flags = ANIMATION_END_NOW)

/datum/automata_cell/explosion/proc/get_severity()
	var/power_severity
	if(power >= 200)
		power_severity = 1
	else if(power >= 100)
		power_severity = 2
	else
		power_severity = 3

	if(max_damage_range <= 0)
		return power_severity

	var/range_severity
	if(distance_travelled < devastation_range)
		range_severity = 1
	else if(distance_travelled < heavy_impact_range)
		range_severity = 2
	else if(distance_travelled < light_impact_range)
		range_severity = 3
	else
		return

	// Resistance may weaken a wave further, but it must never make a legacy damage band stronger.
	return max(power_severity, range_severity)

/datum/automata_cell/explosion/proc/on_turf_entered(turf/source, atom/movable/arrived)
	SIGNAL_HANDLER
	if(QDELETED(arrived) || (arrived in exploded_atoms))
		return
	exploded_atoms += arrived
	arrived.ex_act(get_severity())
	log_explosion_hit(arrived)
	if(!QDELETED(arrived) && !arrived.anchored)
		arrived.explosion_throw(power, null)

/datum/automata_cell/explosion/merge(datum/automata_cell/explosion/other)
	if(!should_merge)
		return TRUE

	var/keep_existing = power < other.power
	var/datum/automata_cell/explosion/survivor = keep_existing ? other : src
	var/datum/automata_cell/explosion/dying = keep_existing ? src : other
	survivor.inherit_completions(dying.completion_trackers)

	if(isnull(dying.direction))
		survivor.power += dying.power
	else if(isnull(survivor.direction))
		survivor.power -= dying.power
	else if(survivor.direction == dying.direction)
		survivor.power += dying.power
	else if(survivor.direction == REVERSE_DIR(dying.direction))
		survivor.power -= dying.power

	return keep_existing

/datum/automata_cell/explosion/proc/get_propagation_dirs(reflected)
	if(isnull(direction))
		return GLOB.alldirs

	var/travel_direction = reflected ? REVERSE_DIR(direction) : direction
	if(travel_direction in GLOB.cardinals)
		return list(travel_direction, turn(travel_direction, 45), turn(travel_direction, -45))
	return list(travel_direction)

/datum/automata_cell/explosion/proc/merge_on_turf()
	for(var/datum/automata_cell/explosion/other as anything in in_turf.autocells)
		if(other == src)
			continue
		if(merge(other))
			qdel(src)
		else
			qdel(other)
		return TRUE
	return FALSE

/datum/automata_cell/explosion/update_state()
	if(delay > 0)
		delay--
		return

	var/resistance = in_turf.get_explosion_resistance(direction)
	for(var/atom/thing as anything in in_turf)
		resistance += thing.get_explosion_resistance(direction)

	var/severity = get_severity()
	in_turf.ex_act(severity, direction)
	propagate_z()
	for(var/atom/movable/thing as anything in in_turf)
		if(QDELETED(thing) || !thing.simulated || (thing in exploded_atoms))
			continue
		var/obj/object = thing
		if(istype(object) && object.uses_undertile() && in_turf.underfloor_accessibility < UNDERFLOOR_INTERACTABLE)
			continue
		thing.ex_act(severity, direction)
		log_explosion_hit(thing)
		if(!QDELETED(thing))
			if(!thing.anchored)
				thing.explosion_throw(power, direction)
			if(ismob(thing))
				var/mob/affected_mob = thing
				for(var/obj/item/held_item in affected_mob.get_held_items())
					if(held_item && affected_mob.drop_from_inventory(held_item, in_turf))
						held_item.explosion_throw(power, direction)

	var/reflected = FALSE
	if(!isnull(direction))
		if(power < resistance)
			reflected = TRUE
			power *= reflection_power_multiplier
		else
			power -= resistance

	if(power <= 0)
		qdel(src)
		return

	for(var/spread_direction in get_propagation_dirs(reflected))
		var/direction_falloff = (spread_direction in GLOB.diagonals) ? 1.414 : 1
		var/new_distance = distance_travelled + direction_falloff
		if(max_damage_range > 0 && new_distance >= max_damage_range)
			continue
		if(isnull(direction))
			direction_falloff = 0

		var/new_power = power - (power_falloff * direction_falloff)
		if(new_power <= 0)
			continue

		var/datum/automata_cell/explosion/new_cell = propagate(spread_direction)
		if(!new_cell || QDELETED(new_cell))
			continue
		new_cell.inherit_completions(completion_trackers)
		new_cell.power = new_power
		new_cell.initial_power = initial_power
		new_cell.power_falloff = power_falloff
		new_cell.distance_travelled = new_distance
		new_cell.devastation_range = devastation_range
		new_cell.heavy_impact_range = heavy_impact_range
		new_cell.light_impact_range = light_impact_range
		new_cell.max_damage_range = max_damage_range
		new_cell.direction = spread_direction
		new_cell.source_mob = source_mob
		new_cell.source_name = source_name
		if(isnull(direction) && (spread_direction in GLOB.diagonals))
			new_cell.delay = 1
		new_cell.update_wave_visual()
		new_cell.merge_on_turf()

	qdel(src)

/// Cross-deck blasts require an actual opening and lose two tiles of each damage band.
/// Keep transfer on epicenters, rather than multiplying it across every horizontal cell.
/datum/automata_cell/explosion/proc/propagate_z()
	if(!z_transfer || power < GLOB.config.iterative_explosives_z_threshold)
		return
	// Match the legacy limit: light-only blasts and small heavy blasts stay on their deck.
	if(max_damage_range > 0 && devastation_range <= 2 && heavy_impact_range <= 2)
		return
	for(var/z_direction in list(UP, DOWN))
		if(!(z_transfer & z_direction))
			continue
		var/turf/destination = z_direction == UP ? GET_TURF_ABOVE(in_turf) : GET_TURF_BELOW(in_turf)
		if(!destination)
			continue
		// The upper turf is the floor separating these two decks. Broken tiles or
		// exposed plating are still solid floors, not openings.
		var/turf/separating_floor = z_direction == UP ? destination : in_turf
		if(!separating_floor.is_open() || in_turf.density || destination.density)
			continue
		var/transferred_power = power * GLOB.config.iterative_explosives_z_multiplier - GLOB.config.iterative_explosives_z_subtraction
		if(transferred_power <= 0)
			continue
		var/datum/explosiondata/data = new
		data.epicenter = destination
		data.rec_pow = transferred_power
		data.power_falloff = power_falloff
		data.devastation_range = max(0, devastation_range - 2)
		data.heavy_impact_range = max(0, heavy_impact_range - 2)
		data.light_impact_range = max(0, light_impact_range - 2)
		data.max_damage_range = max(0, max_damage_range - 2)
		data.z_transfer = z_direction
		data.spreading = TRUE
		data.source_mob = source_mob
		data.source_name = source_name
		data.completion_trackers = completion_trackers?.Copy()
		SSexplosives.queue(data)

/// Begin a subsystem-paced cellular explosion.
/proc/cell_explosion(turf/epicenter, power, falloff = 1, direction, devastation_range, heavy_impact_range, light_impact_range, max_damage_range, mob/source_mob, source_name = "an explosion", z_transfer = 0, list/completion_trackers)
	epicenter = get_turf(epicenter)
	if(!epicenter || power <= 0)
		return

	power = min(power, 5000)
	falloff = max(falloff, power / 100)

	message_admins("Cellular explosion with power [power] caused by [source_name][source_mob ? " ([key_name(source_mob)])" : ""] in [epicenter.loc.name] ([epicenter.x],[epicenter.y],[epicenter.z]) (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[epicenter.x];Y=[epicenter.y];Z=[epicenter.z]'>JMP</a>)")
	log_game("Cellular explosion with power [power] caused by [source_name][source_mob ? " ([key_name(source_mob)])" : ""] in [epicenter.loc.name] ([epicenter.x],[epicenter.y],[epicenter.z])")
	var/sound_volume = min(100, 20 + power * 3)
	var/blast_range = round(power / max(1, falloff))
	if(max_damage_range > 0)
		blast_range = min(blast_range, max_damage_range)
	var/close_distance = round(blast_range + world.view - 2, 1)

	if(power >= 150)
		new /obj/effect/shockwave(epicenter, power / 60)

	for(var/mob/player as anything in GLOB.player_list)
		if(!player.client)
			continue
		var/turf/player_turf = get_turf(player)
		if(!player_turf || !AreConnectedZLevels(player_turf.z, epicenter.z))
			continue
		player.hear_explosion(epicenter, close_distance, sound_volume)
		var/distance = get_dist(player_turf, epicenter) || 1
		var/effect_range = round(power / max(1, falloff)) + world.view
		if(distance > effect_range)
			continue
		shake_camera(player, min(30, max(2, (power * 2) / distance)), min(3.5, (power / 3) / distance), 0.05)

	var/datum/automata_cell/explosion/cell = new(epicenter)
	if(QDELETED(cell))
		return
	cell.inherit_completions(completion_trackers)
	cell.power = power
	cell.initial_power = power
	cell.power_falloff = max(0.1, falloff)
	cell.devastation_range = devastation_range
	cell.heavy_impact_range = heavy_impact_range
	cell.light_impact_range = light_impact_range
	cell.max_damage_range = max_damage_range
	cell.direction = direction
	cell.z_transfer = z_transfer
	cell.source_mob = source_mob
	cell.source_name = source_name
	cell.update_wave_visual()
	cell.merge_on_turf()

/**
 * Temporary visible marker for an active explosion cell.
 *
 * This is deliberately separate from functional smoke: it does not block sight,
 * react with mobs, or persist after its owning cell finishes processing.
 */
/obj/effect/cellular_explosion_wave
	name = "blast wave"
	icon = 'icons/effects/96x96.dmi'
	icon_state = "smoke"
	pixel_x = -32
	pixel_y = -32
	color = "#b0b0b0"
	alpha = 100
	anchored = TRUE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	layer = ABOVE_PROJECTILE_LAYER

/datum/automata_cell/explosion/proc/log_explosion_hit(atom/affected)
	if(!source_mob || !isliving(affected))
		return
	var/mob/living/victim = affected
	admin_attack_log(
		source_mob,
		victim,
		"caused an explosion ([source_name]) which struck [key_name(victim)]",
		"was struck by an explosion ([source_name]) caused by [key_name(source_mob)]",
		"caused an explosion ([source_name]) which struck"
	)

/**
 * Throw an atom away from a blast according to the remaining wave power.
 * Overridden by movable types which have a useful concept of weight.
 */
/atom/movable/proc/explosion_throw(power, direction)
	return

/obj/item/explosion_throw(power, direction, scatter_multiplier = 1)
	if(anchored || !isturf(loc))
		return

	var/throw_distance = min(round(power / max(1, w_class) * 0.2), 14)
	if(throw_distance < 1)
		return

	if(!direction)
		throw_distance = round(throw_distance / 2)
		direction = pick(GLOB.alldirs)

	var/turf/target = get_ranged_target_turf(src, direction, throw_distance)
	if(throw_distance >= 2)
		var/scatter = throw_distance / 4 * scatter_multiplier
		target = locate(
			clamp(target.x + round(rand(-scatter, scatter)), 1, world.maxx),
			clamp(target.y + round(rand(-scatter, scatter)), 1, world.maxy),
			target.z
		)
	throw_at(target, throw_distance, max(1, throw_distance * 2.5), check_armor = BOMB)

/mob/living/explosion_throw(power, direction)
	if(anchored || !isturf(loc))
		return
	var/weight = max(0.25, mob_size / 9)
	var/throw_distance = round(power / weight * 0.02)
	if(!direction)
		throw_distance = round(throw_distance * 2 / 3)
		direction = pick(GLOB.alldirs)
	if(throw_distance < 1)
		return

	var/turf/target = get_ranged_target_turf(src, direction, throw_distance)
	if(throw_distance >= 2)
		var/scatter = throw_distance / 4
		target = locate(
			clamp(target.x + round(rand(-scatter, scatter)), 1, world.maxx),
			clamp(target.y + round(rand(-scatter, scatter)), 1, world.maxy),
			target.z
		)
	throw_at(target, throw_distance, max(1, throw_distance * 1.5), spin = throw_distance > 1)
