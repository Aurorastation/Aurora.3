///Pretty simple, just updates static lights on this atom
/atom/proc/static_update_light()
	SHOULD_NOT_SLEEP(TRUE)
	if (QDELETED(src))
		return

	if (!light_power || !light_range) // We won't emit light anyways, destroy the light source.
		QDEL_NULL(static_light)
	else
		. = ismovable(src) ? get_atom_on_turf(src) : src

		if(static_light) // Update the light or create it if it does not exist.
			static_light.update(.)
		else
			static_light = new/datum/static_light_source(src, .)
