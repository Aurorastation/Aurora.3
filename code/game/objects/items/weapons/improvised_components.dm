/obj/item/material/butterflyconstruction
	name = "unfinished concealed knife"
	desc = "An unfinished concealed knife with loose screws."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "butterflystep1"
	w_class = WEIGHT_CLASS_SMALL
	force_divisor = 0.1
	thrown_force_divisor = 0.1

/obj/item/material/butterflyconstruction/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Use a screwdriver in the crafting menu to tighten the screws."

/obj/item/material/butterflyblade
	name = "knife blade"
	desc = "A knife blade. Unusable as a weapon without a grip."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "butterfly2"
	w_class = WEIGHT_CLASS_SMALL
	force_divisor = 0.1
	thrown_force_divisor = 0.1

/obj/item/material/butterflyhandle
	name = "concealed knife grip"
	desc = "A plasteel grip with screw fittings for a blade."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "butterfly1"
	w_class = WEIGHT_CLASS_SMALL
	force_divisor = 0.1
	thrown_force_divisor = 0.1

/obj/item/material/wirerod
	name = "wired rod"
	desc = "A rod with some wire wrapped around the top."
	icon_state = "wiredrod"
	item_state = "rods"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	force = 18
	throwforce = 10
	w_class = WEIGHT_CLASS_NORMAL
	attack_verb = list("hit", "bludgeoned", "whacked", "bonked")
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	applies_material_colour = FALSE
	var/forward_cable_color = COLOR_RED

/obj/item/material/wirerod/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Open the crafting menu to attach a tip, wirecutters or a second rod."

/obj/item/material/wirerod/Initialize(mapload, var/material_key, var/cable_color)
	. = ..()
	if(!cable_color)
		cable_color = COLOR_RED
	forward_cable_color = cable_color
	var/image/I = image(icon, null, "wiredrod_cable")
	I.appearance_flags = RESET_COLOR
	I.color = cable_color
	AddOverlays(I)

/obj/item/material/shaft
	name = "shaft"
	desc = "A large stick, you could probably attach something to it."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "shaft"
	item_state = "rods"
	force = 11
	throwforce = 3
	w_class = WEIGHT_CLASS_BULKY
	attack_verb = list("hit", "bludgeoned", "whacked", "bonked")
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_WOOD

/obj/item/material/spearhead
	name = "spearhead"
	desc = "A pointy spearhead, not really useful without a shaft."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "spearhead"
	force = 11
	throwforce = 5
	w_class = WEIGHT_CLASS_SMALL
	attack_verb = list("attacked", "poked")
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_STEEL

/obj/item/material/woodenshield
	name = "shield donut"
	desc = "A wooden disc. Unusable as a shield without metal. Don't eat this."
	icon = 'icons/obj/square_shield.dmi'
	icon_state = "shield_fitting_inner"
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_WOOD

/obj/item/material/shieldbits
	name = "shield fittings"
	desc = "A metal ring and boss, fitting for a buckler."
	icon = 'icons/obj/square_shield.dmi'
	icon_state = "shield_fitting_outer"
	force_divisor = 0.1
	thrown_force_divisor = 0.1
	default_material = MATERIAL_STEEL

/obj/item/woodcirclet
	name = "wood circlet"
	desc = "A small wood circlet for making a flower crown."
	icon = 'icons/obj/weapons_build.dmi'
	icon_state = "woodcirclet"
	item_state = "woodcirclet"
	w_class = WEIGHT_CLASS_SMALL
