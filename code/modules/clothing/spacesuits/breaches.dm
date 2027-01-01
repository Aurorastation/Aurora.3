//A 'wound' system for space suits.
//Breaches greatly increase the amount of lost gas and decrease the armor rating of the suit.
//They can be healed with plastic or metal sheeting.

/datum/breach
	var/class = 0                           // Size. Lower is smaller. Uses floating point values!
	var/descriptor                          // 'gaping hole' etc.
	var/damtype = DAMAGE_BURN                      // Punctured or melted
	var/patched = FALSE
	var/obj/item/clothing/suit/space/holder // Suit containing the list of breaches holding this instance.

	var/static/list/breach_brute_descriptors = list(
		"tiny puncture",
		"ragged tear",
		"large split",
		"huge tear",
		"gaping wound"
	)
	var/static/list/breach_burn_descriptors = list(
		"small burn",
		"melted patch",
		"sizable burn",
		"large scorched area",
		"huge scorched area"
	)

/datum/breach/proc/update_descriptor()
	var/size_index = clamp(round(class), 1, 5)
	if(damtype == DAMAGE_BURN)
		descriptor = breach_burn_descriptors[size_index]
	else if(damtype == DAMAGE_BRUTE)
		descriptor = breach_brute_descriptors[size_index]
	if(patched)
		descriptor = "patched [descriptor]"

/obj/item/clothing/suit/space
	should_use_health = FALSE
	maxhealth = null

	var/can_breach = 1                      // Set to 0 to disregard all breaching.
	var/list/breaches = list()              // Breach datum container.
	var/resilience = 0.2                    // Multiplier that turns damage into breach class. 1 is 100% of damage to breach, 0.1 is 10%. 0.2 -> 50 brute/burn damage to cause 10 breach damage
	var/breach_threshold = 3                // Min damage before a breach is possible. Damage is subtracted by this amount, it determines the "hardness" of the suit.
	var/damage = 0                          // Total open breach damage.
	var/brute_damage = 0                    // Brute damage, including patched breaches.
	var/burn_damage = 0                     // Burn damage, including patched breaches.
	var/base_name                           // Used to keep the original name safe while we apply modifiers.

/obj/item/clothing/suit/space/Destroy()
	QDEL_LIST(breaches)
	return ..()

/obj/item/clothing/suit/space/rejuvenate()
	. = ..()
	if(LAZYLEN(breaches))
		QDEL_LIST(breaches)
		calc_breach_damage()

//Repair a certain amount of brute or burn damage to the suit.
/obj/item/clothing/suit/space/proc/repair_breaches(var/damtype, var/amount, var/mob/user)

	if(!can_breach || !LAZYLEN(breaches))
		to_chat(user, "There are no breaches to repair on \the [src].")
		return

	var/list/valid_breaches = list()

	for(var/datum/breach/B in breaches)
		if(B.damtype == damtype)
			valid_breaches += B

	if(!valid_breaches.len)
		to_chat(user, "There are no breaches to repair on \the [src].")
		return

	var/amount_left = amount
	for(var/datum/breach/B in valid_breaches)
		if(!amount_left) break

		if(B.class <= amount_left)
			amount_left -= B.class
			breaches -= B
			qdel(B)
		else
			B.class	-= amount_left
			amount_left = 0
			B.update_descriptor()

	user.visible_message("<b>[visual_actor(user)]</b> patches some of the damage on \the [src].")
	calc_breach_damage()

/obj/item/clothing/suit/space/proc/create_breaches(var/damtype, var/amount)

	amount -= src.breach_threshold
	amount *= src.resilience

	if(!can_breach || amount <= 0)
		return

	if(!breaches)
		breaches = list()

	if(damage > 25) return //We don't need to keep tracking it when it's at 250% pressure loss, really.

	if(!loc) return
	var/turf/T = get_turf(src)
	if(!T) return

	//Increase existing breaches.
	for(var/datum/breach/existing in breaches)
		if(amount <= 0)
			break

		if(existing.damtype != damtype)
			continue

		if(existing.patched)
			T.visible_message(SPAN_WARNING("A breach patch on \the [src] gives way!"), visible_message_flags = LOCAL_MESSAGE)
			existing.patched = FALSE
			existing.update_descriptor()

		//keep in mind that 10 breach damage == full pressure loss.
		//a breach can have at most 5 breach damage
		if (existing.class < 5)
			var/needs = 5 - existing.class
			if(amount < needs)
				existing.class += amount
				amount = 0
			else
				existing.class = 5
				amount -= needs
			existing.update_descriptor()

			if(existing.damtype == DAMAGE_BRUTE)
				T.visible_message("<span class = 'warning'>\The [existing.descriptor] on [src] gapes wider!</span>", visible_message_flags = LOCAL_MESSAGE)
			else if(existing.damtype == DAMAGE_BURN)
				T.visible_message("<span class = 'warning'>\The [existing.descriptor] on [src] widens!</span>", visible_message_flags = LOCAL_MESSAGE)

	if (amount > 0)
		//Spawn a new breach.
		var/datum/breach/B = new()
		breaches += B

		B.class = min(amount,5)

		B.damtype = damtype
		B.update_descriptor()
		B.holder = src

		if(B.damtype == DAMAGE_BRUTE)
			T.visible_message("<span class = 'warning'>\A [B.descriptor] opens up on [src]!</span>", visible_message_flags = LOCAL_MESSAGE)
		else if(B.damtype == DAMAGE_BURN)
			T.visible_message("<span class = 'warning'>\A [B.descriptor] marks the surface of [src]!</span>", visible_message_flags = LOCAL_MESSAGE)

	calc_breach_damage()

//Calculates the current extent of the damage to the suit.
/obj/item/clothing/suit/space/proc/calc_breach_damage()

	damage = 0
	brute_damage = 0
	burn_damage = 0

	if(!can_breach || !breaches || !breaches.len)
		name = base_name
		damaged_clothes = CLOTHING_PRISTINE
		refresh_damage_overlay()
		return 0

	for(var/datum/breach/B in breaches)
		if(!B.class)
			src.breaches -= B
			qdel(B)
		else
			if(!B.patched)
				damage += B.class
			if(B.damtype == DAMAGE_BRUTE)
				brute_damage += B.class
			else if(B.damtype == DAMAGE_BURN)
				burn_damage += B.class

	if(damage >= 3)
		if(brute_damage >= 3 && brute_damage > burn_damage)
			name = "punctured [base_name]"
		else if(burn_damage >= 3 && burn_damage > brute_damage)
			name = "scorched [base_name]"
		else
			name = "damaged [base_name]"
	else if(!damage && LAZYLEN(breaches))
		name = "patched [base_name]"
	else
		name = "[base_name]"

	damaged_clothes = brute_damage + burn_damage >= 3 ? CLOTHING_DAMAGED : CLOTHING_PRISTINE
	refresh_damage_overlay()
	return damage

//Handles repairs (and also upgrades).

/obj/item/clothing/suit/space/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/stack/material))
		var/repair_power = 0
		var/obj/item/stack/material/repair_stack = attacking_item
		var/singleton/material/repair_material = repair_stack.get_material()
		if(repair_material?.type == MATERIAL_STEEL)
			repair_power = 2
		else if(repair_material?.type == MATERIAL_PLASTIC)
			repair_power = 1

		if(!repair_power)
			return ..()

		var/mob/living/carbon/human/wearer = loc
		if(istype(wearer) && wearer.wear_suit == src)
			to_chat(user, SPAN_WARNING("[wearer == user ? "Take off your voidsuit" : "Have them remove their voidsuit"] before making permanent repairs. You can use tape to seal breaches while it is worn."))
			return

		if(!burn_damage)
			to_chat(user, "There is no surface damage on \the [src] to repair.")
			return

		var/obj/item/stack/P = attacking_item
		var/use_amt = min(P.get_amount(), 3, ceil(burn_damage / repair_power))
		if(use_amt && P.use(use_amt))
			repair_breaches(DAMAGE_BURN, use_amt * repair_power, user)
		return

	else if(attacking_item.tool_behaviour == TOOL_WELDER)

		var/mob/living/carbon/human/wearer = loc
		if(istype(wearer) && wearer.wear_suit == src)
			to_chat(user, SPAN_WARNING("[wearer == user ? "Take off your voidsuit" : "Have them remove their voidsuit"] before making permanent repairs. You can use tape to seal breaches while it is worn."))
			return

		if(!brute_damage)
			to_chat(user, "There is no structural damage on \the [src] to repair.")
			return

		var/obj/item/weldingtool/WT = attacking_item
		if(!WT.use(5))
			to_chat(user, SPAN_WARNING("You need more welding fuel to repair this suit."))
			return

		repair_breaches(DAMAGE_BRUTE, 3, user)
		return

	else if(istype(attacking_item, /obj/item/tape_roll))
		INVOKE_ASYNC(src, PROC_REF(patch_breach), attacking_item, user)
		return TRUE

	..()

/obj/item/clothing/suit/space/proc/patch_breach(obj/item/tape_roll/tape, mob/user)
	var/mob/living/carbon/human/wearer = loc
	var/worn = istype(wearer) && wearer.wear_suit == src
	var/atom/action_target = worn ? wearer : src
	if(!can_breach || user.get_active_hand() != tape || (action_target != user && !user.Adjacent(action_target)))
		return
	var/datum/breach/largest
	for(var/datum/breach/breach in breaches)
		if(!breach.patched && (!largest || breach.class > largest.class))
			largest = breach
	if(!largest)
		to_chat(user, SPAN_NOTICE("There are no open breaches on \the [src] to seal."))
		return

	var/atom/start_loc = loc
	var/size = largest.class
	to_chat(user, SPAN_NOTICE("You begin sealing \the [largest.descriptor] on \the [src]."))
	if(!do_after(user, (worn && wearer == user) ? 6 SECONDS : 3 SECONDS, action_target, DO_UNIQUE))
		return
	if(QDELETED(src) || QDELETED(tape) || !can_breach || loc != start_loc || user.get_active_hand() != tape)
		return
	if((action_target != user && !user.Adjacent(action_target)) || worn != (istype(wearer) && wearer.wear_suit == src))
		return
	if(QDELETED(largest) || !(largest in breaches) || largest.patched || largest.class != size)
		return

	user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] seals \the [largest.descriptor] on \the [src] with tape."))
	largest.patched = TRUE
	largest.update_descriptor()
	calc_breach_damage()
	playsound(src, SFX_RIP, 25)

/obj/item/clothing/suit/space/condition_hints(mob/user, distance, is_adjacent)
	. = ..()
	if(can_breach && breaches && breaches.len)
		for(var/datum/breach/B in breaches)
			. += SPAN_DANGER("It has \a [B.descriptor].")

/obj/item/clothing/suit/space/get_pressure_weakness(pressure)
	. = ..()
	if(can_breach && damage)
		. = min(1, . + damage * 0.1)

/obj/item/clothing/suit/space/take_worn_fire_damage(burn_damage)
	create_breaches(DAMAGE_BURN, burn_damage)
