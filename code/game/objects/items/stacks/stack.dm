/* Stack type objects!
 * Contains:
 * 		Stacks
 * 		Recipe datum
 * 		Recipe list datum
 */

/*
 * Stacks
 */

/obj/item/stack
	gender = PLURAL
	origin_tech = list(TECH_MATERIAL = 1)
	item_flags = ITEM_FLAG_HELD_MAP_TEXT
	var/singular_name
	var/amount = 1
	var/max_amount //also see stack recipes initialisation, param "max_res_amount" must be equal to this max_amount
	var/stacktype //determines whether different stack types can merge

	///Used when directly applied to a turf to behave as a different `/obj/item/stack/tile` than it's actual type
	var/obj/item/stack/tile/build_type = null

	var/uses_charge = 0
	var/list/charge_costs = null
	var/list/datum/matter_synth/synths = null
	var/icon_has_variants = FALSE
	icon = 'icons/obj/item/stacks/materials.dmi'
	contained_sprite = TRUE

/obj/item/stack/crafting_units()
	return get_amount()

/obj/item/stack/consume_for_crafting(mob/living/user, quantity)
	use(quantity)

/obj/item/stack/on_assembled(mob/living/user)
	add_to_stacks(user)

/obj/item/stack/on_stack_crafted(quantity, mob/user)
	amount = quantity
	update_icon()
	if(user)
		add_to_stacks(user)

/obj/item/stack/proc/crafting_key()
	return stacktype

/obj/item/stack/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(is_adjacent)
		if(tool_behaviour != TOOL_CABLECOIL)
			if(!uses_charge)
				. += "There [src.amount == 1 ? "is" : "are"] <b>[src.amount]</b> [src.singular_name]\s in the stack."
			else
				. += "You have enough charge to produce <b>[get_amount()]</b>."

/obj/item/stack/Initialize(mapload, amount)
	. = ..()
	if (!stacktype)
		stacktype = type
	if (amount)
		if(amount > max_amount)
			var/amount_overdue = amount - max_amount
			new type(get_turf(src), amount_overdue) // Remaining overflow recursively handled by new type
			amount = max_amount
		src.amount = amount

	if (icon_has_variants && !item_state)
		item_state = icon_state

	update_icon()
	return INITIALIZE_HINT_LATELOAD

/obj/item/stack/LateInitialize()
	check_maptext(MAPTEXT_TINY_UNICODE(get_amount()))

/obj/item/stack/update_icon()
	check_maptext(MAPTEXT_TINY_UNICODE(get_amount()))

	if (!icon_has_variants)
		return ..()

	if (amount <= (max_amount * (1/3)))
		icon_state = initial(icon_state)
	else if (amount <= (max_amount * (2/3)))
		icon_state = "[initial(icon_state)]_2"
	else
		icon_state = "[initial(icon_state)]_3"

/// Find the flooring this stack would install over exposed plating.
/obj/item/stack/proc/get_build_flooring()
	var/list/flooring_types = GET_SINGLETON_SUBTYPE_MAP(/singleton/flooring)
	for(var/flooring_type in flooring_types)
		var/singleton/flooring/candidate = flooring_types[flooring_type]
		if(candidate.accepts_build_material(src))
			return candidate
	return null

//Return 1 if an immediate subsequent call to use() would succeed.
//Ensures that code dealing with stacks uses the same logic
/obj/item/stack/proc/can_use(var/used, var/mob/user=null)
	if (get_amount() < used)
		if(user && isrobot(user))
			to_chat(user, SPAN_WARNING("You don't have enough charge left in your synthesizer!"))
		return 0
	return 1

/obj/item/stack/use(var/used)
	if (!can_use(used))
		return 0
	if(!uses_charge)
		amount -= used
		if (amount <= 0)
			if(ismob(loc))
				var/mob/holder = loc
				holder.remove_from_mob(src)
			qdel(src) //should be safe to qdel immediately since if someone is still using this stack it will persist for a little while longer
		update_icon()
		return 1
	else
		for(var/i = 1 to charge_costs.len)
			var/datum/matter_synth/S = synths[i]
			if(!S.use_charge(charge_costs[i] * used)) // Doesn't need to be deleted
				return 0
		check_maptext(MAPTEXT_TINY_UNICODE(get_amount()))
		return 1

/obj/item/stack/proc/add(var/extra)
	if(!uses_charge)
		if(amount + extra > get_max_amount())
			return 0
		else
			amount += extra
		update_icon()
		return 1
	else if(!synths || synths.len < uses_charge)
		return 0
	else
		for(var/i = 1 to uses_charge)
			var/datum/matter_synth/S = synths[i]
			S.add_charge(charge_costs[i] * extra)
		check_maptext(MAPTEXT_TINY_UNICODE(get_amount()))

/*
	The transfer and split procs work differently than use() and add().
	Whereas those procs take no action if the desired amount cannot be added or removed these procs will try to transfer whatever they can.
	They also remove an equal amount from the source stack.
*/

//attempts to transfer amount to S, and returns the amount actually transferred
/obj/item/stack/proc/transfer_to(obj/item/stack/S, var/tamount=null, var/type_verified)
	if (!get_amount())
		return 0
	if ((stacktype != S.stacktype) && !type_verified)
		return 0
	if (isnull(tamount))
		tamount = src.get_amount()

	var/transfer = max(min(tamount, src.get_amount(), (S.get_max_amount() - S.get_amount())), 0)

	var/orig_amount = src.get_amount()
	if (transfer && src.use(transfer))
		S.add(transfer)
		if (prob(transfer/orig_amount * 100))
			transfer_fingerprints_to(S)
			if(blood_DNA)
				S.blood_DNA |= blood_DNA
		return transfer
	return 0

//creates a new stack with the specified amount
/obj/item/stack/proc/split(var/tamount)
	if (!get_amount())
		return null

	var/transfer = max(min(tamount, src.amount, initial(max_amount)), 0)

	var/orig_amount = src.get_amount()
	if (transfer && src.use(transfer))
		var/obj/item/stack/newstack = new src.stacktype(loc, transfer)
		newstack.color = color
		if (prob(transfer/orig_amount * 100))
			transfer_fingerprints_to(newstack)
			if(blood_DNA)
				newstack.blood_DNA |= blood_DNA
		return newstack
	return null

/obj/item/stack/proc/get_amount()
	if(uses_charge)
		if(!synths || synths.len < uses_charge)
			return 0
		var/datum/matter_synth/S = synths[1]
		. = round(S.get_charge() / charge_costs[1])
		if(charge_costs.len > 1)
			for(var/i = 2 to charge_costs.len)
				S = synths[i]
				. = min(., round(S.get_charge() / charge_costs[i]))
		return
	return amount

/obj/item/stack/proc/get_max_amount()
	if(uses_charge)
		if(!synths || synths.len < uses_charge)
			return 0
		var/datum/matter_synth/S = synths[1]
		. = round(S.max_energy / charge_costs[1])
		if(uses_charge > 1)
			for(var/i = 2 to uses_charge)
				S = synths[i]
				. = min(., round(S.max_energy / charge_costs[i]))
		return
	return max_amount

/obj/item/stack/proc/add_to_stacks(mob/user as mob)
	for (var/obj/item/stack/item in user.loc)
		if (item==src)
			continue
		var/transfer = src.transfer_to(item)
		if (transfer)
			to_chat(user, SPAN_NOTICE("You add a new [item.singular_name] to the stack. It now contains [item.amount] [item.singular_name]\s."))
		item.update_icon()
		if(!amount)
			break

/obj/item/stack/attack_hand(mob/user as mob)
	if (user.is_holding_offhand(src))
		var/obj/item/stack/F = src.split(1)
		if (F)
			if (!user.can_use_hand())
				return
			user.put_in_hands(F)
			src.add_fingerprint(user)
			F.add_fingerprint(user)
	else
		..()
	return

/obj/item/stack/attackby(obj/item/attacking_item, mob/user)
	if (istype(attacking_item, /obj/item/stack))
		var/obj/item/stack/S = attacking_item
		if (src in user.get_inactive_held_items())
			src.transfer_to(S, 1)
		else
			src.transfer_to(S)
	else
		return ..()

/*
 * Recipe datum
 */
/datum/stack_recipe
	var/title = "ERROR"
	/// Material-independent label for the dropdown row. Crafting messages keep the full title.
	var/menu_title
	var/result_type
	var/req_amount = 1 //amount of material needed for this recipe
	var/res_amount = 1 //amount of stuff that is produced in one batch (e.g. 4 for floor tiles)
	var/max_res_amount = 1
	var/time = 0
	var/one_per_turf = 0
	var/on_floor = 0
	/// Preserve the original turf and direction across a timed build.
	var/lock_placement = FALSE
	var/use_material
	/// Reusable tool checked by the crafting menu, independent of batch size.
	var/required_tool
	/**
	 * Assoc list of required skills to required skill levels. Requirements are taken as a "soft" requirement used to generate a "skill difference", which is applied as a modifier to a d20 roll.
	 * This roll currently just affects the name of the resulting item and is for fun, but should be later expanded to have more unique effects.
	 * THIS MAY ONLY HAVE /datum/component/skill/skill_name in it. I WILL DESTROY YOU IF YOU PUT ANYTHING ELSE IN HERE.
	 */
	var/alist/required_skills_soft

	/**
	 * Assoc list of required skills to required skill levels. This is the MINIMUM to craft the item.
	 * You must have ALL these skills at that level to see the item as craftable.
	 * THIS MAY ONLY HAVE /datum/component/skill/skill_name in it. I WILL DESTROY YOU IF YOU PUT ANYTHING ELSE IN HERE.
	 */
	var/alist/required_skills_hard

/datum/stack_recipe/New(title, obj/result_type, req_amount = 1, res_amount = 1, max_res_amount = 1, time = 0, one_per_turf = 0, on_floor = 0, supplied_material = null, alist/required_skills_soft, alist/required_skills_hard, required_tool)
	src.title = title || initial(result_type.name)
	src.result_type = result_type
	if(ispath(result_type, /obj/structure))
		var/obj/structure/S = result_type
		src.req_amount = initial(S.build_amt) ? initial(S.build_amt) : req_amount
	else
		src.req_amount = req_amount
	src.res_amount = res_amount
	src.max_res_amount = max_res_amount
	src.time = time
	src.one_per_turf = one_per_turf
	src.on_floor = on_floor
	src.use_material = supplied_material
	src.required_tool = required_tool
	src.required_skills_soft = required_skills_soft
	src.required_skills_hard = required_skills_hard

/datum/stack_recipe/proc/create_product(loc, dir, mob/user)
	if(use_material)
		return new result_type(loc, use_material)
	return new result_type(loc)

/datum/stack_recipe/proc/Produce(amount = 1, loc = null, dir = NORTH, mob/user = null, skill_diff = 0)
	if(amount < 1)
		return null
	var/obj/product = create_product(loc, dir, user)
	product.set_dir(dir)
	product.add_fingerprint(user)
	product.on_stack_crafted(amount, user)
	return product
