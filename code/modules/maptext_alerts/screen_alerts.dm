/*
* These are ported from TGMC and are hopefully more flexible than text blurbs
*/

/**
 * proc for playing a screen_text on a mob.
 * enqueues it if a screen text is running and plays i otherwise
 * Arguments:
 * * text: text we want to be displayed
 * * alert_type: typepath for screen text type we want to play here
 * * override_color: the color of the text to use
 */
/mob/proc/play_screen_text(text, alert_type = /atom/movable/screen/text/screen_text, override_color = "#FFFFFF")
	if(!client)
		return

	var/atom/movable/screen/text/screen_text/text_box = new alert_type()
	text_box.text_to_play = text
	text_box.player = client
	if(override_color)
		text_box.color = override_color

	LAZYADD(client.screen_texts, text_box)
	if(LAZYLEN(client.screen_texts) == 1) //lets only play one at a time, for thematic effect and prevent overlap
		INVOKE_ASYNC(text_box, TYPE_PROC_REF(/atom/movable/screen/text/screen_text, play_to_client))

/atom/movable/screen/text/screen_text
	icon = null
	icon_state = null
	alpha = 255

	maptext_height = 64
	maptext_width = 480
	maptext_x = 0
	maptext_y = 0
	screen_loc = "CENTER,TOP-3"

	/// Tile offset below the viewport's top row.
	VAR_PROTECTED/screen_top_offset = 3

	///Time taken to fade in as we start printing text
	var/fade_in_time = 0
	///Time before fade out after printing is finished
	var/fade_out_delay = 2 SECONDS
	///Time taken when fading out after fade_out_delay
	var/fade_out_time = 0.5 SECONDS
	///delay between playing each letter. in general use 1 for fluff and 0.5 for time sensitive messsages
	var/play_delay = 0.5
	///letters to update by per text to per play_delay
	var/letters_per_update = 1

	///opening styling for the message
	var/style_open = "<div class='langchat' style='text-align:center' valign='top'>"
	///closing styling for the message
	var/style_close = "</div>"
	///var for the text we are going to play
	var/text_to_play
	///The client that this text is for
	var/client/player

/atom/movable/screen/text/screen_text/command_order
	maptext_height = 64
	maptext_width = 480
	maptext_x = 0
	maptext_y = 0
	screen_loc = "CENTER,TOP-3"

	letters_per_update = 2
	fade_out_delay = 4.5 SECONDS
	style_open = "<div class='langchat big' style='text-align:center' valign='top'>"
	style_close = "</div>"

/atom/movable/screen/text/screen_text/low_integrity_message
	maptext_height = 64
	maptext_width = 480
	maptext_x = 0
	maptext_y = 0
	screen_loc = "CENTER,TOP-3"

	letters_per_update = 1
	fade_out_delay = 6 SECONDS
	style_open = "<div class='langchat big' style='text-align:center' valign='top'>"
	style_close = "</div>"

/atom/movable/screen/text/screen_text/mental_message
	maptext_height = 64
	maptext_width = 480
	maptext_x = 0
	maptext_y = 0
	screen_loc = "CENTER,TOP-3"

	letters_per_update = 1
	fade_out_delay = 8 SECONDS
	style_open = "<div class='langchat big' style='text-align:center' valign='top'>"
	style_close = "</div>"

/atom/movable/screen/text/screen_text/adpi_message/psiren_spam
	screen_top_offset = 7

	play_delay = 0.1
	letters_per_update = 1
	fade_out_delay = 1 SECONDS

	style_open = "<div class='langchat big' style='text-align:center' valign='top'>"
	style_close = "</div>"


/atom/movable/screen/text/screen_text/adpi_message/psiren_spam/Initialize()
	var/random_shift = rand(1,4)
	if(prob(50))
		random_shift *= -1
	pixel_x = random_shift * (ICON_SIZE_X + 2)
	pixel_y = random_shift * (2 - ICON_SIZE_Y)
	..()
	return INITIALIZE_HINT_NORMAL

///proc for actually playing this screen_text on a mob.
/atom/movable/screen/text/screen_text/proc/play_to_client()
	if(QDELETED(player))
		qdel(src)
		return

	var/list/view_size = view_to_pixels(player.view)
	maptext_width = min(initial(maptext_width), view_size[1])
	var/horizontal_space = max(0, (view_size[1] - maptext_width) * 0.5)
	pixel_x = (maptext_width - ICON_SIZE_X) * -0.5 + clamp(pixel_x, -horizontal_space, horizontal_space)
	screen_loc = "CENTER,TOP-[screen_top_offset]"
	var/measured_height
	WXH_TO_HEIGHT(player.MeasureText("[style_open][text_to_play][style_close]", null, maptext_width), measured_height)
	if(QDELETED(src) || QDELETED(player))
		return
	if(measured_height)
		maptext_height = max(initial(maptext_height), ceil(measured_height * 1.25))
		// Keep the top edge in place as wrapped lines extend the box downward.
		maptext_y = initial(maptext_y) + initial(maptext_height) - maptext_height

	if(maptext_height <= view_size[2])
		var/text_bottom = view_size[2] - (screen_top_offset + 1) * ICON_SIZE_Y + maptext_y
		pixel_y = clamp(pixel_y, -text_bottom, view_size[2] - text_bottom - maptext_height)

	player.add_to_screen(src)
	if(fade_in_time)
		animate(src, alpha = 255)
	var/list/lines_to_skip = list()
	var/static/html_locate_regex = regex("<.*>")
	var/tag_position = findtext(text_to_play, html_locate_regex)
	var/reading_tag = TRUE
	while(tag_position)
		if(reading_tag)
			if(text_to_play[tag_position] == ">")
				reading_tag = FALSE
			lines_to_skip += tag_position
			tag_position++
		else
			tag_position = findtext(text_to_play, html_locate_regex, tag_position)
			reading_tag = TRUE

	for(var/letter = 2 to length(text_to_play) + letters_per_update step letters_per_update)
		if(letter in lines_to_skip)
			continue
		maptext = "[style_open][copytext_char(text_to_play, 1, letter)][style_close]"
		sleep(play_delay)

	addtimer(CALLBACK(src, PROC_REF(after_play)), fade_out_delay)

///handles post-play effects like fade out after the fade out delay
/atom/movable/screen/text/screen_text/proc/after_play()
	if(!fade_out_time)
		end_play()
		return

	animate(src, alpha = 0, time = fade_out_time)
	addtimer(CALLBACK(src, PROC_REF(end_play)), fade_out_time)

///ends the play then deletes this screen object and plays the next one in queue if it exists
/atom/movable/screen/text/screen_text/proc/end_play()
	if(!player)
		qdel(src)
		return

	player.remove_from_screen(src)
	LAZYREMOVE(player.screen_texts, src)
	qdel(src)

	if(QDELETED(player))
		QDEL_NULL_LIST(player.screen_texts)
		return

	if(LAZYLEN(player.screen_texts))
		player.screen_texts[1].play_to_client() // Theres more?
