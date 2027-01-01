/obj/structure/machinery/button
	allow_restricted_hand_interaction = TRUE
	name = "button"
	icon = 'icons/obj/machinery/button.dmi'
	icon_state = "launcherbtt"
	desc = "A remote control switch for something."
	obj_flags = OBJ_FLAG_MOVES_UNSUPPORTED|OBJ_FLAG_IGNORES_ISOBSCURED
	var/id = null
	var/active = 0
	var/operating = 0
	var/active_time = 1 SECOND
	anchored = 1.0
	idle_power_usage = 2
	active_power_usage = 4
	var/_wifi_id
	var/datum/wifi/sender/wifi_sender

/obj/structure/machinery/button/Initialize()
	. = ..()
	update_icon()
	if(_wifi_id && !wifi_sender)
		wifi_sender = new/datum/wifi/sender/button(_wifi_id, src)

/obj/structure/machinery/button/Destroy()
	qdel(wifi_sender)
	wifi_sender = null
	return ..()

/obj/structure/machinery/button/attack_ai(mob/user as mob)
	if(!ai_can_interact(user))
		return
	return attack_hand(user)

/obj/structure/machinery/button/attackby(obj/item/attacking_item, mob/user)
	return attack_hand(user)

/obj/structure/machinery/button/attack_hand(mob/living/user)
	if(..()) return 1
	user.visible_message("<b>[visual_actor(user)]</b> hits \the [src] button.")
	activate(user)
	intent_message(BUTTON_FLICK, 5)

/obj/structure/machinery/button/proc/deactivate(mob/living/user)
	active = FALSE
	update_icon()
	operating = FALSE

/obj/structure/machinery/button/proc/activate(mob/living/user)
	if(operating || !istype(wifi_sender))
		return FALSE

	operating = TRUE
	active = TRUE
	use_power_oneoff(5)
	update_icon()
	wifi_sender.activate(user)
	addtimer(CALLBACK(src, PROC_REF(deactivate)), active_time, TIMER_DELETE_ME)
	return TRUE

/obj/structure/machinery/button/update_icon()
	if(active)
		icon_state = "launcheract"
	else
		icon_state = "launcherbtt"

//alternate button with the same functionality, except has a lightswitch sprite instead
/obj/structure/machinery/button/switch
	icon_state = "light0"

/obj/structure/machinery/button/switch/update_icon()
	icon_state = "light[active]"

/obj/structure/machinery/button/switch/attack_hand()
	. = ..()
	playsound(src, SFX_BUTTON, 30)
	intent_message(BUTTON_FLICK, 5)

//alternate button with the same functionality, except has a door control sprite instead
/obj/structure/machinery/button/alternate
	icon_state = "doorctrl0"

/obj/structure/machinery/button/alternate/update_icon()
	ClearOverlays()
	if(active)
		icon_state = "doorctrl0"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "doorctrl2"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))

//Toggle button with two states (on and off) and calls seperate procs for each state
/obj/structure/machinery/button/toggle/activate(mob/living/user)
	if(operating || !istype(wifi_sender))
		return

	operating = 1
	active = !active
	use_power_oneoff(5)
	if(active)
		wifi_sender.activate(user)
	else
		wifi_sender.deactivate(user)
	update_icon()
	operating = 0

//alternate button with the same toggle functionality, except has a lightswitch sprite instead
/obj/structure/machinery/button/toggle/switch
	icon_state = "light0"

/obj/structure/machinery/button/toggle/switch/update_icon()
	ClearOverlays()
	icon_state = "light[active]"
	AddOverlays(emissive_appearance(icon, "[icon_state]-overlay", src))

//alternate button with the same toggle functionality, except has a door control sprite instead
/obj/structure/machinery/button/toggle/alternate
	icon_state = "doorctrl0"

/obj/structure/machinery/button/toggle/alternate/update_icon()
	ClearOverlays()
	if(active)
		icon_state = "doorctrl0"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "doorctrl2"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))

//-------------------------------
// Mass Driver Button
//  Passes the activate call to a mass driver wifi sender
//-------------------------------
/obj/structure/machinery/button/mass_driver
	name = "mass driver button"

/obj/structure/machinery/button/mass_driver/Initialize()
	. = ..()
	if(_wifi_id)
		wifi_sender = new/datum/wifi/sender/mass_driver(_wifi_id, src)

/obj/structure/machinery/button/mass_driver/activate(mob/living/user)
	if(active || !istype(wifi_sender))
		return

	active = 1
	if(use_power)
		use_power_oneoff(active_power_usage)
	update_icon()
	wifi_sender.activate()
	active = 0
	update_icon()


//-------------------------------
// Door Button
//-------------------------------

// Bitmasks for door switches.
#define OPEN   0x1
#define IDSCAN 0x2
#define BOLTS  0x4
#define SHOCK  0x8
#define SAFE   0x10

/obj/structure/machinery/button/toggle/door
	icon_state = "doorctrl0"

	var/_door_functions = 1
/*	Bitflag, 	1 = open
				2 = idscan
				4 = bolts
				8 = shock
				16 = door safties  */

/obj/structure/machinery/button/toggle/door/update_icon()
	ClearOverlays()
	if(active)
		icon_state = "doorctrl0"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))
	else
		icon_state = "doorctrl2"
		AddOverlays(emissive_appearance(icon, "[icon_state]-e", src))

/obj/structure/machinery/button/toggle/door/Initialize()
	if(_wifi_id)
		wifi_sender = new/datum/wifi/sender/door(_wifi_id, src)
	. = ..()

/obj/structure/machinery/button/toggle/door/activate(mob/living/user)
	if(operating || !istype(wifi_sender))
		return

	operating = 1
	active = !active
	use_power_oneoff(5)
	update_icon()
	if(active)
		if(_door_functions & IDSCAN)
			wifi_sender.activate("enable_idscan")
		if(_door_functions & SHOCK)
			wifi_sender.activate("electrify")
		if(_door_functions & SAFE)
			wifi_sender.activate("enable_safeties")
		if(_door_functions & BOLTS)
			wifi_sender.activate("unlock")
		if(_door_functions & OPEN)
			wifi_sender.activate("open")
	else
		if(_door_functions & IDSCAN)
			wifi_sender.activate("disable_idscan")
		if(_door_functions & SHOCK)
			wifi_sender.activate("unelectrify")
		if(_door_functions & SAFE)
			wifi_sender.activate("disable_safeties")
		if(_door_functions & OPEN)
			wifi_sender.activate("close")
		if(_door_functions & BOLTS)
			wifi_sender.activate("lock")
	operating = 0

#undef OPEN
#undef IDSCAN
#undef BOLTS
#undef SHOCK
#undef SAFE
