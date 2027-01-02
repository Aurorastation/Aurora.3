/*
CONTAINS:

Deployable items
Barricades
Deployable Kits

*/

//Barricades!
/obj/structure/blocker
	CRAFTING_RECIPE(blocker, list(CRAFTING_STRUCTURAL), title = "blocker", time = 50, one_per_turf = TRUE, on_floor = TRUE, tool = CRAFTING_TOOL_ASSEMBLY, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "barricade"
	desc = "This space is blocked off by a barricade."
	icon = 'icons/obj/structures.dmi'
	icon_state = "barricade"

	build_amt = 5
	anchored = TRUE
	density = TRUE
	layer = ABOVE_DOOR_LAYER // above door layer so it can appear on the airlocks like a proper barricade
	maxhealth = OBJECT_HEALTH_LOW
	armor = list(
		MELEE = ARMOR_MELEE_RESISTANT,
		BULLET = ARMOR_BALLISTIC_PISTOL
	)
	var/force_material

/obj/structure/blocker/Initialize(mapload, var/material_name)
	. = ..()
	if(!material_name)
		material_name = MATERIAL_WOOD
	set_material(material_name)

/obj/structure/blocker/proc/set_material(var/material_name)
	if(force_material)
		material_name = force_material
	material = SSmaterials.get_material_by_id(material_name)
	if(!material)
		qdel(src)
		return
	name = "[material.display_name] [name]"
	desc = "This space is blocked off by a barricade made of [material.display_name]."
	color = material.icon_colour
	set_maxhealth(material.integrity)
	set_health(maxhealth)

/obj/structure/blocker/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(!check_dismantle())
		visible_message(SPAN_WARNING("\The [src] is hit by \the [hitting_projectile]!"), visible_message_flags = LOCAL_MESSAGE)

/obj/structure/blocker/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_HAMMER && user.a_intent != I_HURT)
		for(var/obj/item/I in user.get_inactive_held_items())
			if(I && istype(I, /obj/item/stack))
				var/obj/item/stack/D = I
				if(D.get_material() != material)
					to_chat(user, SPAN_WARNING("You need one sheet of [material.display_name] to repair \the [src]."))
					return ..()
				if(health < maxhealth)
					if(D.get_amount() < 1)
						to_chat(user, SPAN_WARNING("You need one sheet of [material.display_name] to repair \the [src]."))
						return TRUE
					user.visible_message("<b>[user]</b> begins to repair \the [src].", SPAN_NOTICE("You begin to repair \the [src]."))
					if(I.use_tool(src, user, 20, volume = 50) && health < maxhealth)
						if(D.use(1))
							set_health(maxhealth)
							visible_message("<b>[user]</b> repairs \the [src].", SPAN_NOTICE("You repair \the [src]."), visible_message_flags = LOCAL_MESSAGE)
				return TRUE
	else
		user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
		shake_animation()
		playsound(src.loc, material.hitsound, attacking_item.get_clamped_volume(), 1)
		if(check_dismantle())
			return TRUE
		return ..()

/obj/structure/blocker/proc/check_dismantle()
	if(src.health <= 0)
		visible_message(SPAN_DANGER("The barricade is smashed apart!"), visible_message_flags = LOCAL_MESSAGE)
		dismantle()
		qdel(src)
		return TRUE
	return FALSE

/obj/structure/blocker/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
			return
		if(2.0)
			src.health -= 25
			if (src.health <= 0)
				dismantle()
			return

/obj/structure/blocker/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)//So bullets will fly over and stuff.
	if(air_group || (height==0))
		return TRUE
	if(mover.movement_type & PHASING)
		return TRUE
	if(istype(mover, /obj/projectile))
		var/obj/projectile/P = mover
		if(P.original == src)
			return FALSE
		if(P.firer && Adjacent(P.firer))
			return TRUE
		return prob(35)
	if(isliving(mover))
		return FALSE
	if(istype(mover) && mover.pass_flags & PASSTABLE)
		return TRUE
	return FALSE

/obj/structure/blocker/steel
	force_material = MATERIAL_STEEL

/obj/structure/blocker/steel/fence
	name = "fence"
	force_material = MATERIAL_STEEL
	icon_state = "chainfence"

//Actual Deployable machinery stuff
/obj/structure/machinery/deployable
	name = "deployable"
	desc = "deployable"
	icon = 'icons/obj/objects.dmi'
	req_access = list(/datum/access/horizon/security::id)//I'm changing this until these are properly tested./N

/obj/structure/machinery/deployable/barrier
	name = "deployable barrier"
	desc = "A deployable barrier. Swipe your ID card to lock/unlock it."
	icon = 'icons/obj/objects.dmi'
	anchored = 0.0
	density = 1.0
	icon_state = "barrier"
	maxhealth = OBJECT_HEALTH_LOW
	var/locked = 0.0
//	req_access = list(/datum/access/horizon/maint_tunnels::id)

/obj/structure/machinery/deployable/barrier/New()
	..()

	src.icon_state = "[initial(icon_state)][src.locked]"

/obj/structure/machinery/deployable/barrier/attackby(obj/item/attacking_item, mob/user)
	if (istype(attacking_item, /obj/item/card/id/))
		if (src.allowed(user))
			if	(src.emagged < 2.0)
				src.locked = !src.locked
				src.anchored = !src.anchored
				src.icon_state = "[initial(icon_state)][src.locked]"
				if ((src.locked == 1.0) && (src.emagged < 2.0))
					to_chat(user, "Barrier lock toggled on.")
					return
				else if ((src.locked == 0.0) && (src.emagged < 2.0))
					to_chat(user, "Barrier lock toggled off.")
					return
			else
				spark(src, 2, src)
				visible_message(SPAN_WARNING("BZZzZZzZZzZT"), visible_message_flags = LOCAL_MESSAGE)
				return
		return
	else if (attacking_item.tool_behaviour == TOOL_WRENCH)
		if (src.health < src.maxhealth)
			user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
			src.health = src.maxhealth
			src.emagged = 0
			src.req_access = list(/datum/access/horizon/security::id)
			visible_message(SPAN_WARNING("[user] repairs \the [src]!"), visible_message_flags = LOCAL_MESSAGE)
			return
		else if (src.emagged > 0)
			user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
			src.emagged = 0
			src.req_access = list(/datum/access/horizon/security::id)
			visible_message(SPAN_WARNING("[user] repairs \the [src]!"), visible_message_flags = LOCAL_MESSAGE)
			return
		return
	else
		user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
		switch(attacking_item.damtype)
			if("fire")
				src.health -= attacking_item.force * 0.75
			if("brute")
				src.health -= attacking_item.force * 0.5

		if (src.health <= 0)
			src.explode()
		..()

/obj/structure/machinery/deployable/barrier/ex_act(severity)
	switch(severity)
		if(1.0)
			src.explode()
			return
		if(2.0)
			src.health -= 25
			if (src.health <= 0)
				src.explode()
			return

/obj/structure/machinery/deployable/barrier/emp_act(severity)
	. = ..()

	if(stat & (BROKEN|NOPOWER))
		return
	if(prob(50/severity))
		locked = !locked
		anchored = !anchored
		icon_state = "[initial(icon_state)][src.locked]"

/obj/structure/machinery/deployable/barrier/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)//So bullets will fly over and stuff.
	if(mover?.movement_type & PHASING)
		return TRUE
	if(air_group || (height==0))
		return 1
	if(istype(mover) && mover.pass_flags & PASSTABLE)
		return 1
	else
		return 0

/obj/structure/machinery/deployable/barrier/proc/explode()
	visible_message(SPAN_DANGER("[src] blows apart!"), visible_message_flags = LOCAL_MESSAGE)

/*	var/obj/item/stack/rods/ =*/
	new /obj/item/stack/rods(get_turf(src))

	spark(src, 3, GLOB.alldirs)

	explosion(src.loc,-1,-1,0)
	qdel(src)

/obj/structure/machinery/deployable/barrier/emag_act(var/remaining_charges, var/mob/user)
	if (src.emagged == 0)
		src.emagged = 1
		src.req_access.Cut()
		src.req_one_access.Cut()
		to_chat(user, "You break the ID authentication lock on \the [src].")
		spark(src, 2, GLOB.alldirs)
		visible_message(SPAN_WARNING("BZZzZZzZZzZT"), visible_message_flags = LOCAL_MESSAGE)
		return 1
	else if (src.emagged == 1)
		src.emagged = 2
		to_chat(user, "You short out the anchoring mechanism on \the [src].")
		spark(src, 2, GLOB.alldirs)
		visible_message(SPAN_WARNING("BZZzZZzZZzZT"), visible_message_flags = LOCAL_MESSAGE)
		return 1

/obj/structure/machinery/deployable/barrier/legion
	name = "\improper TCAF barrier"
	desc = "A deployable barrier, bearing the marks of the Tau Ceti Armed Forces. Swipe your ID card to lock/unlock it."
	icon_state = "barrier_legion"
	req_access = null
	req_one_access = list(/datum/access/centcomm/tcaf::id)

/obj/item/deployable_kit
	name = "Emergency Floodlight Kit"
	desc = "A do-it-yourself kit for constructing the finest of emergency floodlights."
	icon = 'icons/obj/storage/briefcase.dmi'
	icon_state = "inf_box"
	item_state = "inf_box"
	contained_sprite = TRUE
	drop_sound = 'sound/items/drop/backpack.ogg'
	pickup_sound = 'sound/items/pickup/backpack.ogg'

	var/kit_product = /obj/structure/machinery/floodlight
	var/assembly_time = 8 SECONDS

/**
 * A single-use, fabricator-produced package that deploys a complete machine.
 */
/obj/item/flatpak
	name = "flatpak"
	desc = "A compact package that unfolds into a complete machine when used on an unobstructed floor."
	icon = 'icons/obj/storage/briefcase.dmi'
	icon_state = "inf_box"
	item_state = "inf_box"
	contained_sprite = TRUE
	w_class = WEIGHT_CLASS_BULKY
	drop_sound = 'sound/items/drop/backpack.ogg'
	pickup_sound = 'sound/items/pickup/backpack.ogg'
	var/circuit_type
	var/machine_type
	/// Base time required to deploy the flatpak at the required skill level.
	var/deployment_time = 15 SECONDS
	/// Additional deployment time per skill level below the requirement, or reduction per level above it.
	var/deployment_time_per_skill_level = 5 SECONDS
	var/deployment_looping_sound = /datum/looping_sound/construction
	/// Skill component-to-level requirements copied from the circuit board. Missing skill components are ignored.
	var/list/required_skills

/obj/item/flatpak/Initialize(mapload, new_circuit_type, list/material_cost)
	. = ..()
	circuit_type = new_circuit_type
	if(ispath(circuit_type, /obj/item/circuitboard))
		var/obj/item/circuitboard/board = new circuit_type
		required_skills = board.flatpak_required_skills?.Copy()
		machine_type = board.build_path
		qdel(board)
		if(istext(machine_type))
			machine_type = text2path(machine_type)
	if(material_cost)
		matter = material_cost.Copy()
	if(machine_type)
		var/obj/structure/machinery/machine = machine_type
		name = "[initial(machine.name)] flatpak"
		desc = "A compact package that unfolds into \a [initial(machine.name)] when used on an unobstructed floor."

/obj/item/flatpak/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use \the [src] on an adjacent, unobstructed floor to deploy its machine."
	. += "Relevant technical skill affects how quickly the flatpak can be deployed."

/obj/item/flatpak/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!proximity_flag || use_check(user) || !isturf(target))
		return
	var/turf/deployment_turf = target
	if(!isfloor(deployment_turf))
		to_chat(user, SPAN_WARNING("\The [src] can only be deployed on a floor."))
		return
	if(!ispath(circuit_type, /obj/item/circuitboard) || !ispath(machine_type, /obj))
		to_chat(user, SPAN_WARNING("\The [src] has no valid machine data."))
		return
	if(!turf_clear_for_bounds(deployment_turf, machine_type))
		to_chat(user, SPAN_WARNING("There is not enough room to deploy \the [src] there."))
		return

	var/deployment_duration = deployment_time
	var/largest_skill_shortfall
	for(var/required_skill in required_skills)
		var/skill_level = GET_SKILL_LEVEL(user, required_skill)
		if(isnull(skill_level))
			continue
		var/skill_shortfall = required_skills[required_skill] - skill_level
		if(isnull(largest_skill_shortfall) || skill_shortfall > largest_skill_shortfall)
			largest_skill_shortfall = skill_shortfall
	if(!isnull(largest_skill_shortfall))
		deployment_duration = max(0, deployment_duration + (largest_skill_shortfall * deployment_time_per_skill_level))

	var/assembly_message = "You lay out the parts in \the [src] and begin working through the assembly instructions."
	if(deployment_duration > deployment_time)
		assembly_message = "The parts in \the [src] look rather complicated. You study the instructions carefully; this might take a moment."
	else if(deployment_duration < deployment_time)
		assembly_message = "You recognize the parts in \the [src] and quickly start fitting them together."
	user.visible_message(SPAN_NOTICE("[user] begins setting up \the [src]."), SPAN_NOTICE(assembly_message))
	if(!do_after(user, deployment_duration, src, DO_DEFAULT | DO_BOTH_UNIQUE_ACT | DO_PLACE_PROGRESSBAR_ON_USER, looping_sound_type = deployment_looping_sound, looping_sound_source = deployment_turf))
		return
	if(!user || QDELETED(user))
		return
	if(!user.Adjacent(deployment_turf) || !isfloor(deployment_turf) || !turf_clear_for_bounds(deployment_turf, machine_type))
		to_chat(user, SPAN_WARNING("There is no longer enough room to deploy \the [src] there."))
		return

	var/obj/deployed_machine
	if(ispath(machine_type, /obj/structure/machinery))
		var/obj/item/circuitboard/board = new circuit_type
		var/anchor_machine = board.anchor_on_construction
		var/obj/structure/machinery/machine = new machine_type(deployment_turf, user.dir, FALSE)
		machine.component_parts = list()

		if(istype(board, /obj/item/circuitboard/unary_atmos))
			var/obj/item/circuitboard/unary_atmos/atmos_board = board
			atmos_board.init_dirs = user.dir
			atmos_board.machine_dir = user.dir

		for(var/component_type in board.req_components)
			var/component_path = component_type
			if(istext(component_path))
				component_path = text2path(component_path)
			if(!ispath(component_path, /obj/item))
				continue
			var/component_count = board.req_components[component_type]
			if(ispath(component_path, /obj/item/stack))
				machine.component_parts += new component_path(machine, component_count)
			else
				for(var/i in 1 to component_count)
					machine.component_parts += new component_path(machine)

		board.construct(machine)
		if(board.board_type == BOARD_COMPUTER)
			// Computer construction consumes its board and recreates it when the computer is disassembled.
			qdel(board)
		else if(board.contain_parts)
			board.forceMove(machine)
			machine.component_parts += board
		else
			qdel(board)
		machine.RefreshParts()
		machine.anchored = anchor_machine
		deployed_machine = machine
	else
		// Some machine circuit boards build non-machinery objects, such as cargo train trolleys.
		deployed_machine = new machine_type(deployment_turf)
		deployed_machine.set_dir(user.dir)

	user.visible_message(SPAN_NOTICE("[user] deploys \a [deployed_machine] from \the [src]."), SPAN_NOTICE("You deploy \a [deployed_machine] from \the [src]."))
	playsound(deployment_turf, 'sound/items/Deconstruct.ogg', 50, TRUE)
	deployed_machine.add_fingerprint(user)
	qdel(src)

/obj/item/deployable_kit/attack_self(mob/user)
	to_chat(user, SPAN_NOTICE("You start assembling \the [src]..."))
	if(do_after(user, assembly_time, src, DO_DEPLOY))
		assemble_kit(user)
		qdel(src)

/obj/item/deployable_kit/proc/assemble_kit(mob/user)
	playsound(src.loc, 'sound/items/Screwdriver.ogg', 25, 1)
	var/atom/A = new kit_product(user.loc)
	user.visible_message(SPAN_NOTICE("[user] assembles \a [A]."), SPAN_NOTICE("You assemble \a [A]."))
	A.add_fingerprint(user)

/obj/item/deployable_kit/legion_barrier
	name = "\improper TCAF barrier kit"
	desc = "A quick assembly kit for deploying id-lockable barriers in the field. This one has the mark of the Tau Ceti Armed Forces."
	icon = 'icons/obj/storage/briefcase.dmi'
	icon_state = "barrier_kit"
	item_state = "barrier_kit"
	contained_sprite = TRUE
	w_class = WEIGHT_CLASS_SMALL
	kit_product = /obj/structure/machinery/deployable/barrier/legion

/obj/item/deployable_kit/surgery_table
	name = "surgery table assembly kit"
	desc = "A quick assembly kit to deploy a surgery table in the field. Cannot be put together again after being unfolded, choose your spot wisely."
	icon = 'icons/obj/surgery.dmi'
	icon_state = "table_deployable"
	item_state = "table_parts"
	w_class = WEIGHT_CLASS_BULKY
	kit_product = /obj/structure/machinery/optable
	assembly_time = 20 SECONDS

/obj/item/deployable_kit/surgery_table/assemble_kit(mob/user)
	..()
	var/free_spot = null
	for(var/check_dir in GLOB.cardinals)
		var/turf/T = get_step(src, check_dir)
		if(turf_clear(T))
			free_spot = T
			break
	if(!free_spot)
		free_spot = src.loc
	new /obj/structure/curtain/open/medical(free_spot, src)
	new /obj/structure/curtain/open/medical(free_spot, src)

/obj/item/deployable_kit/legion_turret
	name = "TCAF blaster turret assembly kit"
	desc = "A quick assembly kit to deploy a blaster turret in the field. Swipe with a TCAF  id card to configure it once assembled."
	icon = 'icons/obj/turrets.dmi'
	icon_state = "blaster_turret_kit"
	item_state = "table_parts"
	drop_sound = 'sound/items/drop/axe.ogg'
	pickup_sound = 'sound/items/pickup/axe.ogg'
	w_class = WEIGHT_CLASS_BULKY
	kit_product = /obj/structure/machinery/porta_turret/legion
	assembly_time = 15 SECONDS

/obj/item/deployable_kit/iv_drip
	name = "IV drip assembly kit"
	desc = "A quick assembly kit to put together an IV drip."
	icon = 'icons/obj/storage/briefcase.dmi'
	icon_state = "inf_box"
	item_state = "inf_box"
	contained_sprite = TRUE
	w_class = WEIGHT_CLASS_NORMAL
	kit_product = /obj/structure/machinery/iv_drip
	assembly_time = 4 SECONDS

/obj/item/deployable_kit/remote_mech
	name = "mech control centre assembly kit"
	desc = "A quick assembly kit to put together a mech control centre."
	icon = 'icons/obj/storage/briefcase.dmi'
	icon_state = "barrier_kit"
	item_state = "barrier_kit"
	contained_sprite = TRUE
	w_class = WEIGHT_CLASS_BULKY
	kit_product = /obj/structure/bed/stool/chair/remote/mech/portable
	assembly_time = 20 SECONDS

/obj/item/deployable_kit/remote_mech/attack_self(mob/user)
	var/area/A = get_area(user)
	if(!A.powered(AREA_USAGE_EQUIP))
		to_chat(user, SPAN_WARNING("\The [src] can not be deployed in an unpowered area."))
		return FALSE
	..()

/obj/item/deployable_kit/remote_mech/brig
	name = "brig mech control centre assembly kit"
	desc = "A quick assembly kit to put together a brig mech control centre."
	kit_product = /obj/structure/bed/stool/chair/remote/mech/prison/portable
