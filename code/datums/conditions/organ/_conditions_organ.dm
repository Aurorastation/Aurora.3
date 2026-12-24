/datum/condition/organ
	flags = CONDITION_FLAG_SELF_VISIBLE

	/// The organ this condition is affecting.
	var/obj/item/organ/organ
	/// The injury types required to inflict this condition. Must match one from the list.
	var/list/injury_types = list()
	/// The minimum damage required on the organ for this condition to be applied.
	var/min_damage = 0

/datum/condition/organ/Destroy()
	if(organ)
		organ = null
	return ..()

/datum/condition/organ/pre_apply(atom/movable/new_parent, injury_type)
	if(!..())
		return FALSE
	if(!istype(new_parent, /obj/item/organ))
		return FALSE
	if(length(injury_types) && !(injury_type in injury_types))
		return FALSE
	var/obj/item/organ/affected = new_parent
	if(affected.get_damage() < min_damage)
		return FALSE
	organ = new_parent
	return TRUE

/datum/condition/organ/send_critical_message(message)
	organ.owner?.visible_message(message)
