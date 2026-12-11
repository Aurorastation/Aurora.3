/obj/item/organ/internal/augment/service_jack
	name = "headcase EMSI datajack"
	desc = "An Einstein Mechatronic Service Interface port which permits a standardized interface jack \
	to connect to the wearer's installed augments and prosthetics. This one is located by the neck."
	icon_state = "augment"
	action_button_name = "Extend or Retract Neck EMSI Cable"
	action_button_icon = "augment-tool"
	activable = TRUE
	cooldown = 0
	parent_organ = BP_HEAD
	organ_tag = BP_AUG_SERVICE_JACK_HEAD
	max_damage = 20
	relative_size = 5

	var/obj/item/access_cable/emsi/access_cable

/obj/item/organ/internal/augment/service_jack/Initialize()
	. = ..()
	access_cable = new(src, src, owner)

/obj/item/organ/internal/augment/service_jack/replaced(mob/living/carbon/human/target, obj/item/organ/external/affected)
	. = ..()
	if(!QDELETED(access_cable))
		access_cable.beam_anchor = owner

/obj/item/organ/internal/augment/service_jack/removed(mob/living/carbon/human/target, mob/living/user, drop_organ = TRUE, detach = TRUE)
	disconnect_cables()
	if(!QDELETED(access_cable))
		access_cable.beam_anchor = null
	return ..()

/obj/item/organ/internal/augment/service_jack/Destroy()
	disconnect_cables()
	QDEL_NULL(access_cable)
	return ..()

/obj/item/organ/internal/augment/service_jack/proc/disconnect_cables()
	if(!QDELETED(access_cable) && access_cable.loc != src)
		access_cable.retract(FALSE)
	var/obj/item/access_cable/incoming_cable = get_plugged_access_cable(src)
	incoming_cable?.retract()

/obj/item/organ/internal/augment/service_jack/attack_self(mob/user)
	if(!owner || user != owner || loc != owner || user.incapacitated())
		return FALSE
	if(QDELETED(access_cable))
		to_chat(user, SPAN_WARNING("Your EMSI service jack is missing its cable."))
		return FALSE

	if(access_cable.loc != src)
		owner.visible_message(SPAN_NOTICE("[owner] retracts their EMSI cable into their [src]."), SPAN_NOTICE("You retract your EMSI cable into your [src]."))
		access_cable.retract(FALSE)
		playsound(owner, 'sound/species/synthetic/access_cable_in.ogg', 50)
		return TRUE

	if(owner.get_active_hand())
		to_chat(owner, SPAN_WARNING("You need a free hand to retrieve your EMSI cable."))
		return FALSE
	. = ..()
	if(!. || !owner.put_in_active_hand(access_cable))
		return FALSE
	owner.visible_message(SPAN_NOTICE("[owner] extends an EMSI cable from their [src]."), SPAN_NOTICE("You extend an EMSI cable from your [src]."))

/obj/item/organ/internal/augment/service_jack/mechanics_hints()
	. = ..()
	. += "Use the action button with a free hand to extend the jack's built-in access cable. Use the button again to retract it."

/obj/item/organ/internal/augment/service_jack/torso
	name = "collar EMSI datajack"
	action_button_name = "Extend or Retract Collar EMSI Cable"
	desc = "An Einstein Mechatronic Service Interface port which permits a standardized interface jack \
	to connect to the wearer's installed augments and prosthetics. This one is located by the collar bone"
	parent_organ = BP_CHEST
	organ_tag = BP_AUG_SERVICE_JACK_TORSO

/obj/item/organ/internal/augment/service_jack/right_wrist
	name = "wrist EMSI datajack"
	desc = "An Einstein Mechatronic Service Interface port which permits a standardized interface jack \
	to connect to the wearer's installed augments and prosthetics. This one is for the right wrist"
	action_button_name = "Extend or Retract Right Wrist EMSI Cable"
	parent_organ = BP_R_HAND
	organ_tag = BP_AUG_SERVICE_JACK_R_WRIST

/obj/item/organ/internal/augment/service_jack/left_wrist
	name = "wrist EMSI datajack"
	desc = "An Einstein Mechatronic Service Interface port which permits a standardized interface jack \
	to connect to the wearer's installed augments and prosthetics. This one is for the left wrist"
	action_button_name = "Extend or Retract Left Wrist EMSI Cable"
	parent_organ = BP_L_HAND
	organ_tag = BP_AUG_SERVICE_JACK_L_WRIST
