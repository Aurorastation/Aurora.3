/obj/item/stack/rods
	CRAFTING_RECIPE(metal_rod, list(MATERIAL_STEEL = 1), res_amount = 2, max_res_amount = 60, tool = TOOL_HAMMER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	crafting_category = CRAFTING_CATEGORY_CONSTRUCTION
	name = "metal rod"
	desc = "Some rods. Can be used for building, or something."
	singular_name = "metal rod"
	icon_state = "rods"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	w_class = WEIGHT_CLASS_NORMAL
	force = 20
	throwforce = 15.0
	throw_speed = 5
	throw_range = 20
	drop_sound = 'sound/items/drop/metal_rod.ogg'
	pickup_sound = 'sound/items/pickup/metal_rod.ogg'
	matter = list(MATERIAL_STEEL = 937.5)
	recyclable = TRUE
	max_amount = 60
	attack_verb = list("hit", "bludgeoned", "whacked")
	lock_picking_level = 3
	stacktype = /obj/item/stack/rods
	icon_has_variants = TRUE

/obj/item/stack/rods/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Select <b>Crafting</b> in the IC tab to build with metal rods."
	. += "Left-clicking with this item on a floor without any tiles will reinforce the floor."

/obj/item/stack/rods/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use the crafting menu to reinforce glass or make a wired rod, splint or steel sheet."

/obj/item/stack/rods/Destroy()
	return ..()

/obj/item/stack/rods/full/Initialize()
	. = ..()
	amount = max_amount
	update_icon()

/obj/item/stack/rods/cyborg
	name = "metal rod synthesizer"
	desc = "A device that makes metal rods."
	gender = NEUTER
	matter = null
	uses_charge = 1
	charge_costs = list(500)
	stacktype = /obj/item/stack/rods

/obj/item/stack/barbed_wire
	CRAFTING_RECIPE(barbed_wire, list(MATERIAL_STEEL = 1), res_amount = 2, max_res_amount = 20, tool = TOOL_WIRECUTTER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	crafting_category = CRAFTING_CATEGORY_CONSTRUCTION
	name = "barbed wire"
	desc = "A spiky length of wire."
	icon = 'icons/obj/structure/barricade/misc.dmi'
	icon_state = "barbed_wire"
	singular_name = "length"
	max_amount = 50
	w_class = WEIGHT_CLASS_SMALL
	matter = list(MATERIAL_STEEL = 937.5)
	attack_verb = list("hit", "whacked", "sliced")

/obj/item/stack/barbed_wire/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Left-click with this on a barricade to apply barbed wire to it."

/obj/item/stack/barbed_wire/half_full
	amount = 25

/obj/item/stack/barbed_wire/full
	amount = 50

/obj/item/stack/chainlink_fence
	CRAFTING_RECIPE(rolled_chainlink_fencing, list(MATERIAL_STEEL = 2), max_res_amount = 10, time = 2 SECONDS, tool = TOOL_WIRECUTTER, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	crafting_category = CRAFTING_CATEGORY_CONSTRUCTION
	name = "rolled chainlink fencing"
	desc = "A rolled section of chainlink fencing, complete with lightweight support posts."
	icon = 'icons/obj/item/stacks/chainlink.dmi'
	icon_state = "chainlink2"
	singular_name = "roll"
	max_amount = 10
	w_class = WEIGHT_CLASS_NORMAL
	matter = list(MATERIAL_STEEL = 4000)

/obj/item/stack/chainlink_fence/update_icon()
	icon_state = amount <= 2 ? "chainlink2" : "chainlink1"
	return ..()

/obj/item/stack/chainlink_fence/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Activate this in-hand to spend approximately seven seconds setting up a section of fencing in the direction you are facing."

/obj/item/stack/chainlink_fence/attack_self(mob/living/user)
	add_fingerprint(user)

	if(!isturf(user.loc))
		return

	if(istype(user.loc, /turf/space))
		to_chat(user, SPAN_WARNING("The fencing must be set up on a proper surface!"))
		return

	user.visible_message(
		SPAN_NOTICE("[user] starts unrolling and setting up a section of chainlink fencing."),
		SPAN_NOTICE("You start unrolling and setting up a section of chainlink fencing.")
	)

	if(!do_after(user, 7 SECONDS, do_flags = DO_REPAIR_CONSTRUCT))
		return

	if(QDELETED(src) || amount < 1)
		return

	for(var/obj/obstacle in user.loc)
		if(obstacle.density && (!(obstacle.atom_flags & ATOM_FLAG_CHECKS_BORDER) || obstacle.dir == user.dir))
			to_chat(user, SPAN_WARNING("There is no room to set up the fencing there!"))
			return

	var/obj/structure/chainlink_fence/deployable/fence = new(user.loc)
	fence.set_dir(user.dir)
	fence.add_fingerprint(user)
	playsound(fence, 'sound/effects/barbed_wire_movement.ogg', 40, TRUE)
	user.visible_message(
		SPAN_NOTICE("[user] finishes setting up a section of chainlink fencing."),
		SPAN_NOTICE("You finish setting up a section of chainlink fencing.")
	)
	use(1)
