/obj/structure/mirror
	name = "mirror"
	desc = "A SalonPro Nano-Mirror(TM) brand mirror! The leading technology in hair salon products, utilizing nano-machinery to style your hair just right."
	icon = 'icons/obj/watercloset.dmi'
	icon_state = "mirror"
	density = 0
	anchored = 1
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED
	var/shattered = 0

	/// Visual object for handling the viscontents
	var/datum/weakref/ref
	vis_flags = VIS_HIDE
	var/timerid = null

/obj/structure/mirror/Initialize()
	. = ..()
	var/obj/effect/reflection/reflection = new(src.loc)
	reflection.setup_visuals(src)
	ref = WEAKREF(reflection)

	GLOB.entered_event.register(loc, reflection, TYPE_PROC_REF(/obj/effect/reflection, update_reflections))
	GLOB.exited_event.register(loc, reflection, TYPE_PROC_REF(/obj/effect/reflection, remove_reflection))

/obj/structure/mirror/Destroy()
	var/obj/effect/reflection/reflection = ref.resolve()
	if(istype(reflection))
		GLOB.entered_event.unregister(loc, reflection)
		GLOB.exited_event.unregister(loc, reflection)
		qdel(reflection)
		ref = null
	return ..()

/obj/structure/mirror/attack_hand(mob/user as mob)
	if(shattered)
		return

	if(user.mind)
		var/datum/vampire/vampire = user.mind.antag_datums[MODE_VAMPIRE]
		if(vampire && !(vampire.status & VAMP_ISTHRALL))
			to_chat(user, SPAN_NOTICE("Your reflection appears distorted on the surface of \the [src]."))

	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.change_appearance(APPEARANCE_ALL_HAIR, H, FALSE, ui_state = GLOB.default_state, state_object = src)

/obj/structure/mirror/proc/shatter()
	if(shattered)	return
	shattered = 1
	icon_state = "mirror_broke"
	playsound(src, SFX_BREAK_GLASS, 70, 1)
	desc = "Oh no, seven years of bad luck!"

	var/obj/effect/reflection/reflection = ref.resolve()
	if(istype(reflection))
		reflection.alpha_icon_state = "mirror_mask_broken"
		reflection.update_mirror_filters()


/obj/structure/mirror/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(prob(hitting_projectile.get_structure_damage() * 2))
		if(!shattered)
			shatter()
		else
			playsound(src, 'sound/effects/hit_on_shattered_glass.ogg', 70, 1)

/obj/structure/mirror/attackby(obj/item/attacking_item, mob/user)
	if(shattered)
		playsound(src.loc, 'sound/effects/hit_on_shattered_glass.ogg', 70, 1)
		return

	if(prob(attacking_item.force * 2))
		visible_message(SPAN_WARNING("[user] smashes [src] with [attacking_item]!"), visible_message_flags = LOCAL_MESSAGE)
		shatter()
	else
		visible_message(SPAN_WARNING("[user] hits [src] with [attacking_item]!"), visible_message_flags = LOCAL_MESSAGE)
		playsound(src.loc, 'sound/effects/glass_hit.ogg', 70, 1)

/obj/structure/mirror/attack_generic(mob/user, damage, attack_message, environment_smash, armor_penetration, attack_flags, damage_type)

	user.do_attack_animation(src)
	if(shattered)
		playsound(src.loc, 'sound/effects/hit_on_shattered_glass.ogg', 70, 1)
		return 0

	if(damage)
		user.visible_message(SPAN_DANGER("[user] smashes [src]!"))
		shatter()
	else
		user.visible_message(SPAN_DANGER("[user] hits [src] and bounces off!"))
	return 1

/obj/effect/reflection
	name = "reflection"
	appearance_flags = KEEP_TOGETHER|TILE_BOUND|PIXEL_SCALE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vis_flags = VIS_HIDE
	layer = ABOVE_OBJ_LAYER
	var/alpha_icon = 'icons/obj/watercloset.dmi'
	var/alpha_icon_state = "mirror_mask"
	var/obj/mirror
	desc = "Why are you locked in the bathroom?"
	desc_extended = "You talking to me?"
	anchored = TRUE
	unacidable = TRUE
	blocks_emissive = EMISSIVE_BLOCK_NONE

	var/blur_filter
	/// Private visual copies, keyed by the original atom. Never render the live turf recursively.
	var/list/reflections = list()

/obj/effect/reflection/Destroy()
	STOP_PROCESSING(SSfast_process, src)
	vis_contents = null
	for(var/atom/source as anything in reflections)
		UnregisterSignal(source, COMSIG_ATOM_DIR_CHANGE)
		qdel(reflections[source])
	reflections = null
	mirror = null
	return ..()

/obj/effect/reflection/process()
	update_reflections()

/obj/effect/reflection/proc/source_direction_changed()
	SIGNAL_HANDLER
	update_reflections()

/obj/effect/reflection/proc/setup_visuals(target)
	mirror = target

	if(mirror.pixel_x > 0)
		dir = WEST
	else if (mirror.pixel_x < 0)
		dir = EAST

	if(mirror.pixel_y > 0)
		dir = SOUTH
	else if (mirror.pixel_y < 0)
		dir = NORTH

	pixel_x = mirror.pixel_x
	pixel_y = mirror.pixel_y

	blur_filter = filter(type="blur", size = 1)

	update_mirror_filters()
	START_PROCESSING(SSfast_process, src)

/obj/effect/reflection/proc/update_mirror_filters()
	filters = null

	if(!mirror)
		return

	var/matrix/M = matrix()
	if(dir == WEST || dir == EAST)
		M.Scale(-1, 1)
	else if(dir == SOUTH|| dir == NORTH)
		M.Scale(1, -1)
		pixel_y = mirror.pixel_y + 5

	transform = M

	filters += filter("type" = "alpha", "icon" = icon(alpha_icon, alpha_icon_state), "x" = 0, "y" = 0)
	update_reflections()

/obj/effect/reflection/proc/update_reflections()
	var/turf/T = get_turf(mirror)
	if(!T)
		return
	var/list/sources = list(T) + T.contents
	var/list/visible_sources = list()
	for(var/atom/source as anything in sources)
		if(QDELETED(source))
			continue
		// vis_flags belongs to turfs and movable atoms, rather than their shared /atom parent.
		var/atom/movable/movable_source = source
		if(istype(movable_source) && (movable_source.vis_flags & VIS_HIDE))
			continue
		if(source == T && (T.vis_flags & VIS_HIDE))
			continue
		// Lighting and other plane effects belong to the scene, not its reflection.
		if(ismovable(source) && source.plane != GAME_PLANE && !ismob(source))
			continue
		var/distorted = FALSE
		if(ishuman(source))
			var/mob/living/carbon/human/H = source
			var/datum/vampire/V = H.get_antag_datum(MODE_VAMPIRE)
			if(V)
				if(!(V.status & VAMP_ISTHRALL))
					continue
				distorted = TRUE
		visible_sources += source
		var/atom/movable/mirror_reflection/visual = reflections[source]
		if(!visual)
			visual = new
			reflections[source] = visual
			add_vis_contents(visual)
			RegisterSignal(source, COMSIG_ATOM_DIR_CHANGE, PROC_REF(source_direction_changed))
		if(visual.source_appearance != source.appearance || visual.distorted != distorted)
			visual.appearance = copy_reflection_appearance(source.appearance, source.plane)
			visual.source_appearance = source.appearance
			visual.distorted = distorted
			if(distorted)
				visual.filters += blur_filter
		visual.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		visual.invisibility = source.invisibility
	for(var/atom/source as anything in reflections.Copy())
		if(!(source in visible_sources))
			remove_reflection(T, source)

/obj/effect/reflection/proc/remove_reflection(turf/T, atom/source)
	var/atom/movable/mirror_reflection/visual = reflections[source]
	if(visual)
		UnregisterSignal(source, COMSIG_ATOM_DIR_CHANGE)
		remove_vis_contents(visual)
		reflections -= source
		qdel(visual)

/// Copy the visible appearance onto the mirror's plane without reusing its render target.
/// Off-plane lighting overlays must not escape the mirror mask or overwrite the original sprite's slate.
/obj/effect/reflection/proc/copy_reflection_appearance(image/source_appearance, inherited_plane)
	var/source_plane = source_appearance.plane == FLOAT_PLANE ? inherited_plane : source_appearance.plane
	var/mutable_appearance/copy = new(source_appearance)
	copy.render_target = null
	copy.appearance_flags &= ~(KEEP_APART | PLANE_MASTER)
	var/list/copied_overlays = list()
	for(var/image/overlay as anything in source_appearance.overlays)
		if(overlay.plane == FLOAT_PLANE || overlay.plane == source_plane)
			copied_overlays += copy_reflection_appearance(overlay, source_plane)
	copy.overlays = copied_overlays
	var/list/copied_underlays = list()
	for(var/image/underlay as anything in source_appearance.underlays)
		if(underlay.plane == FLOAT_PLANE || underlay.plane == source_plane)
			copied_underlays += copy_reflection_appearance(underlay, source_plane)
	copy.underlays = copied_underlays
	return copy

// These copies only exist in the mirror's visual contents, so every sprite shares its masked plane.
/atom/movable/mirror_reflection
	vis_flags = VIS_INHERIT_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blocks_emissive = EMISSIVE_BLOCK_NONE
	var/source_appearance
	var/distorted = FALSE

/obj/item/mirror
	name = "mirror"
	desc = "A SalonPro Nano-Mirror(TM) brand mirror! Now a portable version."
	icon = 'icons/obj/cosmetics.dmi'
	icon_state = "mirror"
	w_class = WEIGHT_CLASS_SMALL

/obj/item/mirror/attack_self(mob/user as mob)
	if(user.mind)
		var/datum/vampire/vampire = user.mind.antag_datums[MODE_VAMPIRE]
		if(vampire && !(vampire.status & VAMP_ISTHRALL))
			to_chat(user, SPAN_NOTICE("Your reflection appears distorted on the surface of \the [src]."))

	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.change_appearance(APPEARANCE_HAIR, H, FALSE, ui_state = GLOB.default_state, state_object = src)
