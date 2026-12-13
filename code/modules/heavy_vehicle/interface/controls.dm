/mob/living/heavy_vehicle/proc/toggle_auxiliary_air()
	use_air = !use_air
	if (use_air)
		playsound(loc, 'sound/effects/internals.ogg', 75, 1)
	to_chat(usr, SPAN_NOTICE("Auxiliary atmospheric system [use_air ? "enabled" : "disabled"]."))
	playsound(src, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))
	return TRUE

/mob/living/heavy_vehicle/proc/toggle_maintenance_protocols()
	maintenance_protocols = !maintenance_protocols
	to_chat(usr, SPAN_NOTICE("Maintenance protocols [maintenance_protocols ? "enabled" : "disabled"]."))
	playsound(src, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))
	return TRUE

/mob/living/heavy_vehicle/proc/toggle_hardpoint_lock()
	if(force_locked)
		to_chat(usr, SPAN_WARNING("The locking system cannot be operated due to software restriction. Contact the manufacturer for more details."))
		return
	hardpoints_locked = !hardpoints_locked
	to_chat(usr, SPAN_NOTICE("Hardpoint system access is now [hardpoints_locked ? "disabled" : "enabled"]."))
	playsound(src, 'sound/weapons/laser_safetyon.ogg', 50, 0, falloff_exponent = (SOUND_FALLOFF_EXPONENT+4))
	return TRUE

/mob/living/heavy_vehicle/proc/toggle_lock()
	if(!hatch_locked && !hatch_closed)
		to_chat(usr, SPAN_WARNING("You cannot lock the hatch while it is open."))
		return
	if(force_locked)
		to_chat(usr, SPAN_WARNING("The locking system cannot be operated due to software restriction. Contact the manufacturer for more details."))
		return
	hatch_locked = !hatch_locked
	to_chat(usr, SPAN_NOTICE("The [body.hatch_descriptor] is [hatch_locked ? "now" : "no longer" ] locked."))
	playsound(loc, 'sound/effects/magnetclamp.ogg', 100, 1)
	return TRUE

/mob/living/heavy_vehicle/proc/toggle_hatch(notify = TRUE)
	if(!body) // Edge case for the mech SOMEHOW not having a body. Players shouldn't ever see this. A mech without a body should be in the process of exploding.
		to_chat(usr, SPAN_WARNING("What hatch? There's nothing left to open. If you're seeing this, please submit a bug report to our github issue tracker and tell us how!"))
		return FALSE

	if(hatch_locked && hatch_closed)
		to_chat(usr, SPAN_WARNING("You cannot open the hatch while it is locked."))
		return FALSE

	if(hatch_closed && body.total_damage > 1 && prob((body.total_damage / body.max_damage) * body.ejection_fail_chance))
		to_chat(usr, SPAN_WARNING("You pull the hatch release. The hatch bolts hiss and clang with a deafening screech, but the hatch fails to open!"))
		spark(src, 6, GLOB.alldirs)
		playsound(loc, 'sound/effects/metalhit.ogg', 75, 1)
		return FALSE

	hatch_closed = !hatch_closed
	playsound(loc, hatch_closed ? 'sound/mecha/hatch-door-close.ogg' : 'sound/effects/air_seal.ogg', 75, 1)
	if(notify)
		to_chat(usr, SPAN_NOTICE("The [body.hatch_descriptor] is now [hatch_closed ? "closed" : "open" ]."))
	update_icon()
	return TRUE

/mob/living/heavy_vehicle/proc/toggle_sensor_matrix()
	if(!head)
		to_chat(usr, SPAN_WARNING("I/O Error: Sensor systems not found."))
		return
	if(!head.vision_flags)
		to_chat(usr, SPAN_WARNING("\The [head] does not have any special sensor configurations."))
		return
	head.active_sensors = !head.active_sensors
	to_chat(usr, SPAN_NOTICE("[capitalize_first_letters(head.name)] Advanced Sensor mode is [head.active_sensors ? "now" : "no longer" ] active."))
	return TRUE

/mob/living/heavy_vehicle/proc/toggle_megaspeakers()
	loudening = !loudening
	to_chat(usr, SPAN_NOTICE("You [loudening ? "activate" : "deactivate"] \the [src]'s integrated megaspeakers."))
	return TRUE

/mob/living/heavy_vehicle/proc/toggle_power_remote()
	toggle_power(usr, TRUE)
	return TRUE
