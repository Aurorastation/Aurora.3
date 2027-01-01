/obj/structure/machinery/fusion_fuel_injector
	name = "fuel injector"
	icon = 'icons/obj/machinery/fusion.dmi'
	icon_state = "injector0"
	density = TRUE
	anchored = FALSE
	req_access = list(/datum/access/horizon/engine::id)
	idle_power_usage = 10
	active_power_usage = 500

	var/fuel_usage = 0.001
	var/initial_id_tag
	var/injecting = 0
	var/obj/item/fuel_assembly/cur_assembly
	var/injection_rate = 1

/obj/structure/machinery/fusion_fuel_injector/Initialize()
	AddComponent(/datum/component/local_network_member, initial_id_tag)
	. = ..()

/obj/structure/machinery/fusion_fuel_injector/Destroy()
	if(cur_assembly)
		cur_assembly.dropInto(loc)
		cur_assembly = null
	. = ..()

/obj/structure/machinery/fusion_fuel_injector/mapped
	anchored = TRUE

/obj/structure/machinery/fusion_fuel_injector/process()
	if(injecting)
		if(!operable())
			StopInjecting()
		else
			Inject()

/obj/structure/machinery/fusion_fuel_injector/attackby(obj/item/attacking_item, mob/user)

	if(attacking_item.tool_behaviour == TOOL_MULTITOOL)
		var/datum/component/local_network_member/fusion = GetComponent(/datum/component/local_network_member)
		fusion.get_new_tag(user)
		return

	if(istype(attacking_item, /obj/item/fuel_assembly))
		if(injecting)
			to_chat(user, SPAN_WARNING("Shut \the [src] off before playing with the fuel rod!"))
			return
		if(!user.unEquip(attacking_item, 0, src))
			return
		if(cur_assembly)
			visible_message(SPAN_NOTICE("\The [visual_actor(user)] swaps \the [src]'s [cur_assembly] for \a [attacking_item]."), visible_message_flags = LOCAL_MESSAGE)
		else
			visible_message(SPAN_NOTICE("\The [visual_actor(user)] inserts \a [attacking_item] into \the [src]."), visible_message_flags = LOCAL_MESSAGE)
		if(cur_assembly)
			cur_assembly.dropInto(loc)
			user.put_in_hands(cur_assembly)
		cur_assembly = attacking_item
		return

	if(attacking_item.tool_behaviour == TOOL_WELDER)
		if(injecting)
			to_chat(user, SPAN_WARNING("Shut \the [src] off first!"))
			return
		anchored = !anchored
		playsound(src.loc, 'sound/items/Welder.ogg', 75, 1)
		if(anchored)
			user.visible_message("\The [visual_actor(user)] secures \the [src] to the floor.")
		else
			user.visible_message("\The [visual_actor(user)] unsecures \the [src] from the floor.")
		return

	return ..()

/obj/structure/machinery/fusion_fuel_injector/attack_hand(mob/user)
	. = ..()
	if(.)
		return

	if(injecting)
		to_chat(user, SPAN_WARNING("Shut \the [src] off before playing with the fuel rod!"))
		return TRUE

	if(cur_assembly)
		if(istype(user, /mob/living/silicon/robot))
			var/mob/living/silicon/robot/R = user
			var/active_module = R.get_active_hand()
			if(istype(active_module, /obj/item/gripper))
				return TRUE
		cur_assembly.dropInto(loc)
		user.put_in_hands(cur_assembly)
		visible_message(SPAN_NOTICE("\The [visual_actor(user)] removes \the [cur_assembly] from \the [src]."), visible_message_flags = LOCAL_MESSAGE)
		cur_assembly = null
		return TRUE
	else
		to_chat(user, SPAN_WARNING("There is no fuel rod in \the [src]."))
		return TRUE

/obj/structure/machinery/fusion_fuel_injector/proc/BeginInjecting()
	if(!injecting && cur_assembly)
		icon_state = "injector1"
		injecting = 1
		update_use_power(POWER_USE_IDLE)

/obj/structure/machinery/fusion_fuel_injector/proc/StopInjecting()
	if(injecting)
		injecting = 0
		icon_state = "injector0"
		update_use_power(POWER_USE_OFF)

/obj/structure/machinery/fusion_fuel_injector/proc/Inject()
	if(!injecting)
		return
	if(cur_assembly)
		var/amount_left = 0
		for(var/reagent in cur_assembly.rod_quantities)
			if(cur_assembly.rod_quantities[reagent] > 0)
				var/amount = cur_assembly.rod_quantities[reagent] * fuel_usage * injection_rate
				if(amount < 1)
					amount = 1
				amount = min(amount, cur_assembly.rod_quantities[reagent])
				var/obj/effect/accelerated_particle/A = new/obj/effect/accelerated_particle(get_turf(src), dir)
				A.particle_type = reagent
				A.additional_particles = amount
				A.move(1)
				if(cur_assembly)
					cur_assembly.rod_quantities[reagent] -= amount
					amount_left += cur_assembly.rod_quantities[reagent]
		if(cur_assembly)
			if(cur_assembly.initial_amount > 0)
				cur_assembly.percent_depleted = amount_left / cur_assembly.initial_amount
			else
				cur_assembly.percent_depleted = 0
				StopInjecting()
		flick("injector-emitting",src)
	else
		StopInjecting()

/obj/structure/machinery/fusion_fuel_injector/verb/rotate_clock()
	set category = "Object"
	set name = "Rotate Generator (Clockwise)"
	set src in view(1)

	if (usr.incapacitated() || usr.restrained()  || anchored)
		return

	src.dir = turn(src.dir, -90)

/obj/structure/machinery/fusion_fuel_injector/verb/rotate_anticlock()
	set category = "Object"
	set name = "Rotate Generator (Counter-clockwise)"
	set src in view(1)

	if (usr.incapacitated() || usr.restrained()  || anchored)
		return

	src.dir = turn(src.dir, 90)
