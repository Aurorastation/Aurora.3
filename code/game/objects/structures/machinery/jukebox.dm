/obj/structure/machinery/media/jukebox
	name = "jukebox"
	desc = "A classic music player."
	icon = 'icons/obj/jukebox.dmi'
	icon_state = "jukebox-nopower"
	var/state_base = "jukebox"
	anchored = FALSE
	density = TRUE
	power_channel = AREA_USAGE_EQUIP
	idle_power_usage = 1000
	active_power_usage = 20000
	clicksound = 'sound/machines/buttonbeep.ogg'
	/// The actual music player datum that handles the music
	var/datum/jukebox/music_player
	/// The songs this jukebox starts with.
	var/list/datum/track/tracks = list(
		new/datum/track("Scratch", 'sound/music/ingame/ss13/title1.ogg', 2 MINUTES + 30 SECONDS),
		new/datum/track("D`Bert", 'sound/music/ingame/ss13/title2.ogg', 1 MINUTES + 58 SECONDS),
		new/datum/track("Uplift", 'sound/music/ingame/ss13/title3.ogg', 3 MINUTES + 52 SECONDS),
		new/datum/track("Uplift II", 'sound/music/ingame/ss13/title3mk2.ogg', 3 MINUTES + 59 SECONDS),
		new/datum/track("Suspenseful", 'sound/music/ingame/ss13/traitor.ogg', 5 MINUTES + 30 SECONDS),
		new/datum/track("Beyond", 'sound/music/ingame/ss13/ambispace.ogg', 3 MINUTES + 15 SECONDS),
		new/datum/track("D`Fort", 'sound/music/ingame/ss13/song_game.ogg', 3 MINUTES + 50 SECONDS),
		new/datum/track("Endless Space", 'sound/music/ingame/ss13/space.ogg', 3 MINUTES + 33 SECONDS),
		new/datum/track("Thunderdome", 'sound/music/ingame/ss13/THUNDERDOME.ogg', 3 MINUTES + 22 SECONDS),
		new/datum/track("Rise", 'sound/music/ingame/xanu/xanu_rock_1.ogg', 3 MINUTES + 3 SECONDS),
		new/datum/track("Indulgence", 'sound/music/ingame/xanu/xanu_rock_2.ogg', 3 MINUTES + 7 SECONDS),
		new/datum/track("Shimmer", 'sound/music/ingame/xanu/xanu_rock_3.ogg', 4 MINUTES + 30 SECONDS)
	)
	var/datum/track/selection

// GENERAL PROCS
/obj/structure/machinery/media/jukebox/update_icon()
	ClearOverlays()
	if(stat & (NOPOWER|BROKEN) || !anchored)
		if(stat & BROKEN)
			icon_state = "[state_base]-broken"
		else
			icon_state = "[state_base]-nopower"
		return
	icon_state = state_base
	if(music_player?.playing)
		if(emagged)
			AddOverlays("[state_base]-emagged")
		else
			AddOverlays("[state_base]-running")

/obj/structure/machinery/media/jukebox/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(music_player?.playing)
		. += "Now playing: [music_player.selection?.song_name]"

/obj/structure/machinery/media/jukebox/power_change()
	..()
	if(!anchored)
		stat &= ~NOPOWER

	if(stat & (NOPOWER|BROKEN) && music_player?.playing)
		StopPlaying()

	update_icon()

/obj/structure/machinery/media/jukebox/Destroy()
	StopPlaying()
	if(music_player)
		qdel(music_player)
	return ..()

/obj/structure/machinery/media/jukebox/attack_hand(mob/user as mob)
	. = ..()
	if(!anchored)
		to_chat(usr, SPAN_WARNING("You must secure \the [src] first."))
		return

	if(stat & (NOPOWER|BROKEN))
		to_chat(usr, "\The [src] doesn't appear to function.")
		return

	if(!music_player)
		music_player = new(src, tracks, 7, 28)

	ui_interact(user)

/obj/structure/machinery/media/jukebox/attack_ai(mob/user as mob)
	if(!ai_can_interact(user))
		return
	return src.attack_hand(user)

/obj/structure/machinery/media/jukebox/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Jukebox", name)
		ui.open()

/obj/structure/machinery/media/jukebox/ui_data(mob/user)
	return music_player.get_ui_data()

/obj/structure/machinery/media/jukebox/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("play")
			StartPlaying()
			return TRUE

		if("stop")
			StopPlaying()
			return TRUE

		if("changeTrack")
			if(!music_player)
				to_chat(usr, "This object is somehow missing a music_player datum. Please report this message on the Github Issues tracker.")
				return FALSE
			if(QDELETED(src))
				return FALSE
			selection = music_player.playlist[params["track"]]
			music_player.selection = selection
			StartPlaying()
			return TRUE

/obj/structure/machinery/media/jukebox/attackby(obj/item/attacking_item, mob/user)
	if(!istype(attacking_item, /obj/item/forensics))
		src.add_fingerprint(user)

	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(music_player?.playing)
			StopPlaying()
		user.visible_message(SPAN_WARNING("[user] has [anchored ? "un" : ""]secured \the [src]."), "<span class='notice'>You [anchored ? "un" : ""]secure \the [src].")
		anchored = !anchored
		attacking_item.play_tool_sound(get_turf(src), 50)
		power_change()
		update_icon()
		return TRUE

	else
		return ..()

/obj/structure/machinery/media/jukebox/proc/StartPlaying()
	StopPlaying()
	if(music_player)
		if(!music_player.selection)
			return
		music_player.StartPlaying()
	update_use_power(POWER_USE_ACTIVE)
	update_icon()

/obj/structure/machinery/media/jukebox/proc/StopPlaying()
	if(music_player)
		music_player.StopPlaying()
	update_use_power(POWER_USE_IDLE)
	update_icon()

/obj/structure/machinery/media/jukebox/emag_act(var/remaining_charges, var/mob/user)
	if(!emagged)
		emagged = 1
		StopPlaying()
		visible_message(SPAN_DANGER("\The [src] makes a fizzling sound."), visible_message_flags = LOCAL_MESSAGE)
		update_icon()
		return 1

/obj/structure/machinery/media/jukebox/proc/explode()
	GLOB.move_manager.stop_looping(src)
	visible_message(SPAN_DANGER("\the [src] blows apart!"), visible_message_flags = LOCAL_MESSAGE)

	explosion(src.loc, 0, 0, 1, rand(1,2), 1)

	spark(src, 3, GLOB.alldirs)

	new /obj/effect/decal/cleanable/blood/oil(src.loc)
	qdel(src)

/obj/structure/machinery/media/jukebox/anchored
	anchored = TRUE

// DEFINITIONS
/obj/structure/machinery/media/jukebox/audioconsole
	name = "audioconsole"
	desc = "An Idris-designed jukebox for the 25th century. Unfortunately, someone made a mistake setting this one up. It isn't connected to the extranet and only plays the demo music it was pre-programmed with."
	icon = 'icons/obj/audioconsole.dmi'
	icon_state = "audioconsole-nopower"
	state_base = "audioconsole"
	idle_power_usage = 4000
	active_power_usage = 80000
	tracks = list(
		new/datum/track("Butterflies", 'sound/music/ingame/scc/Butterflies.ogg', 3 MINUTES + 37 SECONDS),
		new/datum/track("That Ain't Chopin", 'sound/music/ingame/scc/ThatAintChopin.ogg', 3 MINUTES + 29 SECONDS),
		new/datum/track("Don't Rush", 'sound/music/ingame/scc/DontRush.ogg', 3 MINUTES + 56 SECONDS),
		new/datum/track("Phoron Will Make Us Rich", 'sound/music/ingame/scc/PhoronWillMakeUsRich.ogg', 2 MINUTES + 14 SECONDS),
		new/datum/track("Amsterdam", 'sound/music/ingame/scc/Amsterdam.ogg', 3 MINUTES + 42 SECONDS),
		new/datum/track("When", 'sound/music/ingame/scc/When.ogg', 2 MINUTES + 41 SECONDS),
		new/datum/track("Number 0", 'sound/music/ingame/scc/Number0.ogg', 2 MINUTES + 37 SECONDS),
		new/datum/track("The Pianist", 'sound/music/ingame/scc/ThePianist.ogg', 4 MINUTES + 25 SECONDS),
		new/datum/track("Lips", 'sound/music/ingame/scc/Lips.ogg', 3 MINUTES + 20 SECONDS),
		new/datum/track("Childhood", 'sound/music/ingame/scc/Childhood.ogg', 2 MINUTES + 13 SECONDS),
		new/datum/track("Konyang Vibes #1", 'sound/music/ingame/konyang/konyang-1.ogg', 2 MINUTES + 59 SECONDS),
		new/datum/track("Konyang Vibes #2", 'sound/music/ingame/konyang/konyang-2.ogg', 2 MINUTES + 58 SECONDS),
		new/datum/track("Konyang Vibes #3", 'sound/music/ingame/konyang/konyang-3.ogg', 2 MINUTES + 43 SECONDS),
		new/datum/track("Konyang Vibes #4", 'sound/music/ingame/konyang/konyang-4.ogg', 3 MINUTES + 8 SECONDS)
	)

/obj/structure/machinery/media/jukebox/audioconsole/update_icon()
	ClearOverlays()
	if(stat & (NOPOWER|BROKEN) || !anchored)
		if(stat & BROKEN)
			icon_state = "[state_base]-broken"
		else
			icon_state = "[state_base]-nopower"
		return
	icon_state = state_base
	if(music_player?.playing)
		AddOverlays("[state_base]-running")

/obj/structure/machinery/media/jukebox/audioconsole/wall
	icon = 'icons/obj/audioconsole_wall.dmi'
	density = FALSE
	anchored = TRUE

// Old-timey phonograph.
/obj/structure/machinery/media/jukebox/phonograph
	name = "phonograph"
	desc = "Play that funky music..."
	icon = 'icons/obj/jukebox.dmi'
	icon_state = "record"
	state_base = "record"
	tracks = list(
		new/datum/track("Boolean Sisters", 'sound/music/ingame/adhomai/boolean_sisters.ogg', 3 MINUTES + 17 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Electro Swing", 'sound/music/ingame/adhomai/electro_swing.ogg', 3 MINUTES + 18 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Le Swing", 'sound/music/ingame/adhomai/le_swing.ogg', 2 MINUTES + 11 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Posin", 'sound/music/ingame/adhomai/posin.ogg', 2 MINUTES + 50 SECONDS, /obj/item/music_cartridge/adhomai_swing)
	)

/obj/structure/machinery/media/jukebox/phonograph/update_icon()
	ClearOverlays()
	icon_state = state_base
	if(music_player?.playing)
		AddOverlays("[state_base]-running")

/obj/structure/machinery/media/jukebox/gramophone
	name = "gramophone"
	desc = "Play that vintage music!"
	icon = 'icons/obj/jukebox.dmi'
	icon_state = "gramophone"
	state_base = "gramophone"
	tracks = list(
		new/datum/track("Boolean Sisters", 'sound/music/ingame/adhomai/boolean_sisters.ogg', 3 MINUTES + 17 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Electro Swing", 'sound/music/ingame/adhomai/electro_swing.ogg', 3 MINUTES + 18 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Le Swing", 'sound/music/ingame/adhomai/le_swing.ogg', 2 MINUTES + 11 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Posin", 'sound/music/ingame/adhomai/posin.ogg', 2 MINUTES + 50 SECONDS, /obj/item/music_cartridge/adhomai_swing)
	)

/obj/structure/machinery/media/jukebox/gramophone/update_icon()
	ClearOverlays()
	icon_state = state_base
	if(music_player?.playing)
		AddOverlays("[state_base]-running")

/obj/structure/machinery/media/jukebox/calliope
	name = "calliope"
	desc = "A steam powered music instrument. This one is painted in bright colors."
	icon = 'maps/away/ships/tajara/circus/circus_sprites.dmi'
	icon_state = "calliope"
	state_base = "calliope"
	tracks = list(
		new/datum/track("Boolean Sisters", 'sound/music/ingame/adhomai/boolean_sisters.ogg', 3 MINUTES + 17 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Electro Swing", 'sound/music/ingame/adhomai/electro_swing.ogg', 3 MINUTES + 18 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Le Swing", 'sound/music/ingame/adhomai/le_swing.ogg', 2 MINUTES + 11 SECONDS, /obj/item/music_cartridge/adhomai_swing),
		new/datum/track("Posin", 'sound/music/ingame/adhomai/posin.ogg', 2 MINUTES + 50 SECONDS, /obj/item/music_cartridge/adhomai_swing)
	)

/obj/structure/machinery/media/jukebox/calliope/update_icon()
	return
