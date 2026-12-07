// explosion logic is in code/controllers/Processes/explosives.dm now

/proc/explosion(turf/epicenter, devastation_range, heavy_impact_range, light_impact_range, flash_range, adminlog = 1, z_transfer = UP|DOWN, spreading = GLOB.config.use_spreading_explosions, mob/source_mob, source_name = "an explosion", datum/callback/completion_callback)
	UNLINT(src = null)	//so we don't abort once src is deleted
	var/datum/explosiondata/data = new
	data.epicenter = epicenter
	data.devastation_range = devastation_range
	data.heavy_impact_range = heavy_impact_range
	data.light_impact_range = light_impact_range
	data.flash_range = flash_range
	data.adminlog = adminlog
	data.z_transfer = z_transfer
	data.spreading = spreading
	data.max_damage_range = max(devastation_range, heavy_impact_range, light_impact_range)
	if(devastation_range > 0)
		data.rec_pow = 300
	else if(heavy_impact_range > 0)
		data.rec_pow = 199
	else if(light_impact_range > 0)
		data.rec_pow = 99
	data.power_falloff = data.rec_pow / max(1, light_impact_range + 2)
	data.source_mob = source_mob
	data.source_name = source_name
	data.completion_callback = completion_callback

	// queue work
	SSexplosives.queue(data)

	//Machines which report explosions.
	var/list/invalid_doppler_arrays
	for(var/thing in GLOB.doppler_arrays)
		if(!istype(thing, /obj/structure/machinery/doppler_array))
			LAZYADD(invalid_doppler_arrays, thing)
			continue
		var/obj/structure/machinery/doppler_array/Array = thing
		if(QDELETED(Array))
			LAZYADD(invalid_doppler_arrays, thing)
			continue
		Array.sense_explosion(epicenter.x,epicenter.y,epicenter.z,devastation_range,heavy_impact_range,light_impact_range)
	if(invalid_doppler_arrays)
		GLOB.doppler_arrays -= invalid_doppler_arrays

// == Recursive Explosions stuff ==

/client/proc/kaboom()
	var/power = input(src, "power?", "power?") as num
	var/turf/T = get_turf(src.mob)
	var/datum/explosiondata/d = new
	d.spreading = TRUE
	d.epicenter = T
	d.rec_pow = power
	SSexplosives.queue(d)
