#define AB_ITEM 1
#define AB_SPELL 2
#define AB_INNATE 3
#define AB_GENERIC 4
#define AB_ITEM_USE_ICON 5
#define AB_CALL_SELF 6

#define AB_CHECK_RESTRAINED 1
#define AB_CHECK_STUNNED 2
#define AB_CHECK_LYING 4
#define AB_CHECK_ALIVE 8
#define AB_CHECK_INSIDE 16

///Eye action targets the parent datum.
#define PARENT_TARGET		0
///Eye action targets the eye mob itself.
#define EYE_TARGET			1
///Eye action targets the eye component.
#define COMPONENT_TARGET	2

/datum/action
	var/name = "Generic Action"
	var/action_type = AB_ITEM
	var/procname = null
	var/atom/movable/target = null
	var/check_flags = 0
	var/processing = 0
	var/active = 0
	var/atom/movable/screen/movable/action_button/button = null
	var/button_icon = 'icons/hud/action_buttons/actions.dmi'
	var/button_icon_state = "default"
	var/button_icon_color
	var/background_icon
	var/background_icon_state = "bg_default"
	var/mob/living/owner

/datum/action/New(var/Target)
	target = Target

/datum/action/Destroy()
	if(owner)
		Remove(owner)
	target = null
	return ..()

/datum/action/proc/SetTarget(var/atom/Target)
	target = Target

/datum/action/proc/Grant(mob/living/T)
	if(owner)
		if(owner == T)
			return
		Remove(owner)
	owner = T
	//This shit is because our actions are different than TG ones, remove it when we update the action datum
	if(istype(T))
		owner.actions.Add(src)
		owner.update_action_buttons()
	return

/datum/action/proc/Remove(mob/living/T)
	//This shit is because our actions are different than TG ones, remove it when we update the action datum
	if(!istype(T))
		return

	if(button)
		if(T.client)
			T.client.screen -= button
		QDEL_NULL(button)
	T.actions.Remove(src)
	T.update_action_buttons()
	owner = null
	return

/datum/action/proc/Trigger()
	if(!Checks())
		return
	switch(action_type)
		if(AB_ITEM, AB_ITEM_USE_ICON)
			if(target)
				var/obj/item/item = target
				item.ui_action_click()
		//if(AB_SPELL)
		//	if(target)
		//		var/obj/effect/proc_holder/spell = target
		//		spell.Click()
		if(AB_INNATE)
			if(!active)
				Activate()
			else
				Deactivate()
		if(AB_GENERIC)
			if(target && procname)
				call(target,procname)(usr)
		if(AB_CALL_SELF)
			if (procname)
				call(src, procname)()
	return

/datum/action/proc/Activate()
	return

/datum/action/proc/Deactivate()
	return

/datum/action/proc/Process()
	return

/datum/action/proc/CheckRemoval(mob/living/user) // 1 if action is no longer valid for this mob and should be removed
	return 0

/datum/action/proc/IsAvailable()
	return Checks()

/// Remaining recharge time in deciseconds, for actions that display a countdown.
/datum/action/proc/get_recharge_remaining()
	return 0

/// Remaining duration of an active effect displayed on the action button.
/datum/action/proc/get_active_effect_remaining()
	return 0

/// Remaining time before an available action can be used without an early-use penalty.
/datum/action/proc/get_safe_activation_remaining()
	return 0

/// Short HUD label for an action that requires a refill or another recovery step.
/datum/action/proc/get_unavailable_label()
	return null

/// Shared by native action buttons and the sidebar, which has no screen object.
/datum/action/proc/get_button_status()
	var/unavailable_label = get_unavailable_label()
	if(unavailable_label)
		return list("label" = unavailable_label, "color" = "#FF8383", "dim" = TRUE)
	var/active_remaining = get_active_effect_remaining()
	var/recharge_remaining = active_remaining ? 0 : get_recharge_remaining()
	var/timer_remaining = active_remaining || recharge_remaining || get_safe_activation_remaining()
	if(!timer_remaining)
		return
	var/seconds_left = CEILING(timer_remaining / (1 SECOND), 1)
	var/status_color = active_remaining ? "#8DEEFF" : (recharge_remaining ? "#FFDA87" : "#A6FF91")
	return list(
		"label" = "[round(seconds_left / 60)]:[add_zero(num2text(seconds_left % 60), 2)]",
		"color" = status_color,
		"dim" = !!recharge_remaining,
		"refresh" = timer_remaining - ((seconds_left - 1) SECONDS)
	)

/datum/action/proc/Checks()// returns 1 if all checks pass
	if(!owner)
		return 0
	if(isitem(target) && !owner.can_use_held_item(target))
		return 0
	if(check_flags & AB_CHECK_RESTRAINED)
		if(owner.restrained())
			return 0
	if(check_flags & AB_CHECK_STUNNED)
		if(owner.stunned)
			return 0
	if(check_flags & AB_CHECK_LYING)
		if(owner.lying)
			return 0
	if(check_flags & AB_CHECK_ALIVE)
		if(owner.stat)
			return 0
	if(check_flags & AB_CHECK_INSIDE)
		if(!(target in owner))
			return 0
	return 1

/datum/action/proc/UpdateName()
	return name

/datum/action/proc/is_item_action()
	return isitem(target)

/datum/action/proc/item_action_sprite(mob/viewer)
	if(action_type == AB_ITEM)
		return hud_sprite(target, viewer)
	if(!button_icon || !button_icon_state)
		return
	var/static/list/sprite_cache = list()
	var/key = "[button_icon]:[button_icon_state]"
	if(!sprite_cache[key])
		var/icon/sprite = icon(button_icon, button_icon_state, SOUTH, 1)
		sprite_cache[key] = icon2base64html(sprite, sourceonly = TRUE)
	return sprite_cache[key]

/datum/action/proc/press()
	if(usr.next_move >= world.time)
		return
	Trigger()
	return TRUE

/atom/movable/screen/movable/action_button
	var/datum/action/owner
	var/recharge_refresh_timer
	screen_loc = "WEST,NORTH"

/atom/movable/screen/movable/action_button/Destroy(force)
	owner = null
	. = ..()

/atom/movable/screen/movable/action_button/Click(location,control,params)
	var/list/modifiers = params2list(params)
	if(modifiers["shift"])
		moved = 0
		return 1
	return owner.press()

/atom/movable/screen/movable/action_button/update_icon()
	if(!owner)
		return
	icon = owner.background_icon || owner.button_icon
	icon_state = owner.background_icon_state

	var/list/status = owner.get_button_status()
	if(maptext)
		maptext = null
	ClearOverlays()
	var/image/img
	if(owner.action_type == AB_ITEM && owner.target)
		var/obj/item/I = owner.target
		img = image(I.icon, src , I.icon_state)
	else if(owner.button_icon && owner.button_icon_state)
		img = image(owner.button_icon,src,owner.button_icon_state)
	img.pixel_x = 0
	img.pixel_y = 0
	if(owner.button_icon_color)
		img.color = owner.button_icon_color
	if(status?["dim"])
		img.alpha = 85
	if(status?["refresh"])
		if(!recharge_refresh_timer)
			recharge_refresh_timer = addtimer(CALLBACK(src, PROC_REF(refresh_recharge_countdown)), status["refresh"], TIMER_STOPPABLE)
	else if(recharge_refresh_timer)
		deltimer(recharge_refresh_timer)
		recharge_refresh_timer = null
	AddOverlays(img)
	if(status)
		var/status_label = status["label"]
		var/status_color = status["color"]
		var/image/status_overlay = image(null)
		status_overlay.layer = HUD_ABOVE_ITEM_LAYER
		status_overlay.maptext = "<div class='maptext center' style='color: [status_color];'>[status_label]</div>"
		AddOverlays(status_overlay)

	if(!status && !owner.IsAvailable())
		color = rgb(128,0,0,128)
	else
		color = rgb(255,255,255,255)

/atom/movable/screen/movable/action_button/proc/refresh_recharge_countdown()
	recharge_refresh_timer = null
	update_icon()

//Hide/Show Action Buttons ... Button
/atom/movable/screen/movable/action_button/hide_toggle
	name = "Hide Buttons"
	icon = 'icons/hud/action_buttons/actions.dmi'
	icon_state = "bg_default"
	var/hidden = 0

/atom/movable/screen/movable/action_button/hide_toggle/Click()
	usr.hud_used.action_buttons_hidden = !usr.hud_used.action_buttons_hidden

	hidden = usr.hud_used.action_buttons_hidden
	if(hidden)
		name = "Show Buttons"
	else
		name = "Hide Buttons"
	update_icon()
	usr.update_action_buttons()


/atom/movable/screen/movable/action_button/hide_toggle/proc/InitialiseIcon(var/mob/living/user)
	if(isalien(user))
		icon_state = "bg_alien"
	else
		icon_state = "bg_default"
	update_icon()
	return

/atom/movable/screen/movable/action_button/hide_toggle/update_icon()
	ClearOverlays()
	AddOverlays(hidden ? "show" : "hide")

//This is the proc used to update all the action buttons. Properly defined in /mob/living/
/mob/proc/update_action_buttons()
	return

#define AB_WEST_OFFSET 4
#define AB_NORTH_OFFSET 26
#define AB_MAX_COLUMNS 10

/datum/hud/proc/ButtonNumberToScreenCoords(var/number) // TODO : Make this zero-indexed for readabilty
	var/row = round((number-1)/AB_MAX_COLUMNS)
	var/col = ((number - 1)%(AB_MAX_COLUMNS)) + 1
	var/coord_col = "+[col-1]"
	var/coord_col_offset = AB_WEST_OFFSET+2*col
	var/coord_row = "[-1 - row]"
	var/coord_row_offset = AB_NORTH_OFFSET
	return "WEST[coord_col]:[coord_col_offset],NORTH[coord_row]:[coord_row_offset]"

/datum/hud/proc/SetButtonCoords(var/atom/movable/screen/button,var/number)
	var/row = round((number-1)/AB_MAX_COLUMNS)
	var/col = ((number - 1)%(AB_MAX_COLUMNS)) + 1
	var/x_offset = 32*(col-1) + AB_WEST_OFFSET + 2*col
	var/y_offset = -32*(row+1) + AB_NORTH_OFFSET

	var/matrix/M = matrix()
	M.Translate(x_offset,y_offset)
	button.transform = M

//Presets for item actions
/datum/action/item_action
	check_flags = AB_CHECK_RESTRAINED|AB_CHECK_STUNNED|AB_CHECK_LYING|AB_CHECK_ALIVE|AB_CHECK_INSIDE

/datum/action/item_action/CheckRemoval(mob/living/user)
	return !(target in user)

/datum/action/item_action/hands_free
	check_flags = AB_CHECK_ALIVE|AB_CHECK_INSIDE

/datum/action/item_action/hands_free/activate
	name = "Activate"

/datum/action/item_action/hands_free/activate/implant
	action_type = AB_ITEM_USE_ICON
	button_icon = 'icons/hud/action_buttons/implants.dmi'
	button_icon_state = "default"

/datum/action/item_action/hands_free/activate/implant/adrenaline
	button_icon_state = "adrenal"

/datum/action/item_action/hands_free/activate/implant/chemical
	button_icon_state = "reagents"

/datum/action/item_action/hands_free/activate/implant/compressed
	button_icon_state = "storage"

/datum/action/item_action/hands_free/activate/implant/emp
	button_icon_state = "emp"

/datum/action/item_action/hands_free/activate/implant/explosive
	button_icon_state = "explosive"

/datum/action/item_action/hands_free/activate/implant/freedom
	button_icon_state = "freedom"

/datum/action/item_action/organ
	action_type = AB_ITEM_USE_ICON
	button_icon = 'icons/hud/action_buttons/organs.dmi'

/datum/action/item_action/organ/SetTarget(var/atom/Target)
	. = ..()
	var/obj/item/organ/O = target
	if(istype(O))
		O.refresh_action_button()

/datum/action/item_action/organ/phoronic
	button_icon = 'icons/obj/organs/phoronic_augments.dmi'
	background_icon = 'icons/hud/action_buttons/organs.dmi'
	check_flags = AB_CHECK_STUNNED | AB_CHECK_ALIVE | AB_CHECK_INSIDE

/datum/action/item_action/organ/phoronic/get_recharge_remaining()
	var/obj/item/organ/internal/augment/phoronic/augment = target
	return max(0, augment?.independent_recharge_until - world.time)

/datum/action/item_action/organ/phoronic/get_active_effect_remaining()
	var/obj/item/organ/internal/augment/phoronic/augment = target
	return augment?.get_active_effect_remaining()

/datum/action/item_action/organ/phoronic/get_safe_activation_remaining()
	var/obj/item/organ/internal/augment/phoronic/augment = target
	return augment?.get_safe_activation_remaining()

/datum/action/item_action/organ/phoronic/get_unavailable_label()
	var/obj/item/organ/internal/augment/phoronic/augment = target
	return augment?.get_action_unavailable_label()

/datum/action/item_action/organ/internal_diagnostics
	check_flags = AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE

// Internal controls do not require free hands or an upright posture.
/datum/action/item_action/organ/internal_control
	check_flags = AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE

/datum/action/item_action/organ/internal_control/Checks()
	if(!..())
		return FALSE
	return !owner.incapacitated(INCAPACITATION_KNOCKOUT|INCAPACITATION_STUNNED)

/datum/action/item_action/organ/internal_control/vision_enhancement
	check_flags = AB_CHECK_LYING|AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE

// Physical organ actions still require free hands, but can be used while prone.
/datum/action/item_action/organ/prone_allowed
	check_flags = AB_CHECK_RESTRAINED|AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE

/datum/action/item_action/organ/prone_allowed/Checks()
	if(!..())
		return FALSE
	return !owner.incapacitated(INCAPACITATION_KNOCKOUT|INCAPACITATION_STUNNED)

/datum/action/item_action/organ/night_eyes
	check_flags = AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE
	button_icon_state = "night_eyes"

/datum/action/item_action/organ/night_eyes/Trigger()
	if(!Checks())
		return
	var/obj/item/organ/internal/eyes/night/target_eyes = target
	target_eyes.night_vision()

/datum/action/item_action/organ/extended_eyes
	check_flags = AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE
	button_icon_state = "night_eyes"

/datum/action/item_action/organ/extended_eyes/Trigger()
	if(!Checks())
		return
	var/obj/item/organ/internal/eyes/night/target_eyes = target
	target_eyes.extended_vision()

/datum/action/item_action/organ/night_eyes/rev
	check_flags = AB_CHECK_ALIVE|AB_CHECK_INSIDE
	button_icon_state = "rev_eyes"

/datum/action/item_action/integrated_circuit
	check_flags = AB_CHECK_RESTRAINED|AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE

/datum/action/item_action/integrated_circuit/Trigger()
	if(!Checks())
		return
	var/obj/item/clothing/target_clothing = target
	var/obj/item/integrated_circuit/built_in/action_button/action_circuit = target_clothing.get_action_circuit()
	if(!istype(action_circuit))
		return
	to_chat(usr, SPAN_NOTICE("You press the button on the exterior of \the [target_clothing]."))
	action_circuit.activate_pin(1)

/datum/action/item_action/watch
	check_flags = AB_CHECK_RESTRAINED|AB_CHECK_STUNNED|AB_CHECK_ALIVE|AB_CHECK_INSIDE

/datum/action/item_action/watch/Trigger()
	if(!Checks())
		return
	var/obj/item/clothing/wrists/watch/target_clothing = target
	target_clothing.checktime(usr)

/datum/action/cancel_camera_view
	name = "Cancel Camera View"
	button_icon_state = "cancel"

/datum/action/cancel_camera_view/Trigger()
	if(!Checks())
		return
	owner.cancel_remote_view()

/datum/action/cancel_camera_view/CheckRemoval(mob/living/user)
	return !user || !user.is_viewing_remote_view()

/datum/action/eye
	action_type = AB_GENERIC
	check_flags = AB_CHECK_LYING|AB_CHECK_STUNNED
	///The type of /mob/abstract/eye used by the action.
	var/eye_type = /mob/abstract/eye
	///The relevant owner of the proc to be called by the eye action.
	var/target_type = PARENT_TARGET

/datum/action/eye/New(var/datum/component/eye/eye_component)
	if(!istype(eye_component))
		crash_with("Attempted to generate eye action [src], but no eye component was provided!")
	switch(target_type)
		if(PARENT_TARGET)
			return ..(eye_component.parent)
		if(EYE_TARGET)
			return ..(eye_component.component_eye)
		if(COMPONENT_TARGET)
			return ..(eye_component)
		else
			crash_with("Attempted to generate eye action [src] but an improper target_type ([target_type]) was defined.")

/datum/action/eye/CheckRemoval(mob/living/user)
	if(!user.eyeobj || !istype(user.eyeobj, eye_type))
		return TRUE

#undef AB_WEST_OFFSET
#undef AB_NORTH_OFFSET
#undef AB_MAX_COLUMNS

#undef AB_ITEM
#undef AB_SPELL
#undef AB_INNATE
#undef AB_GENERIC
#undef AB_ITEM_USE_ICON
#undef AB_CALL_SELF

#undef AB_CHECK_RESTRAINED
#undef AB_CHECK_STUNNED
#undef AB_CHECK_LYING
#undef AB_CHECK_ALIVE
#undef AB_CHECK_INSIDE
