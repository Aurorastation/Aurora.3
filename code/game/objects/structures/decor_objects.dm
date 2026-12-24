// Place purely decorative objects here that doesn't fall under any specific category (legal fake objects).

ABSTRACT_TYPE(/obj/structure/decor)
	name = "base type"
	anchored = TRUE
	layer = STRUCTURE_LAYER

// ---- Ladders

/obj/structure/decor/fluff_ladder
	name = "ladder"
	icon = 'icons/obj/structures.dmi'
	icon_state = "ladder01"

/obj/structure/decor/fluff_ladder/up
	icon_state = "ladder10"

/obj/structure/decor/fluff_ladder/tall
	icon_state = "ladder11"

// ---- Suspension cable

/obj/structure/decor/suspension_cable
	name = "suspension cable"
	desc = "A lightweight, high-strength cable designed for robotic suspension."
	icon = 'icons/obj/power_cond_white.dmi'
	color = "#B6B64B"
	layer = ABOVE_HUMAN_LAYER

/obj/structure/decor/suspension_cable/right
	icon_state = "8-9"

/obj/structure/decor/suspension_cable/left
	icon_state = "4-5"

// ---- Suspension bar

/obj/structure/decor/suspension_bar
	name = "suspension bar"
	desc = "A rigid bar that holds or supports other components."
	icon = 'icons/atmos/pipes.dmi'
	icon_state = "intact"
	color = "#444444"
	layer = ABOVE_HUMAN_LAYER

// ---- Ship guns

/obj/structure/decor/fluff_francisca
	name = "compact francisca rotary gun"
	desc = "While this piece of metal resembles a Francisca-series rotary gun manufactured by Kumar Arms, it appears to have undergone some modifications. \
	It also doesn't seem to be complete."
	icon = 'icons/obj/machinery/ship_guns/francisca_compact.dmi'
	icon_state = "weapon_base"
	density = TRUE

/obj/structure/decor/ac_unit
	name = "AC unit"
	icon = 'icons/effects/city.dmi'
	icon_state = "ac"
	density = TRUE

// ------ Wall mountable decors

ABSTRACT_TYPE(/obj/structure/decor/wall_mountable)
	layer = ABOVE_DOOR_LAYER
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED
	maxhealth = 30

	var/obj/item/stack/decor/item_type_path
	var/x_offset = 0
	var/y_offset_north = 0
	var/y_offset_south = 0

/obj/structure/decor/wall_mountable/Initialize(mapload, passed_dir)
	. = ..()

	if(passed_dir)
		set_dir(passed_dir)
		pixel_x = ((dir & (NORTH|SOUTH)) ? 0 : (dir == EAST ? x_offset : -x_offset))
		pixel_y = ((dir & (NORTH|SOUTH)) ? (dir == NORTH ? y_offset_north : -y_offset_south) : 0)


/obj/structure/decor/wall_mountable/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "You can click this with <b>grab</b> intent to take the decoration off gently with some delay. With <b>harm</b> intent, you can rip it off, which will destroy it."
	. += "You can click this with a <b>wirecutter</b> to take the decoration off without delay."

// Called from `/obj/item/stack/decor/proc/try_build()`, after we have initialized
/obj/structure/decor/wall_mountable/proc/upon_spawn(mob/user)
	return

/obj/structure/decor/wall_mountable/attack_hand(mob/living/user)
	. = ..()
	if(user.a_intent == I_HURT && do_after(user, 0.5 SECOND, src, DO_DEPLOY))
		on_death()

	else if(user.a_intent == I_GRAB && item_type_path && do_after(user, 0.5 SECOND, src, DO_DEPLOY))
		remove_act(user)

/obj/structure/decor/wall_mountable/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WIRECUTTER && item_type_path)
		playsound(loc, 'sound/items/Wirecutter.ogg', 50, TRUE)
		remove_act(user)

	return ..()

/obj/structure/decor/wall_mountable/proc/remove_act(mob/user)
	var/turf/T = get_turf(user)
	var/obj/item/stack/decor/D = new item_type_path(T)

	for(var/obj/item/stack/decor/held_stack in user.get_held_items())
		if(D.transfer_to(held_stack))
			break

	if(!QDELETED(D) && !user.put_in_hands(D)) // if it got transferred to the stack, don't bother
		D.add_to_stacks(user)

	playsound(T, item_type_path.attach_sound, 10, TRUE)
	to_chat(user, SPAN_NOTICE("You carefully remove \the [src] from the wall."))
	qdel(src)

/obj/structure/decor/wall_mountable/on_death(damage, damage_flags, damage_type, armor_penetration, obj/weapon)
	playsound(loc, 'sound/items/poster_ripped.ogg', 50, TRUE)
	qdel(src)
