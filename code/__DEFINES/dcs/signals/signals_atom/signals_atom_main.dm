// Main atom signals. Format:
// When the signal is called: (signal arguments)
// All signals send the source datum of the signal as the first argument

// /atom signals
/// Sent after an access marker finishes applying its access requirements.
#define COMSIG_ATOM_ACCESS_MARKER_APPLIED "atom_access_marker_applied"
//from SSatoms InitAtom - Only if the  atom was not deleted or failed initialization
#define COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZE "atom_init_success"
//from SSatoms InitAtom - Only if the  atom was not deleted or failed initialization and has a loc
#define COMSIG_ATOM_AFTER_SUCCESSFUL_INITIALIZED_ON "atom_init_success_on"
/// From atom/examine() after displaying the text: (examine_text).
#define COMSIG_ATOM_EXAMINE "atom_examine"
/// From atom/get_examine_text(): (mob/user, distance, is_adjacent, list/examine_text, infix, suffix, show_extended).
#define COMSIG_ATOM_GET_EXAMINE_TEXT "atom_get_examine_text"
/// From atom/examine_descriptor(): (mob/user, &descriptor).
#define COMSIG_ATOM_EXAMINE_DESCRIPTOR "atom_examine_descriptor"
/// From atom/update_desc_blocks() after building the description blocks: (mob/user, distance, is_adjacent).
#define COMSIG_ATOM_UPDATE_DESC_BLOCKS "atom_update_desc_blocks"
/// From atom/Topic(), before handling examine links: (href, list/href_list).
#define COMSIG_ATOM_EXAMINE_TOPIC "atom_examine_topic"
	#define COMPONENT_HANDLED_EXAMINE_TOPIC (1<<0)
/// From atom/get_visible_name(): (add_id_name, force_real_name, &visible_name).
#define COMSIG_ATOM_GET_VISIBLE_NAME "atom_get_visible_name"
/// From atom/UpdateOverlays(), after applying the completed overlays.
#define COMSIG_ATOM_OVERLAYS_UPDATED "atom_overlays_updated"
/// From atom/assembly_hints(): (mob/user, distance, is_adjacent, list/hints).
#define COMSIG_ATOM_ASSEMBLY_HINTS "atom_assembly_hints"
/// From atom/disassembly_hints(): (mob/user, distance, is_adjacent, list/hints).
#define COMSIG_ATOM_DISASSEMBLY_HINTS "atom_disassembly_hints"
/// From atom/mechanics_hints(): (mob/user, distance, is_adjacent, list/hints).
#define COMSIG_ATOM_MECHANICS_HINTS "atom_mechanics_hints"
/// From atom/condition_hints(): (mob/user, distance, is_adjacent, list/hints).
#define COMSIG_ATOM_CONDITION_HINTS "atom_condition_hints"
/// From atom/upgrade_hints(): (mob/user, distance, is_adjacent, list/hints).
#define COMSIG_ATOM_UPGRADE_HINTS "atom_upgrade_hints"
/// From atom/antagonist_hints(): (mob/user, distance, is_adjacent, list/hints).
#define COMSIG_ATOM_ANTAGONIST_HINTS "atom_antagonist_hints"
/// From atom/feedback_hints(): (mob/user, distance, is_adjacent, list/hints).
#define COMSIG_ATOM_FEEDBACK_HINTS "atom_feedback_hints"
///from base of atom/examine_tags(): (/mob, list/examine_tags)
#define COMSIG_ATOM_EXAMINE_TAGS "atom_examine_tags"
///from base of atom/Entered(): (atom/movable/arrived, atom/old_loc, list/atom/old_locs)
#define COMSIG_ATOM_ENTERED "atom_entered"
/// Sent from the atom that just Entered src. From base of atom/Entered(): (/atom/destination, atom/old_loc, list/atom/old_locs)
#define COMSIG_ATOM_ENTERING "atom_entering"
///from base of atom/Exit(): (/atom/movable/leaving, direction)
#define COMSIG_ATOM_EXIT "atom_exit"
	#define COMPONENT_ATOM_BLOCK_EXIT (1<<0)
///from base of atom/Exited(): (atom/movable/gone, direction)
#define COMSIG_ATOM_EXITED "atom_exited"
///from base of atom/Bumped(): (/atom) **DIFFERS FROM TG THAT IS /atom/movable**
#define COMSIG_ATOM_BUMPED "atom_bumped"
///from base of atom/has_gravity(): (turf/location, list/forced_gravities)
#define COMSIG_ATOM_HAS_GRAVITY "atom_has_gravity"

///from base of atom/set_dir(): (old_dir, new_dir). Called before the direction changes.
#define COMSIG_ATOM_DIR_CHANGE "atom_dir_change"

///called when an atom starts orbiting another atom: (atom)
#define COMSIG_ATOM_ORBIT_BEGIN "atom_orbit_begin"
///called when an atom stops orbiting another atom: (atom)
#define COMSIG_ATOM_ORBIT_STOP "atom_orbit_stop"

///from base of atom/throw_impact, sent by the target hit by a thrown object. (hit_atom, thrown_atom, datum/thrownthing/throwingdatum)
#define COMSIG_ATOM_PREHITBY "atom_pre_hitby"
	#define COMSIG_HIT_PREVENTED (1<<0)
///from base of atom/hitby(atom/movable/AM, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
#define COMSIG_ATOM_HITBY "atom_hitby"

/// Called on [/atom/SpinAnimation()] : (speed, loops, segments, angle)
#define COMSIG_ATOM_SPIN_ANIMATION "atom_spin_animation"

/// Called when certain atoms are deconstructed, currently implemented on walls and floors
#define COMSIG_ATOM_DECONSTRUCTED "atom_deconstructed"

/// From /atom/proc/set_density(new_value) for when an atom changes density
#define COMSIG_ATOM_DENSITY_CHANGED "atom_density_change"

//from atom/set_light(): (l_range, l_power, l_color, mask_type)
#define COMSIG_ATOM_SET_LIGHT "atom_set_light"
	#define COMPONENT_BLOCK_LIGHT_UPDATE (1<<0)

///Called right before the atom changes the value of light_range to a different one, from base atom/set_light_range(): (new_range)
#define COMSIG_ATOM_SET_LIGHT_RANGE "atom_set_light_range"
///Called right after the atom changes the value of light_range to a different one, from base atom/set_light_range(): (old_range)
#define COMSIG_ATOM_UPDATE_LIGHT_RANGE "atom_update_light_range"
///Called right before the atom changes the value of light_power to a different one, from base atom/set_light_power(): (new_power)
#define COMSIG_ATOM_SET_LIGHT_POWER "atom_set_light_power"
///Called right after the atom changes the value of light_power to a different one, from base atom/set_light_power(): (old_power)
#define COMSIG_ATOM_UPDATE_LIGHT_POWER "atom_update_light_power"
///Called right before the atom changes the value of light_color to a different one, from base atom/set_light_color(): (new_color)
#define COMSIG_ATOM_SET_LIGHT_COLOR "atom_set_light_color"
///Called right after the atom changes the value of light_color to a different one, from base atom/set_light_color(): (old_color)
#define COMSIG_ATOM_UPDATE_LIGHT_COLOR "atom_update_light_color"
///Called right before the atom changes the value of light_on to a different one, from base atom/set_light_on(): (new_value)
#define COMSIG_ATOM_SET_LIGHT_ON "atom_set_light_on"
///Called right after the atom changes the value of light_on to a different one, from base atom/set_light_on(): (old_value)
#define COMSIG_ATOM_UPDATE_LIGHT_ON "atom_update_light_on"
///Called right before the atom changes the value of light_flags to a different one, from base atom/set_light_flags(): (new_value)
#define COMSIG_ATOM_SET_LIGHT_FLAGS "atom_set_light_flags"
///Called right after the atom changes the value of light_flags to a different one, from base atom/set_light_flags(): (old_flags)
#define COMSIG_ATOM_UPDATE_LIGHT_FLAGS "atom_update_light_flags"

///Called when an atom's overlay component applies visuals: (image/mask, image/cone, atom/movable/light_holder)
#define COMSIG_ATOM_OVERLAY_LIGHT_APPLIED "atom_overlay_light_applied"
///Above, but sent to the holder of the light instead of the light source itself: (image/mask, image/cone, atom/movable/light_source)
#define COMSIG_ATOM_HOLDER_OVERLAY_LIGHT_APPLIED "atom_holder_overlay_light_applied"
///Called when an atom's overlay component hides visuals: (atom/movable/light_holder)
#define COMSIG_ATOM_OVERLAY_LIGHT_REMOVED "atom_overlay_light_removed"
///Above, but sent to the holder of the light instead of the light source itself: (atom/movable/light_source)
#define COMSIG_ATOM_HOLDER_OVERLAY_LIGHT_REMOVED "atom_holder_overlay_light_removed"
///Called when a light middleman captures or refreshes overlay light appearances.
#define COMSIG_LIGHT_MIDDLEMAN_UPDATED "light_middleman_updated"

///from base of atom/set_opacity(): (new_opacity)
#define COMSIG_ATOM_SET_OPACITY "atom_set_opacity"
