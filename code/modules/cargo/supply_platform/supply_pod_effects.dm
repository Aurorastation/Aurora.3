/// Short-lived native particles: no fire, atmospheric smoke, or structural damage.
/particles/supply_pod_exhaust
	name = "supply pod exhaust"
	icon = 'icons/effects/particles.dmi'
	icon_state = "dot"
	width = 96
	height = 128
	count = 100
	spawning = 6
	lifespan = 0.8 SECONDS
	fade = 0.5 SECONDS
	fadein = 0.1 SECONDS
	position = generator(GEN_BOX, list(-10, -12, 0), list(10, -8, 0))
	velocity = generator(GEN_BOX, list(-0.4, -3, 0), list(0.4, -1.5, 0))
	drift = generator(GEN_CIRCLE, 0, 0.25)
	gravity = list(0, -0.15)
	grow = 0.12
	gradient = list(0, "#E9FAFF", 0.3, "#8AD8FF", 0.7, "#F3C280", 1, "#596775")
	color = 0
	color_change = 0.12

/particles/supply_pod_dust
	name = "supply pod dust"
	icon = 'icons/effects/particles.dmi'
	icon_state = list("steam_1" = 1, "steam_2" = 1, "steam_3" = 1)
	width = 128
	height = 128
	count = 50
	spawning = 8
	lifespan = 2.5 SECONDS
	fade = 2 SECONDS
	fadein = 0.2 SECONDS
	position = generator(GEN_BOX, list(-10, -12, 0), list(10, -5, 0))
	velocity = generator(GEN_CIRCLE, 0.5, 1.8)
	drift = generator(GEN_CIRCLE, 0, 0.3)
	friction = 0.12
	grow = 0.03

/particles/supply_pod_roof_fragments
	name = "supply pod roof fragments"
	icon = 'icons/effects/particles.dmi'
	icon_state = list("rock1" = 1, "rock2" = 1, "rock3" = 1, "rock4" = 1)
	width = 160
	height = 160
	count = 32
	spawning = 32
	lifespan = 1.4 SECONDS
	fade = 0.5 SECONDS
	position = generator(GEN_BOX, list(-8, 0, 0), list(8, 20, 0))
	velocity = generator(GEN_CIRCLE, 1.5, 4)
	gravity = list(0, -0.35)
	rotation = generator(GEN_NUM, 0, 360)
	spin = generator(GEN_NUM, -12, 12)

/obj/effect/temp_visual/supply_pod_particles
	icon = null
	randomdir = FALSE
	duration = 3 SECONDS
	var/particle_type
	var/emission_time = 0

/obj/effect/temp_visual/supply_pod_particles/Initialize(mapload)
	. = ..()
	appearance_flags &= ~TILE_BOUND
	if(particle_type)
		particles = new particle_type
	if(emission_time)
		addtimer(CALLBACK(src, PROC_REF(stop_emitting)), emission_time, TIMER_DELETE_ME)

/obj/effect/temp_visual/supply_pod_particles/proc/stop_emitting()
	if(particles)
		particles.spawning = 0

/obj/effect/temp_visual/supply_pod_particles/exhaust
	particle_type = /particles/supply_pod_exhaust
	appearance_flags = DEFAULT_APPEARANCE_FLAGS | RESET_ALPHA
	blend_mode = BLEND_ADD
	layer = BELOW_OBJ_LAYER

/obj/effect/temp_visual/supply_pod_particles/dust
	particle_type = /particles/supply_pod_dust
	emission_time = 0.3 SECONDS
	color = "#A4A9AF"
	alpha = 140

/// The entry is sealed visually; no turf or atmosphere is opened, even if delivery is aborted.
/obj/effect/temp_visual/supply_pod_particles/roof_entry
	particle_type = /particles/supply_pod_roof_fragments
	emission_time = 0.1 SECONDS
	pixel_y = 32
	var/sealed = FALSE

/obj/effect/temp_visual/supply_pod_particles/roof_entry/Initialize(mapload)
	. = ..()
	visible_message(SPAN_DANGER("An incoming pod smashes through the overhead plating in a shower of metal fragments!"))
	playsound(src, 'sound/effects/meteorimpact.ogg', 65, TRUE)
	new /obj/effect/temp_visual/supply_pod_particles/dust(get_turf(src))
	scatter_shrapnel()
	addtimer(CALLBACK(src, PROC_REF(seal_entry)), 0.8 SECONDS, TIMER_DELETE_ME)

/obj/effect/temp_visual/supply_pod_particles/roof_entry/proc/scatter_shrapnel()
	spawn_radial_spalling(src, rand(10, 14), SUPPLY_POD_ROOF_SHRAPNEL_RADIUS, /obj/projectile/bullet/pellet/fragment/spall/radial/supply_pod)

/obj/effect/temp_visual/supply_pod_particles/roof_entry/proc/seal_entry()
	if(sealed)
		return FALSE
	sealed = TRUE
	new /obj/effect/temp_visual/supply_pod_seal(get_turf(src))
	playsound(src, 'sound/effects/air_seal.ogg', 50, TRUE)
	visible_message(SPAN_NOTICE("The pod's automatic sealant closes the entry overhead with a hiss, preserving the compartment's atmosphere."))
	return TRUE

/obj/effect/temp_visual/supply_pod_seal
	icon = 'icons/effects/effects.dmi'
	icon_state = "mfoam"
	pixel_y = 32
	randomdir = FALSE
	duration = 1 SECOND

/obj/effect/temp_visual/supply_pod_seal/Initialize(mapload)
	. = ..()
	appearance_flags &= ~TILE_BOUND
	animate(src, alpha = 0, time = duration)

/obj/effect/decal/cleanable/supply_pod_roof_fragments
	parent_type = /obj/effect/decal/cleanable/spall
	name = "roof fragments"
	desc = "Small metal fragments torn from the overhead plating by an incoming pod."

/// Short-range roof debris can cut people, but cannot open the hull or ricochet away.
/obj/projectile/bullet/pellet/fragment/spall/radial/supply_pod
	name = "flying roof fragment"
	damage = SUPPLY_POD_ROOF_SHRAPNEL_DAMAGE
	agony = 0
	eyeblur = 0
	armor_penetration = 0
	anti_materiel_potential = 1
	scatter_radius = SUPPLY_POD_ROOF_SHRAPNEL_RADIUS
	debris_type = /obj/effect/decal/cleanable/supply_pod_roof_fragments
	damage_structures = FALSE
