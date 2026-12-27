/// A common construction and repair path for bolted panel barricades.
ABSTRACT_TYPE(/obj/structure/barricade/panel)
	can_wire = TRUE
	var/build_state = BARRICADE_BSTATE_SECURED
	var/disassembly_time = 3 SECONDS
	var/busy = FALSE
	var/has_anchor_bolts = TRUE

/obj/structure/barricade/panel/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Repair damage with a welding torch. Heavily damaged panels need replacement material first."
	if(!has_anchor_bolts)
		return
	switch(build_state)
		if(BARRICADE_BSTATE_MOVABLE)
			. += "The anchor bolts can be tightened with a wrench."
		if(BARRICADE_BSTATE_UNSECURED)
			. += "The protection panel can be screwed into place."

/obj/structure/barricade/panel/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(!has_anchor_bolts)
		return
	switch(build_state)
		if(BARRICADE_BSTATE_SECURED)
			. += "The protection panel is screwed into place."
		if(BARRICADE_BSTATE_UNSECURED)
			. += "The anchor bolts are exposed."
		if(BARRICADE_BSTATE_MOVABLE)
			. += "The panels can be pried apart with a crowbar."

/obj/structure/barricade/panel/welder_act(mob/living/user, obj/item/tool)
	if(busy)
		return TRUE
	if(health >= maxhealth)
		balloon_alert(user, "already repaired")
		return TRUE
	if(damage_state == BARRICADE_DMG_HEAVY)
		balloon_alert(user, "needs replacement panels")
		return TRUE
	if(!tool.tool_start_check(user, 2))
		return TRUE
	if(istype(tool, /obj/item/weldingtool))
		var/obj/item/weldingtool/welder = tool
		if(!welder.welding || welder.get_fuel() < 2)
			balloon_alert(user, "needs lit, fueled welder")
			return TRUE

	busy = TRUE
	balloon_alert_to_viewers("welding...")
	var/success = tool.use_tool(src, user, 7 SECONDS, volume = 40)
	busy = FALSE
	if(success && !QDELETED(src) && health < maxhealth && tool.use(2, user))
		add_health(200)
		balloon_alert_to_viewers("repaired")
	return TRUE

/obj/structure/barricade/panel/apply_stack(mob/living/user, obj/item/stack/stack)
	if(damage_state != BARRICADE_DMG_HEAVY)
		balloon_alert(user, "use a welder")
		return ITEM_INTERACT_SUCCESS
	return repair_with_stack(user, stack, maxhealth / stack_amount)

/obj/structure/barricade/panel/screwdriver_act(mob/living/user, obj/item/tool)
	if(!has_anchor_bolts || build_state == BARRICADE_BSTATE_MOVABLE)
		return FALSE
	if(busy)
		return TRUE

	var/old_state = build_state
	busy = TRUE
	balloon_alert_to_viewers(old_state == BARRICADE_BSTATE_SECURED ? "removing panel..." : "replacing panel...")
	var/success = tool.use_tool(src, user, 1 SECOND, volume = 40)
	busy = FALSE
	if(success && !QDELETED(src) && build_state == old_state)
		build_state = old_state == BARRICADE_BSTATE_SECURED ? BARRICADE_BSTATE_UNSECURED : BARRICADE_BSTATE_SECURED
		balloon_alert_to_viewers(build_state == BARRICADE_BSTATE_SECURED ? "panel secured" : "panel removed")
	return TRUE

/obj/structure/barricade/panel/wrench_act(mob/living/user, obj/item/tool)
	if(!has_anchor_bolts || build_state == BARRICADE_BSTATE_SECURED)
		return FALSE
	if(busy)
		return TRUE

	var/old_state = build_state
	if(!anchored && !can_place_barricade(get_turf(src), dir, src))
		balloon_alert(user, "can't anchor here")
		return TRUE
	busy = TRUE
	balloon_alert_to_viewers(anchored ? "loosening bolts..." : "tightening bolts...")
	var/success = tool.use_tool(src, user, 1 SECOND, volume = 40)
	busy = FALSE
	if(!success || QDELETED(src) || build_state != old_state)
		return TRUE
	if(!anchored && !can_place_barricade(get_turf(src), dir, src))
		balloon_alert(user, "can't anchor here")
		return TRUE
	anchored = !anchored
	build_state = anchored ? BARRICADE_BSTATE_UNSECURED : BARRICADE_BSTATE_MOVABLE
	update_icon()
	balloon_alert_to_viewers(anchored ? "bolts secured" : "bolts loosened")
	return TRUE

/obj/structure/barricade/panel/crowbar_act(mob/living/user, obj/item/tool)
	if(!has_anchor_bolts || build_state != BARRICADE_BSTATE_MOVABLE)
		return FALSE
	if(busy)
		return TRUE
	busy = TRUE
	balloon_alert_to_viewers("disassembling...")
	var/success = tool.use_tool(src, user, disassembly_time, volume = 40)
	busy = FALSE
	if(success && !QDELETED(src) && build_state == BARRICADE_BSTATE_MOVABLE)
		barricade_deconstruct(TRUE)
	return TRUE
