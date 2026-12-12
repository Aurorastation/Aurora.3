/obj/structure/barricade/wooden
	name = "wooden barricade"
	desc = "A wall made out of wooden planks nailed together. Not very sturdy, but can provide some concealment."
	icon = 'icons/obj/structure/barricade/wooden.dmi'
	icon_state = "wooden"
	health = 100
	maxhealth = 100
	layer = OBJ_LAYER
	stack_type = /obj/item/stack/material/wood
	material = MATERIAL_WOOD
	stack_amount = 5
	build_amt = 5
	destroyed_stack_amount = 3
	hitsound = 'sound/effects/woodhit.ogg'
	destroy_sound = SFX_BREAK_WOOD
	can_change_dmg_state = 0
	barricade_type = "wooden"
	can_wire = FALSE
	metallic = FALSE

/obj/structure/barricade/wooden/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "A plank of wood can be used on this to repair damage."

/obj/structure/barricade/wooden/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/stack/material/wood))
		var/obj/item/stack/material/wood/D = attacking_item
		if(health < maxhealth)
			if(D.get_amount() < 1)
				to_chat(user, SPAN_WARNING("You need one plank of wood to repair [src]."))
				return
			visible_message(SPAN_NOTICE("[user] begins to repair [src]."), visible_message_flags = LOCAL_MESSAGE)
			if(do_after(user, 2 SECONDS, src, DO_REPAIR_CONSTRUCT) && (health < maxhealth))
				if(D.use(1))
					add_health(maxhealth*0.5)
					update_damage_state()
					visible_message(SPAN_NOTICE("[user] haphazardly repairs [src]."), visible_message_flags = LOCAL_MESSAGE)
		return

	. = ..()

/obj/structure/barricade/wooden/road
	name = "road barrier"
	desc = "A barrier made of wood. Someone didn't want you crossing this without thought."
	icon = 'icons/obj/structure/barricade/misc.dmi'
	icon_state = "roadbarrierwood"
	barricade_type = "roadbarrierwood"
	health = 50
	maxhealth = 50
