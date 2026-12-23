/obj/item/stack/barricade
	name = "metal barricade kit"
	desc = "A kit of metal, pipes, nuts, and bolts. You can make a barricade with this."
	singular_name = "barricade kit"
	max_amount = 5
	icon = 'icons/obj/barricade_stacks.dmi'
	icon_state = "steel-kit"
	w_class = WEIGHT_CLASS_SMALL
	matter = list(MATERIAL_STEEL = SHEET_MATERIAL_AMOUNT * 4)
	var/barricade_type = /obj/structure/barricade/metal
	var/build_sound = 'sound/effects/clang.ogg'

/// Shared deployment path for kits, bag stacks and snow. Consume materials only after placement is revalidated.
/obj/item/stack/proc/deploy_barricade(mob/living/user, barricade_path, required_amount, delay, build_sound, bag_amount = null)
	var/turf/T = get_turf(user)
	var/direction = user.dir
	if(user.loc != T || !can_place_barricade(T, direction))
		balloon_alert(user, "can't build here")
		return FALSE
	if(!can_use(required_amount))
		balloon_alert(user, "not enough materials")
		return FALSE
	if(ispath(barricade_path, /obj/structure/barricade/snow) && !T.is_fortification_snow())
		balloon_alert(user, "needs snow-covered ground")
		return FALSE

	SEND_SIGNAL(user, COMSIG_GET_CRAFTING_MODIFIERS, &delay)
	balloon_alert_to_viewers("assembling barricade...")
	if(!do_after(user, delay, T, DO_REPAIR_CONSTRUCT) || QDELETED(src) || user.loc != T || user.get_active_hand() != src || !user.can_use_held_item(src) || !can_place_barricade(T, direction))
		return FALSE
	if(ispath(barricade_path, /obj/structure/barricade/snow) && !T.is_fortification_snow())
		return FALSE
	if(!use(required_amount))
		return FALSE

	var/obj/structure/barricade/cade = new barricade_path(T, user, direction, bag_amount)
	cade.add_fingerprint(user)
	if(build_sound)
		playsound(cade, build_sound, 40)
	return TRUE

/obj/item/stack/barricade/attack_self(mob/living/user)
	add_fingerprint(user)
	deploy_barricade(user, barricade_type, 1, 3 SECONDS, build_sound)

/obj/item/stack/barricade/random/Initialize(mapload)
	. = ..()
	amount = rand(1, 5)
	update_icon()

/obj/item/stack/barricade/full/Initialize(mapload)
	. = ..()
	amount = 5
	update_icon()

/obj/item/stack/barricade/plasteel
	name = "plasteel barricade kit"
	desc = "A kit of plasteel, pipes, nuts, and bolts. You can make a barricade with this."
	matter = list(MATERIAL_PLASTEEL = SHEET_MATERIAL_AMOUNT * 8)
	barricade_type = /obj/structure/barricade/plasteel
	icon_state = "plasteel-kit"

/obj/item/stack/barricade/plasteel/random/Initialize(mapload)
	. = ..()
	amount = rand(1, 5)
	update_icon()

/obj/item/stack/barricade/plasteel/full/Initialize(mapload)
	. = ..()
	amount = 5
	update_icon()

/obj/item/stack/barricade/wood
	name = "wooden barricade kit"
	desc = "A kit of wooden planks, nails, and probably something to use as a hammer. You can make a barricade with this."
	matter = list(MATERIAL_WOOD = SHEET_MATERIAL_AMOUNT * 5)
	barricade_type = /obj/structure/barricade/wooden
	icon_state = "wood-kit"
	build_sound = 'sound/effects/woodhit.ogg'

/obj/item/stack/barricade/wood/random/Initialize(mapload)
	. = ..()
	amount = rand(1,5)
	update_icon()

/obj/item/stack/barricade/wood/full/Initialize(mapload)
	. = ..()
	amount = 5
	update_icon()

/// Common stack behavior for deployable bag barricades.
ABSTRACT_TYPE(/obj/item/stack/fortification_bag)
	var/barricade_path
	var/bag_icon_prefix
	var/deployment_time = 3 SECONDS

/obj/item/stack/fortification_bag/attack_self(mob/living/user)
	add_fingerprint(user)
	var/build_amount = min(get_amount(), 5)
	if(build_amount > 0)
		deploy_barricade(user, barricade_path, build_amount, deployment_time, 'sound/weapons/Genhit.ogg', build_amount)

/obj/item/stack/fortification_bag/update_icon()
	. = ..()
	if(bag_icon_prefix)
		var/variant = clamp(ceil(amount / (max_amount / 3)), 1, 3)
		icon_state = "[bag_icon_prefix]_[variant]"

/obj/item/stack/liquidbags
	parent_type = /obj/item/stack/fortification_bag
	name = "liquid bags"
	desc = "Bags filled with non-Newtonian liquid for the creation of barricades."
	singular_name = "liquid bag"
	max_amount = 50
	icon = 'icons/obj/item/stacks/liquidbag.dmi'
	icon_state = "liquidbags_1"
	bag_icon_prefix = "liquidbags"
	w_class = WEIGHT_CLASS_SMALL
	matter = list(MATERIAL_CLOTH = SHEET_MATERIAL_AMOUNT / 5, MATERIAL_PLASTIC = SHEET_MATERIAL_AMOUNT / 4)
	stacktype = /obj/item/stack/liquidbags
	barricade_path = /obj/structure/barricade/liquid

/obj/item/stack/liquidbags/half_full
	amount = 25

/obj/item/stack/liquidbags/full
	amount = 50

/obj/item/stack/sandbags_empty
	name = "empty sandbags"
	desc = "Empty cloth bags for filling with loose sand, earth or snow."
	singular_name = "empty sandbag"
	icon = 'icons/obj/item/stacks/sandbag.dmi'
	icon_state = "sandbag_stack"
	icon_has_variants = TRUE
	w_class = WEIGHT_CLASS_SMALL
	max_amount = 50
	stacktype = /obj/item/stack/sandbags_empty
	matter = list(MATERIAL_CLOTH = SHEET_MATERIAL_AMOUNT / 5)

/obj/item/stack/sandbags_empty/full
	amount = 50

/obj/item/stack/sandbags_empty/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use a shovel on these while standing on suitable loose ground, or fill them with a stack of snow."

/obj/item/stack/sandbags_empty/item_interaction(mob/living/user, obj/item/tool, list/modifiers)
	. = ..()
	if(. || user.a_intent == I_HURT || !tool.is_shovel())
		return
	var/turf/T = get_turf(user)
	if(!T || !T.is_fortification_fill())
		balloon_alert(user, "needs loose ground")
		return ITEM_INTERACT_SUCCESS
	balloon_alert_to_viewers("filling bags...")
	if(!tool.use_tool(src, user, 2 SECONDS, volume = 40) || QDELETED(src) || get_turf(user) != T || !T.is_fortification_fill())
		return ITEM_INTERACT_SUCCESS
	var/fill_amount = min(get_amount(), 5)
	// Snow is gathered in finite quantities; do not bypass the snow collection limit.
	if(T.is_fortification_snow())
		fill_amount = min(fill_amount, T.fortification_snow_remaining)
	if(fill_amount <= 0)
		balloon_alert(user, "no loose snow left")
		return ITEM_INTERACT_SUCCESS
	if(use(fill_amount))
		if(T.is_fortification_snow())
			T.fortification_snow_remaining -= fill_amount
		var/obj/item/stack/sandbags/bags = new(T, fill_amount)
		bags.add_to_stacks(user)
	return ITEM_INTERACT_SUCCESS

/obj/item/stack/sandbags_empty/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/stack/snow) && user.a_intent != I_HURT)
		var/obj/item/stack/snow/snow = attacking_item
		var/fill_amount = min(get_amount(), snow.get_amount())
		if(fill_amount > 0 && can_use(fill_amount) && snow.use(fill_amount))
			use(fill_amount)
			var/obj/item/stack/sandbags/bags = new(get_turf(user), fill_amount)
			bags.add_to_stacks(user)
		return TRUE
	return ..()

/obj/item/stack/sandbags
	parent_type = /obj/item/stack/fortification_bag
	name = "filled sandbags"
	desc = "Heavy cloth bags filled with earth for constructing barricades."
	singular_name = "sandbag"
	icon = 'icons/obj/item/stacks/sandbag.dmi'
	icon_state = "sandbag_pile_1"
	bag_icon_prefix = "sandbag_pile"
	w_class = WEIGHT_CLASS_NORMAL
	max_amount = 25
	stacktype = /obj/item/stack/sandbags
	barricade_path = /obj/structure/barricade/sand
	deployment_time = 5 SECONDS
	matter = list(MATERIAL_CLOTH = SHEET_MATERIAL_AMOUNT / 5, MATERIAL_SAND = SHEET_MATERIAL_AMOUNT * 0.8)

/obj/item/stack/sandbags/full
	amount = 25

/obj/item/stack/sandbags/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use the stack in your hand to build a barricade of up to five bags. Add spare bags to existing barricades."

/obj/item/stack/sandbags/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use in your hand with harm intent to empty a bag."

/obj/item/stack/sandbags/attack_self(mob/living/user)
	if(user.a_intent != I_HURT)
		return ..()
	if(do_after(user, 0.5 SECONDS, src, DO_REPAIR_CONSTRUCT) && !QDELETED(src) && user.get_active_hand() == src && user.can_use_held_item(src) && use(1))
		var/obj/item/stack/sandbags_empty/bag = new(get_turf(user), 1)
		bag.add_to_stacks(user)
	return TRUE

/obj/item/stack/snow
	parent_type = /obj/item/stack/material
	name = "snow"
	desc = "Loose snow ready to be packed into a berm."
	singular_name = "pile of snow"
	default_type = MATERIAL_SNOW
	icon = 'icons/obj/item/stacks/materials.dmi'
	icon_state = "sheet-snow"
	icon_has_variants = TRUE
	w_class = WEIGHT_CLASS_HUGE
	max_amount = 25
	stacktype = /obj/item/stack/snow
	force = 0
	throwforce = 1
	throw_range = 1
	recyclable = FALSE

/obj/item/stack/snow/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Craft a snowball from one pile of snow, or build a snow berm from five piles while standing on snow-covered ground."

/obj/item/stack/snow/produce_recipe(datum/stack_recipe/recipe, quantity, mob/user)
	if(recipe.result_type == /obj/structure/barricade/snow)
		if(quantity == 1)
			deploy_barricade(user, recipe.result_type, recipe.req_amount, recipe.time, SFX_SHOVEL)
		return
	return ..()
