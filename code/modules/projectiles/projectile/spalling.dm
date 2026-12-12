/// Launch individual spall fragments in random directions and distances, without an explosion.
/proc/spawn_radial_spalling(atom/source, fragment_count = 12, radius = 2, fragment_type = /obj/projectile/bullet/pellet/fragment/spall/radial)
	set waitfor = FALSE
	var/turf/centre = get_turf(source)
	if(!centre || radius < 1 || fragment_count < 1 || !ispath(fragment_type, /obj/projectile/bullet/pellet/fragment/spall/radial))
		return
	var/list/targets = RANGE_TURFS(radius, centre)
	targets -= centre
	for(var/i in 1 to min(fragment_count, length(targets)))
		var/turf/target = pick_n_take(targets)
		var/obj/projectile/bullet/pellet/fragment/spall/radial/fragment = new fragment_type(centre)
		fragment.scatter_radius = rand(1, radius)
		// Reach diagonal corners as well as cardinal edges. Move enforces the square radius.
		fragment.range = CEILING(fragment.scatter_radius * sqrt(2), 1)
		fragment.decayedRange = fragment.range
		// Use the ground position, even when the source effect is drawn overhead.
		if(!fragment.preparePixelProjectile(target, centre))
			continue
		fragment.firer = ismovable(source) ? source : null
		fragment.fired_from = source
		fragment.def_zone = ran_zone(BP_CHEST)
		fragment.fire()

/// A radial burst uses one physical fragment per projectile and leaves debris where it stops.
/// Existing ship-weapon spall retains its directional clouds of pellets and embedding behavior.
/obj/projectile/bullet/pellet/fragment/spall/radial
	icon = 'icons/obj/shards.dmi'
	icon_state = "shrapnelsmall"
	pellets = 1
	range = 3
	speed = 1
	embed = FALSE
	projectile_piercing = NONE
	ricochets_max = 0
	ricochet_chance = 0
	hit_prone_targets = TRUE
	var/scatter_radius = 2
	var/debris_type = /obj/effect/decal/cleanable/spall
	var/damage_structures = TRUE

/obj/projectile/bullet/pellet/fragment/spall/radial/Move(atom/newloc, direction)
	if(starting && (!isturf(newloc) || newloc.z != starting.z || get_dist(starting, newloc) > scatter_radius))
		qdel(src)
		return FALSE
	return ..()

/obj/projectile/bullet/pellet/fragment/spall/radial/prehit_pierce(atom/target)
	if(!starting || target.z != starting.z || get_dist(starting, target) > scatter_radius)
		return PROJECTILE_DELETE_WITHOUT_HITTING
	// Harmless-to-structure variants stop at cover before bullet_act can damage it.
	if(!damage_structures && !isliving(target))
		return PROJECTILE_DELETE_WITHOUT_HITTING
	return ..()

/obj/projectile/bullet/pellet/fragment/spall/radial/get_structure_damage()
	return damage_structures ? ..() : 0

/obj/projectile/bullet/pellet/fragment/spall/radial/Destroy()
	var/turf/landing_turf = get_turf(src)
	if(fired && debris_type && starting && landing_turf && landing_turf.z == starting.z && get_dist(starting, landing_turf) <= scatter_radius)
		if(!landing_turf.density && !landing_turf.is_space() && !landing_turf.is_hole && !(locate(debris_type) in landing_turf))
			new debris_type(landing_turf)
	return ..()

/obj/effect/decal/cleanable/spall
	name = "spall fragments"
	desc = "Small metal fragments torn loose by an impact."
	icon = 'icons/obj/shards.dmi'
	icon_state = "shrapnelsmall"
	random_icon_states = list("shrapnelsmall", "shrapnelmedium")
	color = "#A6AFB8"

/obj/effect/decal/cleanable/spall/Initialize(mapload)
	. = ..()
	var/matrix/scatter = matrix()
	scatter.Turn(rand(0, 359))
	scatter.Scale(0.6)
	transform = scatter
