/singleton/emote/visible
	key ="tail"
	emote_message_3p = "waves USER_THEIR tail."
	message_type = VISIBLE_MESSAGE

/singleton/emote/visible/scratch
	key = "scratch"
	check_restraints = TRUE
	emote_message_3p = "scratches."

/singleton/emote/visible/drool
	key ="drool"
	emote_message_3p = "drools."
	conscious = 0

/singleton/emote/visible/nod
	key ="nod"
	emote_message_3p_target = "nods USER_THEIR head at TARGET."
	emote_message_3p = "nods USER_THEIR head."

/singleton/emote/visible/sway
	key ="sway"
	emote_message_3p = "sways around dizzily."

/singleton/emote/visible/sulk
	key ="sulk"
	emote_message_3p = "sulks down sadly."

/singleton/emote/visible/dance
	key ="dance"
	check_restraints = TRUE
	emote_message_3p = "dances around happily."

/singleton/emote/visible/roll
	key ="roll"
	check_restraints = TRUE
	emote_message_3p = "rolls."

/singleton/emote/visible/shake
	key ="shake"
	emote_message_3p = "shakes USER_THEIR head."

/singleton/emote/visible/jump
	key ="jump"
	emote_message_3p = "jumps!"

/singleton/emote/visible/shiver
	key ="shiver"
	emote_message_3p = "shivers."
	conscious = 0

/singleton/emote/visible/collapse
	key ="collapse"
	emote_message_3p = "collapses!"

/singleton/emote/visible/collapse/do_extra(var/mob/user)
	if(istype(user))
		user.Weaken(2)

/singleton/emote/visible/flash
	key = "flash"
	emote_message_3p = "flashes USER_THEIR lights quickly."

/singleton/emote/visible/blink
	key = "blink"
	emote_message_3p = "blinks."

/singleton/emote/visible/airguitar
	key = "airguitar"
	check_restraints = TRUE
	emote_message_3p = "is strumming the air and headbanging like a safari chimp."

/singleton/emote/visible/blink_r
	key = "blink_r"
	emote_message_3p = "blinks rapidly."

/singleton/emote/visible/bow
	key = "bow"
	emote_message_3p_target = "bows to TARGET."
	emote_message_3p = "bows."

/singleton/emote/visible/salute
	key = "salute"
	emote_message_3p_target = "salutes TARGET."
	emote_message_3p = "salutes."

/singleton/emote/visible/eyebrow
	key = "eyebrow"
	emote_message_3p = "raises an eyebrow."

/singleton/emote/visible/twitch
	key = "twitch"
	emote_message_3p = "twitches."
	conscious = 0

/singleton/emote/visible/twitch_v
	key = "twitch_v"
	emote_message_3p = "twitches violently."
	conscious = 0

/singleton/emote/visible/faint
	key = "faint"
	emote_message_3p = "faints."

/singleton/emote/visible/faint/do_extra(var/mob/user)
	if(istype(user) && user.sleeping <= 0)
		user.sleeping += 10

/singleton/emote/visible/frown
	key = "frown"
	emote_message_3p = "frowns."

/singleton/emote/visible/blush
	key = "blush"
	emote_message_3p = "blushes."

/singleton/emote/visible/wave
	key = "wave"
	emote_message_3p_target = "waves at TARGET."
	emote_message_3p = "waves."

/singleton/emote/visible/glare
	key = "glare"
	emote_message_3p_target = "glares at TARGET."
	emote_message_3p = "glares."

/singleton/emote/visible/stare
	key = "stare"
	emote_message_3p_target = "stares at TARGET."
	emote_message_3p = "stares."

/singleton/emote/visible/look
	key = "look"
	emote_message_3p_target = "looks at TARGET."
	emote_message_3p = "looks."

/singleton/emote/visible/point
	key = "point"
	check_restraints = TRUE
	emote_message_3p_target = "points to TARGET."
	emote_message_3p = "points."

/singleton/emote/visible/raise
	key = "raise"
	check_restraints = TRUE
	emote_message_3p = "raises a hand."

/singleton/emote/visible/grin
	key = "grin"
	emote_message_3p_target = "grins at TARGET."
	emote_message_3p = "grins."

/singleton/emote/visible/shrug
	key = "shrug"
	emote_message_3p = "shrugs."

/singleton/emote/visible/smile
	key = "smile"
	emote_message_3p_target = "smiles at TARGET."
	emote_message_3p = "smiles."

/singleton/emote/visible/pale
	key = "pale"
	emote_message_3p = "goes pale for a second."

/singleton/emote/visible/tremble
	key = "tremble"
	emote_message_3p = "trembles in fear!"

/singleton/emote/visible/wink
	key = "wink"
	emote_message_3p_target = "winks at TARGET."
	emote_message_3p = "winks."

/singleton/emote/visible/hug
	key = "hug"
	check_restraints = TRUE
	emote_message_3p_target = "hugs TARGET."
	emote_message_3p = "hugs USER_SELF."

/singleton/emote/visible/dap
	key = "dap"
	check_restraints = TRUE
	emote_message_3p_target = "gives daps to TARGET."
	emote_message_3p = "sadly can't find anybody to give daps to, and daps USER_SELF."

/singleton/emote/visible/signal
	key = "signal"
	check_restraints = TRUE
	emote_message_3p = "signals."

/singleton/emote/visible/signal/check_user(var/atom/user)
	return ismob(user)

/singleton/emote/visible/bounce
	key = "bounce"
	emote_message_3p = "bounces in place."

/singleton/emote/visible/jiggle
	key = "jiggle"
	emote_message_3p = "jiggles!"

/singleton/emote/visible/lightup
	key = "light"
	emote_message_3p = "lights up for a bit, then stops."

/singleton/emote/visible/vibrate
	key = "vibrate"
	emote_message_3p = "vibrates!"

/singleton/emote/visible/deathgasp_robot
	key = "deathgasp"
	emote_message_3p = "shudders violently for a moment, then becomes motionless, USER_THEIR eyes slowly darkening."

/singleton/emote/visible/handshake
	key = "handshake"
	check_restraints = TRUE
	emote_message_3p_target = "shakes hands with TARGET."
	emote_message_3p = "shakes hands with USER_SELF."
	message_type = VISIBLE_MESSAGE

/singleton/emote/visible/handshake/get_emote_message_3p(var/atom/user, var/atom/target, var/extra_params)
	if(target && !user.Adjacent(target))
		return "holds out USER_THEIR hand out to TARGET."
	return ..()

/singleton/emote/visible/signal
	key = "signal"
	emote_message_3p_target = "signals at TARGET."
	emote_message_3p = "signals."
	message_type = VISIBLE_MESSAGE

/singleton/emote/visible/signal/get_emote_message_3p(var/mob/user, var/atom/target, var/extra_params)
	if(istype(user) && user.get_empty_hand_slot())
		var/t1 = round(text2num(extra_params))
		if(isnum(t1) && t1 <= 5)
			return "raises [t1] finger\s."
	return .. ()

/singleton/emote/visible/afold
	key = "afold"
	check_restraints = TRUE
	emote_message_3p = "folds USER_THEIR arms."

/singleton/emote/visible/alook
	key = "alook"
	emote_message_3p = "looks away."

/singleton/emote/visible/hbow
	key = "hbow"
	emote_message_3p = "bows USER_THEIR head."

/singleton/emote/visible/hip
	key = "hip"
	check_restraints = TRUE
	emote_message_3p = "puts USER_THEIR hands on USER_THEIR hips."

/singleton/emote/visible/holdup
	key = "holdup"
	check_restraints = TRUE
	emote_message_3p = "holds up USER_THEIR palms."

/singleton/emote/visible/hshrug
	key = "hshrug"
	emote_message_3p = "gives a half shrug."

/singleton/emote/visible/crub
	key = "crub"
	check_restraints = TRUE
	emote_message_3p = "rubs USER_THEIR chin."

/singleton/emote/visible/eroll
	key = "eroll"
	emote_message_3p = "rolls USER_THEIR eyes."
	emote_message_3p_target = "rolls USER_THEIR eyes at TARGET."

/singleton/emote/visible/erub
	key = "erub"
	check_restraints = TRUE
	emote_message_3p = "rubs USER_THEIR eyes."

/singleton/emote/visible/fslap
	key = "fslap"
	check_restraints = TRUE
	emote_message_3p = "slaps USER_THEIR forehead."

/singleton/emote/visible/ftap
	key = "ftap"
	emote_message_3p = "taps USER_THEIR foot."

/singleton/emote/visible/hrub
	key = "hrub"
	check_restraints = TRUE
	emote_message_3p = "rubs USER_THEIR hands together."

/singleton/emote/visible/hspread
	key = "hspread"
	check_restraints = TRUE
	emote_message_3p = "spreads USER_THEIR hands."

/singleton/emote/visible/pocket
	key = "pocket"
	check_restraints = TRUE
	emote_message_3p = "shoves USER_THEIR hands in USER_THEIR pockets."

/singleton/emote/visible/rsalute
	key = "rsalute"
	check_restraints = TRUE
	emote_message_3p = "returns the salute."

/singleton/emote/visible/rshoulder
	key = "rshoulder"
	emote_message_3p = "rolls USER_THEIR shoulders."

/singleton/emote/visible/squint
	key = "squint"
	emote_message_3p = "squints."
	emote_message_3p_target = "squints at TARGET."

/singleton/emote/visible/tfist
	key = "tfist"
	emote_message_3p = "tightens USER_THEIR hands into fists."

/singleton/emote/visible/tilt
	key = "tilt"
	emote_message_3p = "tilts USER_THEIR head."

/singleton/emote/visible/flail
	key = "flail"
	emote_message_3p = "flails violently!"

/singleton/emote/visible/flick
	key = "flick"
	emote_message_3p = "flicks USER_THEIR ears."

/singleton/emote/visible/tflick
	key = "tflick"
	emote_message_3p = "flicks USER_THEIR tail."
