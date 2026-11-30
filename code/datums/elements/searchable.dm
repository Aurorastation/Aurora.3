/**
 * Abstract element that makes any attached atom searchable by human mobs via attack_hand.
 * Subtypes implement [produce_item] to define what items can be found.
 */
ABSTRACT_TYPE(/datum/element/searchable)
	element_flags = ELEMENT_DETACH_ON_HOST_DESTROY

	/// Base duration of a search before skill/signal modifiers.
	var/base_search_time = 12 SECONDS
	/// Base percentage chance (0-100) to find an item before skill/signal modifiers.
	var/base_find_chance = 60
	/// Base percentage chance (0-100) to injure a hand when failing to find an item.
	var/base_injury_chance = 35
	/// Minimum possible injury chance on a failed search regardless of modifiers or gloves.
	var/min_injury_chance = 5
	/// Per-host list of unique character keys that have already searched that host.
	var/list/searched_by_host = list()

/datum/element/searchable/Attach(datum/target)
	. = ..()
	if(!isatom(target) || type == /datum/element/searchable)
		return ELEMENT_INCOMPATIBLE
	RegisterSignal(target, COMSIG_ATOM_ATTACK_HAND, PROC_REF(on_attack_hand), override = TRUE)
	RegisterSignal(target, COMSIG_ATOM_MECHANICS_HINTS, PROC_REF(on_mechanics_hints), override = TRUE)

/datum/element/searchable/Detach(datum/source, ...)
	UnregisterSignal(source, COMSIG_ATOM_ATTACK_HAND)
	UnregisterSignal(source, COMSIG_ATOM_MECHANICS_HINTS)
	searched_by_host -= source
	return ..()

/datum/element/searchable/proc/on_mechanics_hints(atom/source, mob/user, list/hints, distance, is_adjacent)
	SIGNAL_HANDLER
	hints += "Click on \the [source] with an empty hand to search through it."
	if(!ishuman(user))
		return

	var/unique_string = "[user.ckey]-[user.real_name]"
	if(unique_string in searched_by_host[source])
		hints += "You have already searched through \the [source]."
	else
		hints += "You have not searched through \the [source] yet."

	var/search_time = base_search_time
	var/find_chance = base_find_chance
	var/list/modifiers = list()
	var/injury_chance = get_injury_chance(user, source, &search_time, &find_chance, modifiers)
	find_chance = round(clamp(find_chance, 0, 100))
	hints += "Your current chance of finding an item in \the [source] is [find_chance]% (taking [round(search_time / (1 SECOND), 0.1)] seconds), with a [round(injury_chance)]% injury risk if you find nothing."
	if(length(modifiers))
		hints += "Applied search modifiers: [jointext(modifiers, ", ")]."

/datum/element/searchable/proc/on_attack_hand(atom/source, mob/user)
	SIGNAL_HANDLER
	if(!ishuman(user))
		return NONE
	INVOKE_ASYNC(src, PROC_REF(do_search), source, user)
	return COMPONENT_CANCEL_ATTACK_CHAIN

/datum/element/searchable/proc/do_search(atom/source, mob/living/carbon/human/user)
	if(QDELETED(source) || QDELETED(user))
		return

	user.visible_message("<b>[user]</b> starts searching through \the [source]...", SPAN_NOTICE("You start searching through \the [source]..."))
	SEND_SIGNAL(source, COMSIG_SEARCHABLE_SEARCH_START, user)

	var/search_time = base_search_time
	var/find_chance = base_find_chance
	var/injury_chance = get_injury_chance(user, source, &search_time, &find_chance)

	if(!do_after(user, search_time, source, DO_UNIQUE))
		return

	if(SEND_SIGNAL(source, COMSIG_SEARCHABLE_SEARCH_FINISH, user) & COMPONENT_CANCEL_SEARCH)
		return

	var/unique_string = "[user.ckey]-[user.real_name]"
	if(unique_string in searched_by_host[source])
		to_chat(user, SPAN_WARNING("You already searched through \the [source], you find nothing of value, though someone else might."))
		return

	LAZYADD(searched_by_host[source], unique_string)
	if(!prob(find_chance))
		to_chat(user, SPAN_WARNING("You sift through \the [source], but fail to find anything of value."))
		if(prob(injury_chance))
			inflict_search_injury(user, source)
		return

	var/obj/item/found = produce_item(source)
	if(found)
		user.put_in_hands(found)
		to_chat(user, SPAN_NOTICE("You found \a [found]!"))
		SEND_SIGNAL(user, COMSIG_TRASH_PILE_SEARCHED, source, found)

/// Computes modified search_time, find_chance, and injury_chance (with glove protection and a hard minimum floor).
/datum/element/searchable/proc/get_injury_chance(mob/living/carbon/human/user, atom/source, search_time, find_chance, list/modifiers)
	var/injury_chance = base_injury_chance
	if(user.gloves)
		injury_chance *= 0.5
		if(modifiers)
			modifiers += "Gloves (x0.5 injury risk)"
	SEND_SIGNAL(user, COMSIG_TRASH_PILE_SEARCH, source, search_time, find_chance, &injury_chance, modifiers)
	return clamp(injury_chance, min_injury_chance, 95)

/// Inflicts a cut (with a 5% chance for a severe wound) to the searcher's active hand, accounting for armor.
/datum/element/searchable/proc/inflict_search_injury(mob/living/carbon/human/user, atom/source)
	var/hand_zone = user.hand ? BP_L_HAND : BP_R_HAND
	if(prob(5))
		user.apply_damage(rand(12, 18), DAMAGE_BRUTE, hand_zone, source, DAMAGE_FLAG_SHARP | DAMAGE_FLAG_EDGE, check_armor = MELEE)
		to_chat(user, SPAN_DANGER("You slice your hand open on something sharp hidden in \the [source]!"))
	else
		user.apply_damage(rand(4, 8), DAMAGE_BRUTE, hand_zone, source, DAMAGE_FLAG_SHARP, check_armor = MELEE)
		to_chat(user, SPAN_WARNING("You cut your hand on something sharp inside \the [source]!"))

/// Override in subtypes to instantiate and return an item found in [source].
/datum/element/searchable/proc/produce_item(atom/source)
	return null
