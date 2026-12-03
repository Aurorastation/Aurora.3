///from base of mob/living/death(): (gibbed)
#define COMSIG_LIVING_DEATH "living_death"
/// Sent after standard object buckling or unbuckling: (obj/new_buckle, null when unbuckled)
#define COMSIG_LIVING_SET_BUCKLED "living_set_buckled"
/// Before a structure climb starts: (list/climb_data). Listeners may change climb_data["climb_delay"].
#define COMSIG_LIVING_CLIMB_STRUCTURE "climb_over_structure"
/// From /mob/living/proc/stop_leaning()
#define COMSIG_LIVING_STOPPED_LEANING "living_stopped_leaning"

/// From code\datums\components\mob_footsteps.dm
#define COMSIG_MOB_REMOVE_FOOTSTEP_SOUND "mob_remove_foostep"
/// From code\datums\components\mob_footsteps.dm
#define COMSIG_MOB_ADD_FOOTSTEP_SOUND "mob_add_footstep"
