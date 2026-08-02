/datum/ai_holder/simple_animal/passive/ice_tunneler

/datum/ai_holder/simple_animal/passive/ice_tunneler/handle_special_strategical()
	var/mob/living/simple_animal/ice_tunneler/tunneler = holder
	if(tunneler.eggsleft > 0 && tunneler.gender == FEMALE && prob(3))
		tunneler.AILayEgg()

/mob/living/simple_animal/ice_tunneler
	ai_holder_type = /datum/ai_holder/simple_animal/passive/ice_tunneler
	name = "sfahn'nfran"
	desc = "An egg producing beast from Adhomai. It is known for burrowing in ice and snow. Its name translates to \"Ice Tunneler\"."
	icon = 'icons/mob/npc/adhomai.dmi'
	icon_state = "tunneler_f"
	icon_living = "tunneler_f"
	icon_dead = "tunneler_f_dead"
	speak = list("Fiiiiiii!")
	speak_emote = list("whistles")
	emote_hear = list("whistles loudly")
	emote_see = list("whistles")
	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	meat_amount = 2
	organ_names = list("head", "chest", "right fore leg", "left fore leg", "right rear leg", "left rear leg")
	hunger_enabled = FALSE
	canbrush = TRUE
	faction = "Adhomai"
	gender = FEMALE
	maxhealth = 50
	health = 50
	mob_size = 5
	var/eggsleft = 0

/mob/living/simple_animal/ice_tunneler/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/ice_tunneler/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/reagent_containers/food/snacks/grown)) //feedin' dem chickens
		var/obj/item/reagent_containers/food/snacks/grown/G = attacking_item
		if(G.seed && G.seed.kitchen_tag == "nfrihi")
			if(!stat && eggsleft < 8)
				user.visible_message(
					SPAN_NOTICE("\The [user] feeds \the [attacking_item] to \the [name]! It whistles happily."),
					SPAN_NOTICE("You feed \the [attacking_item] to \the [name]! It whistles happily."),
					"You hear a cluck.")
				user.drop_from_inventory(attacking_item,get_turf(src))
				qdel(attacking_item)
				eggsleft += rand(1, 4)
			else
				to_chat(user, "\The [name] doesn't seem hungry!")
		else
			to_chat(user, "\The [name] doesn't seem interested in that.")
	else
		..()

/mob/living/simple_animal/ice_tunneler/proc/AILayEgg()
	visible_message("[src] lays an egg.")
	eggsleft--
	var/obj/item/reagent_containers/food/snacks/egg/ice_tunnelers/egg = new(get_turf(src))
	egg.fertilize()
	egg.pixel_x = rand(-6, 6)
	egg.pixel_y = rand(-6, 6)

/mob/living/simple_animal/ice_tunneler/male
	icon_state = "tunneler_m"
	icon_living = "tunneler_m"
	icon_dead = "tunneler_m_dead"
	gender = MALE

/mob/living/simple_animal/ice_tunneler/baby
	name = "sfahn'nfran chick"
	icon_state = "tunneler_baby"
	icon_living = "tunneler_baby"
	icon_dead = "tunneler_baby_dead"
	maxhealth = 10
	health = 10
	mob_size = 2
	meat_amount = 1

/mob/living/simple_animal/fatshouter
	name = "n'hanzafu"
	desc = "An adhomian animal known for its production of milk and wool. Known as a \"Fatshouter\" in Ceti Basic."
	icon = 'icons/mob/npc/adhomai.dmi'
	icon_state = "fatshouter_f"
	icon_living = "fatshouter_f"
	icon_dead = "fatshouter_f_dead"
	speak_emote = list("brays")
	emote_hear = list("brays")
	emote_see = list("shakes its head")
	speak_chance = 1
	turns_per_move = 5
	meat_amount = 30
	organ_names = list("head", "chest", "right fore leg", "left fore leg", "right rear leg", "left rear leg")
	response_help  = "pets"
	response_disarm = "gently pushes aside"
	response_harm   = "kicks"
	attacktext = "kicks"
	health = 200
	maxhealth = 200
	mob_size = 15

	canbrush = TRUE
	can_be_milked = TRUE
	milk_type = /singleton/reagent/drink/milk/adhomai

	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	butchering_products = list(/obj/item/stack/material/animalhide = 5, /obj/item/reagent_containers/food/snacks/spreads/lard = 5)
	faction = "Adhomai"

	gender = FEMALE

/mob/living/simple_animal/fatshouter/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/fatshouter/male
	icon_state = "fatshouter_m"
	icon_living = "fatshouter_m"
	icon_dead = "fatshouter_m_dead"
	gender = MALE
	can_be_milked = FALSE

/mob/living/simple_animal/hostile/retaliate/rafama
	name = "\improper Mata'ke rafama"
	desc = "Called a \"Steed of Mata'ke\" in Basic, it is an animal native to Adhomai known for its agressive behavior and mighty tusks."
	icon = 'icons/mob/npc/adhomai.dmi'
	icon_state = "rafama_f"
	icon_living = "rafama_f"
	icon_dead = "rafama_f_dead"
	turns_per_move = 3
	speak_emote = list("chuffs")
	emote_hear = list("growls")
	emote_see = list("shakes its head", "stamps a foot", "glares around")
	a_intent = I_HURT
	stop_automated_movement_when_pulled = 0
	mob_size = 12
	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	organ_names = list("head", "chest", "right fore leg", "left fore leg", "right rear leg", "left rear leg")

	maxhealth = 150
	health = 150

	melee_damage_lower = 15
	melee_damage_upper = 15
	armor_penetration = 20
	attacktext = "gores"
	attack_sound = 'sound/weapons/bite.ogg'

	hostile_nameable = TRUE

	butchering_products = list(/obj/item/stack/material/animalhide = 5)
	meat_amount = 8
	faction = "Adhomai"
	gender = FEMALE

/mob/living/simple_animal/hostile/retaliate/rafama/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/hostile/retaliate/rafama/male
	icon_state = "rafama_m"
	icon_living = "rafama_m"
	icon_dead = "rafama_m_dead"
	gender = MALE

/mob/living/simple_animal/hostile/retaliate/rafama/baby
	icon_state = "rafama_baby"
	icon_living = "rafama_baby"
	icon_dead = "rafama_baby_dead"
	gender = MALE
	maxhealth = 30
	health = 30
	mob_size = 5
	melee_damage_lower = 5
	melee_damage_upper = 5
	meat_amount = 2

/mob/living/simple_animal/scavenger
	name = "mukorshik"
	desc = "A segmented, keratinous creature that feeds on the Hma'trra Zivr carcasses found on the pole's surface. Its name translates to \"Scavenger\"."
	icon = 'icons/mob/npc/adhomai.dmi'
	icon_state = "scavenger"
	icon_living = "scavenger"
	icon_dead = "scavenger_dead"
	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	meat_amount = 1
	organ_names = list("thorax", "legs", "head")
	faction = "Adhomai"
	maxhealth = 20
	health = 20
	mob_size = 3

	speak_emote = list("chitters")
	emote_hear = list("chitters")
	emote_see = list("scutters around", "digs the ground")

	blood_type = "#281C2D"

/mob/living/simple_animal/scavenger/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/ice_catcher
	name = "sfahn'zamhir"
	desc = "An animal often mistaken for a rock due its shell. Its main body is made up of large tentacles. Also known as an \"Ice Catcher\"."
	icon = 'icons/mob/npc/adhomai_48.dmi'
	icon_state = "catcher"
	icon_living = "catcher"
	icon_dead = "catcher_dead"

	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	meat_amount = 10
	organ_names = list("shell", "tentacles")
	faction = "Adhomai"

	maxhealth = 50
	health = 50
	mob_size = 3
	pixel_x = -8
	blood_type = "#281C2D"
	var/burrowed = FALSE
	var/chosen_icon

/mob/living/simple_animal/ice_catcher/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)
	chosen_icon = pick("catcher", "catcher1", "catcher2")
	icon_state = chosen_icon
	icon_living = chosen_icon
	icon_dead = "[chosen_icon]_dead"
	burrow()

/mob/living/simple_animal/ice_catcher/proc/burrow()
	burrowed = TRUE
	icon_state = "[chosen_icon]-h"
	icon_living = "[chosen_icon]-h"
	anchored = TRUE
	name = "rock"
	desc = "A rock."
	visible_message(SPAN_NOTICE("\The [src] burrows into the ground!"))

/mob/living/simple_animal/ice_catcher/Move()
	if(burrowed)
		return

	. = ..()

/mob/living/simple_animal/ice_catcher/proc/unburrow()
	burrowed = FALSE
	icon_state = "[chosen_icon]"
	icon_living = "[chosen_icon]"
	anchored = FALSE
	name = "sfahn'zamhir"
	desc = "An animal often mistaken for a rock due its shell. Its main body is made up of large tentacles. Also known as an \"Ice Catcher\"."
	visible_message(SPAN_NOTICE("\The [src] emerges from the ground!"))

/mob/living/simple_animal/ice_catcher/attack_hand(mob/living/carbon/human/M as mob)
	if(burrowed && (stat != DEAD))
		unburrow()
	..()

/mob/living/simple_animal/ice_catcher/attackby(obj/item/attacking_item, mob/user)
	if(burrowed && (stat != DEAD))
		unburrow()
	..()

/mob/living/simple_animal/ice_catcher/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(burrowed && (stat != DEAD))
		unburrow()

/mob/living/simple_animal/ice_catcher/death(gibbed)
	..()
	if(burrowed)
		unburrow()

/mob/living/simple_animal/climber
	name = "zhsram "
	desc = "A rideable beast of burden, large enough for one adult rider only but perfectly adapted for the rough terrain on Adhomai. Its name translates to \"Climber\"."
	icon = 'icons/mob/npc/adhomai_48.dmi'
	icon_state = "climber"
	icon_living = "climber"
	icon_dead = "climber_dead"
	speak_emote = list("chuffs")
	emote_hear = list("chuffs")
	emote_see = list("shakes its head", "stomps its feet")
	speak_chance = 1
	turns_per_move = 5

	organ_names = list("head", "chest", "right fore leg", "left fore leg", "right rear leg", "left rear leg")
	response_help  = "pets"
	response_disarm = "gently pushes aside"
	response_harm   = "kicks"
	attacktext = "kicks"

	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai

	faction = "Adhomai"

	maxhealth = 100
	health = 100
	mob_size = 12
	pixel_x = -8

	canbrush = TRUE

	meat_amount = 4
	vehicle_version = /obj/vehicle/animal/climber
	natural_armor = list(
		MELEE = ARMOR_MELEE_MEDIUM,
		BULLET = ARMOR_BALLISTIC_MINOR,
		BOMB = ARMOR_BOMB_MINOR
	)

/mob/living/simple_animal/climber/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/climber/saddle
	desc = "A rideable beast of burden, large enough for one adult rider only but perfectly adapted for the rough terrain on Adhomai. This one has a saddle mounted on it"
	icon_state = "climber_s"
	icon_living = "climber_s"
	icon_dead = "climber_s_dead"

/mob/living/simple_animal/snow_strider
	name = "nav'twir"
	desc = "Also known as a \"Snow Strider\", it is an animal hunted and farmed by the Tajara for its meat and fur."
	icon = 'icons/mob/npc/adhomai_48.dmi'
	icon_state = "snow_strider"
	icon_living = "snow_strider"
	icon_dead = "snow_strider_dead"

	turns_per_move = 3
	speak_emote = list("chuffs")
	emote_hear = list("yelps")
	emote_see = list("shakes its head", "stamps a foot", "glares around")

	stop_automated_movement_when_pulled = 0
	mob_size = 12

	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	organ_names = list("head", "chest", "right fore leg", "left fore leg", "right rear leg", "left rear leg")

	maxhealth = 150
	health = 150

	butchering_products = list(/obj/item/stack/material/animalhide = 10)
	meat_amount = 20
	faction = "Adhomai"
	pixel_x = -8

/mob/living/simple_animal/snow_strider/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/nosehorn
	name = "khur'miurr raharr"
	desc = "A domesticated beast of burden used for hitching and dragging. Its name translates roughly to \"Nose-Horn\"."
	icon = 'icons/mob/npc/adhomai_96.dmi'
	icon_state = "nosehorn"
	icon_living = "nosehorn"
	icon_dead = "nosehorn_dead"
	speak_emote = list("chuffs")
	emote_hear = list("brays")
	emote_see = list("shakes its head")
	speak_chance = 1
	turns_per_move = 5
	meat_amount = 50
	organ_names = list("head", "chest", "right fore leg", "left fore leg", "right rear leg", "left rear leg")
	response_help  = "pets"
	response_disarm = "gently pushes aside"
	response_harm   = "kicks"
	attacktext = "kicks"
	health = 450
	maxhealth = 452
	mob_size = 30

	pixel_x = -32

	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	butchering_products = list(/obj/item/stack/material/animalhide = 15, /obj/item/reagent_containers/food/snacks/spreads/lard = 20)
	faction = "Adhomai"

/mob/living/simple_animal/nosehorn/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)
