/obj/item/organ/internal/augment/health_scanner
	default_action_type = /datum/action/item_action/organ/internal_control
	activation_incapacitation_flags = INCAPACITATION_DEFAULT & ~(INCAPACITATION_FORCELYING|INCAPACITATION_RESTRAINED)
	name = "integrated health scanner"
	action_button_name = "Activate Health Scanner"
	action_button_icon = "health"
	organ_tag = BP_AUG_HEALTHSCAN
	activable = TRUE
	cooldown = 8

/obj/item/organ/internal/augment/health_scanner/Initialize()
	. = ..()
	src.LoadComponent(/datum/component/health_analyzer)

/obj/item/organ/internal/augment/health_scanner/attack_self(var/mob/user)
	. = ..()
	if(!.)
		return FALSE

	var/datum/component/health_analyzer/h_analyzer = src.GetComponent(/datum/component/health_analyzer)
	if(!h_analyzer)
		return
	h_analyzer.health_scan_mob(owner, owner, TRUE, FALSE)
