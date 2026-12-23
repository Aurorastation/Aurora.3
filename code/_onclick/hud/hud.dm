/*
	The global hud:
	Uses the same visual objects for all players.
*/
GLOBAL_DATUM_INIT(global_hud, /datum/global_hud, new)
GLOBAL_LIST(global_huds)

/datum/global_hud
	var/atom/movable/screen/vr_control
	var/atom/movable/screen/druggy
	var/atom/movable/screen/blurry
	var/list/vimpaired
	var/atom/movable/screen/nvg
	var/atom/movable/screen/thermal
	var/atom/movable/screen/meson
	var/atom/movable/screen/science

/datum/global_hud/proc/setup_overlay(var/icon_state, var/color)
	var/atom/movable/screen/screen = new /atom/movable/screen()
	screen.alpha = 25 // Adjust this if you want goggle overlays to be thinner or thicker.
	screen.screen_loc = "SOUTHWEST to NORTHEAST" // Will tile up to the whole screen, scaling beyond 15x15 if needed.
	screen.icon = 'icons/obj/hud_tiled.dmi'
	screen.icon_state = icon_state
	screen.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	screen.color = color

	return screen

/datum/global_hud/New()
	//420erryday psychedellic colours screen overlay for when you are high
	druggy = new /atom/movable/screen()
	druggy.screen_loc = ui_entire_screen
	druggy.icon_state = "druggy"
	druggy.layer = IMPAIRED_LAYER
	druggy.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	druggy.alpha = 127
	druggy.blend_mode = BLEND_MULTIPLY

	//that white blurry effect you get when you eyes are damaged
	blurry = new /atom/movable/screen()
	blurry.screen_loc = ui_entire_screen
	blurry.icon_state = "blurry"
	blurry.layer = IMPAIRED_LAYER
	blurry.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	blurry.alpha = 100

	vr_control = new /atom/movable/screen()
	vr_control.icon = 'icons/hud/mob/full.dmi'
	vr_control.icon_state = "vr_control"
	vr_control.screen_loc = "1,1"
	vr_control.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vr_control.alpha = 120

	nvg = setup_overlay("scanline", "#06ff00")
	thermal = setup_overlay("scanline", "#ff0000")
	meson = setup_overlay("scanline", "#9fd800")
	science = setup_overlay("scanline", "#d600d6")

	var/atom/movable/screen/O
	var/i
	//that nasty looking dither you  get when you're short-sighted
	vimpaired = newlist(/atom/movable/screen,/atom/movable/screen,/atom/movable/screen,/atom/movable/screen)
	O = vimpaired[1]
	O.screen_loc = "1,1 to 5,15"
	O = vimpaired[2]
	O.screen_loc = "5,1 to 10,5"
	O = vimpaired[3]
	O.screen_loc = "6,11 to 10,15"
	O = vimpaired[4]
	O.screen_loc = "11,1 to 15,15"

	for(i = 1, i <= 4, i++)
		O = vimpaired[i]
		O.icon_state = "dither50"
		O.layer = IMPAIRED_LAYER
		O.mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/**
 *	The hud datum
 *	Used to show and hide huds for all the different mob types,
 *	including inventories and item quick actions.
 */
/datum/hud
	///The mob that possesses the HUD
	var/mob/mymob

	///Boolean, if the HUD is shown, used for the HUD toggle (F12)
	var/hud_shown = TRUE

	///Boolean, if the inventory is shows
	var/inventory_shown = TRUE

	///Boolean, if the intent icons are shown
	var/show_intent_icons = FALSE

	///Boolean, this is to hide the buttons that can be used via hotkeys. (hotkeybuttons list of buttons)
	var/hotkey_ui_hidden = FALSE

	///Boolean, if the action buttons are hidden
	var/action_buttons_hidden = FALSE

	/*
		STOP ADDING SNOWFLAKE HUD ELEMENTS LIKE /datum/hud/var/atom/movable/screen/help_intent
		IN DIFFERENT FILES ENTIRELY. IF YOU ARE ADDING A NEW HUD ELEMENT TO THIS, PUT IT IN THIS FILE UNDER THIS LIST,
		AND INCLUDE A QDEL_NULL() FOR IT IN THE DESTROY PROC.
																														*/
	var/atom/movable/screen/blobpwrdisplay
	var/atom/movable/screen/blobhealthdisplay
	var/atom/movable/screen/action_intent
	var/atom/movable/screen/movement_intent/move_intent
	var/list/hand_hud_objects
	var/atom/movable/screen/grab_intent
	var/atom/movable/screen/hurt_intent
	var/atom/movable/screen/disarm_intent
	var/atom/movable/screen/help_intent

	var/datum/human_toolbar/toolbar
	var/datum/mob_sidebar/mob_sidebar
	var/list/adding
	var/list/other
	var/list/atom/movable/screen/hotkeybuttons

	/// Assoc list of key => plane master group.
	var/list/datum/plane_master_group/master_groups = list()
	/// The client eye currently registered for z-level changes.
	var/atom/tracked_eye
	/// Current tg plane-cube visual offset.
	var/current_plane_offset = 0
	///Assoc list of controller groups, associated with key string group name with value of the plane master controller ref
	var/list/atom/movable/plane_master_controller/plane_master_controllers = list()

	var/atom/movable/screen/movable/action_button/hide_toggle/hide_actions_toggle
	var/list/atom/movable/screen/gun_action/gun_actions = list()

/datum/hud/New(mob/owner)
	mymob = owner

	var/datum/plane_master_group/main/main_group = new(PLANE_GROUP_MAIN)
	main_group.attach_to(src)

	for(var/mytype in subtypesof(/atom/movable/plane_master_controller))
		var/atom/movable/plane_master_controller/controller_instance = new mytype(null,src)
		plane_master_controllers[controller_instance.name] = controller_instance

	RegisterSignal(SSmapping, COMSIG_PLANE_OFFSET_INCREASE, PROC_REF(on_plane_increase))
	RegisterSignal(mymob, COMSIG_MOB_LOGIN, PROC_REF(client_refresh))
	RegisterSignal(mymob, COMSIG_MOB_LOGOUT, PROC_REF(clear_client))
	RegisterSignal(mymob, COMSIG_MOB_SIGHT_CHANGE, PROC_REF(update_sightflags))
	if(mymob.canon_client)
		client_refresh()
	update_sightflags(mymob, mymob.sight, NONE)

	instantiate()
	..()

/datum/hud/Destroy()
	QDEL_NULL(mob_sidebar)
	QDEL_NULL(toolbar)
	clear_client()
	UnregisterSignal(SSmapping, COMSIG_PLANE_OFFSET_INCREASE)
	if(mymob)
		UnregisterSignal(mymob, list(COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT, COMSIG_MOB_SIGHT_CHANGE))
		if(mymob.hud_used == src)
			mymob.hud_used = null
	if(mymob?.client)
		mymob.client.screen -= gun_actions
	QDEL_LIST(gun_actions)
	if(mymob?.client)
		mymob.client.screen -= hand_hud_objects
	QDEL_NULL_LIST(hand_hud_objects)
	QDEL_NULL(blobpwrdisplay)
	QDEL_NULL(blobhealthdisplay)
	QDEL_NULL(action_intent)
	QDEL_NULL(move_intent)
	QDEL_NULL(grab_intent)
	QDEL_NULL(hurt_intent)
	QDEL_NULL(disarm_intent)
	QDEL_NULL(help_intent)

	adding?.Cut()
	other?.Cut()
	QDEL_LIST(hotkeybuttons)

	for(var/group_key in master_groups.Copy())
		var/datum/plane_master_group/group = master_groups[group_key]
		if(QDELETED(group))
			continue
		qdel(group)
	master_groups.Cut()
	QDEL_LIST_ASSOC_VAL(plane_master_controllers)
	QDEL_NULL(hide_actions_toggle)

	mymob = null
	return ..()

/datum/hud/proc/update_equipment_shortcuts()
	var/mob/living/carbon/human/H = mymob
	if(!istype(H))
		return
	for(var/key in H.species.hud.gear)
		var/list/slot = H.species.hud.gear[key]
		var/obj/item/item = H.get_equipped_item(slot["slot"])
		if(item)
			item.screen_loc = null

/**
 * Instantiate an HUD to the current mob that own is
 */
/datum/hud/proc/instantiate()
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_CALL_PARENT(FALSE)

	if(!ismob(mymob))
		stack_trace("HUD instantiation called on an HUD without a mob!")
		return FALSE

	if(!(mymob.client))
		return FALSE

	var/ui_style = ui_style2icon(mymob.client.prefs.UI_style)
	var/ui_color = mymob.client.prefs.UI_style_color
	var/ui_alpha = mymob.client.prefs.UI_style_alpha

	mymob.instantiate_hud(src, ui_style, ui_color, ui_alpha)
	if(isnewplayer(mymob) || istype(mymob, /mob/living/carbon/alien) || isobserver(mymob) || isanimal(mymob) || issilicon(mymob) || istype(mymob, /mob/living/heavy_vehicle))
		mob_sidebar = new(src)
		addtimer(CALLBACK(mob_sidebar, TYPE_PROC_REF(/datum/mob_sidebar, ui_interact), mymob), 0)

	// Some HUDs replace client.screen. Restore the skybox before showing its planes.
	check_parallax()
	plane_masters_update()

/datum/hud/proc/plane_masters_update()
	for(var/group_key in master_groups)
		var/datum/plane_master_group/group = master_groups[group_key]
		group.refresh_hud()
	SEND_SIGNAL(mymob, COMSIG_MOB_HUD_REFRESHED)

// what the fuck am i doing in this terrible place???

/datum/hud/proc/client_refresh(datum/source)
	SIGNAL_HANDLER
	var/client/our_client = mymob?.canon_client
	if(!our_client)
		return
	UnregisterSignal(our_client, COMSIG_CLIENT_SET_EYE)
	RegisterSignal(our_client, COMSIG_CLIENT_SET_EYE, PROC_REF(on_eye_change))
	on_eye_change(our_client, tracked_eye, our_client.eye)

/datum/hud/proc/clear_client(datum/source)
	SIGNAL_HANDLER
	var/client/our_client = mymob?.canon_client
	if(our_client)
		UnregisterSignal(our_client, COMSIG_CLIENT_SET_EYE)
	if(tracked_eye)
		UnregisterSignal(tracked_eye, COMSIG_MOVABLE_Z_CHANGED)
		tracked_eye = null

/datum/hud/proc/on_eye_change(datum/source, atom/old_eye, atom/new_eye)
	SIGNAL_HANDLER
	var/atom/previous_eye = tracked_eye || old_eye
	if(previous_eye && previous_eye != new_eye)
		UnregisterSignal(previous_eye, COMSIG_MOVABLE_Z_CHANGED)
	tracked_eye = new_eye
	if(new_eye)
		RegisterSignal(new_eye, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(eye_z_changed), override = TRUE)

	SEND_SIGNAL(src, COMSIG_HUD_EYE_CHANGED, old_eye, new_eye)
	eye_z_changed(new_eye)

/datum/hud/proc/update_sightflags(datum/source, new_sight, old_sight)
	SIGNAL_HANDLER
	if(should_sight_scale(new_sight) == should_sight_scale(old_sight))
		return

	for(var/group_key in master_groups)
		var/datum/plane_master_group/group = master_groups[group_key]
		group.build_planes_offset(src, current_plane_offset)

/datum/hud/proc/should_sight_scale(sight_flags)
	return (sight_flags & (SEE_TURFS | SEE_OBJS)) != SEE_TURFS

/datum/hud/proc/eye_z_changed(atom/eye)
	SIGNAL_HANDLER
	update_parallax_pref()
	var/turf/eye_turf = get_turf(eye)
	if(!eye_turf)
		return

	SEND_SIGNAL(src, COMSIG_HUD_Z_CHANGED, eye_turf.z)
	var/new_offset = GET_TURF_PLANE_OFFSET(eye_turf)
	if(current_plane_offset == new_offset)
		return

	var/old_offset = current_plane_offset
	current_plane_offset = new_offset

	SEND_SIGNAL(src, COMSIG_HUD_OFFSET_CHANGED, old_offset, new_offset)
	for(var/group_key in master_groups)
		var/datum/plane_master_group/group = master_groups[group_key]
		group.build_planes_offset(src, new_offset, animate_transform = FALSE)

/datum/hud/proc/on_plane_increase(datum/source, old_max_offset, new_max_offset)
	SIGNAL_HANDLER
	build_plane_groups(old_max_offset + 1, new_max_offset)

/datum/hud/proc/build_plane_groups(starting_offset, ending_offset)
	for(var/group_key in master_groups)
		var/datum/plane_master_group/group = master_groups[group_key]
		group.build_plane_masters(starting_offset, ending_offset)
		group.refresh_hud()
		group.build_planes_offset(src, current_plane_offset)

/datum/hud/proc/get_plane_group(group_key)
	return master_groups[group_key]

/datum/hud/proc/get_plane_master(plane, group_key = PLANE_GROUP_MAIN)
	var/datum/plane_master_group/group = master_groups[group_key]
	return group?.plane_masters["[plane]"]

/datum/hud/proc/get_true_plane_masters(true_plane, group_key = PLANE_GROUP_MAIN)
	var/list/atom/movable/screen/plane_master/masters = list()
	for(var/plane in TRUE_PLANE_TO_OFFSETS(true_plane))
		var/atom/movable/screen/plane_master/master = get_plane_master(plane, group_key)
		if(master)
			masters += master
	return masters

/datum/hud/proc/get_plane_masters(group_key = PLANE_GROUP_MAIN)
	var/datum/plane_master_group/group = master_groups[group_key]
	return group?.plane_masters

/datum/hud/proc/get_planes_from(group_key = PLANE_GROUP_MAIN)
	return get_plane_masters(group_key)

/datum/hud/proc/should_use_scale()
	return should_sight_scale(mymob.sight)

/datum/hud/proc/get_multiz_performance_boundary()
	return MULTIZ_PERFORMANCE_DISABLE

/datum/hud/proc/uses_human_sidebar()
	return ishuman(mymob)

/datum/hud/proc/rebuild_hands(list/adding, list/removing, skip_client_update = FALSE)
	if(uses_human_sidebar())
		toolbar?.queue_update()
		return
	if(isnull(removing))
		if(!skip_client_update)
			mymob?.client?.screen -= hand_hud_objects
		QDEL_NULL_LIST(hand_hud_objects)
	else
		for(var/bp in removing)
			for(var/atom/movable/screen/inventory/hand/inv_box in hand_hud_objects)
				if(inv_box.slot_id == bp)
					if(mymob.client)
						mymob.client.screen -= inv_box
					hand_hud_objects -= inv_box
					qdel(inv_box)

	var/mob/living/target = mymob
	if(!istype(target))
		return

	if(isnull(adding))
		adding = target.held_item_slots

	var/ui_style = ui_style2icon(mymob.client?.prefs.UI_style)
	var/ui_color = mymob.client?.prefs?.UI_style_color
	var/ui_alpha = mymob.client?.prefs?.UI_style_alpha || 255
	for(var/bp in adding)
		var/datum/inventory_slot/inv_slot = target.held_item_slots[bp]
		if(!inv_slot)
			continue
		var/atom/movable/screen/inventory/hand/inv_box
		for(var/atom/movable/screen/inventory/hand/existing_box in hand_hud_objects)
			if(existing_box.slot_id == bp)
				inv_box = existing_box
				break
		if(!inv_box)
			inv_box = new /atom/movable/screen/inventory/hand()
			inv_box.hud = src

		inv_box.name = inv_slot.display_name || parse_zone(bp)
		inv_box.desc = target.can_fine_manipulate(bp) ? "" : "Can carry pocket-sized items and press buttons, but cannot use held items or perform fine manipulation."
		inv_box.icon = ui_style
		inv_box.icon_state = "hand_base"

		inv_box.screen_loc = target.get_held_item_screen_loc(bp)
		inv_box.slot_id = bp
		inv_box.color = ui_color
		inv_box.alpha = ui_alpha
		inv_box.update_icon()
		inv_box.appearance_flags |= KEEP_TOGETHER

		LAZYDISTINCTADD(hand_hud_objects, inv_box)
		if(!skip_client_update)
			mymob.client?.screen |= inv_box
	target.update_held_item_screen_locs()

/mob/proc/instantiate_hud(datum/hud/HUD, ui_style, ui_color, ui_alpha)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_CALL_PARENT(FALSE)

	return

//Triggered when F12 is pressed (Unless someone changed something in the DMF)
/mob/verb/button_pressed_F12(var/full = 0 as null)
	set name = "F12"
	set hidden = 1

	if(!hud_used)
		to_chat(usr, SPAN_WARNING("This mob type does not use a HUD."))
		return

	if(!ishuman(src))
		to_chat(usr, SPAN_WARNING("Inventory hiding is currently only supported for human mobs."))
		return

	if(!client)
		return

	if(client.view != world.view)
		return

	hud_used.hud_shown = !hud_used.hud_shown
	if(hud_used.toolbar)
		SStgui.update_uis(hud_used.toolbar)
	hud_used.reorganize_alerts()
	update_action_buttons()

/mob/proc/toggle_zoom_hud()
	if(!hud_used || !ishuman(src) || !client || client.view != world.view)
		return
	hud_used.hud_shown = !hud_used.hud_shown
	if(hud_used.toolbar)
		SStgui.update_uis(hud_used.toolbar)
	update_action_buttons()

/mob/proc/add_click_catcher()
	client.screen |= GLOB.click_catchers

/mob/abstract/new_player/add_click_catcher()
	return
