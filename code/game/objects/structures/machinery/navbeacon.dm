// Navigation beacon for AI robots
// Functions as a transponder: looks for incoming signal matching

/obj/structure/machinery/navbeacon

	icon = 'icons/obj/objects.dmi'
	icon_state = "floor_beaconf"
	name = "navigation beacon"
	desc = "A radio beacon used for bot navigation."
	// underfloor
	level = 1
	plane = FLOOR_PLANE
	layer = WIRE_TERMINAL_LAYER
	anchored = 1

	/// true if cover is open
	var/open = FALSE
	/// true if controls are locked
	var/locked = TRUE
	/// radio frequency
	var/freq = BEACONS_FREQ
	/// location response text
	var/location = ""
	/// assoc. list of transponder codes
	var/list/codes = list()
	/// codes as set on map: "tag1;tag2" or "tag1=value;tag2=value"
	var/codes_txt = ""
	/// Position in a cleanbot patrol route. Zero disables automatic numbered patrol routing.
	var/patrol_number = 0

	req_one_access = list(/datum/access/horizon/engine::id, /datum/access/horizon/robotics::id)

/obj/structure/machinery/navbeacon/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "ALT-click the [src] to lock or unlock it (if you have the appropriate ID access)."

/obj/structure/machinery/navbeacon/Initialize(mapload)
	. = ..()
	AddElement(/datum/element/undertile, TRAIT_T_RAY_VISIBLE)
	RegisterSignal(src, COMSIG_UNDERTILE_UPDATED, PROC_REF(on_undertile_updated))
	patrol_number = max(0, round(patrol_number))

	//If mapped, set the codes and hide it accordingly, otherwise, you're being built, so don't do that
	//and unanchor yourself, as you'll be transported around, most likely
	if(mapload)
		set_codes()
		update_underfloor_from_turf()

	else
		SEND_SIGNAL(src, COMSIG_OBJ_HIDE, UNDERFLOOR_INTERACTABLE)
		anchored = FALSE

	if(SSradio)
		SSradio.add_object(src, freq, RADIO_NAVBEACONS)

	// set the transponder codes assoc list from codes_txt
/obj/structure/machinery/navbeacon/proc/set_codes()
	if(!codes_txt)
		return

	codes = new()

	var/list/entries = text2list(codes_txt, ";")	// entries are separated by semicolons

	for(var/e in entries)
		var/index = findtext(e, "=")		// format is "key=value"
		if(index)
			var/key = copytext(e, 1, index)
			var/val = copytext(e, index+1)
			codes[key] = val
		else
			codes[e] = "1"


/obj/structure/machinery/navbeacon/uses_undertile()
	return TRUE

/obj/structure/machinery/navbeacon/proc/on_undertile_updated()
	SIGNAL_HANDLER
	update_icon()

	// update the icon_state
/obj/structure/machinery/navbeacon/update_icon()
	var/state="navbeacon[open]"

	if(invisibility)
		icon_state = "[state]-f"	// if invisible, set icon to faded version
									// in case revealed by T-scanner
	else
		icon_state = "[state]"


	// look for a signal of the form "findbeacon=X"
	// where X is any
	// or the location
	// or one of the set transponder keys
	// if found, return a signal
/obj/structure/machinery/navbeacon/receive_signal(datum/signal/signal)
	//Does not work if not anchored to the ground
	if(!anchored)
		return

	var/request = signal.data["findbeacon"]
	if(request && ((codes && (request in codes)) || request == "any" || request == location))
		addtimer(CALLBACK(src, PROC_REF(post_signal)), 1)

	// return a signal giving location and transponder codes

/obj/structure/machinery/navbeacon/proc/post_signal()
	//Does not work if not anchored to the ground
	if(!anchored)
		return

	//No power, no work
	if(stat & NOPOWER)
		return FALSE

	//Wikipedia says this is the upper limit for a medium non directional beacon, deal with it
	use_power_oneoff(2 KILO WATTS)

	var/datum/radio_frequency/frequency = SSradio.return_frequency(freq)

	if(!frequency)
		return

	var/datum/signal/signal = new()
	signal.source = src
	signal.transmission_method = TRANSMISSION_RADIO
	signal.data["beacon"] = location

	for(var/key in codes)
		signal.data[key] = codes[key]

	frequency.post_signal(src, signal, filter = RADIO_NAVBEACONS)

/obj/structure/machinery/navbeacon/attackby(obj/item/attacking_item, mob/user)
	var/turf/T = get_turf(src)

	if(T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE)
		return		// prevent interaction while underfloor cover is closed

	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		open = !open

		user.visible_message("[visual_actor(user)] [open ? "opens" : "closes"] the beacon's cover.", "You [open ? "open" : "close"] the beacon's cover.")

		update_icon()
		return TRUE

	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(!open || locked)
			to_chat(user, SPAN_NOTICE("You need to have the maintenance panel open and the controls unlocked to remove the bolts."))
			return

		if(do_after(user, 3 SECONDS, src))
			if(anchored)
				to_chat(user, SPAN_NOTICE("You unscrew the bolts, releasing \the [src] from \the [get_turf(src)]."))
				anchored = FALSE

				set_invisibility(FALSE)

			else
				to_chat(user, SPAN_NOTICE("You screw the bolts, firmly securing \the [src] onto \the [get_turf(src)]."))
				anchored = TRUE

				update_underfloor_from_turf()

/obj/structure/machinery/navbeacon/AltClick(mob/user)
	if(Adjacent(user))
		if(open)
			add_fingerprint(user)
			if(allowed(user))
				locked = !locked
				if(locked)
					playsound(src, 'sound/machines/terminal/terminal_button03.ogg', 35, FALSE)
				else
					playsound(src, 'sound/machines/terminal/terminal_button01.ogg', 35, FALSE)
				balloon_alert(user, locked ? "locked" : "unlocked")
			else
				to_chat(user, SPAN_WARNING("Access denied."))
				playsound(src, 'sound/machines/terminal/terminal_error.ogg', 25, FALSE)
				balloon_alert(user, "access denied!")
		else
			to_chat(user, "You must open the cover first!")
	return

/obj/structure/machinery/navbeacon/attack_ai(var/mob/user)
	if(!ai_can_interact(user))
		return
	interact(user, 1)

/obj/structure/machinery/navbeacon/attack_hand(var/mob/user)
	. = ..()
	if(!user.IsAdvancedToolUser())
		return 0

	interact(user, 0)

/obj/structure/machinery/navbeacon/interact(var/mob/user, var/ai = 0)
	var/turf/T = loc
	if(T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE)
		return		// prevent interaction while underfloor cover is closed

	if(!open && !ai)	// can't alter controls if not open, unless you're an AI
		to_chat(user, "The beacon's control cover is closed.")
		return


	var/t

	if(locked && !ai)
		t = {"<TT><B>Navigation Beacon</B><HR><BR>
			<i>(swipe card to unlock controls)</i><BR>
			Frequency: [format_frequency(freq)]<BR><HR>
			Location: [location ? location : "(none)"]</A><BR>
			Cleanbot Patrol Number: [patrol_number ? patrol_number : "(disabled)"]<BR>
			Transponder Codes:<UL>"}

		for(var/key in codes)
			t += "<LI>[key] ... [codes[key]]"
		t+= "<UL></TT>"

	else

		t = {"<TT><B>Navigation Beacon</B><HR><BR>
			<i>(swipe card to lock controls)</i><BR>
			Frequency:
			<A href='byond://?src=[REF(src)];freq=-10'>-</A>
			<A href='byond://?src=[REF(src)];freq=-2'>-</A>
			[format_frequency(freq)]
			<A href='byond://?src=[REF(src)];freq=2'>+</A>
			<A href='byond://?src=[REF(src)];freq=10'>+</A><BR>
			<HR>
			Location: <A href='byond://?src=[REF(src)];locedit=1'>[location ? location : "(none)"]</A><BR>
			Cleanbot Patrol Number: <A href='byond://?src=[REF(src)];patroledit=1'>[patrol_number ? patrol_number : "(disabled)"]</A><BR>
			Transponder Codes:<UL>"}

		for(var/key in codes)
			t += "<LI>[key] ... [codes[key]]"
			t += " <small><A href='byond://?src=[REF(src)];edit=1;code=[key]'>(edit)</A>"
			t += " <A href='byond://?src=[REF(src)];delete=1;code=[key]'>(delete)</A></small><BR>"
		t += "<small><A href='byond://?src=[REF(src)];add=1;'>(add new)</A></small><BR>"
		t+= "<UL></TT>"

	user << browse(HTML_SKELETON(t), "window=navbeacon")
	onclose(user, "navbeacon")
	return

/obj/structure/machinery/navbeacon/Topic(href, href_list)
	..()
	if (usr.stat)
		return
	if ((in_range(src, usr) && istype(src.loc, /turf)) || (istype(usr, /mob/living/silicon)))
		if(open && !locked)
			usr.set_machine(src)

			if (href_list["freq"])
				SSradio.remove_object(src, freq)
				freq = sanitize_frequency(freq + text2num(href_list["freq"]))
				SSradio.add_object(src, freq, RADIO_NAVBEACONS)
				updateDialog()

			else if(href_list["locedit"])
				var/newloc = sanitize(input("Enter New Location", "Navigation Beacon", location) as text|null)
				if(newloc)
					location = newloc
					updateDialog()

			else if(href_list["patroledit"])
				var/new_patrol_number = input(usr, "Enter the cleanbot patrol number. Use 0 to disable numbered patrol routing.", "Navigation Beacon", patrol_number) as num|null
				if(isnull(new_patrol_number))
					return
				patrol_number = max(0, round(new_patrol_number))
				updateDialog()

			else if(href_list["edit"])
				var/codekey = href_list["code"]

				var/newkey = input("Enter Transponder Code Key", "Navigation Beacon", codekey) as text|null
				if(!newkey)
					return

				var/codeval = codes[codekey]
				var/newval = input("Enter Transponder Code Value", "Navigation Beacon", codeval) as text|null
				if(!newval)
					newval = codekey
					return

				codes.Remove(codekey)
				codes[newkey] = newval

				updateDialog()

			else if(href_list["delete"])
				var/codekey = href_list["code"]
				codes.Remove(codekey)
				updateDialog()

			else if(href_list["add"])

				var/newkey = input("Enter New Transponder Code Key", "Navigation Beacon") as text|null
				if(!newkey)
					return

				var/newval = input("Enter New Transponder Code Value", "Navigation Beacon") as text|null
				if(!newval)
					newval = "1"
					return

				if(!codes)
					codes = new()

				codes[newkey] = newval

				updateDialog()

/obj/structure/machinery/navbeacon/Destroy()
	if(SSradio)
		SSradio.remove_object(src, freq)
	return ..()
