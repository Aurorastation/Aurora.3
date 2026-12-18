/obj/structure/barricade/snow
	CRAFTING_RECIPE(snow_berm, list(MATERIAL_SNOW = 5), time = 3 SECONDS, on_floor = TRUE)
	stack_recipe_type = /datum/stack_recipe/barricade/snow
	name = "snow berm"
	desc = "A low mound of compacted snow shaped into a protective wall."
	icon = 'icons/obj/structure/barricade/snow.dmi'
	icon_state = "snow_0"
	barricade_type = "snow"
	maxhealth = 75
	material = MATERIAL_SNOW
	coverage = 40
	stack_type = /obj/item/stack/snow
	stack_amount = 5
	build_amt = 5
	shovel_disassembly_time = 3 SECONDS
	hitsound = 'sound/weapons/Genhit.ogg'

/datum/stack_recipe/barricade/snow/check_placement(mob/living/user, direction)
	. = ..()
	if(.)
		return
	var/turf/site = user.loc
	if(!site.is_fortification_snow())
		return "Needs snow"

/datum/stack_recipe/barricade/snow/create_product(loc, dir, mob/user)
	. = ..()
	playsound(., SFX_SHOVEL, 40)

/obj/structure/barricade/snow/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Add snow to repair the berm."

/obj/structure/barricade/snow/apply_stack(mob/living/user, obj/item/stack/stack)
	return repair_with_stack(user, stack, maxhealth / stack_amount)

/obj/structure/barricade/snow/fire_act(exposed_temperature, exposed_volume)
	. = ..()
	if(exposed_temperature > material.melting_point)
		add_damage(maxhealth, 0, DAMAGE_BURN)
