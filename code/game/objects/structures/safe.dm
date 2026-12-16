/*
CONTAINS:
SAFES
FLOOR SAFES
*/

#define SAFE_CLUES_NONE 0
#define SAFE_CLUES_STANDARD 1
#define SAFE_CLUES_ENHANCED 2

//SAFES
/obj/structure/safe
	name = "safe"
	desc = "A huge chunk of metal with a dial embedded in it. Fine print on the dial reads \"Scarborough Arms - 2 tumbler safe, guaranteed thermite resistant, explosion resistant, and assistant resistant.\""
	icon = 'icons/obj/containers/safe.dmi'
	icon_state = "safe"
	anchored = 1
	density = 1
	climbable = TRUE
	surface_height = 22
	var/broken = FALSE	//is the tumbler broken into
	var/open = 0		//is the safe open?
	var/tumbler_1_pos	//the tumbler position- from 0 to 71
	var/tumbler_1_open	//the tumbler position to open at- 0 to 71
	var/tumbler_2_pos
	var/tumbler_2_open
	var/dial = 0		//where is the dial pointing?
	var/maxspace = 24	//the maximum combined w_class of stuff in the safe

	// Variables (Drill)
	var/obj/item/thermal_drill/drill	// The currently placed thermal drill, if any.
	/// Whether a drill is being attached, removed, or switched on/off.
	var/drill_busy = FALSE
	var/time_to_drill = 300 SECONDS		// Drill duration of the current thermal drill.
	var/last_drill_time = 0				// Last world.time the drill time was checked. Used to reduce time_to_drill accurately
	var/image/drill_overlay				// The drill overlay image to display during the drilling process.
	var/drill_x_offset = -4				// The X pixel offset for the drill
	var/drill_y_offset = -8				// The Y pixel offset for the drill

/obj/structure/safe/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(broken)
		. += SPAN_WARNING("\The [src]'s locking system has been drilled open!")
	else if(time_to_drill < 300 SECONDS)
		var/time_left = get_drill_seconds_remaining()
		. += SPAN_WARNING("There are only [time_left] second\s of drilling left until \the [src] is broken!")

/obj/structure/safe/Initialize()
	. = ..()
	tumbler_1_pos = rand(0, 71)
	tumbler_1_open = rand(0, 71)

	tumbler_2_pos = rand(0, 71)
	tumbler_2_open = min(71 , max( 1 , abs(tumbler_1_open + rand(-34, 34))))
	for(var/obj/item/I in loc)
		var/used_space = get_used_space()
		if(used_space >= maxspace)
			return
		if(I.w_class + used_space <= maxspace)
			I.forceMove(src)

/obj/structure/safe/Destroy()
	if(drill)
		drill.soundloop.stop()
		drill.forceMove(loc)
		drill = null
	return ..()

/// Calculate capacity from current contents, excluding the attached drill.
/obj/structure/safe/proc/get_used_space()
	. = 0
	for(var/obj/item/stored_item in contents)
		if(stored_item != drill)
			. += stored_item.w_class

/// Return remaining drilling seconds at the attached drill's speed, including time since the last processing tick.
/obj/structure/safe/proc/get_drill_seconds_remaining()
	var/time_multiplier = drill ? drill.time_multiplier : 1
	var/remaining_time = time_to_drill / time_multiplier
	if(datum_flags & DF_ISPROCESSING)
		remaining_time -= world.time - last_drill_time
	return max(CEILING(remaining_time / (1 SECOND), 1), 0)

/obj/structure/safe/proc/check_unlocked(mob/user)
	if(tumbler_1_pos == tumbler_1_open && tumbler_2_pos == tumbler_2_open)
		if(user) visible_message("<b>[pick("Spring", "Sprang", "Sproing", "Clunk", "Krunk")]!</b>", visible_message_flags = LOCAL_MESSAGE)
		return 1
	return 0

/// Stethoscopes and active sensitive hearing provide clues; very sensitive hearing or combining both improves them.
/obj/structure/safe/proc/get_clue_level(mob/living/carbon/human/user)
	if(!ishuman(user) || !user.can_hear())
		return SAFE_CLUES_NONE
	var/has_stethoscope = user.get_held_type(/obj/item/clothing/accessory/stethoscope)
	var/hearing_sensitivity = user.is_listening() ? user.get_hearing_sensitivity() : HEARING_NORMAL
	if(hearing_sensitivity >= HEARING_VERY_SENSITIVE || (hearing_sensitivity >= HEARING_SENSITIVE && has_stethoscope))
		return SAFE_CLUES_ENHANCED
	if(has_stethoscope || hearing_sensitivity >= HEARING_SENSITIVE)
		return SAFE_CLUES_STANDARD
	return SAFE_CLUES_NONE

/// Describe only a tumbler that just moved. Enhanced hearing adds identification and a clue one step from alignment.
/obj/structure/safe/proc/tumbler_feedback(mob/user, clue_level, position, unlock_position, second_tumbler = FALSE)
	if(clue_level == SAFE_CLUES_NONE)
		return
	var/movement_sound = second_tumbler ? pick("click", "chink", "clink") : pick("clack", "scrape", "clank")
	var/mechanism = second_tumbler ? "light" : "heavy"
	if(clue_level == SAFE_CLUES_ENHANCED)
		movement_sound = second_tumbler ? "light internal click" : "heavy internal clack"
	to_chat(user, SPAN_NOTICE("You hear a [movement_sound] from [src]."))
	if(position == unlock_position)
		var/alignment_sound = second_tumbler ? pick("tink", "krink", "plink") : pick("tonk", "krunk", "plunk")
		if(clue_level == SAFE_CLUES_ENHANCED)
			to_chat(user, SPAN_NOTICE("You hear a [alignment_sound] as the [mechanism] mechanism settles into place inside [src]."))
		else
			to_chat(user, SPAN_NOTICE("You hear a [alignment_sound] from [src]."))
	else if(clue_level == SAFE_CLUES_ENHANCED && (increment(position) == unlock_position || decrement(position) == unlock_position))
		to_chat(user, SPAN_NOTICE("You hear faint rubbing from the [mechanism] mechanism inside [src]."))


/obj/structure/safe/proc/decrement(num)
	num -= 1
	if(num < 0)
		num = 71
	return num


/obj/structure/safe/proc/increment(num)
	num += 1
	if(num > 71)
		num = 0
	return num


/obj/structure/safe/update_icon()
	if(open)
		if(broken)
			icon_state = "[initial(icon_state)]-open-broken"
		else
			icon_state = "[initial(icon_state)]-open"
	else
		if(broken)
			icon_state = "[initial(icon_state)]-broken"
		else
			icon_state = initial(icon_state)

	CutOverlays(drill_overlay)
	if(istype(drill, /obj/item/thermal_drill))
		var/drill_icon = istype(drill, /obj/item/thermal_drill/diamond_drill) ? "d" : "h"
		var/state = "[initial(icon_state)]_[drill_icon]-drill-[(datum_flags & DF_ISPROCESSING) ? "on" : "off"]"
		drill_overlay = image(icon = 'icons/effects/drill.dmi', icon_state = state, pixel_x = drill_x_offset, pixel_y = drill_y_offset)
		AddOverlays(drill_overlay)

/obj/structure/safe/attack_hand(mob/user)
	. = ..()
	ui_interact(user)

/obj/structure/safe/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/safe/ui_status(mob/user, datum/ui_state/state)
	. = ..()
	if(!ishuman(user))
		return UI_CLOSE

/obj/structure/safe/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Safe", name, 420, 540)
		ui.open()

/obj/structure/safe/ui_data(mob/user)
	var/list/data = list()
	data["open"] = open
	data["broken"] = broken
	data["dial"] = dial * 5
	data["can_hear"] = user.can_hear()
	var/clue_level = get_clue_level(user)
	data["can_hear_clues"] = clue_level >= SAFE_CLUES_STANDARD
	data["enhanced_clues"] = clue_level == SAFE_CLUES_ENHANCED
	data["drill_attached"] = !isnull(drill)
	data["drill_running"] = !!(datum_flags & DF_ISPROCESSING)
	data["drill_busy"] = drill_busy
	data["drill_seconds"] = get_drill_seconds_remaining()
	data["max_space"] = maxspace
	var/list/stored_items = list()
	if(open)
		data["used_space"] = get_used_space()
		for(var/obj/item/stored_item in contents)
			if(stored_item == drill)
				continue
			stored_items += list(list("name" = stored_item.name, "ref" = REF(stored_item)))
	data["contents"] = stored_items
	return data

/obj/structure/safe/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	if(!ishuman(user) || !user.Adjacent(src) || ui_status(user, GLOB.physical_state) != UI_INTERACTIVE)
		return

	if(action in list("start_drill", "stop_drill", "remove_drill"))
		INVOKE_ASYNC(src, PROC_REF(control_drill), user, action)
		return TRUE

	if(action == "open")
		if(drill || drill_busy)
			to_chat(user, SPAN_WARNING("You can't operate the door while a drill is attached or being worked on."))
			return
		if(!open && !broken && !check_unlocked())
			to_chat(user, SPAN_NOTICE("You can't open [src], the lock is engaged!"))
			return
		to_chat(user, SPAN_NOTICE("You [open ? "close" : "open"] [src]."))
		open = !open
		update_icon()
		return TRUE

	if(action == "retrieve")
		if(!open || !istext(params["ref"]))
			return
		var/obj/item/stored_item = locate(params["ref"]) in src
		if(!istype(stored_item) || QDELETED(stored_item) || stored_item == drill)
			return
		user.put_in_hands(stored_item)
		return TRUE

	if(open || broken || drill || drill_busy)
		return
	var/clue_level = get_clue_level(user)

	if(action == "decrement")
		dial = decrement(dial)
		if(dial == tumbler_1_pos + 1 || dial == tumbler_1_pos - 71)
			tumbler_1_pos = decrement(tumbler_1_pos)
			tumbler_feedback(user, clue_level, tumbler_1_pos, tumbler_1_open)
			if(tumbler_1_pos == tumbler_2_pos + 37 || tumbler_1_pos == tumbler_2_pos - 35)
				tumbler_2_pos = decrement(tumbler_2_pos)
				tumbler_feedback(user, clue_level, tumbler_2_pos, tumbler_2_open, second_tumbler = TRUE)
			check_unlocked(user)
		return TRUE

	if(action == "increment")
		dial = increment(dial)
		if(dial == tumbler_1_pos - 1 || dial == tumbler_1_pos + 71)
			tumbler_1_pos = increment(tumbler_1_pos)
			tumbler_feedback(user, clue_level, tumbler_1_pos, tumbler_1_open)
			if(tumbler_1_pos == tumbler_2_pos - 37 || tumbler_1_pos == tumbler_2_pos + 35)
				tumbler_2_pos = increment(tumbler_2_pos)
				tumbler_feedback(user, clue_level, tumbler_2_pos, tumbler_2_open, second_tumbler = TRUE)
			check_unlocked(user)
		return TRUE

/// Perform drill controls asynchronously, rechecking access and drill identity after the delay.
/obj/structure/safe/proc/control_drill(mob/user, action)
	if(drill_busy || !drill || !ishuman(user) || !user.Adjacent(src) || ui_status(user, GLOB.physical_state) != UI_INTERACTIVE)
		return
	if(action == "start_drill" && (broken || open || (datum_flags & DF_ISPROCESSING)))
		return
	if(action == "stop_drill" && !(datum_flags & DF_ISPROCESSING))
		return
	if(action == "remove_drill" && (datum_flags & DF_ISPROCESSING))
		to_chat(user, SPAN_WARNING("You cannot remove the drill while it's running!"))
		return

	var/obj/item/thermal_drill/installed_drill = drill
	drill_busy = TRUE
	SStgui.update_uis(src)
	var/completed = do_after(user, 2 SECONDS, src)
	if(QDELETED(src))
		return
	drill_busy = FALSE
	if(!completed || QDELETED(installed_drill) || drill != installed_drill || installed_drill.loc != src || !user.Adjacent(src) || ui_status(user, GLOB.physical_state) != UI_INTERACTIVE)
		SStgui.update_uis(src)
		return

	switch(action)
		if("start_drill")
			if(!broken && !open && !(datum_flags & DF_ISPROCESSING))
				last_drill_time = world.time
				drill.soundloop.start()
				START_PROCESSING(SSprocessing, src)
		if("stop_drill")
			if(datum_flags & DF_ISPROCESSING)
				// Account for the final partial processing interval before stopping.
				process()
				drill.soundloop.stop()
				STOP_PROCESSING(SSprocessing, src)
		if("remove_drill")
			if(!(datum_flags & DF_ISPROCESSING))
				drill = null
				user.put_in_hands(installed_drill)
	update_icon()
	SStgui.update_uis(src)

/obj/structure/safe/attackby(obj/item/attacking_item, mob/user)
	if(open)
		if(attacking_item.w_class + get_used_space() > maxspace)
			to_chat(user, SPAN_NOTICE("[attacking_item] won't fit in [src]."))
			return
		if(user.unEquip(attacking_item, target = src) && !QDELETED(attacking_item) && attacking_item.loc == src)
			to_chat(user, SPAN_NOTICE("You put [attacking_item] in [src]."))
			SStgui.update_uis(src)
		return

	if(istype(attacking_item, /obj/item/clothing/accessory/stethoscope))
		attack_hand(user)
		return
	if(!istype(attacking_item, /obj/item/thermal_drill))
		to_chat(user, SPAN_WARNING("You can't put [attacking_item] into the safe while it is closed!"))
		return
	if(drill || drill_busy)
		to_chat(user, SPAN_WARNING("There is already a drill attached or being worked on!"))
		return
	if(!ishuman(user) || !user.Adjacent(src) || ui_status(user, GLOB.physical_state) != UI_INTERACTIVE)
		return
	drill_busy = TRUE
	SStgui.update_uis(src)
	var/completed = do_after(user, 2 SECONDS, src)
	if(QDELETED(src))
		return
	drill_busy = FALSE
	if(completed && !drill && !open && !QDELETED(attacking_item) && user.is_holding(attacking_item) && user.Adjacent(src) && ui_status(user, GLOB.physical_state) == UI_INTERACTIVE)
		if(user.unEquip(attacking_item, target = src) && !QDELETED(attacking_item) && attacking_item.loc == src)
			drill = attacking_item
			update_icon()
	SStgui.update_uis(src)

/obj/structure/safe/Exited(atom/movable/gone, direction)
	. = ..()
	if(QDELETED(src))
		return
	if(gone == drill)
		drill.soundloop?.stop()
		STOP_PROCESSING(SSprocessing, src)
		drill = null
		update_icon()
	SStgui.update_uis(src)

/obj/structure/safe/process()
	if(!drill)
		STOP_PROCESSING(SSprocessing, src)
		return
	time_to_drill -= (world.time - last_drill_time) * drill.time_multiplier
	last_drill_time = world.time
	if(prob(15))
		spark(loc, 3, GLOB.alldirs)
	if(time_to_drill <= 0)
		drill_open()

/obj/structure/safe/proc/drill_open()
	broken = TRUE
	drill.soundloop.stop()
	STOP_PROCESSING(SSprocessing, src)
	update_icon()
	SStgui.update_uis(src)

/obj/structure/safe/ex_act(severity)
	return

//FLOOR SAFES
/obj/structure/safe/floor
	name = "floor safe"
	icon_state = "floorsafe"
	density = 0
	level = 1	//underfloor
	layer = BELOW_OBJ_LAYER
	climbable = FALSE
	surface_height = 0
	drill_x_offset = -1
	drill_y_offset = 20

/obj/structure/safe/floor/Initialize()
	. = ..()
	var/turf/T = loc
	if(istype(T) && !T.is_plating())
		hide(1)
	update_icon()

/obj/structure/safe/floor/hide(var/intact)
	set_invisibility(intact ? 101 : 0)

/obj/structure/safe/floor/hides_under_flooring()
	return 1

//random station safe, may come with some different loot
/obj/structure/safe/station
	name = "corporate safe"

/obj/structure/safe/station/Initialize()
	. = ..()
	new /obj/item/stack/telecrystal/twentyfive(src)
	new /obj/random/highvalue/safe(src)
	new /obj/random/highvalue/safe(src)
	new /obj/random/highvalue/safe(src)
	new /obj/random/highvalue/safe(src)
	new /obj/random/highvalue/safe(src)

/obj/structure/safe/cash
	name = "credit safe"

/obj/structure/safe/cash/Initialize()
	. = ..()
	new /obj/random/highvalue/cash(src)
	new /obj/random/highvalue/cash(src)
	new /obj/random/highvalue/cash(src)

/obj/structure/safe/highvalue
	name = "valuables safe"

/obj/structure/safe/highvalue/Initialize()
	. = ..()
	new /obj/random/highvalue/no_weapon(src)
	new /obj/random/highvalue/no_weapon(src)
	new /obj/random/highvalue/no_weapon(src)
	new /obj/random/highvalue/no_weapon(src)

#undef SAFE_CLUES_NONE
#undef SAFE_CLUES_STANDARD
#undef SAFE_CLUES_ENHANCED
