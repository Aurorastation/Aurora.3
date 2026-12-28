/obj/vehicle/train/cargo
	/// Chance that the vehicle intercepts a projectile aimed at its rider.
	var/protection_percent = 0

/obj/vehicle/train/cargo/engine
	name = "cargo train tug"
	desc = "A ridable electric car designed for pulling cargo trolleys."
	icon = 'icons/obj/vehicles.dmi'
	icon_state = "cargo_engine"
	on = 0
	powered = 1
	locked = 0

	load_item_visible = 1
	load_offset_x = 0
	mob_offset_y = 10

	var/tgui_template = "TrainEngine"

	var/car_limit = 3		//how many cars an engine can pull before performance degrades
	protection_percent = 20
	active_engines = 1
	var/obj/item/key/key
	var/key_type = /obj/item/key/cargo_train

	light_range = 3
	light_power = 1

/obj/vehicle/train/cargo/engine/Destroy()
	QDEL_NULL(key)
	return ..()

/obj/vehicle/train/cargo/engine/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Click-drag yourself onto the truck to climb onto it."
	. += "CTRL-click the truck to open the ignition and controls menu."
	. += "ALT-click the truck to remove the key from the ignition."
	. += "Click the truck to open a UI menu."
	. += "Click the resist button or type \"resist\" in the command bar at the bottom of your screen to get off the truck."
	. += "If latched, you can use a wrench to unlatch."
	. += "Click-drag on a trolley to latch and tow it."
	. += "Use run intent to run people over."

/obj/vehicle/train/cargo/engine/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance > 1)
		return
	if(!ishuman(user))
		return

	. += "The power light is [on ? "on" : "off"].\nThere are[key ? "" : " no"] keys in the ignition."
	. += "The charge meter reads [cell? round(cell.percent(), 0.01) : 0]%."

/obj/item/key/cargo_train
	name = "key"
	desc = "A keyring with a small steel key, and a yellow fob reading \"Choo Choo!\"."
	icon = 'icons/obj/vehicles.dmi'
	icon_state = "train_keys"
	w_class = WEIGHT_CLASS_TINY

/obj/vehicle/train/cargo/trolley
	name = "cargo train trolley"
	icon = 'icons/obj/vehicles.dmi'
	icon_state = "cargo_trailer"
	anchored = 0
	passenger_allowed = 0
	locked = 0
	eject_prone_riders = FALSE

	load_item_visible = 1
	load_offset_x = 0
	load_offset_y = 5
	mob_offset_y = 8

/obj/vehicle/train/cargo/trolley/sled
	name = "cargo sled"
	desc = "A rugged cargo sled designed to be hitched behind a snowmobile. Its broad bed can carry cargo."
	icon = 'icons/obj/cargo_sled.dmi'
	icon_state = "cargo_trailer"
	passenger_allowed = TRUE
	buckle_lying = -1
	train_hitch_compatible = FALSE
	var/obj/vehicle/bike/snow/snowmobile

/obj/vehicle/train/cargo/trolley/sled/Destroy()
	if(snowmobile)
		unattach()
	return ..()

/obj/vehicle/train/cargo/trolley/sled/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Click-drag this onto a snowmobile, or a snowmobile onto this, to hitch it. Only one sled can be hitched to a snowmobile."
	. += "It can carry a human passenger."

/obj/vehicle/train/cargo/trolley/sled/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(snowmobile)
		. += SPAN_NOTICE("It is hitched to \the [snowmobile] in the [dir2text(get_dir(src, snowmobile))].")

/obj/vehicle/train/cargo/trolley/sled/mouse_drop_receive(atom/dropped, mob/user, params)
	if(istype(dropped, /obj/vehicle/bike/snow))
		if(use_check_and_message(user))
			return
		attach_to_snowmobile(dropped, user)
		return
	return ..()

/obj/vehicle/train/cargo/trolley/sled/proc/attach_to_snowmobile(obj/vehicle/bike/snow/new_snowmobile, mob/user)
	if(get_dist(src, new_snowmobile) > 1)
		to_chat(user, SPAN_WARNING("\The [src] is too far away from \the [new_snowmobile] to hitch them together."))
		return FALSE
	if(snowmobile || lead)
		to_chat(user, SPAN_WARNING("\The [src] is already hitched to something."))
		return FALSE
	if(tow)
		to_chat(user, SPAN_WARNING("\The [src] cannot be hitched to a snowmobile while it is towing something."))
		return FALSE
	if(new_snowmobile.towed_sled)
		to_chat(user, SPAN_WARNING("\The [new_snowmobile] is already towing a sled."))
		return FALSE

	snowmobile = new_snowmobile
	new_snowmobile.towed_sled = src
	anchored = TRUE
	set_dir(get_dir(src, snowmobile))
	to_chat(user, SPAN_NOTICE("You hitch \the [src] to \the [snowmobile]."))
	playsound(loc, 'sound/items/wrench.ogg', 70, TRUE)
	return TRUE

/obj/vehicle/train/cargo/trolley/sled/unattach(mob/user)
	if(!snowmobile)
		return ..()

	var/obj/vehicle/bike/snow/old_snowmobile = snowmobile
	snowmobile = null
	old_snowmobile.towed_sled = null
	anchored = FALSE
	to_chat(user, SPAN_NOTICE("You unhitch \the [src] from \the [old_snowmobile]."))

/obj/vehicle/train/cargo/trolley/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(train_hitch_compatible)
		. += "You can use a wrench to unlatch this, click-drag to link it to another trolley to tow."
	. += "It can carry crates, large parcels, machinery, and other heavy cargo."

//-------------------------------------------
// Standard procs
//-------------------------------------------
/obj/vehicle/train/cargo/engine/setup_vehicle()
	..()
	setup_engine()

/obj/vehicle/train/cargo/engine/proc/setup_engine()
	cell = new /obj/item/cell/high(src)
	if(ispath(key_type))
		key = new key_type(src)
	var/image/I = new(icon = icon, icon_state = "[icon_state]_overlay", layer = src.layer + 0.2) //over mobs
	AddOverlays(I)
	turn_off()

/obj/vehicle/train/cargo/engine/attack_hand(mob/user)
	if(use_check_and_message(user))
		return
	if(!load || user == load) // no driver, or the user is the driver
		ui_interact(user)
		return
	..()

/obj/vehicle/train/cargo/engine/ui_interact(mob/user, var/datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, tgui_template, capitalize_first_letters(initial(name)), 600, 400)
		ui.open()

/obj/vehicle/train/cargo/engine/ui_data(mob/user)
	var/list/data = list()
	data["is_on"] = on
	data["has_key"] = !!key
	data["has_cell"] = !!cell
	if(cell)
		data["cell_charge"] = cell.percent()
	data["is_towing"] = !!tow
	if(tow)
		data["tow"] = tow.name

	return data

/obj/vehicle/train/cargo/engine/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	if(load && load != usr)
		to_chat(usr, SPAN_WARNING("You can't interact with \the [src] while its in use."))
		return

	switch(action)
		if("toggle_engine")
			turn_on(usr)
			. = TRUE

		if("key")
			remove_key(usr)
			. = TRUE

		if("unlatch")
			if(tow)
				tow.unattach(usr)
				. = TRUE

/obj/vehicle/train/cargo/engine/Move(var/turf/destination)
	if(on && cell.charge < charge_use)
		turn_off()
		update_stats()
		if(load && is_train_head())
			to_chat(load, "The drive motor briefly whines, then drones to a stop.")

	if(is_train_head() && !on)
		return 0

	//space check ~no flying space trains sorry
	if(on && istype(destination, /turf/space))
		return 0

	return ..()

/obj/vehicle/train/cargo/trolley/attackby(obj/item/attacking_item, mob/user)
	if(open && attacking_item.tool_behaviour == TOOL_WIRECUTTER)
		passenger_allowed = !passenger_allowed
		user.visible_message(SPAN_NOTICE("[visual_actor(user)] [passenger_allowed ? "cuts" : "mends"] a cable in [src]."),
								SPAN_NOTICE("You [passenger_allowed ? "cut" : "mend"] the load limiter cable."))
	else
		..()

/obj/vehicle/train/cargo/engine/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, key_type))
		if(!key)
			user.drop_from_inventory(attacking_item, src)
			key = attacking_item // put the key in the ignition
			to_chat(user, SPAN_NOTICE("You slide \the [attacking_item] into \the [src]\s ignition."))
			playsound(src, 'sound/machines/vehicles/key_in.ogg', 50, FALSE)
		else
			to_chat(user, SPAN_NOTICE("There is already a key in \the [src]\s ignition."))
		return
	..()

// Cargo trains are open topped, but protected sections can intercept shots aimed at their rider.
// You can always shoot the vehicle itself directly.
/obj/vehicle/train/cargo/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	if (buckled && hitting_projectile.original == buckled)
		if (!prob(protection_percent))
			return buckled.bullet_act(arglist(args))
	return ..()

/obj/vehicle/train/cargo/update_icon()
	if(open)
		icon_state = initial(icon_state) + "_open"
	else
		icon_state = initial(icon_state)

/obj/vehicle/train/cargo/trolley/insert_cell(var/obj/item/cell/C, var/mob/living/carbon/human/H)
	return

/obj/vehicle/train/cargo/engine/insert_cell(var/obj/item/cell/C, var/mob/living/carbon/human/H)
	..()
	update_stats()

/obj/vehicle/train/cargo/engine/remove_cell(var/mob/living/carbon/human/H)
	..()
	update_stats()

/obj/vehicle/train/cargo/engine/Collide(atom/Obstacle)
	var/obj/structure/machinery/door/D = Obstacle
	var/mob/living/carbon/human/H = load
	if(istype(D) && istype(H))
		H.Collide(D)		//a little hacky, but hey, it works, and respects access rights

	. = ..()

/obj/vehicle/train/cargo/trolley/Collide(atom/Obstacle)
	if(!lead)
		return //so people can't knock others over by pushing a trolley around
	. = ..()

//-------------------------------------------
// Train procs
//-------------------------------------------
/obj/vehicle/train/cargo/engine/turn_on(var/mob/user)
	if(!key)
		audible_message("\The [src] whirrs, but the lack of a key causes it to shut down.", audible_message_flags = LOCAL_MESSAGE)
		return
	if(!on)
		..()
		to_chat(user, SPAN_NOTICE("You turn on \the [src]\s ignition."))
		playsound(src, 'sound/machines/vehicles/button.ogg', 50, FALSE)
		addtimer(CALLBACK(GLOBAL_PROC, GLOBAL_PROC_REF(playsound), src, 'sound/machines/vehicles/start.ogg', 50, FALSE), 1 SECONDS)
	else
		turn_off(user)
	update_stats()

/obj/vehicle/train/cargo/engine/turn_off(var/mob/user)
	..()
	to_chat(user, SPAN_NOTICE("You turn off \the [src]\s ignition."))
	playsound(src, 'sound/machines/vehicles/button.ogg', 50, FALSE)

/obj/vehicle/train/cargo/RunOver(var/mob/living/carbon/human/H)
	if(HAS_TRAIT(H, TRAIT_LEANING))
		return FALSE
	if(H.mob_size > max_runover_size)
		collide_with_oversized_mob(H)
		return FALSE

	var/list/parts = list(BP_HEAD, BP_CHEST, BP_L_LEG, BP_R_LEG, BP_L_ARM, BP_R_ARM)

	H.apply_effects(5, 5)
	for(var/i = 0, i < rand(1,5), i++)
		var/def_zone = pick(parts)
		H.apply_damage(rand(5,10), DAMAGE_BRUTE, def_zone)
	return TRUE

/obj/vehicle/train/cargo/trolley/RunOver(var/mob/living/carbon/human/H)
	if(!..())
		return
	if(HAS_TRAIT(H, TRAIT_LEANING))
		return
	attack_log += "\[[time_stamp()]\] <span class='warning'>ran over [H.name] ([H.ckey])</span>"

/obj/vehicle/train/cargo/engine/RunOver(var/mob/living/carbon/human/H)
	if(!..())
		return

	if(HAS_TRAIT(H, TRAIT_LEANING))
		return

	if(is_train_head() && istype(load, /mob/living/carbon/human))
		var/mob/living/carbon/human/D = load
		to_chat(D, SPAN_DANGER("You ran over [H]!"))
		visible_message(SPAN_DANGER("\The [src] ran over [visual_actor(H)]!"), visible_message_flags = LOCAL_MESSAGE)
		attack_log += "\[[time_stamp()]\] <span class='warning'>ran over [H.name] ([H.ckey]), driven by [D.name] ([D.ckey])</span>"
		msg_admin_attack("[D.name] ([D.ckey]) ran over [H.name] ([H.ckey]). (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[src.x];Y=[src.y];Z=[src.z]'>JMP</a>)",ckey=key_name(D),ckey_target=key_name(H))
	else
		attack_log += "\[[time_stamp()]\] <span class='warning'>ran over [H.name] ([H.ckey])</span>"


//-------------------------------------------
// Interaction procs
//-------------------------------------------
/obj/vehicle/train/cargo/engine/relaymove(mob/user, direction)
	if(user != load)
		return 0

	if(user.restrained() || user.incapacitated())
		return 0

	if(is_train_head())
		if(direction == REVERSE_DIR(dir) && tow)
			//Allow the engine to rotate, but only if there's not another piece in the new direction
			//Basically, to allow the first rotation at spawn to align with the rest of the convoy, without it being a CBT
			if(!(locate(/obj/vehicle/train) in get_step(src, direction)))
				set_dir(direction)
			return 0
		if(Move(get_step(src, direction)))
			return 1
		return 0
	else
		return ..()

/obj/vehicle/train/cargo/engine/CtrlClick(mob/user)
	if(load && load != user)
		to_chat(user, SPAN_WARNING("You can't interact with \the [src] while it's in use."))
		return
	var/list/options = list(
		"Toggle Ignition" = image(src, "train_keys"),
		"Toggle Latching" = image(src, "cargo_trailer", NORTH)
	)
	var/chosen_option = show_radial_menu(user, src, options, radius = 42, require_near = TRUE, tooltips = TRUE)
	if (!chosen_option)
		return
	switch(chosen_option)
		if("Toggle Ignition")
			turn_on(user)
		if("Toggle Latching")
			if(tow)
				tow.unattach(user)
			else
				var/obj/vehicle/train/cargo/trolley/nearby_trolley = locate() in orange(src, 1)
				if(nearby_trolley)
					src.latch(nearby_trolley)

/obj/vehicle/train/cargo/engine/AltClick(var/mob/user)
	if(Adjacent(user))
		remove_key(user)
	else
		return ..()


/obj/vehicle/train/cargo/engine/proc/remove_key(var/mob/user)
	if(!key)
		to_chat(usr, SPAN_WARNING("\The [src] doesn't have a key inserted!"))
		return
	if(load && load != usr)
		to_chat(usr, SPAN_WARNING("You can't remove \the [key] from \the [src] while it's in use."))
		return
	to_chat(user, SPAN_NOTICE("You take out \the [key] out of \the [src]\s ignition."))
	playsound(src, 'sound/machines/vehicles/key_out.ogg', 50, FALSE)
	if(on)
		turn_off()

	user.put_in_hands(key)
	key = null

//-------------------------------------------
// Loading/unloading procs
//-------------------------------------------
/obj/vehicle/train/cargo/trolley/load(var/atom/movable/C)
	if(ismob(C) && !passenger_allowed)
		return 0
	if(!istype(C,/obj/structure/machinery) && !istype(C,/obj/structure/closet) && !istype(C,/obj/structure/largecrate) && !istype(C,/obj/structure/bigDelivery) && !istype(C,/obj/structure/reagent_dispensers) && !istype(C,/obj/structure/ore_box) && !istype(C, /mob/living/carbon/human))
		return 0

	//if there are any items you don't want to be able to interact with, add them to this check
	// ~no more shielded, emitter armed death trains
	if(istype(C, /obj/structure/machinery))
		if(load)
			return FALSE
		load_object(C)
		return !isnull(load)
	return ..()

/obj/vehicle/train/cargo/engine/load(var/atom/movable/C)
	if(!istype(C, /mob/living/carbon/human))
		return 0

	return ..()

//Load the object "inside" the trolley and add an overlay of it.
//This prevents the object from being interacted with until it has
// been unloaded. A dummy object is loaded instead so the loading
// code knows to handle it correctly.
/obj/vehicle/train/cargo/trolley/proc/load_object(var/atom/movable/C)
	if(!isturf(C.loc)) //To prevent loading things from someone's inventory, which wouldn't get handled properly.
		return 0
	if(load || C.anchored)
		return 0

	var/datum/vehicle_dummy_load/dummy_load = new()
	load = dummy_load

	if(!load)
		return
	dummy_load.actual_load = C
	C.forceMove(src)

	if(load_item_visible)
		var/mutable_appearance/MA = new(C)
		MA.pixel_x += load_offset_x
		MA.pixel_y += load_offset_y
		MA.layer = VEHICLE_LOAD_LAYER

		AddOverlays(MA)

/obj/vehicle/train/cargo/trolley/unload(var/mob/user, var/direction)
	if(istype(load, /datum/vehicle_dummy_load))
		var/datum/vehicle_dummy_load/dummy_load = load
		load = dummy_load.actual_load
		dummy_load.actual_load = null
		qdel(dummy_load)
		ClearOverlays()
	..()

//-------------------------------------------------------
// Stat update procs
//
// Update the trains stats for speed calculations.
// The longer the train, the slower it will go. car_limit
// sets the max number of cars one engine can pull at
// full speed. Adding more cars beyond this will slow the
// train proportionate to the length of the train. Adding
// more engines increases this limit by car_limit per
// engine.
//-------------------------------------------------------
/obj/vehicle/train/cargo/engine/update_car(var/train_length, var/active_engines)
	src.train_length = train_length
	src.active_engines = active_engines

	//Update move delay
	if(!is_train_head() || !on)
		move_delay = initial(move_delay)		//so that engines that have been turned off don't lag behind
	else
		move_delay = max(0, (-car_limit * active_engines) + train_length - active_engines)	//limits base overweight so you cant overspeed trains
		move_delay *= (1 / max(1, active_engines)) * 2 										//overweight penalty (scaled by the number of engines)
		move_delay += GLOB.config.walk_speed 													//base reference speed
		move_delay *= GLOB.config.vehicle_delay_multiplier												//makes cargo trains 10% slower than running when not overweight
		move_delay -= 1


/obj/vehicle/train/cargo/trolley/update_car(var/train_length, var/active_engines)
	src.train_length = train_length
	src.active_engines = active_engines

	if(!lead && !tow)
		anchored = 0
	else
		anchored = 1
