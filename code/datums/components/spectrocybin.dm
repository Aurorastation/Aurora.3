/// Ghost sight outlasts the reagent, but can be ended by medical removal.
/datum/component/timed_life/spectrocybin
	var/mob/living/carbon/human/owner

/datum/component/timed_life/spectrocybin/Initialize(lifetime_seconds = 0)
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	. = ..()
	owner = parent
	owner.add_see_invisible_modifier(src, SEE_INVISIBLE_CULT)
	RegisterSignal(owner, COMSIG_CARBON_REAGENT_REMOVED, PROC_REF(on_reagent_removed))
	RegisterSignal(owner, COMSIG_CARBON_REAGENTS_PURGED, PROC_REF(on_purged))

/datum/component/timed_life/spectrocybin/Destroy()
	if(owner)
		UnregisterSignal(owner, list(COMSIG_CARBON_REAGENT_REMOVED, COMSIG_CARBON_REAGENTS_PURGED))
		owner.remove_see_invisible_modifier(src)
		if(!QDELING(owner))
			to_chat(owner, SPAN_NOTICE("Your glimpse of the world beyond fades away."))
	owner = null
	return ..()

/datum/component/timed_life/spectrocybin/proc/on_reagent_removed(datum/source, reagent_type, amount, metabolized)
	SIGNAL_HANDLER
	if(reagent_type == /singleton/reagent/toxin/spectrocybin && !metabolized)
		qdel(src)

/datum/component/timed_life/spectrocybin/proc/on_purged()
	SIGNAL_HANDLER
	qdel(src)
