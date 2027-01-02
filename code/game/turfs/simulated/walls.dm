/turf/simulated/wall
	name = "wall"
	desc = "A huge chunk of metal used to seperate compartments."
	icon = 'icons/turf/smooth/wall_preview.dmi'
	icon_state = "wall"
	opacity = TRUE
	density = TRUE
	should_use_health = TRUE
	plane = WALL_PLANE
	blocks_air = TRUE
	pass_flags_self = PASSCLOSEDTURF
	thermal_conductivity = WALL_HEAT_TRANSFER_COEFFICIENT
	heat_capacity = 312500 //a little over 5 cm thick , 312500 for 1 m by 2.5 m by 0.25 m plasteel wall
	canSmoothWith = list(
		/turf/simulated/wall,
		/turf/simulated/wall/r_wall,
		/turf/simulated/wall/shuttle/scc_space_ship,
		/turf/unsimulated/wall/steel, // Centcomm wall.
		/turf/unsimulated/wall/darkshuttlewall, // Centcomm wall.
		/turf/unsimulated/wall/riveted, // Centcomm wall.
		/obj/structure/window_frame,
		/obj/structure/window_frame/unanchored,
		/obj/structure/window_frame/empty,
		/obj/structure/machinery/door,
		/obj/structure/machinery/door/airlock,
		/obj/structure/arch,
		/obj/structure/fake_wall
	)
	hitsound = 'sound/weapons/Genhit.ogg'
	explosion_resistance = 10

	var/damage_overlay = 0
	var/global/damage_overlays[16]
	var/active
	var/singleton/material/material
	var/singleton/material/reinf_material
	var/last_state
	var/construction_stage
	var/use_set_icon_state

	var/under_turf = /turf/simulated/floor/plating

	var/tmp/list/image/reinforcement_images
	var/tmp/image/damage_image
	var/tmp/cached_adjacency

	smoothing_flags = SMOOTH_MORE | SMOOTH_NO_CLEAR_ICON | SMOOTH_UNDERLAYS

	pathing_pass_method = TURF_PATHING_PASS_NO //Literally a wall, until we implement bots that can wallwarp, we might aswell save the processing

/turf/simulated/wall/reset_color()
	color = initial(color)
	if(!color && material)
		color = material.wall_colour

/turf/simulated/wall/get_damage_condition_hints(mob/user, distance, is_adjacent)
	var/state
	var/current_damage = health / maxhealth
	switch(current_damage)
		if(0 to 0.2)
			state = SPAN_DANGER("\The [src] is about to collapse into shattered debris!")
		if(0.2 to 0.4)
			state = SPAN_WARNING("\The [src] shows massive cracks across its surface and is in dire need of repairs!")
		if(0.4 to 0.8)
			state = SPAN_NOTICE("\The [src] is dented, but still sturdy.")
		if(0.8 to 1)
			state = SPAN_NOTICE("\The [src] seems completely intact.")
	. = state

/turf/simulated/wall/examine_descriptor(mob/user)
	return "wall"

/turf/simulated/wall/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Click with Grab intent and a free hand to grip the wall. Use Move Upwards or Move Downwards to climb one level."
	. += "Standing on a table or chair gives you a head start."
	. += "Use the movement keys to follow the wall or swing around its end. Hanging on drains stamina."
	. += "In space or zero gravity, your grip prevents slipping. Move directly away from the wall to push off, or drop the grip to let go."
	if(reinf_material)
		. += "Under gravity, moving sideways along reinforced walls requires Familiar Conditioning or a natural climbing ability."
	. += "Click with Disarm or Harm intent to check for false walls."
	if(locate(/obj/effect/overlay/wallrot) in src)
		. += "Wall rot fungus makes walls highly susceptible to damage- pushing on it now might make it break apart."
		. += "It can be removed cleanly with a welding tool, or scraped off for processing with a bladed item like wirecutters."

/turf/simulated/wall/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "You can build a wall by using metal sheets and making a girder, then adding more material."

/turf/simulated/wall/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Plating can be removed from a wall by use of a <b>welder</b>."

/turf/simulated/wall/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(locate(/obj/effect/overlay/wallrot) in src)
		. += SPAN_WARNING("There is fungus growing on [src].")

/turf/simulated/wall/mouse_drop_receive(atom/dropping, mob/user, params)
	//Adds the component only once. We do it here & not in Initialize() because there are tons of walls & we don't want to add to their init times
	LoadComponent(/datum/component/leanable, dropping)

// Walls always hide the stuff below them.
/turf/simulated/wall/levelupdate(mapload)
	if (mapload)
		return 		// Don't hide stuff during mapload.
	underfloor_accessibility = UNDERFLOOR_HIDDEN
	for(var/obj/O in src)
		SEND_SIGNAL(O, COMSIG_OBJ_HIDE, underfloor_accessibility)

/turf/simulated/wall/Initialize(mapload, var/materialtype, var/rmaterialtype)
	. = ..()
	if(!use_set_icon_state)
		icon_state = "blank"
	if(!materialtype)
		materialtype = MATERIAL_STEEL
	material = SSmaterials.get_material_by_id(materialtype)
	if(!isnull(rmaterialtype))
		reinf_material = SSmaterials.get_material_by_id(rmaterialtype)
	update_material()
	hitsound = material.hitsound
	set_maxhealth(material.integrity + (reinf_material ? (reinf_material.integrity) : 0), TRUE)
	var/datum/component/armor/wall_armor = GetComponent(/datum/component/armor)
	if(wall_armor)
		if(reinf_material)
			wall_armor.calculate_material_armor_values(reinf_material, 1, TRUE) //These walls are designed to be tough, give them the full armor value.
		else
			wall_armor.calculate_material_armor_values(material, 0.7, TRUE) //0.7 to reduce the values under what most real weapons can hit.


	if (material.radioactivity || (reinf_material && reinf_material.radioactivity))
		START_PROCESSING(SSprocessing, src)

/turf/simulated/wall/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	dismantle_wall(null, null, TRUE, TRUE)
	return ..()

/turf/simulated/wall/process()
	// Calling parent will kill processing
	if(!radiate())
		STOP_PROCESSING(SSprocessing, src)

/turf/simulated/wall/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(!opacity && istype(mover) && mover.pass_flags & PASSGLASS)
		return TRUE
	return ..()

/turf/simulated/wall/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(istype(hitting_projectile,/obj/projectile/beam))
		burn(2500)
	else if(istype(hitting_projectile,/obj/projectile/ion))
		burn(500)

	bullet_ping(hitting_projectile)
	create_bullethole(hitting_projectile)

	var/proj_damage = hitting_projectile.get_structure_damage()
	var/damage = proj_damage

	//cap the amount of damage, so that things like emitters can't destroy walls in one hit.
	if(hitting_projectile.anti_materiel_potential <= 1)
		damage = min(proj_damage, 100)

	add_damage(damage)

/turf/simulated/wall/hitby(atom/movable/hitting_atom, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	..()
	if(isliving(hitting_atom))
		return

	if(isobj(hitting_atom))
		var/obj/O = hitting_atom
		var/tforce = O.throwforce * (throwingdatum.speed/THROWFORCE_SPEED_DIVISOR)
		playsound(src, hitsound, tforce >= 15? 60 : 25, TRUE)
		if(tforce >= 15)
			add_damage(tforce)

/turf/simulated/wall/proc/clear_plants()
	for(var/obj/effect/overlay/wallrot/WR in src)
		qdel(WR)
	for(var/obj/effect/plant/plant in range(src, 1))
		if(!plant.floor) //shrooms drop to the floor
			plant.floor = 1
			plant.update_icon()
			plant.pixel_x = 0
			plant.pixel_y = 0
		INVOKE_ASYNC(src, TYPE_PROC_REF(/obj/effect/plant, update_neighbors))

/turf/simulated/wall/ChangeTurf(path, tell_universe = TRUE, force_lighting_update = FALSE, ignore_override = FALSE, mapload = FALSE)
	SEND_SIGNAL(src, COMSIG_ATOM_DECONSTRUCTED)
	clear_plants()
	clear_bulletholes()
	return ..()

//Damage

/turf/simulated/wall/melt(var/do_message = TRUE)
	if(!can_melt())
		return

	src.ChangeTurf(under_turf)
	// Create a gooey mass of slag.
	new /obj/effect/decal/cleanable/molten_item(src)

	if(do_message)
		visible_message(SPAN_DANGER("\The [src] melts into slag!"), visible_message_flags = LOCAL_MESSAGE) //!!OH SHIT!!

/turf/simulated/wall/add_damage(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	if(locate(/obj/effect/overlay/wallrot) in src)
		visible_message(SPAN_WARNING("\The [src] crumbles further under the rot!"), visible_message_flags = LOCAL_MESSAGE)
		damage *= 10
	. = ..()
	update_icon()

/turf/simulated/wall/on_death(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	dismantle_wall()

/turf/simulated/wall/fire_act(exposed_temperature, exposed_volume) //Doesn't fucking work because walls don't interact with air :[
	. = ..()
	burn(exposed_temperature)

/turf/simulated/wall/adjacent_fire_act(turf/simulated/floor/adj_turf, datum/gas_mixture/adj_air, adj_temp, adj_volume)
	burn(adj_temp)
	if(adj_temp > material.melting_point)
		add_damage(log(RAND_F(0.9, 1.1) * (adj_temp - material.melting_point)), DAMAGE_FLAG_FIRE, DAMAGE_BURN)

	return ..()

/turf/simulated/wall/proc/dismantle_wall(var/devastated, var/explode, var/no_product, var/no_change = FALSE)
	if (!no_change)	// No change is TRUE when this is called by destroy.
		playsound(src, 'sound/items/Welder.ogg', 100, 1)

	if(!no_product)
		if(reinf_material)
			reinf_material.place_dismantled_girder(src, reinf_material)
		else
			material.place_dismantled_girder(src)
		material.place_dismantled_product(src,devastated)

	for(var/obj/O in src.contents) //Eject contents!
		if(istype(O,/obj/structure/sign/poster))
			var/obj/structure/sign/poster/P = O
			P.roll_and_drop(src)
		else
			O.forceMove(src)

	INVOKE_ASYNC(src, PROC_REF(clear_plants))
	clear_bulletholes()
	material = GET_SINGLETON(MATERIAL_STEEL)
	reinf_material = null

	if (!no_change)
		ChangeTurf(under_turf)

/turf/simulated/wall/ex_act(severity)
	switch(severity)
		if(1.0)
			src.ChangeTurf(baseturf)
			return
		if(2.0)
			if(prob(75))
				add_damage(rand(150, 250))
			else
				dismantle_wall(1,1)
		if(3.0)
			add_damage(rand(0, 250))

	return

// Wall-rot effect, a nasty fungus that destroys walls.
/turf/simulated/wall/proc/rot()
	if(locate(/obj/effect/overlay/wallrot) in src)
		return
	var/number_rots = rand(2,3)
	for(var/i=0, i<number_rots, i++)
		new/obj/effect/overlay/wallrot(src)

/turf/simulated/wall/proc/can_melt()
	if(material.flags & MATERIAL_UNMELTABLE)
		return 0
	return 1

/turf/simulated/wall/proc/thermitemelt(mob/user)
	if(!can_melt())
		return

	to_chat(user, SPAN_WARNING("The thermite starts melting through the wall."))

	create_melt_overlay(10 SECONDS)
	addtimer(CALLBACK(src, TYPE_PROC_REF(/atom, melt), FALSE), 10 SECONDS)

/turf/simulated/wall/proc/create_melt_overlay(overlay_lifetime = 2 SECONDS)
	var/obj/effect/overlay/thermite/O = new /obj/effect/overlay/thermite(src)
	QDEL_IN(O, overlay_lifetime)

/turf/simulated/wall/proc/radiate()
	var/total_radiation = material.radioactivity + (reinf_material ? reinf_material.radioactivity / 2 : 0)
	if(!total_radiation)
		return

	SSradiation.radiate(src, total_radiation)
	return total_radiation

/turf/simulated/wall/proc/burn(temperature)
	if(material.combustion_effect(src, temperature, 0.7))
		spawn(2)
			new /obj/structure/girder(src)
			src.ChangeTurf(/turf/simulated/floor)
			for(var/turf/simulated/wall/W in range(3,src))
				W.burn((temperature/4))
			for(var/obj/structure/machinery/door/airlock/phoron/D in range(3,src))
				D.ignite(temperature/4)

/turf/simulated/wall/is_wall()
	return TRUE
