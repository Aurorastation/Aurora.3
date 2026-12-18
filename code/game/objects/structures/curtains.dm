/obj/structure/curtain
	crafting_category = CRAFTING_CATEGORY_FURNITURE
	STACK_RECIPE(white_curtain, MATERIAL_CLOTH, "white curtain", time = 10, required_tool = CRAFTING_TOOL_SHARP)
	name = "curtain"
	icon = 'icons/obj/curtain.dmi'
	icon_state = "closed"
	layer = ABOVE_WINDOW_LAYER
	opacity = 1
	density = 0
	anchored = TRUE //curtains start secured in place
	build_amt = 2
	var/manipulating = FALSE //prevents queuing up multiple deconstructs and returning a bunch of cloth
	var/curtain_material = MATERIAL_CLOTH

/obj/structure/curtain/Initialize()
	. = ..()
	material = SSmaterials.get_material_by_id(curtain_material)
	AddComponent(/datum/component/turf_hand)

/obj/structure/curtain/open
	icon_state = "open"
	layer = ABOVE_HUMAN_LAYER
	opacity = 0

/obj/structure/curtain/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(hitting_projectile.damage > 0)
		visible_message(SPAN_WARNING("[hitting_projectile] tears [src] down!"), visible_message_flags = LOCAL_MESSAGE)
		qdel(src)

/obj/structure/curtain/attack_hand(mob/user)
	playsound(get_turf(loc), 'sound/effects/curtain.ogg', 15, 1, -5)
	toggle()
	..()

/obj/structure/curtain/attack_ai(mob/user)
	if(istype(user, /mob/living/silicon/robot) && Adjacent(user)) // Robots can open/close it, but not the AI.
		attack_hand(user)

/obj/structure/curtain/attackby(obj/item/attacking_item, mob/user)

	if(attacking_item.tool_behaviour == TOOL_WIRECUTTER || attacking_item.sharp && !attacking_item.noslice)
		if(manipulating)	return
		manipulating = TRUE
		visible_message(SPAN_NOTICE("[user] begins cutting down \the [src]."),
					SPAN_NOTICE("You begin cutting down \the [src]."), visible_message_flags = LOCAL_MESSAGE)
		if(!attacking_item.use_tool(src, user, 30, volume = 50))
			manipulating = FALSE
			return
		visible_message(SPAN_NOTICE("[user] cuts down \the [src]."),
					SPAN_NOTICE("You cut down \the [src]."), visible_message_flags = LOCAL_MESSAGE)
		dismantle()

	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER) //You can anchor/unanchor curtains
		anchored = !anchored
		var/obj/structure/curtain/C
		for(C in src.loc)
			if(C != src && C.anchored) //Can't secure more than one curtain in a tile
				to_chat(user, "There is already a curtain secured here!")
				return
		attacking_item.play_tool_sound(get_turf(src), 50)
		visible_message(SPAN_NOTICE("\The [src] has been [anchored ? "secured in place" : "unsecured"] by \the [user]."), visible_message_flags = LOCAL_MESSAGE)

/obj/structure/curtain/proc/toggle()
	src.set_opacity(!src.opacity)
	if(opacity)
		icon_state = "closed"
		layer = ABOVE_HUMAN_LAYER
	else
		icon_state = "open"
		layer = ABOVE_WINDOW_LAYER

/obj/structure/curtain/black
	STACK_RECIPE(black_curtain, MATERIAL_CLOTH, "black curtain", time = 10, required_tool = CRAFTING_TOOL_SHARP)
	name = "black curtain"
	color = "#222222"

/obj/structure/curtain/gray
	name = "gray curtain"
	color = COLOR_GRAY20

/obj/structure/curtain/open/gray
	name = "gray curtain"
	color = COLOR_GRAY20

/obj/structure/curtain/medical
	name = "plastic curtain"
	color = "#B8F5E3"
	anchored = FALSE
	alpha = 200
	curtain_material = MATERIAL_PLASTIC

/obj/structure/curtain/open/medical
	name = "plastic curtain"
	color = "#B8F5E3"
	anchored = FALSE
	alpha = 200
	curtain_material = MATERIAL_PLASTIC

/obj/structure/curtain/open/bed
	STACK_RECIPE(bed_curtain, MATERIAL_CLOTH, "bed curtain", time = 10, required_tool = CRAFTING_TOOL_SHARP)
	name = "bed curtain"
	color = "#854636"

/obj/structure/curtain/open/privacy
	STACK_RECIPE(privacy_curtain, MATERIAL_CLOTH, "privacy curtain", time = 10, required_tool = CRAFTING_TOOL_SHARP)
	name = "privacy curtain"
	color = "#B8F5E3"
	anchored = FALSE

/obj/structure/curtain/open/shower
	STACK_RECIPE(shower_curtain, MATERIAL_CLOTH, "shower curtain", time = 10, required_tool = CRAFTING_TOOL_SHARP)
	name = "shower curtain"
	color = "#ACD1E9"
	alpha = 200

/obj/structure/curtain/open/shower/engineering
	STACK_RECIPE(orange_shower_curtain, MATERIAL_CLOTH, "orange shower curtain", time = 10, required_tool = CRAFTING_TOOL_SHARP)
	color = "#FFA500"

/obj/structure/curtain/open/shower/security
	STACK_RECIPE(red_shower_curtain, MATERIAL_CLOTH, "red shower curtain", time = 10, required_tool = CRAFTING_TOOL_SHARP)
	color = "#AA0000"

/obj/structure/curtain/open/bar
	name = "curtain"
	color = "#792f27"
	icon_state = "open"

/obj/structure/curtain/open/bar/toggle()
	src.set_opacity(!src.opacity)
	if(opacity)
		icon_state = "closed"
		layer = ABOVE_ABOVE_HUMAN_LAYER
	else
		icon_state = "open"
		layer = ABOVE_ABOVE_HUMAN_LAYER
