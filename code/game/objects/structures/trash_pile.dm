/obj/structure/trash_pile
	name = "trash pile"
	desc = "A heap of garbage, but maybe there's something interesting inside?"
	icon = 'icons/obj/trash_piles.dmi'
	icon_state = "randompile"
	anchored = TRUE

	var/mob/living/hider		// Someone or something hiding inside our pile

/obj/structure/trash_pile/Initialize()
	. = ..()
	if(icon_state == initial(icon_state))
		icon_state = pick(icon_states(icon) - icon_state)
	AddElement(/datum/element/searchable/trash_pile)
	RegisterSignal(src, COMSIG_SEARCHABLE_SEARCH_START, PROC_REF(on_search_start), override = TRUE)
	RegisterSignal(src, COMSIG_SEARCHABLE_SEARCH_FINISH, PROC_REF(on_search_finish), override = TRUE)

/obj/structure/trash_pile/proc/on_search_start(datum/source, mob/user)
	SIGNAL_HANDLER
	if(hider)
		to_chat(hider, SPAN_WARNING("[user] is searching the trash pile you're in!"))

/obj/structure/trash_pile/proc/on_search_finish(datum/source, mob/user)
	SIGNAL_HANDLER
	if(eject_hider(50, user))
		return COMPONENT_CANCEL_SEARCH
	return NONE

/obj/structure/trash_pile/mouse_drop_receive(atom/dropped, mob/user, params)
	if(!Adjacent(user) || use_check_and_message(user))
		return
	user.visible_message("<b>[user]</b> starts climbing into \the [src]...", SPAN_NOTICE("You start climbing into \the [src]..."))
	if(do_after(user, 3 SECONDS, src, DO_UNIQUE))
		user.visible_message("<b>[user]</b> climbs into \the [src], disappearing from sight.", SPAN_NOTICE("You climb into \the [src], finally finding a good spot to hide."))
		user.forceMove(src)
		user.set_fullscreen(TRUE, "closet_impaired", /atom/movable/screen/fullscreen/closet_impaired)
		hider = user
		if(ishuman(user) && prob(5))
			var/mob/living/carbon/human/H = user
			H.take_overall_damage(5, 0, DAMAGE_FLAG_SHARP, src)
			to_chat(user, SPAN_WARNING("You cut yourself while climbing into \the [src]!"))

/obj/structure/trash_pile/relaymove(mob/living/user, direction)
	. = ..()

	if(user.stat || user.resting) // don't care too much about use_check here, checking these will suffice
		return
	user.forceMove(get_turf(src))
	user.set_fullscreen(FALSE, "closet_impaired", /atom/movable/screen/fullscreen/closet_impaired)
	if(user == hider)
		hider = null

/obj/structure/trash_pile/attack_hand(mob/user)
	//Human mob
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		if(H.a_intent == I_HURT)
			H.visible_message("<b>[user]</b> starts taking \the [src] apart...", SPAN_NOTICE("You start taking \the [src] apart..."))
			if(do_after(user, 2 MINUTES, src, DO_UNIQUE))
				H.visible_message("<b>[user]</b> takes \the [src] apart.", SPAN_NOTICE("You takes \the [src] apart."))
				var/datum/element/searchable/trash_pile/trash_ele = SSdcs.GetElement(list(/datum/element/searchable/trash_pile))
				for(var/i = 1 to 5)
					var/obj/item/I = trash_ele.produce_item(src)
					I.forceMove(get_turf(src))
				eject_hider(100, user)
				qdel(src)
			return
	return ..()

/obj/structure/trash_pile/proc/eject_hider(var/chance, var/mob/user)
	if(hider && prob(chance))
		to_chat(hider, SPAN_DANGER("You've been discovered!"))
		hider.forceMove(get_turf(src))
		hider.set_fullscreen(FALSE, "closet_impaired", /atom/movable/screen/fullscreen/closet_impaired)
		to_chat(user, SPAN_DANGER("You discover that \the [hider] was hiding inside \the [src]!"))
		hider = null
		return TRUE
	return FALSE

/**
 * Searchable element subtype containing the trash pile loot tables.
 * Can be attached to any atom to make it searchable for trash pile loot.
 */
/datum/element/searchable/trash_pile
	var/chance_alpha	= 79	// Alpha list is junk items and normal random stuff.
	var/chance_beta		= 20	// Beta list is actually maybe some useful illegal items. If it's not alpha or gamma, it's beta.
	var/chance_gamma	= 1		// Gamma list is unique items only, and will only spawn one of each per host. This is a sub-chance of beta chance.

	/// Per-host copy of unique_gamma_template so each pile can only spawn each unique item once.
	var/list/unique_gamma_by_host = list()

	var/static/list/unique_gamma_template = list(
		/obj/item/hand_tele,
		/obj/item/rfd/construction,
		/obj/item/reagent_containers/hypospray/cmo,
		/obj/item/gun/projectile/improvised_handgun/loaded,
		/obj/item/gun/launcher/crossbow,
		/obj/item/gun/launcher/pneumatic
		)

	var/static/list/alpha_loot = list(
		/obj/item/clothing/gloves/black = 5,
		/obj/item/clothing/gloves/white = 5,
		/obj/item/storage/backpack = 5,
		/obj/item/storage/backpack/satchel = 5,
		/obj/item/storage/box = 5,
		/obj/item/clothing/head/hardhat = 4,
		/obj/item/clothing/mask/breath = 4,
		/obj/item/clothing/shoes/sneakers/black = 4,
		/obj/item/clothing/shoes/laceup = 4,
		/obj/item/clothing/shoes/laceup/brown = 4,
		/obj/item/clothing/suit/storage/hazardvest = 4,
		/obj/item/clothing/under/color/grey = 4,
		/obj/item/clothing/suit/caution = 4,
		/obj/item/cell/device = 4,
		/obj/item/reagent_containers/food/snacks/liquidfood = 4,
		/obj/item/spacecash/c1 = 4,
		/obj/item/storage/backpack/satchel/leather = 4,
		/obj/item/storage/briefcase = 4,
		/obj/item/clothing/accessory/storage/webbing = 3,
		/obj/item/clothing/gloves/botanic_leather = 3,
		/obj/item/clothing/head/hardhat/red = 3,
		/obj/item/clothing/mask/gas = 3,
		/obj/item/clothing/accessory/apron/random = 3,
		/obj/item/clothing/suit/storage/toggle/bomber = 3,
		/obj/item/clothing/suit/storage/toggle/brown_jacket = 3,
		/obj/item/clothing/suit/storage/hooded/wintercoat/hoodie = 3,
		/obj/item/clothing/suit/storage/hooded/wintercoat/hoodie/short = 3,
		/obj/item/clothing/suit/storage/hooded/wintercoat/hoodie/sleeveless = 3,
		/obj/item/storage/box/fancy/cigarettes = 3,
		/obj/item/storage/box/fancy/cigarettes/acmeco = 3,
		/obj/item/storage/box/fancy/cigarettes/blank = 3,
		/obj/item/radio/headset = 3,
		/obj/item/camera_assembly = 3,
		/obj/item/clothing/head/cone = 3,
		/obj/item/cell/high = 3,
		/obj/item/spacecash/c10 = 3,
		/obj/item/spacecash/c20 = 3,
		/obj/item/storage/backpack/duffel = 3,
		/obj/item/storage/box/unique/donkpockets = 3,
		/obj/item/storage/box/mousetraps = 3,
		/obj/item/storage/wallet = 3,
		/obj/item/clothing/gloves/yellow/budget = 2,
		/obj/item/clothing/gloves/latex = 2,
		/obj/item/clothing/head/welding = 2,
		/obj/item/clothing/mask/gas/alt = 2,
		/obj/item/clothing/mask/gas/half = 2,
		/obj/item/clothing/shoes/galoshes = 2,
		/obj/item/clothing/pants/camo = 2,
		/obj/item/clothing/under/syndicate/tacticool = 2,
		/obj/item/camera = 2,
		/obj/item/flashlight/flare = 2,
		/obj/item/flashlight/flare/glowstick/random = 2,
		/obj/item/cell/super = 2,
		/obj/item/contraband/poster = 2,
		/obj/item/reagent_containers/glass/rag = 2,
		/obj/item/storage/box/unique/donkpockets/sinpockets = 2,
		/obj/item/storage/secure/briefcase = 2,
		/obj/item/clothing/glasses/sunglasses = 1,
		/obj/item/clothing/glasses/welding = 1,
		/obj/item/clothing/gloves/yellow = 1,
		/obj/item/clothing/head/hazmat/general = 1,
		/obj/item/clothing/head/ushanka = 1,
		/obj/item/clothing/shoes/galoshes/syndie = 1,
		/obj/item/clothing/suit/hazmat/general = 1,
		/obj/item/clothing/suit/space/emergency = 1,
		/obj/item/clothing/under/gearharness = 1,
		/obj/item/clothing/under/tactical = 1,
		/obj/item/clothing/suit/armor/material/makeshift/plasteel = 1,
		/obj/item/clothing/mask/gas/voice = 1,
		/obj/item/clothing/accessory/led_collar = 1,
		/obj/item/spacecash/c100 = 1,
		/obj/item/spacecash/c200 = 1
		)

	var/static/list/beta_loot = list(
		/obj/item/storage/pill_bottle/mortaphenyl = 6,
		/obj/item/storage/pill_bottle/minaphobin = 4,
		/obj/item/storage/pill_bottle/inaprovaline = 4,
		/obj/item/seeds/ambrosiavulgarisseed = 4,
		/obj/item/gun/energy/mousegun = 4,
		/obj/item/material/knife/butterfly = 3,
		/obj/item/material/knife/butterfly/switchblade = 3,
		/obj/item/clothing/gloves/brassknuckles = 3,
		/obj/item/reagent_containers/syringe/drugs = 3,
		/obj/item/handcuffs = 2,
		/obj/item/handcuffs/legcuffs = 2,
		/obj/item/grenade/chem_grenade/gas = 2,
		/obj/item/clothing/suit/storage/vest/heavy = 1,
		/obj/item/radiojammer = 1,
		/obj/item/trap = 1,
		/obj/item/cell/hyper/empty = 1,
		/obj/item/material/knife/tacknife = 1,
		/obj/item/storage/firstaid/trauma = 1,
		/obj/item/reagent_containers/pill/dexalin_plus = 1
		)

/datum/element/searchable/trash_pile/Detach(datum/source, ...)
	unique_gamma_by_host -= source
	return ..()

/datum/element/searchable/trash_pile/produce_item(atom/source)
	var/obj/item/I
	var/luck = rand(1, 100)
	if(luck <= chance_alpha)
		I = produce_alpha_item()
	else if(luck <= chance_alpha + chance_beta)
		I = produce_beta_item()
	else if(luck <= chance_alpha + chance_beta + chance_gamma)
		I = produce_gamma_item(source)
	return I

/datum/element/searchable/trash_pile/proc/produce_alpha_item()
	var/path = pickweight(alpha_loot)
	return new path()

/datum/element/searchable/trash_pile/proc/produce_beta_item()
	var/path = pickweight(beta_loot)
	return new path()

/datum/element/searchable/trash_pile/proc/produce_gamma_item(atom/source)
	if(!unique_gamma_by_host[source])
		unique_gamma_by_host[source] = unique_gamma_template.Copy()
	var/path = pick_n_take(unique_gamma_by_host[source])
	if(path)
		return new path()
	else
		return produce_beta_item()
