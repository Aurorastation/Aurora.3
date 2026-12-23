/datum/tgui/equipment/toolbar
	control = "hud_toolbar"

/datum/tgui/equipment/toolbar_status
	control = "hud_toolbar_status"

/datum/tgui/equipment/toolbar/get_window()
	// A client can transfer to a new body before the old body's UI processes.
	var/datum/tgui_window/dock = user.client.tgui_windows["mapwindow.[control]"]
	var/datum/tgui/previous = dock?.locked_by
	if(istype(previous, /datum/tgui/equipment/toolbar) && previous.src_object != src_object)
		previous.close(FALSE)
	return ..()

/datum/hud/proc/open_toolbar()
	if(!ishuman(mymob) || !mymob.client || mymob.hud_used != src)
		return
	if(!toolbar)
		toolbar = new(src)
	var/mob/living/carbon/human/H = mymob
	H.update_up_hint()
	toolbar.ui_interact(mymob)

// The rail and the map are sibling controls in mapwindow. The map keeps its native
// resize anchors, so the rail reserves real space without covering any map pixels.
#define HUMAN_TOOLBAR_WIDTH 235

/client/var/datum/toolbar_layout_owner
/client/var/toolbar_width = 0
/client/var/toolbar_right = FALSE

/client/proc/set_toolbar_side(datum/owner, right)
	if(toolbar_layout_owner == owner && toolbar_right != right)
		toolbar_right = right
		layout_human_toolbar(owner, TRUE)

/client/proc/layout_human_toolbar(datum/owner, force = FALSE)
	set waitfor = FALSE
	toolbar_layout_owner = owner
	if(!owner)
		var/datum/tgui_window/dock = tgui_windows["mapwindow.hud_toolbar"]
		// F12 keeps its window locked. A closing UI releases it before ui_close(),
		// so allow the next body's deferred HUD to claim it before resizing the map.
		if(!dock?.locked_by)
			// Login can yield before the replacement even acquires the dock.
			// Keep its width for the same interval TGUI allows for initialization.
			sleep(TGUI_PING_TIMEOUT)
			if(!src || toolbar_layout_owner)
				return
	// A lobby or body transfer can reset the native map width while the dock
	// stays open. Check the actual controls together before reusing the layout.
	var/list/layout = params2list(winget(src, "mapwindow;mapwindow.map;mapwindow.status_bar;mapwindow.hud_toolbar", "size;pos"))
	if(!src || toolbar_layout_owner != owner || !layout["mapwindow.size"])
		return
	var/list/pane = splittext(layout["mapwindow.size"], "x")
	if(length(pane) != 2)
		return
	var/width = text2num(pane[1])
	var/height = text2num(pane[2])
	if(width < 1 || height < 1)
		return
	var/previous_toolbar_width = toolbar_width
	// The lobby can mount before Fit Viewport widens the map pane. Reserve
	// the normal dock width even when the initial splitter is far to the left.
	toolbar_width = owner ? min(HUMAN_TOOLBAR_WIDTH, max(1, width - world.icon_size)) : 0
	var/map_left = toolbar_right ? 0 : toolbar_width
	var/map_size = "[width - toolbar_width]x[height]"
	var/toolbar_left = toolbar_right ? width - toolbar_width : 0
	var/list/point = splittext(layout["mapwindow.status_bar.pos"], ",")
	if(force || layout["mapwindow.map.size"] != map_size || layout["mapwindow.map.pos"] != "[map_left],0")
		winset(src, "mapwindow.map", "pos=[map_left],0;size=[map_size];anchor1=0,0;anchor2=100,100")
	if(length(point) == 2 && point[1] != "[map_left]")
		winset(src, "mapwindow.status_bar", "pos=[map_left],[point[2]]")
	if(owner)
		if(!force && previous_toolbar_width == toolbar_width && layout["mapwindow.hud_toolbar.size"] == "[toolbar_width]x[height]" && layout["mapwindow.hud_toolbar.pos"] == "[toolbar_left],0")
			winset(src, "mapwindow.hud_toolbar", "is-visible=true")
			return
		var/anchor = toolbar_right ? 100 : 0
		winset(src, "mapwindow.hud_toolbar", "pos=[toolbar_left],0;size=[toolbar_width]x[height];anchor1=[anchor],0;anchor2=[anchor],100;is-visible=true")
	else
		winset(src, "mapwindow.hud_toolbar", "is-visible=false")

	// Login can fit the map before the sidebar's browser finishes mounting.
	if(previous_toolbar_width != toolbar_width)
		fit_viewport()
		// An exceptionally narrow starting pane may only fit a partial dock.
		if(src && owner && toolbar_layout_owner == owner && toolbar_width < HUMAN_TOOLBAR_WIDTH)
			layout_human_toolbar(owner, TRUE)

#undef HUMAN_TOOLBAR_WIDTH

/datum/human_toolbar
	var/client/layout_client
	var/datum/hud/hud
	var/datum/human_toolbar_status/status_overlay
	/// Shared controls still consumed by other game systems.
	var/list/controls = list()
	var/mounted = FALSE
	var/active = FALSE
	var/last_snapshot
	var/last_status_snapshot
	var/last_health_appearance
	var/health_sprite
	var/health_dirty = FALSE
	var/listening_for_updates = FALSE
	var/last_battery_charge
	var/last_blood_loss
	var/last_open_below

/datum/human_toolbar/New(datum/hud/owner)
	..()
	hud = owner
	var/mob/H = hud.mymob
	var/list/buttons = list(H.healths, H.zone_sel, H.gun_setting_icon, H.gun_move_icon, H.item_use_icon, H.radio_use_icon)
	for(var/atom/movable/screen/button in buttons)
		button.invisibility = INVISIBILITY_ABSTRACT
		controls[lowertext(button.name)] = button
	RegisterSignal(H, COMSIG_INTENT_CHANGE, PROC_REF(update_intent))

/datum/human_toolbar/Destroy()
	if(hud.mymob)
		UnregisterSignal(hud.mymob, list(COMSIG_INTENT_CHANGE, COMSIG_MOVABLE_MOVED, COMSIG_ATOM_DIR_CHANGE, COMSIG_MOB_STAMINA_CHANGED, COMSIG_MOB_ACTIVE_HAND_CHANGED, COMSIG_HUMAN_HEALTH_UPDATED, COMSIG_HUMAN_UP_HINT_CHANGED, COMSIG_HUMAN_SUSTENANCE_HUD_CHANGED, COMSIG_HUMAN_HUD_STATUS_CHANGED))
	SStgui.close_uis(src)
	set_active(FALSE)
	hud = null
	controls.Cut()
	return ..()

/datum/human_toolbar/proc/update_look_down_hint(mob/living/carbon/human/H)
	SIGNAL_HANDLER
	if(active && H.can_look_down() != last_open_below)
		queue_update()

/datum/human_toolbar/proc/queue_health_update()
	SIGNAL_HANDLER
	if(active)
		health_dirty = TRUE
		queue_update()

/datum/human_toolbar/proc/queue_update()
	SIGNAL_HANDLER
	if(active)
		// Coalesce changes in the same tick and let damage processing finish first.
		addtimer(CALLBACK(src, PROC_REF(flush_update)), world.tick_lag, TIMER_UNIQUE)

/datum/human_toolbar/proc/update_intent(mob/living/carbon/human/H, intent)
	SIGNAL_HANDLER
	if(!active || ui_status(H) == UI_CLOSE)
		return
	var/datum/tgui/ui = SStgui.get_open_ui(H, src)
	// The intent signal precedes the native HUD's icon update. Publish the
	// accepted intent directly so the sidebar doesn't wait for a full refresh.
	ui?.send_update(list("activeIntent" = intent))

/datum/human_toolbar/proc/flush_update()
	var/mob/living/carbon/human/H = hud?.mymob
	if(!active || ui_status(H) == UI_CLOSE)
		return
	var/datum/tgui/ui = SStgui.get_open_ui(H, src)
	if(!ui?.initialized || ui.closing)
		return
	if(health_dirty)
		health_dirty = FALSE
		H.update_health_doll()
	ui_interact(H, ui)

/datum/human_toolbar/ui_host(mob/user)
	return hud?.mymob

/datum/human_toolbar/ui_status(mob/user, datum/ui_state/state)
	// The map controls have individual incapacity checks (e.g. Resist still works).
	return user?.client && user == hud?.mymob && user.hud_used == hud ? UI_INTERACTIVE : UI_CLOSE

/datum/human_toolbar/ui_interact(mob/user, datum/tgui/ui)
	if(ui_status(user) == UI_CLOSE)
		ui?.close()
		return
	if(ui)
		if(mounted && !listening_for_updates)
			RegisterSignals(user, list(COMSIG_MOB_STAMINA_CHANGED, COMSIG_MOB_ACTIVE_HAND_CHANGED, COMSIG_HUMAN_UP_HINT_CHANGED, COMSIG_HUMAN_SUSTENANCE_HUD_CHANGED, COMSIG_HUMAN_HUD_STATUS_CHANGED), PROC_REF(queue_update))
			RegisterSignal(user, COMSIG_HUMAN_HEALTH_UPDATED, PROC_REF(queue_health_update))
			RegisterSignals(user, list(COMSIG_MOVABLE_MOVED, COMSIG_ATOM_DIR_CHANGE), PROC_REF(update_look_down_hint))
			listening_for_updates = TRUE
		// A HUD is always open. Only transmit changes in the visible controls.
		var/list/data = ui_data(user)
		var/snapshot = json_encode(data)
		if(snapshot != last_snapshot)
			last_snapshot = snapshot
			last_status_snapshot = json_encode(data["statuses"])
			last_blood_loss = data["bloodLoss"]
			last_open_below = data["openBelow"]
			ui.send_update(data)
			status_overlay?.refresh(user)
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new /datum/tgui/equipment/toolbar(user, src, "HumanToolbar", "HUD")
		ui.open()

/datum/human_toolbar/ui_close(mob/user)
	mounted = FALSE
	health_dirty = FALSE
	last_snapshot = null
	last_status_snapshot = null
	last_blood_loss = null
	last_open_below = null
	set_active(FALSE)

/datum/human_toolbar/proc/set_active(enabled)
	if(active == enabled)
		return
	active = enabled
	if(enabled && hud?.mymob?.client)
		layout_client = hud.mymob.client
		layout_client.layout_human_toolbar(src)
	else if(layout_client)
		if(layout_client.toolbar_layout_owner == src)
			layout_client.layout_human_toolbar(null)
		layout_client = null
		QDEL_NULL(status_overlay)
	var/mob/living/carbon/human/H = hud?.mymob
	if(!istype(H))
		return
	sync_native_powers(H)
	if(H.hud_used == hud && length(H.alerts))
		hud.reorganize_alerts()
	if(H.hud_used == hud)
		H.update_action_buttons()
	H.update_held_item_screen_locs()
	hud.update_equipment_shortcuts()

/atom/movable/screen/zone_sel/proc/sidebar_zone_map()
	// Keep the native hit test for targeting, including eyes, mouth and feet.
	var/list/zone_map = list()
	for(var/y in 1 to 32)
		var/list/row = list()
		for(var/x in 1 to 32)
			row += list(get_zone_at(x, y))
		zone_map += list(row)
	return zone_map

/datum/human_toolbar/ui_static_data(mob/user)
	var/mob/living/carbon/human/H = user
	var/static/list/hand_overlays
	if(!hand_overlays)
		hand_overlays = list()
		for(var/state in list("l_hand_removed", "r_hand_removed", "l_hand_disabled", "r_hand_disabled", "l_hand_hud_handcuffs", "r_hand_hud_handcuffs"))
			hand_overlays[state] = icon2base64html(icon('icons/hud/mob/screen_gen.dmi', state, SOUTH, 1), TRUE)
	return list(
		"sprites" = hud.hud_sprites(user, list(user.zone_sel?.icon_state)),
		"healthParts" = sidebar_doll_parts(H.species.damage_mask),
		"zoneMap" = user.zone_sel?.sidebar_zone_map() || list(),
		"handOverlays" = hand_overlays
	)

/proc/sidebar_doll_parts(mask_file)
	var/static/list/mask_cache = list()
	if(mask_cache[mask_file])
		return mask_cache[mask_file]
	var/list/parts = list()
	var/list/states = icon_states(mask_file)
	for(var/zone in BP_ALL_LIMBS)
		var/state = zone == BP_CHEST ? "torso" : zone
		if(!(state in states))
			continue
		var/icon/mask = icon(mask_file, state, SOUTH, 1)
		var/width = mask.Width()
		var/height = mask.Height()
		var/left = width
		var/right = 0
		var/bottom = height
		var/top = 0
		for(var/y in 1 to height)
			for(var/x in 1 to width)
				if(mask.GetPixel(x, y))
					left = min(left, x)
					right = max(right, x)
					bottom = min(bottom, y)
					top = max(top, y)
		if(right)
			parts += list(list(
				"zone" = zone,
				"mask" = icon2base64html(mask, TRUE),
				"frameWidth" = width,
				"frameHeight" = height,
				"x" = left - 1,
				"y" = height - top,
				"width" = right - left + 1,
				"height" = top - bottom + 1
			))
	mask_cache[mask_file] = parts
	return parts

/datum/human_toolbar/ui_data(mob/user)
	var/mob/living/carbon/human/H = user
	set_active(mounted && hud.hud_shown)
	var/list/buttons = list()
	var/list/hand_keys = list()
	if(hud.hud_shown)
		var/datum/hud_data/layout = H.species.hud
		if(length(layout.gear))
			buttons["equipment"] = list("name" = "Equipment", "state" = "other")
		if(layout.has_a_intent)
			buttons["act_intent"] = list("name" = "act_intent", "state" = "intent_[H.a_intent]")
			for(var/intent in list(I_HELP, I_DISARM, I_GRAB, I_HURT))
				buttons[intent] = list("name" = intent, "state" = intent)
		if(layout.has_m_intent)
			buttons["mov_intent"] = list("name" = "mov_intent", "state" = H.m_intent == M_RUN ? "running" : "walking")
		if(layout.has_internals)
			buttons["internal"] = list("name" = "internal", "state" = H.internal ? "internal1" : "internal0")
		for(var/key in hud.vital_states)
			buttons[key] = list("name" = key, "state" = hud.vital_states[key])
		for(var/list/grip in H.sidebar_hands())
			buttons[grip["key"]] = grip
			hand_keys += grip["key"]
		for(var/key in controls)
			var/atom/movable/screen/button = controls[key]
			if(button != H.healths && button != H.zone_sel && !(button in H.client.screen))
				continue
			var/list/row = list("name" = button.name, "state" = button.icon_state)
			if(button == H.healths)
				row += health_doll_data(button)
				row += limb_injuries(H)
			buttons[key] = row
	var/obj/item/organ/internal/eyes/eyes = H.get_eyes()
	var/datum/component/morale/morale = H.GetComponent(MORALE_COMPONENT)
	var/list/pockets = hud.hud_shown ? H.pocket_slot_data() : list()
	var/list/headtails = hud.hud_shown ? H.headtail_pocket_data() : null
	if(headtails)
		pockets += list(headtails)
	return list(
		"shown" = hud.hud_shown,
		"cockpit" = user.piloted_mech()?.cockpit_data(user),
		"buttons" = buttons,
		"eyesClosed" = eyes?.eyes_closed,
		"openBelow" = H.can_look_down(),
		"pullingPunches" = !!H.pulling_punches,
		"preparedManeuver" = prepared_maneuver_data(H),
		"storage" = hud.hud_shown ? H.sidebar_storage_data() : list(),
		"pockets" = pockets,
		"gunActions" = hud.hud_shown ? gun_action_data(H) : list(),
		"zone" = H.zone_sel?.selecting,
		"morale" = morale ? round(morale.get_morale_ratio() * 100, 1) : null,
		"stamina" = H.max_stamina > 0 ? clamp(H.stamina / H.max_stamina, 0, 1) : 1,
		"batteryCharge" = H.species.hud.has_cell ? battery_charge(H) : null,
		"bloodLoss" = hud.hud_shown ? blood_loss_state(H) : null,
		"activeIntent" = H.a_intent,
		"statuses" = hud.hud_shown ? status_data(H) : list(),
		"itemActions" = hud.hud_shown ? item_action_data(H) : list(),
		"powers" = hud.hud_shown ? powers_data(H) : null,
		"hands" = hand_keys
	)

/datum/human_toolbar/proc/item_action_data(mob/living/carbon/human/H)
	var/list/entries = list()
	for(var/datum/action/item_action as anything in H.actions)
		if(QDELETED(item_action) || !item_action.is_item_action() || QDELETED(item_action.target))
			continue
		var/obj/item/organ/organ = item_action.target
		if(istype(organ, /obj/item/organ/internal/machine/internal_storage))
			continue // Already in Quick Storage.
		var/is_augment = istype(organ) && organ.is_augment
		var/list/status = item_action.get_button_status()
		var/action_name = item_action.UpdateName()
		if(is_augment && findtext(action_name, "Activate ") == 1)
			action_name = trim(copytext(action_name, length("Activate ") + 1))
		entries += list(list(
			"ref" = REF(item_action),
			"name" = action_name,
			"item" = item_action.target.name,
			"sprite" = item_action.item_action_sprite(H),
			"active" = !!item_action.active,
			"status" = status ? list("label" = status["label"], "color" = status["color"], "dim" = status["dim"]) : null,
			"available" = item_action.IsAvailable()
		))
	return entries

/datum/human_toolbar/proc/gun_action_data(mob/living/carbon/human/H)
	var/list/actions = list()
	for(var/obj/item/gun/gun in H.get_held_items())
		if(QDELETED(gun))
			continue
		for(var/atom/movable/screen/gun_action/button in hud.gun_actions)
			var/list/details = button.action_details(gun)
			if(!details)
				continue
			actions += list(list(
				"key" = button.action_type,
				"label" = details["label"],
				"sprite" = button.sidebar_sprite(details["state"]),
				"gunRef" = REF(gun)
			))
	return actions

/datum/human_toolbar/proc/limb_injuries(mob/living/carbon/human/H)
	var/list/bleeding = list()
	var/list/fractures = list()
	for(var/obj/item/organ/external/limb as anything in H.organs)
		if(limb.status & ORGAN_BLEEDING)
			bleeding += limb.limb_name
		if((limb.status & ORGAN_BROKEN) && !(limb.status & ORGAN_ROBOT))
			fractures += limb.limb_name
	return list("bleedingZones" = bleeding, "fractureZones" = fractures)

/datum/human_toolbar/proc/power_buttons(mob/living/carbon/human/H)
	var/list/buttons = list()
	for(var/atom/movable/screen/movable/spell_master/master in H.spell_masters)
		if(master.spell_holder == H)
			buttons += master.spell_objects
	if(H.ability_master?.my_mob == H)
		buttons += H.ability_master.ability_objects
	return buttons

/datum/human_toolbar/proc/power_vampire(mob/living/carbon/human/H)
	var/datum/vampire/vampire = LAZYACCESS(H.mind?.antag_datums, MODE_VAMPIRE)
	if(vampire && !(vampire.status & VAMP_ISTHRALL))
		return vampire

/datum/human_toolbar/proc/sync_native_powers(mob/living/carbon/human/H, list/buttons)
	if(!buttons)
		buttons = power_buttons(H)
	var/datum/vampire/vampire = power_vampire(H)
	var/list/native = buttons + H.spell_masters + list(H.psi?.ui, vampire?.blood_hud, vampire?.frenzy_hud, vampire?.blood_suck_hud)
	for(var/atom/movable/screen/button in native)
		if(button.invisibility != INVISIBILITY_ABSTRACT)
			button.set_invisibility(INVISIBILITY_ABSTRACT)
	H.ability_master?.update_icon()

/datum/human_toolbar/proc/power_sprite(icon_file, icon_state)
	if(!icon_state)
		return
	var/static/list/sprites = list()
	var/key = "[icon_file]:[icon_state]"
	if(!sprites[key])
		sprites[key] = icon2base64html(icon(icon_file, icon_state, SOUTH, 1), TRUE)
	return sprites[key]

/datum/human_toolbar/proc/powers_data(mob/living/carbon/human/H)
	var/list/buttons = power_buttons(H)
	if(active)
		sync_native_powers(H, buttons)
	var/list/abilities = list()
	for(var/atom/movable/screen/button in buttons)
		if(QDELETED(button))
			continue
		var/list/entry = list("ref" = REF(button), "name" = button.name)
		if(istype(button, /atom/movable/screen/spell))
			var/atom/movable/screen/spell/spell_button = button
			var/spell/spell = spell_button.spell
			if(!spell)
				continue
			entry["group"] = "spells"
			entry["sprite"] = power_sprite(button.icon, spell.hud_state)
			entry["silenced"] = !!spell.silenced
			if(spell.charge_max > 0 && (spell.charge_type == Sp_RECHARGE || spell.charge_type == Sp_CHARGES))
				entry["charge"] = clamp(spell.charge_counter / spell.charge_max, 0, 1)
		else
			var/atom/movable/screen/ability/ability = button
			entry["group"] = "abilities"
			if(istype(ability, /atom/movable/screen/ability/obj_based/psionic))
				entry["group"] = "psionics"
			else if(istype(ability, /atom/movable/screen/ability/obj_based/technomancer))
				entry["group"] = "technomancer"
			entry["sprite"] = power_sprite(button.icon, ability.ability_icon_state)
			entry["slot"] = ability.index
		abilities += list(entry)
	var/list/data = list("abilities" = abilities)
	var/datum/psi_complexus/psi = H.psi
	if(psi?.ui)
		data["psi"] = list("stamina" = round(psi.stamina), "maxStamina" = psi.max_stamina, "suppressed" = !!psi.suppressed)
	var/datum/vampire/vampire = power_vampire(H)
	if(vampire)
		data["vampire"] = list("blood" = vampire.blood_usable, "maxBlood" = VAMPIRE_MAX_USABLE_BLOOD, "frenzy" = vampire.frenzy, "frenzied" = !!(vampire.status & VAMP_FRENZIED), "draining" = !!(vampire.status & VAMP_DRAINING))
	var/obj/item/technomancer_core/core = H.get_technomancer_core()
	if(core)
		data["technomancer"] = list("energy" = round(core.energy), "maxEnergy" = core.max_energy, "instability" = H.instability)
	return data

/datum/human_toolbar/proc/battery_charge(mob/living/carbon/human/H)
	var/obj/item/organ/internal/machine/power_core/core = H.internal_organs_by_name[BP_CELL]
	return istype(core) && core.is_usable() ? clamp(round(core.percent()), 0, 100) : 0

/datum/human_toolbar/proc/check_battery_charge(mob/living/carbon/human/H)
	if(!active)
		return
	var/charge = battery_charge(H)
	if(charge != last_battery_charge)
		last_battery_charge = charge
		queue_update()

/datum/human_toolbar/proc/status_alert_id(atom/movable/screen/alert/alert)
	switch(alert.type)
		if(/atom/movable/screen/alert/fire)
			return "fire"
		if(/atom/movable/screen/alert/buckled)
			return "buckled"
		if(/atom/movable/screen/alert/restrained/handcuffed)
			return "handcuffed"
		if(/atom/movable/screen/alert/restrained/legcuffed)
			return "legcuffed"

/datum/human_toolbar/proc/blood_loss_state(mob/living/carbon/human/H)
	if(!H.vessel || !H.species?.blood_volume || (H.species.flags & NO_BLOOD))
		return null
	var/volume = H.get_blood_volume()
	if(volume <= BLOOD_VOLUME_SURVIVE)
		return "critical"
	if(volume < BLOOD_VOLUME_SAFE)
		return "low"
	return "normal"

/datum/human_toolbar/proc/prepared_maneuver_data(mob/living/carbon/human/H)
	var/singleton/maneuver/maneuver = H.prepared_maneuver
	if(!maneuver)
		return null
	var/icon_name = "compass"
	if(istype(maneuver, /singleton/maneuver/leap))
		icon_name = "angles-up"
	else if(istype(maneuver, /singleton/maneuver/kick))
		icon_name = "boot"
	return list("name" = capitalize(maneuver.name), "icon" = icon_name)

/datum/human_toolbar/proc/update_blood_loss(mob/living/carbon/human/H)
	if(!active || !hud.hud_shown || ui_status(H) == UI_CLOSE)
		return
	var/state = blood_loss_state(H)
	if(state == last_blood_loss)
		return
	var/datum/tgui/ui = SStgui.get_open_ui(H, src)
	if(!ui?.initialized || ui.closing)
		return
	last_blood_loss = state
	ui.send_update(list("bloodLoss" = state))

/datum/human_toolbar/proc/status_data(mob/living/carbon/human/H)
	var/list/statuses = list()
	for(var/key in H.hud_status_messages)
		statuses += list(list("id" = key, "ref" = key, "description" = html_decode(strip_html_properly(H.hud_status_messages[key]))))
	for(var/key in H.alerts)
		var/atom/movable/screen/alert/alert = H.alerts[key]
		var/id = status_alert_id(alert)
		if(id)
			statuses += list(list("id" = id, "ref" = REF(alert), "description" = alert.desc))
	return statuses

/datum/human_toolbar/proc/update_statuses(mob/living/carbon/human/H)
	if(!active || !hud.hud_shown || ui_status(H) == UI_CLOSE)
		return
	var/datum/tgui/ui = SStgui.get_open_ui(H, src)
	if(!ui?.initialized || ui.closing)
		return
	var/list/statuses = status_data(H)
	var/snapshot = json_encode(statuses)
	if(snapshot == last_status_snapshot)
		return
	last_status_snapshot = snapshot
	ui.send_update(list("statuses" = statuses))
	status_overlay?.refresh(H)

/mob/living/carbon/human/proc/sidebar_storage_targets()
	var/list/targets = list()
	var/obj/item/organ/internal/machine/internal_storage/hatch = internal_organs_by_name[BP_INTERNAL_STORAGE]
	if(istype(hatch) && hatch.owner == src && !QDELETED(hatch.storage))
		targets[hatch] = "Chassis"
	for(var/key in species.hud.gear)
		var/list/gear = species.hud.gear[key]
		if(gear["slot"] in list(slot_l_ear_str, slot_r_ear_str))
			continue
		var/label = capitalize(gear["name"])
		var/obj/item/worn = get_equipped_item(gear["slot"])
		if(QDELETED(worn) || worn.loc != src)
			continue
		for(var/obj/item/target as anything in worn.equipment_storage_targets())
			targets[target] = label
	return targets

/// Quick Storage and Equipment share the same attached and internal storage.
/obj/item/proc/equipment_storage_targets()
	if(istype(src, /obj/item/storage) || istype(src, /obj/item/clothing/accessory/holster))
		return list(src)
	var/list/targets = list()
	for(var/obj/item/storage/internal/pocket in contents)
		if(!QDELETED(pocket) && pocket.master_item == src)
			targets += pocket
	for(var/obj/item/clothing/accessory/accessory in contents)
		if(QDELETED(accessory) || accessory.has_suit != src)
			continue
		if(istype(accessory, /obj/item/clothing/accessory/holster))
			targets += accessory
		else if(istype(accessory, /obj/item/clothing/accessory/storage))
			var/obj/item/clothing/accessory/storage/webbing = accessory
			if(!QDELETED(webbing.hold) && webbing.hold.loc == webbing)
				targets += webbing.hold
	return targets

/// Open the garment's pockets and attached storage as separate windows.
/// Each container still checks its own access and reuses its existing UI.
/obj/item/proc/open_equipment_storage(mob/living/carbon/human/user)
	for(var/obj/item/target as anything in equipment_storage_targets())
		if(QDELETED(target) || loc != user)
			continue
		if(istype(target, /obj/item/storage))
			var/obj/item/storage/container = target
			if(container.storage_ui_accessible(user) && user.shared_ui_interaction(container) == UI_INTERACTIVE)
				container.open(user)
		else if(istype(target, /obj/item/clothing/accessory/holster))
			var/obj/item/clothing/accessory/holster/holster = target
			holster.ui_interact(user)

/mob/living/carbon/human/proc/sidebar_storage_data()
	var/list/targets = sidebar_storage_targets()
	var/list/entries = list()
	var/obj/item/held = get_active_hand()
	for(var/obj/item/target as anything in targets)
		var/obj/item/display = target
		if(istype(target, /obj/item/storage/internal))
			var/obj/item/storage/internal/pocket = target
			display = pocket.master_item
		entries += list(list(
			"ref" = REF(target),
			"name" = display.name,
			"slot" = targets[target],
			"heldRef" = held ? REF(held) : null,
			"commands" = display.loc == src ? display.inventory_commands(src) : null,
			"sprite" = hud_sprite(display, src)
		))
	return entries

// Keep whole-body badges outside the limb sprite so the cutouts don't split them.
/datum/human_toolbar/proc/health_doll_data(atom/movable/screen/doll)
	var/current_appearance = doll.appearance
	if(!islist(health_sprite) || last_health_appearance != current_appearance)
		// Give healthy limbs a muted green floor so darker skin sprites stay
		// visible. Boost the brightest reds to compensate for greyscale shading.
		var/list/limb_colors = list(
			list(
				0.25, 0, 0, 0,
				0, 0.38, 0, 0,
				0, 0, 0.28, 0,
				0, 0, 0, 1,
				0.16, 0.20, 0.175, 0
			),
			"#b29c9f", "#c78b90", "#d7727a",
			list(1.12, 0, 0, 0, 0.25, 0, 0, 0, 0.27),
			list(1.35, 0, 0, 0, 0.17, 0, 0, 0, 0.20),
			list(1.60, 0, 0, 0, 0.12, 0, 0, 0, 0.15)
		)
		var/indicator = doll.icon_state == "health_numb" ? "numb" : null
		for(var/image/overlay as anything in doll.overlays)
			if(overlay.icon == 'icons/hud/mob/screen1_health.dmi' && (overlay.icon_state == "softcrit" || overlay.icon_state == "hardcrit"))
				indicator = overlay.icon_state

		// A blank doll is built from the organs, so the native control's base
		// image and unrelated screen overlays cannot leak into the cutouts.
		var/has_status_sprite = (doll.icon_state in list("health7", "health_numb")) && doll.icon && (doll.icon_state in icon_states(doll.icon))
		var/icon/body = has_status_sprite ? icon(doll.icon, doll.icon_state, SOUTH, 1) : icon('icons/blanks/32x32.dmi', "nothing")
		var/mob/living/carbon/human/H = hud?.mymob
		if(!has_status_sprite && istype(H))
			for(var/layer as anything in H.get_health_doll_overlays())
				// Damage masks are already icons. Organ images wrap a single
				// greyscale limb, while bandages supply a direct icon state.
				if(isicon(layer))
					body.Blend(layer, ICON_OVERLAY)
					continue
				var/image/overlay = layer
				if(overlay.icon == 'icons/hud/mob/screen1_health.dmi')
					continue
				var/icon/part
				if(overlay.icon)
					part = icon(overlay.icon, overlay.icon_state, SOUTH, 1)
				else if(length(overlay.overlays))
					var/image/base = overlay.overlays[1]
					part = icon(base.icon, base.icon_state, SOUTH, 1)
					if(islist(base.color))
						part.MapColors(arglist(base.color))
				if(!part)
					continue
				var/tier = GLOB.flesh_hud_colours.Find(overlay.color)
				var/tint = tier ? limb_colors[tier] : overlay.color
				if(islist(tint))
					part.MapColors(arglist(tint))
				else if(tint)
					part.Blend(tint, ICON_MULTIPLY)
				body.Blend(part, ICON_OVERLAY, 1 + overlay.pixel_x, 1 + overlay.pixel_y)
		health_sprite = list("sprite" = icon2base64html(body, sourceonly = TRUE), "indicator" = indicator)
		last_health_appearance = current_appearance
	return health_sprite

/mob/living/carbon/human/proc/sidebar_hands()
	var/list/rows = list()
	var/list/order = list(BP_L_HAND_UPPER, BP_R_HAND_UPPER, BP_L_HAND, BP_R_HAND)
	if(length(held_item_slots))
		order |= held_item_slots
	for(var/bp in order)
		var/datum/inventory_slot/grip = LAZYACCESS(held_item_slots, bp)
		if(!grip)
			continue
		var/obj/item/item = grip.holding
		// Show the original item without the native grab mask or hand overlay.
		// The grab still owns every interaction, including drag and drop.
		var/obj/item/grab/grab = item
		var/obj/item/target
		if(istype(grab) && isitem(grab.grabbed) && !QDELETED(grab.grabbed))
			target = grab.grabbed
		var/left = get_held_item_slot_side(bp) == BP_L_HAND
		var/active = bp == get_active_held_item_slot()
		rows += list(list(
			"key" = bp,
			"name" = capitalize(grip.display_name || replacetext(parse_zone(bp), "upper ", "")),
			"side" = bp == BP_GROIN ? "tail" : (left ? "left" : "right"),
			"restricted" = !can_fine_manipulate(bp),
			"condition" = hand_condition(bp, left ? "l" : "r"),
			"state" = active ? "hand_active" : "hand",
			"slot" = TRUE,
			"item" = item?.name,
			"itemRef" = item ? REF(item) : null,
			"commands" = item?.inventory_commands(src),
			"grabbedItem" = target?.name,
			"sprite" = hud_sprite(target || item, src)
		))
	return rows

/mob/living/carbon/human/proc/hand_condition(limb, side)
	var/obj/item/organ/external/O = organs_by_name[limb]
	if(!O || O.is_stump())
		return "[side]_hand_removed"
	if(!O.is_usable() || O.is_malfunctioning())
		return "[side]_hand_disabled"
	if(handcuffed)
		return "[side]_hand_hud_handcuffs"

/datum/human_toolbar/proc/press_status(mob/living/carbon/human/H, status_ref)
	if(!istext(status_ref))
		return
	if(status_ref in H.hud_status_messages)
		to_chat(H, H.hud_status_messages[status_ref])
		return
	var/atom/movable/screen/target = locate(status_ref)
	if(istype(target, /atom/movable/screen/alert) && status_alert_id(target))
		for(var/key in H.alerts)
			if(H.alerts[key] == target)
				target.Click(null, "mapwindow.map", "left=1")
				break

/datum/human_toolbar_status
	var/datum/human_toolbar/toolbar
	var/showing = FALSE
	var/light = FALSE
	var/list/bounds
	var/close_timer

/datum/human_toolbar_status/New(datum/human_toolbar/owner)
	..()
	toolbar = owner

/datum/human_toolbar_status/Destroy()
	hold_open()
	SStgui.close_uis(src)
	toolbar = null
	return ..()

/datum/human_toolbar_status/ui_status(mob/user, datum/ui_state/state)
	if(!toolbar?.active || !toolbar.hud?.hud_shown)
		return UI_CLOSE
	return toolbar.ui_status(user, state)

/datum/human_toolbar_status/ui_data(mob/user)
	return list("statuses" = toolbar.status_data(user), "light" = light, "expanded" = showing, "bounds" = bounds)

/datum/human_toolbar_status/proc/show(mob/user, list/params)
	var/rail_width = user.client?.toolbar_width
	if(rail_width < 1 || !length(toolbar.status_data(user)))
		return
	var/left = params["left"]
	var/top = params["top"]
	var/width = params["width"]
	var/height = params["height"]
	if(!isnum(left) || !isnum(top) || !isnum(width) || !isnum(height))
		return
	left = clamp(round(left), 0, rail_width - 1)
	var/offset = 0
	if(user.client.toolbar_right)
		var/list/pos = splittext(winget(user, "mapwindow.hud_toolbar", "pos"), ",")
		offset = text2num(pos[1])
	bounds = list(
		"left" = left + offset,
		"right" = !!offset,
		"top" = clamp(round(top), 0, 128),
		"width" = clamp(round(width), 1, rail_width - left),
		"height" = clamp(round(height), 1, 200)
	)
	hold_open()
	showing = TRUE
	light = !!params["light"]
	var/datum/tgui/ui = SStgui.get_open_ui(user, src)
	if(!ui)
		ui = new /datum/tgui/equipment/toolbar_status(user, src, "HumanToolbarStatus", "Status")
		ui.set_autoupdate(FALSE)
		if(!ui.open())
			qdel(ui)
			showing = FALSE
	else if(ui.initialized)
		refresh(user)

/datum/human_toolbar_status/proc/refresh(mob/user)
	var/datum/tgui/ui = SStgui.get_open_ui(user, src)
	if(!showing || !ui?.initialized || !user.client)
		return
	var/list/data = ui_data(user)
	if(!length(data["statuses"]))
		showing = FALSE
		hold_open()
		data["expanded"] = FALSE
	ui.send_update(data)

/datum/human_toolbar_status/proc/hold_open()
	if(close_timer)
		deltimer(close_timer)
		close_timer = null

/datum/human_toolbar_status/proc/leave(mob/user)
	hold_open()
	if(showing)
		close_timer = addtimer(CALLBACK(src, PROC_REF(hide), user), 0.35 SECONDS, TIMER_STOPPABLE)

/datum/human_toolbar_status/proc/hide(mob/user)
	hold_open()
	showing = FALSE
	var/datum/tgui/ui = SStgui.get_open_ui(user, src)
	if(ui?.initialized)
		ui.send_update(ui_data(user))

/datum/human_toolbar_status/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || ui_status(usr) == UI_CLOSE)
		return
	switch(action)
		if("mounted")
			refresh(usr)
		if("hold")
			hold_open()
		if("leave")
			leave(usr)
		if("dismiss")
			hide(usr)
		if("pressStatus")
			if(showing)
				toolbar.press_status(usr, params["ref"])

/datum/human_toolbar/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(..() || usr != hud?.mymob || usr.hud_used != hud)
		return
	if(action == "menuOpacity")
		var/menu = params["menu"]
		var/opacity = params["opacity"]
		if(!(menu in list("EquipmentMenu", "ItemStorage")) || !isnum(opacity))
			return
		var/window_alpha = round(clamp(opacity, 20, 100) * 255 / 100, 1)
		for(var/datum/tgui/inventory as anything in usr.tgui_open_uis)
			if(inventory.interface == menu && !inventory.closing && inventory.window?.is_ready())
				winset(usr.client, inventory.window.id, "alpha=[window_alpha]")
		return
	if(action == "dockSide")
		usr.client.set_toolbar_side(src, !!params["right"])
		return TRUE
	if(action == "mounted")
		mounted = TRUE
		set_active(hud.hud_shown)
		usr.client.preload_inventory_windows(usr)
		return TRUE
	if(!active || !hud.hud_shown)
		return
	if(action == "cockpit")
		return usr.piloted_mech()?.cockpit_action(usr, params)
	if(action == "drop")
		usr.client.drop_item()
		return TRUE
	if(action == "lookDown")
		var/mob/living/carbon/human/H = usr
		H.lookdown()
		return TRUE
	if(action == "checkBloodLoss")
		var/mob/living/carbon/human/H = usr
		switch(blood_loss_state(H))
			if("normal")
				to_chat(H, SPAN_NOTICE("Your blood level feels normal."))
			if("low")
				to_chat(H, SPAN_WARNING("Your blood level is low."))
			if("critical")
				to_chat(H, SPAN_HIGHDANGER("Your blood level is critically low."))
		return TRUE
	if(action == "showStatuses")
		if(!status_overlay)
			status_overlay = new(src)
		status_overlay.show(usr, params)
		return
	if(action == "leaveStatuses")
		status_overlay?.leave(usr)
		return
	if(action == "dismissStatuses")
		status_overlay?.hide(usr)
		return
	if(action == "useItemAction")
		var/mob/living/carbon/human/H = usr
		var/datum/action/item_action = locate(params["ref"]) in H.actions
		if(QDELETED(item_action) || item_action.owner != H || !item_action.is_item_action() || QDELETED(item_action.target))
			return TRUE
		if(!item_action.CheckRemoval(H) && item_action.IsAvailable())
			item_action.press()
		return TRUE
	if(action == "usePower" || action == "movePower")
		var/mob/living/carbon/human/H = usr
		var/list/buttons = power_buttons(H)
		var/atom/movable/screen/button = locate(params["ref"]) in buttons
		if(!button || QDELETED(button))
			return TRUE
		if(action == "usePower")
			button.Click(null, "mapwindow.map", params["shift"] ? "left=1;shift=1" : "left=1")
		else if(istype(button, /atom/movable/screen/ability))
			var/atom/movable/screen/ability/target = locate(params["target"]) in buttons
			if(istype(target) && !QDELETED(target))
				var/atom/movable/screen/ability/source = button
				source.swap_with(target)
		return TRUE
	if(action == "openPsionicShop")
		var/mob/living/carbon/human/H = usr
		H.psi?.ui?.Click(null, "mapwindow.map", "left=1")
		return TRUE
	if(action == "vampireControl")
		var/mob/living/carbon/human/H = usr
		var/datum/vampire/vampire = power_vampire(H)
		switch(params["control"])
			if("blood")
				vampire?.blood_hud?.Click(null, "mapwindow.map", "left=1")
			if("frenzy")
				vampire?.frenzy_hud?.Click(null, "mapwindow.map", "left=1")
			if("drain")
				if(vampire)
					H.vampire_drain_blood()
		return TRUE
	if(action == "pressStatus")
		press_status(usr, params["ref"])
		return TRUE
	if(action == "togglePullPunches")
		var/mob/living/carbon/human/H = usr
		return H.toggle_pulling_punches()
	if(action == "morale")
		var/mob/living/carbon/human/H = usr
		var/datum/component/morale/morale = H.GetComponent(MORALE_COMPONENT)
		morale?.describe_morale(H)
		return TRUE
	if(action == "resist")
		var/mob/living/carbon/human/H = usr
		H.resist()
		return TRUE
	if(action == "prepareManeuver")
		var/mob/living/carbon/human/H = usr
		H.prepare_maneuver()
		return TRUE
	if(action == "toggleEyes")
		var/mob/living/carbon/human/H = usr
		var/obj/item/organ/internal/eyes/eyes = H.get_eyes()
		return eyes?.toggle_eyes_for(H)
	if(action == "itemCommand")
		var/mob/living/carbon/human/H = usr
		if(params["slot"])
			return hud.ui_act(action, params, ui, state)
		if(istext(params["key"]) && LAZYACCESS(H.held_item_slots, params["key"]))
			var/obj/item/held = H.get_equipped_item(params["key"])
			if(held && REF(held) == params["itemRef"])
				held.run_inventory_command(H, params["command"])
		else if(istext(params["ref"]))
			var/list/targets = H.sidebar_storage_targets()
			var/obj/item/display = locate(params["ref"]) in targets
			if(!istype(display) || !(display in targets))
				return
			if(istype(display, /obj/item/storage/internal))
				var/obj/item/storage/internal/pocket = display
				display = pocket.master_item
			display?.run_inventory_command(H, params["command"])
		return TRUE
	if(action == "pocket")
		return hud.ui_act(action, params, ui, state)
	if(action == "gunAction")
		var/obj/item/gun/gun = usr.get_active_hand()
		if(!istype(gun) || QDELETED(gun) || REF(gun) != params["gunRef"])
			return TRUE
		for(var/atom/movable/screen/gun_action/button in hud.gun_actions)
			if(button.master == gun && button.action_type == params["key"])
				button.Click(null, "mapwindow.map", "left=1")
				break
		return TRUE
	if(action == "openStorage")
		var/mob/living/carbon/human/H = usr
		var/obj/item/held = H.get_active_hand()
		if(params["heldRef"] != (held ? REF(held) : null))
			return TRUE
		var/list/targets = H.sidebar_storage_targets()
		var/obj/item/target = locate(params["ref"]) in targets
		if(istype(target, /obj/item/organ/internal/machine/internal_storage))
			for(var/datum/action/access as anything in H.actions)
				if(access.target == target && access.owner == H && access.is_item_action() && !access.CheckRemoval(H) && access.IsAvailable())
					if(held && !params["openOnly"])
						var/obj/item/organ/internal/machine/internal_storage/hatch = target
						hatch.access_storage(H, held)
					else
						access.press()
					break
		else if(istype(target, /obj/item/storage))
			var/obj/item/storage/container = target
			if(held && !params["openOnly"])
				if(container.storage_ui_accessible(H) && H.shared_ui_interaction(container) == UI_INTERACTIVE)
					container.store_from_hand(H, held)
			else
				var/obj/item/owner = container
				if(istype(container, /obj/item/storage/internal))
					var/obj/item/storage/internal/pocket = container
					owner = pocket.master_item
					if(istype(owner, /obj/item/clothing/accessory/storage))
						var/obj/item/clothing/accessory/storage/webbing = owner
						owner = webbing.has_suit || webbing
				owner?.open_equipment_storage(H)
		else if(istype(target, /obj/item/clothing/accessory/holster))
			var/obj/item/clothing/accessory/holster/holster = target
			if(held && !params["openOnly"])
				if(!holster.holstered && H.canClick() && !(held.item_flags & ITEM_FLAG_NO_MOVE) && H.canUnEquip(held) && !holster.use_check_and_message(H, USE_ALLOW_NON_ADJACENT))
					holster.holster(held, H)
			else
				holster.ui_interact(H)
		return TRUE
	if(!(action in list("press", "drag")))
		return
	var/mob/living/carbon/human/user = usr
	var/key = params["key"]
	if(!istext(key))
		return
	var/datum/hud_data/layout = user.species.hud
	if(action == "press")
		switch(key)
			if("equipment")
				if(length(layout.gear))
					user.open_equipment_menu()
				return TRUE
			if(I_HELP, I_DISARM, I_GRAB, I_HURT)
				if(layout.has_a_intent)
					user.a_intent_change(key)
				return TRUE
			if("mov_intent")
				if(layout.has_m_intent)
					user.change_movement_intent(params["alt"], params["button"] == "middle")
				return TRUE
			if("internal")
				if(layout.has_internals)
					user.toggle_own_internals()
				return TRUE
			if("up hint")
				if(layout.has_up_hint)
					user.check_above(params)
				return TRUE
		if(key in hud.vital_states)
			user.describe_vital(key)
			return TRUE
	var/atom/movable/screen/button = controls[key]
	var/is_grip = !!LAZYACCESS(user.held_item_slots, key)
	if(!is_grip && (!button || (button != user.zone_sel && button != user.healths && !(button in user.client.screen))))
		return
	var/obj/item/item
	if(is_grip)
		item = user.get_equipped_item(key)
		if(params["itemRef"] != (item ? REF(item) : null))
			return TRUE
	var/list/modifiers = list("icon-x" = clamp(round(text2num(params["x"])), 1, 32), "icon-y" = clamp(round(text2num(params["y"])), 1, 32))
	for(var/modifier in list("shift", "ctrl", "alt"))
		if(params[modifier])
			modifiers[modifier] = 1
	var/click_button = params["button"] == "middle" ? "middle" : "left"
	modifiers[click_button] = 1
	modifiers["button"] = click_button
	var/click_params = list2params(modifiers)
	if(action == "drag")
		var/destination = params["target"]
		if(!item || !istext(destination))
			return
		if(destination == "equipment" && length(layout.gear))
			item.MouseDrop(user, null, null, "mapwindow.map", "mapwindow.map", click_params)
		else if(LAZYACCESS(user.held_item_slots, destination))
			var/obj/item/other = user.get_equipped_item(destination)
			if(params["targetRef"] != (other ? REF(other) : null))
				return TRUE
			// Legacy MouseDrop handlers identify an empty destination by its slot_id.
			var/atom/movable/screen/inventory/hand/drop_target
			if(!other)
				drop_target = new
				drop_target.slot_id = destination
				drop_target.hud = hud
			item.MouseDrop(other || drop_target, null, null, "mapwindow.map", "mapwindow.map", click_params)
			QDEL_NULL(drop_target)
	else if(item && params["itemClick"])
		item.Click(null, "mapwindow.map", click_params)
	else if(is_grip)
		user.press_hand_slot(key, modifiers)
	else
		button.Click(null, "mapwindow.map", click_params)
	return TRUE
