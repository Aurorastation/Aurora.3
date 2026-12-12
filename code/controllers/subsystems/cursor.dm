/// Cursor themes keyed by the IDs stored in player preferences. Omitted icons use the theme's default cursor.
GLOBAL_LIST_INIT(cursor_themes, list(
	"byond" = list(
		"name" = "Default",
		"throw" = 'icons/hud/cursor/throw_mode.dmi',
	),
	"aurora" = list(
		"name" = "Chainlink",
		"default" = 'icons/hud/cursor/default.dmi',
		"click" = 'icons/hud/cursor/click.dmi',
		"drag" = 'icons/hud/cursor/drag.dmi',
		"examine" = 'icons/hud/cursor/examine.dmi',
		"crosshair" = 'icons/hud/cursor/crosshair.dmi',
		"throw" = 'icons/hud/cursor/throw.dmi',
	),
))

/// Owns client cursor selection. State changes are delivered as signals, never polled.
SUBSYSTEM_DEF(cursor)
	name = "Cursor States"
	flags = SS_NO_INIT | SS_NO_FIRE

/datum/controller/subsystem/cursor/Recover()
	for(var/client/player in GLOB.clients)
		SScursor.unregister_client(player)
		register_client(player)

/// Called before the first LateLogin, including the external authentication path.
/datum/controller/subsystem/cursor/proc/register_client(client/player)
	RegisterSignal(player, COMSIG_CLIENT_CURSOR_UPDATE, PROC_REF(on_cursor_update))
	RegisterSignal(player, COMSIG_CLIENT_MOUSEDOWN, PROC_REF(on_mouse_down))
	RegisterSignal(player, COMSIG_CLIENT_MOUSEUP, PROC_REF(on_mouse_up))
	RegisterSignal(player, COMSIG_CLIENT_CURSOR_SHIFT, PROC_REF(on_shift))
	RegisterSignal(player, COMSIG_CLIENT_CURSOR_DRAG, PROC_REF(on_drag))
	update_cursor(player)

/datum/controller/subsystem/cursor/proc/unregister_client(client/player)
	UnregisterSignal(player, list(COMSIG_CLIENT_CURSOR_UPDATE, COMSIG_CLIENT_MOUSEDOWN, COMSIG_CLIENT_MOUSEUP, COMSIG_CLIENT_CURSOR_SHIFT, COMSIG_CLIENT_CURSOR_DRAG))

/datum/controller/subsystem/cursor/proc/on_cursor_update(client/source)
	SIGNAL_HANDLER
	update_cursor(source)

/datum/controller/subsystem/cursor/proc/on_mouse_down(client/source)
	SIGNAL_HANDLER
	source.cursor_mouse_held = TRUE
	update_cursor(source)

/datum/controller/subsystem/cursor/proc/on_mouse_up(client/source)
	SIGNAL_HANDLER
	source.cursor_mouse_held = FALSE
	source.cursor_dragging = FALSE
	update_cursor(source)

/datum/controller/subsystem/cursor/proc/on_drag(client/source, dragging)
	SIGNAL_HANDLER
	source.cursor_dragging = dragging
	if(!dragging)
		source.cursor_mouse_held = FALSE
	update_cursor(source)

/datum/controller/subsystem/cursor/proc/on_shift(client/source, held)
	SIGNAL_HANDLER
	source.cursor_shift_held = held
	update_cursor(source)

/datum/controller/subsystem/cursor/proc/get_theme(client/player)
	return GLOB.cursor_themes[player.prefs?.cursor_theme] || GLOB.cursor_themes["byond"]

/// Apply the selected theme and only forward lobby right-clicks for themes with a pressed cursor.
/datum/controller/subsystem/cursor/proc/apply_theme(client/player)
	var/list/theme = get_theme(player)
	winset(player, "mapwindow.map", "right-click=[isnewplayer(player.mob) && theme["click"] ? "true" : "false"]")
	update_cursor(player)

/// Use the highest-priority state supported by the selected theme.
/datum/controller/subsystem/cursor/proc/get_cursor_icon(client/player)
	var/list/theme = get_theme(player)
	if(player.cursor_shift_held && theme["examine"])
		return theme["examine"]
	if(player.cursor_dragging && theme["drag"])
		return theme["drag"]
	var/mob/user = player.mob
	if(theme["crosshair"] && user && !user.in_throw_mode && istype(user.get_active_hand(), /obj/item/gun))
		return theme["crosshair"]
	if(player.cursor_mouse_held && theme["click"])
		return theme["click"]
	if(user?.in_throw_mode && theme["throw"])
		return theme["throw"]
	return theme["default"]

/datum/controller/subsystem/cursor/proc/update_cursor(client/player)
	var/cursor_icon = get_cursor_icon(player)
	if(player.mouse_pointer_icon != cursor_icon)
		player.mouse_pointer_icon = cursor_icon
