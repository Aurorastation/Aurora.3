GLOBAL_DATUM(storytellers, /datum/antagonist/storyteller)

/datum/antagonist/storyteller
	id = MODE_STORYTELLER
	role_text = "Storyteller"
	role_text_plural = "Storytellers"
	welcome_text = "You are a Storyteller. Basically a discount admin."
	antag_sound = 'sound/effects/antag_notice/actor_alert.ogg'
	faction = "storyteller"
	flags = ANTAG_NO_ROUNDSTART_SPAWN | ANTAG_OVERRIDE_JOB
	mob_path = null

	bantype = "storyteller"

	/// Accounts that served as storyteller this round, including those who left.
	var/list/round_storyteller_ckeys = list()

/datum/antagonist/storyteller/New()
	..()
	GLOB.storytellers = src

/datum/antagonist/storyteller/print_player_summary()
	var/storyteller_count = length(round_storyteller_ckeys)
	if(!storyteller_count)
		return

	var/text = storyteller_count == 1 ? "<br><br><b>The Storyteller was:</b>" : "<br><br><b>The Storytellers were:</b>"
	for(var/storyteller_ckey in round_storyteller_ckeys)
		text += "<br><b>[storyteller_ckey]</b>"
	to_world(text)

/datum/antagonist/storyteller/print_player_summary_discord()
	var/storyteller_count = length(round_storyteller_ckeys)
	if(!storyteller_count)
		return ""

	var/text = storyteller_count == 1 ? "The storyteller was:\n" : "The storytellers were:\n"
	for(var/storyteller_ckey in round_storyteller_ckeys)
		text += "**[storyteller_ckey]**\n"
	return "[text]\n"
