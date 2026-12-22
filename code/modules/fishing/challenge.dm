#define FISHING_BITE_WINDOW (3 SECONDS)
#define FISHING_UPDATE_INTERVAL (0.1 SECONDS)

/obj/effect/fishing_float
	name = "fishing float"
	icon = 'icons/obj/fishing/fishing.dmi'
	icon_state = "float"
	layer = MOB_LAYER + 0.2
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE

/// A single cast owns the float, line, input handlers, timers and UI until it is reeled in.
/datum/fishing_challenge
	var/mob/angler
	var/obj/item/fishing_rod/rod
	var/turf/water
	var/datum/fishing_ground/ground
	var/obj/effect/fishing_float/bobber
	var/obj/effect/mark/line
	var/next_bite
	var/bite_started
	var/last_click
	var/obj/item/caught_fish/species
	var/datum/fishing_fight/fight
	var/fight_started
	var/update_timer
	var/datum/tgui/panel

/datum/fishing_challenge/New(mob/angler, obj/item/fishing_rod/rod, turf/water, datum/fishing_ground/ground)
	..()
	src.angler = angler
	src.rod = rod
	src.water = water
	src.ground = ground

/datum/fishing_challenge/proc/start()
	bobber = new(water)
	line = new(water)
	line.name = "fishing line"
	line.layer = bobber.layer - 0.1
	rod.update_icon()
	update_line()
	RegisterSignal(angler, COMSIG_MOB_CLICKON, PROC_REF(on_click))
	RegisterSignals(angler, list(COMSIG_QDELETING, COMSIG_MOB_LOGOUT), PROC_REF(interrupt))
	RegisterSignals(water, list(COMSIG_QDELETING, COMSIG_TURF_CHANGE), PROC_REF(interrupt))
	RegisterSignal(rod, COMSIG_MOVABLE_MOVED, PROC_REF(interrupt))
	RegisterSignal(bobber, COMSIG_QDELETING, PROC_REF(interrupt))
	START_PROCESSING(SSfast_process, src)
	playsound(water, 'sound/effects/slosh.ogg', 40, TRUE)
	to_chat(angler, SPAN_NOTICE("You cast your line. [rod.auto_reel ? "The reel will take over when a fish bites." : "Left-click the water when the float dips!"]"))
	wait_for_bite()

/datum/fishing_challenge/Destroy()
	STOP_PROCESSING(SSfast_process, src)
	if(update_timer)
		deltimer(update_timer)
	if(rod?.challenge == src)
		rod.challenge = null
		if(!QDELETED(rod))
			rod.update_icon()
	if(panel && !panel.closing)
		panel.close()
	panel = null
	QDEL_NULL(fight)
	QDEL_NULL(line)
	if(bobber)
		UnregisterSignal(bobber, COMSIG_QDELETING)
		QDEL_NULL(bobber)
	angler = null
	rod = null
	water = null
	ground = null
	return ..()

/datum/fishing_challenge/proc/interrupt(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/fishing_challenge/proc/valid_cast()
	return !QDELETED(rod) && rod.challenge == src && !QDELETED(line) && rod.can_cast(angler, water) && water.fishing_ground() == ground

/// The line is anchored to the float's tile, independent of its bobbing animation.
/datum/fishing_challenge/proc/update_line()
	var/tip_x = 0
	var/tip_y = 0
	var/mob/living/carbon/human/holder = astype(angler)
	if(holder)
		var/image/held = holder.held_item_overlays[holder.get_bp_holding(rod)]
		if(held)
			// The rod tip sits 15 pixels out from the center and 13 up.
			tip_x = held.pixel_x + SIGN(held.pixel_x) * 15
			tip_y = held.pixel_y + 13

	var/dx = (water.x - angler.x) * world.icon_size - tip_x - angler.pixel_x
	var/dy = (water.y - angler.y) * world.icon_size - tip_y - angler.pixel_y
	if(line.pixel_x == -dx && line.pixel_y == -dy)
		return
	line.pixel_x = -dx
	line.pixel_y = -dy
	var/cast_length = sqrt(dx * dx + dy * dy)
	if(!cast_length)
		line.ClearOverlays()
		return

	// Project a hanging catenary onto the map. Limit the sag on long casts and
	// bow steep casts slightly outwards so the curve stays visible from above.
	var/tension = max(cast_length, cast_length * cast_length / (5 * world.icon_size))
	var/end_height = fcosh(cast_length / (2 * tension))
	var/drift = SIGN(tip_x) * 0.65 * max(0, abs(dy) - abs(dx)) / cast_length
	var/segment_count = max(4, ceil(cast_length / 12))
	var/list/segments = list()
	var/last_x = 0
	var/last_y = 0
	for(var/i in 1 to segment_count)
		var/t = i / segment_count
		var/sag = tension * (end_height - fcosh((t - 0.5) * cast_length / tension))
		var/x = dx * t + drift * sag
		var/y = dy * t - sag
		var/step_x = x - last_x
		var/step_y = y - last_y
		var/step_length = sqrt(step_x * step_x + step_y * step_y)

		// AP's 1x16 line sits off-center in its 32x32 frame. Overlap the
		// joins by half a pixel to avoid gaps when the segments turn.
		var/matrix/pose = matrix()
		pose.Translate(-13.5, -3)
		pose.Scale(1, (step_length + 0.5) / 16)
		pose.Turn(delta_to_angle(step_x, step_y))
		pose.Translate((last_x + x) / 2, (last_y + y) / 2)
		var/mutable_appearance/segment = mutable_appearance('icons/obj/fishing/fishing.dmi', "line_overlay")
		segment.appearance_flags &= ~PIXEL_SCALE
		segment.transform = pose
		segments += segment
		last_x = x
		last_y = y
	line.SetOverlays(segments)

/datum/fishing_challenge/proc/wait_for_bite()
	bite_started = null
	last_click = world.time
	next_bite = world.time + rand(3 SECONDS, 25 SECONDS)
	animate(bobber, pixel_z = 1, time = 1 SECOND, loop = -1)
	animate(pixel_z = -1, time = 1 SECOND)

/datum/fishing_challenge/process(seconds_per_tick)
	if(!valid_cast())
		if(rod && angler?.get_active_hand() != rod)
			to_chat(angler, SPAN_WARNING("You stopped fishing. Keep the rod in your active hand."))
		else if(rod && get_dist(angler, water) > rod.cast_range)
			to_chat(angler, SPAN_WARNING("You moved too far from the float. Move closer and cast again."))
		else
			to_chat(angler, SPAN_WARNING("Your line goes slack. Cast again to keep fishing."))
		qdel(src)
		return
	update_line()
	if(fight)
		return
	if(!bite_started)
		if(world.time < next_bite)
			return
		bite_started = world.time
		playsound(water, 'sound/effects/bubbles.ogg', 55, TRUE)
		bobber.balloon_alert(angler, "a bite!")
		animate(bobber, pixel_z = 4, time = 0.3 SECONDS, loop = -1)
		animate(pixel_z = -4, time = 0.3 SECONDS)
		if(rod.auto_reel)
			hook_fish()
		return
	if(world.time >= bite_started + FISHING_BITE_WINDOW)
		bobber.balloon_alert(angler, "missed the bite!")
		wait_for_bite()
	else if(world.time >= bite_started + 2 SECONDS && next_bite)
		next_bite = null
		bobber.balloon_alert(angler, "click now!")
		animate(bobber, pixel_z = 5, time = 0.2 SECONDS, loop = -1)
		animate(pixel_z = -5, time = 0.2 SECONDS)

/datum/fishing_challenge/proc/on_click(mob/source, atom/target, list/modifiers)
	SIGNAL_HANDLER
	if(target == rod || istype(target, /atom/movable/screen) || modifiers[SHIFT_CLICK] || modifiers[CTRL_CLICK] || modifiers[ALT_CLICK] || modifiers[MIDDLE_CLICK])
		return
	if(!valid_cast())
		qdel(src)
		return
	if(!fight && modifiers[RIGHT_CLICK])
		to_chat(angler, SPAN_NOTICE("You reel in your line."))
		qdel(src)
		return COMSIG_MOB_CANCEL_CLICKON
	if(!fight && modifiers[LEFT_CLICK] && !rod.auto_reel && world.time >= last_click + 0.3 SECONDS)
		last_click = world.time
		if(!bite_started)
			next_bite = min(next_bite + rand(3 SECONDS, 5 SECONDS), world.time + 30 SECONDS)
			bobber.balloon_alert(angler, "wait for a bite!")
		else if(world.time < bite_started + FISHING_BITE_WINDOW)
			hook_fish()
	return COMSIG_MOB_CANCEL_CLICKON

/datum/fishing_challenge/proc/hook_fish()
	species = ground.roll_catch(rod)
	if(!species || !angler.client)
		to_chat(angler, SPAN_WARNING("You reel in your line without a catch.[rod.bait ? " Your bait is still on the hook." : ""]"))
		qdel(src)
		return
	fight = new(rod, species, ground.difficulty, world.time - bite_started)
	animate(bobber, pixel_z = 0, time = 0.2 SECONDS)
	if(!rod.auto_reel)
		RegisterSignal(angler.client, COMSIG_CLIENT_MOUSEDOWN, PROC_REF(on_mouse_down))
		RegisterSignal(angler.client, COMSIG_CLIENT_MOUSEUP, PROC_REF(on_mouse_up))
	INVOKE_ASYNC(src, PROC_REF(open_panel))

/datum/fishing_challenge/proc/on_mouse_down(client/source, atom/target, location, control, params)
	SIGNAL_HANDLER
	if(target == rod || istype(target, /atom/movable/screen))
		return
	var/list/modifiers = params2list(params)
	if(modifiers[LEFT_CLICK])
		fight.input_direction = 1
	else if(modifiers[RIGHT_CLICK] && fight.bidirectional)
		fight.input_direction = -1

/datum/fishing_challenge/proc/on_mouse_up(client/source)
	SIGNAL_HANDLER
	fight.input_direction = 0

/datum/fishing_challenge/proc/open_panel()
	if(!valid_cast())
		qdel(src)
		return
	panel = new(angler, src, "Fishing", "Fishing")
	panel.set_autoupdate(FALSE)
	if(!panel.open())
		qdel(src)
		return
	// Allow the assets to load, but never wait indefinitely for a client acknowledgement.
	addtimer(CALLBACK(src, PROC_REF(start_fight)), 5 SECONDS, TIMER_DELETE_ME)

/datum/fishing_challenge/proc/start_fight()
	if(update_timer || QDELETED(src))
		return
	fight_started = world.time
	update_timer = addtimer(CALLBACK(src, PROC_REF(update_fight)), FISHING_UPDATE_INTERVAL, TIMER_LOOP | TIMER_STOPPABLE | TIMER_DELETE_ME)

/datum/fishing_challenge/proc/update_fight()
	if(QDELETED(panel) || !valid_cast())
		qdel(src)
		return
	var/elapsed = world.time - fight_started
	fight.advance_to(elapsed)
	if(fight.completion >= 100)
		playsound(water, 'sound/effects/slosh.ogg', 60, TRUE)
		if(ground.land(angler, species, fight.size_multiplier()) && rod.bait && !ground.simulated && prob(80))
			var/obj/item/spent = rod.bait
			rod.bait = null
			qdel(spent)
			to_chat(angler, SPAN_NOTICE("The fish stripped the bait from your hook."))
		qdel(src)
		return
	if(fight.completion <= 0 || elapsed >= fight.time_limit)
		to_chat(angler, SPAN_WARNING("The fish got away!"))
		qdel(src)
		return
	panel.send_update()

/datum/fishing_challenge/ui_host(mob/user)
	return rod

/datum/fishing_challenge/ui_state(mob/user)
	return GLOB.hands_state

/datum/fishing_challenge/ui_status(mob/user, datum/ui_state/state)
	if(user != angler || !fight || !valid_cast())
		return UI_CLOSE
	return ..()

/datum/fishing_challenge/ui_close(mob/user)
	. = ..()
	if(!QDELETED(src) && user == angler)
		qdel(src)

/datum/fishing_challenge/ui_assets(mob/user)
	return list(
		get_asset_datum(/datum/asset/spritesheet/fishing_hud),
		get_asset_datum(/datum/asset/simple/namespaced/pixellari),
	)

/datum/fishing_challenge/ui_static_data(mob/user)
	return list(
		"bait_height" = fight.bait_height,
		"auto_reel" = fight.auto_reel,
		"bidirectional" = fight.bidirectional,
	)

/datum/fishing_challenge/ui_data(mob/user)
	var/elapsed = fight_started ? world.time - fight_started : 0
	return list(
		"fish" = round(fight.fish.position),
		"bait" = round(fight.bait_position),
		"progress" = round(fight.completion),
		"quality" = fight.size_multiplier(),
		"seconds" = ceil((fight.time_limit - elapsed) / (1 SECOND)),
	)

/datum/fishing_challenge/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || ui != panel || ui.user != angler || !fight || !valid_cast())
		return
	if(action == "ready")
		start_fight()
	else if(action == "reel" && !fight.auto_reel)
		var/direction = params["direction"]
		if(direction == 0 || direction == 1 || (direction == -1 && fight.bidirectional))
			fight.input_direction = direction

/datum/asset/simple/namespaced/pixellari
	assets = list("Pixellari.ttf" = 'interface/fonts/Pixellari.ttf')
	parents = list("pixellari.css" = 'interface/fonts/pixellari.css')

/datum/asset/spritesheet/fishing_hud
	name = "fishing_hud"

/datum/asset/spritesheet/fishing_hud/create_spritesheets()
	for(var/state in list("background_default", "frame_wood", "fish", "bait_top", "bait_bottom", "bait_bar", "completion_overlay"))
		Insert(state, 'icons/obj/fishing/fishing_hud.dmi', state)

#undef FISHING_UPDATE_INTERVAL
#undef FISHING_BITE_WINDOW
