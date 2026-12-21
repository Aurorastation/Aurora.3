/obj/item/organ/internal/machine/surge
	name = "surge preventor"
	desc = "A rechargeable device that protects against five EMP pulses. It regenerates one charge every five minutes without an EMP hit."
	icon = 'icons/obj/organs/ipc_organs.dmi'
	icon_state = "ipc_surge_protector"
	organ_tag = BP_SURGE_PROTECTOR
	parent_organ = BP_CHEST
	vital = FALSE
	robotic_sprite = FALSE

	max_damage = 30
	relative_size = 30

	var/surge_left = 5
	var/broken = 0
	var/max_charges = 5
	/// Time without an EMP required to regenerate one charge.
	var/recharge_interval = 5 MINUTES
	var/recharge_progress = 0

/obj/item/organ/internal/machine/surge/Initialize()
	robotize()
	. = ..()

/obj/item/organ/internal/machine/surge/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "This module holds [max_charges] charges. Blocking an EMP uses one charge; blocking a stun ion bolt uses half a charge."
	. += "While installed, it regenerates one charge every [recharge_interval / (1 MINUTE)] minutes. Every EMP hit restarts this timer, even when the module is depleted."
	. += "When it has two or fewer charges, apply a full tube of regular nanopaste to the IPC and select Recharge to restore all [max_charges] charges. This consumes the full tube and does not require surgery. Modified nanopaste can also refill it."
	. += "You can check the remaining charges in Internal Diagnostics."

/obj/item/organ/internal/machine/surge/get_diagnostics_info()
	return "Surge protection charges: [surge_left]/[max_charges]"

/obj/item/organ/internal/machine/surge/process(seconds_per_tick)
	..()

	if(!owner || (status & ORGAN_DEAD))
		return

	if(surge_left >= max_charges)
		return

	recharge_progress += seconds_per_tick * 1 SECOND
	if(recharge_progress >= recharge_interval)
		restore_charges(1)
		recharge_progress = 0

/// Every EMP hit delays regeneration, even if there are too few charges to block it.
/obj/item/organ/internal/machine/surge/proc/try_absorb_emp(charge_cost = 1)
	recharge_progress = 0
	if(surge_left < charge_cost)
		return FALSE
	surge_left -= charge_cost
	if(!surge_left)
		broken = TRUE
		icon_state = "surge_ipc_broken"
	return TRUE

/obj/item/organ/internal/machine/surge/proc/restore_charges(charges)
	surge_left = min(surge_left + charges, max_charges)
	if(surge_left > 0)
		broken = FALSE
		icon_state = initial(icon_state)

/obj/item/organ/internal/machine/surge/proc/recharge()
	restore_charges(max_charges)
	recharge_progress = 0

/obj/item/organ/internal/machine/surge/advanced
	name = "advanced surge preventor"
	desc = "A rechargeable device that protects against five EMP pulses. It regenerates one charge every two minutes without an EMP hit."
	recharge_interval = 2 MINUTES
