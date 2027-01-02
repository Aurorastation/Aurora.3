/**
 * Internal atom that uses render relays to apply "appearance things" to a render source.
 */
/atom/movable/render_step
	name = "render step"
	plane = DEFAULT_PLANE
	layer = FLOAT_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = KEEP_APART|KEEP_TOGETHER|RESET_TRANSFORM

/atom/movable/render_step/Initialize(mapload, atom/source)
	. = ..()
	verbs.Cut()

	if(!source)
		return

	render_source = source.render_target
	SET_PLANE_EXPLICIT(src, initial(plane), source)
	RegisterSignal(source, COMSIG_QDELETING, PROC_REF(on_source_deleting))

/atom/movable/render_step/ex_act(severity)
	return FALSE

/atom/movable/render_step/singularity_act()
	return

/atom/movable/render_step/singularity_pull(atom/singularity, current_size)
	return

/atom/movable/render_step/proc/blob_act()
	return

/atom/movable/render_step/forceMove(atom/destination, no_tp = FALSE, harderforce = FALSE)
	if(harderforce)
		return ..()

/atom/movable/render_step/proc/on_source_deleting(atom/source)
	SIGNAL_HANDLER

	if(!QDELING(src))
		qdel(src)

/**
 * Render step that modifies an atom's color.
 */
/atom/movable/render_step/color
	name = "color step"
	appearance_flags = KEEP_APART|KEEP_TOGETHER|RESET_COLOR|RESET_TRANSFORM

/atom/movable/render_step/color/Initialize(mapload, atom/source, color)
	. = ..()
	src.color = color

/**
 * Render step that makes the passed-in render source block emissives.
 */
/atom/movable/render_step/emissive_blocker
	name = "emissive blocker"
	plane = EMISSIVE_PLANE
	appearance_flags = EMISSIVE_APPEARANCE_FLAGS|RESET_TRANSFORM

/atom/movable/render_step/emissive_blocker/Initialize(mapload, atom/source)
	. = ..()
	src.color = GLOB.em_block_color

/**
 * Sample the owner's current appearance, including its clothing, pose and animation.
 * As a visual child this follows the owner's visibility, without a per-viewer search or a copy of its overlays.
 */
/atom/movable/render_step/thermal
	name = "thermal signature"
	plane = THERMAL_PLANE
	appearance_flags = KEEP_APART|KEEP_TOGETHER|RESET_COLOR|RESET_TRANSFORM
	vis_flags = VIS_INHERIT_LAYER
	/// Skip rebuilding the color matrix until the temperature changes appreciably.
	var/sampled_temperature
	/// Contrast also changes when a source moves between rooms or activates camouflage.
	var/sampled_contrast
	/// Private inverse alpha mask, built from the wearer's visible garments.
	var/atom/movable/render_step/thermal_clothing/clothing_mask
	var/insulation_ambient
	var/warmer_than_air

/atom/movable/render_step/thermal/Initialize(mapload, atom/movable/source)
	. = ..()
	RegisterSignal(source, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_deck_changed))
	if(isitem(source) || ismob(source))
		RegisterSignal(source, COMSIG_MOVABLE_MOVED, PROC_REF(on_source_moved))
		on_source_moved(source)

/// Never project inventory icons or occupants of containers, vehicles or vents.
/atom/movable/render_step/thermal/proc/on_source_moved(atom/movable/source)
	SIGNAL_HANDLER
	if(held_heat)
		clear_held_heat()
	if(isturf(source.loc))
		vis_flags &= ~VIS_HIDE
	else
		vis_flags |= VIS_HIDE

/// Use finer steps around body temperature, coarser ones at furnace and flame temperatures.
/atom/movable/render_step/thermal/proc/sample_temperature(temperature, ambient, strength)
	var/step_size = 0.25
	if(temperature >= T0C + 200)
		step_size = 5
	else if(temperature >= T0C + 50)
		step_size = 2
	temperature = round(clamp(temperature, 0, 1500), step_size)
	var/contrast = round(clamp((abs(temperature - ambient) - THERMAL_NEUTRAL_RANGE) / 12, 0, 1) * strength, 0.025)
	if(!isnull(sampled_temperature) && sampled_temperature == temperature && sampled_contrast == contrast)
		return
	sampled_temperature = temperature
	sampled_contrast = contrast
	color = thermal_color_matrix(temperature, contrast)

/// Shared by live signatures and the cooling frames of a thermal footprint.
/proc/thermal_color_matrix(temperature, contrast)
	var/list/rgb_channels = rgb2num(rgb_gradient(temperature, \
		0, "#72FFFF", \
		T0C, "#209BFF", \
		T20C, "#65336F", \
		T0C + 30, "#BD2046", \
		T0C + 37, "#FF4810", \
		T0C + 42, "#FF8812", \
		THERMAL_BLOOM_TEMPERATURE, "#FFBD31", \
		T0C + 300, "#FFEEA3", \
		1500, "#FFFFFF" \
	))
	// Reserve full red for the wide bloom on the thermal plane. Even white clothing
	// must stay below the cutoff at body temperature, including its texture shading.
	var/red = temperature >= THERMAL_BLOOM_TEMPERATURE ? 1 : rgb_channels[1] / 300
	var/red_detail = clamp((0.96 - red) / 0.30, 0, 1)
	return list(
		0.09 * red_detail, 0.09, 0.09, 0,
		0.18 * red_detail, 0.18, 0.18, 0,
		0.03 * red_detail, 0.03, 0.03, 0,
		0, 0, 0, contrast,
		red, rgb_channels[2] / 300, rgb_channels[3] / 300, 0,
	)

/atom/movable/render_step/thermal/proc/on_deck_changed(atom/movable/source, turf/old_turf, turf/new_turf, same_z_layer)
	SIGNAL_HANDLER
	if(!same_z_layer)
		SET_PLANE(src, THERMAL_PLANE, new_turf)

/// Inherit the same pose and facing as the original worn overlays. Only the owner's signature reads this target.
/atom/movable/render_step/thermal_clothing
	name = "thermal insulation"
	appearance_flags = KEEP_APART|KEEP_TOGETHER|RESET_COLOR|RESET_ALPHA
	vis_flags = VIS_INHERIT_DIR|VIS_INHERIT_PLANE

/atom/movable/render_step/thermal/proc/update_insulation(mob/living/carbon/human/wearer, ambient, warmer)
	ambient = round(ambient, 0.25)
	if(!isnull(insulation_ambient) && insulation_ambient == ambient && warmer_than_air == warmer)
		return
	insulation_ambient = ambient
	warmer_than_air = warmer
	refresh_clothing_mask(wearer)

/atom/movable/render_step/thermal/proc/clear_insulation(reset_sample = TRUE)
	if(reset_sample)
		insulation_ambient = null
	if(clothing_mask)
		remove_filter("thermal_clothing")
		QDEL_NULL(clothing_mask)

/// Use the actual worn shapes, including species offsets and alternate layers. Empty pixels leave skin at full contrast.
/atom/movable/render_step/thermal/proc/refresh_clothing_mask(mob/living/carbon/human/wearer)
	var/list/worn = wearer.overlays_raw
	var/list/coverage = list()
	add_insulation(coverage, wearer.w_uniform, worn[UNIFORM_LAYER])
	add_insulation(coverage, wearer.pants, worn[UNDER_UNIFORM_LAYER_PA] || worn[ABOVE_UNIFORM_LAYER_PA] || worn[ABOVE_SUIT_LAYER_PA])
	add_insulation(coverage, wearer.wear_suit, worn[SUIT_LAYER])
	add_insulation(coverage, wearer.wear_suit, worn[COLLAR_LAYER])
	add_insulation(coverage, wearer.gloves, worn[GLOVES_LAYER])
	add_insulation(coverage, wearer.shoes, worn[SHOES_LAYER] || worn[SHOES_LAYER_ALT])
	add_insulation(coverage, wearer.wear_mask, worn[FACEMASK_LAYER] || worn[FACEMASK_LAYER_ALT])
	add_insulation(coverage, wearer.head, worn[HEAD_LAYER] || worn[HEAD_LAYER_ALT])
	if(!length(coverage))
		clear_insulation(reset_sample = FALSE)
		return

	if(!clothing_mask)
		clothing_mask = new(null)
		clothing_mask.render_target = "*thermal_clothing_[REF(src)]"
		wearer.add_vis_contents(clothing_mask)
		add_filter("thermal_clothing", 1, alpha_mask_filter(render_source = clothing_mask.render_target, flags = MASK_INVERSE))
	clothing_mask.overlays = coverage

#define THERMAL_FABRIC_ABSORPTION 0.24
#define THERMAL_THICK_BONUS 0.16
#define THERMAL_INSULATION_BONUS 0.30

/// Alpha compositing multiplies transmission only where layers overlap, e.g. a vest over a shirt.
/atom/movable/render_step/thermal/proc/add_insulation(list/coverage, obj/item/clothing/garment, image/worn)
	if(!istype(garment) || !worn?.icon)
		return
	var/absorption = THERMAL_FABRIC_ABSORPTION
	if(garment.item_flags & ITEM_FLAG_THICK_MATERIAL)
		absorption += THERMAL_THICK_BONUS
	if(warmer_than_air)
		if(garment.cold_protection && garment.min_cold_protection_temperature && garment.min_cold_protection_temperature <= insulation_ambient)
			absorption += THERMAL_INSULATION_BONUS
	else if(garment.heat_protection && garment.max_heat_protection_temperature >= insulation_ambient)
		absorption += THERMAL_INSULATION_BONUS

	// Keep the garment's silhouette, excluding attached gear, blood and emissive effects.
	var/mutable_appearance/outline = new(worn)
	outline.overlays = null
	outline.underlays = null
	outline.plane = FLOAT_PLANE
	outline.alpha = round(worn.alpha * absorption)
	coverage += outline

#undef THERMAL_FABRIC_ABSORPTION
#undef THERMAL_THICK_BONUS
#undef THERMAL_INSULATION_BONUS

/// Use kelvin for every source. Null means there is no exposed heat source, unlike zero kelvin.
/atom/movable/proc/set_thermal_signature(temperature, ambient, strength = 1)
	if(QDELETED(src))
		return
	var/atom/movable/render_step/thermal/signature = locate() in vis_contents
	if(!isnull(temperature) && isnull(ambient))
		ambient = thermal_ambient()
	if(isnull(temperature) || strength <= 0 || abs(temperature - ambient) <= THERMAL_NEUTRAL_RANGE)
		if(signature)
			remove_vis_contents(signature)
			qdel(signature)
		return
	if(!signature)
		if(!render_target)
			render_target = REF(src)
		signature = new(null, src)
		add_vis_contents(signature)
	if(signature.cooling_source)
		STOP_PROCESSING(SSprocessing, signature)
		signature.cooling_source = null
	signature.sample_temperature(temperature, ambient, strength)
	return signature

/// Ignore stale gas temperatures after a compartment has vented.
/atom/movable/proc/thermal_ambient(datum/gas_mixture/environment)
	var/turf/site = get_turf(src)
	if(!environment)
		environment = site?.return_air()
	if(environment?.total_moles > 0)
		return environment.temperature
	return isspaceturf(site) ? COSMIC_RADIATION_TEMPERATURE : T20C

/// Empty pipe networks and tanks can retain their last temperature after venting.
/obj/structure/machinery/proc/set_gas_thermal_signature(datum/gas_mixture/gas)
	set_thermal_signature(gas?.total_moles > 0 ? gas.temperature : null)

/**
 * Render step that makes the passed-in render source glow.
 */
/atom/movable/render_step/emissive
	name = "emissive"
	plane = EMISSIVE_PLANE
	appearance_flags = EMISSIVE_APPEARANCE_FLAGS|RESET_TRANSFORM

/atom/movable/render_step/emissive/Initialize(mapload, source)
	. = ..()
	src.color = GLOB.emissive_color
