#define WHITEBOARD_RADIAL_WRITE "Write"
#define WHITEBOARD_RADIAL_DRAWING "Select Drawing"
#define WHITEBOARD_RADIAL_ERASE "Erase Board"

/// List of data passed over to tgui, obtained from whiteboard singletons. List contains lists of: "display_name", "icon", "icon_name", "singleton_path"
GLOBAL_LIST_EMPTY(whiteboard_overlay_cache)

// ---- large whiteboard, 64x32
/obj/structure/whiteboard
	name = "whiteboard"
	desc = "A whiteboard in classic design. Often associated with its sibling glassboard, perfect material to draw incomprehensible equations."
	icon = 'icons/obj/whiteboard.dmi'
	icon_state = "whiteboard"
	layer = OBJ_LAYER
	maxhealth = OBJECT_HEALTH_MEDIUM
	/// Singleton path to whiteboard overlays.
	var/overlay_choices_singleton = /singleton/whiteboard
	/// Written things on the whiteboard.
	var/written_contents
	/// Is someone currently interacting with the whiteboard?
	var/busy = FALSE
	/// Whether the overlay selection UI is currently waiting for a choice.
	var/selecting_overlay = FALSE
	/// Whether the active overlay selection should also commit draft_text on completion.
	var/should_commit_draft_text = FALSE
	/// Used to prevent pixel-shift mechanic spam.
	var/currently_pixel_shifting = FALSE
	/// For mapping purposes. Define this as one of the overlay icon_state's name (e.g. overlay_1).
	var/preset_overlay
	/// Holds unsaved text between input and do_after completion so interrupted edits are not lost.
	var/draft_text
	/// Current overlay icon_state applied to the whiteboard.
	var/drawing_choice
	/// List of radial menu labels mapped to their scaled /image icons.
	var/static/list/radial_menu_choices = list()

/obj/structure/whiteboard/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "You can write, change drawings, or erase [src] with a <b>pen</b>."
	. += "You can <b>ALT Click</b> to pixel-shift [src] to the wall. Only works for north direction when wheel brakes are locked!"
	. += "You can engage/release wheel brakes with the help of a <b>wrench</b>."

/obj/structure/whiteboard/examine(mob/user, distance, is_adjacent, infix, suffix, show_extended)
	. = ..()
	if(written_contents)
		to_chat(user, EXAMINE_BLOCK("The board reads: <br><br> [written_contents]"))

/obj/structure/whiteboard/Initialize()
	. = ..()
	if(!length(GLOB.whiteboard_overlay_cache))
		var/list/singleton_instances = GET_SINGLETON_SUBTYPE_MAP(overlay_choices_singleton)
		for(var/i in singleton_instances)
			var/singleton/whiteboard/S = GET_SINGLETON(i)
			var/overlay_image = image(icon = /obj/structure/whiteboard::icon, icon_state = S.icon_state)

			GLOB.whiteboard_overlay_cache.Add(list(list(
				"display_name" = S.name,
				"icon" = icon2base64(getFlatIcon(overlay_image)), // expensive but we only do it once
				"icon_name" = S.icon_state,
				"singleton_path" = "[S.type]"
			)))

	if(!length(radial_menu_choices))
		radial_menu_choices = list(
			WHITEBOARD_RADIAL_WRITE = image('icons/hud/action_buttons/actions.dmi', "pencil"),
			WHITEBOARD_RADIAL_DRAWING = image('icons/obj/whiteboard_portable.dmi', "whiteboard"),
			WHITEBOARD_RADIAL_ERASE = image('icons/hud/action_buttons/actions.dmi', "eraser")
		)

		var/matrix/scale = matrix().Scale(0.6)
		for(var/key in radial_menu_choices)
			var/image/icon_image = radial_menu_choices[key]
			icon_image.transform = scale

	if(preset_overlay)
		drawing_choice = preset_overlay
		update_icon()

/obj/structure/whiteboard/Move()
	. = ..()
	if(has_gravity())
		playsound(src, 'sound/effects/roll.ogg', 50, 1)

/obj/structure/whiteboard/AltClick(mob/user)
	if(!anchored)
		to_chat(user, SPAN_WARNING("You need the wheels locked first in order to secure [src] to a wall!"))
		return

	if(currently_pixel_shifting)
		return

	currently_pixel_shifting = TRUE
	if(!do_after(user, 0.5 SECOND))
		currently_pixel_shifting = FALSE
		return
	currently_pixel_shifting = FALSE
	animate(src, pixel_y = pixel_y == 0 ? 12 : 0, time = 0.2 SECOND)
	balloon_alert(user, "shifted")

/obj/structure/whiteboard/attackby(obj/item/attacking_item, mob/user)
	if(busy)
		to_chat(user, SPAN_WARNING("Someone is already drawing things on this board!"))
		return

	if(istype(attacking_item, /obj/item/pen))
		to_chat(user, SPAN_NOTICE("You start contemplating what to draw."))
		if(written_contents || drawing_choice)
			radial_selection(user)
		else if(handle_text(user, commit_immediately = FALSE))
			open_overlay_selector(user, commit_draft = TRUE)
		return

	else if(attacking_item.tool_behaviour == TOOL_WRENCH)
		animate(src, pixel_y = 0, time = 0.2 SECOND) // if we were pixel-shifted, return to our original state
		anchored = !anchored
		attacking_item.play_tool_sound(get_turf(src), 75)
		balloon_alert(user, "[anchored ? "secure" : "unsecure"]")
		user.visible_message("[user] [anchored ? "locks" : "unlocks"] [src]'s wheels.", \
					"You [anchored ? "locked" : "unlocked"] [src]'s wheels.", \
					"You hear a click.")
		return

	return ..()

/obj/structure/whiteboard/proc/radial_selection(mob/user)
	var/choice = show_radial_menu(
		user,
		src,
		radial_menu_choices,
		uniqueid = "whiteboard_[REF(src)]",
		radius = 42,
		require_near = TRUE,
		tooltips = TRUE,
	)

	if(!choice || QDELETED(src) || busy || !Adjacent(user) || user.incapacitated())
		return

	switch(choice)
		if(WHITEBOARD_RADIAL_WRITE)
			handle_text(user, commit_immediately = TRUE)
		if(WHITEBOARD_RADIAL_DRAWING)
			open_overlay_selector(user, commit_draft = FALSE)
		if(WHITEBOARD_RADIAL_ERASE)
			erase_board(user)

/obj/structure/whiteboard/proc/handle_text(mob/user, commit_immediately = TRUE)
	busy = TRUE
	var/default_text = draft_text ? draft_text : written_contents
	var/new_written_contents = tgui_input_text(user, "Write your text here", "Whiteboard Contents", default = default_text ? html2pencode(default_text) : "", \
		max_length = MAX_PAPER_MESSAGE_LEN, multiline = TRUE, encode = FALSE, preview_context = get_pencode_preview_context(FALSE, TRUE, TRUE, TRUE, MAX_PAPER_MESSAGE_LEN),)

	// since we sleep while tgui_input, we also check if anything changed
	if(!new_written_contents || QDELETED(src) || QDELETED(user) || !Adjacent(user) || user.incapacitated())
		busy = FALSE
		return FALSE

	var/sanitized_text = pencode2html(sanitize(new_written_contents, max_length = MAX_PAPER_MESSAGE_LEN, encode = 0, trim = 0, extra = 0))
	if(sanitized_text == written_contents) // if untouched, cancel it
		to_chat(user, SPAN_WARNING("You withdraw your pen in thought, [src] remains untouched."))
		draft_text = null
		busy = FALSE
		return FALSE

	draft_text = sanitized_text
	if(!commit_immediately) // if it's not called from the radial menu, we end here and let the handle_drawing() finalize the writing
		return TRUE

	playsound(get_turf(src), SFX_WHITEBOARD_SCRIBBLE, 60, FALSE)
	if(!do_after(user, 2 SECONDS, src))
		busy = FALSE
		return FALSE

	written_contents = draft_text
	draft_text = null
	busy = FALSE
	return TRUE

/obj/structure/whiteboard/proc/open_overlay_selector(mob/user, commit_draft = FALSE)
	busy = TRUE
	selecting_overlay = TRUE
	should_commit_draft_text = commit_draft
	ui_interact(user)

/obj/structure/whiteboard/proc/handle_drawing(mob/user, chosen_overlay, commit_draft = FALSE)
	playsound(get_turf(src), SFX_WHITEBOARD_SCRIBBLE, 60, FALSE)
	if(!do_after(user, 2 SECONDS, src))
		busy = FALSE
		return

	drawing_choice = chosen_overlay
	if(commit_draft)
		written_contents = draft_text
		draft_text = null
	update_icon()
	busy = FALSE

/obj/structure/whiteboard/proc/erase_board(mob/user)
	busy = TRUE
	if(!do_after(user, 1 SECOND, src))
		busy = FALSE
		return

	written_contents = null
	draft_text = null
	drawing_choice = null
	update_icon()
	busy = FALSE
	to_chat(user, SPAN_NOTICE("You erase the contents of [src]."))

/obj/structure/whiteboard/update_icon()
	ClearOverlays()
	if(drawing_choice)
		AddOverlays(get_drawing_overlay())

/obj/structure/whiteboard/proc/get_drawing_overlay()
	return drawing_choice

// ---- UI code

/obj/structure/whiteboard/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "OverlayChoice", capitalize_first_letters(name))
		ui.open()

/obj/structure/whiteboard/ui_static_data(mob/user)
	var/list/data = list()
	data["contents"] = GLOB.whiteboard_overlay_cache
	return data

/obj/structure/whiteboard/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	var/mob/user = ui.user
	add_fingerprint(user)
	switch(action)
		if("select_overlay")
			if(!selecting_overlay)
				return TRUE
			var/chosen_overlay = params["choice"]

			var/commit_draft = should_commit_draft_text
			selecting_overlay = FALSE
			should_commit_draft_text = FALSE
			SStgui.close_uis(src)
			INVOKE_ASYNC(src, PROC_REF(handle_drawing), user, chosen_overlay, commit_draft)

	. = TRUE

/obj/structure/whiteboard/ui_close(mob/user, datum/tgui/ui)
	. = ..()

	if(selecting_overlay) // closed without choosing an overlay
		selecting_overlay = FALSE
		should_commit_draft_text = FALSE
		busy = FALSE
		to_chat(user, SPAN_WARNING("You withdraw your pen in thought, [src] remains untouched."))

// ---- Portable whiteboard, 32x32
/obj/item/portable_whiteboard
	name = "portable whiteboard"
	desc = "A compact whiteboard folded into a portable frame, ready to be deployed on any unexpected seminar!"
	icon = 'icons/obj/whiteboard_portable.dmi'
	icon_state = "whiteboard_case"
	item_state = "whiteboard_case"
	contained_sprite = TRUE
	force = 18
	throw_speed = 1
	throw_range = 4
	w_class = WEIGHT_CLASS_BULKY
	attack_verb = list("attacked", "bashed", "battered", "bludgeoned", "whacked")
	drop_sound = 'sound/items/drop/toolbox.ogg'
	pickup_sound = 'sound/items/pickup/toolbox.ogg'
	/// Used to keep track of folding process to prevent spams.
	var/currently_unfolding = FALSE

/obj/item/portable_whiteboard/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "You can <b>ALT Click</b> to deploy [src]. It must be on the floor first!"

/obj/item/portable_whiteboard/AltClick(mob/user)
	if(loc == user)
		to_chat(user, SPAN_WARNING("[src] needs to be standing on the floor in order to be unfolded!"))
		return

	if(currently_unfolding)
		return

	currently_unfolding = TRUE
	if(!do_after(user, 3 SECONDS))
		currently_unfolding = FALSE
		return

	new /obj/structure/whiteboard/portable(get_turf(src))
	playsound(get_turf(src), 'sound/items/storage/briefcase.ogg', 50)
	qdel(src)

/obj/structure/whiteboard/portable
	name = "portable whiteboard"
	desc = "A compact whiteboard folded into a portable frame, ready to be deployed on any unexpected seminar!"
	icon = 'icons/obj/whiteboard_portable.dmi'
	anchored = FALSE
	/// Used to keep track of folding process to prevent spams.
	var/currently_folding = FALSE

/obj/structure/whiteboard/portable/AltClick(mob/user)
	if(busy)
		to_chat(user, SPAN_WARNING("Someone is already using [src]!"))
		return

	if(currently_folding)
		return

	currently_folding = TRUE
	if(!do_after(user, 3 SECONDS, src))
		currently_folding = FALSE
		return

	new /obj/item/portable_whiteboard(get_turf(src))
	playsound(get_turf(src), 'sound/items/storage/briefcase.ogg', 50)
	qdel(src)

/obj/structure/whiteboard/portable/get_drawing_overlay()
	var/image/overlay_image = image(icon = /obj/structure/whiteboard::icon, icon_state = drawing_choice)
	overlay_image.transform *= 0.5
	overlay_image.pixel_w = -16
	overlay_image.pixel_z = 2
	return overlay_image

// ---- Whiteboard overlay singletons

/singleton/whiteboard
	var/name = "placeholder"
	var/icon_state = ""

/singleton/whiteboard/bar_chart
	name = "Bar chart"
	icon_state = "overlay_1"

/singleton/whiteboard/pie_chart
	name = "Pie chart"
	icon_state = "overlay_2"

/singleton/whiteboard/spacetime_diagram
	name = "Spacetime diagram"
	icon_state = "overlay_3"

/singleton/whiteboard/geometric_chart
	name = "Geometric chart"
	icon_state = "overlay_4"

/singleton/whiteboard/scribbles
	name = "Scribbles"
	icon_state = "overlay_5"

/singleton/whiteboard/gun_diagram
	name = "Gun diagram"
	icon_state = "overlay_6"

/singleton/whiteboard/circle_chart
	name = "Circle chart"
	icon_state = "overlay_7"

/singleton/whiteboard/display_chart
	name = "Display chart"
	icon_state = "overlay_8"

/singleton/whiteboard/todays_menu
	name = "Today's menu"
	icon_state = "overlay_9"

/singleton/whiteboard/calculations
	name = "Calculations"
	icon_state = "overlay_10"

/singleton/whiteboard/erased_board
	name = "Erased board"
	icon_state = "overlay_11"

/singleton/whiteboard/wavelenghth
	name = "Wavelength"
	icon_state = "overlay_12"

/singleton/whiteboard/grafitti
	name = "Grafitti"
	icon_state = "overlay_13"

/singleton/whiteboard/archeological
	name = "Archeological"
	icon_state = "overlay_14"

/singleton/whiteboard/horizon
	name = "SCCV Horizon"
	icon_state = "overlay_15"

/singleton/whiteboard/thrust
	name = "Thrust diagram"
	icon_state = "overlay_16"

/singleton/whiteboard/navchart
	name = "Navigation chart"
	icon_state = "overlay_17"

/singleton/whiteboard/tasks
	name = "Task list"
	icon_state = "overlay_18"

#undef WHITEBOARD_RADIAL_WRITE
#undef WHITEBOARD_RADIAL_DRAWING
#undef WHITEBOARD_RADIAL_ERASE
