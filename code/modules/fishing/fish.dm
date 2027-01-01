/// A whole catch. Keep these out of /snacks/fish until filleted so a single fish can't bypass preparation.
/obj/item/caught_fish
	name = "sunfish"
	desc = "A small, round fish with a bright flank."
	icon = 'icons/obj/fishing/raw_fish.dmi'
	icon_state = "sunny"
	w_class = WEIGHT_CLASS_NORMAL
	hitsound = 'sound/effects/snap.ogg'
	/// Adult length in centimetres and mass in kilograms.
	var/average_length = 15
	var/average_mass = 0.14
	var/length_cm
	var/mass_kg
	var/fillets = 1
	var/difficulty = 10
	var/favourite_bait = /obj/item/reagent_containers/food/snacks/breadslice
	var/bottom_dweller = FALSE
	var/prized = FALSE
	var/fish_movement_type = /datum/fish_movement/zippy

/obj/item/caught_fish/Initialize(mapload, size_multiplier = 1)
	. = ..()
	item_icons = list(BP_L_HAND = icon, BP_R_HAND = icon)
	var/ratio = clamp((rand(60, 140) + rand(60, 140)) * 0.005 * size_multiplier, 0.5, 2)
	length_cm = round(average_length * ratio, 1)
	mass_kg = round(average_mass * ratio ** 3, 0.01)
	fillets = max(1, round(fillets * ratio, 1))
	if(ratio >= 1.7)
		name = "trophy [name]"
	else if(ratio >= 1.3)
		name = "large [name]"

/obj/item/caught_fish/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot, main_call)
	. = ..()
	if(. && (slot == BP_L_HAND || slot == BP_R_HAND))
		var/image/held_fish = .
		// Aurora's resting fish sit at the bottom of the tile. Azure Peak's are centered.
		held_fish.pixel_y += (icon == 'icons/mob/npc/fish.dmi' ? 5 : -4)

/obj/item/caught_fish/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "It measures [length_cm] cm and weighs [mass_kg] kg."

/obj/item/caught_fish/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Place it on a table and use a sharp tool to cut [fillets] fillet\s. Throw it back into its native waters to release it."

/obj/item/caught_fish/attackby(obj/item/attacking_item, mob/user, params)
	if(!is_sharp(attacking_item))
		return ..()
	if(!isturf(loc) || !(locate(/obj/structure/table) in loc))
		to_chat(user, SPAN_WARNING("Put \the [src] on a table first."))
		return TRUE
	user.visible_message(SPAN_NOTICE("[user] fillets \the [src]."), SPAN_NOTICE("You cut [fillets] fillet\s from \the [src]."))
	for(var/i in 1 to fillets)
		var/obj/item/reagent_containers/food/snacks/fish/fishfillet/fillet = new(loc)
		fillet.fish_type = initial(name)
		fillet.name = "[initial(name)] fillet"
	qdel(src)
	return TRUE

/obj/item/caught_fish/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum)
	. = ..()
	if(QDELETED(src) || !isturf(loc) || hit_atom != loc)
		return
	var/turf/water = loc
	var/datum/fishing_ground/ground = water.fishing_ground()
	if(!ground || ground.simulated || !(type in ground.species))
		return
	ground.release(type)
	visible_message(SPAN_NOTICE("\The [src] slips beneath the surface."))
	playsound(src, 'sound/effects/slosh.ogg', 40, TRUE)
	qdel(src)

/obj/item/caught_fish/gupper
	name = "gupper"
	desc = /mob/living/simple_animal/aquatic/fish/gupper::desc
	icon = 'icons/mob/npc/fish.dmi'
	icon_state = "gupper_rest"
	favourite_bait = /obj/item/reagent_containers/food/snacks/cheesewedge

/obj/item/caught_fish/orszi
	name = /mob/living/simple_animal/aquatic/fish/moghes::name
	desc = /mob/living/simple_animal/aquatic/fish/moghes::desc
	icon = 'icons/mob/npc/fish.dmi'
	icon_state = "fish_rest"
	favourite_bait = /obj/item/reagent_containers/food/snacks/dough

/obj/item/caught_fish/plaice
	name = "plaice"
	desc = "A flatfish with both eyes on the same side of its head."
	icon_state = "plaice"
	average_length = 40
	average_mass = 0.9
	fillets = 2
	difficulty = 15
	favourite_bait = /obj/item/reagent_containers/food/snacks/fish/raw_shrimp
	bottom_dweller = TRUE
	fish_movement_type = /datum/fish_movement/slow

/obj/item/caught_fish/cod
	name = "cod"
	desc = /mob/living/simple_animal/aquatic/fish/cod::desc
	icon_state = "cod"
	average_length = 80
	average_mass = 5.4
	fillets = 3
	difficulty = 20
	favourite_bait = /obj/item/reagent_containers/food/snacks/fish/fishfillet
	bottom_dweller = TRUE
	fish_movement_type = /datum/fish_movement/choppy

/obj/item/caught_fish/carp
	name = "carp"
	desc = "A broad freshwater fish with a pair of whiskers on each side of its mouth."
	icon_state = "carpcom"
	average_length = 60
	average_mass = 3.6
	fillets = 2
	difficulty = 20
	favourite_bait = /obj/item/reagent_containers/food/snacks/dough
	fish_movement_type = /datum/fish_movement/choppy

/obj/item/caught_fish/eel
	name = "eel"
	desc = "A long, slippery fish with a ribbon of fin running down its back."
	icon_state = "eelcom"
	average_length = 80
	average_mass = 0.9
	fillets = 2
	difficulty = 25
	favourite_bait = /obj/item/reagent_containers/food/snacks/cutlet
	bottom_dweller = TRUE

/obj/item/caught_fish/salmon
	name = "salmon"
	desc = "A powerful swimmer with a silvery belly and a spotted back."
	icon_state = "salmon"
	average_length = 70
	average_mass = 3.6
	fillets = 4
	difficulty = 25
	favourite_bait = /obj/item/reagent_containers/food/snacks/fish/raw_shrimp
	prized = TRUE
	fish_movement_type = /datum/fish_movement/accelerando

/obj/item/caught_fish/angler
	name = "anglerfish"
	desc = "An ambush predator with a small lure dangling over its jaws."
	icon_state = "anglercom"
	average_length = 80
	average_mass = 9
	fillets = 4
	difficulty = 30
	favourite_bait = /obj/item/reagent_containers/food/snacks/fish/fishfillet
	prized = TRUE
	bottom_dweller = TRUE
	fish_movement_type = /datum/fish_movement/plunger

/obj/item/caught_fish/sturgeon
	name = "sturgeon"
	desc = "A heavy, armour-plated fish with a pointed snout."
	icon_state = "sturgeon"
	average_length = 120
	average_mass = 15
	fillets = 5
	difficulty = 40
	favourite_bait = /obj/item/reagent_containers/food/snacks/cutlet
	prized = TRUE
	bottom_dweller = TRUE
	fish_movement_type = /datum/fish_movement
