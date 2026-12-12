/*
 * Defines the helmets, gloves and shoes for rigs.
 */

/obj/item/clothing/head/helmet/space/rig
	name = "helmet"
	item_flags = ITEM_FLAG_THICK_MATERIAL|ITEM_FLAG_INJECTION_PORT
	flags_inv = 		 HIDEEARS|HIDEEYES|HIDEFACE|BLOCKHAIR
	body_parts_covered = HEAD|FACE|EYES
	heat_protection =    HEAD|FACE|EYES
	cold_protection =    HEAD|FACE|EYES
	light_range = 4
	contained_sprite = FALSE

/obj/item/clothing/head/helmet/space/rig/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/worn_overlay = ..()
	var/obj/item/rig/suit = H.back
	if(slot == slot_head_str && istype(suit) && suit.helmet == src)
		suit.add_emissive(worn_overlay, mob_icon, mob_state)
	return worn_overlay

/obj/item/clothing/gloves/rig
	name = "gauntlets"
	item_flags = ITEM_FLAG_THICK_MATERIAL|ITEM_FLAG_INJECTION_PORT
	body_parts_covered = HANDS
	heat_protection =    HANDS
	cold_protection =    HANDS
	species_restricted = null
	gender = PLURAL
	punch_force = 5

/obj/item/clothing/shoes/magboots/rig
	name = "boots"
	body_parts_covered = FEET
	cold_protection = FEET
	heat_protection = FEET
	species_restricted = null
	gender = PLURAL
	icon_base = null
	movement_sounds = list('sound/machines/rig/rigstep.ogg')

/obj/item/clothing/shoes/magboots/rig/advanced
	slowdown_active = 0

/obj/item/clothing/shoes/magboots/rig/medium
	movement_sounds = list('sound/machines/rig/rigstep_medium.ogg')

/obj/item/clothing/shoes/magboots/rig/heavy
	movement_sounds = list('sound/machines/rig/rigstep_heavy.ogg')

/obj/item/clothing/shoes/magboots/rig/chonk
	movement_sounds = list('sound/machines/rig/rigstep_chonk.ogg')

/obj/item/clothing/suit/space/rig
	name = "chestpiece"
	allowed = list(/obj/item/flashlight,/obj/item/tank,/obj/item/suit_cooling_unit)
	body_parts_covered = UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	heat_protection =    UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	cold_protection =    UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	flags_inv =          HIDEJUMPSUIT|HIDETAIL
	item_flags =         ITEM_FLAG_THICK_MATERIAL|ITEM_FLAG_AIRTIGHT|ITEM_FLAG_INJECTION_PORT
	slowdown = 0
	//will reach 10 breach damage after 25 laser carbine blasts, 3 revolver hits, or ~1 PTR hit. Completely immune to smg or sts hits.
	breach_threshold = 38
	resilience = 0.2
	can_breach = 1
	contained_sprite = FALSE

	supporting_limbs = list()

/obj/item/clothing/suit/space/rig/get_mob_overlay(mob/living/carbon/human/H, mob_icon, mob_state, slot)
	var/image/worn_overlay = ..()
	var/obj/item/rig/suit = H.back
	if(slot == slot_wear_suit_str && istype(suit) && suit.chest == src)
		suit.add_emissive(worn_overlay, mob_icon, mob_state)
	return worn_overlay

//TODO: move this to modules
/obj/item/clothing/head/helmet/space/rig/proc/prevent_track()
	return 0

/obj/item/clothing/gloves/rig/Touch(atom/A, mob/user, proximity)
	return rig_touch(A, user, proximity)

/obj/item/clothing/gloves/lightrig/Touch(atom/A, mob/user, proximity)
	return rig_touch(A, user, proximity)

/obj/item/clothing/gloves/proc/rig_touch(atom/A, mob/user, proximity)

	if(!A || !proximity)
		return 0

	var/mob/living/carbon/human/H = loc
	if(!istype(H) || user != H || !H.back)
		return 0

	var/obj/item/rig/suit = H.back
	if(!istype(suit) || suit.gloves != src || !suit.installed_modules.len)
		return 0

	for(var/obj/item/rig_module/module in suit.installed_modules)
		if(module.active && module.activates_on_touch)
			if(module.do_engage(A, H))
				return 1

	return 0

//Rig pieces for non-spacesuit based rigs

/obj/item/clothing/head/lightrig
	name = "mask"
	body_parts_covered = HEAD|FACE|EYES
	heat_protection =    HEAD|FACE|EYES
	cold_protection =    HEAD|FACE|EYES
	item_flags =         ITEM_FLAG_THICK_MATERIAL|ITEM_FLAG_AIRTIGHT|ITEM_FLAG_INJECTION_PORT
	allow_hair_covering = FALSE

/obj/item/clothing/suit/lightrig
	name = "suit"
	allowed = list(/obj/item/flashlight)
	body_parts_covered = UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	heat_protection =    UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	cold_protection =    UPPER_TORSO|LOWER_TORSO|LEGS|ARMS
	flags_inv =          HIDEJUMPSUIT
	item_flags =         ITEM_FLAG_THICK_MATERIAL|ITEM_FLAG_INJECTION_PORT

/obj/item/clothing/shoes/lightrig
	name = "boots"
	body_parts_covered = FEET
	cold_protection = FEET
	heat_protection = FEET
	species_restricted = null
	item_flags = ITEM_FLAG_THICK_MATERIAL|ITEM_FLAG_INJECTION_PORT
	gender = PLURAL

/obj/item/clothing/gloves/lightrig
	name = "gloves"
	body_parts_covered = HANDS
	heat_protection =    HANDS
	cold_protection =    HANDS
	item_flags = ITEM_FLAG_THICK_MATERIAL|ITEM_FLAG_INJECTION_PORT
	species_restricted = null
	gender = PLURAL
