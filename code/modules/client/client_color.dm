/datum/client_color
	var/client_color = "" //Any client.color-valid value
	var/priority = 1
	var/override = FALSE //If set to override we will stop multiplying the moment we get here. NOTE: Priority remains, if your override is on position 4, the other 3 will still have a say.
	var/disability = FALSE
	/// Whether this matrix belongs in client.color. Plane-specific effects apply their own filters.
	var/affects_client = TRUE

/*
	Adds an instance of color_type to the mob's client_colors list
	color_type - a typepath (subtyped from /datum/client_color)
*/
/mob/proc/has_client_color(color_type)
	if(!ispath(color_type, /datum/client_color) || !LAZYLEN(client_colors))
		return FALSE
	for(var/thing in client_colors)
		var/datum/client_color/col = thing
		if(col.type == color_type)
			return TRUE
	return FALSE

/mob/proc/add_client_color(color_type, set_disability = FALSE)
	if(!has_client_color(color_type))
		var/datum/client_color/CC = new color_type()
		CC.disability = set_disability
		client_colors |= CC
		sortTim(client_colors, GLOBAL_PROC_REF(cmp_clientcolor_priority))
		update_client_color()


/*
	Removes an instance of color_type from the mob's client_colors list
	color_type - a typepath (subtyped from /datum/client_color)
	returns true if instance was found, false otherwise
*/
/mob/proc/remove_client_color(color_type, remove_disability = FALSE)
	if(!ispath(/datum/client_color))
		return FALSE

	var/result = FALSE
	for(var/cc in client_colors)
		var/datum/client_color/CC = cc
		if(CC.type == color_type)
			if(CC.disability && !remove_disability)
				continue
			result = TRUE
			client_colors -= CC
			qdel(CC)
			break
	update_client_color()
	return result


/*
	Resets the mob's client.color to null, and then sets it to the highest priority
	client_color datum, if one exists
*/
/mob/proc/update_client_color(no_animate = FALSE)
	SEND_SIGNAL(src, COMSIG_MOB_CLIENT_COLORS_CHANGED)
	if(!client)
		return
	if(!client_colors.len)
		client.color = null
		return
	var/list/c = list(1,0,0, 0,1,0, 0,0,1) //Star at normal
	for(var/datum/client_color/CC in client_colors)
		if(!CC.affects_client)
			continue
		//Matrix multiplication newcolor * current
		var/list/current = c.Copy()

		for(var/m = 1; m <= 3; m += 1) //For each row
			for(var/i = 1; i <= 3; i += 1) //go over each column of the second matrix
				var/sum = 0
				for(var/j = 1; j <= 3; j += 1) //multiply each pair
					sum += CC.client_color[(m-1)*3 + j] * current[(j-1)*3 + i]

				c[(m-1)*3 + i] = sum

		if(CC.override)
			break

	if(no_animate)
		client.color = c
	else
		animate(client, color = c, time = 1 SECONDS)

/datum/client_color/monochrome
	client_color = list(0.33, 0.33, 0.33, 0.33, 0.33, 0.33, 0.33, 0.33, 0.33)
	priority = 100

//Similar to monochrome but shouldn't look as flat, same priority
/datum/client_color/noir
	client_color = list(0.299, 0.299, 0.299, 0.587, 0.587, 0.587, 0.114, 0.114, 0.114)
	priority = 200

/datum/client_color/thirdeye
	client_color = list(0.1, 0.1, 0.1, 0.2, 0.2, 0.2, 0.05, 0.05, 0.05)
	priority = 300

/datum/client_color/vaurca
	client_color = list(0.793, 0.297, 0, 0.297, 0.539, 0, 0, 0, 0)
	priority = 100

/datum/client_color/deuteranopia
	client_color = list(0.47, 0.38, 0.15, 0.54, 0.31, 0.15, 0, 0.3, 0.7)
	priority = 100

/datum/client_color/protanopia
	client_color = list(0.51, 0.4, 0.12, 0.49, 0.41, 0.12, 0, 0.2, 0.76)
	priority = 100

/datum/client_color/tritanopia
	client_color = list(0.95, 0.07, 0, 0, 0.44, 0.52, 0.05, 0.49, 0.48)
	priority = 100

/datum/client_color/berserk
	client_color = list(0.793, 0.4, 0.4, 0.793, 0.4, 0.4, 0, 0, 0)
	priority = INFINITY //This effect sort of exists on its own you /have/ to be seeing RED
	override = TRUE //Because multiplying this will inevitably fail

/datum/client_color/oversaturated/New()
	client_color = color_saturation(40)

/datum/client_color/forensics_noir
	priority = 200
	affects_client = FALSE

/datum/client_color/forensics_noir/New()
	client_color = color_saturation(-75)

// Aka "Bird vision", a shift to GBU
/datum/client_color/ultravision
	client_color = list(0, 0, -0.165, 1, 0, 0.165, 0, 1, 1)
	priority = 100
