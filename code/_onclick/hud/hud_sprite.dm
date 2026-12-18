/// Immutable appearances are shared by identical atoms. Cache only the presentation
/// data, never the atom or viewer. Changed overlays give us a new appearance key.
/proc/hud_sprite(atom/source, mob/viewer)
	if(!source)
		return
	var/static/list/previews = list()
	var/static/next_id = 0
	// Inventory updates can arrive before SSoverlays runs. Resolve queued
	// item layers before looking up the immutable appearance in the cache.
	if(isitem(source) && (source.atom_flags & ATOM_AWAITING_OVERLAY_UPDATE))
		source.UpdateOverlays()
	var/key = source.appearance
	var/list/preview = previews[key]
	if(!preview)
		var/list/assets = list()
		var/list/layers = list()
		hud_sprite_layers(key, layers, assets, source.icon, source.dir, source.plane)
		var/list/data = list("id" = ++next_id, "layers" = layers)
		preview = list("data" = data, "assets" = assets)
		if(length(previews) >= 1024)
			previews.Cut(1, 129)
		previews[key] = preview
	if(viewer?.client && length(preview["assets"]))
		SSassets.transport.send_assets(viewer.client, preview["assets"])
	return preview["data"]

/// Register only compiled DMI frames. Procedural icons (especially mob body
/// parts) stay inline so each new appearance doesn't permanently grow SSassets.
/proc/hud_sprite_frame(file, state, direction)
	var/static/list/frames = list()
	var/key = "[state]|[direction]"
	var/list/states = frames[file]
	if(states && (key in states))
		return states[key]
	var/list/available = icon_states(file)
	if(!(state in available))
		if(!("" in available))
			return
		state = ""
	var/icon/frame = icon(file, state, direction, 1)
	if(direction != SOUTH && !length(icon_states(frame)))
		frame = icon(file, state, SOUTH, 1)
	if(!length(icon_states(frame)))
		return
	var/list/result = list("w" = frame.Width(), "h" = frame.Height())
	var/path = "[file]"
	if(is_valid_dmi_file(path))
		var/list/resource = generate_and_hash_rsc_file(frame, path)
		var/name = "[resource[3]].png"
		if(!SSassets.cache[name])
			SSassets.transport.register_asset(name, resource[1], resource[2], path)
		result["asset"] = name
		result["src"] = SSassets.transport.get_asset_url(name)
	else
		result["src"] = icon2base64html(frame, TRUE)
	if(!states)
		if(length(frames) >= 1024)
			frames.Cut(1, 129)
		states = list()
		frames[file] = states
	states[key] = result
	return result

/// Walk each sibling group in layer order. The browser applies offsets and
/// composites the individual frames. Bound both recursion and thumbnail size.
/proc/hud_sprite_layers(image/node, list/layers, list/assets, inherited_icon, direction, parent_plane, x = 0, y = 0, depth = 0, opacity = 1, list/tints)
	if(depth > 6 || length(layers) >= 64 || !node.alpha)
		return
	var/file = node.icon || inherited_icon
	if(depth)
		x += node.pixel_x
		y += node.pixel_y
		if(node.dir && node.dir != SOUTH)
			direction = node.dir
		if(node.appearance_flags & RESET_COLOR)
			tints = null
		if(node.appearance_flags & RESET_ALPHA)
			opacity = 1
	opacity *= node.alpha / 255
	if(node.color)
		tints = tints ? tints.Copy() : list()
		tints += list(node.color)

	var/list/ordered = list(node)
	var/list/priorities = list(node.layer)
	for(var/above in 0 to 1)
		var/list/children = above ? node.overlays : node.underlays
		for(var/image/child as anything in children)
			if(length(ordered) >= 64)
				break
			if(!child.alpha || (child.plane != FLOAT_PLANE && child.plane != parent_plane))
				continue
			var/priority = child.layer < 0 ? node.layer + (above ? 0.5 : -0.5) : child.layer
			var/index = length(ordered) + 1
			while(index > 1 && priorities[index - 1] > priority)
				index--
			ordered.Insert(index, child)
			priorities.Insert(index, priority)
	for(var/image/entry as anything in ordered)
		if(length(layers) >= 64)
			break
		if(entry != node)
			hud_sprite_layers(entry, layers, assets, file, direction, parent_plane, x, y, depth + 1, opacity, tints)
			continue
		if(!file)
			continue
		var/list/frame = hud_sprite_frame(file, node.icon_state, direction || SOUTH)
		if(!frame)
			continue
		if(frame["asset"])
			assets |= frame["asset"]
		var/list/layer = list("src" = frame["src"], "w" = frame["w"], "h" = frame["h"], "x" = x, "y" = y)
		if(opacity != 1)
			layer["opacity"] = opacity
		if(tints)
			layer["tints"] = tints
		layers += list(layer)
