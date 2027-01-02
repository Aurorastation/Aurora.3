// All signals. Format:
// When the signal is called: (signal arguments)
// All signals send the source datum of the signal as the first argument

// global signals
// These are signals which can be listened to by any component on any parent

// when we expand maxz
#define COMSIG_GLOB_NEW_Z "!new_z"
// when we expand maxx and maxy (do we ever do this)
#define COMSIG_GLOB_EXPANDED_WORLD_BOUNDS "!expanded_world_bounds"

/// Sent to the departing mind, or its mob if it has no mind, by the jobs subsystem's round despawn path.
#define COMSIG_ROUND_DEPARTURE "round_departure"

//////////////////////////////////////////////////////////////////


// /atom signals

/// Called from atom/Initialize() of target: (atom/target)
#define COMSIG_ATOM_INITIALIZED_ON "atom_initialized_on"

// /area signals
#define COMSIG_AREA_FIRE_ALARM "fire_alarm"

// /turf signals
/// Sent from what entered the turf
#define COMSIG_TURF_ENTERED "turf_entered"
// Aurora supplies null for new_baseturfs and NONE for flags because ChangeTurf takes neither argument.
/// from base of turf/ChangeTurf(): (path, list/new_baseturfs, flags, list/post_change_callbacks).
/// `post_change_callbacks` is a list that signal handlers can mutate to append `/datum/callback` objects.
/// They will be called with the new turf after the turf has changed.
#define COMSIG_TURF_CHANGE "turf_change"

// /atom/movable signals

/// From /atom/movable/Hear(): (datum/say_message/message).
#define COMSIG_MOVABLE_HEAR "movable_hear"

/// From /obj/item/radio/on_receive_message(): (list/data).
#define COMSIG_RADIO_RECEIVE_MESSAGE "radio_receive_message"

// /mob signals
#define COMSIG_MOB_EXAMINATE "mob_examinate"
#define COMSIG_MOB_FACEDIR "mob_facedir"
#define COMSIG_MOB_POINT "mob_point"
#define COMSIG_MOB_ZONE_SEL_CHANGE "mob_zone_sel_change"
///from base of /mob/Login(): ()
#define COMSIG_MOB_LOGIN "mob_login"
/// Sent at the end of /mob/LateLogin() after the client is fully initialized.
#define COMSIG_MOB_AFTER_LOGIN "mob_after_login"
///from base of /mob/Logout(): ()
#define COMSIG_MOB_LOGOUT "mob_logout"
/// from mob/get_status_tab_items(): (list/items)
#define COMSIG_MOB_GET_STATUS_TAB_ITEMS "mob_get_status_tab_items"
///from /mob/living/carbon/human/proc/force_say(): ()
#define COMSIG_HUMAN_FORCESAY "human_forcesay"
///Mob is trying to open the wires of a target [/atom], from /datum/wires/interactable(): (atom/target)
#define COMSIG_TRY_WIRES_INTERACT "try_wires_interact"
	#define COMPONENT_CANT_INTERACT_WIRES (1<<0)
#define COMSIG_GET_EFFECTIVE_MASS "get_effective_mass"

/// Sent from /proc/do_after if someone starts a do_after action bar.
#define COMSIG_DO_AFTER_BEGAN "mob_do_after_began"
/// Sent from /proc/do_after once a do_after action completes, whether via the bar filling or via interruption.
#define COMSIG_DO_AFTER_ENDED "mob_do_after_ended"

// /obj signals
/// when a hood is unequipped
#define COMSIG_ITEM_REMOVE "item_remove"
/// checks an item's state
#define COMSIG_ITEM_STATE_CHECK "state_check"
/// updates an item between several states
#define COMSIG_ITEM_UPDATE_STATE "update_state"
/// updates sprites
#define COMSIG_ITEM_ICON_UPDATE "icon_update"
/// when a gun mag is emptied
#define COMSIG_EMPTIED_MAGAZINE "emptied_magazine"

#define COMSIG_ORGAN_DISMEMBERED "organ_dismembered"

// tgui signals
#define COMSIG_TGUI_CLOSE "tgui_close"

// Psionics signals
/// Raised on the target of a "mind-affecting" psionic power.
#define COMSIG_PSI_MIND_POWER "psi_block_check"

/// Raised on a mob to check it's psi-sensitivity rating. This is not the same thing as checking if someone is psionic, but psionic people have an innate bonus to the check.
#define COMSIG_PSI_CHECK_SENSITIVITY "psi_check_sensitivity"

/// Registers a listener for COMSIG_PSI_CHECK_SENSITIVITY on target and invalidates its cached psi sensitivity.
#define REGISTER_PSI_CHECK(target, proctype) \
	do { \
		var/datum/__psi_target = target; \
		RegisterSignal(__psi_target, COMSIG_PSI_CHECK_SENSITIVITY, proctype, override = TRUE); \
		if(ismovable(__psi_target)) { \
			var/atom/movable/__psi_movable = __psi_target; \
			__psi_movable.cached_psi_sensitivity = null; \
		} \
	} while(FALSE)

/// Unregisters a listener for COMSIG_PSI_CHECK_SENSITIVITY on target and invalidates its cached psi sensitivity.
#define UNREGISTER_PSI_CHECK(target) \
	do { \
		var/datum/__psi_target = target; \
		UnregisterSignal(__psi_target, COMSIG_PSI_CHECK_SENSITIVITY); \
		if(ismovable(__psi_target)) { \
			var/atom/movable/__psi_movable = __psi_target; \
			__psi_movable.cached_psi_sensitivity = null; \
		} \
	} while(FALSE)

// directional input signals.
// TODO: Please rework these if you are porting actual keybindings.
/// Raised on a mob when receiving a "Northeast" input key, typically the 'e' key.
#define COMSIG_INPUT_KEY_QUICK_EQUIP "quick-equip_key_pressed"

/// Raised on a mob when receiving a "Northwest" input key, typically the 'q' key.
#define COMSIG_INPUT_KEY_DROP "drop_key_pressed"

/*******Component Specific Signals*******/

// /obj/item/gun signals

#define COMSIG_GUN_TOGGLE_FIRING_MODE "gun_toggle_firing_mode"

#define COMSIG_GUN_TOGGLE_SAFETY "gun_toggle_safety"

#define COMSIG_BEFORE_GUN_FIRE "before_gun_fire"
/// Signal raised when a shot is successfully fired
#define COMSIG_GUN_FIRED "gun_fired"

#define COMSIG_GUN_SCOPE "gun_scope"

/// Signal raised against a user attempting to unjam a projectile gun: (obj/item/gun/projectile/gun, &clear_amount, &cancelled)
#define COMSIG_GUN_UNJAM_ATTEMPT "gun_unjam_attempt"

/// Signal raised against a user when checking if a projectile gun jams before firing: (obj/item/gun/projectile/gun, &effective_jam_chance)
#define COMSIG_GUN_JAM_CHECK "gun_jam_check"

/// Signal raised against a user after loading ammo into a projectile gun: (obj/item/gun/projectile/gun, obj/item/ammo)
#define COMSIG_GUN_LOAD "gun_load"

/// Signal raised against a user when unloading a projectile gun: (obj/item/gun/projectile/gun, &drop_mag, &retention_mode)
#define COMSIG_GUN_UNLOAD "gun_unload"

/// Signal raised against a user attempting to load a magazine into a projectile gun that already has one loaded: (obj/item/gun/projectile/gun, obj/item/ammo_magazine/new_mag, &tactical_reload, &retention_mode)
#define COMSIG_GUN_TACTICAL_RELOAD "gun_tactical_reload"

/// Signal raised against a user when dual-wielding to modify the offhand gun's accuracy penalty: (obj/item/gun/offhand_gun, &decreased_accuracy)
#define COMSIG_GUN_OFFHAND_ACCURACY "gun_offhand_accuracy"

// Mech signals

#define COMSIG_MECH_MOVE_WASD "mech_move_wasd"

#define COMSIG_MECH_MOVE_STRAFE "mech_move_strafe"

#define COMSIG_MECH_TOGGLE_POWER "mech_toggle_power"

/**
 * Sent to a mech's pilot when checking if a running move should ram obstacles regardless of intent.
 * PARAMS:
 * mob/living/heavy_vehicle/mech -- Reference to the mech being piloted.
 * &has_control_skill -- boolean Pointer, defaulted to FALSE. Set to TRUE if the pilot has enough skill to avoid accidental ramming.
 * &force_ram -- boolean Pointer, defaulted to FALSE. Set to TRUE if a condition (e.g. panic) forces ramming anyway.
 **/
#define COMSIG_MECH_CHECK_RAM "mech_check_ram"

/**
 * Sent to a mech's pilot when ramming an obstacle to determine the chance of the mech falling over.
 * PARAMS:
 * mob/living/heavy_vehicle/mech -- Reference to the mech being piloted.
 * &fall_chance -- number Pointer, defaulted to the base fall chance.
 **/
#define COMSIG_MECH_RAM_FALL_CHECK "mech_ram_fall_check"

/**
 * Relayed to a mech's pilots when making melee attacks.
 * PARAMS:
 * mob/living/heavy_vehicle/mech -- Reference to the mech being piloted.
 * &melee_damage -- float Pointer, defaulted to the original unmodified melee damage.
 * &attack_delay -- float Pointer, defaulted to the click delay (in ticks) for a mech's limbs. Cannot go below 1, and defaults to 15.
 **/
#define COMSIG_MECH_MELEE_ATTACK "mech_melee_attack"

/**
 * Sent to a mech when an incoming attack would hit the cockpit, useful for checking if mech components want to roll to prevent the pilot's injury.
 * PARAMS:
 * &cancelled -- Boolean Pointer, set to true via signal registree to prevent a pilot hit.
 **/
#define COMSIG_MECH_AVOID_PILOT_HIT "mech_avoid_pilot_hit"

/**
 * Relayed to a mech's pilots when an incoming attack would hit the cockpit, useful for checking if pilot skills or equipment want to roll to prevent the pilot's injury.
 * PARAMS:
 * mob/living/heavy_vehicle/mech -- Reference to the mech being piloted.
 * &cancelled -- Boolean Pointer, set to true via signal registree to prevent a pilot hit.
 **/
#define COMSIG_MECH_AVOID_PILOT_HIT_RELAYED "mech_avoid_pilot_hit_relayed"

// Unarmed Combat Signals

#define COMSIG_UNARMED_HARM_ATTACKER "unarmed_harm_attacker"
#define COMSIG_UNARMED_HARM_DEFENDER "unarmed_harm_defender"
#define COMSIG_UNARMED_DISARM_ATTACKER "unarmed_disarm_attacker"
#define COMSIG_UNARMED_DISARM_DEFENDER "unarmed_disarm_defender"

// Bartending Skill Signals

#define COMSIG_CONTAINER_DRANK "container_drank"

// Cooking Skill Signals

/// Raised against food or a loaded utensil when its food is eaten: (mob/eater, mob/feeder)
#define COMSIG_FOOD_EATEN "food_eaten"

// Pharmacology Skill Signals

/// Raised against a pill when someone swallows it: (mob/living/carbon/target, mob/living/user)
#define COMSIG_PILL_SWALLOWED "pill_swallowed"

// Hydroponics Signals
/// Signal raised against the harvester of a plant during the Harvest() proc.
#define COMSIG_PLANT_HARVESTER "plant_harvester"
/// Signal raised against the plant being harvested during the Harvest() proc.
#define COMSIG_PLANT_HARVESTED "plant_harvested"
/// Signal raised against the harvester of a plant for each product spawned by the Harvest() proc: (atom/movable/product, datum/seed/plant)
#define COMSIG_PLANT_PRODUCT_HARVESTED "plant_product_harvested"
/// Signal raised against a mob sampling a plant: (datum/seed/plant, &sample_damage, &exhaust_chance, &bonus_seed_chance, &wild_destroy_chance)
#define COMSIG_PLANT_SAMPLER "plant_sampler"
/// Signal raised against a mob extracting a plant gene in the centrifuge: (obj/structure/machinery/botany/extractor/machine, &degradation_increase)
#define COMSIG_BOTANY_EXTRACT_GENE "botany_extract_gene"
/// Signal raised against a mob splicing a plant gene into a seed: (datum/seed/plant, &fail_chance, &decay_increase, &trait_retention, &gas_retention)
#define COMSIG_BOTANY_APPLY_GENE "botany_apply_gene"
/// Signal raised against a mob firing a somatoray at a hydroponics tray: (obj/structure/machinery/portable_atmospherics/hydroponics/tray, &proc_chance, &yield_boost)
#define COMSIG_BOTANY_SOMATORAY "botany_somatoray"
/// Signal raised against a mob inducing a plant mutation: (datum/seed/plant, &species_mut_chance, &min_mutation_case, &mutation_bias)
#define COMSIG_BOTANY_INDUCE_MUTATION "botany_induce_mutation"
/// Signal raised against a mob interacting with or attacking spreading vines: (obj/effect/plant/vine, &damage, &escape_chance, &evade_chance)
#define COMSIG_BOTANY_VINE_INTERACT "botany_vine_interact"
/// Signal raised against a mob handling hazardous or wild flora: (datum/seed/plant, &hazard_avoid_chance, &salvage_seed_chance)
#define COMSIG_BOTANY_FLORA_HANDLING "botany_flora_handling"

// Melee Combat Signals
#define COMSIG_APPLY_HIT_EFFECT "apply_hit_effect"
/// Signal raised against a mob attempting to attack a structure, used to query components for structure damage modifiers.
#define COMSIG_ATTACK_STRUCTURE "attack_structure"
/// Signal raised against a human defender during resolve_item_attack to check for weapon parries: (obj/item/weapon, mob/living/attacker, &parried)
#define COMSIG_HUMAN_MELEE_PARRY_CHECK "human_melee_parry_check"
/// Signal raised against a mob when practicing melee strikes (e.g. on a punching bag).
#define COMSIG_MELEE_PRACTICE "melee_practice"

// Various computer signals for interrupting via skill or other effects.
#define COMSIG_USE_REACTOR_COMPUTER "use_reactor_computer"

// Tenacity / Fault-Tolerant Architecture Signals
/// Raised during human shock processing: (&shock_stage, &recovery)
#define COMSIG_HUMAN_SHOCK_CHECK "human_shock_check"
/// Raised when an IPC internal organ checks if it can trigger an integrity failure event: (&cancelled)
#define COMSIG_IPC_INTEGRITY_EVENT_CHECK "ipc_integrity_event_check"
#define COMSIG_USE_MECH_FAB "use_mech_fab"

// Surgery Signals
/// Signal raised against the surgeon attempting to perform a surgery to query their components for any rate mods.
#define COMSIG_GET_SURGERY_SUCCESS_MODIFIERS "get_surgery_success_modifiers"

/// Signal raised against a character attempting to give a ministry moodlet to someone.
#define COMSIG_GET_MINISTRY_MODIFIERS "get_ministry_modifiers"
/// Signal raised against the recipient of the Ministry skill action, allowing effects to interrupt the received moodlet.
#define COMSIG_RECEIVE_MINISTRY_MODIFIERS "receive_ministry_modifiers"

/// Signal raised against a character attempting to deliver a speech.
#define COMSIG_GET_LEADERSHIP_MODIFIERS "get_leadership_modifiers"

/// Signal raised against a character attempting to butcher a mob, to check for butchering bonuses from skills.
#define COMSIG_GET_BUTCHERING_MODIFIERS "get_butchering_modifiers"

// Crafting Signals
#define COMSIG_GET_CRAFTING_MODIFIERS "get_crafting_modifiers"

/// Signal raised on a person attempting to repair a mech.
#define COMSIG_GET_MECH_WELD_MODIFIERS "mech_weld_modifiers"

// Trap Disarming Signals
/// Signal raised against a mob attempting to disarm a trap or defuse a landmine, to query components for chance and duration modifiers.
#define COMSIG_GET_TRAP_DISARM_MODIFIERS "get_trap_disarm_modifiers"

// Forensics Skill Signals
/// Signal raised on a mob attempting to collect a forensic sample (fibers, prints, swabs): (atom/target, &delay, &preserve_evidence, &reconstruct_prints, &botch_sample)
#define COMSIG_FORENSICS_COLLECT_SAMPLE "forensics_collect_sample"
/// Signal raised on a mob attempting to examine a sample in a microscope: (obj/structure/machinery/microscope/microscope, &cancelled, &delay)
#define COMSIG_FORENSICS_USE_MICROSCOPE "forensics_use_microscope"

// Xenobiology Skill Signals
/// Signal raised on a mob interacting with or feeding a slime: (mob/living/carbon/slime/slime, &friendship_bonus, &wrestle_bonus, &calm_bonus)
#define COMSIG_XENOBIO_SLIME_HANDLING "xenobio_slime_handling"
/// Signal raised on a mob extracting or enhancing slime cores: (atom/source, &speed_mult, &bonus_core_chance, &extra_enhancer_uses)
#define COMSIG_XENOBIO_SLIME_EXTRACT "xenobio_slime_extract"
/// Signal raised on a mob operating xenofauna containment or dociler gear: (atom/target, &delay_mult, &recharge_mult)
#define COMSIG_XENOBIO_FAUNA_CONTAINMENT "xenobio_fauna_containment"
/// Signal raised on a mob milking or sampling xenofauna: (atom/target, &yield_bonus, &sample_bonus)
#define COMSIG_XENOBIO_FAUNA_HARVEST "xenobio_fauna_harvest"
/// Signal raised on a mob initiating a DNA analyzer scan: (obj/structure/machinery/dnaforensics/scanner, &rate_multiplier)
#define COMSIG_FORENSICS_USE_DNASCANNER "forensics_use_dnascanner"
/// Signal raised on a mob attempting to scan a body part with an autopsy scanner: (mob/living/carbon/human/target, obj/item/organ/external/limb, &cancelled, &require_open_limb)
#define COMSIG_FORENSICS_USE_AUTOPSY "forensics_use_autopsy"
/// Signal raised on a mob using a mass spectrometer: (obj/item/mass_spectrometer/scanner, &show_details)
#define COMSIG_FORENSICS_USE_SPECTROMETER "forensics_use_spectrometer"
