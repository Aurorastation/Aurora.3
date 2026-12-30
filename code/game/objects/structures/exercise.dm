// Starting stock for the physical weight rack.
#define GYM_WEIGHT_STOCK list( \
	/obj/item/gym_dumbbell = 2, \
	/obj/item/gym_dumbbell/twenty = 2, \
	/obj/item/gym_dumbbell/barbell = 2, \
	/obj/item/gym_dumbbell/barbell/sixty = 2, \
	/obj/item/gym_dumbbell/barbell/eighty = 2, \
	/obj/item/gym_dumbbell/barbell/hundred = 2, \
	/obj/item/gym_dumbbell/barbell/hundredforty = 2, \
	/obj/item/gym_dumbbell/barbell/hundredeighty = 2, \
	/obj/item/gym_dumbbell/barbell/twohundred = 2, \
	/obj/item/gym_dumbbell/barbell/twohundredtwenty = 2, \
	/obj/item/gym_dumbbell/barbell/twohundredforty = 2, \
	/obj/item/gym_dumbbell/barbell/twohundredsixty = 2, \
	/obj/item/gym_dumbbell/barbell/threehundred = 2, \
)

/obj/structure/treadmill
	name = "treadmill"
	desc = "An exercise treadmill. Step onto the belt and click it to start or stop running."
	icon = 'icons/obj/exercise.dmi'
	icon_state = "treadmill_off"
	dir = EAST
	density = FALSE
	anchored = TRUE
	/// The person currently exercising on the belt.
	var/mob/living/carbon/human/runner
	/// Invalidates an interrupted run before a new one can start.
	var/run_id = 0

/obj/structure/treadmill/Initialize(mapload)
	. = ..()
	set_dir(dir)

/obj/structure/treadmill/set_dir(new_dir)
	// This sprite intentionally only supports the two side views.
	if(new_dir != EAST && new_dir != WEST)
		new_dir = EAST
	return ..(new_dir)

/obj/structure/treadmill/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Stand on the belt and click the treadmill to exercise. Click it again or step off to stop."

/obj/structure/treadmill/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	if(runner == user)
		stop_running()
		return
	if(runner)
		to_chat(user, SPAN_WARNING("Someone is already using the treadmill."))
		return
	if(!ishuman(user))
		return
	var/mob/living/carbon/human/human = user
	if(!can_exercise(human))
		to_chat(user, SPAN_WARNING("Stand upright on the treadmill's belt to use it."))
		return
	if(!human.species.has_stamina_for_pushup(human))
		to_chat(user, SPAN_WARNING("You are too tired to use the treadmill."))
		return

	runner = human
	var/current_run = ++run_id
	icon_state = "treadmill_on"
	human.set_face_dir(dir)
	add_fingerprint(human)
	human.visible_message(SPAN_NOTICE("[human] starts running on the treadmill."), SPAN_NOTICE("You start running on the treadmill."))

	while(!QDELETED(src) && run_id == current_run && can_exercise(human))
		if(!human.species.has_stamina_for_pushup(human))
			to_chat(human, SPAN_WARNING("You are too tired to keep running."))
			break
		if(!do_after(human, 2 SECONDS, src, DO_EXERCISE, extra_checks = CALLBACK(src, PROC_REF(can_continue_running), human, current_run)))
			break
		if(QDELETED(src) || run_id != current_run || !can_exercise(human))
			break
		human.species.drain_stamina(human, 8)
		if(!human.isSynthetic())
			human.adjustNutritionLoss(HUNGER_FACTOR)
			human.adjustHydrationLoss(THIRST_FACTOR)

	if(!QDELETED(src) && run_id == current_run)
		stop_running()

/obj/structure/treadmill/proc/can_exercise(mob/living/carbon/human/human)
	return !QDELETED(human) && human.loc == get_turf(src) && !human.incapacitated() && !human.lying && !human.buckled_to

/obj/structure/treadmill/proc/can_continue_running(mob/living/carbon/human/human, current_run)
	return run_id == current_run && runner == human && can_exercise(human)

/obj/structure/treadmill/proc/stop_running()
	run_id++
	if(!QDELETED(runner))
		runner.set_face_dir(null)
		to_chat(runner, SPAN_NOTICE("You stop running on the treadmill."))
	runner = null
	icon_state = "treadmill_off"

/obj/structure/treadmill/Destroy()
	stop_running()
	return ..()

/** An unpowered, physical weight store using the SmartFridge inventory interface. */
/obj/structure/weight_rack
	name = "weight rack"
	desc = "A rack for storing dumbbells and barbells. Return weights after use."
	icon = 'icons/obj/exercise.dmi'
	icon_state = "weight_rack"
	density = TRUE
	anchored = TRUE
	/// Weight types offered in the inventory UI, in stable index order.
	var/list/stock_types = list()
	/// Cached item images, keyed by weight type.
	var/list/stock_icons = list()

/obj/structure/weight_rack/Initialize(mapload)
	. = ..()
	var/list/starting_weights = GYM_WEIGHT_STOCK
	for(var/weight_type in starting_weights)
		for(var/_ in 1 to starting_weights[weight_type])
			var/obj/item/gym_dumbbell/weight = new weight_type(src)
			register_weight(weight)

/obj/structure/weight_rack/proc/register_weight(obj/item/gym_dumbbell/weight)
	if(weight.type in stock_types)
		return
	stock_types += weight.type
	stock_icons[weight.type] = icon2base64(getFlatIcon(weight, no_anim = TRUE))

/obj/structure/weight_rack/attackby(obj/item/attacking_item, mob/user)
	if(!istype(attacking_item, /obj/item/gym_dumbbell))
		return ..()
	if(!user.is_holding(attacking_item))
		return FALSE
	return store_weight(attacking_item, user)

/obj/structure/weight_rack/mouse_drop_receive(atom/dropped, mob/user, params)
	. = ..()
	if(. || !istype(dropped, /obj/item/gym_dumbbell))
		return
	return store_weight(dropped, user)

/// Floor returns deliberately bypass strength and pickup checks.
/obj/structure/weight_rack/proc/store_weight(obj/item/gym_dumbbell/weight, mob/user)
	if(QDELETED(weight) || weight.anchored || !isturf(loc) || !isturf(user?.loc) || use_check_and_message(user))
		return FALSE
	if(user.is_holding(weight))
		if(!user.canUnEquip(weight))
			return FALSE
		user.drop_from_inventory(weight, src)
	else
		// Only take loose weights within reach of both the user and the rack.
		if(!isturf(weight.loc) || !weight.Adjacent(user) || !Adjacent(weight))
			return FALSE
		weight.forceMove(src)
	if(weight.loc != src)
		return FALSE
	register_weight(weight)
	weight.add_fingerprint(user)
	add_fingerprint(user)
	to_chat(user, SPAN_NOTICE("You place \the [weight] on \the [src]."))
	update_static_data_for_all_viewers()
	SStgui.update_uis(src)
	return TRUE

/obj/structure/weight_rack/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Drag a nearby dumbbell or barbell onto the rack to return it, even if it is too heavy for you to carry."

/obj/structure/weight_rack/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	ui_interact(user)

/obj/structure/weight_rack/ui_state(mob/user)
	return GLOB.physical_state

/obj/structure/weight_rack/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SmartFridge", capitalize_first_letters(name), 400, 500)
		ui.open()

/obj/structure/weight_rack/ui_data(mob/user)
	var/list/stocks = list()
	for(var/obj/item/gym_dumbbell/weight in contents)
		var/stock_name = capitalize(initial(weight.name))
		stocks[stock_name]++
	return list("stocks" = stocks, "secure" = FALSE, "sort_alphabetically" = FALSE)

/obj/structure/weight_rack/ui_static_data(mob/user)
	var/list/items = list()
	for(var/index in 1 to length(stock_types))
		var/obj/item/gym_dumbbell/weight_type = stock_types[index]
		items += list(list("display_name" = capitalize(initial(weight_type.name)), "vend" = index, "icon" = stock_icons[weight_type]))
	return list("contents" = items)

/obj/structure/weight_rack/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(action != "vendItem")
		return FALSE
	var/index = text2num(params["vendItem"])
	var/amount = text2num(params["amount"])
	if(!isnum(index) || index != round(index) || index < 1 || index > length(stock_types) || !isnum(amount) || amount < 1)
		return FALSE
	amount = min(round(amount), length(contents))
	var/weight_type = stock_types[index]
	for(var/obj/item/gym_dumbbell/weight in contents)
		if(weight.type != weight_type)
			continue
		// Heavy weights must still pass their normal pickup checks from the floor.
		weight.forceMove(get_turf(src))
		weight.add_fingerprint(ui.user)
		if(--amount <= 0)
			break
	add_fingerprint(ui.user)
	return TRUE

/obj/structure/weight_rack/Destroy()
	for(var/obj/item/gym_dumbbell/weight in contents)
		weight.forceMove(get_turf(src))
	return ..()

/******************************Gains Boroughs*******************************/

/obj/structure/punching_bag
	name = "punching bag"
	desc = "A punching bag. Better this than the Operations Manager."
	icon = 'icons/obj/exercise.dmi'
	icon_state = "punchingbag"
	anchored = TRUE
	layer = 5.1

/obj/structure/punching_bag/attack_hand(mob/user as mob)
	. = ..()
	user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	flick("[icon_state]2", src)
	playsound(get_turf(src), SFX_SWING_HIT, 25, 1, -1)
	SEND_SIGNAL(user, COMSIG_MELEE_PRACTICE)

/obj/structure/punching_bag/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/holo/practicesword))
		user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
		flick("[icon_state]2", src)
		playsound(get_turf(src), 'sound/weapons/bladeparry.ogg', 25, 1, -1)
		SEND_SIGNAL(user, COMSIG_MELEE_PRACTICE)

/obj/item/gym_dumbbell
	name = "10 kg dumbbell"
	desc = "A heavy piece of metal used for weight training."
	icon = 'icons/obj/exercise.dmi'
	icon_state = "dumbbell"
	item_state = "dumbbell"
	contained_sprite = TRUE
	w_class = 4
	mass = 10
	mass_based_slowdown = TRUE
	action_button_name = "Lift Dumbbell"

	/// Prevents a second repetition from starting while this dumbbell is already being lifted.
	var/being_lifted = FALSE
	var/held_lift_height = 0
	/// Identifies the current animation so interrupted repetitions cannot move a later one.
	var/lift_animation_id = 0

/obj/item/gym_dumbbell/twenty
	name = "20 kg dumbbell"
	desc = "A particularly heavy piece of metal used for weight training."
	mass = 20

/obj/item/gym_dumbbell/barbell
	name = "40 kg barbell"
	desc = "A long steel bar fitted with heavy weights for strength training."
	icon_state = "barbell"
	item_state = "barbell"
	w_class = 5
	mass = 40
	action_button_name = "Lift Barbell"

/obj/item/gym_dumbbell/barbell/sixty
	name = "60 kg barbell"
	mass = 60

/obj/item/gym_dumbbell/barbell/eighty
	name = "80 kg barbell"
	mass = 80

/obj/item/gym_dumbbell/barbell/hundred
	name = "100 kg barbell"
	mass = 100

/obj/item/gym_dumbbell/barbell/hundredforty
	name = "140 kg barbell"
	mass = 140

/obj/item/gym_dumbbell/barbell/hundredeighty
	name = "180 kg barbell"
	mass = 180

/obj/item/gym_dumbbell/barbell/twohundred
	name = "200 kg barbell"
	mass = 200

/obj/item/gym_dumbbell/barbell/twohundredtwenty
	name = "220 kg barbell"
	mass = 220

/obj/item/gym_dumbbell/barbell/twohundredforty
	name = "240 kg barbell"
	mass = 240

/obj/item/gym_dumbbell/barbell/twohundredsixty
	name = "260 kg barbell"
	mass = 260

/obj/item/gym_dumbbell/barbell/threehundred
	name = "300 kg barbell"
	mass = 300

/obj/item/gym_dumbbell/barbell/do_additional_pickup_checks(mob/user)
	if(!..())
		return FALSE
	if(!ishuman(user) || length(user.get_empty_hand_slots()) < 2)
		to_chat(user, SPAN_WARNING("You need two free, usable hands to lift \the [src]."))
		return FALSE
	if(user.get_lift_capacity() < mass && !(user.status_flags & GODMODE))
		to_chat(user, SPAN_WARNING("\The [src] is too heavy for you to lift."))
		return FALSE
	if(!do_mass_based_pickup_delay(user))
		return FALSE
	if(!reserve_support_hand(user, allow_unheld = TRUE))
		to_chat(user, SPAN_WARNING("You need two free, usable hands to lift \the [src]."))
		return FALSE
	return TRUE

/obj/item/gym_dumbbell/barbell/attack_self(mob/living/carbon/human/user)
	if(!istype(user) || !user.is_holding(src) || user.incapacitated())
		return
	// Also enforce the supporting grip for items placed directly into a hand.
	if(!reserve_support_hand(user))
		to_chat(user, SPAN_WARNING("You need two usable hands to lift \the [src]."))
		return
	return ..()

/obj/item/gym_dumbbell/barbell/dropped(mob/user)
	. = ..()
	release_support_hand()

/obj/item/gym_dumbbell/barbell/on_support_lost()
	var/mob/living/carbon/human/user = astype(loc)
	finish_lift(user)
	if(user?.is_holding(src))
		user.drop_from_inventory(src)

/obj/item/gym_dumbbell/barbell/can_swap_hands(mob/user)
	return !hand_reservation

/// Use the same strength-scaled throwing limit as heavy ship ammunition.
/obj/item/gym_dumbbell/barbell/too_heavy_to_throw(mob/user)
	return !user || user.get_lift_capacity() < get_effective_mass()

/obj/item/gym_dumbbell/barbell/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "You need two free, usable hands to pick up a barbell. Releasing its supporting grip drops it."
	. += "How far you can throw a barbell depends on your lifting capacity relative to its weight."

/obj/item/gym_dumbbell/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "It weighs [mass] kilograms."

/obj/item/gym_dumbbell/attack_self(mob/living/carbon/human/user)
	if(!istype(user))
		return
	if(!user.is_holding(src))
		to_chat(user, SPAN_WARNING("You need to hold \the [src] to lift it."))
		return
	if(user.incapacitated())
		return
	if(being_lifted)
		to_chat(user, SPAN_WARNING("You are already lifting \the [src]."))
		return

	var/synth = user.isSynthetic()
	if(!synth && user.nutrition < 50)
		to_chat(user, SPAN_WARNING("You need more energy to lift weights. Go eat something."))
		return

	var/lift_capacity = user.get_lift_capacity()
	var/strain = mass / lift_capacity
	// A lightly loaded rep is brisk, while a rep at the user's limit takes two seconds each way.
	var/half_rep_time = clamp(0.35 SECONDS + (strain * 1.65 SECONDS), 0.4 SECONDS, 2 SECONDS)
	var/lift_height = strain <= 1 ? 8 : 3

	being_lifted = TRUE
	user.visible_message(SPAN_NOTICE("\The [user] starts a repetition with \the [src]."), SPAN_NOTICE("You start lifting \the [src]."))
	animate_lift(user, lift_height, half_rep_time)

	if(!do_after(user, half_rep_time, src, DO_DEFAULT | DO_BOTH_UNIQUE_ACT) || !set_lift_height(user, lift_height))
		finish_lift(user)
		return

	animate_lift(user, 0, half_rep_time)
	if(!do_after(user, half_rep_time, src, DO_DEFAULT | DO_BOTH_UNIQUE_ACT))
		finish_lift(user)
		return

	finish_lift(user)
	if(strain > 1)
		user.visible_message(SPAN_WARNING("\The [user] only manages a partial repetition with \the [src]."), SPAN_WARNING("The weight is beyond your lifting capacity; you only manage a partial repetition."))
		return

	if(!synth)
		var/exertion = max(1, round(mass / 8))
		user.adjustNutritionLoss(exertion * HUNGER_FACTOR)
		user.adjustHydrationLoss(exertion * THIRST_FACTOR)

	var/effort_message
	if(strain >= 0.8)
		effort_message = "with great effort"
	else if(strain >= 0.5)
		effort_message = "while visibly straining"
	else if(strain >= 0.25)
		effort_message = "without much trouble"
	else
		effort_message = "with ease"
	user.visible_message(SPAN_NOTICE("\The [user] completes a repetition with \the [src] [effort_message]."), SPAN_NOTICE("You complete the repetition [effort_message]."))

/// Keep the lift on this item's image, including redraws for scaled or prone mobs.
/obj/item/gym_dumbbell/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot, main_call = TRUE)
	var/image/held_overlay = ..()
	if(held_overlay && H.is_holding(src))
		held_overlay.pixel_z += held_lift_height
	return held_overlay

/obj/item/gym_dumbbell/dropped(mob/user)
	lift_animation_id++
	held_lift_height = 0
	return ..()

/// Starts an eased movement of this item's held overlay over duration deciseconds.
/obj/item/gym_dumbbell/proc/animate_lift(mob/living/carbon/human/user, height, duration)
	lift_animation_id++
	update_lift_animation(user, held_lift_height, height, world.time, duration, lift_animation_id)

/// Redraws each tick because held images are copied into the mob's overlays.
/obj/item/gym_dumbbell/proc/update_lift_animation(mob/living/carbon/human/user, start_height, target_height, start_time, duration, animation_id)
	if(animation_id != lift_animation_id || QDELETED(user) || !user.is_holding(src))
		return

	var/progress = duration > 0 ? clamp((world.time - start_time) / duration, 0, 1) : 1
	var/eased_progress = (1 - cos(180 * progress)) / 2
	set_lift_height(user, start_height + (target_height - start_height) * eased_progress)
	if(progress < 1)
		addtimer(CALLBACK(src, PROC_REF(update_lift_animation), user, start_height, target_height, start_time, duration, animation_id), world.tick_lag)

/// Moves this dumbbell without shifting other items on the same side.
/obj/item/gym_dumbbell/proc/set_lift_height(mob/living/carbon/human/user, height)
	if(!user || !user.is_holding(src))
		return FALSE
	held_lift_height = height
	user.update_inv_hands()
	return TRUE

/obj/item/gym_dumbbell/proc/finish_lift(mob/living/carbon/human/user)
	lift_animation_id++
	being_lifted = FALSE
	held_lift_height = 0
	if(!user || QDELETED(user))
		return
	if(user.is_holding(src))
		user.update_inv_hands()

/obj/structure/weightlifter
	name = "weight machine"
	desc = "Just looking at this thing makes you feel tired."
	icon = 'icons/obj/exercise.dmi'
	icon_state = "weightlifter"
	density = FALSE
	anchored = TRUE

	var/being_used = FALSE
	var/weight = 1
	var/max_weight = 5
	/// The mass represented by each weight setting, in kilograms.
	var/weight_per_level = 40
	/// One complete repetition per effort variant, matching the frame delays in exercise.dmi.
	var/list/lift_animation_durations = list(3 SECONDS, 4 SECONDS, 4.5 SECONDS, 5 SECONDS, 5.8 SECONDS)

	var/list/success_message = list("with great effort",
		"while straining hard",
		"without much trouble",
		"with ease")

	var/list/fail_message = list(", lifting them part of the way before letting them drop",
		", unable to even budge them")

/obj/structure/weightlifter/feedback_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += SPAN_NOTICE("It is currently set to [weight * weight_per_level] kg (level [weight] out of [max_weight]).")

/obj/structure/weightlifter/verb/adjust_weight()
	set name = "Adjust weight"
	set category = "Object"
	set src in view(1)

	if(being_used)
		to_chat(usr, SPAN_WARNING("You cannot adjust \the [src] while it is being used."))
		return FALSE

	var/list/weight_options = list()

	for(var/i = 1 to max_weight)
		weight_options["[i * weight_per_level] kg (level [i])"] = i

	var/selected_weight = tgui_input_list(usr, "Select the machine's weight level.", "Adjust Weight", weight_options)

	if(isnull(selected_weight) || QDELETED(src) || QDELETED(usr) || !Adjacent(usr) || usr.incapacitated() || being_used)
		return FALSE

	var/new_weight = weight_options[selected_weight]

	if(new_weight == weight)
		to_chat(usr, SPAN_NOTICE("\The [src] is already set to weight level [weight]."))
		return FALSE

	weight = new_weight

	usr.visible_message(SPAN_NOTICE("\The [usr] adjusts \the [src]'s weight level."), SPAN_NOTICE("You set \the [src] to [weight * weight_per_level] kg."))

	playsound(src, 'sound/machines/click.ogg', 50, TRUE)
	return TRUE

/obj/structure/weightlifter/attack_hand(mob/living/carbon/human/user)
	. = ..()
	if(. || !istype(user) || user.incapacitated())
		return

	var/synth = user.isSynthetic()
	if(user.loc != src.loc)
		to_chat(user, SPAN_WARNING("You must be on the weight machine to use it."))
		return
	if(!synth && user.nutrition < 50)
		to_chat(user, SPAN_WARNING("You need more energy to lift weights. Go eat something."))
		return
	if(being_used)
		to_chat(user, SPAN_WARNING("The weight machine is already in use by somebody else."))
		return
	else
		being_used = TRUE
		playsound(src.loc, 'sound/effects/weightlifter.ogg', 50, 1)
		user.set_dir(SOUTH)
		var/lift_duration = start_lift_animation(user)
		var/completed_lift = do_after(user, lift_duration, src, DO_DEFAULT | DO_BOTH_UNIQUE_ACT)
		if(QDELETED(src))
			return
		if(completed_lift)
			playsound(src.loc, 'sound/effects/weightdrop.ogg', 25, 1)
			var/lift_capacity = user.get_lift_capacity()
			var/selected_mass = weight * weight_per_level
			var/message
			if(lift_capacity < selected_mass)
				var/shortfall = selected_mass - lift_capacity
				if(shortfall > (max_weight * weight_per_level) / 2)
					if(prob(50))
						message = ", getting hurt in the process"
						user.apply_damage(5)
					else
						message = "; this does not look safe"
				else
					var/failure_index = clamp(1 + round(shortfall / weight_per_level), 1, length(fail_message))
					message = fail_message[failure_index]
				user.visible_message(SPAN_NOTICE("\The [user] fails to lift the weights[message]."), SPAN_NOTICE("You fail to lift the weights[message]."))
			else
				if(!synth)
					var/adj_weight = weight * 5
					user.adjustNutritionLoss(adj_weight * HUNGER_FACTOR)
					user.adjustHydrationLoss(adj_weight * THIRST_FACTOR)
				var/success_index = clamp(1 + round((lift_capacity - selected_mass) / weight_per_level), 1, length(success_message))
				message = success_message[success_index]
				user.visible_message(SPAN_NOTICE("\The [user] lift\s the weights [message]."), SPAN_NOTICE("You lift the weights [message]."))
		stop_lift_animation()
		being_used = FALSE

/**
 * Selects an animation using the same strength margins as the lift's success messages.
 * Successful animations run from easiest (1) to hardest (4); the next level (5) is too heavy.
 */
/obj/structure/weightlifter/proc/get_lift_animation_level(mob/living/carbon/human/user)
	var/lift_capacity = user.get_lift_capacity()
	var/selected_mass = weight * weight_per_level
	var/overloaded_level = length(success_message) + 1
	if(lift_capacity < selected_mass)
		return overloaded_level
	var/success_index = clamp(1 + round((lift_capacity - selected_mass) / weight_per_level), 1, length(success_message))
	return overloaded_level - success_index

/// Starts one repetition and returns the duration of that exact animation variant.
/obj/structure/weightlifter/proc/start_lift_animation(mob/living/carbon/human/user)
	var/animation_level = get_lift_animation_level(user)
	// These states play once; using icon_state also lets cancellation stop the animation.
	icon_state = "[initial(icon_state)]_[animation_level]"
	return lift_animation_durations[animation_level]

/obj/structure/weightlifter/proc/stop_lift_animation()
	icon_state = initial(icon_state)

/** A seated chest press using the same resistance and strength checks as the weight bench. */
/obj/structure/weightlifter/stacklifter
	name = "chest press machine"
	desc = "An adjustable chest press machine. Stand on its seat and click it to push the weights."
	icon_state = "stacklifter"
	// Rewinding states include the return frames, without repeating either endpoint.
	lift_animation_durations = list(1.2 SECONDS, 2.4 SECONDS, 3.5 SECONDS, 4.7 SECONDS, 1.1 SECONDS)
	/// Foreground handles, drawn in front of the user while the rear weights animate behind them.
	var/image/lift_overlay

/obj/structure/weightlifter/stacklifter/start_lift_animation(mob/living/carbon/human/user)
	// Both halves use the same frame timing and stop after one complete repetition.
	var/animation_level = get_lift_animation_level(user)
	icon_state = "[initial(icon_state)]-u-[animation_level]"
	lift_overlay = overlay_image(icon, "[initial(icon_state)]-o-[animation_level]", flags = KEEP_APART, layer = ABOVE_HUMAN_LAYER)
	AddOverlays(lift_overlay)
	return lift_animation_durations[animation_level]

/obj/structure/weightlifter/stacklifter/stop_lift_animation()
	icon_state = initial(icon_state)
	if(lift_overlay)
		CutOverlays(lift_overlay)
		lift_overlay = null

/obj/structure/weightlifter/stacklifter/Destroy()
	stop_lift_animation()
	return ..()

#undef GYM_WEIGHT_STOCK
