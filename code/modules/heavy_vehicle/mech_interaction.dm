/mob/living/mouse_drop_dragged(atom/over, mob/user, src_location, over_location, params)
	if(user == src && user != over)
		if(istype(over, /mob/living/heavy_vehicle))
			if(user.mob_size >= MOB_SMALL && user.mob_size <= 14)
				var/mob/living/heavy_vehicle/M = over
				if(M.enter(src))
					return
			else
				to_chat(user, SPAN_WARNING("You cannot pilot a mech of this size."))
				return
	return ..()

/mob/living/heavy_vehicle/mouse_drop_receive(atom/dropped, mob/user, params)
	var/obj/structure/machinery/portable_atmospherics/canister/C = dropped
	if(istype(C))
		body.mouse_drop_receive(arglist(args))
	else . = ..()

/mob/living/heavy_vehicle/ClickOn(atom/A, params, mob/user)

	if(!user || incapacitated() || user.incapacitated() || lockdown)
		return

	if(!loc) return
	var/adj = A.Adjacent(src) // Why in the fuck isn't Adjacent() commutative.

	var/modifiers = params2list(params)
	if(modifiers["shift"])
		examinate(user, A)
		return

	if(modifiers["alt"])
		var/obj/item/mecha_equipment/ME = A
		if(istype(ME))
			ME.attack_self(user)
			setClickCooldown(5)
			return

	if(modifiers["ctrl"])
		var/obj/item/mecha_equipment/ME = A
		if(istype(ME))
			ME.CtrlClick(user)
			setClickCooldown(5)
			return

	if(/* Do we have a pilot? */\
		!(user in pilots) && user != src \
		/* Are we facing the target? */\
		|| !(get_dir(src, A) & dir) \
		/* Can we click on them? */\
		|| !canClick())
		return

	// Check if the arms were completely destroyed.
	if(!arms)
		to_chat(user, SPAN_WARNING("\The [src] has no manipulators!"))
		setClickCooldown(3)
		// Give some visible feedback for the mech damage preventing this.
		spark(src, 2, GLOB.alldirs)
		return

	var/obj/item/robot_parts/robot_component/actuator/motivator = arms.motivator
	// Check if the motivators were broken.
	if(!motivator || !motivator.is_functional())
		to_chat(user, SPAN_WARNING("Your motivators are damaged! You can't use your manipulators!"))
		setClickCooldown(15)
		// Give some visible feedback for the mech damage preventing this.
		spark(src, 2, GLOB.alldirs)
		return

	if(!checked_use_cell(arms.power_use * CELLRATE))
		to_chat(user, power == MECH_POWER_ON ? SPAN_WARNING("Error: Power levels insufficient.") : SPAN_WARNING("\The [src] is powered off."))
		return

	if(user != src)
		set_intent(user.a_intent)
		if(user.zone_sel)
			zone_sel.set_selected_zone(user.zone_sel.selecting, user)
		else
			zone_sel.set_selected_zone("chest", user)

	// Get the ratio of damage over max damage
	var/spark_chance = (motivator.total_dam / motivator.max_dam + arms.total_damage / arms.max_damage) \
		/* Multiply by the spark chance */\
		* arms.spark_chance_ratio \
		/* Then add the contribution from EMP damage. */\
		+ emp_damage

	// You may attack the target with your exosuit FIST if you're malfunctioning.
	var/failed = FALSE
	if(prob(spark_chance))
		to_chat(user, SPAN_WARNING("Your exosuit's manipulators spark as you attempt to control them!"))
		spark(src, 3, GLOB.alldirs)
		failed = TRUE

	if(!failed)
		if(selected_system)
			if(selected_system == A)
				selected_system.attack_self(user)
				setClickCooldown(5)
				return

			// Mounted non-exosuit systems have some hacky loc juggling
			// to make sure that they work.
			var/system_moved = FALSE
			var/obj/item/temp_system
			var/obj/item/mecha_equipment/ME
			if(istype(selected_system, /obj/item/mecha_equipment))
				ME = selected_system
				temp_system = ME.get_effective_obj()
				if(temp_system in ME)
					system_moved = 1
					temp_system.forceMove(src)
			else
				temp_system = selected_system

			// Slip up and attack yourself maybe.
			failed = FALSE
			if(emp_damage>EMP_MOVE_DISRUPT && prob(10))
				failed = TRUE

			if(failed)
				var/list/other_atoms = orange(1, A)
				A = null
				while(LAZYLEN(other_atoms))
					var/atom/picked = pick_n_take(other_atoms)
					if(istype(picked) && picked.simulated)
						A = picked
						break
				if(!A)
					A = src
				adj = A.Adjacent(src)

			var/resolved

			if(adj) resolved = temp_system.resolve_attackby(A, src, params)
			if(!resolved && A && temp_system)
				var/mob/ruser = src
				if(!system_moved) //It's more useful to pass along clicker pilot when logic is fully mechside
					ruser = user
				var/obj/item/gun/mounted_gun
				if(system_moved && istype(temp_system, /obj/item/gun))
					mounted_gun = temp_system
					mounted_gun.accuracy_user_override = user
				temp_system.afterattack(A,ruser,adj,params)
				if(mounted_gun)
					mounted_gun.accuracy_user_override = null
			if(system_moved) //We are using a proxy system that may not have logging like mech equipment does
				log_admin("used [temp_system] targetting [A]", user, src.loc)
			//Mech equipment subtypes can add further click delays
			var/extra_delay = 0
			if(ME != null)
				ME = selected_system
				extra_delay = ME.equipment_delay
			setClickCooldown(arms ? arms.action_delay + extra_delay : 15 + extra_delay)
			if(system_moved)
				temp_system.forceMove(selected_system)
			return

	if(A == src)
		setClickCooldown(5)
		return attack_self(user)
	else if(istype(A, /obj/structure/inflatable/door) && a_intent == I_HELP) //allow mech to open inflatables
		var/obj/structure/inflatable/door/D = A
		D.TryToSwitchState(user)
		return
	else if(adj)
		var/melee_damage = arms.melee_damage
		var/attack_delay = arms.action_delay
		SEND_SIGNAL(user, COMSIG_MECH_MELEE_ATTACK, src, &melee_damage, &attack_delay)
		setClickCooldown(max(1, attack_delay))
		playsound(src.loc, arms.punch_sound, 45 + 25 * (melee_damage / 50), -1 )
		if(ismob(A))
			var/mob/target = A
			user.attack_log += "\[[time_stamp()]\]<span class='warning'> Attacked [target.name] ([target.ckey]) with [arms] (INTENT: [uppertext(user.a_intent)]) (DAMTYE: [uppertext(arms.damagetype)])</span>"
			src.attack_log += "\[[time_stamp()]\]<span class='warning'> [user] ([user.ckey]) attacked [target.name] ([target.ckey]) with [arms] (INTENT: [uppertext(user.a_intent)]) (DAMTYE: [uppertext(arms.damagetype)])</span>"
			target.attack_log += "\[[time_stamp()]\]<font color='orange'> Attacked by [user.name] ([user.ckey]) with [arms] (INTENT: [uppertext(user.a_intent)]) (DAMTYE: [uppertext(arms.damagetype)])</font>"
			msg_admin_attack("[key_name(user, highlight_special = 1)] attacked [key_name(target, highlight_special = 1)] with [arms] (INTENT: [uppertext(user.a_intent)]) (DAMTYE: [uppertext(arms.damagetype)]) (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[user.x];Y=[user.y];Z=[user.z]'>JMP</a>)",ckey=key_name(user),ckey_target=key_name(target) )
		return A.attack_generic(src, max(0, melee_damage), "attacked")
	return

/mob/living/heavy_vehicle/setClickCooldown(var/timeout)
	var/old_next_move = next_move
	next_move = max(world.time + timeout, next_move)
	for(var/hardpoint in hardpoint_hud_elements)
		var/atom/movable/screen/mecha/hardpoint/H = hardpoint_hud_elements[hardpoint]
		if(H)
			H.color = "#FF0000"
	if(next_move > old_next_move) // TIMER_OVERRIDE would not work here, because the smaller delays tend to be called after the longer ones
		addtimer(CALLBACK(src, PROC_REF(reset_hardpoint_color)), timeout)

/mob/living/heavy_vehicle/proc/reset_hardpoint_color()
	for(var/hardpoint in hardpoint_hud_elements)
		var/atom/movable/screen/mecha/hardpoint/H = hardpoint_hud_elements[hardpoint]
		if(H)
			H.color = null

/mob/living/heavy_vehicle/proc/set_hardpoint(var/hardpoint_tag)
	clear_selected_hardpoint()
	if(hardpoints[hardpoint_tag])
		// Set the new system.
		selected_system = hardpoints[hardpoint_tag]
		selected_hardpoint = hardpoint_tag
		return 1 // The element calling this proc will set its own icon.
	return 0

/mob/living/heavy_vehicle/proc/clear_selected_hardpoint()

	if(selected_hardpoint)
		for(var/hardpoint in hardpoints)
			if(hardpoint != selected_hardpoint)
				continue
			var/atom/movable/screen/mecha/hardpoint/H = hardpoint_hud_elements[hardpoint]
			if(istype(H))
				H.icon_state = "hardpoint"
				break
		selected_system = null
	selected_hardpoint = null

/mob/living/heavy_vehicle/proc/enter(var/mob/user, var/instant = FALSE)
	if(!user || user.incapacitated())
		return
	if(!user.Adjacent(src))
		return
	if(hatch_locked)
		to_chat(user, SPAN_WARNING("The [body.hatch_descriptor] is locked."))
		return
	if(hatch_closed)
		to_chat(user, SPAN_WARNING("The [body.hatch_descriptor] is closed."))
		return
	if(LAZYLEN(pilots) >= LAZYLEN(body.pilot_positions))
		to_chat(user, SPAN_WARNING("\The [src] is occupied."))
		return
	if(!instant)
		to_chat(user, SPAN_NOTICE("You start climbing into \the [src]..."))
		if(!do_after(user, entry_speed))
			return
	if(!user || user.incapacitated())
		return
	if(hatch_locked)
		to_chat(user, SPAN_WARNING("The [body.hatch_descriptor] is locked."))
		return
	if(hatch_closed)
		to_chat(user, SPAN_WARNING("The [body.hatch_descriptor] is closed."))
		return
	if(LAZYLEN(pilots) >= LAZYLEN(body.pilot_positions))
		to_chat(user, SPAN_WARNING("\The [src] is occupied."))
		return
	to_chat(user, SPAN_NOTICE("You climb into \the [src]."))
	user.forceMove(src)
	LAZYDISTINCTADD(pilots, user)
	add_verb(user, /mob/proc/toggle_exosuit_camera)
	add_verb(user, /mob/proc/change_exosuit_camera_network)
	RegisterSignal(user, COMSIG_MOB_FACEDIR, PROC_REF(handle_user_turn))
	RegisterSignal(user, COMSIG_INPUT_KEY_QUICK_EQUIP, PROC_REF(strafe_left))
	RegisterSignal(user, COMSIG_INPUT_KEY_DROP, PROC_REF(strafe_right))
	playsound(src, 'sound/machines/windowdoor.ogg', 50, 1)
	if(user.client) user.client.screen |= hud_elements
	LAZYDISTINCTADD(user.additional_vision_handlers, src)
	update_icon()
	GLOB.move_manager.stop_looping(src) // stop it from auto moving when the pilot gets in
	return TRUE

/mob/living/heavy_vehicle/proc/eject(var/mob/user, var/silent)
	if(!user || !(user in src.contents))
		return
	var/obj/structure/supply_pod/personnel/pod = loc
	if(istype(pod) && pod.pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("The pod must touch down before you can leave."))
		return
	if(remote)
		usr.body_return()
	if(hatch_closed)
		if(hatch_locked)
			if(!silent) to_chat(user, SPAN_WARNING("The [body.hatch_descriptor] is locked."))
			return
		if(!hud_open.toggled(FALSE))
			return
		if(!silent)
			to_chat(user, SPAN_NOTICE("You open the hatch and climb out of \the [src]."))
	else
		if(!silent)
			to_chat(user, SPAN_NOTICE("You climb out of \the [src]."))

	if(istype(pod) && !pod.eject_person(src))
		return
	user.forceMove(get_turf(src))
	remove_pilot(user)

/** Detach cockpit controls and HUD when a pilot leaves, including through admin teleportation. */
/mob/living/heavy_vehicle/proc/remove_pilot(mob/user)
	LAZYREMOVE(user.additional_vision_handlers, src)
	if(user.client)
		user.client.screen -= hud_elements
		user.client.set_eye(user)
	if(user in pilots)
		set_intent(I_HURT)
		remove_verb(user, /mob/proc/toggle_exosuit_camera)
		remove_verb(user, /mob/proc/change_exosuit_camera_network)
		LAZYREMOVE(pilots, user)
		UnregisterSignal(user, COMSIG_MOB_FACEDIR)
		UnregisterSignal(user, COMSIG_INPUT_KEY_QUICK_EQUIP)
		UnregisterSignal(user, COMSIG_INPUT_KEY_DROP)
		UNSETEMPTY(pilots)

/mob/proc/change_exosuit_camera_network()
	set name = "Change Exosuit Camera Network"
	set category = "Exosuit Interface"

	var/mob/living/heavy_vehicle/exosuit = loc
	if(!istype(exosuit) || !(src in exosuit.pilots))
		remove_verb(src, /mob/proc/change_exosuit_camera_network)
		return

	var/obj/structure/machinery/camera/mech_camera = exosuit.camera
	if(!mech_camera)
		to_chat(src, SPAN_WARNING("\The [exosuit] has no camera."))
		return

	var/datum/mind/controller_mind = old_mob ? old_mob.mind : mind
	var/list/available_networks = list(
		NETWORK_COMMAND,
		NETWORK_ENGINEERING,
		NETWORK_MEDICAL,
		NETWORK_MINE,
		NETWORK_RESEARCH,
		NETWORK_SECURITY,
		NETWORK_SUPPLY,
		NETWORK_SERVICE,
		NETWORK_EXPEDITION,
		NETWORK_NEWS
	)
	if(player_is_antag(controller_mind))
		available_networks += NETWORK_MECHS

	var/default_network = mech_camera.network[1]
	if(!(default_network in available_networks))
		default_network = null

	var/chosen_network = tgui_input_list(src, "Select a camera network for \the [exosuit].", "Exosuit Camera Network", available_networks, default_network)
	if(!chosen_network || !(chosen_network in available_networks))
		return
	if(chosen_network == NETWORK_MECHS && !player_is_antag(controller_mind))
		return
	if(QDELETED(exosuit) || loc != exosuit || !(src in exosuit.pilots) || QDELETED(mech_camera) || exosuit.camera != mech_camera)
		return

	if(length(mech_camera.network) == 1 && mech_camera.network[1] == chosen_network)
		to_chat(src, SPAN_NOTICE("\The [exosuit]'s camera is already connected to [chosen_network]."))
		return

	var/list/old_networks = mech_camera.network.Copy()
	for(var/old_network in old_networks)
		if(old_network != chosen_network)
			mech_camera.remove_network(old_network)
	mech_camera.add_network(chosen_network)
	to_chat(src, SPAN_NOTICE("\The [exosuit]'s camera network is now [chosen_network]."))

/mob/proc/toggle_exosuit_camera()
	set name = "Exosuit Camera - Toggle On/Off"
	set category = "Exosuit Interface"

	var/mob/living/heavy_vehicle/exosuit = loc
	if(!istype(exosuit) || !(src in exosuit.pilots))
		remove_verb(src, /mob/proc/toggle_exosuit_camera)
		return

	if(!exosuit.camera)
		to_chat(src, SPAN_WARNING("\The [exosuit] has no camera."))
		return

	exosuit.camera_enabled = !exosuit.camera_enabled
	var/camera_functional = exosuit.head?.camera && exosuit.head.camera.is_functional()
	exosuit.camera.set_status(exosuit.camera_enabled && camera_functional)

	if(exosuit.camera_enabled)
		if(exosuit.camera.status)
			to_chat(src, SPAN_NOTICE("\The [exosuit]'s camera is now active."))
		else
			to_chat(src, SPAN_WARNING("\The [exosuit]'s camera cannot be activated due to hardware damage."))
	else
		to_chat(src, SPAN_NOTICE("\The [exosuit]'s camera is now inactive."))

/mob/living/heavy_vehicle/proc/handle_user_turn(var/mob/living/user, var/direction)
	SIGNAL_HANDLER
	INVOKE_ASYNC(src, TYPE_PROC_REF(/atom, relaymove), user, direction, TRUE)

/mob/living/heavy_vehicle/proc/strafe_left(var/mob/user, var/cancelled)
	SIGNAL_HANDLER
	// Stop the pilot from attempting to drop the item in their hands, we're replacing it with a strafe input.
	*cancelled = TRUE
	strafe_move(user, angle2dir(dir2angle(dir) + 90))

/mob/living/heavy_vehicle/proc/strafe_right(var/mob/user, var/cancelled)
	SIGNAL_HANDLER
	// Stop the pilot from attempting to drop the item in their hands, we're replacing it with a strafe input.
	*cancelled = TRUE
	strafe_move(user, angle2dir(dir2angle(dir) + 270))

/mob/living/heavy_vehicle/relaymove(mob/living/user, direction, var/turn_only = FALSE)
	. = ..()
	if(istype(loc, /obj/structure/supply_pod/personnel))
		if(!turn_only && user?.loc == src && (user in pilots) && !user.incapacitated() && !user.restrained())
			var/obj/structure/supply_pod/personnel/pod = loc
			pod.relaymove(src, direction)
		return

	if(fallen_over)
		INVOKE_ASYNC(src, PROC_REF(try_stand_up), user)
		return

	var/delay_modifier = 0
	SEND_SIGNAL(user, COMSIG_MECH_MOVE_WASD, &direction, &delay_modifier)

	if(hallucination >= EMP_MOVE_DISRUPT && prob(30))
		direction = pick(GLOB.cardinals)

	// Face commands specify an absolute direction, even when the pilot presses north or south.
	if(turn_only)
		if(direction != dir)
			rotate_by_angle(user, direction, delay_modifier)
		return

	// Convert keyboard inputs to Battletech-style controls.
	switch (direction)
		if (NORTH) // "Throttle Forwards"
			throttle_move(user, dir, FALSE, delay_modifier)
		if (SOUTH) // "Throttle Reverse"
			throttle_move(user, angle2dir(dir2angle(dir) + 180), TRUE, delay_modifier)
		if (EAST) // "Turn Right"
			rotate_by_angle(user, angle2dir(dir2angle(dir) + 90), delay_modifier)
		if (WEST) // "Turn Left"
			rotate_by_angle(user, angle2dir(dir2angle(dir) + 270), delay_modifier)

/mob/living/heavy_vehicle/proc/throttle_move(mob/living/user, direction, reverse, delay_modifier)
	if (!legs || !can_move(user, delay_modifier))
		return

	// Get the tile in the direction.
	var/turf/target_loc = get_step(src, direction)
	if(!legs.can_move_on(loc, target_loc))
		return

	if (reverse)
		next_mecha_move += legs.reverse_delay * (user?.m_intent == M_WALK ? 2 : 1)

	perform_move(user, target_loc, direction)

/mob/living/heavy_vehicle/proc/strafe_move(mob/user, direction)
	if (!legs)
		return

	if(fallen_over)
		INVOKE_ASYNC(src, PROC_REF(try_stand_up), user)
		return

	var/delay_modifier = 0
	SEND_SIGNAL(user, COMSIG_MECH_MOVE_STRAFE, &direction, &delay_modifier)

	if (!can_strafe(user, delay_modifier))
		return

	// Get the tile in the direction.
	var/turf/target_loc = get_step(src, direction)
	if(!legs.can_move_on(loc, target_loc))
		return

	perform_move(user, target_loc, direction)

/mob/living/heavy_vehicle/proc/should_ram_on_move(mob/living/user)
	if(!user || user.m_intent != M_RUN)
		return FALSE
	if(user.a_intent == I_HURT)
		return TRUE
	var/has_control_skill = FALSE
	var/force_ram = FALSE
	SEND_SIGNAL(user, COMSIG_MECH_CHECK_RAM, src, &has_control_skill, &force_ram)
	return !has_control_skill || force_ram

/mob/living/heavy_vehicle/proc/perform_move(mob/living/user, turf/target_loc, direction)
	if(incorporeal_move)
		if(legs.mech_step_sound)
			playsound(src.loc, legs.mech_step_sound, 40, 1)
		use_cell_power(legs.power_use * CELLRATE)
		user.client.Process_Incorpmove(direction, src)
		return

	running_on_move = should_ram_on_move(user)
	rammed_on_move = FALSE
	trample_on_move = (user?.m_intent == M_RUN && user?.a_intent == I_HURT)
	try
		Move(target_loc, direction, 0, FALSE)
	catch(var/exception/error)
		running_on_move = FALSE
		rammed_on_move = FALSE
		trample_on_move = FALSE
		log_exception(error)
	var/did_ram = rammed_on_move
	running_on_move = FALSE
	rammed_on_move = FALSE
	trample_on_move = FALSE

	if(did_ram && !fallen_over && legs?.can_fall_over && user)
		var/fall_chance = 25
		SEND_SIGNAL(user, COMSIG_MECH_RAM_FALL_CHECK, src, &fall_chance)
		if(fall_chance > 0 && prob(fall_chance))
			fall_over(user)

/mob/living/heavy_vehicle/proc/fall_over(mob/living/user)
	if(fallen_over || !legs || !legs.can_fall_over)
		return
	fallen_over = TRUE
	var/matrix/fall_matrix = matrix()
	fall_matrix.Turn(pick(-90, 90))
	animate(src, transform = fall_matrix, time = 2)
	playsound(src.loc, 'sound/weapons/heavysmash.ogg', 100, TRUE, extrarange = MEDIUM_RANGE_SOUND_EXTRARANGE)
	playsound(src.loc, 'sound/effects/bang.ogg', 100, TRUE, extrarange = MEDIUM_RANGE_SOUND_EXTRARANGE)
	visible_message(SPAN_DANGER("\The [src] loses its balance and crashes to the floor!"))

	apply_damage(rand(15, 25), DAMAGE_BRUTE, pick(BP_CHEST, BP_L_LEG, BP_R_LEG, BP_HEAD))

	for(var/mob/living/pilot in pilots)
		pilot.apply_damage(rand(12, 20), DAMAGE_BRUTE, BP_HEAD, used_weapon = "cockpit impact")
		to_chat(pilot, SPAN_DANGER("You smash your head against the inside of \the [src]'s cockpit as it crashes down!"))

/mob/living/heavy_vehicle/proc/try_stand_up(mob/living/user)
	if(!fallen_over || standing_up || !user || user.incapacitated() || incapacitated() || lockdown)
		return FALSE

	standing_up = TRUE
	to_chat(user, SPAN_NOTICE("You begin righting \the [src]..."))
	visible_message(SPAN_NOTICE("\The [src]'s actuators whine as it tries to push itself back up."))
	if(do_after(user, 3 SECONDS, src, DO_DEFAULT | DO_USER_UNIQUE_ACT | DO_TARGET_UNIQUE_ACT))
		fallen_over = FALSE
		animate(src, transform = matrix(), time = 3)
		playsound(src.loc, 'sound/mecha/hydraulic.ogg', 60, TRUE)
		visible_message(SPAN_NOTICE("\The [src] lurches back onto its feet!"))
	standing_up = FALSE
	return !fallen_over

/mob/living/heavy_vehicle/proc/rotate_by_angle(mob/living/user, direction, delay_modifier)
	if (!legs || !can_turn(user, delay_modifier))
		return

	use_cell_power(legs.power_use * CELLRATE)
	if(legs && legs.mech_turn_sound)
		playsound(src.loc,legs.mech_turn_sound,40,1)

	set_dir(direction)
	for(var/mob/pilot in pilots)
		pilot.set_dir(direction)
	if(istype(hardpoints[HARDPOINT_BACK], /obj/item/mecha_equipment/shield))
		var/obj/item/mecha_equipment/shield/S = hardpoints[HARDPOINT_BACK]
		if(S.aura)
			S.aura.dir = direction
			if(S.aura.dir == NORTH)
				S.aura.layer = MOB_LAYER
			else
				S.aura.layer = ABOVE_HUMAN_LAYER
	update_icon()
	Move(src.loc, direction, 0, TRUE)

/mob/living/heavy_vehicle/Move(atom/newloc, direct, glide_size_override = 0, update_dir = TRUE)
	// Contained exosuits must use their carrier's exit controls, including when strafing.
	if(istype(loc, /obj/structure/supply_pod/personnel))
		return FALSE
	// They shouldn't get to this proc without legs in the first place, but its okay to guard here.
	if (!legs || !legs.motivator)
		return
	if(running_on_move && isturf(loc) && isturf(newloc) && loc != newloc)
		ram_obstacles(newloc)
	trample_retry = FALSE
	. = ..()
	if(!. && trample_retry && loc != newloc)
		// Retry normal movement after the collision made the target passable.
		trample_retry = FALSE
		. = ..()
	trample_retry = FALSE
	set_glide_size(DELAY_TO_GLIDE_SIZE(next_mecha_move - world.time))
	if(. && !istype(loc, /turf/space))
		if(legs.mech_step_sound)
			playsound(src.loc, legs.mech_step_sound, 40, TRUE)
		use_cell_power(legs.power_use * CELLRATE)
	update_icon()

	// Handling for leg damage feedback on movement.
	var/obj/item/robot_parts/robot_component/actuator/motivator = legs.motivator

	// Get the ratio of damage over max damage.
	var/spark_chance = (motivator.total_dam / motivator.max_dam + legs.total_damage / legs.max_damage) \
		/* Then multiply by the spark chance. */\
		* legs.spark_chance_ratio \
		/* And finally add the contribution from EMP damage. */\
		+ emp_damage

	if(prob(spark_chance))
		for (var/mob/pilot in pilots)
			to_chat(pilot, SPAN_WARNING("Your exosuit's legs spark as you attempt to control them!"))
		spark(src, 3, GLOB.alldirs)

/mob/living/heavy_vehicle/proc/update_propulsion_pass_flags()
	pass_flags &= ~(PASSTABLE | PASSRAILING)
	if(legs)
		pass_flags |= legs.obstacle_pass_flags

/mob/living/heavy_vehicle/proc/get_ram_damage()
	return legs.trample_damage

/// Running damages low obstacles before attempting to cross them.
/mob/living/heavy_vehicle/proc/ram_obstacles(turf/destination)
	if(destination.density)
		return
	var/list/obstacles = loc.contents | destination.contents
	for(var/obj/structure/obstacle in obstacles)
		if(!obstacle.density)
			continue
		if(!istype(obstacle, /obj/structure/table) && !istype(obstacle, /obj/structure/railing) && !istype(obstacle, /obj/structure/platform) && !istype(obstacle, /obj/structure/stairs_railing) && !istype(obstacle, /obj/structure/rod_railing) && !istype(obstacle, /obj/structure/road_barrier))
			continue
		// Test the physical barrier without our step-over flags, respecting directional borders.
		var/saved_pass_flags = pass_flags
		pass_flags &= ~(PASSTABLE | PASSRAILING)
		var/blocked = obstacle.loc == loc ? !obstacle.CheckExit(src, destination) : !obstacle.CanPass(src, loc, 1)
		pass_flags = saved_pass_flags
		if(blocked)
			ram_atom(obstacle)

/mob/living/heavy_vehicle/proc/ram_atom(atom/target)
	if(istype(target, /obj/structure/window/full/reinforced/indestructible) || istype(target, /obj/structure/window/full/reinforced/polarized/indestructible))
		return FALSE

	var/ram_damage = get_ram_damage()
	var/target_name = "\the [target]"
	var/damaged = FALSE

	if(istype(target, /obj/structure/table))
		damaged = target.attack_generic(src, ram_damage, "rams", environment_smash = TRUE)
	else if(istype(target, /obj/structure/window))
		var/obj/structure/window/W = target
		damaged = W.add_damage(W.reinf ? ram_damage * 0.5 : ram_damage, damage_type = DAMAGE_BRUTE)
		if(damaged)
			visible_message(SPAN_DANGER("\The [src] crashes into [target_name]!"))
	else if(target.add_damage(ram_damage, damage_type = DAMAGE_BRUTE))
		damaged = TRUE
		visible_message(SPAN_DANGER("\The [src] crashes into [target_name]!"))

	if(damaged)
		rammed_on_move = TRUE
		playsound(src.loc, 'sound/weapons/heavysmash.ogg', 100, TRUE, extrarange = MEDIUM_RANGE_SOUND_EXTRARANGE)
		return TRUE
	return FALSE

/mob/living/heavy_vehicle/Collide(atom/bumped_atom)
	if(isliving(bumped_atom))
		if(!trample_on_move)
			return ..()

		var/mob/living/target_mob = bumped_atom
		if(target_mob.mob_size > max_trample_size)
			return ..()

		var/was_lying = target_mob.lying
		target_mob.apply_effect(2, WEAKEN)
		if(target_mob.lying)
			if(!was_lying)
				visible_message(SPAN_DANGER("\The [src] knocks \the [target_mob] over!"))
				trample_retry = TRUE
			// Leave them here; entering their tile applies the existing trample damage.
			return
		return ..()

	if(running_on_move && (istype(bumped_atom, /turf/simulated/wall) || istype(bumped_atom, /obj/structure) || istype(bumped_atom, /obj/item/modular_computer/console)))
		if(ram_atom(bumped_atom))
			if(QDELETED(bumped_atom) || !bumped_atom.density)
				trample_retry = TRUE
			return
	return ..()

/mob/living/heavy_vehicle/can_move_mob(mob/living/swapped, swapping = FALSE, passive = FALSE)
	if(swapping)
		return FALSE
	return ..()

/mob/living/heavy_vehicle/Post_Incorpmove()
	if(istype(hardpoints[HARDPOINT_BACK], /obj/item/mecha_equipment/phazon))
		var/obj/item/mecha_equipment/phazon/PZ = hardpoints[HARDPOINT_BACK]
		use_cell_power(PZ.active_power_use * CELLRATE)
	return ..()

/mob/living/heavy_vehicle/attackby(obj/item/attacking_item, mob/user)
	if(user.a_intent != I_HURT && istype(attacking_item, /obj/item/mecha_equipment))
		if(hardpoints_locked)
			to_chat(user, SPAN_WARNING("Hardpoint system access is disabled."))
			return

		var/list/free_hardpoints = list()
		for(var/hardpoint in hardpoints)
			if(can_install_system(attacking_item, hardpoint))
				free_hardpoints += hardpoint
		if(!length(free_hardpoints))
			to_chat(user, SPAN_WARNING("\The [src] has no free hardpoint compatible with \the [attacking_item]."))
			return

		var/to_place = tgui_input_list(user, "Where would you like to install it?", "Install Hardpoint", free_hardpoints)
		if(!to_place || !CanInteract(user, GLOB.physical_state) || user.get_active_hand() != attacking_item)
			return
		if(!install_system(attacking_item, to_place, user))
			to_chat(user, SPAN_WARNING("\The [attacking_item] could not be installed in that hardpoint."))
		return

	else
		if(user.a_intent != I_HURT)
			if(istype(attacking_item, /obj/item/remote_mecha))
				if(length(pilots))
					to_chat(user, SPAN_WARNING("You can't apply this upgrade while \the [src] has occupants!"))
					return
				if(!maintenance_protocols)
					to_chat(user, SPAN_WARNING("You are unable to apply this upgrade while \the [src]'s maintenance protocols are not active."))
					return
				user.visible_message(SPAN_NOTICE("\The [user] begins installing \the [attacking_item] into \the [src]..."), SPAN_NOTICE("You begin installing the [attacking_item] into \the [src]..."))
				if(do_after(user, 30, src))
					if(length(pilots))
						to_chat(user, SPAN_WARNING("You can't apply this upgrade while \the [src] has occupants!"))
						return
					if(!maintenance_protocols)
						to_chat(user, SPAN_WARNING("You are unable to apply this upgrade while \the [src]'s maintenance protocols are not active."))
						return
					var/obj/item/remote_mecha/RM = attacking_item
					user.visible_message(SPAN_NOTICE("\The [user] installs \the [attacking_item] into \the [src]."), SPAN_NOTICE("You install the [attacking_item] into \the [src]."))
					remote_network = RM.mech_remote_network
					does_hardpoint_lock = RM.hardpoint_lock
					dummy_type = RM.dummy_path
					remote_type = RM.type
					become_remote()
					qdel(attacking_item)
				return
			else if(attacking_item.tool_behaviour == TOOL_MULTITOOL)
				if(hardpoints_locked)
					to_chat(user, SPAN_WARNING("Hardpoint system access is disabled."))
					return

				var/list/parts = list()
				for(var/hardpoint in hardpoints)
					if(hardpoints[hardpoint])
						parts += hardpoint

				if(!length(parts))
					to_chat(user, SPAN_WARNING("\The [src] has no hardpoint systems to remove."))
					return

				var/to_remove = tgui_input_list(user, "Which component would you like to remove?", "Remove Component", parts)
				if(!to_remove || !CanInteract(user, GLOB.physical_state) || user.get_active_hand() != attacking_item)
					return
				if(!remove_system_interact(to_remove, user))
					to_chat(user, SPAN_WARNING("You could not remove the system from \the [src]'s [to_remove]."))
				return

			else if(attacking_item.tool_behaviour == TOOL_WRENCH)
				if(!remote && length(pilots))
					to_chat(user, SPAN_WARNING("You can't disassemble \the [src] while it has a pilot!"))
					return
				if(!maintenance_protocols)
					to_chat(user, SPAN_WARNING("The securing bolts are not visible while maintenance protocols are disabled."))
					return
				user.visible_message(SPAN_NOTICE("\The [user] starts dismantling \the [src]..."), SPAN_NOTICE("You start disassembling \the [src]..."))
				if(do_after(user, 30, src))
					if(!remote && length(pilots))
						to_chat(user, SPAN_WARNING("You can't disassemble \the [src] while it has a pilot!"))
						return
					if(!maintenance_protocols)
						to_chat(user, SPAN_WARNING("The securing bolts are not visible while maintenance protocols are disabled."))
						return
					user.visible_message(SPAN_NOTICE("\The [user] dismantles \the [src]."), SPAN_NOTICE("You disassemble \the [src]."))
					if(remote)
						for(var/mob/pilot in pilots)
							if(pilot.client)
								pilot.body_return()
							hatch_locked = FALSE
							eject(pilot, TRUE)
							qdel(pilot)
							new remote_type(get_turf(src))
					dismantle()
				return
			else if(attacking_item.tool_behaviour == TOOL_WELDER)
				if(!getBruteLoss())
					return
				var/list/damaged_parts = list()
				for(var/obj/item/mech_component/MC in list(arms, legs, body, head))
					if(MC && MC.brute_damage)
						damaged_parts += MC
				var/obj/item/mech_component/to_fix = tgui_input_list(user, "Which component would you like to fix?", "Fix Component", damaged_parts)
				if(CanInteract(user, GLOB.physical_state) && !QDELETED(to_fix) && (to_fix in src) && to_fix.brute_damage)
					to_fix.repair_brute_generic(attacking_item, user)
				return
			else if(attacking_item.tool_behaviour == TOOL_CABLECOIL)
				if(!getFireLoss())
					return
				var/list/damaged_parts = list()
				for(var/obj/item/mech_component/MC in list(arms, legs, body, head))
					if(MC && MC.burn_damage)
						damaged_parts += MC
				var/obj/item/mech_component/to_fix = tgui_input_list(user, "Which component would you like to fix?", "Fix Component", damaged_parts)
				if(CanInteract(user, GLOB.physical_state) && !QDELETED(to_fix) && (to_fix in src) && to_fix.burn_damage)
					to_fix.repair_burn_generic(attacking_item, user)
				return
			else if(attacking_item.tool_behaviour == TOOL_CROWBAR)
				if(!maintenance_protocols)
					to_chat(user, SPAN_WARNING("The cell compartment remains locked while maintenance protocols are disabled."))
					return
				if(!body || !body.cell)
					to_chat(user, SPAN_WARNING("There is no cell here for you to remove!"))
					return
				var/delay = 10
				if(!do_after(user, delay) || !maintenance_protocols || !body || !body.cell)
					return

				user.put_in_hands(body.cell)
				to_chat(user, SPAN_NOTICE("You remove \the [body.cell] from \the [src]."))
				attacking_item.play_tool_sound(get_turf(src), 50)
				visible_message(SPAN_NOTICE("\The [user] pries out \the [body.cell] using the \the [attacking_item]."))
				power = MECH_POWER_OFF
				update_emp_protection()
				hud_power_control.update_icon()
				UnregisterSignal(body.cell, COMSIG_CELL_CHARGE)
				body.cell = null
				return
			else if(istype(attacking_item, /obj/item/cell))
				if(!istype(attacking_item, /obj/item/cell/mecha))
					to_chat(user, SPAN_WARNING("You can only use power cores in \the [src]!"))
					return
				if(!maintenance_protocols)
					to_chat(user, SPAN_WARNING("The cell compartment remains locked while maintenance protocols are disabled."))
					return
				if(!body || body.cell)
					to_chat(user, SPAN_WARNING("There is already a cell in there!"))
					return

				if(user.unEquip(attacking_item))
					attacking_item.forceMove(body)
					body.cell = attacking_item
					RegisterSignal(body.cell, COMSIG_CELL_CHARGE, PROC_REF(handle_cell_charge))
					playsound(user.loc, 'sound/items/Screwdriver.ogg', 50, 1)
					user.visible_message(SPAN_NOTICE("\The [user] installs \the [body.cell] into \the [src]."), SPAN_NOTICE("You install \the [body.cell] into \the [src]."))
				return
			else if(istype(attacking_item, /obj/item/robotanalyzer))
				var/obj/item/robotanalyzer/analyzer_item = attacking_item
				if(istype(analyzer_item, /obj/item/robotanalyzer/augment/tesla))
					var/obj/item/robotanalyzer/augment/tesla/tesla_analyzer = analyzer_item
					if(!tesla_analyzer.has_tesla_power(user))
						return
				var/datum/component/robotics_analyzer/analyzer = analyzer_item.GetComponent(analyzer_item.analyzer_component_type)
				if(analyzer)
					analyzer.attack_mech(src, user)
				return

	return ..()

/mob/living/heavy_vehicle/attack_hand(var/mob/user)
	. = ..()
	// Try to attack on harm intent.
	if(user.a_intent == I_HURT)
		attack_generic(user)
		return

	// Otherwise try to toggle the hatch.
	if(!body) // Edge case for the mech SOMEHOW not having a body. Players shouldn't ever see this. A mech without a body should be in the process of exploding.
		to_chat(user, SPAN_WARNING("What hatch? There's nothing left to open. If you're seeing this, please submit a bug report to our github issue tracker and tell us how!"))
		return

	if(hatch_locked)
		to_chat(user, SPAN_WARNING("The [body.hatch_descriptor] is locked."))
		return

	if(!hatch_closed)
		// Drag the pilot out if possible.
		if(user.a_intent == I_GRAB)
			if(!LAZYLEN(pilots))
				to_chat(user, SPAN_WARNING("There is nobody inside \the [src]."))
				return

			var/mob/pilot = pick(pilots)
			user.visible_message(SPAN_DANGER("\The [user] is trying to pull \the [pilot] out of \the [src]!"))
			if(do_after(user, 30) && user.Adjacent(src) && (pilot in pilots) && !hatch_closed)
				user.visible_message(SPAN_DANGER("\The [user] drags \the [pilot] out of \the [src]!"))
				eject(pilot, silent=1)
			return
	else if (body.total_damage > 1 && prob((body.total_damage / body.max_damage) * body.ejection_fail_chance))
		to_chat(user, SPAN_WARNING("You pull the hatch release. The hatch bolts hiss and clang with a deafening screech, but the hatch fails to open!"))
		spark(src, 6, GLOB.alldirs)
		playsound(loc, 'sound/effects/metalhit.ogg', 75, 1)
		return

	hatch_closed = !hatch_closed
	playsound(loc, hatch_closed ? 'sound/effects/metal_close.ogg' : 'sound/effects/air_seal.ogg', 75, 1)
	to_chat(user, SPAN_NOTICE("You [hatch_closed ? "close" : "open"] the [body.hatch_descriptor]."))
	hud_open.update_icon()
	update_icon()
	return

/mob/living/heavy_vehicle/attack_generic(mob/user, damage, attack_message, environment_smash, armor_penetration, attack_flags, damage_type)
	if(!(user in pilots))
		. = ..()

		var/mob/living/carbon/human/H = user

		if(!istype(H))
			return

		var/datum/martial_art/attacker_style = H.primary_martial_art
		if(attacker_style && attacker_style.harm_act(H, src))
			return TRUE



/mob/living/heavy_vehicle/proc/attack_self(var/mob/user)
	return visible_message("\The [src] pokes itself.")

/mob/living/heavy_vehicle/get_inventory_slot(obj/item/I)
	for(var/h in hardpoints)
		if(hardpoints[h] == I)
			return h
	return 0

GLOBAL_DATUM_INIT(mech_state, /datum/ui_state/default, new())

/datum/ui_state/default/mech/can_use_topic(var/mob/living/heavy_vehicle/src_object, var/mob/user)
	if(istype(src_object))
		if(user in src_object.pilots)
			return ..()
	else return STATUS_CLOSE
	return ..()

/mob/living/heavy_vehicle/proc/rename(var/mob/user)
	if(user != src && !(user in pilots))
		return
	var/new_name = sanitize(input("Enter a new exosuit designation.", "Exosuit Name") as text|null, max_length = MAX_NAME_LEN)
	if(!new_name || new_name == name || (user != src && !(user in pilots)))
		return
	name = new_name
	if(camera)
		camera.c_tag = name
		invalidateCameraCache()
	to_chat(user, SPAN_NOTICE("You have redesignated this exosuit as \the [name]."))

/mob/living/heavy_vehicle/proc/trample(var/mob/living/H)
	if(!LAZYLEN(pilots))
		return
	if(!isliving(H))
		return
	if(src == H)
		return
	if(H.mob_size > max_trample_size)
		return

	if(legs?.trample_damage)
		if(ishuman(H))
			var/mob/living/carbon/human/D = H
			if(D.lying)
				D.attack_log += "\[[time_stamp()]\]<font color='orange'> Was trampled by [src]</font>"
				attack_log += "\[[time_stamp()]\] <span class='warning'>trampled [D.name] ([D.ckey]) with \the [src].</span>"
				msg_admin_attack("[src] trampled [key_name(D)] at (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[D.x];Y=[D.y];Z=[D.z]'>JMP</a>)" )
				src.visible_message(SPAN_DANGER("\The [src] runs over \the [D]!"))
				D.apply_damage(legs.trample_damage, DAMAGE_BRUTE)
				return TRUE

		else
			var/mob/living/L = H
			src.visible_message(SPAN_DANGER("\The [src] runs over \the [L]!"))
			if(isanimal(L))
				if(issmall(L) && (L.stat == DEAD))
					L.gib()
					return TRUE
			L.apply_damage(legs.trample_damage, DAMAGE_BRUTE)
			return TRUE

/mob/living/heavy_vehicle/proc/ToggleLockdown()
	lockdown = !lockdown
	if(lockdown)
		src.visible_message(SPAN_WARNING("\The [src] beeps loudly as its servos sieze up, and it enters lockdown mode!"))
	else
		src.visible_message(SPAN_WARNING("\The [src] hums with life as it is released from its lockdown mode!"))

/mob/living/heavy_vehicle/get_floating_chat_x_offset()
	return -offset_x // reverse the offset

/mob/living/heavy_vehicle/get_floating_chat_y_offset()
	return 20

/mob/living/heavy_vehicle/react_to_message(datum/say_message/msg)
	if(ismob(msg.speaker) && can_listen())
		addtimer(CALLBACK(src, PROC_REF(handle_hear_say), msg.speaker, msg.to_string()), 0.5 SECONDS)

// heavily commented so it doesn't look like one fat chunk of code, which it still does - Geeves
/mob/living/heavy_vehicle/proc/handle_hear_say(var/mob/speaker, var/text)
	var/found_text = findtext(text, name)
	if(!found_text && nickname)
		found_text = findtext(text, nickname)
	if(found_text)
		text = copytext(text, found_text) // I'm trimming the text each time so only information stated after eachother is valid

		// a quick way to figure out the remote control status of the mech
		if(findtext(text, "report diagnostics"))
			var/has_leader = FALSE
			if(leader)
				var/mob/resolved_leader = leader.resolve()
				if(!resolved_leader)
					say("Error, leader not found. Unassigning...")
					unassign_leader()
					return
				has_leader = TRUE
			say("Currently [has_leader ? "paired with [leader_name]" : "unpaired"].")
			if(following)
				var/mob/resolved_following = following.resolve()
				if(!resolved_following)
					say("Error, follow target not found. Unassigning...")
					unassign_following()
				else
					say("Currently following [resolved_following.name].")
			if(nickname)
				say("Nickname set to [nickname].")
			say("Maintenance protocols, [maintenance_protocols ? "active" : "disabled"].")
			return

		// Checking whether we have a leader or not
		if(!leader)
			if(findtext(text, "toggle maintenance protocols")) // Allow for engaging maintenance protocols if no pilot
				if(pilots)
					say("Unlinked toggling of maintenance protocols requires no active pilots.")
					return
				if(toggle_maintenance_protocols())
					say("Maintenance protocols toggled [maintenance_protocols ? "on" : "off"].")
				return
			if(!maintenance_protocols) // don't select a leader unless we have maintenance protocols set
				say("Maintenance protocols must be enabled to link.")
				return
			// If we have no leader, we listen to the keywords 'listen to'
			if(findtext(text, "listen to"))
				text = copytext(text, found_text)
				found_text = findtext(text, "me") // if they say listen to me, we listen to them
				if(found_text)
					assign_leader(speaker)
					say("New paired leader, [leader_name], confirmed and added to temporary biometric database.")
					return
				// check for humans and their IDs
				for(var/mob/living/carbon/human/H in view(world.view, src))
					var/obj/item/card/id/ID = H.GetIdCard(TRUE)
					if(ID?.registered_name) // we ID people based on their... ID
						if(findtext(text, ID.registered_name))
							assign_leader(H)
							say("New paired leader, [ID.registered_name], confirmed and added to temporary biometric database.")
							break
				return
		else
			var/mob/resolved_leader = leader.resolve()
			if(!resolved_leader)
				say("Error, leader not found. Unassigning...")
				unassign_leader()
				return
			if(speaker != resolved_leader && !(speaker in pilots))
				return

			found_text = findtext(text, "set nickname to")
			if(found_text)
				text = copytext(text, found_text + 15)
				text = prepare_nickname(text)
				if(lowertext(text) == "null")
					nickname = null
					say("Nickname removed.")
				else
					nickname = text
					say("Nickname set to [text].")
				return

			// simply toggle maintenance protocols
			if(findtext(text, "toggle maintenance protocols"))
				if(toggle_maintenance_protocols())
					say("Maintenance protocols toggled [maintenance_protocols ? "on" : "off"].")
				return

			// simply open or close the hatch
			if(findtext(text, "toggle hatch"))
				if(hatch_locked || force_locked)
					say("Hatch locked, cannot toggle status.")
					return
				if(toggle_hatch())
					say("Hatch [hatch_closed ? "closed" : "opened"].")
				return

			// simply toggle on or off the power
			if(findtext(text, "toggle power"))
				if(power == MECH_POWER_TRANSITION)
					say("Power transition in progress. Please wait.")
					return
				else if(power == MECH_POWER_OFF && !get_cell(TRUE))
					say("Insufficent power to power systems.")
					return
				if(toggle_power_remote())
					say("Systems [power == MECH_POWER_ON ? "online" : "offline"].")
				return

			// simply toggle the lock status
			if(findtext(text, "toggle lock"))
				if(!hatch_closed)
					say("Hatch lock cannot be toggled while the hatch is open.")
					return
				if(force_locked)
					say("Hatch lock forced on, cannot override.")
					return
				if(toggle_lock())
					say("Hatch [hatch_locked ? "locked" : "unlocked"].")
				return

			// unlink the leader to get a new one
			if(findtext(text, "unlink"))
				if(!maintenance_protocols) // Can't lock yourself out
					say("Maintenance protocols must be enabled to unlink.")
					return

				unassign_leader()
				say("Leader dropped, awaiting new leader.")
				return

			// stop following who you were assigned to follow
			if(findtext(text, "stop"))
				unassign_following()
				GLOB.move_manager.stop_looping(src)
				say("Holding position.")
				return

			// set a follow range for the mecha, one to three, at which point it stops approaching
			found_text = findtext(text, "follow range")
			if(found_text)
				text = copytext(text, found_text)
				var/list/follow_range = list("one", "two", "three")
				for(var/i = 1 to length(follow_range))
					if(findtext(text, follow_range[i]))
						say("Follow range set to [follow_range[i]] units.")
						follow_distance = i
						break
				return

			// set who it has to follow, broken into two steps to make it more versatile
			found_text = findtext(text, "follow")
			if(found_text)
				text = copytext(text, found_text)
				found_text = findtext(text, "me")
				if(found_text)
					assign_following(speaker)
					say("Following [speaker.name].")
					return
				for(var/mob/living/carbon/human/H in view(world.view, src))
					var/obj/item/card/id/ID = H.GetIdCard(TRUE)
					if(ID?.registered_name) // we ID people based on their... ID
						if(findtext(text, ID.registered_name))
							assign_following(H)
							say("Following [ID.registered_name].")
							break
				return

/mob/living/heavy_vehicle/proc/handle_cell_charge(var/obj/item/cell/cell, var/new_charge)
	SIGNAL_HANDLER

	handle_power_hud()
