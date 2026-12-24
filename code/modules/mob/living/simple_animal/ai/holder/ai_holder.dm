/**
 * Datum-based mob AI adapted from Polaris.
 *
 * The mob remains the body and exposes small interface procs; this datum owns
 * targeting, memory, stance selection, pathing decisions, and cooperation.
 * Processing uses Aurora's normal and fast mob AI subsystems.
 */
/datum/ai_holder
	/// The mob controlled by this holder.
	var/mob/living/holder
	/// Current behavior state, such as idle, following, or fighting.
	var/stance = AI_STANCE_IDLE
	/// Baseline intelligence. Use get_intelligence_level() for behavior checks.
	var/intelligence_level = AI_INTELLIGENCE_NORMAL
	/// Lets the AI keep thinking while a client controls the mob.
	var/autopilot = FALSE
	/// Temporarily skips AI thinking while an action is in progress. Use the sleep stance to stop processing longer term.
	var/busy = FALSE
	/// World time when the holder last ran its strategic update.
	var/last_strategic = 0
	/// Minimum time between strategic updates. Tactical updates run on each eligible think.
	var/strategic_interval = 2 SECONDS

	// Targeting and memory.
	/// Seeks out eligible targets without waiting to be attacked.
	var/hostile = FALSE
	/// Stops autonomous behavior until staff resume this AI.
	var/admin_paused = FALSE
	/// Allows a staff-ordered target outside normal target selection.
	var/forced_attack_order = FALSE
	/// Allows fighting back even when non-hostile and switching to a new attacker after the target-switch delay.
	var/retaliate = FALSE
	/// Allows attacking unconscious mobs.
	var/mauling = FALSE
	/// Excludes stunned targets.
	var/ignore_incapacitated = FALSE
	/// Allows targeting corpses, subject to the mob's own targeting rules.
	var/handle_corpse = FALSE
	/// Allows hostile simple animals to target otherwise neutral structures and objects.
	var/destructive = FALSE
	/// The mob, object, or other atom currently being engaged.
	var/atom/target
	/// Target preferred over other candidates when eligible.
	var/atom/preferred_target
	/// Last known turf of the target, used to pursue or fire after losing sight.
	var/turf/target_last_seen_turf
	/// Default sight and target search distance in tiles.
	var/vision_range = 10
	/// Treats sufficiently transparent targets as hidden.
	var/respect_alpha = TRUE
	/// At or below this alpha, a target is hidden when [respect_alpha] is enabled.
	var/alpha_vision_threshold = 35
	/// Lets sight and target search ignore opaque terrain while honoring visibility and range limits.
	var/ignore_opacity = FALSE
	/// World time when the current target was lost. Zero means there is no active loss timer.
	var/lose_target_time = 0
	/// How long to retain a target after losing sight.
	var/lose_target_timeout = 5 SECONDS
	/// Names of remembered attackers, which can skip the warning phase on later encounters.
	var/list/attackers = list()
	/// World time when the current target was acquired, used to limit retaliation-driven target swaps.
	var/last_target_time = 0
	/// World time of the last attack received, escalation, or direct response to an ally's call.
	var/last_conflict_time = 0

	// Combat.
	/// Asks the mob to check its firing lane before shooting.
	var/firing_lanes = TRUE
	/// Lets armed mobs reposition into ballistic cover after taking hostile fire.
	var/seeks_cover = FALSE
	/// Minimum intelligence needed to choose cover. Profiles can raise or lower this.
	var/min_cover_intelligence = AI_INTELLIGENCE_NORMAL
	var/next_cover_search = 0
	var/turf/combat_cover
	var/cover_until = 0
	var/datum/ai_cover_fire_order/cover_fire_order
	var/datum/weakref/weapon_supply
	var/next_weapon_supply_search = 0
	var/weapon_supply_timeout = 0
	/// Skips blind fire at a lost target and requests stricter checks when firing lanes are checked.
	var/conserve_ammo = FALSE
	/// Prefers an available ranged attack over melee against adjacent targets.
	var/pointblank = FALSE
	/// Avoids pursuing out-of-range targets. Other movement, such as clearing a blocked firing lane, can still occur.
	var/stand_ground = FALSE
	/// Allows attempting to clear an obstructed route, including opening doors.
	var/can_breakthrough = TRUE
	/// Allows trying destructive obstacle clearing after a nonviolent attempt fails. Requires [can_breakthrough].
	var/violent_breakthrough = TRUE
	/// Allows destructive obstacle clearing to include walls.
	var/can_demolish = FALSE
	/// Counts failed obstacle-clearing attempts. Five failures abandon the current movement goal.
	var/failed_breakthroughs = 0

	// Movement.
	/// The turf the holder is currently trying to reach.
	var/turf/destination
	/// Distance in tiles at which the holder considers the destination reached.
	var/min_distance_to_destination = 1
	/// The holder's home turf, initially the tile where its mob received the holder.
	var/turf/home_turf
	/// Allows returning home when idle and outside the allowed distance.
	var/returns_home = FALSE
	/// Lets following or a current target take priority over returning home.
	var/home_low_priority = FALSE
	/// Maximum distance from home before returning, and how close the holder tries to get on return.
	var/max_home_distance = 3
	/// Allows random cardinal movement while idle and without a leader.
	var/wander = FALSE
	/// Technomancer Control spell directing this mob. Suppresses autonomous targeting, retaliation, wandering, home return, and help calls.
	var/obj/item/spell/control/commanding_spell
	/// Allows wandering while being pulled or grabbed, subject to the mob's movement checks.
	var/wander_when_pulled = FALSE
	/// Remaining eligible strategic wander checks before taking another step.
	var/wander_delay = 0
	/// Number of eligible strategic wander checks to skip after a wander attempt.
	var/base_wander_delay = 2
	/// Earliest world time for the next movement that checks the holder's movement cooldown.
	var/next_movement = 0
	var/datum/move_loop/has_target/jps/ai_order/order_move_loop
	/// Opts into pathfinding in combat stances even when [use_pathfinding] is off.
	var/combat_use_pathfinding = FALSE
	/// Allows pathfinding for directed movement in any stance, including ordinary destinations and following.
	var/use_pathfinding = FALSE
	/// Remaining path. The first entry is the next turf to enter.
	var/list/path = list()
	/// Invalidates queued same-deck routes when movement orders change.
	var/path_request_revision = 0
	var/datum/pathfind/jps/path_request
	var/turf/path_request_goal
	var/path_request_range
	var/path_retry_at = 0
	/// Failed movement steps since the last success or reset. Three failures clear the cached path.
	var/failed_steps = 0

	// Following and cooperation.
	/// The movable atom the holder is following.
	var/atom/movable/leader
	/// Desired distance in tiles from the leader.
	var/follow_distance = 1
	/// World time when the follow order expires. Zero means it has no time limit.
	var/follow_until_time = 0
	/// Allows requesting and responding to calls for help.
	var/cooperative = FALSE
	/// Allies with AI holders, rebuilt each time this holder sends a call for help.
	var/list/faction_friends = list()
	/// World time when the last call for help was sent.
	var/last_help_request = 0
	/// Minimum time between outgoing calls for help.
	var/help_cooldown = 5 SECONDS
	/// Maximum distance in tiles an outgoing call can reach on the same z-level.
	var/call_distance = 14
	/// Sends a chat alert to client-controlled allies with AI holders.
	var/call_players = FALSE
	/// Text appended to the caller's name in a player-facing help alert.
	var/called_player_message = "needs help!"

	// Fleeing.
	/// Allows ordinary fleeing decisions. Forced flight can bypass this setting.
	var/can_flee = TRUE
	/// Allows fleeing when health reaches [dying_threshold].
	var/flee_when_dying = TRUE
	/// Health fraction at or below which low-health flight triggers.
	var/dying_threshold = 0.3
	/// Allows fleeing when the mob's threat assessment reaches [outmatched_threshold].
	var/flee_when_outmatched = FALSE
	/// Minimum threat score required to flee from being outmatched.
	var/outmatched_threshold = 200

	// Communication.
	/// Allows warning an eligible target before attacking.
	var/threaten = FALSE
	/// Tracks whether the current warning has already been delivered.
	var/threatening = FALSE
	/// Time from warning to escalation. Null disables escalation by this timer.
	var/threaten_delay = 3 SECONDS
	/// Time after [last_conflict_time] during which new engagements skip warnings.
	var/threaten_timeout = 1 MINUTE
	/// World time when the current warning was delivered.
	var/last_threaten_time = 0
	/// Chance out of 201 per idle speech check to attempt chatter or an emote when a player is nearby.
	var/speak_chance = 0
	/// This holder's speech, emote, and sound profile.
	var/datum/ai_say_list/say_list
	/// Profile type instantiated when the holder is created.
	var/say_list_type = /datum/ai_say_list

	// Disabled behavior.
	/// Treats confusion as a disabling condition and allows confused stumbling when otherwise able to act.
	var/respect_confusion = TRUE

	// Debugging.
	/// Controls the verbosity of the holder's AI debug log.
	var/debug_ai = AI_LOG_OFF
	/// Tints the mob based on its AI stance.
	var/stance_coloring = FALSE
	/// Draws a debug overlay along the calculated path.
	var/path_display = FALSE
	/// Draws a debug overlay on the target's last known turf.
	var/last_turf_display = FALSE
	/// Image used to mark the path's turfs.
	var/image/path_overlay
	/// Image used to mark the last known target turf.
	var/image/last_turf_overlay

/datum/ai_holder/New(mob/living/new_holder)
	ASSERT(istype(new_holder))
	holder = new_holder
	home_turf = get_turf(holder)
	say_list = new say_list_type
	path_overlay = image('icons/effects/effects.dmi', icon_state = "electricity")
	path_overlay.color = "#ff0000"
	last_turf_overlay = image('icons/effects/effects.dmi', icon_state = "electricity")
	last_turf_overlay.color = "#00ff00"
	attune_to_holder()
	return ..()

/datum/ai_holder/Destroy()
	QDEL_NULL(order_move_loop)
	target = null
	lose_target_position()
	forget_path()
	faction_friends.Cut()
	leader = null
	holder = null
	home_turf = null
	QDEL_NULL(say_list)
	path_overlay = null
	last_turf_overlay = null
	return ..()

/// Pull body-specific defaults into the otherwise mob-agnostic holder.
/datum/ai_holder/proc/attune_to_holder()
	return

/datum/ai_holder/proc/set_busy(value = FALSE)
	busy = value

/datum/ai_holder/proc/go_sleep()
	if(stance == AI_STANCE_SLEEP)
		return
	forget_everything()
	set_stance(AI_STANCE_SLEEP)

/datum/ai_holder/proc/go_wake()
	if(stance != AI_STANCE_SLEEP || !should_wake())
		return FALSE
	if(!set_stance(AI_STANCE_IDLE))
		return FALSE
	MOB_START_THINKING(holder)
	return TRUE

/datum/ai_holder/proc/should_wake()
	return !admin_paused && holder && holder.stat == CONSCIOUS && (!holder.client || autopilot)

/datum/ai_holder/proc/forget_everything()
	lose_follow()
	remove_target(FALSE)
	attackers.Cut()

/datum/ai_holder/proc/set_stance(new_stance)
	if(!holder || (holder.client && !autopilot) || stance == new_stance || (admin_paused && new_stance != AI_STANCE_SLEEP))
		return FALSE

	QDEL_NULL(order_move_loop)
	stance = new_stance
	ai_log_output("stance -> [new_stance]", AI_LOG_INFO)
	holder.AISetLegacyStance(new_stance)
	if(stance_coloring)
		stance_color()

	if(!holder.thinking_enabled)
		return TRUE

	if(new_stance == AI_STANCE_SLEEP)
		MOB_STOP_THINKING(holder)
	else if(new_stance == AI_STANCE_IDLE || new_stance == AI_STANCE_SPECIAL)
		MOB_SHIFT_TO_NORMAL_THINKING(holder)
	else
		MOB_SHIFT_TO_FAST_THINKING(holder)
	return TRUE

/datum/ai_holder/proc/think()
	if(QDELETED(holder))
		qdel(src)
		return
	if(admin_paused || busy || (holder.client && !autopilot) || !holder.AICanThink())
		return

	if(stance != AI_STANCE_DISABLED && is_disabled())
		set_stance(AI_STANCE_DISABLED)

	if(target && can_see_target(target))
		track_target_position()

	handle_tactics()
	if(QDELETED(holder))
		return
	if(world.time >= last_strategic + strategic_interval)
		last_strategic = world.time
		handle_strategicals()

/// Cheap decisions which need combat-speed processing.
/datum/ai_holder/proc/handle_tactics()
	handle_special_tactic()
	if(QDELETED(holder))
		return
	if((stance in AI_STANCES_COMBAT) && escape_confinement())
		return
	if(handle_covering_fire() || handle_combat_cover() || handle_weapon_supply())
		return
	switch(stance)
		if(AI_STANCE_ALERT)
			handle_alert()
		if(AI_STANCE_APPROACH)
			walk_to_target()
		if(AI_STANCE_FIGHT)
			engage_target()
		if(AI_STANCE_BLINDFIGHT)
			engage_unseen_target()
		if(AI_STANCE_REPOSITION, AI_STANCE_MOVE)
			walk_to_destination()
		if(AI_STANCE_FOLLOW)
			walk_to_leader()
		if(AI_STANCE_FLEE)
			flee_from_target()
		if(AI_STANCE_DISABLED)
			if(!is_disabled())
				set_stance(AI_STANCE_IDLE)
			else
				handle_disabled()

/// More expensive decisions made on the normal AI tick.
/datum/ai_holder/proc/handle_strategicals()
	handle_special_strategical()
	if(QDELETED(holder))
		return
	if(lose_target_time && world.time >= lose_target_time + lose_target_timeout)
		remove_target()
		if(QDELETED(holder))
			return

	if(stance in AI_STANCES_COMBAT)
		request_help()
		find_weapon_supply()

	switch(stance)
		if(AI_STANCE_IDLE)
			handle_idle_speaking()
			if(QDELETED(holder))
				return
			if(hostile && find_target())
				return
			if(should_go_home())
				go_home()
			else if(leader)
				set_stance(AI_STANCE_FOLLOW)
			else if(should_wander())
				handle_wander_movement()
		if(AI_STANCE_APPROACH)
			if(target && target.z == holder.z && uses_pathfinding())
				calculate_path(target, closest_distance(target))
		if(AI_STANCE_MOVE)
			if(hostile)
				find_target()
		if(AI_STANCE_FOLLOW)
			if(hostile && find_target())
				return

/// Extension points retained from Polaris for profiles with extra decisions.
/datum/ai_holder/proc/handle_special_tactic()
	return

/datum/ai_holder/proc/get_intelligence_level()
	return intelligence_level

/datum/ai_holder/proc/handle_special_strategical()
	return

/mob/living/proc/set_AI_busy(value)
	ai_holder?.set_busy(value)

/mob/living/proc/is_AI_busy()
	return ai_holder?.busy || FALSE

/mob/living/proc/get_AI_stance()
	if(!ai_holder || (client && !ai_holder.autopilot))
		return null
	return ai_holder.stance

/mob/living/proc/has_AI()
	return !isnull(get_AI_stance())

/mob/living/proc/taunt(atom/taunter, force_target_switch = FALSE)
	ai_holder?.receive_taunt(taunter, force_target_switch)
