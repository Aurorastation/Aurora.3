/mob/living/heavy_vehicle/proc/dismantle()
	playsound(src.loc, 'sound/items/Deconstruct.ogg', 50, 1)
	var/obj/structure/heavy_vehicle_frame/frame = new(get_turf(src))
	for(var/hardpoint in hardpoints)
		remove_system(hardpoint, force = 1)
	hardpoints.Cut()

	remove_arms(frame)
	remove_legs(frame)
	remove_body(frame)
	remove_head(frame)

	frame.is_wired = FRAME_WIRED_ADJUSTED
	frame.is_reinforced = FRAME_REINFORCED_WELDED
	frame.set_name = name
	frame.name = "frame of \the [frame.set_name]"
	frame.queue_icon_update()

	qdel(src)

/mob/living/heavy_vehicle/proc/remove_body_part(obj/item/mech_component/part, atom/dest)
	if(!part)
		return

	if(!dest)
		dest = get_turf(src)

	if(part == arms)
		remove_arms(dest)
	else if(part == legs)
		remove_legs(dest)
	else if(part == body)
		remove_body(dest)
	else if(part == head)
		remove_head(dest)

/mob/living/heavy_vehicle/proc/remove_arms(atom/dest)
	if(!arms)
		return

	var/obj/structure/heavy_vehicle_frame/frame = dest

	if(istype(frame))
		frame.arms = arms

	arms.forceMove(dest)
	arms = null

/mob/living/heavy_vehicle/proc/remove_legs(atom/dest)
	if(!legs)
		return

	var/obj/structure/heavy_vehicle_frame/frame = dest

	if(istype(frame))
		frame.legs = legs

	legs.forceMove(dest)
	legs = null
	update_propulsion_pass_flags()

/mob/living/heavy_vehicle/proc/remove_body(atom/dest)
	if(!body)
		return

	var/obj/structure/heavy_vehicle_frame/frame = dest
	if(istype(frame))
		frame.body = body

	if(body.cell)
		UnregisterSignal(body.cell, COMSIG_CELL_CHARGE)

	body.forceMove(dest)
	body = null

/mob/living/heavy_vehicle/proc/remove_head(atom/dest)
	if(!head)
		return

	var/obj/structure/heavy_vehicle_frame/frame = dest

	if(istype(frame))
		frame.head = head

	head.forceMove(dest)
	head = null

/mob/living/heavy_vehicle/proc/forget_module(var/module_to_forget)
	//Realistically a module disappearing without being uninstalled is wrong and a bug or adminbus
	var/target = null
	for(var/hardpoint in hardpoints)
		if(hardpoints[hardpoint]== module_to_forget)
			target = hardpoint
			break

	if(target)
		hardpoints[target] = null

	if(target == selected_hardpoint)
		clear_selected_hardpoint()

	UnregisterSignal(module_to_forget, COMSIG_QDELETING)

	var/atom/movable/screen/mecha/hardpoint/H = hardpoint_hud_elements[target]
	H.holding = null

	hud_elements -= module_to_forget
	refresh_hud()
	queue_icon_update()

	for(var/thing in pilots)
		var/mob/pilot = thing
		if(pilot && pilot.client)
			pilot.client.screen -= module_to_forget

/mob/living/heavy_vehicle/proc/can_install_system(obj/item/mecha_equipment/system, system_hardpoint)
	if(!istype(system) || QDELETED(system) || system.owner || hardpoints_locked)
		return FALSE
	if(!(system_hardpoint in hardpoints) || hardpoints[system_hardpoint])
		return FALSE
	if(system.restricted_hardpoints && !(system_hardpoint in system.restricted_hardpoints))
		return FALSE
	if(system.restricted_software)
		return head?.software && length(system.restricted_software & head.software.installed_software)
	return TRUE

/mob/living/heavy_vehicle/proc/install_system(obj/item/mecha_equipment/system, system_hardpoint, mob/user)
	if(!can_install_system(system, system_hardpoint))
		return FALSE

	if(user)
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] begins trying to install \the [system] into \the [visual_actor(src)]."))
		if(!do_after(user, 3 SECONDS, src) || user.get_active_hand() != system)
			return FALSE
		// The slot, lock or software may have changed during installation.
		if(!can_install_system(system, system_hardpoint) || !user.unEquip(system, target = src) || system.loc != src)
			return FALSE
	else if(system.loc != src)
		system.forceMove(src)

	system.installed(src)
	RegisterSignal(system, COMSIG_QDELETING, PROC_REF(forget_module))
	hardpoints[system_hardpoint] = system

	var/atom/movable/screen/mecha/hardpoint/H = hardpoint_hud_elements[system_hardpoint]
	H.holding = system

	system.screen_loc = H.screen_loc
	system.hud_layerise()

	hud_elements |= system
	refresh_hud()
	queue_icon_update()

	if(user)
		to_chat(user, SPAN_NOTICE("You install \the [system] in \the [src]'s [system_hardpoint]."))
		playsound(user.loc, 'sound/items/Screwdriver.ogg', 100, TRUE)
	return TRUE

/mob/living/heavy_vehicle/proc/remove_system_interact(system_hardpoint, mob/user, force)
	if((hardpoints_locked && !force) || !hardpoints[system_hardpoint])
		return FALSE

	var/obj/item/system = hardpoints[system_hardpoint]
	if(user)
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] begins trying to remove \the [system] from \the [visual_actor(src)]."))
		if(!do_after(user, 3 SECONDS, src) || hardpoints[system_hardpoint] != system)
			return FALSE

	if(!remove_system(system_hardpoint, force))
		return FALSE

	if(user)
		system.forceMove(get_turf(user))
		user.put_in_hands(system)
		to_chat(user, SPAN_NOTICE("You remove \the [system] from \the [src]'s [system_hardpoint]."))
		playsound(get_turf(user), 'sound/items/Screwdriver.ogg', 100, TRUE)
	return TRUE

/mob/living/heavy_vehicle/proc/remove_system(var/system_hardpoint, var/force)
	if((hardpoints_locked && !force) || !hardpoints[system_hardpoint])
		return 0

	var/obj/item/system = hardpoints[system_hardpoint]
	hardpoints[system_hardpoint] = null

	if(system_hardpoint == selected_hardpoint)
		clear_selected_hardpoint()

	var/obj/item/mecha_equipment/ME = system
	if(istype(ME))
		ME.uninstalled()
	system.forceMove(get_turf(src))
	system.screen_loc = null
	system.layer = initial(system.layer)
	UnregisterSignal(system, COMSIG_QDELETING)

	var/atom/movable/screen/mecha/hardpoint/H = hardpoint_hud_elements[system_hardpoint]
	H.holding = null

	for(var/thing in pilots)
		var/mob/pilot = thing
		if(pilot && pilot.client)
			pilot.client.screen -= system

	hud_elements -= system
	refresh_hud()
	SSicon_update.add_to_queue(src)

	return system
