/obj/item/organ/internal/augment/enhanced_vision
	default_action_type = /datum/action/item_action/organ/internal_control/vision_enhancement
	activation_incapacitation_flags = INCAPACITATION_DEFAULT & ~INCAPACITATION_RESTRAINED
	name = "vision enhanced retinas"
	desc = "Zeng Hu implants given to EMTs to assist with finding the injured. These eye implants allow one to see further than you normally could."
	icon_state = "enhanced_vision"
	organ_tag = BP_AUG_ENCHANED_VISION
	parent_organ = BP_HEAD
	action_button_name = "Activate Vision Enhanced Retinas"
	action_button_icon = "enhanced_vision"
	cooldown = 30
	activable = TRUE

/obj/item/organ/internal/augment/enhanced_vision/attack_self(var/mob/user)
	. = ..()

	if(!.)
		return FALSE

	zoom(owner, 6, 7, FALSE, FALSE)
	owner.visible_message(
		zoom ? "<b>[visual_actor(owner)]</b>'s pupils narrow..." : "<b>[visual_actor(owner)]</b>'s pupils return to normal.",
		vision_distance = 3
	)

/obj/item/organ/internal/augment/enhanced_vision/emp_act(severity)
	. = ..()

	var/obj/item/organ/internal/eyes/E = owner.get_eyes()
	if(!E)
		return

	E.take_damage(5)
