/// Bag barricades gain height and capacity as bags are stacked, and lose bags as they take damage.
ABSTRACT_TYPE(/obj/structure/barricade/bag)
	can_wire = TRUE
	stack_amount = 1
	shovel_disassembly_time = 4 SECONDS
	var/build_stage = 1
	/// Cumulative maximum health at each stage, excluding wire.
	var/list/stage_health
	var/bag_build_time = 0.5 SECONDS

/obj/structure/barricade/bag/Initialize(mapload, mob/user, direction, amount)
	var/desired_stage = clamp(round(isnum(amount) ? amount : build_stage), 1, length(stage_health))
	build_stage = desired_stage
	stack_amount = desired_stage
	maxhealth = stage_health[desired_stage]
	if(isnull(health) || desired_stage > 1)
		health = maxhealth
	. = ..(mapload, user, direction)

/obj/structure/barricade/bag/update_icon()
	..()
	switch(dir)
		if(SOUTH)
			pixel_y = -7
		if(NORTH)
			pixel_y = 7
		else
			pixel_y = initial(pixel_y)

/obj/structure/barricade/bag/get_barricade_icon_state()
	return "[barricade_type][build_stage]"

/obj/structure/barricade/bag/get_coverage()
	if(!anchored || !density)
		return 0
	// Interpolate between the previous and current layer. Losing a layer must never improve cover.
	var/wire_health = is_wired ? BARRICADE_WIRE_HEALTH : 0
	var/previous_threshold = build_stage > 1 ? stage_health[build_stage - 1] : 0
	var/fraction = clamp((health - wire_health - previous_threshold) / (stage_health[build_stage] - previous_threshold), 0, 1)
	return coverage * max(0.3, build_stage - 1 + fraction) / length(stage_health)

/obj/structure/barricade/bag/update_damage_state()
	var/wire_health = is_wired ? BARRICADE_WIRE_HEALTH : 0
	while(build_stage > 1 && health <= stage_health[build_stage - 1] + wire_health)
		build_stage--
		stack_amount = build_stage
		maxhealth = stage_health[build_stage] + wire_health
	..()

/obj/structure/barricade/bag/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Add more bags to increase the height of this barricade or replace damaged bags."

/obj/structure/barricade/bag/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += SPAN_INFO("It consists of [build_stage] of [length(stage_health)] layers of bags.")

/obj/structure/barricade/bag/apply_stack(mob/living/user, obj/item/stack/stack)
	if(build_stage >= length(stage_health))
		return repair_with_stack(user, stack, stage_health[build_stage] - stage_health[build_stage - 1])
	balloon_alert_to_viewers("stacking bags...")
	while(build_stage < length(stage_health) && stack.get_amount() > 0)
		if(!do_after(user, bag_build_time, src, DO_REPAIR_CONSTRUCT) || QDELETED(src) || QDELETED(stack) || user.get_active_hand() != stack || !user.can_use_held_item(stack) || build_stage >= length(stage_health))
			break
		if(!stack.use(1))
			break
		increment_build_stage()
		if(QDELETED(stack))
			break
	return ITEM_INTERACT_SUCCESS

/obj/structure/barricade/bag/proc/increment_build_stage()
	if(build_stage >= length(stage_health))
		return FALSE
	var/health_increase = stage_health[build_stage + 1] - stage_health[build_stage]
	build_stage++
	stack_amount = build_stage
	set_maxhealth(maxhealth + health_increase)
	add_health(health_increase)
	return TRUE

/obj/structure/barricade/bag/get_refund_amount()
	return build_stage

