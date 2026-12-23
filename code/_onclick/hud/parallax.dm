#define SKYBOX_SIZE (FULLSCREEN_OVERLAY_RESOLUTION_X * ICON_SIZE_ALL)

/// Decides if parallax should be rendered and sets it up for this HUD
/datum/hud/proc/check_parallax()
	if(!mymob || isnewplayer(mymob))
		return FALSE
	var/client/displaying_client = mymob.canon_client || mymob.client
	if(!displaying_client)
		return FALSE
	if(!SSparallax.initialized)
		RegisterSignal(SSparallax, COMSIG_SUBSYSTEM_POST_INITIALIZE, PROC_REF(on_parallax_ready), override = TRUE)
		return FALSE

	var/atom/movable/screen/parallax_home/rock = displaying_client.parallax_rock
	if(QDELETED(rock) || rock.owner != displaying_client)
		if(!QDELETED(rock))
			qdel(rock)
		rock = new(null, null, displaying_client)
		displaying_client.parallax_rock = rock

	var/turf/viewing_turf = get_turf(displaying_client.eye)
	var/animated = !(displaying_client.prefs?.toggles_secondary & PARALLAX_IS_STATIC)
	var/ready = viewing_turf && rock.sync_layers(viewing_turf.z, animated)
	if(ready)
		displaying_client.screen |= rock
		ADD_TRAIT(src, TRAIT_PARALLAX_DISPLAYED, TRAIT_GENERIC)
	else
		REMOVE_TRAIT(src, TRAIT_PARALLAX_DISPLAYED, TRAIT_GENERIC)
		displaying_client.screen -= rock
	sync_parallax_plane_masters()
	return ready

/datum/hud/proc/on_parallax_ready(datum/source)
	SIGNAL_HANDLER
	UnregisterSignal(source, COMSIG_SUBSYSTEM_POST_INITIALIZE)
	update_parallax_pref()

/// Only multiply against a skybox that's actually present on this map.
/datum/hud/proc/has_active_parallax(map)
	var/client/displaying_client = mymob?.canon_client || mymob?.client
	if(!displaying_client)
		return FALSE
	var/atom/movable/screen/parallax_home/rock
	if(map)
		rock = locate() in displaying_client.screen_maps[map]
	else
		if(!HAS_TRAIT(src, TRAIT_PARALLAX_DISPLAYED))
			return FALSE
		rock = displaying_client.parallax_rock
	return !QDELETED(rock) && rock.applied_skybox_data && (rock in displaying_client.screen)

/datum/hud/proc/sync_parallax_plane_masters()
	for(var/atom/movable/screen/plane_master/parallax_white/white as anything in get_true_plane_masters(PLANE_SPACE))
		if(QDELETED(white))
			continue
		white.parallax_updated(src)

	for(var/atom/movable/screen/plane_master/parallax/parallax as anything in get_true_plane_masters(PLANE_SPACE_PARALLAX))
		if(QDELETED(parallax))
			continue
		parallax.parallax_updated(src)

/client/proc/clear_parallax_animate_timers()
	if(!parallax_animate_timers)
		parallax_animate_timers = list()
		return

	for(var/key in parallax_animate_timers)
		deltimer(parallax_animate_timers[key])
	parallax_animate_timers = list()

/datum/hud/proc/update_parallax_pref()
	var/client/displaying_client = mymob?.canon_client || mymob?.client
	if(!displaying_client)
		return
	if(check_parallax())
		update_parallax()

/// This sets which way the current area wants parallax to move
/datum/hud/proc/set_parallax_movedir(new_parallax_movedir = NONE, skip_windups = FALSE)
	var/client/displaying_client = mymob?.canon_client || mymob?.client
	if(!displaying_client?.parallax_rock)
		return FALSE
	if(new_parallax_movedir == displaying_client.parallax_movedir)
		return FALSE

	var/animation_dir = new_parallax_movedir || displaying_client.parallax_movedir
	var/matrix/new_transform
	switch(animation_dir)
		if(NORTH)
			new_transform = matrix(1, 0, 0, 0, 1, SKYBOX_SIZE)
		if(SOUTH)
			new_transform = matrix(1, 0, 0, 0, 1, -SKYBOX_SIZE)
		if(EAST)
			new_transform = matrix(1, 0, SKYBOX_SIZE, 0, 1, 0)
		if(WEST)
			new_transform = matrix(1, 0, -SKYBOX_SIZE, 0, 1, 0)

	var/longest_timer = 0
	displaying_client.clear_parallax_animate_timers()

	for(var/atom/movable/screen/parallax_layer/layer as anything in displaying_client.parallax_rock.parallax_layers)
		if(QDELETED(layer))
			continue
		if(layer.speed <= 0)
			continue
		var/scaled_time = PARALLAX_LOOP_TIME / max(layer.speed, 0.1)
		if(new_parallax_movedir == NONE)
			scaled_time = PARALLAX_LOOP_TIME
		longest_timer = max(longest_timer, scaled_time)

		if(skip_windups)
			update_parallax_motionblur(displaying_client, layer, new_parallax_movedir, new_transform)
			continue

		layer.transform = new_transform
		animate(layer, transform = matrix(), time = scaled_time, easing = QUAD_EASING | (new_parallax_movedir ? EASE_IN : EASE_OUT))
		if(new_parallax_movedir == NONE)
			continue

		animate(transform = new_transform, time = 0)
		animate(transform = matrix(), time = scaled_time / 2)
		displaying_client.parallax_animate_timers[layer] = addtimer(CALLBACK(src, PROC_REF(update_parallax_motionblur), displaying_client, layer, new_parallax_movedir, new_transform), scaled_time, TIMER_CLIENT_TIME|TIMER_STOPPABLE)

	displaying_client.dont_animate_parallax = world.time + min(longest_timer, PARALLAX_LOOP_TIME)
	displaying_client.parallax_movedir = new_parallax_movedir
	return TRUE

/datum/hud/proc/update_parallax_motionblur(client/displaying_client, atom/movable/screen/parallax_layer/layer, new_parallax_movedir, matrix/new_transform)
	if(!displaying_client || QDELETED(layer))
		return
	displaying_client.parallax_animate_timers -= layer

	var/scaled_time = (PARALLAX_LOOP_TIME / max(layer.speed, 0.1)) / 2
	animate(layer, transform = new_transform, time = 0, loop = -1, flags = ANIMATION_END_NOW)
	animate(transform = matrix(), time = scaled_time)

/datum/hud/proc/update_parallax()
	var/client/displaying_client = mymob?.canon_client || mymob?.client
	var/atom/movable/screen/parallax_home/rock = displaying_client?.parallax_rock
	var/turf/posobj = get_turf(displaying_client?.eye)
	if(!posobj)
		return

	if(!has_active_parallax() || !rock.has_valid_layers())
		if(!check_parallax())
			return
		rock = displaying_client.parallax_rock
	else if(rock.current_sector_z != posobj.z)
		rock.sync_layers(posobj.z, rock.animate_parallax)

	var/area/areaobj = posobj.loc
	set_parallax_movedir(areaobj?.parallax_movedir || NONE)

	if(!displaying_client.previous_turf || (displaying_client.previous_turf.z != posobj.z))
		displaying_client.previous_turf = posobj

	var/offset_x = posobj.x - displaying_client.previous_turf.x
	var/offset_y = posobj.y - displaying_client.previous_turf.y

	var/glide_size = max(mymob.glide_size, 1)
	var/glide_rate = round(ICON_SIZE_ALL / glide_size * world.tick_lag, world.tick_lag)
	displaying_client.previous_turf = posobj

	var/largest_change = max(abs(offset_x), abs(offset_y))
	var/max_allowed_dist = (glide_rate / world.tick_lag) + 1
	var/run_parallax = (rock.animate_parallax && glide_rate && !areaobj?.parallax_movedir && displaying_client.dont_animate_parallax <= world.time && largest_change <= max_allowed_dist)

	rock.position_layers(posobj, offset_x, offset_y, run_parallax ? glide_rate : 0)

/// A camera has its own origin and view size. Its layers never follow the client's eye or view changes.
/atom/movable/screen/parallax_home/proc/sync_map_view(turf/origin, radius, animated)
	if(!sync_layers(origin.z, animated))
		return FALSE
	for(var/atom/movable/screen/parallax_layer/layer as anything in parallax_layers)
		if(layer.tile_layer || layer.cover_view)
			layer.update_for_view(radius)
	position_layers(origin)
	return TRUE

/atom/movable/screen/parallax_home/proc/position_layers(turf/posobj, offset_x = 0, offset_y = 0, glide_rate = 0)
	var/largest_change = max(abs(offset_x), abs(offset_y))
	for(var/atom/movable/screen/parallax_layer/parallax_layer as anything in parallax_layers)
		if(QDELETED(parallax_layer))
			continue
		var/our_speed = parallax_layer.speed
		if(parallax_layer.cover_view)
			parallax_layer.position_effect(posobj.x, posobj.y)
		else if(parallax_layer.absolute)
			parallax_layer.offset_x = (SSparallax.planet_x_offset - posobj.x) * our_speed
			parallax_layer.offset_y = (SSparallax.planet_y_offset - posobj.y) * our_speed
		else
			parallax_layer.offset_x -= offset_x * our_speed
			parallax_layer.offset_y -= offset_y * our_speed

		// Shift both ends of the glide by a tile so wrapping never pans across the screen.
		if(parallax_layer.tile_layer)
			if(abs(parallax_layer.offset_x) > SKYBOX_SIZE / 2)
				var/wrap_x = parallax_layer.offset_x > 0 ? -SKYBOX_SIZE : SKYBOX_SIZE
				parallax_layer.offset_x += wrap_x
				parallax_layer.pixel_w += wrap_x
			if(abs(parallax_layer.offset_y) > SKYBOX_SIZE / 2)
				var/wrap_y = parallax_layer.offset_y > 0 ? -SKYBOX_SIZE : SKYBOX_SIZE
				parallax_layer.offset_y += wrap_y
				parallax_layer.pixel_z += wrap_y

		var/new_pixel_w = parallax_layer.base_pixel_w + round(parallax_layer.offset_x, 1)
		var/new_pixel_z = parallax_layer.base_pixel_z + round(parallax_layer.offset_y, 1)
		if(glide_rate && (largest_change * our_speed > 1))
			animate(parallax_layer, pixel_w = new_pixel_w, pixel_z = new_pixel_z, time = glide_rate)
		else
			parallax_layer.pixel_w = new_pixel_w
			parallax_layer.pixel_z = new_pixel_z

/atom/movable/proc/update_parallax_contents()
	var/list/client_mobs = LAZYACCESS(important_recursive_contents, RECURSIVE_CONTENTS_CLIENT_MOBS)
	for(var/mob/client_mob as anything in client_mobs)
		if(client_mob?.client && client_mob.hud_used)
			client_mob.hud_used.update_parallax()

/mob/proc/update_parallax_teleport()
	if(client?.eye && hud_used && client?.parallax_rock?.applied_skybox_data)
		var/area/areaobj = get_area(client.eye)
		hud_used.set_parallax_movedir(areaobj?.parallax_movedir || NONE, TRUE)

/client/proc/refresh_parallax_skybox_layers()
	if(mob?.hud_used)
		mob.hud_used.update_parallax_pref()
	else if(parallax_rock)
		parallax_rock.sync_layers(parallax_rock.current_sector_z, parallax_rock.animate_parallax)

/client/proc/update_parallax_after_movement(z_changed)
	if(z_changed)
		mob?.hud_used?.update_parallax_pref()
	else
		mob?.hud_used?.update_parallax()

/mob/Move(atom/newloc, direct, glide_size_override, update_dir)
	var/old_z = GET_Z(src)
	. = ..()
	if(. && client)
		client.update_parallax_after_movement(old_z != GET_Z(src))

// Both objects need their client argument even during a map load.
INITIALIZE_IMMEDIATE(/atom/movable/screen/parallax_home)
INITIALIZE_IMMEDIATE(/atom/movable/screen/parallax_layer)

/// Root object for parallax. All parallax layers are drawn onto this and managed here.
/atom/movable/screen/parallax_home
	icon = null
	blend_mode = BLEND_ADD
	plane = PLANE_SPACE_PARALLAX
	screen_loc = "CENTER-7,CENTER-7"
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	/// The client owns one ordered set of layers. The sector cache supplies their content.
	var/list/atom/movable/screen/parallax_layer/skybox/parallax_layers = list()
	var/animate_parallax = FALSE
	var/client/owner
	var/current_sector_z
	/// The cache entry last applied to this viewer. Sector and event changes replace it even on the same z.
	var/list/applied_skybox_data

/atom/movable/screen/parallax_home/Initialize(mapload, datum/hud/hud_owner, client/owner)
	. = ..()
	src.owner = owner

/atom/movable/screen/parallax_home/Destroy()
	clear_layers()
	if(owner?.parallax_rock == src)
		owner.screen -= src
		owner.parallax_rock = null
	owner = null
	return ..()

/atom/movable/screen/parallax_home/proc/clear_layers()
	owner?.clear_parallax_animate_timers()
	vis_contents.Cut()
	QDEL_LIST(parallax_layers)
	applied_skybox_data = null

/// Recover both missing screen children and children deleted during a HUD rebuild.
/atom/movable/screen/parallax_home/proc/has_valid_layers()
	if(length(parallax_layers) != length(SSparallax.get_skybox_layer_types()) || length(vis_contents) != length(parallax_layers))
		return FALSE
	for(var/atom/movable/screen/parallax_layer/skybox/skybox_layer as anything in parallax_layers)
		if(QDELETED(skybox_layer) || skybox_layer.owner != owner)
			return FALSE
	return TRUE

/// Reuse the same screen objects across deck changes and preference changes.
/atom/movable/screen/parallax_home/proc/sync_layers(new_z, animated)
	var/list/layer_data = SSparallax.get_skybox_layer_data(new_z)
	if(!layer_data)
		return FALSE

	if(!has_valid_layers())
		clear_layers()
		for(var/layer_type in SSparallax.get_skybox_layer_types())
			var/atom/movable/screen/parallax_layer/skybox/skybox_layer = new layer_type(null, null, owner)
			parallax_layers += skybox_layer
		vis_contents = parallax_layers

	current_sector_z = new_z
	if(applied_skybox_data == layer_data && animate_parallax == animated)
		return TRUE

	animate_parallax = animated
	for(var/atom/movable/screen/parallax_layer/skybox/skybox_layer as anything in parallax_layers)
		skybox_layer.apply_skybox_layer_data(animated, layer_data)
	applied_skybox_data = layer_data
	return TRUE

/atom/movable/screen/parallax_layer
	icon = null
	var/speed = 1
	var/offset_x = 0
	var/offset_y = 0
	var/base_pixel_w = 0
	var/base_pixel_z = 0
	/// Storms must cover the view, unlike planets and debris which may scroll off screen.
	var/cover_view = FALSE
	var/margin_x = 0
	var/margin_y = 0
	var/absolute = FALSE
	var/tile_layer = TRUE
	appearance_flags = APPEARANCE_UI | KEEP_TOGETHER
	blend_mode = BLEND_ADD
	plane = PLANE_SPACE_PARALLAX
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/working_view = ""
	var/client/owner

/atom/movable/screen/parallax_layer/Initialize(mapload, datum/hud/hud_owner, client/owner)
	. = ..()
	src.owner = owner
	if(!owner || (!tile_layer && !cover_view))
		return
	update_for_view(owner.view || world.view)
	RegisterSignal(owner, COMSIG_VIEW_SET, PROC_REF(on_view_change))

/atom/movable/screen/parallax_layer/Destroy()
	if(owner && (tile_layer || cover_view))
		UnregisterSignal(owner, COMSIG_VIEW_SET)
	owner = null
	return ..()

/atom/movable/screen/parallax_layer/proc/on_view_change(datum/source, new_view)
	SIGNAL_HANDLER
	update_for_view(new_view)

/atom/movable/screen/parallax_layer/proc/update_for_view(new_view)
	if(working_view == new_view)
		return
	working_view = new_view
	if(cover_view)
		var/list/size = getviewsize(new_view)
		margin_x = max(0, (size[1] * ICON_SIZE_ALL - SKYBOX_SIZE) / 2)
		margin_y = max(0, (size[2] * ICON_SIZE_ALL - SKYBOX_SIZE) / 2)
		var/turf/eye_turf = get_turf(owner?.eye)
		if(eye_turf)
			position_effect(eye_turf.x, eye_turf.y)
			pixel_w = base_pixel_w + offset_x
			pixel_z = base_pixel_z + offset_y
		return
	rebuild_overlays()

/// Master scrolls the storm one pixel per tile. Reserve enough texture on each
/// side for the current view, even on maps wider than the storm's spare border.
/atom/movable/screen/parallax_layer/proc/position_effect(eye_x, eye_y)
	var/travel_x = max(0, -base_pixel_w - margin_x)
	var/travel_y = max(0, -base_pixel_z - margin_y)
	offset_x = clamp(-base_pixel_w - eye_x, -travel_x, travel_x)
	offset_y = clamp(-base_pixel_z - eye_y, -travel_y, travel_y)

/atom/movable/screen/parallax_layer/proc/rebuild_overlays()
	overlays.Cut()
	if(!tile_layer)
		return

	var/overlay_view = working_view || world.view
	var/pixel_grid_size = SKYBOX_SIZE
	var/parallax_scaler = ICON_SIZE_ALL / pixel_grid_size
	var/list/viewscales = getviewsize(overlay_view)
	var/countx = (CEILING((viewscales[1] / 2) * parallax_scaler, 1) + 1)
	var/county = (CEILING((viewscales[2] / 2) * parallax_scaler, 1) + 1)
	for(var/x in -countx to countx)
		for(var/y in -county to county)
			if(x == 0 && y == 0)
				continue
			var/mutable_appearance/texture_overlay = tileable_appearance()
			texture_overlay.pixel_w += pixel_grid_size * x
			texture_overlay.pixel_z += pixel_grid_size * y
			overlays += texture_overlay

/atom/movable/screen/parallax_layer/proc/tileable_appearance()
	return mutable_appearance(icon, icon_state)

/atom/movable/screen/parallax_layer/skybox/proc/apply_skybox_layer_data(animated, list/layer_data)
	return

/atom/movable/screen/parallax_layer/skybox/generated
	tile_layer = FALSE
	absolute = TRUE
	blend_mode = BLEND_DEFAULT
	base_pixel_w = -128
	base_pixel_z = -128

/atom/movable/screen/parallax_layer/skybox/generated/Destroy()
	clear_frames()
	return ..()

/atom/movable/screen/parallax_layer/skybox/generated/proc/clear_frames()
	if(!length(vis_contents))
		return
	var/list/frames = vis_contents.Copy()
	vis_contents.Cut()
	QDEL_LIST(frames)

/atom/movable/screen/parallax_layer/skybox/generated/apply_skybox_layer_data(animated, list/layer_data)
	clear_frames()
	overlays.Cut()
	var/list/entries = layer_data[type]
	if(cover_view)
		base_pixel_w = initial(base_pixel_w)
		base_pixel_z = initial(base_pixel_z)
	for(var/entry as anything in entries)
		if(istype(entry, /image) && display_large_image(entry))
			continue
		// Lightning and meteors already fit the view. A shared storm must stay centred behind them.
		if(cover_view)
			base_pixel_w = 0
			base_pixel_z = 0
		overlays += entry

	if(cover_view && !base_pixel_w)
		for(var/atom/movable/screen/skybox_frame/frame in vis_contents)
			frame.pixel_x += initial(base_pixel_w)
			frame.pixel_y += initial(base_pixel_z)

	// Grouping the parent would flatten the filtered children into its empty icon.
	appearance_flags = length(vis_contents) ? APPEARANCE_UI : initial(appearance_flags)
	set_invisibility(length(entries) ? 0 : INVISIBILITY_ABSTRACT)

/// DreamSeeker can reuse an oversized overlay's dimensions for the entire map when
/// switching decks. Sample that texture through a layer filter on a normal-sized atom.
/atom/movable/screen/parallax_layer/skybox/generated/proc/display_large_image(image/source)
	if(!source.icon)
		return FALSE
	var/list/size = get_icon_dimensions(source.icon)
	if(size["width"] <= SKYBOX_SIZE && size["height"] <= SKYBOX_SIZE)
		return FALSE

	// Layer filters sample one frame. Match the delays in ionbox.dmi on the client.
	var/static/list/ion_delays = list(10 SECONDS, 0.2 SECONDS, 0.4 SECONDS, 0.8 SECONDS)
	var/list/delays = source.icon == 'icons/skybox/ionbox.dmi' ? ion_delays : null
	var/duration = 0
	for(var/delay in delays)
		duration += delay

	var/start = 0
	for(var/index in 1 to max(1, length(delays)))
		var/atom/movable/screen/skybox_frame/frame = new()
		frame.layer = layer
		frame.set_texture(source, size, index)
		vis_contents += frame
		if(delays)
			frame.play_interval(start, delays[index], duration)
			start += delays[index]
	return TRUE

INITIALIZE_IMMEDIATE(/atom/movable/screen/skybox_frame)
/atom/movable/screen/skybox_frame
	icon = null
	plane = PLANE_SPACE_PARALLAX
	appearance_flags = APPEARANCE_UI | KEEP_TOGETHER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/atom/movable/screen/skybox_frame/proc/set_texture(image/source, list/size, index)
	// Only the immutable DMI frame is shared. Colour, opacity and position belong to the instance.
	var/static/list/textures = list()
	var/key = "[source.icon]:[source.icon_state]:[index]"
	var/icon/texture = textures[key]
	if(!texture)
		texture = icon(source.icon, source.icon_state, SOUTH, index)
		if(isfile(source.icon) && length("[source.icon]"))
			textures[key] = texture
	pixel_x = source.pixel_x
	pixel_y = source.pixel_y
	alpha = source.alpha
	blend_mode = source.blend_mode
	// Layer filters align centres. Keep the original lower-left anchor for parallax.
	filters = filter(
		type = "layer",
		icon = texture,
		color = source.color,
		x = (size["width"] - world.icon_size) / 2,
		y = (size["height"] - world.icon_size) / 2
	)

/atom/movable/screen/skybox_frame/proc/play_interval(start, duration, period)
	var/frame_alpha = alpha
	animate(src, alpha = 0, time = 0, loop = -1)
	animate(alpha = 0, time = start)
	animate(alpha = frame_alpha, time = 0)
	animate(alpha = frame_alpha, time = duration)
	animate(alpha = 0, time = 0)
	animate(alpha = 0, time = period - start - duration)

/atom/movable/screen/parallax_layer/skybox/backdrop
	icon = 'icons/skybox/skybox480x480.dmi'
	speed = 0
	layer = 0
	tile_layer = FALSE
	blend_mode = BLEND_DEFAULT

/atom/movable/screen/parallax_layer/skybox/backdrop/apply_skybox_layer_data(animated, list/layer_data)
	. = ..()
	var/new_icon_state = layer_data?["sector_icon"] || SSatlas.current_sector.skybox_icon
	if(icon == SSparallax.skybox_icon && icon_state == new_icon_state)
		return
	icon = SSparallax.skybox_icon
	icon_state = new_icon_state
	rebuild_overlays()

/atom/movable/screen/parallax_layer/skybox/dust
	icon = 'icons/skybox/space_dust.png'
	icon_state = ""
	speed = 0.125 // One pixel per eight tiles of eye movement.
	layer = 0.25
	alpha = 80

/atom/movable/screen/parallax_layer/skybox/dust/apply_skybox_layer_data(animated, list/layer_data)
	speed = animated ? initial(speed) : 0

/atom/movable/screen/parallax_layer/skybox/stars
	icon = 'icons/skybox/skybox480x480.dmi'
	icon_state = "stars"
	speed = 0.35
	layer = 0.5
	blend_mode = BLEND_ADD

/atom/movable/screen/parallax_layer/skybox/stars/apply_skybox_layer_data(animated, list/layer_data)
	. = ..()
	var/show_stars = layer_data?["use_stars"]
	set_invisibility(show_stars ? 0 : INVISIBILITY_ABSTRACT)
	if(icon == SSparallax.star_path && icon_state == SSparallax.star_state)
		return
	icon = SSparallax.star_path
	icon_state = SSparallax.star_state
	rebuild_overlays()

/atom/movable/screen/parallax_layer/skybox/field_debris
	parent_type = /atom/movable/screen/parallax_layer/skybox/generated
	speed = 1.6
	layer = 8

/atom/movable/screen/parallax_layer/skybox/planet
	parent_type = /atom/movable/screen/parallax_layer/skybox/generated
	blend_mode = BLEND_OVERLAY
	speed = 3
	layer = 30

/atom/movable/screen/parallax_layer/skybox/ships_stations
	parent_type = /atom/movable/screen/parallax_layer/skybox/generated
	speed = 1.2
	layer = 20

/atom/movable/screen/parallax_layer/skybox/wrecks
	parent_type = /atom/movable/screen/parallax_layer/skybox/generated
	speed = 1.4
	layer = 22

/atom/movable/screen/parallax_layer/skybox/events
	parent_type = /atom/movable/screen/parallax_layer/skybox/generated
	cover_view = TRUE
	speed = 1
	layer = 35

/atom/movable/screen/parallax_layer/skybox/warp
	parent_type = /atom/movable/screen/parallax_layer/skybox/generated
	cover_view = TRUE
	speed = 1
	layer = 40

#undef SKYBOX_SIZE
