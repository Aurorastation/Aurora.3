

/obj/item/reagent_containers/food/drinks/drinkingglass
	name = "glass"
	desc = "Your standard drinking glass."
	icon_state = "glass_empty"
	item_state = "glass_empty"
	amount_per_transfer_from_this = 5
	volume = 30
	unacidable = TRUE //glass
	center_of_mass = list("x"=16, "y"=10)
	drop_sound = 'sound/items/drop/drinkglass.ogg'
	pickup_sound = 'sound/items/pickup/drinkglass.ogg'
	matter = list(MATERIAL_GLASS = 300)
	fragile = 2

/obj/item/reagent_containers/food/drinks/drinkingglass/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "To toast with someone, aim for the right or left hand and click them on help intent with the glass in hand. They must be holding a glass in the targeted hand."
	. += "Characters with high bartending skill can click on a drink with a spoon to stir it, improving the quality of the drink and the morale boost it provides."

/obj/item/reagent_containers/food/drinks/drinkingglass/update_icon()
	. = ..()
	var/singleton/reagent/primary = reagents.get_primary_reagent_decl()
	icon_state = primary ? (primary.glass_icon_state || "nothing") : initial(icon_state)

/obj/item/reagent_containers/food/drinks/drinkingglass/on_reagent_change()
	. = ..()
	var/singleton/reagent/R = reagents.get_primary_reagent_decl()
	if(R)
		name = R.glass_name || "glass of something"
		desc = R.glass_desc || "You can't really tell what this is."
		center_of_mass = R.glass_center_of_mass || list("x"=16, "y"=10)
	else
		item_state = "glass_empty"
		name = "glass"
		desc = "Your standard drinking glass."
		center_of_mass = list("x"=16, "y"=10)

/obj/item/reagent_containers/food/drinks/drinkingglass/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/material/kitchen/utensil/spoon))
		var/datum/component/skill/bartending/bar_skill = user.GetComponent(BARTENDING_SKILL_COMPONENT)
		if (bar_skill)
			var/drink_moodlet_value = 5 * bar_skill.skill_level
			var/drink_quality = rand(1, 20) + 3 * bar_skill.skill_level
			if (!isnull(drink_moodlet_value))
				src.visible_message(SPAN_NOTICE("[visual_actor(user)] stirs \the [src] with \the [attacking_item]."), visible_message_flags = LOCAL_MESSAGE)
				src.LoadComponent(/datum/component/drink_moodlet_provider, drink_moodlet_value, FALSE, drink_quality)
	return ..()

/obj/item/reagent_containers/food/drinks/drinkingglass/afterattack(var/atom/target, var/mob/user, var/proximity, var/params)
	if(ishuman(target) && user.a_intent == I_HELP && (user.zone_sel.selecting == BP_L_HAND || user.zone_sel.selecting == BP_R_HAND))
		if(!user.Adjacent(target))
			return
		var/mob/living/carbon/human/H = target
		var/obj/item/reagent_containers/food/drinks/drinkingglass/glass = H.get_held_type(/obj/item/reagent_containers/food/drinks/drinkingglass)
		if(!use_check(H))
			to_chat(user, SPAN_WARNING("[H.get_name_for(user)] is in no condition to perform a toast!"))
			return
		else if(!glass)
			to_chat(user, SPAN_WARNING("[H.get_name_for(user)] needs to be holding a glass to perform a toast."))
			return
		else
			user.visible_message("<b>[visual_actor(user)]</b> holds \the [src] out for a toast with [visual_actor(H)].")
			if(tgui_alert(H, "[user.get_name_for(H)] wants to do a toast with you. Will you accept it?", , list("Yes", "No")) == "No")
				H.visible_message("<b>[visual_actor(H)]</b> pushes [visual_actor(user)]'s hand away.")
				return
			if(!user.Adjacent(H))
				to_chat(user, SPAN_WARNING("You need to remain next to [H.get_name_for(user)]!"))
				to_chat(H, SPAN_WARNING("You need to remain next to [user.get_name_for(H)]!"))
				return
			user.visible_message("<b>[visual_actor(user)]</b> clinks \the [src] with [visual_actor(H)]'s [glass.name].")
			playsound(user.loc, pick('sound/items/glass_clink_1.ogg', 'sound/items/glass_clink_2.ogg', 'sound/items/glass_clink_3.ogg'), 50, 0, vary = FALSE)
			return
	..()

// for /obj/structure/machinery/vending/sovietsoda
/obj/item/reagent_containers/food/drinks/drinkingglass/soda
	reagents_to_add = list(/singleton/reagent/drink/sodawater = 50)

/obj/item/reagent_containers/food/drinks/drinkingglass/cola
	reagents_to_add = list(/singleton/reagent/drink/space_cola = 50)
