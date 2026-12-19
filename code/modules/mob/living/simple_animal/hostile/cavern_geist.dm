/mob/living/simple_animal/hostile/cavern_geist
	name = "rrak'narrr"
	desc = "A Cave Geist, a near-mythical adhomian predator, known to haunt the caverns. Its eyes sparkle with a mixture of intelligence and malice."
	speak_emote = list("gibbers")
	icon = 'icons/mob/npc/cavern_geist.dmi'
	icon_state = "geist"
	icon_living = "geist"
	icon_dead = "geist_dead"

	universal_understand = TRUE

	mob_swap_flags = HUMAN|SIMPLE_ANIMAL|SLIME|MONKEY
	mob_push_flags = ALLMOBS

	faction = "Adhomai"

	tameable = FALSE

	organ_names = list("chest", "lower body", "left arm", "right arm", "left leg", "right leg", "head")
	response_help  = "pets"
	response_disarm = "shoves"
	response_harm   = "harmlessly punches"
	blood_amount = 600
	maxhealth = 500
	health = 500
	harm_intent_damage = 0
	melee_damage_lower = 40
	melee_damage_upper = 40
	armor_penetration = 20
	// todo: find a way to represent this being effectively ungrabbable
	mob_size = 25
	environment_smash = 2
	attacktext = "mangles"
	attack_vis_effect = ATTACK_EFFECT_SLASH
	attack_sound = 'sound/weapons/bloodyslice.ogg'

	lighting_alpha = LIGHTING_PLANE_ALPHA_SOMEWHAT_INVISIBLE
	pixel_x = -16
	speed = -1

	var/is_devouring = FALSE

/mob/living/simple_animal/hostile/cavern_geist/death(gibbed)
	..()
	anchored = TRUE

/mob/living/simple_animal/hostile/cavern_geist/Life(seconds_per_tick, times_fired)
	..()
	adjustBruteLoss(-5)

/mob/living/simple_animal/hostile/cavern_geist/verb/devour(mob/living/target as mob in oview())
	set category = "Cavern Geist"
	set name = "Devour"
	set desc = "Devours a creature, destroying its body and regenerating health."

	if(!Adjacent(target))
		return

	if(target.isSynthetic())
		return

	if(is_devouring)
		to_chat(src, SPAN_WARNING("You are already feasting on something!"))
		return

	if(!health)
		to_chat(src, SPAN_NOTICE("You are dead, you cannot use any abilities!"))
		return

	if(last_special > world.time)
		to_chat(src, SPAN_WARNING("You must wait a little while before we can use this ability again!"))
		return

	visible_message(SPAN_WARNING("\The [visual_actor(src)] begins ripping apart and feasting on [visual_actor(target)]!"))
	is_devouring = TRUE

	target.adjustBruteLoss(35)

	if(!do_after(src,150))
		to_chat(src, SPAN_WARNING("You need to wait longer to devour \the [target]!"))
		src.is_devouring = FALSE
		return FALSE

	visible_message(SPAN_WARNING("[visual_actor(src)] tears a chunk from \the [visual_actor(target)]'s flesh!"))

	target.adjustBruteLoss(35)

	if(!do_after(src, 150))
		to_chat(src, SPAN_WARNING("You need to wait longer to devour \the [target]!"))
		is_devouring = FALSE
		return FALSE

	visible_message(SPAN_WARNING("[visual_actor(target)] is completely devoured by [visual_actor(src)]!"), \
						SPAN_WARNING("You completely devour \the [visual_actor(target)]!"))
	target.gib()
	rejuvenate()
	updatehealth()
	last_special = world.time + 100
	is_devouring = FALSE
	return

/mob/living/simple_animal/hostile/cavern_geist/augmented
	name = "cybernetic rrak'narrr"
	desc = "A cavern geist augmented with Hadiist technology. A Tajara-made horror beyond one's comprehension."
	icon_state = "cybergeist"
	icon_living = "cybergeist"
	icon_dead = "cybergeist_dead"
	maxhealth = 700
	health = 700
	speed = -2

	melee_damage_lower = 50
	melee_damage_upper = 50
	armor_penetration = 40
