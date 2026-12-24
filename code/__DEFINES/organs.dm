#define ORGAN_CAN_FEEL_PAIN(organ) !BP_IS_ROBOTIC(organ) && (!organ.species || !(organ.species.flags & NO_PAIN))
#define ORGAN_IS_DISLOCATED(organ) (LIMB_GET_DISLOCATED(organ) > 0)
#define SOCKET_UNSHIELDED 0
#define SOCKET_SHIELDED 1
#define SOCKET_FULLSHIELDED 2

#define GET_EXTERNAL_ORGAN(M, OTAG) M.get_organ(OTAG, /obj/item/organ/external)
#define GET_INTERNAL_ORGAN(M, OTAG) M.get_organ(OTAG, /obj/item/organ/internal)

// Heart signals
/**
 * Raised on an entity whose heart is attempting to pump blood.
 * The original heart is passed in and null checked, so Registers won't need to check it elsewhere.
 * I have no way of making the heart variables private set, so the onus is on you dear contributor not to set them by event. I've set aside three variables for you to touch instead.
 * "recent_pump" controls interactions with things like CPR, stabilizer harness
 * "pulse_mod" at this step is equal to 1x, use this to insert any desired pump rate modifications.
 * "min_efficiency" controls the Floor of heart pump rate, particularly when its stopped. Default is 0.5x with CPR, 0.3x without
 */
#define COMSIG_HEART_PUMP_EVENT "heart_pump_event"

/**
 * Collects quirk-only circulation modifiers after ordinary heart pump events.
 * Arguments: heart, modifiers (associative list, string keys defined below to numeric values).
 * Handlers must only update this list; effects on organs or the world belong elsewhere.
 * Register with add_quirk_circulation_source(), unregister on removal, and call
 * invalidate_quirk_circulation_cache() whenever a registered source's values change.
 * This event runs only when the combined raw modifier cache needs rebuilding.
 * Keep quirk penalties here so their combined healthy oxygenation can be limited centrally.
 */
#define COMSIG_QUIRK_CIRCULATION_EVENT "quirk_circulation_event"
#define QUIRK_BLOOD_VOLUME_OFFSET "blood_volume_offset"
#define QUIRK_PUMP_MULTIPLIER "pump_multiplier"
#define QUIRK_MIN_EFFICIENCY_MULTIPLIER "minimum_efficiency_multiplier"
#define QUIRK_OXYGENATION_MULTIPLIER "oxygenation_multiplier"

/**
 * Raised on an entity whose blood is attempting to circulate oxygen through the body.
 * "blood_volume" is the percentage of blood vs max blood, between 0 and 100. Don't put it outside those bounds.
 * "blood_volume_mod" is the ratio of oxygen loss to health loss, representing how damaged the circulatory system is as a whole. You can safely multiply against this to include your own modifiers.
 * "oxygenated_add" represents the ratio of internal blood oxygenation to external oxygenation. Such as from Dexalin and Dexplus. Defaults to 0, so additive identity applies.
 */
#define COMSIG_BLOOD_OXYGENATION_EVENT "blood_oxygenation_event"

/**
 * Raised on a heart that is calculating its pulse.
 * "pulse_mod" Additive modifier on the pulse rate, which is an integer. Tightly control this and use it miserly.
 * "is_stable" boolean used by Inaprovaline, but can be used here by anything you want.
 * "oxy" ratio of blood oxygenation to blood volume.
 * "circulation" the percentage of blood remaining in the body from 0 to 100.
 */
#define COMSIG_HEART_PULSE_EVENT "heart_pulse_event"

/**
 * Raised on a heart that is calculating the effects of bleeds.
 */
#define COMSIG_HEART_BLEED_EVENT "heart_bleed_event"

// Liver signals
/**
 * Raised on an entity whose liver is attempting to filter blood.
 */
#define COMSIG_LIVER_FILTER_EVENT "liver_filter_event"

/**
 * Raised on an entity with the gravity weakness feature that is about to take damage from said weakness.
 * Set the canceled variable to true in order to negate said weakness.
 */
#define COMSIG_GRAVITY_WEAKNESS_EVENT "gravity_weakness_event"

/// This is raised when you want to send damage to the synthetic endoskeleton. Must supply a damage number.
#define COMSIG_DAMAGE_TO_ENDOSKELETON "machine_internal_damage"

/// Sent when the burst damage is cleared by the posibrain.
#define COMSIG_SYNTH_EMP_DAMAGE_CLEARED "emp_damage_cleared"

/// Sent when the synthetic enters self-preservation mode. Must supply a TRUE/FALSE state.
#define COMSIG_SYNTH_SET_SELF_PRESERVATION "synth_self_preservation_set"

/// Sent when endoskeleton repair is done. Must supply a number of damage healed.
#define COMSIG_SYNTH_ENDOSKELETON_REPAIR "synth_endoskeleton_repair"

/// Sent when a full endoskeleton repair is done. Unlike the normal one, also restores max_damage to initial state. No extra arguments.
#define COMSIG_SYNTH_ENDOSKELETON_FULL_REPAIR "synth_endoskeleton_full_repair"

/// Multiplier applied to organic fracture thresholds by Brittle Bones.
#define BRITTLE_BONES_FRACTURE_MULTIPLIER 0.5
