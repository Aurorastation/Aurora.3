/obj/structure/barricade/wooden
	STACK_RECIPE(wooden_barricade, MATERIAL_WOOD, "wooden barricade", time = 5 SECONDS, on_floor = TRUE, required_tool = TOOL_HAMMER)
	name = "wooden barricade"
	desc = "A wall made out of wooden planks nailed together. Not very sturdy, but can provide some concealment."
	icon = 'icons/obj/structure/barricade/wooden.dmi'
	icon_state = "wooden"
	maxhealth = 100
	layer = OBJ_LAYER
	stack_type = /obj/item/stack/material/wood
	material = MATERIAL_WOOD
	stack_amount = 5
	build_amt = 5
	destroyed_stack_amount = 3
	hitsound = 'sound/effects/woodhit.ogg'
	destroy_sound = SFX_BREAK_WOOD
	can_change_dmg_state = FALSE
	barricade_type = "wooden"
	coverage = 50

/obj/structure/barricade/wooden/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "A plank of wood can be used to repair damage."

/obj/structure/barricade/wooden/apply_stack(mob/living/user, obj/item/stack/stack)
	return repair_with_stack(user, stack, maxhealth * 0.5)

/obj/structure/barricade/wooden/road
	name = "road barrier"
	desc = "A barrier made of wood. Someone didn't want you crossing this without thought."
	icon = 'icons/obj/structure/barricade/misc.dmi'
	icon_state = "roadbarrierwood"
	barricade_type = "roadbarrierwood"
	maxhealth = 50
	coverage = 20
