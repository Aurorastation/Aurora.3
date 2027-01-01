/obj/structure/lattice
	name = "lattice"
	desc = "A lightweight support lattice."
	icon = 'icons/turf/flooring/walkways/lattice.dmi'
	icon_state = "lattice"
	density = FALSE
	anchored = TRUE
	opacity = FALSE
	w_class = WEIGHT_CLASS_NORMAL
	plane = FLOOR_PLANE
	layer = LATTICE_LAYER
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED
	supports_painting = TRUE
	smoothing_flags = SMOOTH_MORE
	canSmoothWith = list(
		/obj/structure/lattice,
		/turf/simulated/wall,
		/turf/simulated/floor,
		/turf/simulated/mineral,
		/turf/unsimulated/wall,
		/turf/unsimulated/floor,
		/obj/structure/grille,
		/turf/unsimulated/mineral/asteroid
	)
	footstep_sound = SFX_FOOTSTEP_CATWALK

/obj/structure/lattice/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(name == "lattice")
		. += "Add a <b>metal floor tile</b> to build a floor on top of the lattice."
		. += "Lattices can be made by applying <b>metal rods</b> to a space tile."

/obj/structure/lattice/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(name == "lattice")
		. += "Lattices can be broken back down into metal rods with a <b>welder</b>."

/obj/structure/lattice/Initialize()
	. = ..()
	if(check_for_duplicates())
		stack_trace("multiple lattices found in ([loc.x], [loc.y], [loc.z])")
		return INITIALIZE_HINT_QDEL

	if(isturf(loc))
		var/turf/turf = loc
		turf.is_hole = FALSE

/obj/structure/lattice/Destroy()
	if(isturf(loc))
		var/turf/turf = loc
		turf.is_hole = initial(turf.is_hole)
	return ..()

/obj/structure/lattice/attack_hand(mob/living/user)
	var/turf/underlying_turf = get_turf(src)
	if(underlying_turf)
		return underlying_turf.attack_hand(user)
	return ..()

/obj/structure/lattice/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
		if(2.0)
			qdel(src)
	return

/obj/structure/lattice/proc/check_for_duplicates()
	for(var/obj/structure/lattice/found_lattice in get_turf(src))
		if(found_lattice == src || found_lattice.type != src.type) // if the instance we're comparing is us or a different type, then it's not a duplicate
			continue
		return TRUE
	return FALSE

/obj/structure/lattice/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/paint_sprayer))
		var/obj/item/paint_sprayer/sprayer = attacking_item
		sprayer.paint_colourable(src, user)
		return TRUE

	if (attacking_item.tool_behaviour == TOOL_WELDER)
		var/obj/item/weldingtool/WT = attacking_item
		if(WT.use(1, user))
			to_chat(user, SPAN_NOTICE("Slicing lattice joints ..."))
			new /obj/item/stack/rods(src.loc)
			qdel(src)
		return TRUE
	if (istype(attacking_item, /obj/item/stack/rods))
		var/obj/item/stack/rods/R = attacking_item
		if (R.use(2))
			to_chat(user, SPAN_NOTICE("Constructing catwalk ..."))
			playsound(src, 'sound/weapons/Genhit.ogg', 50, 1)
			new /obj/structure/lattice/catwalk(src.loc)
			qdel(src)
		return TRUE
	return attack_underlying_turf(attacking_item, user, params)

/// Treats an otherwise unhandled click as a click on the floor beneath the lattice.
/obj/structure/lattice/proc/attack_underlying_turf(obj/item/attacking_item, mob/user, params)
	var/turf/underlying_turf = get_turf(src)
	if(!underlying_turf)
		return FALSE
	var/resolved = underlying_turf.attackby(attacking_item, user, params)
	if(!resolved && !QDELETED(attacking_item) && !QDELETED(underlying_turf))
		attacking_item.afterattack(underlying_turf, user, TRUE, params)
	return TRUE

/obj/structure/lattice/ceiling
	layer = ABOVE_ABOVE_HUMAN_LAYER
	canSmoothWith = list(
		/obj/structure/lattice/ceiling,
		/turf/simulated/wall,
		/turf/simulated/mineral,
		/turf/unsimulated/wall,
		/obj/structure/grille,
		/turf/unsimulated/mineral/,
		/obj/structure/window_frame,
		/obj/structure/quay_wall
	)

/obj/structure/lattice/ceiling/Initialize()
	. = ..()
	AddComponent(/datum/component/large_transparency, 0, 0, 0, 0)

/obj/structure/lattice/catwalk
	crafting_category = CRAFTING_CATEGORY_FLOORING
	name = "catwalk"
	desc = "A catwalk for easier EVA maneuvering."
	icon = 'icons/turf/flooring/walkways/catwalk.dmi'
	icon_state = "catwalk"
	blocks_emissive = EMISSIVE_BLOCK_NONE
	smoothing_flags = SMOOTH_TRUE
	canSmoothWith = list(
		/obj/structure/lattice/catwalk,
		/obj/structure/lattice/catwalk/indoor
	)
	var/return_amount = 3

// Special catwalk that can be placed on regular flooring.
/obj/structure/lattice/catwalk/indoor
	CRAFTING_RECIPE(floor_mounted_catwalk, list(/obj/item/stack/rods = 4), title = "floor-mounted catwalk", time = 10, one_per_turf = TRUE, on_floor = TRUE, tool = TOOL_WRENCH)
	desc = "A floor-mounted catwalk designed to protect pipes & station wiring from passing feet."
	can_be_unanchored = TRUE
	layer = CATWALK_LAYER

/obj/structure/lattice/catwalk/indoor/Initialize()
	. = ..()
	var/turf/turf = get_turf(src)
	turf?.levelupdate()

/obj/structure/lattice/catwalk/indoor/Destroy()
	var/turf/turf = get_turf(src)
	. = ..()
	turf?.levelupdate()

/obj/structure/lattice/catwalk/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	if(type == /obj/structure/lattice/catwalk || type == /obj/structure/lattice/catwalk/indoor)
		. += "Fit a steel or aluminium floor tile to make a grate cover. Use a titanium, plasteel, or plastitanium sheet for a reinforced cover."

/obj/structure/lattice/catwalk/attackby(obj/item/attacking_item, mob/user, params)
	if(type == /obj/structure/lattice/catwalk || type == /obj/structure/lattice/catwalk/indoor)
		if(try_plate_catwalk(attacking_item, user))
			return TRUE

	if(istype(attacking_item, /obj/item/paint_sprayer))
		var/obj/item/paint_sprayer/sprayer = attacking_item
		sprayer.paint_colourable(src, user)
		return TRUE

	if(attacking_item.tool_behaviour == TOOL_WELDER)
		var/obj/item/weldingtool/WT = attacking_item
		if(!WT.use(1, user))
			to_chat(user, SPAN_WARNING("You need more welding fuel to complete this task."))
			return TRUE
		if(attacking_item.use_tool(src, user, 5, volume = 50) && !QDELETED(src))
			to_chat(user, SPAN_NOTICE("You slice apart [src]."))
			dismantle_catwalk(get_turf(src))
		return TRUE
	return attack_underlying_turf(attacking_item, user, params)

/obj/structure/lattice/catwalk/proc/dismantle_catwalk(turf/surface)
	var/obj/item/stack/rods/rods = new(surface)
	rods.amount = return_amount
	rods.update_icon()
	qdel(src)

/obj/structure/lattice/catwalk/proc/try_plate_catwalk(obj/item/stack/cover, mob/user)
	if(!istype(cover))
		return FALSE

	var/grate_type
	var/cover_product = cover.type == /obj/item/stack/tile/floor/full_stack ? /obj/item/stack/tile/floor : cover.type
	var/singleton/material/cover_material = cover.get_material()
	if(cover_material && (cover_material.type in list(MATERIAL_TITANIUM, MATERIAL_PLASTEEL, MATERIAL_SHUTTLE)))
		grate_type = /obj/structure/lattice/catwalk/indoor/grate/reinforced
		cover_product = cover_material.stack_type ? cover_material.stack_type : /obj/item/stack/material/shuttle
	else
		switch(cover_product)
			if(/obj/item/stack/tile/floor, /obj/item/stack/tile/mono)
				grate_type = /obj/structure/lattice/catwalk/indoor/grate
			if(/obj/item/stack/tile/floor_light, /obj/item/stack/tile/floor_light/full)
				grate_type = /obj/structure/lattice/catwalk/indoor/grate/light
			if(/obj/item/stack/tile/floor_dark, /obj/item/stack/tile/floor_dark/full)
				grate_type = /obj/structure/lattice/catwalk/indoor/grate/dark
			else
				return FALSE

	var/turf/surface = loc
	if(!isturf(surface) || !anchored)
		to_chat(user, SPAN_WARNING("The catwalk must be anchored before you can fit a cover."))
		return TRUE
	if(locate(/obj/structure/lattice/catwalk/indoor/grate) in surface)
		to_chat(user, SPAN_WARNING("There is already a grate here."))
		return TRUE
	if(!cover.can_use(1, user) || !do_after(user, 1 SECOND, src, DO_REPAIR_CONSTRUCT))
		return TRUE
	if(QDELETED(src) || QDELETED(cover) || loc != surface || !anchored || (locate(/obj/structure/lattice/catwalk/indoor/grate) in surface))
		return TRUE
	if(!cover.use(1))
		return TRUE

	var/old_dir = dir
	qdel(src)
	var/obj/structure/lattice/catwalk/indoor/grate/grate = new grate_type(surface)
	grate.set_dir(old_dir)
	grate.cover_product = cover_product
	if(grate_type == /obj/structure/lattice/catwalk/indoor/grate/reinforced)
		grate.color = cover_material.icon_colour ? cover_material.icon_colour : COLOR_GRAY70
	to_chat(user, SPAN_NOTICE("You fit the cover onto the catwalk."))
	return TRUE

/obj/structure/lattice/catwalk/indoor/attackby(obj/item/attacking_item, mob/user, params)
	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(attacking_item.use_tool(src, user, 5, volume = 50))
			anchored = !anchored
			to_chat(user, SPAN_NOTICE("You [anchored ? "" : "un"]anchor [src]."))
			QUEUE_SMOOTH(src)
			QUEUE_SMOOTH_NEIGHBORS(src)
		return TRUE
	else
		return ..()

/obj/structure/lattice/catwalk/hoist_act(turf/dest)
	for (var/A in loc)
		var/atom/movable/AM = A
		AM.forceMove(dest)
	..()

/obj/structure/lattice/catwalk/indoor/grate
	name = "grate"
	desc = "A metal grate with a removable cover."
	icon = 'icons/turf/flooring/walkways/grate.dmi'
	icon_state = "grate_map"
	return_amount = 2
	smoothing_flags = null
	color = COLOR_TILED
	can_be_unanchored = FALSE
	mouse_opacity = MOUSE_OPACITY_OPAQUE
	var/base_icon_state = "grate"
	/// Whether the cover is off and underfloor equipment is accessible.
	var/cover_open = FALSE
	var/damaged = FALSE
	var/rusted = FALSE
	/// Rust coverage from 1 (light) to 3 (heavy).
	var/rust_severity = 3
	/// Optional rust overlay tint, independent of the frame's color.
	var/rust_color
	var/damage_state
	var/tmp/image/damage_overlay
	/// Stack that is recovered when the installed cover is dismantled.
	var/obj/item/stack/cover_product

/obj/structure/lattice/catwalk/indoor/grate/Initialize()
	. = ..()
	if(. == INITIALIZE_HINT_QDEL)
		return
	if(damaged)
		damage_state = "broken[rand(3, 7)]"
	update_icon()
	if(cover_open)
		return INITIALIZE_HINT_LATELOAD

/obj/structure/lattice/catwalk/indoor/grate/LateInitialize()
	. = ..()
	var/turf/surface = loc
	if(isturf(surface))
		surface.levelupdate()

/obj/structure/lattice/catwalk/indoor/grate/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(old_loc == loc)
		return
	var/turf/old_surface = old_loc
	if(isturf(old_surface))
		old_surface.levelupdate()
	var/turf/surface = loc
	if(isturf(surface))
		surface.levelupdate()

/obj/structure/lattice/catwalk/indoor/grate/update_icon()
	. = ..()
	// Draw the tinted frame over the cover and put damage above the frame.
	icon_state = "[base_icon_state]_overlay"
	mouse_opacity = cover_open ? MOUSE_OPACITY_ICON : MOUSE_OPACITY_OPAQUE
	if(damage_overlay)
		CutOverlays(damage_overlay)
		damage_overlay = null
	if(cover_open)
		underlays = null
		return

	var/image/cover = image(icon, icon_state = base_icon_state)
	cover.appearance_flags = RESET_COLOR
	var/list/cover_layers = list(cover)
	if(damage_state)
		damage_overlay = image('icons/turf/decals/damage.dmi', icon_state = damage_state)
		damage_overlay.appearance_flags = RESET_COLOR
		AddOverlays(damage_overlay)
	if(rusted)
		var/severity = clamp(round(rust_severity), 1, 3)
		cover_layers += get_rust_overlay("mono_rusted[severity]", SOUTH, rust_color)
	underlays = cover_layers

/obj/structure/lattice/catwalk/indoor/grate/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Use a crowbar to remove or refit the grate cover. The frame stays in place while you work on the pipes and wiring beneath it."

/obj/structure/lattice/catwalk/indoor/grate/dismantle_catwalk(turf/surface)
	if(cover_product)
		new cover_product(surface, 1)
	. = ..()
	if((istype(surface, /turf/space) || istype(surface, /turf/simulated/open)) && !surface.has_lattice())
		new /obj/structure/lattice(surface)

/obj/structure/lattice/catwalk/indoor/grate/attackby(obj/item/attacking_item, mob/user, params)
	if(attacking_item.tool_behaviour == TOOL_CROWBAR && user.a_intent != I_HURT)
		var/was_open = cover_open
		if(attacking_item.use_tool(src, user, 5, volume = 50) && !QDELETED(src) && cover_open == was_open)
			cover_open = !cover_open
			update_icon()
			var/turf/surface = loc
			if(isturf(surface))
				surface.levelupdate()
			to_chat(user, SPAN_NOTICE("You [cover_open ? "remove" : "refit"] the cover on [src]."))
		return TRUE

	if(attacking_item.tool_behaviour == TOOL_CABLECOIL && !cover_open)
		to_chat(user, SPAN_WARNING("You need to remove the cover before laying cable beneath [src]."))
		return TRUE

	return ..()

/obj/structure/lattice/catwalk/indoor/grate/ex_act(severity)
	switch(severity)
		if(1.0)
			qdel(src)
			return
		if(2.0)
			if(rand(1, 3) != 3 || prob(80))
				qdel(src)
				return
		if(3.0)
			if(!prob(50))
				return
		else
			return
	if(!damaged && (cover_open || !istype(src, /obj/structure/lattice/catwalk/indoor/grate/reinforced)))
		damaged = TRUE
		damage_state = "broken[rand(3, 7)]"
		update_icon()

/obj/structure/lattice/catwalk/indoor/grate/old
	rusted = TRUE

/obj/structure/lattice/catwalk/indoor/grate/damaged
	damaged = TRUE

/obj/structure/lattice/catwalk/indoor/grate/light
	icon_state = "grate_light_map"
	base_icon_state = "grate_light"
	color = COLOR_GRAY50

/obj/structure/lattice/catwalk/indoor/grate/light/old
	rusted = TRUE

/obj/structure/lattice/catwalk/indoor/grate/light/damaged
	damaged = TRUE

/obj/structure/lattice/catwalk/indoor/grate/dark
	icon_state = "grate_dark_map"
	base_icon_state = "grate_dark"
	color = COLOR_DARK_GUNMETAL

/obj/structure/lattice/catwalk/indoor/grate/dark/damaged
	damaged = TRUE

/obj/structure/lattice/catwalk/indoor/grate/dark/old
	rusted = TRUE

/obj/structure/lattice/catwalk/indoor/grate/gridded
	color = COLOR_GRAY40

/obj/structure/lattice/catwalk/indoor/grate/slate
	color = COLOR_SLATE

/obj/structure/lattice/catwalk/indoor/grate/white
	color = COLOR_WHITE

/obj/structure/lattice/catwalk/indoor/grate/reinforced
	name = "reinforced grate"
	desc = "A heavily reinforced metal grate with a removable cover."
	icon_state = "grate_reinforced_map"
	base_icon_state = "grate_reinforced"
	// Matches the blast absorption of reinforced floor turfs.
	explosion_resistance = 1

/obj/structure/lattice/catwalk/indoor/grate/reinforced/update_icon()
	. = ..()
	explosion_resistance = cover_open ? 0 : initial(explosion_resistance)

/obj/structure/lattice/catwalk/indoor/grate/smooth
	CRAFTING_RECIPE(smooth_iron_grate, list(/obj/item/stack/rods = 4), title = "smooth iron grate", time = 10, one_per_turf = TRUE, on_floor = TRUE, tool = /obj/item/weldingtool, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "smooth grate"
	icon_state = "grate_smooth_map"
	base_icon_state = "grate_smooth"

/obj/structure/lattice/catwalk/indoor/grate/smooth/light
	CRAFTING_RECIPE(light_smooth_iron_grate, list(/obj/item/stack/rods = 4), title = "light smooth iron grate", time = 10, one_per_turf = TRUE, on_floor = TRUE, tool = /obj/item/weldingtool, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "light smooth grate"
	color = COLOR_GRAY70

/obj/structure/lattice/catwalk/indoor/urban
	name = "grate"
	desc = "A metal grate."
	icon = 'icons/obj/structure/over_turf.dmi'
	icon_state = "city_grate"
	return_amount = 1
	smoothing_flags = null

/obj/structure/lattice/catwalk/indoor/tatami
	name = "tatami spread"
	desc = "A straw mat rug of some sort, frequently referred to as a tatami."
	icon = 'icons/obj/structure/over_turf.dmi'
	icon_state = "tatami"
	return_amount = null
	smoothing_flags = null
	footstep_sound = SFX_FOOTSTEP_CARPET

/obj/structure/lattice/catwalk/indoor/planks
	name = "flooring plank"
	desc = "A ricket assortment of planks meant to be stood upon."
	icon = 'icons/obj/structure/urban/wood.dmi'
	icon_state = "plank"
	return_amount = null
	smoothing_flags = null
	footstep_sound = SFX_FOOTSTEP_WOOD

/obj/structure/lattice/catwalk/indoor/planks/opaque
	icon_state = "plank_dark"

/obj/structure/lattice/catwalk/indoor/planks/stairs
	icon_state = "plank_stairs"

/obj/structure/lattice/catwalk/indoor/planks/deep
	icon_state = "plank_deep"
