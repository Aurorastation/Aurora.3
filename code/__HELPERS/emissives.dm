/// Produces a mutable appearance glued to the [EMISSIVE_PLANE] dyed to be the [EMISSIVE_COLOR].
/proc/emissive_appearance(icon, icon_state = "", layer = FLOAT_LAYER, alpha = 255, appearance_flags = NONE)
	var/mutable_appearance/appearance = mutable_appearance(icon, icon_state, layer, EMISSIVE_PLANE, alpha, appearance_flags | EMISSIVE_APPEARANCE_FLAGS)
	appearance.color = GLOB.emissive_color
	return appearance

/// Produces a mutable appearance glued to the [EMISSIVE_PLANE] dyed to be the [EM_BLOCK_COLOR].
/proc/emissive_blocker(icon, icon_state = "", layer = FLOAT_LAYER, alpha = 255, appearance_flags = NONE)
	var/mutable_appearance/appearance = mutable_appearance(icon, icon_state, layer, EMISSIVE_PLANE, alpha, appearance_flags | EMISSIVE_APPEARANCE_FLAGS)
	appearance.color = GLOB.em_block_color
	return appearance

/// Order worn emissives and blockers by clothing layer without changing cached appearances.
/proc/layer_worn_emissives(image/appearance, layer)
	// Some human overlays are raw icons rather than images.
	if(!istype(appearance, /image) && !istype(appearance, /mutable_appearance))
		return appearance
	var/list/ordered_overlays
	var/overlay_index = 0
	for(var/overlay in appearance.overlays)
		overlay_index++
		var/ordered = layer_worn_emissives(overlay, layer + overlay_index * 0.000001)
		if(ordered != overlay)
			if(!ordered_overlays)
				ordered_overlays = appearance.overlays.Copy()
			ordered_overlays[overlay_index] = ordered
	var/order_emissive = appearance.plane == EMISSIVE_PLANE && appearance.layer != EMISSIVE_LAYER_UNBLOCKABLE
	if(!ordered_overlays && !order_emissive)
		return appearance
	var/mutable_appearance/ordered_appearance = new(appearance)
	if(ordered_overlays)
		ordered_appearance.overlays = ordered_overlays
	if(order_emissive)
		ordered_appearance.layer = layer
	return ordered_appearance
