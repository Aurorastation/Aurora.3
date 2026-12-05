/obj/item/supply_platform_kit
	name = "folded planetside pod platform"
	desc = "A compact deployment pack containing a planetside pod platform and its control computer. It requires a clear five-by-five area."
	icon = 'icons/obj/hoists.dmi'
	icon_state = "hoist_case"
	w_class = WEIGHT_CLASS_BULKY

	var/pad_type = /obj/structure/machinery/supply_endpoint/platform
	var/deploying = FALSE
	var/client/placement_preview_client
	var/list/placement_preview_images = list()

/obj/item/supply_platform_kit/receiver
	name = "folded shipboard pod dock"
	desc = "A compact deployment pack containing a shipboard pod dock and its control computer. It requires a clear five-by-five area."
	pad_type = /obj/structure/machinery/supply_endpoint/receiver

/obj/item/supply_platform_kit/Destroy()
	clear_placement_preview()
	return ..()

/obj/item/supply_platform_kit/assembly_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Use it in hand to preview and confirm the placement of the pad and its computer."

/obj/item/supply_platform_kit/attack_self(mob/user)
	if(deploying || !isturf(user.loc))
		return
	deploying = TRUE
	var/turf/user_turf = get_turf(user)
	var/atom/kit_location = loc
	var/turf/deployment_turf = get_step(user, user.dir)
	var/deployment_direction = user.dir

	if(!confirm_placement(deployment_turf, user, deployment_direction))
		deploying = FALSE
		return
	if(QDELETED(src) || QDELETED(user) || user.loc != user_turf || loc != kit_location || user.dir != deployment_direction)
		deploying = FALSE
		return
	if(!can_deploy_at(deployment_turf, user, deployment_direction))
		deploying = FALSE
		return

	to_chat(user, SPAN_NOTICE("You begin deploying [src]."))
	if(!do_after(user, SUPPLY_PLATFORM_DEPLOY_TIME, target = deployment_turf))
		deploying = FALSE
		return
	if(QDELETED(src) || QDELETED(user) || user.loc != user_turf || loc != kit_location)
		deploying = FALSE
		return
	if(!can_deploy_at(deployment_turf, user, deployment_direction))
		deploying = FALSE
		return

	deploy_pad(deployment_turf, deployment_direction)
	qdel(src)

/obj/item/supply_platform_kit/proc/deploy_pad(turf/deployment_turf, deployment_direction = SOUTH)
	var/obj/structure/machinery/supply_endpoint/pad = new pad_type(deployment_turf, deployment_direction)
	var/turf/computer_turf = get_deployment_console_turf(deployment_turf, deployment_direction)
	var/obj/structure/machinery/supply_console/computer = new(computer_turf, deployment_direction)
	computer.link_to_pad(pad)
	return pad

/// The deployment anchor is the pod landing tile, directly in front of the person using the pack.
/obj/item/supply_platform_kit/proc/get_deployment_turfs(turf/deployment_turf)
	if(!deployment_turf)
		return list()
	return RANGE_TURFS(SUPPLY_PAD_BORDER_RADIUS, deployment_turf)

/obj/item/supply_platform_kit/proc/get_deployment_console_turf(turf/deployment_turf, deployment_direction = SOUTH)
	return get_step(deployment_turf, turn(deployment_direction, 45))

/// Shared by placement validation and the red tiles in the preview.
/obj/item/supply_platform_kit/proc/get_deployment_obstruction(turf/target, mob/user, turf/deployment_turf)
	if(target.density)
		return target
	for(var/atom/movable/thing in target)
		if(thing != user && thing != src && thing.density)
			return thing
		if(deployment_turf && get_dist(target, deployment_turf) <= SUPPLY_PAD_RADIUS && istype(thing, /obj/structure/lattice))
			return thing
	return null

/obj/item/supply_platform_kit/proc/can_deploy_at(turf/deployment_turf, mob/user, deployment_direction = SOUTH)
	var/list/deployment_turfs = get_deployment_turfs(deployment_turf)
	if(length(deployment_turfs) != 25)
		to_chat(user, SPAN_WARNING("There is not enough room for the entire supply pad."))
		return FALSE
	for(var/turf/target in deployment_turfs)
		var/atom/obstruction = get_deployment_obstruction(target, user, deployment_turf)
		if(obstruction)
			to_chat(user, SPAN_WARNING("You cannot deploy [src]; [obstruction] is in the way."))
			return FALSE
	return TRUE

/// Use the same client-only tile markings and confirmation flow as tents.
/obj/item/supply_platform_kit/proc/confirm_placement(turf/deployment_turf, mob/user, deployment_direction = SOUTH)
	var/list/deployment_turfs = get_deployment_turfs(deployment_turf)
	if(length(deployment_turfs) != 25 || !user?.client)
		return can_deploy_at(deployment_turf, user, deployment_direction)
	clear_placement_preview()
	placement_preview_client = user.client
	var/turf/centre = deployment_turf
	var/turf/computer_turf = get_deployment_console_turf(deployment_turf, deployment_direction)
	for(var/turf/target in deployment_turfs)
		var/preview_state = get_deployment_obstruction(target, user, centre) ? "invalid" : (target == centre ? "selected" : "valid")
		var/image/preview = image('icons/effects/blueprints.dmi', target, preview_state)
		preview.plane = HUD_PLANE
		preview.appearance_flags = NO_CLIENT_COLOR
		placement_preview_images += preview
		if(max(abs(target.x - centre.x), abs(target.y - centre.y)) == SUPPLY_PAD_BORDER_RADIUS && (target.x == centre.x || target.y == centre.y))
			var/image/stair_preview = image('icons/effects/blueprints.dmi', target, "entrance")
			stair_preview.dir = get_dir(centre, target)
			stair_preview.plane = HUD_PLANE
			stair_preview.layer = preview.layer + 0.1
			stair_preview.appearance_flags = NO_CLIENT_COLOR
			placement_preview_images += stair_preview
	var/console_state = get_deployment_obstruction(computer_turf, user, centre) ? "invalid" : "selected"
	var/image/console_marker = image('icons/effects/blueprints.dmi', computer_turf, console_state)
	console_marker.plane = HUD_PLANE
	console_marker.layer = ABOVE_HUMAN_LAYER
	console_marker.appearance_flags = NO_CLIENT_COLOR
	placement_preview_images += console_marker
	var/image/computer_preview = image('icons/obj/machinery/resupply/supply_platform.dmi', computer_turf, "receiver")
	computer_preview.plane = HUD_PLANE
	computer_preview.layer = console_marker.layer + 0.1
	computer_preview.maptext = MAPTEXT_GRAND9K("<span style='color: #FFD54F; text-align: center'>CONSOLE</span>")
	computer_preview.maptext_width = 64
	computer_preview.maptext_height = 16
	computer_preview.maptext_x = -16
	computer_preview.maptext_y = world.icon_size
	computer_preview.appearance_flags = NO_CLIENT_COLOR
	placement_preview_images += computer_preview
	placement_preview_client.images += placement_preview_images
	var/choice = tgui_alert(user, "The highlighted five-by-five area includes the pad, curbs, and stairs. Its center is directly in front of you. Green tiles are clear, red tiles are obstructed, and the blue center tile is the pod landing spot. The outlined tile labeled CONSOLE marks the computer's position. Yellow arrows mark the stairs.", "Confirm Supply Pad Placement", list("Deploy", "Cancel"))
	clear_placement_preview()
	return !QDELETED(src) && choice == "Deploy"

/obj/item/supply_platform_kit/proc/clear_placement_preview()
	if(placement_preview_client)
		placement_preview_client.images -= placement_preview_images
	placement_preview_client = null
	placement_preview_images.Cut()
