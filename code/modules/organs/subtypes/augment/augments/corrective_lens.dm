/obj/item/organ/internal/augment/tool/correctivelens
	default_action_type = /datum/action/item_action/organ/internal_control
	activation_incapacitation_flags = INCAPACITATION_DEFAULT & ~(INCAPACITATION_FORCELYING|INCAPACITATION_RESTRAINED)
	name = "corrective lenses"
	icon_state = "augment-tool"
	action_button_name = "Deploy Corrective Lenses"
	action_button_icon = "augment-tool"
	parent_organ = BP_EYES
	organ_tag = BP_AUG_CORRECTIVE_LENS
	augment_type = /obj/item/clothing/glasses/aug/glasses
	aug_slot = slot_glasses_str

/obj/item/organ/internal/augment/tool/correctivelens/glare_dampener
	name = "glare dapmeners"
	icon_state = "augment-tool"
	action_button_name = "Deploy Glare Dampeners"
	organ_tag = BP_AUG_GLARE_DAMPENER
	augment_type = /obj/item/clothing/glasses/aug/welding
