#define AI_CHECK_WIRELESS 1
#define AI_CHECK_RADIO 2
#define AI_ANNOUNCEMENT_COOLDOWN 1 MINUTE
#define AI_EMERGENCY_MESSAGE_COOLDOWN 30 SECONDS

GLOBAL_LIST_INIT_TYPED(ai_list, /mob/living/silicon/ai, list())

GLOBAL_LIST_INIT(ai_verbs_default, list(
	/mob/living/silicon/ai/proc/ai_announcement,
	/mob/living/silicon/ai/proc/ai_call_shuttle,
	/mob/living/silicon/ai/proc/ai_emergency_message,
	/mob/living/silicon/ai/proc/ai_camera_track,
	/mob/living/silicon/ai/proc/ai_camera_list,
	/mob/living/silicon/ai/proc/ai_goto_location,
	/mob/living/silicon/ai/proc/ai_remove_location,
	/mob/living/silicon/ai/proc/ai_hologram_change,
	/mob/living/silicon/ai/proc/ai_network_change,
	/mob/living/silicon/ai/proc/ai_roster,
	/mob/living/silicon/ai/proc/ai_statuschange,
	/mob/living/silicon/ai/proc/ai_store_location,
	/mob/living/silicon/ai/proc/ai_checklaws,
	/mob/living/silicon/ai/proc/ai_help,
	/mob/living/silicon/ai/proc/control_integrated_radio,
	/mob/living/silicon/ai/proc/core,
	/mob/living/silicon/ai/proc/pick_icon,
	/mob/living/silicon/ai/proc/sensor_mode,
	/mob/living/silicon/ai/proc/remote_control,
	/mob/living/silicon/ai/proc/show_laws_verb,
	/mob/living/silicon/ai/proc/toggle_acceleration,
	/mob/living/silicon/ai/proc/toggle_camera_light,
	/mob/living/silicon/ai/proc/ai_examine,
	/mob/living/silicon/ai/proc/multitool_mode,
	/mob/living/silicon/ai/proc/toggle_hologram_movement
))

//Not sure why this is necessary...
/proc/AutoUpdateAI(obj/subject)
	var/is_in_use = 0
	if (subject!=null)
		for(var/A in GLOB.ai_list)
			var/mob/living/silicon/ai/M = A
			if ((M.client && M.machine == subject))
				is_in_use = 1
				subject.attack_ai(M)
	return is_in_use

/mob/living/silicon/ai
	// Look and feel
	name = "AI"
	icon = 'icons/mob/AI.dmi'
	icon_state = "ai"

	// Interaction
	anchored = TRUE // -- TLE
	density = TRUE
	status_flags = CANSTUN|CANPARALYSE|CANPUSH
	var/carded

	// Holopad and holograms
	/// An abstract mob used to store icon info
	var/mob/holo_icon
	/// This is used for the AI eye, to determine if a holopad's hologram should follow it or not
	var/hologram_follow = TRUE

	// Equipment
	/// What camera network the AI can view
	var/list/network = list("Station")
	var/obj/structure/machinery/camera/camera
	/// For storing what is shown to the cameras
	var/list/cameraRecords = list()
	var/obj/item/multitool/ai_multi
	var/obj/item/radio/headset/heads/ai_integrated/ai_radio
	var/datum/announcement/priority/announcement
	var/obj/structure/machinery/ai_powersupply/psupply

	/// Borgs linked to AI
	var/list/connected_robots = list()

	// Damage variables
	var/fireloss = 0
	var/bruteloss = 0
	var/oxyloss = 0

	// Misc variables
	var/last_announcement = ""
	/// Uses `world.time` to track when the last announcement was made. Used in `ai_announcement()`
	var/last_announcement_time
	/// Uses `world.time` to track when the last emergency message was sent. Used in `ai_emergency_message()`
	var/last_emergency_message_time
	/// If TRUE, AI is on backup power (restricts most actions)
	var/ai_restore_power_routine = FALSE
	var/view_alerts = FALSE
	/// Defines if the AI toggled the light on the camera it's looking through.
	var/camera_light_on = FALSE
	var/datum/trackable/track
	var/control_disabled = FALSE
	var/multitool_mode = FALSE
	// Malf variables
	/// Master var that determines if AI is malfunctioning.
	var/malfunctioning = FALSE
	/// Installed piece of Malfunction hardware.
	var/datum/malf_hardware/hardware
	/// Malfunction research datum.
	var/datum/malf_research/research
	/// APC that is currently being hacked.
	var/obj/structure/machinery/power/apc/hack
	/// List of all hacked APCs
	var/list/hacked_apcs = list()
	/// If set to TRUE AI runs on APU power
	var/APU_power = FALSE
	/// Set to TRUE if AI is hacking APC, cyborg, other AI, or running system override.
	var/hacking = FALSE
	/// Set to 1 if system override is initiated, 2 if succeeded.
	var/system_override = 0
	/// Set to 1 if synthetic takeover has started, 2 if it is complete.
	var/synthetic_takeover = FALSE
	/// If FALSE, all abilities have zero chance of failing.
	var/hack_can_fail = TRUE
	/// This increments with each failed hack, and determines the warning message text.
	var/hack_fails = 0
	/// Set to TRUE if runtime error occurs. Only way of this happening i can think of is admin fucking up with varedit.
	var/errored = FALSE
	/// Set to TRUE if core auto-destruct is activated
	var/bombing_core = FALSE
	/// Set to TRUE if station nuke auto-destruct is activated
	var/bombing_station = FALSE
	/// How much time is remaining for the nuke
	var/bombing_time = 1200
	/// Bonus/Penalty CPU Storage. For use by admins/testers.
	var/override_CPUStorage = 0
	/// Bonus/Penalty CPU generation rate. For use by admins/testers.
	var/override_CPURate = 0

	// Sprites
	/// The selected icon set
	var/datum/ai_icon/selected_sprite
	/// Whether the selected icon is custom
	var/custom_sprite = FALSE

/mob/living/silicon/ai/proc/add_ai_verbs()
	add_verb(src, GLOB.ai_verbs_default)
	add_verb(src, silicon_subsystems)

/mob/living/silicon/ai/proc/remove_ai_verbs()
	remove_verb(src, GLOB.ai_verbs_default)
	remove_verb(src, silicon_subsystems)

/mob/living/silicon/ai/Initialize(mapload, datum/ai_laws/L, obj/item/mmi/B, safety = 0)
	shouldnt_see = typecacheof(/obj/effect/rune)
	announcement = new()
	announcement.title = "A.I. Announcement"
	announcement.announcement_type = "A.I. Announcement"
	announcement.newscast = TRUE

	var/list/possibleNames = GLOB.ai_names

	var/pickedName
	while(!pickedName)
		pickedName = pick(GLOB.ai_names)
		for(var/mob/living/silicon/ai/A in GLOB.mob_list)
			if(A.real_name == pickedName && length(possibleNames) > 1) //fixing the theoretically possible infinite loop
				possibleNames -= pickedName
				pickedName = null

	SetName(pickedName)
	anchored = TRUE
	canmove = FALSE
	density = TRUE

	set_hologram_unique(icon('icons/mob/AI.dmi', "default"))

	if(L && istype(L, /datum/ai_laws))
		laws = L
	else
		laws = new GLOB.base_law_type

	ai_multi = new(src)
	ai_radio = new(src)
	common_radio = ai_radio
	ai_radio.myAi = src
	additional_law_channels["Holopad"] = ":h"

	ai_camera = new/obj/item/camera/siliconcam/ai_camera(src)

	if(istype(loc, /turf))
		add_ai_verbs(src)

	//Languages
	add_language(LANGUAGE_ROBOT, TRUE)
	add_language(LANGUAGE_TCB, TRUE)
	add_language(LANGUAGE_SOL_COMMON, TRUE)
	add_language(LANGUAGE_TRADEBAND, TRUE)
	add_language(LANGUAGE_EAL, TRUE)
	add_language(LANGUAGE_DRONE, TRUE)
	add_language(LANGUAGE_ELYRAN_STANDARD, FALSE)
	add_language(LANGUAGE_UNATHI, FALSE)
	add_language(LANGUAGE_SIIK_MAAS, FALSE)
	add_language(LANGUAGE_SKRELLIAN, FALSE)
	add_language(LANGUAGE_GUTTER, FALSE)
	add_language(LANGUAGE_VAURCA, FALSE)
	add_language(LANGUAGE_ROOTSONG, FALSE)
	add_language(LANGUAGE_YA_SSA, FALSE)
	add_language(LANGUAGE_DELVAHII, FALSE)


	if(!safety)//Only used by AIize() to successfully spawn an AI.
		if(!B)//If there is no player/brain inside.
			GLOB.empty_playable_ai_cores += new /obj/structure/AIcore/deactivated(get_turf(src))//New empty terminal.
			qdel(src) //Delete AI.
			return
		else
			if(B.brainmob.mind)
				B.brainmob.mind.transfer_to(src)
				if(B.brainobj)
					B.brainobj.prepared = TRUE

			on_mob_init()

	addtimer(CALLBACK(src, PROC_REF(create_powersupply)), 5)

	hud_list[HEALTH_HUD]      = new /image/hud_overlay('icons/hud/hud_med.dmi', src, "100")
	hud_list[STATUS_HUD]      = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")
	hud_list[LIFE_HUD] 		  = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")
	hud_list[ID_HUD]          = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")
	hud_list[WANTED_HUD]      = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")
	hud_list[IMPLOYAL_HUD]    = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")
	hud_list[IMPCHEM_HUD]     = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")
	hud_list[IMPTRACK_HUD]    = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")
	hud_list[SPECIALROLE_HUD] = new /image/hud_overlay('icons/hud/hud.dmi', src, "hudblank")

	GLOB.ai_list += src

	GLOB.cameranet.add_source(src)

	create_eyeobj()

	return ..()

/mob/living/silicon/ai/Destroy()
	exit_vr()
	GLOB.cameranet.remove_source(src)

	QDEL_NULL(ai_multi)
	QDEL_NULL(ai_radio)
	QDEL_NULL(psupply)
	QDEL_NULL(ai_camera)
	QDEL_NULL(holo_icon)
	GLOB.ai_list -= src
	destroy_eyeobj()
	return ..()

/mob/living/silicon/ai/proc/on_mob_init()
	to_chat(src, "<h3>You are playing the [station_name()]'s AI.</h3>")
	to_chat(src, "<strong><a href='byond://?src=[REF(src)];view_ai_help=1'>\[View help\]</a></strong> (or use OOC command <code>AI-Help</code> at any time)<br>")

	if(GLOB.malf && !(mind in GLOB.malf.current_antagonists))
		show_laws()
		to_chat(src, "<b>These laws may be changed by other players, or by you if you are malfunctioning.</b>")

	job = "AI"
	if(client)
		setup_icon()
	eyeobj.possess(src)

/mob/living/silicon/ai/getFireLoss()
	return fireloss

/mob/living/silicon/ai/getBruteLoss()
	return bruteloss

/mob/living/silicon/ai/getOxyLoss()
	return oxyloss

/mob/living/silicon/ai/adjustFireLoss(var/amount)
	if(status_flags & GODMODE)
		return
	fireloss = max(0, fireloss + min(amount, health))

/mob/living/silicon/ai/adjustBruteLoss(var/amount)
	if(status_flags & GODMODE)
		return
	bruteloss = max(0, bruteloss + min(amount, health))

/mob/living/silicon/ai/adjustOxyLoss(var/amount)
	if(status_flags & GODMODE)
		return
	oxyloss = max(0, oxyloss + min(amount, maxhealth - oxyloss))

/mob/living/silicon/ai/setFireLoss(var/amount)
	if(status_flags & GODMODE)
		fireloss = 0
		return
	fireloss = max(0, amount)

/mob/living/silicon/ai/setOxyLoss(var/amount)
	if(status_flags & GODMODE)
		oxyloss = 0
		return
	oxyloss = max(0, amount)

/mob/living/silicon/ai/updatehealth()
	if(status_flags & GODMODE)
		health = maxhealth
		set_stat(CONSCIOUS)
		setOxyLoss(0)
	else
		health = maxhealth - getFireLoss() - getBruteLoss() // Oxyloss is not part of health as it represents AIs backup power. AI is immune against ToxLoss as it is machine.

/mob/living/silicon/ai/proc/setup_icon()
	var/datum/custom_synth/sprite = null
	if(robot_custom_icons)
		sprite = robot_custom_icons[name]

	if(istype(sprite) && sprite.synthckey == ckey)
		custom_sprite = TRUE
		icon = CUSTOM_ITEM_SYNTH
		selected_sprite = new/datum/ai_icon("Custom", "[sprite.aichassisicon]", "4", "[sprite.aichassisicon]-crash", "#FFFFFF", "#FFFFFF", "#FFFFFF")
	else
		selected_sprite = GLOB.default_ai_icon
	update_icon()

/mob/living/silicon/ai/pointed(atom/A as mob|obj|turf in view())
	set popup_menu = 0
	set src = usr.contents
	return FALSE

/// Proc override for AI SetName()
/mob/living/silicon/ai/SetName(pickedName as text)
	..()
	announcement.announcer = pickedName
	if(eyeobj)
		eyeobj.name = "[pickedName] (AI Eye)"

	//Set the ID Name
	if(id_card)
		id_card.registered_name = pickedName
		id_card.assignment = "AI"
		id_card.access = get_all_station_access()
		id_card.access += /datum/access/away/equipment::id
		id_card.update_name()

	if(client)
		setup_icon() //this is because the ai custom name is related to the ai name, so, we just call the setup icon after someone named their ai
	SSrecords.reset_manifest()

/**
* The AI Power supply is a dummy object used for powering the AI since only machinery should be using power.
* The alternative was to rewrite a bunch of AI code instead here we are.
*/
/obj/structure/machinery/ai_powersupply
	name = "power supply"
	active_power_usage = 50000 // Station AIs use significant amounts of power. This, when combined with charged SMES should mean AI lasts for 1hr without external power.
	use_power = POWER_USE_ACTIVE
	power_channel = AREA_USAGE_EQUIP
	var/mob/living/silicon/ai/powered_ai
	invisibility = 100

/obj/structure/machinery/ai_powersupply/New(var/mob/living/silicon/ai/ai)
	powered_ai = ai
	powered_ai.psupply = src
	forceMove(powered_ai.loc)

	..()
	use_power_oneoff(1) // Just incase we need to wake up the power system.

/obj/structure/machinery/ai_powersupply/Destroy()
	powered_ai = null
	return ..()

/obj/structure/machinery/ai_powersupply/process()
	if(!powered_ai || powered_ai.stat == DEAD)
		qdel(src)
		return
	if(powered_ai.psupply != src) // For some reason, the AI has different powersupply object. Delete this one, it's no longer needed.
		qdel(src)
		return
	if(powered_ai.APU_power)
		update_use_power(POWER_USE_OFF)
		return
	if(!powered_ai.anchored)
		loc = powered_ai.loc
		update_use_power(POWER_USE_OFF)
		use_power_oneoff(50000) // Less optimalised but only called if AI is unwrenched. This prevents usage of wrenching as method to keep AI operational without power. Intellicard is for that.
	if(powered_ai.anchored)
		update_use_power(POWER_USE_ACTIVE)

/mob/living/silicon/ai/proc/ai_help()
	set category = "OOC"
	set name = "AI Help"

	var/radio_keys = jointext(src.get_radio_keys(), "<br>")
	var/dat = "\
		<h1>AI Basics</h1>\
		<p>You are playing the [station_name()]'s AI. The AI cannot move, but can interact with many objects while viewing them (through cameras).</p>\
		<p>Familiarize yourself with the GUI buttons in world view. They are shortcuts to running commands for camera tracking, displaying alerts, moving up and down and such.</p>\
		<p>While observing through a camera, you can use most (networked) devices which you can see, such as computers, APCs, intercoms, doors, etc. \
			To use something, simply click on it.</p>\
		<h2>AI Shell</h2>\
		<p>As an AI, you have access to an unique, inhabitable AI shell that spawns behind your core.\
			This construct can be used in a variety of ways, but its primary function is to be a <strong>role play tool</strong> to give you the ability to have an actual physical presence on the [station_name(TRUE)].\
			The shell is an extension of you, which means <strong>your laws apply to it aswell.</strong>\
		</p>\
		<h2>OOC Notes</h2>\
		<p>Please remember that as an AI <strong>you can heavily skew the game in your (and thus usually the crew's) favour</strong>. \
			You are extremely effective at identifying and stopping threats, which unfortunately also means that \
			<strong>you are potentially very effective at ruining everyone's fun</strong>.</p>\
		<p>Don't forget to <strong>give <em>all</em> players some leeway</strong>; you don't have to report every crime as it happens with complete accuracy, \
			call out every suspect or provide unfallible evidence, especially when nobody is asking for it.</p>\
		<p>Your role is supposed to be supportive and assistive, not assertive. \
			Try to enhance the game for other players, don't mindlessly shut it down.</p>\
		<h2>Built-in radio</h2>\
		<p>You have a built-in radio. The following channels are available:\
			<div class='block' style='padding-left: 2rem'>[radio_keys]</div>\
			Use these like any other radio with the <code>Say</code> command. \
			Recall the channel list at any time by calling <code>Radio-Settings</code> under <em>AI Commands</em>.\
		</p>\
		"
	usr << browse(HTML_SKELETON(dat), "window=aihelp,size=520x700")

/mob/living/silicon/ai/proc/pick_icon()
	set category = "AI Commands"
	set name = "Set AI Core Display"
	if(stat || ai_restore_power_routine)
		return

	if (!custom_sprite)
		var/new_sprite = tgui_input_list(src, "Select an icon!", "AI", GLOB.ai_icons, selected_sprite)
		if(new_sprite) selected_sprite = GLOB.ai_icons[new_sprite]
	update_icon()

/// This verb lets the ai see the stations manifest
/mob/living/silicon/ai/proc/ai_roster()
	set category = "AI Commands"
	set name = "Show Crew Manifest"
	SSrecords.open_manifest_tgui(usr)

/// AI Examine code
/mob/living/silicon/ai/proc/ai_examine(atom/A as mob|obj|turf in view(src.eyeobj))
	set category = "AI Commands"
	set name = "Examine"

	if((is_blind() || usr.stat) && !isobserver(src))
		to_chat(src, SPAN_NOTICE("Your optical sensors appear to be malfunctioning."))
		return 1

	face_atom(A)
	A.examine(src)

/**
 * AI verb to make announcements
 *
 * `last_announcement_time` is compared with `world.time` and `AI_ANNOUNCEMENT_COOLDOWN` to prevent announcement spam
 */
/mob/living/silicon/ai/proc/ai_announcement()
	set category = "AI Commands"
	set name = "Make Ship-wide Announcement"

	if(check_unable(AI_CHECK_WIRELESS | AI_CHECK_RADIO))
		return FALSE

	if((world.time - last_announcement_time) < AI_ANNOUNCEMENT_COOLDOWN)
		to_chat(src, SPAN_WARNING("You need to wait <b>[DisplayTimeText(AI_ANNOUNCEMENT_COOLDOWN - (world.time - last_announcement_time))]</b> before you can make another announcement."))
		return FALSE
	var/input = tgui_input_text(usr, "Please write a message to announce to the [station_name(TRUE)] crew.", "A.I. Announcement", multiline = TRUE)
	if(!input)
		return FALSE

	if(check_unable(AI_CHECK_WIRELESS | AI_CHECK_RADIO))
		return FALSE

	announcement.Announce(input)
	last_announcement_time = world.time
	return TRUE

/// Allows AI to call evacuation
/mob/living/silicon/ai/proc/ai_call_shuttle()
	set category = "AI Commands"
	set name = "Call Evacuation"

	if(check_unable(AI_CHECK_WIRELESS))
		return

	var/confirm = tgui_alert(usr, "Are you sure you want to call the evacuation?", "Confirm Evacuation", list("Yes", "No"))

	if(check_unable(AI_CHECK_WIRELESS))
		return

	if(confirm == "Yes")
		call_shuttle_proc(src, TRANSFER_EMERGENCY)

	post_display_status("shuttle")

/// Allows AI to cancel evacuation
/mob/living/silicon/ai/proc/ai_recall_shuttle()
	set category = "AI Commands"
	set name = "Cancel Evacuation"

	if(check_unable(AI_CHECK_WIRELESS))
		return

	var/confirm = tgui_alert(usr, "Are you sure you want to cancel the evacuation?", "Confirm Cancel", list("Yes", "No"))
	if(check_unable(AI_CHECK_WIRELESS))
		return

	if(confirm == "Yes")
		cancel_call_proc(src)

/**
 * AI verb to send emergency message to Centcom (admins)
 *
 * `last_emergency_message_time` is compared with `world.time` and `AI_EMERGENCY_MESSAGE_COOLDOWN` to reduce message spam
 */
/mob/living/silicon/ai/proc/ai_emergency_message()
	set category = "AI Commands"
	set name = "Send Emergency Message"

	if(check_unable(AI_CHECK_WIRELESS))
		return FALSE
	if(!is_relay_online())
		to_chat(usr, SPAN_WARNING("No Emergency Bluespace Relay detected. Unable to transmit message."))
		return FALSE
	if((world.time - last_emergency_message_time) < AI_EMERGENCY_MESSAGE_COOLDOWN)
		to_chat(src, SPAN_WARNING("Arrays are recycling. You need to wait <b>[DisplayTimeText(AI_EMERGENCY_MESSAGE_COOLDOWN - (world.time - last_emergency_message_time))]</b> before you can send another message."))
		return FALSE
	var/input = sanitize(input(usr, "Please choose a message to transmit to [SSatlas.current_map.boss_short] via bluespace.  Please be aware that this process is very expensive, and abuse will lead to... termination.  Transmission does not guarantee a response. There is a 30 second delay before you may send another message, be clear, full and concise.", "To abort, send an empty message.", ""))
	if(!input)
		return FALSE

	Centcomm_announce(input, usr)
	to_chat(usr, SPAN_NOTICE("Message transmitted."))
	log_say("[key_name(usr)] has sent a message to [SSatlas.current_map.boss_short]: [input]")
	last_emergency_message_time = world.time
	return TRUE


/mob/living/silicon/ai/check_eye(var/mob/user as mob)
	if (!camera)
		return -1
	return 0

/mob/living/silicon/ai/restrained()
	return FALSE

/mob/living/silicon/ai/emp_act(severity)
	. = ..()

	if(prob(30))
		view_core()

	icon_state = "ai-fuzz"

/mob/living/silicon/ai/Topic(href, href_list)
	if(usr != src)
		return
	if(..())
		return
	if(href_list["view_ai_help"])
		src.ai_help()
	if (href_list["mach_close"])
		if (href_list["mach_close"] == "aialerts")
			view_alerts = 0
		var/t1 = "window=[href_list["mach_close"]]"
		unset_machine()
		src << browse(null, t1)
	if (href_list["switchcamera"])
		switchCamera(locate(href_list["switchcamera"])) in GLOB.cameranet.cameras
	//Carn: holopad requests
	if (href_list["jumptoholopad"])
		var/obj/structure/machinery/hologram/holopad/H = locate(href_list["jumptoholopad"])
		if(stat == CONSCIOUS)
			if(H)
				H.attack_ai(src) //may as well recycle
			else
				to_chat(src, SPAN_NOTICE("Unable to locate the holopad."))

	if (href_list["track"])
		var/mob/target = locate(href_list["track"]) in GLOB.mob_list

		if(target && (!istype(target, /mob/living/carbon/human) || html_decode(href_list["trackname"]) == target:get_face_name()))
			ai_actual_track(target)
		else
			to_chat(src, SPAN_WARNING("System error. Cannot locate [html_decode(href_list["trackname"])]."))
		return
	if (href_list["readcapturedpaper"]) //Yep stolen from admin faxes
		var/entry = text2num(href_list["readcapturedpaper"])
		if(!entry || !cameraRecords.len) return
		if(!cameraRecords[entry])
			to_chat(src, SPAN_NOTICE("Unable to locate visual entry."))
			return
		var/info = cameraRecords[entry]
		src << browse("<HTML><HEAD><TITLE>[info[1]]</TITLE></HEAD><BODY><TT>[info[2]]</TT></BODY></HTML>", "window=[html_encode(info[1])]")
		return

	return

/mob/living/silicon/ai/ex_act(severity)
	if(severity == 1.0)
		qdel(src)
		return
	if (health > 0)
		adjustBruteLoss(min(30/severity, health))
		updatehealth()

	. = ..()


/mob/living/silicon/ai/reset_view(atom/A)
	if(camera)
		camera.set_light(0)
	if(istype(A,/obj/structure/machinery/camera))
		camera = A
	..()
	if(istype(A,/obj/structure/machinery/camera))
		if(camera_light_on)	A.set_light(AI_CAMERA_LUMINOSITY)
		else				A.set_light(0)


/mob/living/silicon/ai/proc/switchCamera(var/obj/structure/machinery/camera/C)
	if (!C || stat == DEAD) //C.can_use())
		return 0

	if(!src.eyeobj)
		view_core()
		return
	// ok, we're alive, camera is good and in our network...
	eyeobj.setLoc(get_turf(C))
	//machine = src

	return 1

/mob/living/silicon/ai/cancel_camera()
	set category = "AI Commands"
	set name = "Cancel Camera View"

	//src.cameraFollow = null
	src.view_core()

/** Replaces `/mob/living/silicon/ai/verb/change_network()` in ai.dm & camera.dm
* Adds in `/mob/living/silicon/ai/proc/ai_network_change()` instead
* Addition by Mord_Sith to define AI's network change ability
*/
/mob/living/silicon/ai/proc/get_camera_network_list()
	if(check_unable())
		return

	var/list/cameralist = new()
	for (var/obj/structure/machinery/camera/C in GLOB.cameranet.cameras)
		if(!C.can_use())
			continue
		var/list/tempnetwork = difflist(C.network, GLOB.restricted_camera_networks, 1)
		for(var/i in tempnetwork)
			cameralist[i] = i

	sortTim(cameralist, GLOBAL_PROC_REF(cmp_text_asc))
	return cameralist

/mob/living/silicon/ai/proc/ai_network_change(var/network in get_camera_network_list())
	set category = "AI Commands"
	set name = "Jump To Network"
	unset_machine()

	if(!network)
		return

	if(!eyeobj)
		view_core()
		return

	src.network = network

	for(var/obj/structure/machinery/camera/C in GLOB.cameranet.cameras)
		if(!C.can_use())
			continue
		if(network in C.network)
			eyeobj.setLoc(get_turf(C))
			break
	to_chat(src, SPAN_NOTICE("Switched to [network] camera network."))

/mob/living/silicon/ai/proc/ai_statuschange()
	set category = "AI Commands"
	set name = "AI Status"

	if(check_unable(AI_CHECK_WIRELESS))
		return

	set_ai_status_displays(src)
	return

//I am the icon meister. Bow fefore me.	//>fefore
// now im the icon meister and it's performant lick my nuts fefore - geeves
/mob/living/silicon/ai/proc/ai_hologram_change()
	set name = "Change Hologram"
	set desc = "Change the default hologram available to AI to something else."
	set category = "AI Commands"

	if(check_unable())
		return

	var/input
	if(tgui_alert(usr, "Would you like to select a hologram based on a humanoids within camera view or switch to a unique avatar?", , list("Humanoids", "Unique")) == "Humanoids")
		var/list/selectable_humans = list()
		for(var/mob/living/carbon/human/H in view(usr.client))
			if(H.near_camera())
				selectable_humans[H.name] = H
		if(length(selectable_humans))
			var/chosen_human = tgui_input_list(usr, "Select the humanoid whose form you wish to emulate.", "Hologram Select", selectable_humans)
			if(!chosen_human)
				return
			var/mob/living/carbon/human/H = selectable_humans[chosen_human]
			var/original_direction = H.dir
			var/icon/copied_hologram = new /icon()
			for(var/direction in GLOB.cardinals)
				H.set_dir(direction)
				copied_hologram.Insert(getFlatIcon(H, direction, no_anim = TRUE), "", direction, 1, 0)
			H.set_dir(original_direction)
			set_hologram_unique(copied_hologram)
		else
			to_chat(usr, SPAN_WARNING("There are no humanoids within camera view to base your hologram on."))
	else
		input = tgui_input_list(usr, "Please select a hologram.", "Hologram", list("default", "floating face", "carp", "loadout character", "custom"))
		if(input)
			switch(input)
				if("custom")
					if(custom_sprite)
						var/datum/custom_synth/sprite = robot_custom_icons[name]
						if(istype(sprite) && sprite.synthckey == ckey && sprite.aiholoicon)
							set_hologram_unique(icon("icons/mob/custom_synths/customhologram.dmi", "[sprite.aiholoicon]"))
					else
						to_chat(src, SPAN_WARNING("You do not have a custom sprite!"))
				if("loadout character")
					var/client/client = usr.client
					var/mob/living/carbon/human/loadout_mob = client.prefs.update_mannequin(FALSE)
					loadout_mob.UpdateOverlays()
					var/icon/loadout_hologram = new /icon()
					for(var/direction in GLOB.cardinals)
						loadout_mob.set_dir(direction)
						loadout_hologram.Insert(getFlatIcon(loadout_mob, direction, no_anim = TRUE), "", direction, 1, 0)
					set_hologram_unique(loadout_hologram)
					loadout_mob.ClearOverlays()
				else
					set_hologram_unique(icon('icons/mob/AI.dmi', input))

/mob/living/silicon/ai/proc/set_hologram_unique(var/icon/I)
	QDEL_NULL(holo_icon)
	holo_icon = new /mob/abstract(src)
	holo_icon.set_invisibility(0)
	holo_icon.icon = I

/// Toggles the luminosity and applies it by re-entereing the camera.
/mob/living/silicon/ai/proc/toggle_camera_light()
	set name = "Toggle Camera Light"
	set desc = "Toggles the light on the camera the AI is looking through."
	set category = "AI Commands"

	if(check_unable())
		return

	camera_light_on = !camera_light_on
	to_chat(src, "Camera lights [camera_light_on ? "activated" : "deactivated"].")
	if(!camera_light_on)
		if(camera)
			camera.set_light(0)
			camera = null
	else
		lightNearbyCamera()



/// Handles camera lighting, when toggled, it will get the nearest camera from the `eyeobj`, lighting it.
/mob/living/silicon/ai/proc/lightNearbyCamera()
	if(camera_light_on && camera_light_on < world.timeofday)
		if(src.camera)
			var/obj/structure/machinery/camera/camera = near_range_camera(src.eyeobj)
			if(camera && src.camera != camera)
				src.camera.set_light(0)
				if(!camera.light_disabled)
					src.camera = camera
					src.camera.set_light(AI_CAMERA_LUMINOSITY)
				else
					src.camera = null
			else if(isnull(camera))
				src.camera.set_light(0)
				src.camera = null
		else
			var/obj/structure/machinery/camera/camera = near_range_camera(src.eyeobj)
			if(camera && !camera.light_disabled)
				src.camera = camera
				src.camera.set_light(AI_CAMERA_LUMINOSITY)
		camera_light_on = world.timeofday + 1 * 20 // Update the light every 2 seconds.


/mob/living/silicon/ai/attackby(obj/item/attacking_item, mob/user)
	if(user.a_intent == I_HURT) // So you can attack an AI with a wrench, if you really wanted to.
		return ..()

	if(istype(attacking_item, /obj/item/aicard))
		var/obj/item/aicard/card = attacking_item
		card.grab_ai(src, user)

	else if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(anchored)
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] starts to unbolt \the [visual_actor(src)] from the plating..."))
			if(!attacking_item.use_tool(src, user, 40, volume = 50))
				user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] decides not to unbolt \the [visual_actor(src)]."))
				return
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] finishes unfastening \the [visual_actor(src)]!"))
			anchored = FALSE
			exit_vr()
			return
		else
			user.visible_message("<span class='notice'>\The [visual_actor(user)] starts to bolt \the [visual_actor(src)] to the plating.</span>..")
			if(!attacking_item.use_tool(src, user, 40, volume = 50))
				user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] decides not to bolt \the [visual_actor(src)]."))
				return
			user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] finishes fastening down \the [visual_actor(src)]!"))
			anchored = 1
			return
	else
		return ..()

/mob/living/silicon/ai/proc/get_radio_keys()
	var/list/L = list()
	var/datum/language/binary/b = new
	L += "[get_language_prefix()][b.key] - [b.name] (speak to cyborgs in binary)"
	qdel(b)
	var/holopad_key = get_radio_key_from_channel("department")
	L += "[holopad_key] - Speak from an active Holopad"
	for(var/i = 1 to src.common_radio.channels.len)
		var/channel = src.common_radio.channels[i]
		var/key = get_radio_key_from_channel(channel)
		L += "[key] - [channel]"

	return L

/mob/living/silicon/ai/proc/control_integrated_radio()
	set name = "Radio Settings"
	set desc = "Allows you to change settings of your radio."
	set category = "AI Commands"

	if(check_unable(AI_CHECK_RADIO))
		return

	to_chat(src, "Accessing Subspace Transceiver control...")
	if (src.ai_radio)
		var/radio_keys = jointext(src.get_radio_keys(), ", ")
		to_chat(src, "Radio keys: [radio_keys]")
		src.ai_radio.interact(src)

/// Verb to call `toggle_sensor_mode()` from `silicon.dm`
/mob/living/silicon/ai/proc/sensor_mode()
	set name = "Set Sensor Augmentation"
	set category = "AI Commands"
	set desc = "Augment visual feed with internal sensor overlays"
	toggle_sensor_mode()

/// Check remote control availability without exposing this file's local flags.
/mob/living/silicon/ai/proc/can_remote_control()
	return !check_unable(AI_CHECK_WIRELESS)

/// Retrieves all mobs assigned to REMOTE_AI_ROBOT or REMOTE_AI_MECH and allows the user to select one to control using SSvirtualreality
/mob/living/silicon/ai/proc/remote_control()
	set name = "Remote Control"
	set category = "AI Commands"
	set desc = "Remotely control any active shells or mechs on your AI network."

	if(!can_remote_control())
		return

	// Grab from relevant networks
	var/list/remote_shell = SSvirtualreality.bound_choices(src, REMOTE_AI_ROBOT)
	var/list/remote_mech = SSvirtualreality.mech_choices(src, REMOTE_AI_MECH)
	var/list/remote = flatten_list(list(remote_shell, remote_mech))

	if(!length(remote))
		to_chat(usr, SPAN_WARNING("No active remote units are available."))
		return
	var/choice = tgui_input_list(usr, "Please select what to take over.", "Remote Control Selection", remote)
	if(!choice)
		return

	// Recheck availability after the prompt, including location and network membership.
	if(QDELETED(src) || !client || vr_mob || !can_remote_control())
		return
	var/list/available_shells = SSvirtualreality.bound_choices(src, REMOTE_AI_ROBOT)
	var/list/available_mechs = SSvirtualreality.mech_choices(src, REMOTE_AI_MECH)
	if(choice in remote_mech)
		var/mob/living/heavy_vehicle/chosen_mech = remote_mech[choice]
		if(QDELETED(chosen_mech) || available_mechs[choice] != chosen_mech)
			to_chat(src, SPAN_WARNING("That remote unit is no longer available."))
			return
		SSvirtualreality.mind_transfer(src, chosen_mech.pilots[1]) // the first pilot
	else
		if(!(choice in available_shells))
			to_chat(src, SPAN_WARNING("That remote unit is no longer available."))
			return
		SSvirtualreality.mind_transfer(src, choice)

/// AI verb to toggle `hologram_follow`
/mob/living/silicon/ai/proc/toggle_hologram_movement()
	set name = "Toggle Hologram Movement"
	set category = "AI Commands"
	set desc = "Toggles hologram movement based on moving with your virtual eye."

	hologram_follow = !hologram_follow
	to_chat(usr, "<span class='info'>Your hologram will now [hologram_follow ? "follow" : "no longer follow"] you.</span>")

/// Checks if AI is able to perform certain actions by checking if dead, depowered, disconnected, etc.
/mob/living/silicon/ai/proc/check_unable(var/flags = 0, var/feedback = 1)
	if(stat == DEAD)
		if(feedback) to_chat(src, SPAN_WARNING("You are dead!"))
		return 1

	if(ai_restore_power_routine)
		if(feedback)
			to_chat(src, SPAN_WARNING("You lack power!"))
		return 1

	if((flags & AI_CHECK_WIRELESS) && src.control_disabled)
		if(feedback) to_chat(src, SPAN_WARNING("Wireless control is disabled!"))
		return 1
	if((flags & AI_CHECK_RADIO) && src.ai_radio.disabledAi)
		if(feedback) to_chat(src, SPAN_WARNING("System Error - Transceiver Disabled!"))
		return 1
	return 0

/mob/living/silicon/ai/proc/is_in_chassis()
	return istype(loc, /turf)

/// AI verb to toggle `multitool_mode`
/mob/living/silicon/ai/proc/multitool_mode()
	set name = "Toggle Multitool Mode"
	set category = "AI Commands"

	multitool_mode = !multitool_mode
	to_chat(src, SPAN_NOTICE("Multitool mode: [multitool_mode ? "E" : "Dise"]ngaged"))

/mob/living/silicon/ai/update_icon()
	if(!selected_sprite) selected_sprite = GLOB.default_ai_icon

	if(stat == DEAD)
		icon_state = selected_sprite.dead_icon
		set_light(3, 1, selected_sprite.dead_light)
	else if(ai_restore_power_routine)
		icon_state = selected_sprite.nopower_icon
		set_light(1, 1, selected_sprite.nopower_light)
	else
		icon_state = selected_sprite.alive_icon
		set_light(1, 1, selected_sprite.alive_light)

/// Pass lying down or getting up to our pet human, if we're in a rig.
/mob/living/silicon/ai/lay_down()
	set name = "Rest"
	set category = "IC.Maneuver"

	resting = 0
	var/obj/item/rig/rig = src.get_rig()
	if(rig)
		rig.force_rest(src)

/mob/living/silicon/ai/proc/addCameraRecord(var/itemName,var/info)
	if(!itemName || !info)
		return -1

	if(!cameraRecords)
		cameraRecords = list()

	//Didn't really want to loop here
	for(var/i = 1, i <= cameraRecords.len, i++)
		if(cameraRecords[i][1] == itemName && cameraRecords[i][2] == info)
			return i

	var/s = list(itemName,info)
	cameraRecords += list(s)
	return cameraRecords.len

/// Checks if AI is on backup power by checking`ai_restore_power_routine`. Returns TRUE if `ai_restore_power_routine` is FALSE
/mob/living/silicon/ai/proc/has_power()
	return (ai_restore_power_routine == FALSE)

#undef AI_CHECK_WIRELESS
#undef AI_CHECK_RADIO
#undef AI_ANNOUNCEMENT_COOLDOWN
#undef AI_EMERGENCY_MESSAGE_COOLDOWN
