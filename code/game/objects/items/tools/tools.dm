//This file was auto-corrected by findeclaration.exe on 25.5.2012 20:42:32

/* Tools!
 * Note: Multitools are /obj/item/device
 *
 * Contains:
 * 		Wrench
 * 		Screwdriver
 * 		Wirecutters
 * 		Welding Tool
 * 		Crowbar
*		Pipe Wrench
 */

/*
 * Wrench
 */
/obj/item/wrench
	CRAFTING_RECIPE(wrench, list(/obj/item/stack/rods = 1), time = 6, tool = TOOL_HAMMER)
	crafting_category = CRAFTING_CATEGORY_TOOLS
	name = "wrench"
	desc = "An adjustable tool used for gripping and turning nuts or bolts."
	icon = 'icons/obj/tools.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/lefthand_tools.dmi',
		BP_R_HAND = 'icons/mob/items/righthand_tools.dmi',
		)
	icon_state = "wrench"
	item_state = "wrench"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	slot_flags = SLOT_BELT
	force = 18
	throwforce = 7
	w_class = WEIGHT_CLASS_SMALL
	origin_tech = list(TECH_MATERIAL = 1, TECH_ENGINEERING = 1)
	matter = list(MATERIAL_STEEL = 150)
	attack_verb = list("bashed", "battered", "bludgeoned", "whacked")
	usesound = 'sound/items/wrench.ogg'
	surgerysound = 'sound/items/surgery/bonesetter.ogg'
	drop_sound = 'sound/items/drop/wrench.ogg'
	pickup_sound = 'sound/items/pickup/wrench.ogg'
	tool_behaviour = TOOL_WRENCH

/*
 * Screwdriver
 */
/obj/item/screwdriver
	CRAFTING_RECIPE(screwdriver, list(/obj/item/stack/rods = 1), time = 12, tool = TOOL_HAMMER)
	crafting_category = CRAFTING_CATEGORY_TOOLS
	name = "screwdriver"
	desc = "A tool with a flattened or cross-shaped tip that fits into the head of a screw to turn it."
	icon = 'icons/obj/tools.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/lefthand_tools.dmi',
		BP_R_HAND = 'icons/mob/items/righthand_tools.dmi',
		)
	icon_state = "screwdriver"
	item_state = "screwdriver"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	slot_flags = SLOT_BELT | SLOT_EARS
	force = 18
	throwforce = 5
	throw_speed = 3
	throw_range = 5
	w_class = WEIGHT_CLASS_TINY
	matter = list(MATERIAL_STEEL = 75)
	attack_verb = list("stabbed")
	usesound = 'sound/items/Screwdriver.ogg'
	surgerysound = 'sound/items/Screwdriver.ogg'
	drop_sound = 'sound/items/drop/screwdriver.ogg'
	pickup_sound = 'sound/items/pickup/screwdriver.ogg'
	lock_picking_level = 5
	build_from_parts = TRUE
	worn_overlay = "head"
	tool_behaviour = TOOL_SCREWDRIVER

/obj/item/screwdriver/Initialize()
	. = ..()
	if(build_from_parts) //random colors!
		color = pick(COLOR_BLUE, COLOR_RED, COLOR_PURPLE, COLOR_BROWN, COLOR_GREEN, COLOR_CYAN, COLOR_YELLOW)
		AddOverlays(overlay_image(icon, "[initial(icon_state)]_[worn_overlay]", flags=RESET_COLOR))

/obj/item/screwdriver/update_icon()
	var/matrix/tf = matrix()
	var/obj/item/storage/S = loc
	if(istype(S, /obj/item/storage) && !S.storage_slots)
		tf.Turn(-90) //Vertical for storing compactly
		tf.Translate(-1, 0) //Could do this with pixel_x but let's just update the appearance once.
	transform = tf

/obj/item/screwdriver/get_belt_overlay()
	var/mutable_appearance/body = mutable_appearance('icons/obj/item/clothing/belts/belt_overlays.dmi', "screwdriver")
	var/mutable_appearance/head = mutable_appearance('icons/obj/item/clothing/belts/belt_overlays.dmi', "screwdriver_head")
	body.color = color
	head.AddOverlays(body)
	return head

/obj/item/screwdriver/pickup(mob/user)
	..()
	update_icon()

/obj/item/screwdriver/dropped(mob/user)
	..()
	update_icon()

/obj/item/screwdriver/attack_hand()
	..()
	update_icon()

/obj/item/screwdriver/attack(mob/living/target_mob, mob/living/user, target_zone)
	var/mob/living/carbon/M = target_mob

	if(!istype(M) || user.a_intent == "help")
		return ..()
	if(target_zone != BP_EYES || M.eyes_protected(src, FALSE))
		return ..()
	if((user.is_clumsy()) && prob(50))
		M = user
	return eyestab(M,user)

/*
 * Wirecutters
 */
/obj/item/wirecutters
	name = "wirecutters"
	desc = "A tool used to cut wires in electrical work."
	icon = 'icons/obj/tools.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/lefthand_tools.dmi',
		BP_R_HAND = 'icons/mob/items/righthand_tools.dmi',
		)
	icon_state = "wirecutters"
	item_state = "wirecutters"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	slot_flags = SLOT_BELT
	force = 14
	throw_speed = 2
	throw_range = 9
	w_class = WEIGHT_CLASS_SMALL
	origin_tech = list(TECH_MATERIAL = 1, TECH_ENGINEERING = 1)
	matter = list(MATERIAL_STEEL = 80)
	attack_verb = list("pinched", "nipped")
	sharp = TRUE
	edge = TRUE
	usesound = 'sound/items/Wirecutter.ogg'
	surgerysound = 'sound/items/surgery/hemostat.ogg'
	drop_sound = 'sound/items/drop/wirecutter.ogg'
	pickup_sound = 'sound/items/pickup/wirecutter.ogg'
	/// 30% chance to safely defuse a bomb
	var/bomb_defusal_chance = 30
	build_from_parts = TRUE
	worn_overlay = "head"

	var/list/color_options = list(COLOR_BLUE, COLOR_RED, COLOR_PURPLE, COLOR_BROWN, COLOR_GREEN, COLOR_CYAN, COLOR_YELLOW)

	tool_behaviour = TOOL_WIRECUTTER

/singleton/crafting_tool/wirecutters
	requirement = TOOL_WIRECUTTER
	label = "wirecutters"

/obj/item/wirecutters/Initialize()
	. = ..()
	if(build_from_parts)
		color = pick(color_options)
		AddOverlays(overlay_image(icon, "[initial(icon_state)]_[worn_overlay]", flags=RESET_COLOR))
	update_icon()

/obj/item/wirecutters/update_icon()
	var/matrix/tf = matrix()
	var/obj/item/storage/S = loc
	if(istype(S, /obj/item/storage) && !S.storage_slots)
		tf.Turn(-90) //Vertical for storing compactly
		tf.Translate(-1, 0) //Could do this with pixel_x but let's just update the appearance once.
	transform = tf

/obj/item/wirecutters/get_belt_overlay()
	var/mutable_appearance/body = mutable_appearance('icons/obj/item/clothing/belts/belt_overlays.dmi', "wirecutters")
	var/mutable_appearance/head = mutable_appearance('icons/obj/item/clothing/belts/belt_overlays.dmi', "wirecutters_head")
	body.color = color
	head.AddOverlays(body)
	return head

/obj/item/wirecutters/pickup(mob/user)
	..()
	update_icon()

/obj/item/wirecutters/dropped(mob/user)
	..()
	update_icon()

/obj/item/wirecutters/attack_hand()
	..()
	update_icon()

/obj/item/wirecutters/attack(mob/living/target_mob, mob/living/user, target_zone)
	var/mob/living/carbon/C = target_mob
	if(!istype(C))
		return

	if(user.a_intent == I_HELP && (C.handcuffed) && (istype(C.handcuffed, /obj/item/handcuffs/cable)))
		user.visible_message(SPAN_NOTICE("\The [user] cuts \the [C]'s restraints with \the [src]!"),\
		SPAN_NOTICE("You cut \the [C]'s restraints with \the [src]!"),\
		SPAN_NOTICE("You hear cable being cut."))
		C.handcuffed = null
		C.handcuff_update()
		return
	else
		..()

/obj/item/wirecutters/toolbelt
	color_options = list(COLOR_TOOLS)

/obj/item/wirecutters/bomb
	name = "bomb defusal wirecutters"
	desc = "A tool used to delicately sever the wires used in bomb fuses."
	icon_state = "mini_wirecutters"
	w_class = WEIGHT_CLASS_TINY
	toolspeed = 0.6
	bomb_defusal_chance = 90 // 90% chance, because the thrill of dying must be kept at all times, duh

/*
 * Welding Tool
 */
/obj/item/weldingtool
	name = "welding tool"
	desc = "A welding tool with a built-in fuel tank, designed for welding and cutting metal."
	icon = 'icons/obj/item/welding_tools.dmi'
	icon_state = "welder"
	item_state = "welder"
	var/welding_state = "welding_sparks"
	contained_sprite = TRUE
	obj_flags = OBJ_FLAG_CONDUCTABLE
	slot_flags = SLOT_BELT
	drop_sound = 'sound/items/drop/weldingtool.ogg'
	pickup_sound = 'sound/items/pickup/weldingtool.ogg'
	usesound = 'sound/items/Welder.ogg'
	surgerysound = 'sound/items/surgery/cautery.ogg'

	attack_verb = list("hit", "bludgeoned", "whacked")

	light_system = MOVABLE_LIGHT
	light_range = 1
	light_color = LIGHT_COLOR_LAVA
	light_on = FALSE

	//Amount of OUCH when it's thrown
	force = 3
	throwforce = 5
	throw_speed = 1
	throw_range = 5
	w_class = WEIGHT_CLASS_SMALL

	/// Cost to make in the autolathe
	matter = list(MATERIAL_STEEL = 70, MATERIAL_GLASS = 30)

	/// R&D tech level
	origin_tech = list(TECH_ENGINEERING = 1)

	//Welding tool specific stuff
	/// Whether or not the welding tool is off(0), on(1) or currently welding(2)
	var/welding = 0
	/// Whether the welder is secured or unsecured (able to attach rods to it to make a flamethrower)
	var/status = TRUE
	/// The max amount of fuel the welder can hold
	var/max_fuel = 20
	var/change_icons = TRUE
	var/produces_flash = TRUE

	tool_behaviour = TOOL_WELDER
	var/cauterize_heat_rate = 62
	var/cauterize_sweet_width = 9
	var/cauterize_hit_radius = 11
	var/cauterize_scar_severity = 1.5
	var/cauterize_burn_damage = 6
	var/cauterize_pain = 70
	var/cauterize_overshoot_pain = 105
	var/cauterize_cursor_penalty = 18
	var/cauterize_sway = 0.75
	var/cauterize_fuel_cost = 1

/singleton/crafting_tool/welder
	requirement = /obj/item/weldingtool
	label = "lit welding tool"
	frame_sound = 'sound/items/welder_pry.ogg'

/singleton/crafting_tool/welder/matches(obj/item/weldingtool/welder, datum/crafting_recipe/recipe)
	return istype(welder) && welder.isOn()

/singleton/crafting_tool/welder/use_tool(obj/item/weldingtool/welder, mob/living/user)
	return welder.use(0, user)

/obj/item/weldingtool/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance <= 0)
		. += "It contains [get_fuel()]/[max_fuel] units of fuel."

/obj/item/weldingtool/largetank
	name = "industrial welding tool"
	desc = "A welding tool with an extended-capacity built-in fuel tank, standard issue for engineers."
	icon_state = "indwelder"
	item_state = "welder"
	max_fuel = 40
	matter = list(MATERIAL_STEEL = 100, MATERIAL_GLASS = 60)
	origin_tech = list(TECH_ENGINEERING = 2)

/obj/item/weldingtool/hugetank
	name = "advanced welding tool"
	desc = "A rare and powerful welding tool with a super-extended fuel tank."
	icon_state = "advwelder"
	item_state = "advwelder"
	max_fuel = 80
	matter = list(MATERIAL_STEEL = 200, MATERIAL_GLASS = 120)
	origin_tech = list(TECH_ENGINEERING = 3)

/obj/item/weldingtool/emergency
	name = "emergency welding tool"
	desc = "A miniaturized version of a standard welding tool, this one was made to be used during emergencies."
	icon_state = "miniwelder"
	item_state = "miniwelder"
	max_fuel = 10

//The Experimental Welding Tool!
/obj/item/weldingtool/experimental
	name = "experimental welding tool"
	desc = "A scientifically-enhanced welding tool that uses fuel-producing microbes to gradually replenish its fuel supply."
	icon_state = "expwelder"
	item_state = "expwelder"
	max_fuel = 40
	matter = list(MATERIAL_STEEL = 100, MATERIAL_GLASS = 120)
	origin_tech = list(TECH_ENGINEERING = 4, TECH_BIO = 4)
	light_color = LIGHT_COLOR_BLUE

	var/last_gen = 0
	var/fuelgen_delay = 75 // One unit every 7.5 seconds; five minutes from empty to full.
	change_icons = FALSE

	var/obj/item/eyeshield/eyeshield
	var/obj/item/overcapacitor/overcap

//Welding tool functionality here
/obj/item/weldingtool/Initialize()
	. = ..()
//	var/random_fuel = min(rand(10,20),max_fuel)
	var/datum/reagents/R = new/datum/reagents(max_fuel)
	reagents = R
	R.my_atom = src
	R.add_reagent(/singleton/reagent/fuel, max_fuel)
	update_icon()

/obj/item/weldingtool/use_tool(atom/target, mob/living/user, delay, amount, volume, datum/callback/extra_checks)
	var/welding_blind = user.is_blind()
	if(welding_blind)
		delay *= 3

	var/image/welding_sparks = overlay_image('icons/effects/effects.dmi', welding_state, flags = RESET_COLOR)
	SET_PLANE_EXPLICIT(welding_sparks, ABOVE_LIGHTING_PLANE, target)
	target.AddOverlays(welding_sparks)
	. = ..()
	target.CutOverlays(welding_sparks)

	if(. && welding_blind && prob(80))
		to_chat(user, SPAN_WARNING("Unable to see your work, you botch the weld!"))
		if(prob(50))
			var/burn_zone
			if(ishuman(user))
				switch(get_equip_slot())
					if(BP_L_HAND)
						burn_zone = BP_L_HAND
					if(BP_R_HAND)
						burn_zone = BP_R_HAND
					else
						burn_zone = pick(BP_L_HAND, BP_R_HAND)
			user.apply_damage(rand(5, 10), DAMAGE_BURN, burn_zone, src)
			user.visible_message(
				SPAN_DANGER("[user] jerks back after burning themselves with \the [src]!"),
				SPAN_DANGER("Your blind welding slips, burning your hand!")
			)
		return FALSE

/obj/item/weldingtool/proc/update_torch()
	if(welding)
		AddOverlays("[initial(icon_state)]-on")
		item_state = "[initial(item_state)]1"
	else
		item_state = "[initial(item_state)]"

	if(welding == 2)
		set_light_range_power_color(light_range * 1.5, light_power * 1.5, light_color)
		set_light_on(TRUE)
	else if (welding == 1)
		set_light_range_power_color(light_range, light_power, light_color)
		set_light_on(TRUE)
	else
		set_light_range_power_color(light_range, light_power, light_color)
		set_light_on(FALSE)

/obj/item/weldingtool/update_icon()
	ClearOverlays()
	if(change_icons)
		var/ratio = get_fuel() / max_fuel
		ratio = CEILING(ratio*4, 1) * 25
		AddOverlays("[initial(icon_state)][ratio]")
	update_torch()
	var/mob/M = loc
	if(istype(M))
		M.update_inv_hands()

/obj/item/weldingtool/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	return ..()

/obj/item/weldingtool/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(isrobot(loc))
			to_chat(user, SPAN_ALERT("You cannot modify your own welder!"))
			return TRUE
		if(welding)
			to_chat(user, SPAN_DANGER("Stop welding first!"))
			return TRUE
		status = !status
		if(status)
			to_chat(user, SPAN_NOTICE("You secure the welder."))
		else
			to_chat(user, SPAN_NOTICE("You can now use the welder in the crafting menu."))
		add_fingerprint(user)
		return TRUE

	return ..()

/obj/item/weldingtool/process()
	if(welding)
		if(prob(5))
			use(1, null, colourChange = FALSE)

		if(get_fuel() < 1)
			setWelding(0)

	// If we're running process(), we're currently running. Hotspot on the current tile.
	var/turf/location = get_turf(src)
	location?.hotspot_expose(700, 5)

/obj/item/weldingtool/get_cauterize_stats()
	return list(
		"heat_rate" = cauterize_heat_rate,
		"sweet_width" = cauterize_sweet_width,
		"hit_radius" = cauterize_hit_radius,
		"scar_severity" = cauterize_scar_severity,
		"burn_damage" = cauterize_burn_damage,
		"pain" = cauterize_pain,
		"overshoot_pain" = cauterize_overshoot_pain,
		"cursor_penalty" = cauterize_cursor_penalty,
		"sway" = cauterize_sway,
		"fuel_cost" = cauterize_fuel_cost,
		"sound" = 'sound/items/Welder.ogg'
	)

/obj/item/weldingtool/attack(mob/living/target_mob, mob/living/user, target_zone)
	if(ishuman(target_mob))
		var/mob/living/carbon/human/H = target_mob
		var/obj/item/organ/external/S = H.organs_by_name[target_zone]

		if(!S)
			return

		if(user.a_intent == I_HELP && user.client && S.open == 0 && !BP_IS_ROBOTIC(S) && (S.status & ORGAN_ARTERY_CUT))
			if(!welding)
				to_chat(user, SPAN_WARNING("You need to light the welding tool first!"))
				return TRUE
			user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
			user.visible_message(
				SPAN_WARNING("\The [user] brings \the [src] up to [H]'s [S.name]..."),
				SPAN_NOTICE("You ready \the [src] to field-cauterize the severed artery in [H]'s [S.name].")
			)
			var/datum/tgui_module/cauterize_minigame/minigame = new(H, S, src, TRUE)
			minigame.ui_interact(user)
			return TRUE

		if(!(S.status & ORGAN_ASSISTED) || user.a_intent != I_HELP)
			return ..()

		if(H.isSynthetic() && H == user && !(H.get_species() == SPECIES_IPC_PURPOSE_HK))
			to_chat(user, SPAN_WARNING("You can't repair damage to your own body - it's against OH&S."))
			return

		if (!welding)
			to_chat(user, SPAN_WARNING("You need to light the welding tool first!"))
			return

		if(LIMB_GET_BRUTE_DAMAGE(S))
			if(LIMB_GET_BRUTE_DAMAGE(S) > ROBOLIMB_SELF_REPAIR_CAP)
				to_chat(user, SPAN_WARNING("The damage is far too severe to patch over externally!"))
				return
			else
				repair_organ(user, H, S)

		else if(S.open != 2)
			to_chat(user, SPAN_NOTICE("You can't see any external damage to repair."))
	else
		return ..()

/obj/item/weldingtool/proc/repair_organ(var/mob/living/user, var/mob/living/carbon/human/target, var/obj/item/organ/external/affecting)
	if(!LIMB_GET_BRUTE_DAMAGE(affecting))
		user.visible_message(SPAN_NOTICE("\The [user] finishes repairing the physical damage on \the [target]'s [affecting.name]."))
		return

	if(use_tool(target, user, 30, volume = 15))
		if(use(0))
			var/static/list/repair_messages = list(
				"patches some dents",
				"mends some tears",
				"repairs some joints"
			)
			affecting.heal_damage(brute = 15, robo_repair = TRUE)
			user.visible_message(SPAN_WARNING("\The [user] [pick(repair_messages)] on [target]'s [affecting.name] with \the [src]."))
			playsound(target, usesound, 15, extrarange = SILENCED_SOUND_EXTRARANGE)
			repair_organ(user, target, affecting)

/obj/item/weldingtool/afterattack(obj/O, mob/user, proximity)
	if(!proximity)
		return
	if(istype(O, /obj/structure/reagent_dispensers/fueltank) && O.Adjacent(user) && !welding)
		O.reagents.trans_to_obj(src, max_fuel)
		to_chat(user, SPAN_NOTICE("You refuel your welder."))
		playsound(src.loc, 'sound/effects/refill.ogg', 50, 1, -6)
		return
	else if(istype(O, /obj/structure/reagent_dispensers/fueltank) && O.Adjacent(user) && welding)
		if(use_check(user, USE_DISALLOW_SPECIALS))
			to_chat(user, SPAN_WARNING("A strange force prevents you from doing this.")) //there is no way to justify this icly
			return
		var/obj/structure/reagent_dispensers/fueltank/tank = O
		if(tank.armed)
			to_chat(user, SPAN_WARNING("You are already heating \the [O]!"))
			return
		user.visible_message(SPAN_WARNING("[user] begins heating \the [O]..."), SPAN_WARNING("You start to heat \the [O]!"))
		switch(tgui_alert(usr, "Are you sure you want to do this? It is quite dangerous and could get you in trouble.", "Heat up fuel tank", list("No", "Yes")))
			if("Yes")
				log_and_message_admins("is attempting to welderbomb", user)
				to_chat(user, SPAN_ALERT("You start heating the fueltank..."))
				tank.armed = 1
				if(do_after(user, 10 SECONDS, O, DO_UNIQUE))
					if(tank.defuse)
						user.visible_message("[user] melts some of the framework on the [O]!", "You melt some of the framework!")
						tank.defuse = 0
						tank.armed = 0
						return
					log_and_message_admins("triggered a fuel tank explosion", user)
					to_chat(user, SPAN_ALERT("That was stupid of you."))
					tank.ex_act(3.0)
					return
				else
					tank.armed = 0
					to_chat(user, "You thought better of yourself.")
					return
			if("No")
				tank.armed = 0
				to_chat(user, "You thought better of yourself.")
				return
		return
	if (welding)
		use(1)
		var/turf/location = get_turf(user)
		if(isliving(O))
			var/mob/living/L = O
			L.IgniteMob()
		if (istype(location, /turf))
			location.hotspot_expose(700, 50, 1)
	return

/obj/item/weldingtool/attack_self(mob/user)
	setWelding(!welding, user)

//Returns the amount of fuel in the welder
/obj/item/weldingtool/proc/get_fuel()
	return REAGENT_VOLUME(reagents, /singleton/reagent/fuel)

//Removes fuel from the welding tool. If a mob is passed, it will expose nearby onlookers to the welding arc.
/obj/item/weldingtool/use(var/amount = 1, var/mob/M = null, var/colourChange = TRUE)
	if(!welding)
		return 0
	else if(welding > 0 && colourChange)
		addtimer(CALLBACK(src, TYPE_PROC_REF(/atom, update_icon), 5))
	if(get_fuel() >= amount)
		reagents.remove_reagent(/singleton/reagent/fuel, amount)
		if(M && produces_flash)
			flash_welding_arc(M)
		return 1
	else
		if(M)
			to_chat(M, SPAN_NOTICE("You need more welding fuel to complete this task."))
		return 0

/// Damages the eyes of the welder and any visible living mobs looking towards the welding arc.
/obj/item/weldingtool/proc/flash_welding_arc(mob/living/user)
	var/turf/welding_turf = get_turf(src)
	if(!welding_turf)
		return

	var/list/potential_viewers = viewers(2, welding_turf)
	// Preserve the existing behaviour for the user if their container keeps them out of viewers().
	if(!(user in potential_viewers))
		potential_viewers += user

	for(var/mob/living/onlooker in potential_viewers)
		if(ishuman(onlooker))
			var/mob/living/carbon/human/human = onlooker
			if(human.get_equipment_flash_protection() >= FLASH_PROTECTION_MAJOR)
				continue
		// Someone sharing the arc's turf cannot meaningfully look away from it.
		if(get_turf(onlooker) == welding_turf || (onlooker.dir & get_dir(onlooker, welding_turf)))
			onlooker.flash_act(FLASH_PROTECTION_MAJOR)

/obj/item/weldingtool/use_resource(mob/user, var/use_amount)
	if(get_fuel() >= use_amount)
		reagents.remove_reagent(/singleton/reagent/fuel, use_amount)

//Returns whether or not the welding tool is currently on.
/obj/item/weldingtool/proc/isOn()
	return src.welding

/obj/item/weldingtool/isFlameSource()
	return isOn()

//Sets the welding state of the welding tool. If you see W.welding = 1 anywhere, please change it to W.setWelding(1)
//so that the welding tool updates accordingly
/obj/item/weldingtool/proc/setWelding(var/set_welding, var/mob/M)
	if(!status)
		return

	var/turf/T = get_turf(src)
	//If we're turning it on
	if(set_welding && !welding)
		if (get_fuel() > 0)
			if(M)
				to_chat(M, SPAN_NOTICE("You switch the [src] on."))
			else if(T)
				T.visible_message(SPAN_DANGER("\The [src] turns on."), visible_message_flags = LOCAL_MESSAGE)
			playsound(loc, 'sound/items/welder_activate.ogg', 50, TRUE, extrarange = SILENCED_SOUND_EXTRARANGE)
			force = 22
			damtype = DAMAGE_BURN
			w_class = WEIGHT_CLASS_BULKY
			welding = TRUE
			hitsound = pick(SOUNDS_LASER_MEAT)
			attack_verb = list("scorched", "burned", "blasted", "blazed")
			update_icon()
			set_processing(TRUE)
		else
			if(M)
				to_chat(M, SPAN_NOTICE("You need more welding fuel to complete this task."))
			return
	//Otherwise
	else if(!set_welding && welding)
		if(M)
			to_chat(M, SPAN_NOTICE("You switch \the [src] off."))
		else if(T)
			T.visible_message(SPAN_WARNING("\The [src] turns off."), visible_message_flags = LOCAL_MESSAGE)
		playsound(loc, 'sound/items/welder_deactivate.ogg', 50, TRUE, extrarange = SILENCED_SOUND_EXTRARANGE)
		force = 3
		damtype = DAMAGE_BRUTE
		w_class = initial(w_class)
		welding = FALSE
		hitsound = SFX_SWING_HIT
		attack_verb = list("hit", "bludgeoned", "whacked")
		set_processing(FALSE)
		update_icon()

//A wrapper function for the experimental tool to override
/obj/item/weldingtool/proc/set_processing(var/state = 0)
	if (state == 1)
		START_PROCESSING(SSprocessing, src)
	else
		STOP_PROCESSING(SSprocessing, src)

/obj/item/weldingtool/experimental/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/eyeshield))
		if(eyeshield)
			to_chat(user, SPAN_WARNING("\The [src] already has an eye shield installed!"))
			return TRUE
		user.drop_from_inventory(attacking_item, src)
		to_chat(user, SPAN_NOTICE("You install \the [attacking_item] into \the [src]."))
		eyeshield = attacking_item
		produces_flash = FALSE
		AddOverlays("eyeshield_attached", ATOM_ICON_CACHE_PROTECTED)
		return TRUE
	if(istype(attacking_item, /obj/item/overcapacitor))
		if(overcap)
			to_chat(user, SPAN_WARNING("\The [src] already has an overcapacitor installed!"))
			return TRUE
		user.drop_from_inventory(attacking_item, src)
		to_chat(user, SPAN_NOTICE("You install \the [attacking_item] into \the [src]."))
		overcap = attacking_item
		AddOverlays("overcap_attached", ATOM_ICON_CACHE_PROTECTED)
		toolspeed *= 2
		return TRUE
	if(attacking_item.tool_behaviour == TOOL_SCREWDRIVER)
		if(!eyeshield && !overcap)
			to_chat(user, SPAN_WARNING("\The [src] doesn't have any accessories to remove!"))
			return TRUE
		var/list/accessories = list()
		if(eyeshield)
			var/image/radial_button = image(icon = src.icon, icon_state = "eyeshield")
			accessories["Eye Shield"] = radial_button
		if(overcap)
			var/image/radial_button = image(icon = src.icon, icon_state = "overcap")
			accessories["Overcapacitor"] = radial_button
		var/obj/item/remove_accessory
		switch(show_radial_menu(user, src, accessories, radius = 42, tooltips = TRUE))
			if("Eye Shield")
				remove_accessory = eyeshield
				eyeshield = null
				produces_flash = TRUE
			if("Overcapacitor")
				remove_accessory = overcap
				overcap = null
				toolspeed *= 0.5
		if(!remove_accessory)
			return TRUE
		user.put_in_hands(remove_accessory)
		to_chat(user, SPAN_NOTICE("You remove \the [remove_accessory] into \the [src]."))
		CutOverlays("[remove_accessory.icon_state]_attached", ATOM_ICON_CACHE_PROTECTED)
		return TRUE
	return ..()

//Make sure the experimental tool only stops processing when its turned off AND full
/obj/item/weldingtool/experimental/set_processing(var/state = 0)
	if (state == 1)
		START_PROCESSING(SSprocessing, src)
		last_gen = world.time
	else if (welding == 0 && get_fuel() >= max_fuel)
		STOP_PROCESSING(SSprocessing, src)

/obj/item/weldingtool/experimental/process()
	..()
	fuel_gen()

/obj/item/weldingtool/experimental/proc/fuel_gen()//Proc to make the experimental welder generate fuel, optimized as fuck -Sieve
	if (get_fuel() < max_fuel)
		var/gen_amount = ((world.time-last_gen) / fuelgen_delay)
		var/remainder = max_fuel - get_fuel()
		gen_amount = min(gen_amount, remainder)
		reagents.add_reagent(/singleton/reagent/fuel, gen_amount)
		if(get_fuel() >= max_fuel)
			set_processing(0)
	else
		set_processing(0)
	last_gen = world.time

/obj/item/weldingtool/experimental/use(amount, mob/M, colourChange)
	. = ..(overcap ? amount * 3 : amount, M, colourChange)
	if(!. && welding && overcap) // to ensure that the fuel gets used even if the amount is high
		reagents.remove_reagent(/singleton/reagent/fuel, get_fuel())

/obj/item/eyeshield
	name = "experimental eyeshield"
	desc = "An advanced eyeshield capable of dampening the welding glare produced when working on modern super-materials, removing the need for user-worn welding gear."
	icon = 'icons/obj/item/welding_tools.dmi'
	icon_state = "eyeshield"
	item_state = "eyeshield"
	contained_sprite = TRUE

/obj/item/eyeshield/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "This can be attached to an experimental welder to give it welding protection, removing the need for welding goggles or masks."

/obj/item/overcapacitor
	name = "experimental overcapacitor"
	desc = "An advanced capacitor that injects a current into the welding stream, doubling the speed of welding tasks without sacrificing quality. Excess current burns up welding fuel, reducing fuel efficiency, however."
	icon = 'icons/obj/item/welding_tools.dmi'
	icon_state = "overcap"
	item_state = "overcap"
	contained_sprite = TRUE

/obj/item/overcapacitor/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "This can be attached to an experimental welder to double the speed it works at, at the cost of tripling the fuel cost of using it."

// Pipe wrench
/obj/item/pipewrench
	name = "pipe wrench"
	desc = "A big wrench that is made for working with pipes."
	icon = 'icons/obj/tools.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/lefthand_tools.dmi',
		BP_R_HAND = 'icons/mob/items/righthand_tools.dmi',
		)
	icon_state = "pipewrench"
	item_state = "pipewrench"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	slot_flags = SLOT_BELT
	force = 18
	throwforce = 7
	w_class = WEIGHT_CLASS_SMALL
	origin_tech = list(TECH_MATERIAL = 1, TECH_ENGINEERING = 2)
	matter = list(MATERIAL_STEEL = 150)
	attack_verb = list("bashed", "battered", "bludgeoned", "whacked")
	usesound = 'sound/items/wrench.ogg'
	drop_sound = 'sound/items/drop/wrench.ogg'
	pickup_sound = 'sound/items/pickup/wrench.ogg'
	tool_behaviour = TOOL_PIPEWRENCH

/obj/item/pipewrench/Initialize()
	. = ..()
	color = color_rotation(rand(-11, 12) * 15)

/obj/item/combitool
	name = "combi-tool"
	desc = "It even has one of those nubbins for doing the thingy."
	icon = 'icons/obj/tools.dmi'
	icon_state = "combitool"
	item_state = "combitool"
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/lefthand_tools.dmi',
		BP_R_HAND = 'icons/mob/items/righthand_tools.dmi',
		)
	force = 3
	w_class = WEIGHT_CLASS_SMALL
	drop_sound = 'sound/items/drop/multitool.ogg'
	pickup_sound = 'sound/items/pickup/multitool.ogg'

	var/list/tools = list(
		"crowbar",
		"screwdriver",
		"wrench",
		"wirecutters",
		"multitool"
		)
	var/current_tool = 1
	var/combitool_level = STANDARD_TOOL_LEVEL - 1

/obj/item/combitool/feedback_hints(mob/user, distance, is_adjacent)
	. = list()
	. = ..()
	if(tools.len)
		. += "It has the following fittings: <b>[english_list(tools)]</b>."

/obj/item/combitool/Initialize()
	desc = "[initial(desc)] It has [tools.len] possibilit[tools.len == 1 ? "y" : "ies"]."
	for(var/tool in tools)
		tools[tool] = image('icons/obj/tools.dmi', icon_state = "[icon_state]-[tool]")
	. = ..()

/obj/item/combitool/proc/update_tool()
	icon_state = "[initial(icon_state)]-[current_tool]"

/obj/item/combitool/attack_self(var/mob/user)
	if(++current_tool > tools.len)
		current_tool = 1
	var/tool = RADIAL_INPUT(user, tools)
	if(tool)
		playsound(user, 'sound/items/penclick.ogg', 25, extrarange = SILENCED_SOUND_EXTRARANGE)
		current_tool = tool
		switch(tool)
			if("wrench")
				usesound = 'sound/items/wrench.ogg'
				surgerysound = 'sound/items/surgery/bonesetter.ogg'
				tool_behaviour = TOOL_WRENCH
				LOAD_TOOL_QUALITIES(src, alist(TOOL_WRENCH = combitool_level), toolComp)
			if("screwdriver")
				usesound = 'sound/items/screwdriver.ogg'
				surgerysound = 'sound/items/screwdriver.ogg'
				tool_behaviour = TOOL_SCREWDRIVER
				LOAD_TOOL_QUALITIES(src, alist(TOOL_SCREWDRIVER = combitool_level), toolComp)
			if("wirecutters")
				usesound = 'sound/items/wirecutter.ogg'
				surgerysound = 'sound/items/surgery/hemostat.ogg'
				tool_behaviour = TOOL_WIRECUTTER
				LOAD_TOOL_QUALITIES(src, alist(TOOL_WIRECUTTER = combitool_level), toolComp)
			if("crowbar")
				usesound = SFX_CROWBAR
				surgerysound = 'sound/items/surgery/retractor.ogg'
				tool_behaviour = TOOL_CROWBAR
				LOAD_TOOL_QUALITIES(src, alist(TOOL_CROWBAR = combitool_level), toolComp)
			if("multitool")
				usesound = null
				surgerysound = null
				tool_behaviour = TOOL_MULTITOOL
				LOAD_TOOL_QUALITIES(src, alist(TOOL_MULTITOOL = combitool_level), toolComp)
		update_tool()
	return 1

/obj/item/powerdrill
	name = "impact wrench"
	desc = "The screwdriver's big brother."
	icon = 'icons/obj/item/impact_wrench.dmi'
	icon_state = "impact_wrench-screw"
	item_state = "impact_wrench"
	contained_sprite = TRUE
	item_flags = ITEM_FLAG_HELD_MAP_TEXT
	force = 18
	attack_verb = list("gored", "drilled", "screwed", "punctured")
	w_class = WEIGHT_CLASS_SMALL
	toolspeed = 3
	usesound = 'sound/items/drill_use.ogg'
	var/current_tool = 1
	var/list/tools = list(
		"screwdriver",
		"wrench"
		)
	var/powerdrill_level = STANDARD_TOOL_LEVEL + 1

/obj/item/powerdrill/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "Left-click \the [src] in-hand to cycle through the active bits."

/obj/item/powerdrill/Initialize()
	. = ..()
	// When spawned, it has the screwdriver bit enabled. Reflect that.
	tool_behaviour = TOOL_SCREWDRIVER
	LOAD_TOOL_QUALITIES(src, alist(TOOL_SCREWDRIVER = powerdrill_level), toolComp)
	update_tool()

/obj/item/powerdrill/set_initial_maptext()
	held_maptext = MAPTEXT_SPESSFONT("S")

/obj/item/powerdrill/MouseEntered(location, control, params)
	. = ..()
	var/list/modifiers = params2list(params)
	if(modifiers["shift"] && get_dist(usr, src) <= 2)
		params = replacetext(params, "shift=1;", "") // tooltip doesn't appear unless this is stripped
		openToolTip(usr, src, params, "Impact Drill:", "[capitalize(tools[current_tool])]")

/obj/item/powerdrill/MouseExited(location, control, params)
	. = ..()
	closeToolTip(usr)

/obj/item/powerdrill/proc/update_tool(var/tool)
	if(tool == TOOL_SCREWDRIVER)
		usesound = 'sound/items/drill_use.ogg'
		icon_state = "impact_wrench-screw"
		check_maptext(MAPTEXT_SPESSFONT("S"))
		tool_behaviour = TOOL_SCREWDRIVER
		LOAD_TOOL_QUALITIES(src, alist(TOOL_SCREWDRIVER = powerdrill_level), toolComp)
	else if(tool == TOOL_WRENCH)
		usesound = 'sound/items/air_wrench.ogg'
		icon_state = "impact_wrench-wrench"
		check_maptext(MAPTEXT_SPESSFONT("W"))
		tool_behaviour = TOOL_WRENCH
		LOAD_TOOL_QUALITIES(src, alist(TOOL_WRENCH = powerdrill_level), toolComp)

/obj/item/powerdrill/attack_self(var/mob/user)
	if(++current_tool > tools.len)
		current_tool = 1
	var/tool = tools[current_tool]
	if(!tool)
		to_chat(user, "You can't seem to find any fittings in \the [src].")
	else
		to_chat(user, "You switch \the [src] to the [tool] fitting.")
		playsound(loc, 'sound/items/change_drill.ogg', 50, 1)
	update_tool(tool)
	return TRUE

/obj/item/steelwool
	CRAFTING_RECIPE(steel_wool, list(MATERIAL_STEEL = 5), tool = CRAFTING_TOOL_SHARP, time = 10 SECONDS, assembly = TRUE)
	crafting_category = CRAFTING_CATEGORY_TOOLS
	name = "steel wool"
	desc = "Harvested from the finest NanoTrasen steel sheep."
	icon = 'icons/obj/tools.dmi'
	icon_state = "steel_wool"
	item_flags = ITEM_FLAG_NO_BLUDGEON
	w_class = WEIGHT_CLASS_SMALL
	var/lit
	matter = list(MATERIAL_STEEL = 40)

/obj/item/steelwool/isFlameSource()
	return lit

/obj/item/steelwool/attackby(obj/item/attacking_item, mob/user)
	if(attacking_item.isFlameSource())
		ignite(attacking_item, user)
		return TRUE
	else if(istype(attacking_item, /obj/item/cell))
		var/obj/item/cell/S = attacking_item
		if(S.charge)
			ignite(attacking_item, user)
		else
			to_chat(user, SPAN_WARNING("The cell isn't charged!"))
		return TRUE

/obj/item/steelwool/fire_act(exposed_temperature, exposed_volume)
	. = ..()

	ignite()

/obj/item/steelwool/proc/ignite(var/L, mob/user)
	if(lit && user)
		to_chat(user, SPAN_WARNING("The steel wool is already lit!"))
		return
	else
		lit = TRUE
		if(user)
			user.visible_message(SPAN_NOTICE("[user] ignites the steel wool with \the [L]."), SPAN_NOTICE("You ignite the steel wool with \the [L]"), SPAN_NOTICE("You hear a gentle flame crackling."))
		playsound(get_turf(src), 'sound/items/flare.ogg', 50, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
		desc += " Watch your hands!"
		icon_state = "burning_wool"
		set_light(2, 2, LIGHT_COLOR_LAVA)
		addtimer(CALLBACK(src, PROC_REF(endburn)), 120 SECONDS, TIMER_UNIQUE)

/obj/item/steelwool/proc/endburn()
	visible_message(SPAN_NOTICE("The steel wool burns out."), visible_message_flags = LOCAL_MESSAGE)
	if(ishuman(loc))
		var/mob/living/carbon/human/user = loc
		if(!user.gloves && user.is_holding(src))
			var/obj/item/organ/external/hand = user.get_organ(user.get_bp_holding(src))
			if(istype(hand))
				user.apply_damage(5, DAMAGE_BURN, hand.limb_name)
				to_chat(user, SPAN_DANGER("The steel wool burns your [hand]!"))

	new /obj/effect/decal/cleanable/ash(get_turf(src))
	qdel(src)


/obj/item/hammer
	name = "hammer"
	desc = "A tool with a weighted head used for striking."
	icon = 'icons/obj/tools.dmi'
	item_icons = list(
		BP_L_HAND = 'icons/mob/items/lefthand_tools.dmi',
		BP_R_HAND = 'icons/mob/items/righthand_tools.dmi',
		)
	icon_state = "hammer"
	item_state = "hammer"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	slot_flags = SLOT_BELT
	force = 18
	throwforce = 5
	throw_speed = 3
	throw_range = 3
	w_class = WEIGHT_CLASS_SMALL
	matter = list(MATERIAL_STEEL = 75)
	attack_verb = list("smashed", "hammered")
	drop_sound = 'sound/items/drop/crowbar.ogg'
	pickup_sound = 'sound/items/pickup/crowbar.ogg'
	tool_behaviour = TOOL_HAMMER
	usesound = SFX_HAMMER

/obj/item/hammer/Initialize()
	. = ..()
	var/mutable_appearance/handle = mutable_appearance('icons/obj/tools.dmi', "hammer_handle")
	handle.color = pick(COLOR_BLUE, COLOR_RED, COLOR_PURPLE, COLOR_BROWN, COLOR_GREEN, COLOR_CYAN, COLOR_YELLOW)
	AddOverlays(handle)
