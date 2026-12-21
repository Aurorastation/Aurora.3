/***********
* Implants *
***********/
/datum/uplink_item/item/implants
	category = /datum/uplink_category/implants

/datum/uplink_item/item/implants/imp_freedom
	name = "Freedom Implant"
	telecrystal_cost = 1
	desc = "A box containing a freedom implant case and implanter."
	path = /obj/item/storage/box/syndie_kit/imp_freedom

/datum/uplink_item/item/implants/imp_emp
	name = "EMP Implant"
	telecrystal_cost = 1
	desc = "A box containing an EMP implant case and implanter."
	path = /obj/item/storage/box/syndie_kit/imp_emp

/datum/uplink_item/item/implants/imp_explosive
	name = "Explosive Implant (DANGER!)"
	bluecrystal_cost = 3
	desc = "A box containing an explosive implant case and implanter. Use the implant case with the implant pad to set the explosion size, trigger phrase, and trigger code."
	path = /obj/item/storage/box/syndie_kit/imp_explosive

/datum/uplink_item/item/implants/imp_deadman
	name = "Deadman Implant (DANGER!)"
	bluecrystal_cost = 3
	desc = "A box containing an explosive implant and implanter. The implant monitors vitals and will detonate when the subject dies."
	path = /obj/item/storage/box/syndie_kit/imp_deadman

/datum/uplink_item/item/implants/imp_uplink
	name = "Uplink Implant"
	path = /obj/item/implanter/uplink

/datum/uplink_item/item/implants/imp_uplink/New()
	..()
	telecrystal_cost = round(DEFAULT_TELECRYSTAL_AMOUNT / 2)
	desc = "Contains [round((DEFAULT_TELECRYSTAL_AMOUNT / 2) * 0.8)] Telecrystal\s"

/datum/uplink_item/item/implants/aug_combitool
	name = "Combitool Augment Implanter"
	bluecrystal_cost = 1
	desc = "An augment implanter, with the combitool augment."
	path = /obj/item/augment_implanter/combitool

/datum/uplink_item/item/implants/aug_health_scanner
	name = "Health Scanner Augment Implanter"
	bluecrystal_cost = 1
	desc = "An augment implanter, with the integrated health scanner augment."
	path = /obj/item/augment_implanter/health_scanner

/datum/uplink_item/item/implants/hiveshield
	name = "Vaurca Hivenet Defense Implanter"
	bluecrystal_cost = 1
	desc = "An augment implanter, with a Hivenet defense augment. ONLY WORKS ON VAURCA!"
	path = /obj/item/augment_implanter/hivenet_shield

/datum/uplink_item/item/implants/hivewarfare
	name = "Vaurca Hivenet Warfare Suite"
	bluecrystal_cost = 5
	desc = "A augment implanter, with a Hivenet defense augment and electronic warfare suite. ONLY WORKS ON VAURCA!"
	path = /obj/item/augment_implanter/hivenet_warfare

/datum/uplink_item/item/implants/telefreedom_kit
	name = "Telefreedom Kit"
	bluecrystal_cost = 15
	item_limit = 1
	desc = "A box containing a telefreedom full kit, which allows you to teleport to a linked telepad that you \
			will build once. Comes with everything you need for 4 people. You supply the screwdriver and have to build it."
	path = /obj/item/storage/box/telefreedom_kit

/datum/uplink_item/item/implants/auxiliary_heart
	name = "Galatean Auxiliary Heart Implanter"
	bluecrystal_cost = 3
	telecrystal_cost = 3
	desc = "An augment implanter, with a Auxiliary Heart bioaug. ONLY WORKS ON HUMANS!"
	path = /obj/item/augment_implanter/auxiliary_heart

/datum/uplink_item/item/implants/gravity_adaptations
	name = "Galatean Gravity Adaptations Implanter"
	bluecrystal_cost = 1
	telecrystal_cost = 1
	desc = "An augment implanter, with a Gravity Adaptations bioaug. ONLY WORKS ON OFF-WORLDERS!"
	path = /obj/item/augment_implanter/gravity_adaptations

/datum/uplink_item/item/implants/mind_blanker
	name = "Galatean Mind Blanker Implanter"
	bluecrystal_cost = 2
	telecrystal_cost = 2
	desc = "An augment implanter, with a Mind Blanker bioaug. ONLY WORKS ON HUMANS!"
	path = /obj/item/augment_implanter/mind_blanker

/datum/uplink_item/item/implants/mind_blanker_lethal
	name = "Galatean Mind Blanker (Lethal) Implanter"
	bluecrystal_cost = 4
	telecrystal_cost = 4
	desc = "An augment implanter, with a Lethal Mind Blanker bioaug. ONLY WORKS ON HUMANS!"
	path = /obj/item/augment_implanter/mind_blanker_lethal

/datum/uplink_item/item/implants/platelet_factories
	name = "Galatean Platelet Factories Implanter"
	bluecrystal_cost = 3
	telecrystal_cost = 3
	desc = "An augment implanter, with a Platelet Factories bioaug. ONLY WORKS ON HUMANS!"
	path = /obj/item/augment_implanter/platelet_factories

/datum/uplink_item/item/implants/subdermal_carapace
	name = "Galatean Subdermal Carapace Implanter"
	bluecrystal_cost = 5
	telecrystal_cost = 5
	desc = "An augment implanter, with a Subdermal Carapace bioaug. ONLY WORKS ON HUMANS!"
	path = /obj/item/augment_implanter/subdermal_carapace

/datum/uplink_item/item/implants/phoronic_induction
	name = "Militarized SMES Induction Link Implanter"
	desc = "Charges the power cell of a held device or weapon once every five minutes."
	telecrystal_cost = 2
	path = /obj/item/augment_implanter/phoronic_induction

/datum/uplink_item/item/implants/phoronic_magattract
	name = "Militarized MagAttract Implanter"
	desc = "Draws loose items and people within six tiles toward you after a short windup."
	telecrystal_cost = 2
	path = /obj/item/augment_implanter/phoronic_magattract

/datum/uplink_item/item/implants/phoronic_neural_wiring
	name = "Militarized PhoronBoost Neural Wiring Implanter"
	desc = "Temporarily boosts combat skills and allows up to six dashes per overclock, with ten seconds between dashes. Overclocking again within ten minutes risks a seizure and brain damage."
	telecrystal_cost = 3
	path = /obj/item/augment_implanter/phoronic_neural_wiring

/datum/uplink_item/item/implants/phoronic_fangs
	name = "Organophoronic Fangs Implanter"
	desc = "Installs single-dose toxic fangs that poison an aggressively grabbed target and their wearer."
	telecrystal_cost = 3
	path = /obj/item/augment_implanter/phoronic_fangs

/datum/uplink_item/item/implants/phoronic_ecm
	name = "Integrated SuperECM Emitter Implanter"
	desc = "Jams nearby radios for five seconds, once every two minutes."
	telecrystal_cost = 2
	path = /obj/item/augment_implanter/phoronic_ecm

/datum/uplink_item/item/implants/phoronic_fang_applicator
	name = "Organophoronic Fang Applicator"
	desc = "A single-use refill for an installed Organophoronic Fangs bioaugment."
	telecrystal_cost = 2
	path = /obj/item/phoronic_fang_applicator
