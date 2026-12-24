/mob/living/carbon/slime/death(gibbed)
	if(stat == DEAD)
		return

	if(victim)
		step_away(src, victim)
		stop_consumption()

	if(!gibbed && is_adult)
		var/mob/living/carbon/slime/M = new /mob/living/carbon/slime(loc, colour)
		M.set_slime_rabid(TRUE)
		M.friends = friends.Copy()
		M.mutation_chance = clamp(mutation_chance + rand(-3, 3), 0, 100)
		step_away(M, src)
		is_adult = FALSE
		maxhealth = 150
		revive()
		if(!client)
			set_slime_rabid(TRUE)
		number = rand(1, 1000)
		name = "[colour] [is_adult ? "adult" : "baby"] slime ([number])"
		real_name = name
		return

	. = ..(gibbed, "seizes up and falls limp...")
	mood = null
	regenerate_icons()
	return
