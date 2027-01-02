#define EMITTER_LOOSE 0
#define EMITTER_BOLTED 1
#define EMITTER_WELDED 2

/obj/structure/machinery/power/emitter
	name = "emitter"
	desc = "It is a heavy duty industrial laser."
	desc_extended = "A standard heavy duty laser emitter. As the name implies it fires very high energy laser beams in the targeted direction. There is a big warning label printed on the top panel:\"WARNING: RISK OF DEATH. \
	USE ONLY BY TRAINED PERSONNEL.\" as well as: \"AIM EMITTER AT DESIGNATED TARGET. CHECK DIRECTION WITH DIRECTION INDICATOR. ACTIVATE AND STAND BACK.\""
	icon = 'icons/obj/emitter.dmi'
	icon_state = "emitter"
	anchored = FALSE
	density = TRUE
	req_access = list(/datum/access/horizon/engine_equip::id)
	obj_flags = OBJ_FLAG_ROTATABLE | OBJ_FLAG_SIGNALER
	var/id
	/// Uses powernet power, not APC power.
	use_power = POWER_USE_OFF
	/// 30 kW laser. I guess that means 30 kJ per shot.
	active_power_usage = 30000

	var/active = FALSE
	var/powered = FALSE
	var/fire_delay = 100
	var/max_burst_delay = 100
	var/min_burst_delay = 20
	var/burst_shots = 3
	var/last_shot = 0
	var/shot_number = 0
	var/shot_counter = 0
	var/state = EMITTER_LOOSE
	var/locked = FALSE
	var/reactor_tuned = FALSE
	/// Special emitters notify admins if something happens to them, to prevent grief.
	var/special_emitter = FALSE

	var/_wifi_id
	var/datum/wifi/receiver/button/emitter/wifi_receiver

	var/datum/effect_system/sparks/spark_system

/obj/structure/machinery/power/emitter/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Standing next to \the [src] and examining it will let you see how many shots it has fired since last being turned on."
	. += "Using an Engineering ID on \the [src] will toggle its control locks."
	. += "You can attach a signaler to \the [src] to remotely toggle it on and off (so long as its controls are not locked)."

/obj/structure/machinery/power/emitter/assembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	switch(state)
		if(EMITTER_LOOSE)
			. += "\The [src] must first have its <b>anchoring bolts</b> secured."
		if(EMITTER_BOLTED)
			. += "\The [src] must be <b>welded</b> securely to the floor before it can be fired."

/obj/structure/machinery/power/emitter/disassembly_hints(mob/user, distance, is_adjacent)
	. += ..()
	switch(state)
		if(EMITTER_BOLTED)
			. += "\The [src] must have its <b>anchoring bolts</b> unsecured from the floor before it can be moved again."
		if(EMITTER_WELDED)
			. += "\The [src] must first be <b>unwelded</b> before its anchoring bolts can be unsecured."

/obj/structure/machinery/power/emitter/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(state == EMITTER_WELDED)
		. += SPAN_WARNING("\The [src] is bolted and welded to the floor, and ready to fire.")
	if(is_adjacent)
		. += SPAN_NOTICE("The shot counter display reads: [shot_counter] shots.")
	. += "Its controls are currently [locked ? "locked" : "unlocked"]."

/obj/structure/machinery/power/emitter/antagonist_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Emagging this will both disable the locking mechanism and put its capacitor and firing mechanisms into overdrive!"

/obj/structure/machinery/power/emitter/Destroy()
	if(special_emitter)
		message_admins("Emitter deleted at ([x],[y],[z] - <A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[x];Y=[y];Z=[z]'>JMP</a>)",0,1)
		log_game("Emitter deleted at ([x],[y],[z])")

	QDEL_NULL(wifi_receiver)
	QDEL_NULL(spark_system)
	QDEL_NULL(signaler)
	return ..()

/obj/structure/machinery/power/emitter/examine(mob/user, distance, is_adjacent, infix, suffix, show_extended)
	. = ..()
	var/skill_level = GET_SKILL_LEVEL(user, REACTOR_SYSTEMS_SKILL_COMPONENT)
	if(isnull(skill_level) || skill_level >= SKILL_LEVEL_TRAINED)
		var/list/issues = list()
		if(!locked)
			issues += "access lock disengaged"
		if(state != EMITTER_WELDED)
			issues += "not welded to floor"
		if(length(issues))
			. += SPAN_WARNING("<b>Reactor Inspection:</b> Tampering/setup issue detected ([jointext(issues, ", ")]).")

/obj/structure/machinery/power/emitter/AltClick(mob/user)
	var/tune_result = attempt_skill_tuning(user, REACTOR_SYSTEMS_SKILL_COMPONENT, reactor_tuned, "aligning the focusing lenses of", "\the [src] for 15% lower power draw")
	if(isnull(tune_result))
		return ..()
	if(tune_result && !reactor_tuned)
		reactor_tuned = TRUE
		change_power_consumption(round(initial(active_power_usage) * 0.85), POWER_USE_ACTIVE)
	return TRUE

/obj/structure/machinery/power/emitter/Initialize()
	. = ..()
	spark_system = bind_spark(src, 5, GLOB.alldirs)
	if(state == EMITTER_WELDED && anchored)
		connect_to_network()
		if(_wifi_id)
			wifi_receiver = new(_wifi_id, src)

/obj/structure/machinery/power/emitter/update_icon()
	ClearOverlays()
	if(active && powernet && POWER_AVAIL(src))
		AddOverlays(emissive_appearance(icon, "[icon_state]_lights", src))
		AddOverlays("[icon_state]_lights")
	if(anchored)
		AddOverlays("+bolts")
		if(state == 2)
			AddOverlays("+welding")
			var/image/lights_image = image(icon, null, "+lights")
			SET_PLANE_EXPLICIT(lights_image, ABOVE_LIGHTING_PLANE, src)
			AddOverlays(lights_image)

/obj/structure/machinery/power/emitter/attack_hand(mob/user)
	. = ..()
	add_fingerprint(user)
	var/max_engineering_skill = \
		max(astype(user.GetComponent(REACTOR_SYSTEMS_SKILL_COMPONENT), SKILL_COMPONENT)?.skill_level, \
			astype(user.GetComponent(ELECTRICAL_ENGINEERING_SKILL_COMPONENT), SKILL_COMPONENT)?.skill_level)

	if(issilicon(user))
		activate(user)
		return TRUE

	if(max_engineering_skill && max_engineering_skill <= SKILL_LEVEL_TRAINED)
		to_chat(user, SPAN_WARNING("You try to find the switch on \the [src]... How do you even turn this thing on?"))
		if(!do_after(user, 3 SECONDS + 1.5 SECONDS * (SKILL_LEVEL_TRAINED - max_engineering_skill)))
			return
		to_chat(user, SPAN_NOTICE("You finally find the switch!"))
	activate(user)

/obj/structure/machinery/power/emitter/proc/activate(mob/user)
	if(state == EMITTER_WELDED)
		if(!powernet)
			if(user)
				to_chat(user, SPAN_WARNING("\The [src] isn't connected to a powered wire."))
			return TRUE
		if(!locked)
			if(active)
				active = FALSE
				if(user)
					to_chat(user, SPAN_NOTICE("You deactivate \the [src]."))
					if(special_emitter)
						message_admins("Emitter turned off by [key_name_admin(user, user.client)](<A href='byond://?_src_=holder;adminmoreinfo=[REF(user)]'>?</A>) in ([x],[y],[z] - <A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[x];Y=[y];Z=[z]'>JMP</a>)",0,1)
						log_game("Emitter turned off by [user.ckey]([user]) in ([x],[y],[z])")
						investigate_log("turned <span class='warning'>off</span> by [user.key]","singulo")
			else
				active = TRUE
				shot_number = 0
				shot_counter = 0
				fire_delay = 100
				if(user)
					to_chat(user, SPAN_NOTICE("You activate \the [src]."))
					if(special_emitter)
						message_admins("Emitter turned on by [key_name_admin(user, user.client)](<A href='byond://?_src_=holder;adminmoreinfo=[REF(user)]'>?</A>) in ([x],[y],[z] - <A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[x];Y=[y];Z=[z]'>JMP</a>)",0,1)
						log_game("Emitter turned on by [user.ckey]([user]) in ([x],[y],[z])")
						investigate_log("turned <font color='green'>on</font> by [user.key]","singulo")
			update_icon()
		else
			if(user)
				to_chat(user, SPAN_WARNING("The controls are locked!"))
	else
		if(user)
			to_chat(user, SPAN_WARNING("\The [src] needs to be firmly secured to the floor first."))
		return TRUE

/obj/structure/machinery/power/emitter/emp_act(severity)
	. = ..()

	activate(null)
	return TRUE

/obj/structure/machinery/power/emitter/process(seconds_per_tick)
	if(stat & (BROKEN))
		return
	if(state != EMITTER_WELDED || (!powernet && active_power_usage))
		active = FALSE
		update_icon()
		return
	if(((last_shot + fire_delay) <= world.time) && active)
		var/actual_load = POWER_DRAW(src, active_power_usage)
		DRAW_POWER(src, actual_load)
		if(actual_load >= active_power_usage) //does the laser have enough power to shoot?
			if(!powered)
				powered = TRUE
				update_icon()
				if(special_emitter)
					investigate_log("regained power and turned <font color='green'>on</font>","singulo")
		else
			if(powered)
				powered = FALSE
				update_icon()
				if(special_emitter)
					investigate_log("lost power and turned <span class='warning'>off</span>","singulo")
			return

		last_shot = world.time
		if (shot_number < burst_shots)
			fire_delay = get_burst_delay()
			shot_number++
		else
			fire_delay = get_rand_burst_delay()
			shot_number = 0

		//need to calculate the power per shot as the emitter doesn't fire continuously.
		var/burst_time = (min_burst_delay + max_burst_delay) / 2 + 2 * (burst_shots - 1)
		var/power_per_shot = active_power_usage * (burst_time / 10) / burst_shots

		playsound(get_turf(src), 'sound/weapons/emitter.ogg', 15, TRUE, extrarange = (MEDIUM_RANGE_SOUND_EXTRARANGE-1))
		if(prob(35))
			spark_system.queue()

		var/obj/projectile/beam/emitter/A = get_emitter_beam()
		A.damage = round(power_per_shot / EMITTER_DAMAGE_POWER_TRANSFER)

		A.preparePixelProjectile(get_step(src, dir), get_turf(src))
		A.fired_from = src
		A.fire()
		shot_counter++

/obj/structure/machinery/power/emitter/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(active)
			to_chat(user, SPAN_WARNING("You cannot unbolt \the [src] while it's active."))
			return
		switch(state)
			if(EMITTER_LOOSE)
				state = EMITTER_BOLTED
				attacking_item.play_tool_sound(get_turf(src), 75)
				user.visible_message(SPAN_NOTICE("\The [user] secures \the [src] to the floor."), \
					SPAN_NOTICE("You secure \the [src]'s external reinforcing bolts to the floor."), \
					SPAN_WARNING("You hear a ratcheting noise."))
				anchored = TRUE
			if(EMITTER_BOLTED)
				state = EMITTER_LOOSE
				attacking_item.play_tool_sound(get_turf(src), 75)
				user.visible_message(SPAN_NOTICE("\The [user] unsecures \the [src]'s reinforcing bolts from the floor."), \
					SPAN_NOTICE("You undo \the [src]'s external reinforcing bolts."), \
					SPAN_WARNING("You hear a ratcheting noise."))
				anchored = FALSE
			if(EMITTER_WELDED)
				to_chat(user, SPAN_WARNING("\The [src] needs to be unwelded from the floor."))
		return

	if(attacking_item.tool_behaviour == TOOL_WELDER)
		var/obj/item/weldingtool/WT = attacking_item
		if(active)
			to_chat(user, SPAN_NOTICE("You cannot unweld \the [src] while it's active."))
			return FALSE
		switch(state)
			if(EMITTER_LOOSE)
				to_chat(user, SPAN_WARNING("\The [src] needs to be wrenched to the floor."))
				return FALSE
			if(EMITTER_BOLTED)
				if(WT.use(0, user))
					playsound(get_turf(src), 'sound/items/welder_pry.ogg', 50, TRUE)
					user.visible_message(SPAN_NOTICE("\The [user] starts to weld \the [src] to the floor."), \
						SPAN_NOTICE("You start to weld \the [src] to the floor."), \
						SPAN_WARNING("You hear the sound of metal being welded."))
					if(attacking_item.use_tool(src, user, 20, volume = 50))
						if(!src || !WT.isOn())
							return FALSE
						state = EMITTER_WELDED
						to_chat(user, SPAN_NOTICE("You weld \the [src] to the floor."))
						connect_to_network()
						return TRUE
				else
					to_chat(user, SPAN_WARNING("You need more welding fuel to complete this task."))
				return FALSE
			if(EMITTER_WELDED)
				if(WT.use(0, user))
					playsound(get_turf(src), 'sound/items/welder_pry.ogg', 50, TRUE)
					user.visible_message(SPAN_NOTICE("\The [user] starts to cut \the [src] free from the floor."), \
						SPAN_NOTICE("You start to cut \the [src] free from the floor."), \
						SPAN_WARNING("You hear the sound of metal being welded."))
					if(attacking_item.use_tool(src, user, 20, volume = 50))
						if(!src || !WT.isOn())
							return FALSE
						state = EMITTER_BOLTED
						to_chat(user, SPAN_NOTICE("You cut \the [src] free from the floor."))
						disconnect_from_network()
						return TRUE
				else
					to_chat(user, SPAN_WARNING("You need more welding fuel to complete this task."))
					return FALSE

	if(attacking_item.GetID())
		if(emagged)
			to_chat(user, SPAN_WARNING("The lock seems to be broken."))
			return FALSE
		if(allowed(user))
			if(active)
				locked = !locked
				playsound(src, 'sound/machines/terminal/terminal_button01.ogg', 35, FALSE)
				balloon_alert(user, locked ? "locked" : "unlocked")
				to_chat(user, SPAN_NOTICE("The controls are now [locked ? "locked." : "unlocked."]"))
				return TRUE
			else
				locked = FALSE //just in case it somehow gets locked
				to_chat(user, SPAN_WARNING("The controls can only be locked when \the [src] is online."))
				return FALSE
		else
			playsound(src, 'sound/machines/terminal/terminal_error.ogg', 25, FALSE)
			balloon_alert(user, "access denied!")
			to_chat(user, SPAN_WARNING("Access denied."))
			return FALSE
	..()
	return

/obj/structure/machinery/power/emitter/emag_act(remaining_charges, mob/user)
	if(!emagged)
		locked = FALSE
		emagged = TRUE
		// Give this boy the buff it deserves. - Geeves
		burst_shots *= 2
		min_burst_delay *= 0.5
		max_burst_delay *= 0.5
		to_chat(user, SPAN_NOTICE("You short out the emitter's locking system, and put its capacitor into overdrive."))
		return TRUE
	else
		to_chat(user, SPAN_WARNING("\The [src] seems to already have been modified."))
		return FALSE

/obj/structure/machinery/power/emitter/do_signaler()
	if(!locked)
		activate(null)
	else
		visible_message("[icon2html(src, viewers(get_turf(src)))] [src] whines, \"Access denied!\"", visible_message_flags = LOCAL_MESSAGE)

/obj/structure/machinery/power/emitter/proc/get_initial_fire_delay()
	return 10 SECONDS

/obj/structure/machinery/power/emitter/proc/get_rand_burst_delay()
	return rand(min_burst_delay, max_burst_delay)

/obj/structure/machinery/power/emitter/proc/get_burst_delay()
	return 0.2 SECONDS // This value doesn't really affect normal emitters, but *does* affect subtypes like the gyrotron that can have very long delays

/obj/structure/machinery/power/emitter/proc/get_emitter_beam()
	return new /obj/projectile/beam/emitter(get_turf(src))

#undef EMITTER_LOOSE
#undef EMITTER_BOLTED
#undef EMITTER_WELDED
