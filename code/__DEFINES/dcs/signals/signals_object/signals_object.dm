// Object signals. Format:
// When the signal is called: (signal arguments)
// All signals send the source datum of the signal as the first argument

/// From /turf/proc/levelupdate(): (underfloor_accessibility)
#define COMSIG_OBJ_HIDE "obj_hide"

/// From /datum/element/undertile/hide(): ()
#define COMSIG_UNDERTILE_UPDATED "undertile_updated"

/// Sent to the ship by /obj/structure/machinery/bluespacedrive/proc/move_ship() before a successful jump: ()
#define COMSIG_SHIP_BLUESPACE_JUMP "ship_bluespace_jump"

// /obj/item signals

///from base of obj/item/equipped(): (mob/equipper, slot)
#define COMSIG_ITEM_EQUIPPED "item_equip"
///From base of obj/item/on_equipped() (mob/equipped, slot)
#define COMSIG_ITEM_POST_EQUIPPED "item_post_equipped"
	/// This will make the on_equipped proc return FALSE.
	#define COMPONENT_EQUIPPED_FAILED (1<<0)
/// A mob has just equipped an item. Called on [/mob] from base of [/obj/item/equipped()]: (/obj/item/equipped_item, slot)
#define COMSIG_MOB_EQUIPPED_ITEM "mob_equipped_item"
///from base of obj/item/dropped(): (mob/user)
#define COMSIG_ITEM_DROPPED "item_drop"
///from base of obj/item/pickup(): (mob/user)
#define COMSIG_ITEM_PICKUP "item_pickup"

///from base of /obj/item/attack(): (mob/living, mob/living, params)
#define COMSIG_ITEM_ATTACK "item_attack"
///from base of obj/item/attack_self(): (/mob)
#define COMSIG_ITEM_ATTACK_SELF "item_attack_self"
//from base of obj/item/attack_self_secondary(): (/mob)
#define COMSIG_ITEM_ATTACK_SELF_SECONDARY "item_attack_self_secondary"
/// Sent to a deployable item to request deployment: (mob/user, turf/location).
#define COMSIG_ITEM_DEPLOY "item_deploy"
/// Sent to a deployed object to request recovery of its original item: (mob/user).
#define COMSIG_ITEM_UNDEPLOY "item_undeploy"
/// Checked before and after undeployment's delay: (mob/user).
#define COMSIG_ITEM_UNDEPLOY_CHECK "item_undeploy_check"
	#define COMPONENT_BLOCK_UNDEPLOY (1<<0)
/// Successful undeployment, before recovering the item: (obj/item/original_item, mob/user).
#define COMSIG_ITEM_UNDEPLOYED "item_undeployed"
/// Sent from /obj/item/proc/animate_attack() : (atom/movable/attacker, atom/attacked_atom, animation_type, list/image_override, list/animation_override, list/angle_override)
#define COMSIG_ITEM_ATTACK_ANIMATION "item_attack_animation"

///from base of [obj/item/attack()]: (atom/target, mob/user, proximity_flag, click_parameters)
#define COMSIG_ITEM_AFTERATTACK "item_afterattack"

// /obj/projectile signals (sent to the firer)

///from base of /obj/projectile/proc/on_hit(), like COMSIG_PROJECTILE_ON_HIT but on the projectile itself and with the hit limb (if any): (atom/movable/firer, atom/target, angle, hit_limb, blocked)
#define COMSIG_PROJECTILE_SELF_ON_HIT "projectile_self_on_hit"
///from base of /obj/projectile/proc/on_hit(): (atom/movable/firer, atom/target, angle, hit_limb, blocked)
#define COMSIG_PROJECTILE_ON_HIT "projectile_on_hit"
///from base of /obj/projectile/proc/fire(): (obj/projectile, atom/original_target)
#define COMSIG_PROJECTILE_BEFORE_FIRE "projectile_before_fire"
///from base of /obj/projectile/proc/fire(): (obj/projectile, atom/firer, atom/original_target)
#define COMSIG_PROJECTILE_FIRER_BEFORE_FIRE "projectile_firer_before_fire"
///from the base of /obj/projectile/proc/fire(): ()
#define COMSIG_PROJECTILE_FIRE "projectile_fire"
///sent to targets during the process_hit proc of projectiles
#define COMSIG_PROJECTILE_PREHIT "com_proj_prehit"
	#define PROJECTILE_INTERRUPT_HIT (1<<0)
///from /obj/projectile/pixel_move(): ()
#define COMSIG_PROJECTILE_PIXEL_STEP "projectile_pixel_step"
///sent to self during the process_hit proc of projectiles
#define COMSIG_PROJECTILE_SELF_PREHIT "com_proj_prehit"
///from the base of /obj/projectile/Range(): ()
#define COMSIG_PROJECTILE_RANGE "projectile_range"
///from the base of /obj/projectile/on_range(): ()
#define COMSIG_PROJECTILE_RANGE_OUT "projectile_range_out"
///from the base of /obj/projectile/process(): ()
#define COMSIG_PROJECTILE_BEFORE_MOVE "projectile_before_move"
///from [/obj/item/proc/tryEmbed] sent when trying to force an embed (mainly for projectiles and eating glass)
#define COMSIG_EMBED_TRY_FORCE "item_try_embed"
	#define COMPONENT_EMBED_SUCCESS (1<<1)
// FROM [/obj/item/proc/updateEmbedding] sent when an item's embedding properties are changed : ()
#define COMSIG_ITEM_EMBEDDING_UPDATE "item_embedding_update"

///sent to targets during the process_hit proc of projectiles
// #define COMSIG_FIRE_CASING "fire_casing"

///from the base of /obj/item/ammo_casing/ready_proj() : (atom/target, mob/living/user, quiet, zone_override, atom/fired_from)
#define COMSIG_CASING_READY_PROJECTILE "casing_ready_projectile"

///sent to the projectile after an item is spawned by the projectile_drop element: (new_item)
#define COMSIG_PROJECTILE_ON_SPAWN_DROP "projectile_on_spawn_drop"
///sent to the projectile when spawning the item (shrapnel) that may be embedded: (new_item)
#define COMSIG_PROJECTILE_ON_SPAWN_EMBEDDED "projectile_on_spawn_embedded"

/// From code\modules\shieldgen\energy_field.dm, the energy field datum uses this to tell shields when to turn dense or not
#define COMSIG_SHIELDS_UPDATE_STRENGTH_STATUS "update_strength_status"

// (this should be moved to /atom/movable, pending a saycode rework)
/// From the base of /obj/proc/hear_talk(): (mob/M, text, verb, datum/language/speaking)
#define COMSIG_OBJ_HEAR_TALK "obj_hear_talk"

/// Sent to a mob when it becomes a gun's user: (obj/item/gun/gun).
#define COMSIG_GUN_USER_SET "gun_user_set"
/// Sent to a mob after it stops being a gun's user: (obj/item/gun/gun).
#define COMSIG_GUN_USER_UNSET "gun_user_unset"
/// Sent to a gun after a user binding changes: (mob/living/old_user, mob/living/new_user).
#define COMSIG_GUN_USER_CHANGED "gun_user_changed"

/// Sent to a gun to query mounting compatibility and appearance: (mount_class, list/mount_data).
#define COMSIG_GUN_MOUNT_DATA "gun_mount_data"
	#define COMPONENT_GUN_MOUNTABLE (1<<0)

/// Sent to a weapon support to enter or leave operator control: (mob/living/user).
#define COMSIG_MOUNTED_WEAPON_INTERACT "mounted_weapon_interact"
	#define COMPONENT_MOUNTED_WEAPON_HANDLED (1<<0)

/// Before a gun admits a trigger request and before each shot: (user, target, controller, clickparams).
#define COMSIG_GUN_FIRE_CHECK "gun_fire_check"
	#define COMPONENT_BLOCK_GUN_FIRE (1<<0)
/// A supported gun's ammunition/receiver appearance changed: ().
#define COMSIG_GUN_FEED_CHANGED "gun_feed_changed"
/// A gun started a delayed receiver/ammunition operation: (user).
#define COMSIG_GUN_RELOAD_STARTED "gun_reload_started"
/// Allow a mounted operator or candidate to handle reload items: (user, proposed_item).
#define COMSIG_GUN_ALLOW_RELOAD_HANDS "gun_allow_reload_hands"
	#define COMPONENT_ALLOW_RELOAD_HANDS (1<<0)
/// Query a mob's operated gun for controls: (list/result).
#define COMSIG_MOB_GET_MOUNTED_GUN "mob_get_mounted_gun"
/// Request an adjacent user's receiver reload action on a support: (user).
#define COMSIG_MOUNTED_WEAPON_RELOAD "mounted_weapon_reload"
/// Request an adjacent user to eject a supported weapon's ammunition: (user).
#define COMSIG_MOUNTED_WEAPON_EJECT "mounted_weapon_eject"
/// Query an optional continuous-feed assistant interaction on a gun: (user).
#define COMSIG_GUN_ASSIST_INTERACT "gun_assist_interact"
	#define COMPONENT_GUN_ASSIST_HANDLED (1<<0)
/// Adjust the delay of a trigger request: (&delay).
#define COMSIG_GUN_FIRE_DELAY "gun_fire_delay"
/// Sent by a gun before playing the report for a successful shot: ().
#define COMSIG_GUN_FIRE_SOUND "gun_fire_sound"
/// A mob started assisting a weapon; other assistance sessions must end: (gun).
#define COMSIG_MOB_WEAPON_ASSIST_START "mob_weapon_assist_start"
