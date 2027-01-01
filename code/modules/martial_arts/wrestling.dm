//	combo refence since wrestling uses a different format to sleeping carp and plasma fist.
//	Clinch "G"
//	Suplex "GD"
//	Advanced grab "G"

/datum/martial_art/wrestling
	name = "Wrestling"
	help_verb = /datum/martial_art/wrestling/proc/wrestling_help

/datum/martial_art/wrestling/harm_act(var/mob/living/carbon/human/A, var/mob/living/carbon/human/D)
	var/clinch = prob(50)
	var/obj/item/grab/G = A.make_grab(D, clinch ? /singleton/grab/normal/aggressive : null, FALSE)
	if(G && clinch)
		D.visible_message(SPAN_DANGER("[visual_actor(A)] has [visual_actor(D)] in a clinch!"))
	else
		D.visible_message(SPAN_DANGER("[visual_actor(A)] fails to get [visual_actor(D)] in a clinch!"))
	return 1


/datum/martial_art/wrestling/proc/Suplex(var/mob/living/carbon/human/A, var/mob/living/carbon/human/D)

	D.visible_message(SPAN_DANGER("[visual_actor(A)] suplexes [visual_actor(D)]!"))
	D.forceMove(A.loc)
	D.apply_damage(15, DAMAGE_BRUTE)
	D.apply_effect(6, WEAKEN)
	add_logs(A, D, "suplexed")

	A.SpinAnimation(10,1)

	D.SpinAnimation(10,1)
	spawn(3)
		A.apply_effect(6, WEAKEN)
	return

/datum/martial_art/wrestling/disarm_act(var/mob/living/carbon/human/A, var/mob/living/carbon/human/D)
	for(var/obj/item/grab/G as anything in A.get_active_grabs())
		if(A.is_holding_offhand(G) && G.grabbed == D)
			Suplex(A, D)
			return TRUE
	harm_act(A, D)
	return TRUE

/datum/martial_art/wrestling/grab_act(var/mob/living/carbon/human/A, var/mob/living/carbon/human/D)
	A.make_grab(D, /singleton/grab/normal/aggressive, FALSE)
	D.visible_message(SPAN_DANGER("[visual_actor(A)] holds [visual_actor(D)] down!"))
	var/obj/item/organ/external/affecting = D.get_organ(ran_zone(D, A.zone_sel.selecting))
	affecting.jointlock(A, 40)
	return 1

/datum/martial_art/wrestling/proc/wrestling_help()
	set name = "Recall Wrestling"
	set desc = "Remember how to wrestle."
	set category = "Abilities"

	to_chat(usr, "<b><i>You flex your muscles and have a revelation...</i></b>")
	to_chat(usr, "<span class='notice'>Clinch</span>: Grab. Passively gives you a chance to immediately aggressively grab someone. Not always successful.")
	to_chat(usr, "<span class='notice'>Suplex</span>: Disarm someone you are grabbing. Suplexes your target to the floor. Injures them and leaves both you and your target on the floor for a short duration.")
	to_chat(usr, "<span class='notice'>Advanced grab</span>: Grab. Passively causes pain when grabbing someone.")

/obj/item/martial_manual/wrestling
	name = "wrestling manual"
	desc = "A manual designated to teach the user about the art of wrestling."
	martial_art = /datum/martial_art/wrestling
