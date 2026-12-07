
/obj/item/ano_scanner
	name = "Alden-Saraspova counter"
	desc = "Aids in triangulation of exotic particles."
	icon = 'icons/obj/item/scanner.dmi'
	icon_state = "xenoarch_scanner"
	item_state = "xenoarch_scanner"
	contained_sprite = TRUE
	w_class = WEIGHT_CLASS_SMALL
	slot_flags = SLOT_BELT
	var/nearest_artifact_id = "unknown"
	var/nearest_artifact_distance = -1
	var/nearest_artifact_dir = 0
	var/last_scan_time = 0
	var/scan_delay = 25
	var/uses_device_cell = TRUE
	var/datum/device_power_supply/power_supply
	/// Forty scans from a standard 250 charge device cell.
	var/scan_power_cost = 6.25

/obj/item/ano_scanner/Initialize()
	. = ..()
	if(istype(loc, /obj/item/rig_module))
		uses_device_cell = FALSE
	if(uses_device_cell)
		power_supply = new(src, /obj/item/cell/device, FALSE)

/obj/item/ano_scanner/Destroy()
	QDEL_NULL(power_supply)
	return ..()

/obj/item/ano_scanner/emp_act(severity)
	. = ..()
	if(uses_device_cell)
		power_supply.emp_act(severity)

/obj/item/ano_scanner/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(uses_device_cell && distance <= 1)
		if(power_supply?.cell)
			. += "Its power cell has <b>[round(power_supply.cell.percent())]%</b> charge remaining."
		else
			. += SPAN_WARNING("It has no power cell installed.")

/obj/item/ano_scanner/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(uses_device_cell)
		. += "A standard device cell powers forty scans."

/obj/item/ano_scanner/get_cell()
	return uses_device_cell ? power_supply?.cell : DEVICE_NO_CELL

/obj/item/ano_scanner/attack_hand(mob/user)
	if(uses_device_cell && user.is_holding_offhand(src) && power_supply?.cell)
		power_supply.eject_cell(user)
		return
	return ..()

/obj/item/ano_scanner/attackby(obj/item/attacking_item, mob/user)
	if(uses_device_cell && istype(attacking_item, /obj/item/cell))
		power_supply.install_cell(attacking_item, user)
		return
	return ..()

/obj/item/ano_scanner/attack_self(var/mob/user as mob)
	return src.interact(user)

/obj/item/ano_scanner/interact(var/mob/user as mob)
	if(world.time - last_scan_time >= scan_delay)
		if(uses_device_cell && !power_supply.use_per_use(scan_power_cost))
			balloon_alert(user, "not enough charge!")
			return
		spawn(0)
			var/arch_skill = GET_SKILL_LEVEL(user, ARCHAOLOGY_SKILL_COMPONENT) || SKILL_LEVEL_UNFAMILIAR
			scan(arch_skill)

			if(!user) return

			if(nearest_artifact_distance >= 0)
				var/dir_hint = (arch_skill >= SKILL_LEVEL_TRAINED && nearest_artifact_dir) ? " to the <b>[dir2text(nearest_artifact_dir)]</b>" : ""
				to_chat(user, "Exotic energy detected on wavelength '[nearest_artifact_id]' in a radius of [nearest_artifact_distance]m[dir_hint].")
			else
				to_chat(user, "Background radiation levels detected.")
			playsound(loc, 'sound/machines/boop2.ogg', 40)
	else
		to_chat(user, "Scanning array is recharging.")

/obj/item/ano_scanner/proc/scan(arch_skill = SKILL_LEVEL_UNFAMILIAR)
	last_scan_time = world.time
	nearest_artifact_distance = -1
	nearest_artifact_dir = 0
	var/turf/cur_turf = get_turf(src)
	if(!cur_turf)
		return

	if (SSxenoarch) //Sanity check due to runtimes ~Z
		for(var/turf/simulated/mineral/T in SSxenoarch.artifact_spawning_turfs)
			if(T.artifact_find)
				if(T.z == cur_turf.z)
					var/cur_dist = get_dist(cur_turf, T) * 2
					if( (nearest_artifact_distance < 0 || cur_dist < nearest_artifact_distance) && cur_dist <= T.artifact_find.artifact_detect_range )
						if(arch_skill >= SKILL_LEVEL_TRAINED)
							nearest_artifact_distance = cur_dist
						else
							nearest_artifact_distance = cur_dist + rand() * 2 - 1
						nearest_artifact_id = T.artifact_find.artifact_id
						nearest_artifact_dir = get_dir(cur_turf, T)
			else
				SSxenoarch.artifact_spawning_turfs.Remove(T)
	cur_turf.visible_message("<span class='info'>[src] clicks.</span>", visible_message_flags = LOCAL_MESSAGE)
