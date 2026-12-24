/datum/armor/integrity
	full_block_message = "Your %ITEM% blocks the blow!"
	partial_block_message = "Your %ITEM% softens the blow!"

	/// A list of recorded shots taken, for LARP.
	var/list/recorded_hits
	/// How fast armor degrades with blocked damage.
	var/armor_degradation_coef = 1
	/// The effectiveness of our blocking.
	var/effectiveness = 1

/datum/armor/integrity/New(list/armor, armor_type, hidden)
	..()
	if(!parent.maxhealth)
		log_debug("Integrity plate added on item [parent] without maxhealth!")
		qdel_self()
		return FALSE

	full_block_message = replacetext(full_block_message, "%ITEM%", parent.name)
	partial_block_message = replacetext(partial_block_message, "%ITEM%", parent.name)

/datum/armor/integrity/on_blocking(damage, damage_type, damage_flags, penetration_pips, blocked, mob/victim)
	parent.add_true_damage(damage * armor_degradation_coef)
	effectiveness = parent.health / parent.maxhealth
	to_world(SPAN_HIGHDANGER("TEST LOG: [parent.name] integrity damaged! It is now at [floor(effectiveness * 100)]% effectiveness."))
	if(parent.health <= 0)
		victim.balloon_alert(victim, "SHATTERED!")
		playsound(victim, 'sound/effects/synth_armor_break.ogg', 30) //todomatt new sound (or maybe just rename this one?)
