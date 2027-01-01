#define POWER_INACTIVE 0
#define POWER_STARTING 1
#define POWER_ACTIVE 2

/obj/structure/machinery/shieldwallgen
	name = "shield wall generator"
	desc = "A portable shield generator, capable of casting a shield to another powered generator in range."
	icon = 'icons/obj/machinery/shielding.dmi'
	icon_state = "shieldwalloff"
	anchored = FALSE
	density = TRUE
	req_access = list(/datum/access/horizon/engine_equip::id)
	/// Range at which it can pair with another shield wall generator (must be this many spaces BETWEEN THEM at maximum)
	var/range = 9
	var/power_state = FALSE
	var/is_powered = FALSE
	var/locked = TRUE
	var/storedpower = 0
	obj_flags = OBJ_FLAG_CONDUCTABLE

	//There have to be at least two posts, so these are effectively doubled

	///How much power is drawn from powernet. Increase this to allow the generator to sustain longer shields, at the cost of more power draw.
	var/power_draw = 200 KILO WATTS
	var/max_stored_power = 1000 KILO WATTS
	/// Draws directly from power net. Does not use APC power.
	use_power = POWER_USE_OFF

/obj/structure/machinery/shieldwallgen/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "A shield wall generator can pair with another from up to <b>[range]</b> tiles away (maximum wall length of <b>[range - 1]</b>)."
	. += "ALT-click the [src] to lock or unlock it (if you have the appropriate ID access)."

/obj/structure/machinery/shieldwallgen/active
	power_state = POWER_STARTING
	is_powered = TRUE
	anchored = TRUE
	locked = FALSE
	icon_state = "shieldwallon"
	storedpower = 9000000

/obj/structure/machinery/shieldwallgen/update_icon()
	ClearOverlays()
	if(power_state >= POWER_STARTING)
		icon_state = "shieldwallon"
	else
		icon_state = "shieldwalloff"
	if(anchored)
		AddOverlays("+bolts")

/obj/structure/machinery/shieldwallgen/attack_hand(mob/user)
	. = ..()
	if(!anchored)
		to_chat(user, SPAN_WARNING("The shield generator needs to be firmly secured to the floor first."))
		return TRUE
	if(locked && !issilicon(user))
		playsound(src, 'sound/machines/terminal/terminal_error.ogg', 25, FALSE)
		balloon_alert(user, "locked!")
		return TRUE
	if(!is_powered)
		to_chat(user, SPAN_WARNING("The shield generator needs to be powered by wire underneath."))
		return TRUE

	if(power_state >= POWER_STARTING)
		power_state = POWER_INACTIVE
		user.visible_message("<b>[visual_actor(user)]</b> turns \the [src] off.", SPAN_NOTICE("You turn off \the [src]."), SPAN_NOTICE("You hear a heavy droning fade out."))
		alldir_cleanup()
	else
		power_state = POWER_STARTING
		user.visible_message("<b>[visual_actor(user)]</b> turns \the [src] on.", SPAN_NOTICE("You turn on \the [src]."), SPAN_NOTICE("You hear a heavy droning start up."))
	update_icon()
	add_fingerprint(user)

/obj/structure/machinery/shieldwallgen/proc/power(seconds_per_tick = 1)
	if(!anchored)
		is_powered = FALSE
		return FALSE
	var/turf/T = loc
	if(!istype(T))
		is_powered = FALSE
		return FALSE

	var/obj/structure/cable/C = T.get_cable_node()
	var/datum/powernet/PN
	if(C)
		PN = C.powernet // find the powernet of the connected cable

	if(!PN)
		is_powered = FALSE
		return FALSE

	var/shieldload = between(500, max_stored_power - storedpower, (power_draw*seconds_per_tick))	//what we try to draw
	shieldload = POWERNET_POWER_DRAW(PN, shieldload) //what we actually get
	DRAW_FROM_POWERNET(PN, shieldload)
	storedpower += shieldload

	//If we're still in the red, then there must not be enough available power to cover our load.
	if(storedpower <= 0)
		is_powered = FALSE
		return FALSE

	is_powered = TRUE	// IVE GOT THE POWER!
	return TRUE

/obj/structure/machinery/shieldwallgen/process(seconds_per_tick)
	power(seconds_per_tick)
	if(is_powered)
		storedpower -= (2500 * seconds_per_tick)

	storedpower = clamp(storedpower, 0, max_stored_power)

	if(power_state == POWER_STARTING)
		if(!anchored)
			power_state = POWER_INACTIVE
			return
		addtimer(CALLBACK(src, PROC_REF(setup_field), 1), 1)
		addtimer(CALLBACK(src, PROC_REF(setup_field), 2), 2)
		addtimer(CALLBACK(src, PROC_REF(setup_field), 3), 4)
		addtimer(CALLBACK(src, PROC_REF(setup_field), 4), 8)
		power_state = POWER_ACTIVE

	if(power_state >= POWER_STARTING)
		if(!is_powered)
			visible_message(SPAN_WARNING("\The [src] shuts down due to a lack of power."), blind_message = SPAN_NOTICE("You hear a heavy droning fade out."), visible_message_flags = LOCAL_MESSAGE)
			power_state = POWER_INACTIVE
			update_icon()
			alldir_cleanup()

/obj/structure/machinery/shieldwallgen/proc/setup_field(var/NSEW)
	var/turf/T = loc
	var/turf/T2 = loc
	var/obj/structure/machinery/shieldwallgen/G
	var/steps = 0
	var/oNSEW = 0

	if(!NSEW)//Make sure its ran right
		return

	oNSEW = REVERSE_DIR(NSEW)

	for(var/dist = 0, dist <= range, dist++) // checks out to 8 tiles away for another generator
		T = get_step(T2, NSEW)
		T2 = T
		steps += 1
		if(locate(/obj/structure/machinery/shieldwallgen) in T)
			G = (locate(/obj/structure/machinery/shieldwallgen) in T)
			steps -= 1
			if(!G.power_state)
				return
			G.cleanup(oNSEW)
			break

	if(isnull(G))
		return

	T2 = loc

	for(var/dist = 0, dist < steps, dist++) // creates each field tile
		var/field_dir = get_dir(T2, get_step(T2, NSEW))
		T = get_step(T2, NSEW)
		T2 = T
		var/obj/shieldwall/CF = new /obj/shieldwall/(T, src, G) //(ref to this gen, ref to connected gen)
		CF.set_dir(field_dir)

/obj/structure/machinery/shieldwallgen/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(power_state)
			to_chat(user, SPAN_WARNING("You cannot unsecure \the [src] while it's active."))
			return
		if(attacking_item.use_tool(src, user, 1 SECONDS, volume = 50))
			anchored = !anchored
			add_fingerprint(user)
			var/others_msg = anchored ? "<b>[visual_actor(user)]</b> secures the external reinforcing bolts to the floor." : "<b>[visual_actor(user)]</b> unsecures the external reinforcing bolts."
			var/self_msg = anchored ? "You secure the external reinforcing bolts to the floor." : "You unsecure the external reinforcing bolts."
			user.visible_message(others_msg, SPAN_NOTICE(self_msg), SPAN_NOTICE("You hear a ratcheting noise."))
			update_icon()
			return
	return ..()

/obj/structure/machinery/shieldwallgen/AltClick(mob/user)
	if(Adjacent(user))
		add_fingerprint(user)
		if(allowed(user))
			locked = !locked
			if(locked)
				playsound(src, 'sound/machines/terminal/terminal_button03.ogg', 35, FALSE)
			else
				playsound(src, 'sound/machines/terminal/terminal_button01.ogg', 35, FALSE)
			balloon_alert(user, locked ? "locked" : "unlocked")
		else
			playsound(src, 'sound/machines/terminal/terminal_error.ogg', 25, FALSE)
			balloon_alert(user, "access denied!")
		return

/obj/structure/machinery/shieldwallgen/proc/alldir_cleanup()
	for(var/dir in list(NORTH, SOUTH, EAST, WEST))
		cleanup(dir)

/obj/structure/machinery/shieldwallgen/proc/cleanup(var/NSEW)
	var/obj/shieldwall/F
	var/obj/structure/machinery/shieldwallgen/G
	var/turf/T = loc
	var/turf/T2 = loc

	for(var/dist = 0, dist <= 9, dist++) // checks out to 8 tiles away for fields
		T = get_step(T2, NSEW)
		T2 = T
		if(locate(/obj/shieldwall) in T)
			F = (locate(/obj/shieldwall) in T)
			qdel(F)

		if(locate(/obj/structure/machinery/shieldwallgen) in T)
			G = (locate(/obj/structure/machinery/shieldwallgen) in T)
			if(!G.power_state)
				break

/obj/structure/machinery/shieldwallgen/Destroy()
	alldir_cleanup()
	return ..()

/obj/structure/machinery/shieldwallgen/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	storedpower -= 400 * hitting_projectile.get_structure_damage()
	if(power_state >= POWER_STARTING)
		visible_message(SPAN_WARNING("\The [src]'s shielding sparks as \the [hitting_projectile] hits it!"), visible_message_flags = LOCAL_MESSAGE)

/obj/shieldwall
	name = "energy shield"
	desc = "An energy shield."
	icon = 'icons/effects/effects.dmi'
	icon_state = "shieldwall"
	anchored = TRUE
	density = TRUE
	unacidable = TRUE
	light_range = 3
	light_color = LIGHT_COLOR_BLUE
	var/needs_power = FALSE
	var/power_state = POWER_STARTING
	var/delay = 5
	var/last_active
	var/mob/U
	var/obj/structure/machinery/shieldwallgen/gen_primary
	var/obj/structure/machinery/shieldwallgen/gen_secondary
	var/power_usage = 2500	//how much power it takes to sustain the shield
	var/generate_power_usage = 7500	//how much power it takes to start up the shield

/obj/shieldwall/Initialize(mapload, var/obj/structure/machinery/shieldwallgen/A, var/obj/structure/machinery/shieldwallgen/B)
	. = ..()
	update_nearby_tiles()
	gen_primary = A
	gen_secondary = B
	if(A?.power_state && B?.power_state)
		needs_power = TRUE
		A.storedpower -= generate_power_usage / 2
		B.storedpower -= generate_power_usage / 2
		START_PROCESSING(SSprocessing, src)
	else
		qdel(src) //need at least two generator posts

/obj/shieldwall/Destroy()
	update_nearby_tiles()
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/obj/shieldwall/attack_hand(mob/user)
	SHOULD_CALL_PARENT(FALSE)
	to_chat(user, SPAN_WARNING("\The [src] pushes you back as you try to touch it."))

/obj/shieldwall/process()
	if(needs_power)
		if(!gen_primary || !gen_secondary)
			qdel(src)
			return

		if(!gen_primary.power_state || !gen_secondary.power_state)
			qdel(src)
			return

		gen_primary.storedpower -= power_usage / 2
		gen_secondary.storedpower -= power_usage / 2

/obj/shieldwall/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	. = ..()
	if(. != BULLET_ACT_HIT)
		return .

	if(needs_power)
		var/obj/structure/machinery/shieldwallgen/G
		if(prob(50))
			G = gen_primary
		else
			G = gen_secondary
		visible_message(SPAN_WARNING("\The [src] wobbles precariously as \the [hitting_projectile] impacts it!"), visible_message_flags = LOCAL_MESSAGE)
		G.storedpower -= 400 * hitting_projectile.get_structure_damage()

/obj/shieldwall/ex_act(severity)
	if(needs_power)
		var/obj/structure/machinery/shieldwallgen/G
		switch(severity)
			if(1.0) //big boom
				if(prob(50))
					G = gen_primary
				else
					G = gen_secondary
				G.storedpower -= 120000

			if(2.0) //medium boom
				if(prob(50))
					G = gen_primary
				else
					G = gen_secondary
				G.storedpower -= 30000

			if(3.0) //lil boom
				if(prob(50))
					G = gen_primary
				else
					G = gen_secondary
				G.storedpower -= 12000

/obj/shieldwall/CanPass(atom/movable/mover, turf/target, height=0, air_group=0)
	if(air_group || (height==0))
		return TRUE
	if(mover?.movement_type & PHASING)
		return TRUE
	if(istype(mover) && mover.pass_flags & PASSGLASS)
		return prob(20)
	else
		if(istype(mover, /obj/projectile))
			return prob(10)
		else
			return !density


#undef POWER_INACTIVE
#undef POWER_STARTING
#undef POWER_ACTIVE
