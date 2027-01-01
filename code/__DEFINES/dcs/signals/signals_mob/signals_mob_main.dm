
///from base of mob/clickon(): (atom/A, params)
#define COMSIG_MOB_CLICKON "mob_clickon"
///from base of mob/MiddleClickOn(): (atom/A)
#define COMSIG_MOB_MIDDLECLICKON "mob_middleclickon"
///from base of mob/AltClickOn(): (atom/A)
#define COMSIG_MOB_ALTCLICKON "mob_altclickon"
	#define COMSIG_MOB_CANCEL_CLICKON (1<<0)
///from base of mob/alt_click_on_secodary(): (atom/A)
#define COMSIG_MOB_ALTCLICKON_SECONDARY "mob_altclickon_secondary"

/// From base of /client/Move(): (list/move_args)
#define COMSIG_MOB_CLIENT_PRE_LIVING_MOVE "mob_client_pre_living_move"
	/// Should we stop the current living movement attempt
	#define COMSIG_MOB_CLIENT_BLOCK_PRE_LIVING_MOVE COMPONENT_MOVABLE_BLOCK_PRE_MOVE

/// From base of /client/Move(): (new_loc, direction)
#define COMSIG_MOB_CLIENT_PRE_MOVE "mob_client_pre_move"
	/// Should always match COMPONENT_MOVABLE_BLOCK_PRE_MOVE as these are interchangeable and used to block movement.
	#define COMSIG_MOB_CLIENT_BLOCK_PRE_MOVE COMPONENT_MOVABLE_BLOCK_PRE_MOVE
	/// The argument of move_args which corresponds to the loc we're moving to
	#define MOVE_ARG_NEW_LOC 1
	/// The arugment of move_args which dictates our movement direction
	#define MOVE_ARG_DIRECTION 2

//from base of client/MouseDown(): (/client, object, location, control, params)
#define COMSIG_CLIENT_MOUSEDOWN "client_mousedown"
/// From client/MouseDrag(): (src_object, over_object, src_location, over_location, src_control, over_control, params).
#define COMSIG_CLIENT_MOUSEDRAG "client_mousedrag"
//from base of client/MouseUp(): (/client, object, location, control, params)
#define COMSIG_CLIENT_MOUSEUP "client_mouseup"
	#define COMPONENT_CLIENT_MOUSEUP_INTERCEPT (1<<0)

///from base of /obj/item/attack(): (mob/M, mob/user)
#define COMSIG_MOB_ITEM_ATTACK "mob_item_attack"
///from base of mob/RangedAttack(): (atom/A, modifiers)
#define COMSIG_MOB_ATTACK_RANGED "mob_attack_ranged"

///From base of mob/update_movespeed():area
#define COMSIG_MOB_MOVESPEED_UPDATED "mob_update_movespeed"
/// After applying or resetting a pixel shift.
#define COMSIG_MOB_PIXEL_SHIFTED "mob_pixel_shifted"
/// A public visual emote: bubble text, excluded viewers, formatted chat text and local recipients.
#define COMSIG_MOB_VISIBLE_EMOTE "mob_visible_emote"

/// Raised on a human while calculating movement delay: (&movement_tally_modifier)
#define COMSIG_GET_MOVEMENT_TALLY "get_movement_tally"

/// Raised on a human while calculating their chance to slip: (&prob_slip)
#define COMSIG_GET_SLIP_MODIFIERS "get_slip_modifiers"
	/// Prevents the human from slipping.
	#define COMPONENT_PREVENT_SLIP (1<<0)

/// Raised on a human while checking whether they have magnetic or equivalent anchoring: ()
#define COMSIG_CHECK_SHOE_GRIP "check_shoe_grip"
	/// Gives the human shoe-grip-equivalent anchoring.
	#define COMPONENT_HAS_SHOE_GRIP (1<<0)

/// Raised on a human before stamina is drained: (&stamina_cost)
#define COMSIG_STAMINA_DRAIN_MODIFIERS "stamina_drain_modifiers"

/// After /mob/living/set_stamina() changes current or maximum stamina.
#define COMSIG_MOB_STAMINA_CHANGED "mob_stamina_changed"

/// After /mob/living/carbon/swap_hand() updates the active hand.
#define COMSIG_MOB_ACTIVE_HAND_CHANGED "mob_active_hand_changed"

/// When a human starts recalculating health, including changes to limb damage.
#define COMSIG_HUMAN_HEALTH_UPDATED "human_health_updated"

/// After a human's HUD indicator for open air above changes.
#define COMSIG_HUMAN_UP_HINT_CHANGED "human_up_hint_changed"

/// After the human's hunger or thirst HUD icon changes state.
#define COMSIG_HUMAN_SUSTENANCE_HUD_CHANGED "human_sustenance_hud_changed"

/// After a human's air warnings, voluntary eye closure, or pull punches state change.
#define COMSIG_HUMAN_HUD_STATUS_CHANGED "human_hud_status_changed"

/// Raised on the owner of Tesla augments when their Tesla spine changes power state: (powered)
#define COMSIG_TESLA_POWER_CHANGED "tesla_power_changed"

/// For loss of limbs.
#define COMSIG_LIMB_LOSS "lost_limb"

/// From /mob/living/verb/execute_resist(). Resisting.
#define COMSIG_MOB_RESISTED "mob_resist"

/// Raised on the grabbed mob after calculating its escape chance: (&break_chance)
#define COMSIG_GRAB_RESIST_CHANCE "grab_resist_chance"

/// Sent when a mob rests.
#define COMSIG_MOB_RESTED "mob_rested"

/// Sent from /mob/proc/update_canmove() when the mob transitions into lying down.
#define COMSIG_MOB_LYING_DOWN "mob_lying_down"

/// Sent from /mob/living/proc/hide(). Sent after the mob's layer is updated.
#define COMSIG_MOB_ON_HIDE "mob_on_hide"

/// From /obj/item/organ/external/take_damage. Updates the limb's colour matrix. Very laggy, so we do it on reaction to stuff.
#define COMSIG_UPDATE_LIMB_IMAGE "update_limb_image"

/// For when bone is fixed with surgery
#define COMSIG_BEGIN_SURGERY "begin_surgery"

/// For when the players intent changes
#define COMSIG_INTENT_CHANGE "intent_change"

/// Signal raised at the end of a mob's vision update to check if signals wish to supplement their own huds.
#define COMSIG_MOB_UPDATE_VISION "mob_update_vision"

/// Sent when a mob's sight flags change: (new_sight, old_sight)
#define COMSIG_MOB_SIGHT_CHANGE "mob_sight_changed"

/// Sent when the mob's client-color effects are refreshed.
#define COMSIG_MOB_CLIENT_COLORS_CHANGED "mob_client_colors_changed"

/// Sent when a mob's see_invisible value changes: (new_see_invisible, old_see_invisible)
#define COMSIG_MOB_SEE_INVIS_CHANGE "mob_see_invis_changed"

/// Sent after a mob's HUD has rebuilt its screen contents.
#define COMSIG_MOB_HUD_REFRESHED "mob_hud_refreshed"

/// From /mob/reset_view(): (list/view_target). Replace view_target[1] to supply a remote eye.
#define COMSIG_MOB_RESET_VIEW "mob_reset_view"

/// Signal raised when a mob checks for their flash protection.
#define COMSIG_GET_FLASH_PROTECTION_MODIFIERS "get_flash_protection_modifiers"
