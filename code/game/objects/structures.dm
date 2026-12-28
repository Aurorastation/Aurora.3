/obj/structure
	icon = 'icons/obj/structures.dmi'
	w_class = WEIGHT_CLASS_GIGANTIC
	layer = STRUCTURE_LAYER
	blocks_emissive = EMISSIVE_BLOCK_GENERIC
	pass_flags_self = PASSSTRUCTURE
	should_use_health = TRUE

	/// Overrides for material shit. Set them manually if you don't want colors etc. See wood chairs/office chairs.
	var/material_alteration = MATERIAL_ALTERATION_ALL
	var/parts
	var/climbable
	///Time it takes to climb onto the object
	var/climb_action_time = 2 SECONDS
	///Stun duration for when you get onto the object
	// Measured in Aurora status ticks.
	var/climb_landing_stun = 1
	var/climb_walkable = FALSE
	/// Mobs currently climbing this object, tracked so they can be shoved off mid-climb.
	var/list/climbers
	/// Visual height in pixels contributed by this structure.
	var/surface_height = 0
	var/active_surface_height = 0
	/// Footstep sounds when stepped on
	var/list/footstep_sound

	var/singleton/material/material
	/// Used by some structures to determine into how many pieces they should disassemble into or be made with
	var/build_amt = 2
	/// Amount that pulling mobs have their movement delayed by
	var/slowdown = 0
	/// Whether this structure can be painted with a paint sprayer.
	var/supports_painting = FALSE
	/// Whether this structure can be used as a surface for surgical procedures.
	var/surgery_surface = FALSE
	/// Flat percent modifier (bonus or penalty) applied to surgical success chances when operating on this surface.
	var/surgery_odds_modifier = 0
	/// Whether a patient must be lying down on this structure to be operated on (or set as an optable occupant).
	var/occupant_must_be_lying = TRUE

/obj/structure/Initialize(mapload)
	. = ..()
	if(!isnull(material) && !istype(material))
		material = SSmaterials.get_material_by_id(material)
	if(material && should_use_health) //If a structure is made of a material, has health and does not have armor values set.
		var/datum/component/armor/armor_component = GetComponent(/datum/component/armor)
		if(armor_component)
			armor_component.calculate_material_armor_values(material, 0.5, FALSE)
	if (!mapload)
		updateVisibility(src)	// No point checking this before visualnet initializes.
	if(climbable)
		AddElement(/datum/element/climbable)
	update_surface_height()
	if (smoothing_flags)
		QUEUE_SMOOTH(src)
		QUEUE_SMOOTH_NEIGHBORS(src)
	// Dynamic way to ensure that /structures that live on the ground don't block the emissives of objects that (logically) are overtop them.
	if(PLANE_TO_TRUE(plane) == FLOOR_PLANE && layer <= PLANT_LAYER)
		blocks_emissive = EMISSIVE_BLOCK_NONE
		if(generic_emissive_blocker)
			update_emissive_block()

/obj/structure/Destroy()
	if(parts)
		new parts(loc)
	if (smoothing_flags)
		SSicon_smooth.remove_from_queues(src)
		QUEUE_SMOOTH_NEIGHBORS(src)

	climbers = null
	material = null
	return ..()

/obj/structure/examine_descriptor(mob/user)
	return "structure"

/obj/structure/proc/get_surface_height()
	return surface_height

/obj/structure/vv_edit_var(var_name, var_value)
	if(var_name == NAMEOF(src, surface_height) && (!isnum(var_value) || var_value < 0))
		return FALSE
	. = ..()
	if(. && var_name == NAMEOF(src, surface_height))
		update_surface_height()

/obj/structure/proc/update_surface_height()
	var/new_height = get_surface_height()
	if(new_height == active_surface_height)
		return
	if(active_surface_height)
		RemoveElement(/datum/element/elevation)
	active_surface_height = new_height
	if(active_surface_height)
		AddElement(/datum/element/elevation, active_surface_height)

/obj/structure/attack_hand(mob/living/user)
	if((user.mutations & HULK) && !(user.isSynthetic()) && !(isvaurca(user)))
		user.say(pick("RAAAAAAAARGH!!!", "HNNNNNNNNNGGGGGGH!!!", "GWAAAAAAAARRRHHH!!!", "NNNNNNNNGGGGGGGGHH!!!", "AAAAAAARRRGH!!!" ))
		attack_generic(user, 25, "smashes")
	else if(istype(user,/mob/living/carbon/human))
		var/mob/living/carbon/human/H = user
		if(H.species.can_shred(user))
			attack_generic(user, 25, "slices")

	return ..()

/obj/structure/CanMoveOnto(atom/movable/mover, turf/target, height=1.5, direction = 0)
	return ..() || (direction == DOWN && climbable)

/obj/structure/ex_act(severity)
	// If this object doesn't use health for whatever reason, default to ancient ex_act() code.
	if(!should_use_health)
		switch(severity)
			if(1.0)
				qdel(src)
				return
			if(2.0)
				if(prob(50))
					qdel(src)
					return
			if(3.0)
				return
	// If we do use health, normal atom health behavior.
	else
		switch(severity)
			if(1)
				add_damage(maxhealth)
			if(2)
				add_damage(maxhealth * 0.5)
			if(3)
				add_damage(maxhealth * 0.25)

/obj/structure/proc/dismantle()
	var/singleton/material/dismantle_material
	if(!get_material())
		dismantle_material = GET_SINGLETON(MATERIAL_STEEL)
	else
		dismantle_material = get_material()
	// Structures without configured health (such as chairs) are not destroyed merely because health is null.
	if(should_use_health && maxhealth && !isnull(health) && health <= 0)
		build_amt /= rand(2, 4) //if the structure is destroyed by damage, it will yield less materials.
		build_amt = max(1, min(build_amt, 5)) //Bound between 5 and 1, as shards don't stack into sheets.
		for(var/i = 1 to build_amt)
			dismantle_material.place_shard(loc)
	else
		for(var/i = 1 to build_amt)
			dismantle_material.place_sheet(loc)
	qdel(src)

/obj/structure/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	var/structure_damage = hitting_projectile.get_structure_damage()
	if(structure_damage > 5)
		bullet_ping(hitting_projectile)

	add_damage(structure_damage, hitting_projectile.damage_flags(), hitting_projectile.damage_type, hitting_projectile.armor_penetration, hitting_projectile)

/obj/structure/proc/climb_on()

	set name = "Climb Structure"
	set desc = "Climbs onto a structure. Shortcut middle-mouse click."
	set category = "Object"
	set src in oview(1)

	if(can_climb(usr))
		do_climb(usr)

/obj/structure/handle_middle_mouse_click(mob/user)
	if(isliving(user) && can_climb(user))
		do_climb(user)
		return TRUE
	return FALSE

/obj/structure/proc/can_climb(var/mob/living/user, post_climb_check=0)
	if (!climbable)
		return FALSE

	if (!can_touch(user) || (!post_climb_check && (user in climbers)))
		return FALSE

	if (!user.Adjacent(src))
		return FALSE

	var/obj/occupied = turf_is_crowded()
	if(occupied)
		to_chat(user, SPAN_WARNING("There's \a [occupied] in the way of climbing this."))
		return FALSE
	return TRUE

/obj/structure/proc/turf_is_crowded(var/exclude_self = FALSE)
	var/turf/T = get_turf(src)
	if(!T || !istype(T))
		return 0
	for(var/obj/O in T.contents)
		if(istype(O,/obj/structure))
			var/obj/structure/S = O
			if(S.climbable)
				continue
		if(O && O.density && !(O.atom_flags & ATOM_FLAG_CHECKS_BORDER)) //ATOM_FLAG_CHECKS_BORDER structures are handled by the Adjacent() check.
			if(exclude_self && O == src)
				continue
			return O
	return 0

/obj/structure/proc/do_climb(mob/living/user, mob/living/helper = null)
	var/datum/element/climbable/climb_element = SSdcs.GetElement(list(/datum/element/climbable), FALSE)
	return climb_element?.climb(src, user, helper)

/obj/structure/proc/get_climb_action_time()
	return climb_action_time

/obj/structure/proc/get_climb_destination(mob/living/user)
	var/turf/destination = get_turf(src)
	// on-border objects can be vaulted over and into the next turf.
	// The reverse dir check is for when normal behavior should apply instead (e.g. John Doe hops east of a railing facing west, ending on the same turf as it).
	if(atom_flags & ATOM_FLAG_CHECKS_BORDER)
		var/turf/across = get_step(destination, dir)
		if(user.loc != across)
			return across
	return destination

/obj/structure/proc/on_climbed(mob/living/user)
	return

/obj/structure/proc/structure_shaken()
	for(var/mob/living/M in climbers)
		M.Weaken(1)
		to_chat(M, SPAN_DANGER("You topple as you are shaken off \the [src]!"))
		LAZYREMOVE(climbers, M)

	for(var/mob/living/M in get_turf(src))
		if(M.lying) return //No spamming this on people.

		M.Weaken(3)
		to_chat(M, SPAN_DANGER("You topple as \the [src] moves under you!"))

		if(prob(25))

			var/damage = rand(15,30)
			var/mob/living/carbon/human/H = M
			if(!istype(H))
				to_chat(H, SPAN_DANGER("You land heavily!"))
				M.adjustBruteLoss(damage)
				return

			var/obj/item/organ/external/affecting

			switch(pick(list("ankle","wrist",BP_HEAD,"knee","elbow")))
				if("ankle")
					affecting = H.get_organ(pick(BP_L_FOOT, BP_R_FOOT))
				if("knee")
					affecting = H.get_organ(pick(BP_L_LEG, BP_R_LEG))
				if("wrist")
					affecting = H.get_organ(pick(BP_L_HAND, BP_R_HAND))
				if("elbow")
					affecting = H.get_organ(pick(BP_L_ARM, BP_R_ARM))
				if(BP_HEAD)
					affecting = H.get_organ(BP_HEAD)

			if(affecting)
				to_chat(M, SPAN_DANGER("You land heavily on your [affecting.name]!"))
				affecting.take_damage(damage, 0)
				if(affecting.parent)
					affecting.parent.add_autopsy_data("Misadventure", damage)
			else
				to_chat(H, SPAN_DANGER("You land heavily!"))
				H.adjustBruteLoss(damage)

			H.UpdateDamageIcon()
			H.updatehealth()
	return

/obj/structure/proc/can_touch(var/mob/user)
	if (!user)
		return 0
	if(!Adjacent(user))
		return 0
	if (user.restrained() || user.buckled_to)
		to_chat(user, SPAN_NOTICE("You need your hands and legs free for this."))
		return 0
	if (user.stat || user.paralysis || user.sleeping || user.lying || user.weakened)
		return 0
	if (issilicon(user))
		to_chat(user, SPAN_NOTICE("You need hands for this."))
		return 0
	return 1

/obj/structure/on_death(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	dismantle()

/obj/structure/get_material()
	return material

/obj/structure/grab_attack(obj/item/grab/G, mob/user)
	if (!G.has_grab_flags(GRAB_FORCE_HARM))
		to_chat(user, SPAN_WARNING("You need a better grip to do that!"))
		return TRUE

	var/mob/living/victim = G.get_grabbed_mob()
	if(user.a_intent == I_HURT)

		if(!istype(victim))
			to_chat(user, SPAN_WARNING("You need to be grabbing a living creature to do that!"))
			return TRUE

		// Slam their face against the table.
		var/blocked = victim.get_blocked_ratio(BP_HEAD, DAMAGE_BRUTE, damage = 8)
		if (prob(30 * (1 - blocked)))
			victim.Weaken(5)

		victim.apply_damage(8, DAMAGE_BRUTE, BP_HEAD)
		visible_message(SPAN_DANGER("[visual_actor(user)] slams [visual_actor(victim)]'s face against \the [src]!"))
		var/shard_count = 0
		for(var/obj/item/material/shard/S in get_turf(src))
			if(S.sharp && prob(50))
				shard_count++
			if(shard_count == 1) // this is so we only message once
				victim.visible_message(SPAN_DANGER("\The [S] slices [visual_actor(victim)]'s face messily!"),
									SPAN_DANGER("\The [S] slices your face messily!"))
			if(shard_count >= 3)
				break
		if(shard_count > 0)
			victim.apply_damage(10 * shard_count, DAMAGE_BRUTE, BP_HEAD)
		if (material)
			playsound(loc, material.tableslam_noise, 50, 1)
		else
			playsound(loc, 'sound/weapons/tablehit1.ogg', 50, 1)
		qdel(G)
		return TRUE
	else if(can_buckle && !buckled && istype(victim) && istype(user))
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] attempts to put \the [visual_actor(victim)] onto \the [src]!"))
		if(do_after(user, 2 SECONDS, src) && !QDELETED(victim) && !QDELETED(user) && !QDELETED(G) && user_buckle(victim, user))
			qdel(G)
		return TRUE
	else if(climbable)
		var/obj/occupied = turf_is_crowded()
		if (occupied)
			to_chat(user, SPAN_WARNING("There's \a [occupied] in the way."))
			return TRUE
		G.grabbed.forceMove(src.loc)
		if(victim)
			victim.Weaken(rand(2, 5))
		visible_message(SPAN_DANGER("\The [visual_actor(user)] puts \the [visual_actor(G.grabbed)] on \the [src]."))
		qdel(G)
		return TRUE
