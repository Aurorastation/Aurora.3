/mob/living/simple_animal/hostile/wind_devil
	name = "sham'tyr"
	desc = "A flying adhomian creature, known for their loud wails that can be heard far below the clouds they soar above. Known as a \"Wind Devil\" in Basic."
	icon_state = "devil"
	icon_living = "devil"
	icon_dead = "devil_dead"
	icon_rest = "devil_rest"
	turns_per_move = 3

	organ_names = list("head", "chest", "right wing", "left wing", "right leg", "left leg")
	response_help = "pets the"
	response_disarm = "gently pushes aside the"
	response_harm = "hits the"
	speed = 2
	maxhealth = 80
	health = 80
	mob_size = 10

	pass_flags = PASSTABLE

	melee_damage_lower = 15
	melee_damage_upper = 15
	attacktext = "bites"
	attack_vis_effect = ATTACK_EFFECT_BITE
	attack_sound = 'sound/weapons/bite.ogg'

	environment_smash = 1

	faction = "Adhomai"
	flying = TRUE
	butchering_products = list(/obj/item/stack/material/animalhide = 1)
	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	meat_amount = 5

/mob/living/simple_animal/hostile/wind_devil/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/hostile/harron
	ai_holder_type = /datum/ai_holder/simple_animal/passive/hunter/harron
	name = "ha'rron"
	desc = "A carnivorous adhomian animal, known as a \"Tundra Hound\" in Basic. Some domesticated breeds make excellent hunting companions."

	icon = 'icons/mob/npc/adhomai.dmi'
	icon_state = "harron"
	icon_living = "harron"
	icon_dead = "harron_dead"

	organ_names = list("head", "chest", "right fore leg", "left fore leg", "right rear leg", "left rear leg")

	turns_per_move = 3

	response_help = "pets the"
	response_disarm = "gently pushes aside the"
	response_harm = "hits the"

	speed = 1
	maxhealth = 75
	health = 75

	mob_size = 5

	melee_damage_lower = 15
	melee_damage_upper = 15
	attacktext = "bites"
	attack_vis_effect = ATTACK_EFFECT_BITE
	attack_sound = 'sound/weapons/bite.ogg'

	faction = "Adhomai"

	butchering_products = list(/obj/item/stack/material/animalhide = 1)
	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	meat_amount = 5

/mob/living/simple_animal/hostile/harron/AIThreaten(atom/target)
	audible_emote("growls a warning at \the [target].", 0)

/mob/living/simple_animal/hostile/harron/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/hostile/wriggler
	name = "yaf'in"
	desc = "Also known as a \"Wriggler\", it is a large arctic predator.Its body is a white flesh sphere from which several tentacles emerge."
	icon = 'icons/mob/npc/adhomai.dmi'
	icon_state = "wriggler"
	icon_living = "wriggler"
	icon_dead = "wriggler_dead"
	meat_type = /obj/item/reagent_containers/food/snacks/meat/adhomai
	meat_amount = 5
	organ_names = list("body", "tentacles")
	faction = "Adhomai"
	maxhealth = 100
	health = 100

	speak_emote = list("gurgles")
	emote_hear = list("gurgles")
	emote_see = list("wiggles around", "wiggles its tentacles")

	response_help = "pets the"
	response_disarm = "gently pushes aside the"
	response_harm = "hits the"

	melee_damage_lower = 15
	melee_damage_upper = 15

	mob_swap_flags = HUMAN|SIMPLE_ANIMAL|SLIME|MONKEY
	mob_push_flags = ALLMOBS

	attacktext = "strangles"
	attack_sound = 'sound/effects/noosed.ogg'

	speed = 1
	mob_size = 10
	environment_smash = 1

	attack_emote = "wiggles toward"
	lighting_cutoff = LIGHTING_CUTOFF_VERY_HIGH
	blood_type = "#281C2D"

/mob/living/simple_animal/hostile/wriggler/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)


/mob/living/simple_animal/hostile/plasmageist
	name = "plasmageist"
	desc = "A luminescent, lightning balls frequently spotted floating over the Adhomian North Pole."
	icon = 'icons/mob/npc/adhomai.dmi'
	icon_state = "plasmageist"
	icon_living = "plasmageist"
	icon_dead = "plasmageist_dead"
	organ_names = list("body")
	faction = "Adhomai"

	speak_emote = list("hums")
	emote_hear = list("hums")
	emote_see = list("hums ominously", "crackles with energy", "floats around")

	maxhealth = 50
	health = 50

	melee_damage_lower = 5
	melee_damage_upper = 5
	attacktext = "shocks"
	attack_sound = 'sound/magic/LightningShock.ogg'

	speed = 1
	mob_size = 5

	attack_emote = "hums at"
	lighting_cutoff = LIGHTING_CUTOFF_VERY_HIGH

	smart_ranged = TRUE

	ranged = TRUE
	projectiletype = /obj/projectile/beam/tesla/plasmageist
	projectilesound = 'sound/magic/LightningShock.ogg'

	pass_flags = PASSTABLE|PASSRAILING

	tameable = FALSE
	flying = TRUE

	blood_overlay_icon = null

/mob/living/simple_animal/hostile/plasmageist/Initialize()
	. = ..()
	ADD_TRAIT(src, TRAIT_MC_SPACE_FAUNA, TRAIT_SOURCE_MOB_CATEGORY)

/mob/living/simple_animal/hostile/plasmageist/attack_hand(mob/living/carbon/human/M as mob)
	. = ..()
	M.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	visible_message(SPAN_WARNING("\The [M] tries to touch \the [src]!"))
	tesla_zap(M, 5, 5000)

/mob/living/simple_animal/hostile/plasmageist/attackby(obj/item/attacking_item, mob/user)
	user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	if(isliving(user))
		visible_message(SPAN_WARNING("\The [user] tries to touch \the [src]!"))
		tesla_zap(user, 5, 5000)

/mob/living/simple_animal/hostile/plasmageist/death(gibbed)
	..()
	..(null, "disintegrates!")
	var/T = get_turf(src)
	spark(T, 1, GLOB.alldirs)
	explosion(T, -1, 0, 2)
	qdel(src)

/mob/living/simple_animal/hostile/plasmageist/ex_act(severity)
	return

/mob/living/simple_animal/hostile/plasmageise/IgniteMob(fire_stacks_to_add)
	return // Plasmageists can't catch fire

/mob/living/simple_animal/hostile/plasmageist/ExtinguishMob(fire_stacks_to_remove)
	return // Plasmageists can't catch fire

/obj/projectile/beam/tesla/plasmageist/on_hit(atom/target, blocked, def_zone)
	. = ..()
	if(isliving(target))
		explosion(get_turf(target), -1, 0, 2)
