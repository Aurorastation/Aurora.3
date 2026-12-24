// ------ Decoration items

ABSTRACT_TYPE(/obj/item/stack/decor)
	name = "base type, you shouldn't be seeing this!"
	max_amount = 20
	contained_sprite = FALSE
	item_flags = parent_type::item_flags | ITEM_FLAG_NO_BLUDGEON
	w_class = WEIGHT_CLASS_SMALL
	pickup_sound = 'sound/items/pickup/wrapper.ogg'
	drop_sound = 'sound/items/drop/wrapper.ogg'

	/// Sound that plays when attaching the decor to the wall.
	var/attach_sound = SFX_PAPER_WRAPPER

	/// Structure path when mounted
	var/obj/structure/decor/wall_mountable/decor_structure_path

	/// List of things the decoration can be mounted onto.
	var/static/list/mountable_surfaces = typecacheof(list(
		/turf/simulated/wall,
		/obj/structure/window/full,
		/obj/structure/machinery/door
	))

	/// Fallback transform values, when no item icon_state is defined.
	var/fallback_scale = 0.75
	var/fallback_rotation = 15
	var/fallback_pixel_x = 3
	var/fallback_pixel_y = 10

/obj/item/stack/decor/Initialize(mapload, amount)
	. = ..()

	if(decor_structure_path)
		if(!initial(stacktype)) // this is here so we don't have to assign stacktype for each .../twenty subtype by hand
			stacktype = initial(decor_structure_path.item_type_path) || stacktype

		name = initial(decor_structure_path.name)
		desc = initial(decor_structure_path.desc)

	// if there's no item icons, we commit some sprite crimes
	if(!icon_state && decor_structure_path)
		icon = initial(decor_structure_path.icon)
		icon_state = initial(decor_structure_path.icon_state)

		var/matrix/item_matrix = matrix()
		item_matrix.Scale(fallback_scale)
		item_matrix.Turn(fallback_rotation)
		item_matrix.Translate(fallback_pixel_x, fallback_pixel_y)
		transform = item_matrix

/obj/item/stack/decor/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "You can hang this on <b>walls</b>, <b>windows</b> and <b>airlocks</b> as long as you stand next to them."

// the reason why we prefer resolve_attackby() over afterattack() is, we'll never reach afterattack()
// if we click airlocks, resolve_attackby() is called before .../airlock/attackby()
/obj/item/stack/decor/resolve_attackby(atom/A, mob/user, click_parameters)
	if(!user.can_use_held_item(src))
		return TRUE

	if(!isturf(A) && A?.IsObscured())
		return TRUE

	if(user.a_intent != I_HURT && is_type_in_typecache(A, mountable_surfaces))
		try_build(A, user)
		return TRUE

	return ..()

/obj/item/stack/decor/proc/try_build(atom/target, mob/user)
	if(!decor_structure_path || !can_use(1))
		return

	if(!isturf(user.loc))
		return

	user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)

	var/mount_dir = get_dir(user, target)
	if(!(mount_dir in GLOB.cardinals))
		balloon_alert(user, "you need to stand next to the target")
		return

	var/turf/T = get_turf(user)
	for(var/obj/structure/decor/wall_mountable/existing_decor in T)
		if(existing_decor.dir == mount_dir)
			balloon_alert(user, "there is already a decor here")
			return

	if(!can_use(1) || !do_after(user, 0.5 SECONDS, target, DO_DEPLOY))
		return

	playsound(T, attach_sound, 10, TRUE)
	var/obj/structure/decor/wall_mountable/WM = new decor_structure_path(T, mount_dir)
	WM.upon_spawn(user)
	add_fingerprint(user)
	transfer_fingerprints_to(WM)
	use(1)
	return
