/singleton/psionic_power/spasm
	name = "Spasm"
	desc = "Force a target to drop the items in its hands. Note that this has a hefty power use and cooldown."
	icon_state = "genetics_closed"
	point_cost = 1
	ability_flags = PSI_FLAG_EVENT
	spell_path = /obj/item/spell/spasm

/obj/item/spell/spasm
	name = "spasm"
	desc = "Made you drop your gun."
	icon_state = "control"
	item_icons = null
	cast_methods = CAST_RANGED
	aspect = ASPECT_PSIONIC
	cooldown = 100
	/// This looks like a lot, but this ability is really strong.
	psi_cost = 20

/obj/item/spell/spasm/on_ranged_cast(atom/hit_atom, mob/user, bypass_psi_check)
	if(!ishuman(hit_atom))
		to_chat(user, SPAN_WARNING("That won't work!"))
		return
	. = ..()
	if(!.)
		return
	var/mob/living/carbon/human/H = hit_atom
	var/psi_blocked = H.is_psi_blocked(user, FALSE)
	if(psi_blocked)
		to_chat(user, psi_blocked)
		return
	H.drop_l_hand()
	H.drop_r_hand()
	to_chat(H, SPAN_DANGER("Your mind is filled by an acute pain making you drop what you're holding!"))
	H.flash_pain(50)
	try_deal_psychic_damage(H, user, psi_damage = -6, psi_sensitivity_multiplier = -1, adpi_chance = 5, moodlet_type = /datum/moodlet/psiren_psi_damage/psionic_assault)
