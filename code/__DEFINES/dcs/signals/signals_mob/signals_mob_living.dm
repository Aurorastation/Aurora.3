///from base of mob/living/death(): (gibbed)
#define COMSIG_LIVING_DEATH "living_death"
/// Sent after standard object buckling or unbuckling: (obj/new_buckle, null when unbuckled)
#define COMSIG_LIVING_SET_BUCKLED "living_set_buckled"
/// Before a structure climb starts: (list/climb_data). Listeners may change climb_data["climb_delay"].
#define COMSIG_LIVING_CLIMB_STRUCTURE "climb_over_structure"
/// From /mob/living/proc/stop_leaning()
#define COMSIG_LIVING_STOPPED_LEANING "living_stopped_leaning"
/// From /mob/living/emp_act(), once protection and armor allow an EMP to reach the contents: (severity)
#define COMSIG_LIVING_EMP_CONTENTS "living_emp_contents"

/// From code\datums\components\mob_footsteps.dm
#define COMSIG_MOB_REMOVE_FOOTSTEP_SOUND "mob_remove_foostep"
/// From code\datums\components\mob_footsteps.dm
#define COMSIG_MOB_ADD_FOOTSTEP_SOUND "mob_add_footstep"

/// From reagent holders when a carbon loses a reagent: (reagent_type, amount, metabolized).
#define COMSIG_CARBON_REAGENT_REMOVED "carbon_reagent_removed"
/// From successful dialysis or clearing a carbon's reagent holder, including an empty holder.
#define COMSIG_CARBON_REAGENTS_PURGED "carbon_reagents_purged"
