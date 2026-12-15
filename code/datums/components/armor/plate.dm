/datum/component/armor/plate
	full_block_message = "Your armor plate blocks the blow!"
	partial_block_message = "Your armor plate softens the blow!"

	/// The connected armor plate on this component. Health is tracked on the physical item.
	var/obj/item/armor_plate/plate
	/// A list of recorded shots taken, for LARP.
	var/list/recorded_hits
	/// How fast armor degrades with blocked damage.
	var/armor_degradation_coef = 1
	/// The effectiveness of our blocking.
	var/effectiveness = 1

/datum/component/armor/plate/Initialize(list/armor, armor_type, hidden)
	. = ..()
	if(!istype(parent, /obj/item/armor_plate))
		log_debug("Armor component spawned with invalid plate: [parent]")
		return COMPONENT_INCOMPATIBLE

	plate = parent

/datum/component/armor/plate/Destroy(force)
	plate = null
	return ..()

/datum/component/armor/plate/on_blocking(damage, damage_type, damage_flags, penetration_pips, blocked)
	plate.add_true_damage(damage * armor_degradation_coef)
	effectiveness = plate.health / plate.maxhealth
	to_chat(parent, SPAN_HIGHDANGER("Your armor plate is damaged! It is now at [floor(effectiveness * 100)]% effectiveness."))
	if(plate.health <= 0 && !(plate.plate_flags & ARMOUR_PLATE_BROKEN))
		var/mob/M = parent
		M.balloon_alert(M, "PLATE SHATTERED!")
		to_chat(M, SPAN_HIGHDANGER("Your [plate] shatters!"))
		plate.plate_flags |= ARMOUR_PLATE_BROKEN
		playsound(M, 'sound/effects/synth_armor_break.ogg', 50) //todomatt new sound (or maybe just rename this one?)

