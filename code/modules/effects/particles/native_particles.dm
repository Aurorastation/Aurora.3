/particles
	var/name = "particles"

/particles/cooking_smoke
	width = 256
	height = 256
	count = 250
	spawning = 3	//per tick
	lifespan = 30	//in ticks
	fade = 20
	fadein = 5
	position = generator("box", list(-12,16,0), list(12,-4,50)) //x,y,z bounding box, origin is in the center of the parent
	gravity = list(0.1, 1)
	friction = 0.3 //percentage
	drift = generator("sphere", 0, 1.5)
	icon = 'icons/effects/native_particles.dmi'
	icon_state = "cooking_smoke"

/particles/door_destruction
	name = "door destruction"
	width = 256
	height = 256
	count = 150
	spawning = 12
	lifespan = 20
	fade = 12
	position = generator("box", list(-24, -8, 0), list(24, 16, 48))
	gravity = list(0.5, 0)
	friction = 0.2
	drift = generator("sphere", 0, 1.5)
	icon = 'icons/effects/native_particles.dmi'
	icon_state = "cooking_smoke"

/particles/bar_smoke
	width = 256
	height = 256
	count = 250
	spawning = 1
	lifespan = 60
	fade = 30
	fadein = 10
	position = generator("box", list(-64,16,0), list(64,-16,50))
	gravity = list(-0.05, 0)
	friction = 0.1
	drift = generator("sphere", 0, 0.1)
	icon = 'icons/effects/native_particles.dmi'
	icon_state = "bar_smoke"

/particles/mist
	name = "mist"
	icon = 'icons/effects/particles.dmi'
	icon_state = list("steam_1" = 1, "steam_2" = 1, "steam_3" = 1)
	count = 500
	spawning = 4
	lifespan = 5 SECONDS
	fade = 1 SECOND
	fadein = 1 SECOND
	velocity = generator("box", list(-0.5, -0.25, 0), list(0.5, 0.25, 0), NORMAL_RAND)
	position = generator("box", list(-20, -16), list(20, -2), UNIFORM_RAND)
	friction = 0.2
	grow = 0.0015

/particles/mist/back
	name = "mist_back"
	spawning = 7
	position = generator("box", list(-20, -1), list(20, 20), UNIFORM_RAND)
	lifespan = 6 SECONDS
	fadein = 1.5 SECONDS


/particles/heat
	name = "heat"
	width = 500
	height = 500
	count = 250
	spawning = 15
	lifespan = 1.85 SECONDS
	fade = 1.25 SECONDS
	position = generator("box", list(-16, -16), list(16, 0), NORMAL_RAND)
	friction = 0.15
	gradient = list(0, COLOR_WHITE, 0.75, COLOR_ORANGE)
	color_change = 0.1
	color = 0
	gravity = list(0, 1)
	drift = generator("circle", 0.4, NORMAL_RAND)
	velocity = generator("circle", 0, 3, NORMAL_RAND)


/particles/heat/high
	name = "high heat"
	count = 600
	spawning = 35

/particles/mech_damage_light
	name = "mech damage light"
	icon = 'icons/effects/particles/smoke.dmi'
	icon_state = list("smoke_1" = 1, "smoke_2" = 1, "smoke_3" = 2)
	width = 96
	height = 96
	count = 30
	spawning = 1
	lifespan = 1.2 SECONDS
	fade = 0.8 SECONDS
	fadein = 0.2 SECONDS
	position = generator("box", list(-8, 8, 0), list(8, 16, 0), UNIFORM_RAND)
	velocity = list(0, 0.3, 0)
	gravity = list(0, 0.4)
	drift = generator("sphere", 0, 0.8, NORMAL_RAND)
	friction = 0.2
	color = "#bbbbbb"
	grow = 0.01

/particles/mech_damage_medium
	name = "mech damage medium"
	icon = 'icons/effects/particles/smoke.dmi'
	icon_state = list("smoke_1" = 1, "smoke_2" = 1, "smoke_3" = 2)
	width = 112
	height = 112
	count = 60
	spawning = 2
	lifespan = 1.4 SECONDS
	fade = 0.8 SECONDS
	fadein = 0.15 SECONDS
	position = generator("box", list(-10, 8, 0), list(10, 18, 0), UNIFORM_RAND)
	velocity = list(0, 0.35, 0)
	gravity = list(0, 0.65)
	drift = generator("sphere", 0, 1.1, NORMAL_RAND)
	friction = 0.2
	color = "#666666"
	grow = 0.015

/particles/mech_damage_critical
	name = "mech damage critical"
	icon = 'icons/effects/particles/smoke.dmi'
	icon_state = list("smoke_1" = 1, "smoke_2" = 1, "smoke_3" = 2)
	width = 128
	height = 128
	count = 100
	spawning = 3
	lifespan = 1.6 SECONDS
	fade = 0.9 SECONDS
	fadein = 0.1 SECONDS
	position = generator("box", list(-10, 8, 0), list(10, 20, 0), UNIFORM_RAND)
	velocity = list(0, 0.4, 0)
	gravity = list(0, 0.85)
	drift = generator("sphere", 0, 1.4, NORMAL_RAND)
	friction = 0.2
	color = "#333333"
	grow = 0.02

/obj/particle_emitter/mech_damage
	layer = ABOVE_HUMAN_LAYER
	particle_type = "mech damage light"

/obj/effect/map_effect/particle_emitter
	var/particles/particle_type = /particles/bar_smoke
	invisibility = 0

/obj/effect/map_effect/particle_emitter/Initialize(mapload, ...)
	. = ..()
	particles = new particle_type
	icon = null

/obj/effect/map_effect/particle_emitter/bar_smoke
	particle_type = /particles/bar_smoke
	layer = BELOW_TABLE_LAYER
	alpha = 128

/obj/particle_emitter
	name = ""
	anchored = TRUE
	mouse_opacity = 0
	appearance_flags = PIXEL_SCALE
	var/particle_type = null
	var/render_offset = 0

/obj/particle_emitter/Initialize(mapload, time, _color, _render_offset = 0)
	. = ..()
	render_offset = _render_offset
	if(initial(render_target))
		render_target = OFFSET_RENDER_TARGET(initial(render_target), render_offset)
	if (particle_type)
		particles = GLOB.all_particles[particle_type]

	if (time > 0)
		QDEL_IN(src, time)
	color = _color

// Future medium-quality heat effect
/obj/particle_emitter/heat
	particle_type = "heat"
	render_target = HEAT_EFFECT_PLATE_RENDER_TARGET
	appearance_flags = PIXEL_SCALE | NO_CLIENT_COLOR

/obj/particle_emitter/door_destruction
	particle_type = "door destruction"


/obj/particle_emitter/heat/Initialize(mapload, time, _color, _render_offset = 0)
	. = ..()
	add_filter("heat_blur", 1, gauss_blur_filter(1))

// High-quality heat effect
/obj/particle_emitter/heat/high
	particle_type = "high heat"


// Medium/High-quality cold effect
/obj/particle_emitter/mist
	particle_type = "mist"
	layer = FIRE_LAYER

/obj/particle_emitter/mist/back
	particle_type = "mist_back"
	layer = BELOW_OBJ_LAYER


/obj/particle_emitter/mist/back/gas
	render_target = COLD_EFFECT_BACK_PLATE_RENDER_TARGET

/obj/particle_emitter/mist/back/gas/Initialize(mapload, time, _color, _render_offset = 0)
	. = ..()
	add_filter("cold_alpha", 1, alpha_mask_filter(render_source = OFFSET_RENDER_TARGET(COLD_EFFECT_PLATE_RENDER_TARGET, render_offset), flags = MASK_INVERSE))

//for cold gas effect
/obj/particle_emitter/mist/gas
	render_target = COLD_EFFECT_PLATE_RENDER_TARGET
	var/obj/particle_emitter/mist/back/b = /obj/particle_emitter/mist/back/gas

/obj/particle_emitter/mist/gas/Initialize(mapload, time, _color, _render_offset = 0)
	. = ..()
	b = new b(null, 0, null, render_offset)
	add_vis_contents(b)

/obj/particle_emitter/mist/gas/Destroy()
	QDEL_NULL(b)
	return ..()
