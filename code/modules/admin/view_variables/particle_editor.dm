/datum/particle_editor
	/// movable whose particles we want to be editing
	var/atom/movable/target

/datum/particle_editor/New(atom/target)
	src.target = target

/datum/particle_editor/ui_state(mob/user)
	return GLOB.staff_state

/datum/particle_editor/ui_status(mob/user, datum/ui_state/state)
	if(QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE, user))
		return UI_CLOSE
	return ..()

/datum/particle_editor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ParticleEdit")
		ui.open()

/datum/particle_editor/ui_assets(mob/user)
	. = ..()
	. += get_asset_datum(/datum/asset/simple/particle_editor)

///returns ui_data values for the particle editor
/particles/proc/return_ui_representation(mob/user)
	var/data = list()
	//affect entire set: no generators
	data["width"] = width //float
	data["height"] = height //float
	data["count"] = count //float
	data["spawning"] = spawning //float
	data["bound1"] = islist(bound1) ? bound1 : list(bound1,bound1,bound1) //float OR list(x, y, z)
	data["bound2"] = islist(bound2) ? bound2 : list(bound2,bound2,bound2) //float OR list(x, y, z)
	data["gravity"] = gravity //list(x, y, z)
	if(islist(gradient))
		var/list/native_gradient = gradient //gradient array list(number, string, number, string, "loop", "space"=COLORSPACE_RGB)
		var/list/ui_gradient = list()
		for(var/entry in native_gradient)
			if(entry == "space")
				ui_gradient += list(list("space" = native_gradient[entry]))
			else
				ui_gradient += entry
		data["gradient"] = ui_gradient
	else
		data["gradient"] = null
	data["transform"] = get_particle_transform_values(transform) //list(a, b, c, d, e, f) OR list(xx,xy,xz, yx,yy,yz, zx,zy,zz) OR list(xx,xy,xz, yx,yy,yz, zx,zy,zz, cx,cy,cz) OR list(xx,xy,xz,xw, yx,yy,yz,yw, zx,zy,zz,zw, wx,wy,wz,ww)

	//applied on spawn
	if(islist(icon))
		var/list/icon_data = list()
		for(var/file in icon)
			icon_data["[file]"] = icon[file]
		data["icon"] = icon_data
	else
		data["icon"] = "[icon]"  //list(icon = weight) OR file reference
	data["icon_state"] = icon_state // list(icon_state = weight) OR string
	if(isgenerator(lifespan))
		data["lifespan"] = return_generator_args(lifespan)
	else
		data["lifespan"] = lifespan //float
	if(isgenerator(fade))
		data["fade"] = return_generator_args(fade)
	else
		data["fade"] = fade //float
	if(isgenerator(fadein))
		data["fadein"] = return_generator_args(fadein)
	else
		data["fadein"] = fadein //float
	if(isgenerator(color))
		data["color"] = return_generator_args(color)
	else
		data["color"] = color //float OR string
	if(isgenerator(color_change))
		data["color_change"] = return_generator_args(color_change)
	else
		data["color_change"] = color_change //float
	if(isgenerator(position))
		data["position"] = return_generator_args(position)
	else
		data["position"] = position //list(x,y) OR list(x,y,z)
	if(isgenerator(velocity))
		data["velocity"] = return_generator_args(velocity)
	else
		data["velocity"] = velocity //list(x,y) OR list(x,y,z)
	if(isgenerator(scale))
		data["scale"] = return_generator_args(scale)
	else
		data["scale"] = scale
	if(isgenerator(grow))
		data["grow"] = return_generator_args(grow)
	else
		data["grow"] = grow //float OR list(x,y)
	if(isgenerator(rotation))
		data["rotation"] = return_generator_args(rotation)
	else
		data["rotation"] = rotation
	if(isgenerator(spin))
		data["spin"] = return_generator_args(spin)
	else
		data["spin"] = spin //float
	if(isgenerator(friction))
		data["friction"] = return_generator_args(friction)
	else
		data["friction"] = friction //float: 0-1

	//evaluated every tick
	if(isgenerator(drift))
		data["drift"] = return_generator_args(drift)
	else
		data["drift"] = drift
	return data

/proc/get_particle_transform_values(particle_transform)
	if(istype(particle_transform, /matrix))
		var/matrix/simple_transform = particle_transform
		return list(simple_transform.a, simple_transform.b, simple_transform.c, simple_transform.d, simple_transform.e, simple_transform.f)
	if(islist(particle_transform))
		return particle_transform

/proc/particle_transform_from_values(list/values)
	if(length(values) == 6)
		return matrix(values[1], values[2], values[3], values[4], values[5], values[6])
	return values

/proc/resize_particle_transform(list/values, new_size)
	var/static/list/projection_indices = list(
		"6" = list(1, 5, 13, 2, 6, 14),
		"9" = list(1, 2, 3, 5, 6, 7, 9, 10, 11),
		"12" = list(1, 2, 3, 5, 6, 7, 9, 10, 11, 13, 14, 15),
		"16" = list(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16),
	)
	var/list/projection = list(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
	var/list/source_indices = projection_indices["[length(values)]"]
	for(var/index in 1 to length(source_indices))
		if(isnum(values[index]))
			projection[source_indices[index]] = values[index]
	var/list/resized = list()
	for(var/index in projection_indices["[new_size]"])
		resized += projection[index]
	return particle_transform_from_values(resized)

/datum/particle_editor/ui_data(mob/user)
	var/list/data = list()
	data["target_name"] = target.name
	if(!target.particles)
		target.particles = new /particles
	data["particle_data"] = target.particles.return_ui_representation(user)
	return data

/datum/particle_editor/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("delete_and_close")
			ui.close()
			target.particles = null
			target = null
			. = FALSE
		if("new_type")
			var/new_type = pick_particle_editor_type(typesof(/particles))
			if(!new_type)
				return FALSE
			target.particles = new new_type
			target.particles.datum_flags |= DF_VAR_EDITED
			. = TRUE
		if("transform_size")
			var/list/values = list("Simple Matrix" = 6, "Complex Matrix" = 12, "Projection Matrix" = 16)
			var/new_size = values[params["new_value"]]
			var/particles/owner = target.particles
			if(!new_size || !owner)
				return FALSE
			owner.transform = resize_particle_transform(get_particle_transform_values(owner.transform), new_size)
			owner.datum_flags |= DF_VAR_EDITED
			return TRUE
		if("edit")
			var/particles/owner = target.particles
			var/param_var_name = params["var"]
			if(!(param_var_name in owner.vars))
				return FALSE
			var/var_value = params["new_value"]
			var/var_mod = params["var_mod"]
			// we can only return arrays from tgui so lets convert it to something usable if needed
			switch(var_mod)
				if(P_DATA_GENERATOR)
					//these MUST be vectors and the others MUST be floats
					if(var_value[1] in list(GEN_VECTOR, GEN_BOX))
						if(!islist(var_value[2]))
							var_value[2] = list(var_value[2],var_value[2],var_value[2])
						if(!islist(var_value[3]))
							var_value[3] = list(var_value[3],var_value[3],var_value[3])
					//this means we just switched off a vector-requiring generator type
					else if(var_value[1] != GEN_COLOR && islist(var_value[2]) && islist(var_value[3]))
						var_value[2] = var_value[1]
						var_value[3] = var_value[1]
					var_value = generator(arglist(var_value))
				if(P_DATA_ICON_ADD)
					var_value = input("Pick icon:", "Icon") as null|icon
					if(!var_value)
						return FALSE
					var/list/new_values = list()
					new_values += var_value
					new_values[var_value] = 1
					if(isicon(owner.icon))
						new_values[owner.icon] = 1
						owner.icon = new_values
					else if(islist(owner.icon))
						owner.icon[var_value] = 1
					else
						owner.icon = new_values
					target.particles.datum_flags |= DF_VAR_EDITED
					return TRUE
				if(P_DATA_ICON_REMOVE)
					for(var/file in owner.icon)
						if("[file]" == var_value)
							owner.icon -= file
					UNSETEMPTY(owner.icon)
					target.particles.datum_flags |= DF_VAR_EDITED
					return TRUE
				if(P_DATA_ICON_WEIGHT)
					// [filename, new_weight]
					var/list/mod_data = var_value
					for(var/file in owner.icon)
						if("[file]" == mod_data[1])
							owner.icon[file] = mod_data[2]
					target.particles.datum_flags |= DF_VAR_EDITED
					return TRUE

			if(param_var_name == "gradient")
				if(!islist(var_value))
					return FALSE
				var/list/native_gradient = list()
				for(var/entry in var_value)
					if(islist(entry))
						var/list/option = entry
						if(!("space" in option) || !isnum(option["space"]))
							return FALSE
						native_gradient["space"] = option["space"]
					else
						native_gradient += entry
				var_value = native_gradient

			if(param_var_name == "transform")
				if(!islist(var_value) || !(length(var_value) in list(6, 9, 12, 16)))
					return FALSE
				for(var/index in 1 to length(var_value))
					if(!isnum(var_value[index]))
						return FALSE
				var_value = particle_transform_from_values(var_value)

			owner.vars[param_var_name] = var_value
			target.particles.datum_flags |= DF_VAR_EDITED
			return TRUE

/datum/particle_editor/proc/pick_particle_editor_type(list/types)
	var/list/matches = list()
	for(var/type in types)
		matches["[type]"] = type
	var/chosen = input(usr, "Select a type", "Pick Type", matches[1]) as null|anything in sort_list(matches)
	if(isnull(chosen) || QDELETED(target) || !check_rights(R_VAREDIT|R_DEV, FALSE))
		return null
	return matches[chosen]
