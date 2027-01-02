/obj/item/flashlight/flare
	name = "flare"
	desc = "A red standard-issue flare. There are instructions on the side reading 'twist cap off, make light'."
	w_class = WEIGHT_CLASS_TINY
	light_range = 5 // Pretty bright.
	light_power = 6
	light_color = LIGHT_COLOR_FLARE //"#E58775"
	icon_state = "flare"
	item_state = "flare"
	action_button_name = null //just pull it manually, neckbeard.
	var/fuel = 0
	var/on_damage = 7
	var/produce_heat = 1500
	power_use = FALSE
	activation_sound = 'sound/items/flare.ogg'
	toggle_sound = null
	drop_sound = 'sound/items/drop/gloves.ogg'
	pickup_sound = 'sound/items/pickup/gloves.ogg'
	light_system = MOVABLE_LIGHT

/obj/item/flashlight/flare/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Left-click \the [src] in-hand to activate it."

/obj/item/flashlight/flare/Initialize()
	. = ..()
	fuel = rand(12 MINUTES, 15 MINUTES)

/obj/item/flashlight/flare/process()
	if(produce_heat)
		var/turf/pos = get_turf(src)
		if(pos)
			pos.hotspot_expose(produce_heat, 5)
	fuel = max(fuel - 1, 0)
	if(!fuel || !on)
		STOP_PROCESSING(SSprocessing, src)
		turn_off()
		update_damage()
		if(!fuel)
			src.icon_state = "[initial(icon_state)]-empty"

/obj/item/flashlight/flare/update_icon()
	..()
	set_thermal_signature(on && produce_heat ? produce_heat : null)
	item_state = icon_state
	if(ismob(src.loc))
		var/mob/H = src.loc
		H.update_inv_hands()

/obj/item/flashlight/flare/attack_self(mob/user)
	// Usual checks
	if(!fuel)
		to_chat(user, SPAN_WARNING("\The [src] is spent."))
		return
	if(on)
		return
	. = ..()
	// All good, turn it on.
	if(.)
		activate(user)
		update_damage()
		START_PROCESSING(SSprocessing, src)
		update_icon()

/obj/item/flashlight/flare/proc/activate(mob/user)
	if(istype(user))
		user.visible_message(
			SPAN_NOTICE("\The [user] activates the flare."),
			SPAN_NOTICE("You twist the cap off the flare, activating it!"),
			SPAN_NOTICE("You hear a flare sparking to life.")
		)

/obj/item/flashlight/flare/proc/turn_off()
	on = FALSE
	visible_message(
		SPAN_NOTICE("\The [src] sputters out."),
		visible_message_flags = LOCAL_MESSAGE
	)
	update_icon()
	set_light_on(on)

/obj/item/flashlight/flare/proc/update_damage()
	if(on)
		force = on_damage
		damtype = "fire"
	else
		force = initial(force)
		damtype = initial(damtype)

/obj/item/flashlight/flare/damage_flags()
	. = ..()
	if(on && damtype == DAMAGE_BURN)
		. |= DAMAGE_FLAG_FIRE

/obj/item/flashlight/flare/torch
	CRAFTING_RECIPE(torch, list(/obj/item/torch = 1, /obj/item/reagent_containers/glass/rag = 1))
	name = "torch"
	desc = "A rustic source of light."
	w_class = WEIGHT_CLASS_BULKY
	light_range = 2
	light_power = 3
	light_color = LIGHT_COLOR_FIRE
	icon_state = "torch"
	item_state = "torch"
	produce_heat = 1000
	on_damage = 10

	drop_sound = 'sound/items/drop/woodweapon.ogg'
	pickup_sound = 'sound/items/pickup/woodweapon.ogg'

/obj/item/flashlight/flare/torch/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Click on a source of flame with the torch to light it."

/obj/item/flashlight/flare/torch/attack_self(mob/user)
	if (on)
		turn_off()
		update_damage()
		user.visible_message("<b>[user]</b> extinguishes \the [src].", SPAN_NOTICE("You extinguish \the [src]."))
	return

/obj/item/flashlight/flare/torch/update_icon()
	..()
	item_state = icon_state
	if(ismob(src.loc))
		var/mob/H = src.loc
		H.update_inv_hands()

/obj/item/flashlight/flare/torch/proc/light(mob/user)
	user.visible_message(SPAN_NOTICE("\The [user] lights \the [src]."),	SPAN_NOTICE("You light \the [src]."))
	force = on_damage
	damtype = "fire"
	on = TRUE
	set_light_on(on)
	START_PROCESSING(SSprocessing, src)
	update_icon()

/obj/item/flashlight/flare/torch/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.isFlameSource() && !on && fuel)
		light(user)
	else
		..()

/obj/item/flashlight/flare/torch/isFlameSource()
	return on

/obj/item/flashlight/flare/torch/process()
	var/turf/pos = get_turf(src)
	if(pos)
		pos.hotspot_expose(produce_heat, 5)
	fuel = max(fuel - 1, 0)
	if(!fuel || !on)
		STOP_PROCESSING(SSprocessing, src)
		turn_off()
		update_damage()
		if(!fuel)
			var/obj/item/torch/T = new(pos)
			if(ismob(src.loc))
				var/mob/H = src.loc
				H.put_in_hands(T)
			qdel(src)

/obj/item/torch
	CRAFTING_RECIPE(torch_handle_wood, list(MATERIAL_WOOD = 3), time = 5, tool = CRAFTING_TOOL_BLADE)
	CRAFTING_RECIPE(torch_handle_branch, list(MATERIAL_WOOD_BRANCH = 1), time = 15)
	crafting_category = CRAFTING_CATEGORY_LIGHTING
	name = "torch handle"
	desc = "A torch handle without its head."
	w_class = WEIGHT_CLASS_NORMAL
	icon_state = "torch-empty"
	item_state = "torch-empty"
	icon = 'icons/obj/lighting.dmi'
	contained_sprite = TRUE
	drop_sound = 'sound/items/drop/woodweapon.ogg'
	pickup_sound = 'sound/items/pickup/woodweapon.ogg'

/obj/item/flashlight/flare/torch/stick
	name = "flaming stick"
	desc = "How exciting!"
	light_range = 1.5
	light_power = 1
	produce_heat = 400

/obj/item/flashlight/flare/torch/stick/Initialize()
	. = ..()
	fuel = rand(30, 45)
	on = TRUE
	START_PROCESSING(SSprocessing, src)
	update_icon()

/obj/item/flashlight/flare/torch/stick/turn_off()
	visible_message("\The [src] burns out.", visible_message_flags = LOCAL_MESSAGE)
	new /obj/effect/decal/cleanable/ash(get_turf(src))
	qdel(src)
