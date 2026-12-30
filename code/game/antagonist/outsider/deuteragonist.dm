GLOBAL_DATUM(deuteragonists, /datum/antagonist/deuteragonist)

/datum/antagonist/deuteragonist
	id = MODE_DEUTERAGONIST
	role_text = "Deuteragonist"
	role_text_plural = "Deuteragonists"
	welcome_text = "You are a character in a side story. You can pursue your own goals even if they conflict with the crew's. Use restraint and avoid escalating into antagonist-style violence or destruction."
	antag_sound = 'sound/effects/antag_notice/general_goodie_alert.ogg'
	flags = ANTAG_RANDOM_EXCEPTED | ANTAG_NO_ROUNDSTART_SPAWN
	bantype = null // Requires a ban from off-ships, not this antag type.
	antaghud_indicator = null

/datum/antagonist/deuteragonist/New()
	..()
	GLOB.deuteragonists = src

/datum/antagonist/deuteragonist/can_become_antag(datum/mind/player, ignore_role)
	if(!isliving(player?.current) || player_is_antag(player))
		return FALSE
	if(player.special_role && get_antag_data(player.special_role))
		return FALSE
	return ..()

/datum/antagonist/deuteragonist/add_antagonist(datum/mind/player, ignore_role, do_not_equip, move_to_spawn, do_not_announce, preserve_appearance)
	// A supporting role keeps its existing job, body, faction, and equipment.
	if(!add_antagonist_mind(player, ignore_role, role_text, welcome_text))
		return FALSE

	if(antag_sound)
		player.current.playsound_local(get_turf(player.current), sound(antag_sound), 50, FALSE)
	return TRUE
