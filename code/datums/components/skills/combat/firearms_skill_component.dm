/**
 * Component used for the Firearms skill. Mobs with this component will have their weapon handling characteristics modified by their skill rank
 * but only if this component is present. Essentially it provides a penalty to gun accuracy at ranks below the "Skill Diff", and a bonus for ranks above it.
 */
/datum/component/skill/firearms
	/// Accuracy modifier to fired guns per point of "Skill Diff" as an "Effective increase" in tiles to the target being shot.
	var/accuracy_per_skill_diff = 0.5

	/// Dispersion modifier to fired guns as an arc-length in Degrees.
	var/dispersion = 30

	/// %chance per point of "Skill Diff" to fumble changing a weapon's safety or firing mode.
	var/gun_fumble_per_skill_diff = 15
	/// How long a character must not move from a tile to get stabilized, which assures some penalty-free shots.
	var/stabilize_delay
	var/stabilized
	var/stabilized_shots
	var/last_tile
	/// Shots until skill penalties kick in. 3 for Unfamiliar, 5 for Familiar, but unneeded for Trained and up
	var/count_to_unsteady
	var/unsteadied
	/// How long you're unsteadied for after reaching the threshold. 4 seconds for Unfamiliar, 2 for Familiar
	var/next_steady
	/**
	 * Firing practice warms you up long-term: every 18, stack up to 2 warmup tiers lasting for a duration & reducing penalties
	 * The 18 isn't random, it's between the common ammo capacities of 15 -> 20 shots. Trained only gets morale from warmups as they
	 * are meant to be the unchanged level, but Professional gets actual accuracy buffs.
	 */
	var/count_to_warmup
	var/bonus_mins_per_rank = 5
	/// Warmup tier boost chance to be referenced in moodlet description, 55 for tier 1 and 65 for tier 2
	var/accuracy_boost_chance = 55
	/// +10m for Unskilled, +5 per rank
	var/warmup_end
	var/warmup_tier
	/// Set TRUE when reaching warmup tier 2 to prevent spam w/ high firing rate guns like thermal drills. Resets on warmup end.
	var/refresh_notified = FALSE
	/// Slightly less than a Familiar Leadership buff
	var/morale_value = 3
	/// Snap-Shot tracking (Professional: 5s running on Harm intent, 45s cooldown).
	var/snap_shot_until = 0
	var/snap_shot_run_start = 0
	var/last_snap_step = 0
	var/snap_shot_cooldown = 45 SECONDS
	var/next_snap_shot = 0
	/// Focused Aim tracking (Trained+: 5s stationary wielding a gun on Harm intent, 45s cooldown).
	var/focus_delay
	var/focused_aim = FALSE
	var/focus_aim_cooldown = 45 SECONDS
	var/next_focus_aim = 0
	/// Professional preference for swapped/unloaded magazines (Drop, Toss, Hold, Retain).
	var/magazine_retention = MAG_RETENTION_RETAIN

/mob/proc/set_magazine_retention()
	set name = "Set Magazine Retention"
	set category = "IC"
	set desc = "Choose what to do with old magazines during a tactical reload or weapon unload."

	var/datum/component/skill/firearms/comp = GetComponent(FIREARMS_SKILL_COMPONENT)
	if(!comp || comp.skill_level < SKILL_LEVEL_TRAINED)
		return
	var/choice = tgui_input_list(src, "Choose your magazine retention preference:", "Magazine Retention", list(MAG_RETENTION_RETAIN, MAG_RETENTION_HOLD, MAG_RETENTION_DROP, MAG_RETENTION_TOSS))
	if(choice)
		comp.magazine_retention = choice
		to_chat(src, SPAN_NOTICE("Magazine retention preference set to <b>[choice]</b>."))

/datum/moodlet/firearms_practice
	moodlet_descriptor = SPAN_GOOD("Firing Warmup")
	initial_descriptor = SPAN_GOOD("You have recieved a morale modifier from practicing firing. You can refresh this bonus and stack it an extra time for double the duration, and a higher effect:")
	var/mob/owner // To get the accuracy boost chance
	var/owner_lvl // Owner skill level, used for hiding boost_text
	var/accuracy_text = "without skill penalties"// set in warmup() to always be immediately up-to-date

/datum/moodlet/firearms_practice/Destroy(force)
	owner = null
	return ..()

/datum/moodlet/firearms_practice/get_moodlet_descriptor()
	var/boost_chance = owner.GetComponent(FIREARMS_SKILL_COMPONENT).accuracy_boost_chance
	var/boost_text = "\n\t - You have a [boost_chance]% chance of firing a shot [accuracy_text]."
	. = ..()
	if(owner_lvl >= SKILL_LEVEL_TRAINED && owner_lvl < SKILL_LEVEL_PROFESSIONAL)
		return .
	else
		if(owner_lvl >= SKILL_LEVEL_PROFESSIONAL)
			accuracy_text = "with boosted accuracy, equal to being a tile closer"
			boost_text = "\n\t - You have [boost_chance]% chance of firing a shot [accuracy_text]"
			return . += boost_text
		return . += boost_text

/datum/component/skill/firearms/Initialize(var/level = SKILL_LEVEL_UNFAMILIAR)
	. = ..()
	if (!parent)
		return

	RegisterSignal(parent, COMSIG_BEFORE_GUN_FIRE, PROC_REF(handle_accuracy), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_TOGGLE_FIRING_MODE, PROC_REF(gun_fumble), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_TOGGLE_SAFETY, PROC_REF(gun_fumble), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_SCOPE, PROC_REF(gun_fumble), override = TRUE)
	RegisterSignal(parent, COMSIG_TURF_ENTERED, PROC_REF(set_stabilize), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_FIRED, PROC_REF(warmup), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_UNJAM_ATTEMPT, PROC_REF(handle_unjam_attempt), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_JAM_CHECK, PROC_REF(handle_jam_check), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_LOAD, PROC_REF(handle_gun_load), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_UNLOAD, PROC_REF(handle_gun_unload), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_TACTICAL_RELOAD, PROC_REF(handle_tactical_reload), override = TRUE)
	RegisterSignal(parent, COMSIG_GUN_OFFHAND_ACCURACY, PROC_REF(handle_offhand_accuracy), override = TRUE)
	if(skill_level >= SKILL_LEVEL_TRAINED)
		add_verb(parent, /mob/proc/set_magazine_retention)

/datum/component/skill/firearms/Destroy()
	if (!parent)
		return ..()

	remove_verb(parent, /mob/proc/set_magazine_retention)

	UnregisterSignal(parent, COMSIG_BEFORE_GUN_FIRE)
	UnregisterSignal(parent, COMSIG_GUN_TOGGLE_FIRING_MODE)
	UnregisterSignal(parent, COMSIG_GUN_TOGGLE_SAFETY)
	UnregisterSignal(parent, COMSIG_GUN_SCOPE)
	UnregisterSignal(parent, COMSIG_TURF_ENTERED)
	UnregisterSignal(parent, COMSIG_GUN_FIRED)
	UnregisterSignal(parent, COMSIG_GUN_UNJAM_ATTEMPT)
	UnregisterSignal(parent, COMSIG_GUN_JAM_CHECK)
	UnregisterSignal(parent, COMSIG_GUN_LOAD)
	UnregisterSignal(parent, COMSIG_GUN_UNLOAD)
	UnregisterSignal(parent, COMSIG_GUN_TACTICAL_RELOAD)
	UnregisterSignal(parent, COMSIG_GUN_OFFHAND_ACCURACY)
	return ..()

/datum/component/skill/firearms/proc/set_stabilize(mob/user, turf/new_turf, old_loc)
	SIGNAL_HANDLER
	focused_aim = FALSE
	if(skill_level >= SKILL_LEVEL_PROFESSIONAL && world.time >= next_snap_shot && user.a_intent == I_HURT && user.m_intent == M_RUN)
		if(!snap_shot_run_start || (world.time - last_snap_step) > 1.5 SECONDS)
			snap_shot_run_start = world.time
		last_snap_step = world.time
		if((world.time - snap_shot_run_start) >= 5 SECONDS)
			if(world.time > snap_shot_until)
				user.balloon_alert(user, "Snap-shot ready!")
			snap_shot_until = world.time + 3 SECONDS
	else
		snap_shot_run_start = 0
		snap_shot_until = 0

	if(!istype(user.get_active_hand(), /obj/item/gun))
		return
	last_tile = new_turf
	if(skill_level < SKILL_LEVEL_TRAINED || skill_level >= SKILL_LEVEL_PROFESSIONAL)
		stabilize_delay = world.time + 1 SECOND
		addtimer(CALLBACK(src, PROC_REF(check_stabilize), user), stabilize_delay - world.time)
	if(skill_level >= SKILL_LEVEL_TRAINED && world.time >= next_focus_aim)
		focus_delay = world.time + 5 SECONDS
		addtimer(CALLBACK(src, PROC_REF(check_focus_aim), user), 5 SECONDS)

/datum/component/skill/firearms/proc/check_focus_aim(mob/living/shooter)
	if(focus_delay && world.time >= focus_delay && last_tile == shooter.loc && shooter.a_intent == I_HURT && world.time >= next_focus_aim && istype(shooter.get_active_hand(), /obj/item/gun))
		focused_aim = TRUE
		shooter.balloon_alert(shooter, "Focused aim!")
		focus_delay = null

/datum/component/skill/firearms/proc/check_stabilize(mob/shooter)
	if(stabilize_delay && world.time >= stabilize_delay && last_tile == shooter.loc && istype(shooter.get_active_hand(), /obj/item/gun))
		stabilized_shots = 0
		to_chat(shooter, SPAN_NOTICE("<i>You feel stable and confident for your next two shots here.</i>"))
		stabilized = TRUE
		shooter.balloon_alert(shooter, "Stabilized shots!")
		playsound(shooter, 'sound/weapons/push.ogg', 30)
		stabilize_delay = null
	if(skill_level < SKILL_LEVEL_TRAINED)
		last_tile = null

/datum/component/skill/firearms/proc/set_steady(mob/shooter, forced)
	if(next_steady && world.time >= next_steady || forced)
		next_steady = null
		unsteadied = FALSE
		playsound(shooter, 'sound/weapons/magazine_insert.ogg', 70)
		to_chat(shooter, SPAN_NOTICE("<i>Your grip feels steadier again.</i>"))
		shooter.balloon_alert(shooter, "Steadied shots!")

/datum/component/skill/firearms/proc/warmup(mob/shooter, obj/item/gun/fired_gun) // Trained and up ICly would always be steadied
	SIGNAL_HANDLER
	if(istype(fired_gun))
		if(skill_level >= SKILL_LEVEL_TRAINED)
			var/remaining = fired_gun.get_ammo()
			if(remaining == 1)
				shooter.balloon_alert(shooter, "Last round!")
			else if(remaining == 0)
				shooter.balloon_alert(shooter, "Empty!")
		else if(unsteadied && fired_gun.recoil >= 2)
			shake_camera(shooter, 1, 1)
	if(!stabilized && skill_level < SKILL_LEVEL_TRAINED && !unsteadied && count_to_unsteady < 5)
		count_to_unsteady++
	if(stabilized && (skill_level < SKILL_LEVEL_TRAINED || skill_level >= SKILL_LEVEL_PROFESSIONAL))
		stabilized_shots++
	count_to_warmup++

	if(count_to_warmup % 18 == 0)
		var/datum/component/morale/morale_comp = shooter.GetComponent(MORALE_COMPONENT)
		if(warmup_tier < 2)
			warmup_tier++

		if(!warmup_end || warmup_tier)
			warmup_end = world.time + (((skill_level * bonus_mins_per_rank) + 5) * warmup_tier MINUTES) // 10m for Unfamiliar
			// EZ way to inform players of a temporary buff's duration is through a moodlet, + sanity checks for a skill-user w/o morale
			var/datum/moodlet/warmed_up = morale_comp ? morale_comp.load_moodlet(/datum/moodlet/firearms_practice, morale_value) : null
			warmed_up?.duration = abs(warmup_end - world.time)
			warmed_up?.refresh_moodlet()

			for(var/datum/moodlet/firearms_practice/moodlet in morale_comp?.moodlets) // Moodlets are unique, so not an actual loop
				moodlet.owner = parent
				moodlet.owner_lvl = skill_level
			if(warmup_tier == 2)
				accuracy_boost_chance = 65
				warmed_up?.set_moodlet(morale_value + skill_level)

		if(warmup_tier == 2) // Re-notify when the buff is upgraded
			var/time_left = warmup_end - world.time
			var/minutes = round((time_left - (time_left % 600))/600)

			if(skill_level < SKILL_LEVEL_TRAINED || skill_level >= SKILL_LEVEL_PROFESSIONAL)
				to_chat(shooter, SPAN_NOTICE("You feel you'll be more accurate now after warming up."))
			if(morale_comp && !refresh_notified)
				to_chat(shooter, "[SPAN_GOOD("You have refreshed your morale modifier from further firing:")]" \
				+ "\n\t - worth [morale_value + skill_level] points" \
				+ "\n\t - remaining duration: [minutes] minutes"
				)

			if(skill_level >= SKILL_LEVEL_PROFESSIONAL && !refresh_notified)
				to_chat(shooter, "\t - a <B>[accuracy_boost_chance]%</B> chance of firing a shot with boosted accuracy, equal to being a tile closer, for the while.")
			else if(skill_level < SKILL_LEVEL_TRAINED && !refresh_notified)
				to_chat(shooter, "\t - a <B>[accuracy_boost_chance]%</B> chance of firing a shot without skill penalties for the while.")
			refresh_notified = TRUE

			shooter.balloon_alert(shooter, "WARMED UP!")
		else
			var/time_left = warmup_end - world.time
			var/minutes = round((time_left - (time_left % 600))/600)
			to_chat(shooter, "\t - worth [morale_value] points" \
			+ "\n\t - remaining duration: [minutes] minutes"
			)
			if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
				to_chat(shooter, "\t - <B>[accuracy_boost_chance]%</B> chance of firing a shot with boosted accuracy, equal to being a tile closer, for the while.")
			else
				if(skill_level < SKILL_LEVEL_TRAINED)
					to_chat(shooter, "\t - <B>[accuracy_boost_chance]%</B> chance of firing a shot without skill penalties for the while.")
				to_chat(shooter, SPAN_NOTICE("You feel you've gotten the hang of this for a while."))
			shooter.balloon_alert(shooter, "Warmed up!")
		count_to_warmup = 0

	if(stabilized && stabilized_shots == 2)
		stabilized = FALSE
		stabilized_shots = 0
		shooter.balloon_alert(shooter, "Stabilization Used!")

	if((skill_level >= SKILL_LEVEL_FAMILIAR && count_to_unsteady == 5) || (skill_level < SKILL_LEVEL_FAMILIAR && count_to_unsteady == 3))
		unsteadied = TRUE
		count_to_unsteady = 0
		next_steady = world.time + ((4/skill_level) + 0.5) SECONDS
		addtimer(CALLBACK(src, PROC_REF(set_steady), shooter), next_steady - world.time)
		playsound(shooter, 'sound/weapons/magazine_eject.ogg', 70) // since you're out of realistically-usable ammo for a bit
		to_chat(shooter, SPAN_WARNING("<i>Your grip becomes unsteadied!</i>"))
		shooter.balloon_alert(shooter, "Unsteadied shots!")

/datum/component/skill/firearms/proc/handle_accuracy(mob/living/shooter, accuracy_decrease, dispersion_increase, obj/item/gun/bang)
	SIGNAL_HANDLER
	var/skill_diff = skill_diff_reference - skill_level
	// When stabilized, steadied, or warmed up: return before any negative skill adjustments. Ordered on reliability.
	if(last_tile && last_tile != shooter.loc) // REQUIRES being still, otherwise players would just stabilize out of sight
		stabilized = FALSE
		stabilized_shots = 0
		focused_aim = FALSE

	if(focused_aim)
		focused_aim = FALSE
		next_focus_aim = world.time + focus_aim_cooldown
		if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
			*accuracy_decrease = *accuracy_decrease - 1.5
			*dispersion_increase = *dispersion_increase - dispersion
		else if(skill_level >= SKILL_LEVEL_TRAINED)
			*accuracy_decrease = *accuracy_decrease - 0.5
			*dispersion_increase = *dispersion_increase - (dispersion * 0.5)
		return .

	if(skill_level >= SKILL_LEVEL_PROFESSIONAL && world.time <= snap_shot_until)
		snap_shot_until = 0
		snap_shot_run_start = 0
		next_snap_shot = world.time + snap_shot_cooldown
		*dispersion_increase = *dispersion_increase - (dispersion * 0.5)
		shooter.balloon_alert(shooter, "Snap-shot!")
		return .

	if(stabilized) // First to go because it's the most common and contextual
		if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
			*accuracy_decrease = *accuracy_decrease - 1 // +1 tile closer, equal to +2 ranks as a boon for the higher level cost
			*dispersion_increase = *dispersion_increase - dispersion // 30-degree dispersion DECREASE
		return .

	if(!unsteadied && skill_level < SKILL_LEVEL_TRAINED) // Trained & up don't get negative skill adjustments anyways
		return

	if(warmup_tier && world.time >= warmup_end)
		warmup_tier = 0
		warmup_end = null
		accuracy_boost_chance = 55
		refresh_notified = FALSE
		to_chat(shooter, SPAN_WARNING("You feel your aim has wavered without practice."))

	if((warmup_tier == 1 && prob(55)) || (warmup_tier == 2 && prob(65))) // Last to go as its effect is least common, & unpredictable
		if(skill_level < SKILL_LEVEL_TRAINED || skill_level >= SKILL_LEVEL_PROFESSIONAL)
			playsound(shooter, 'sound/weapons/ammo_load.ogg', 90) // Actually tough to notice with gun fire
			shooter.visible_message(SPAN_WARNING("[visual_actor(shooter)] adjusts [shooter.get_pronoun("his")] angling!"),
			SPAN_WARNING("You micro-adjust for better aim before firing."))
		if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
			*accuracy_decrease = *accuracy_decrease - 1
			*dispersion_increase = *dispersion_increase + dispersion * skill_diff
		return .

	// Count target as 1/2 a tile further away from shooter per difference between a trained person, and shooter's skill level
	*accuracy_decrease = *accuracy_decrease + accuracy_per_skill_diff * skill_diff
	// Untrained shooters get +30 degrees spread to their firing arc. Trained get no change, Professional get -30 degrees spread.
	*dispersion_increase = skill_level < SKILL_LEVEL_TRAINED ? *dispersion_increase + dispersion : *dispersion_increase + dispersion * skill_diff
	if(!istype(bang, /obj/item/gun/energy)  && skill_level < SKILL_LEVEL_TRAINED)
		*dispersion_increase += 15 // recoil

/datum/component/skill/firearms/proc/gun_fumble(mob/living/shooter, obj/item/gun/shoota, cancelled, signaltype)
	SIGNAL_HANDLER
	if(signaltype == COMSIG_GUN_SCOPE && skill_level >= SKILL_LEVEL_TRAINED)
		if(world.time >= next_focus_aim && shooter.a_intent == I_HURT)
			focused_aim = TRUE
			shooter.balloon_alert(shooter, "Focused aim!")
		return
	if(warmup_tier == 2 || skill_level >= skill_diff_reference)
		return // Trained and up will never fumble. Except if morale has anything to say about that...
	if(!prob(gun_fumble_per_skill_diff * (skill_diff_reference - skill_level)))
		return // if they pass the skill check.
	*cancelled = TRUE
	shooter.visible_message(
		SPAN_DANGER("\The [visual_actor(shooter)] fumbles with \the [shoota]!"),
		SPAN_DANGER("You fumble with \the [shoota]!"))
	if(signaltype == COMSIG_GUN_SCOPE && skill_level < SKILL_LEVEL_FAMILIAR)
		shooter.adjustHalLoss(rand(5, 15))
		shooter.eye_blurry += 20
		shooter.visible_message(SPAN_DANGER("The scope gets in [shooter.get_pronoun("his")] eye!"), SPAN_DANGER("The scope gets in your eye!"))

/datum/component/skill/firearms/proc/handle_unjam_attempt(mob/living/user, obj/item/gun/projectile/gun, clear_amount, cancelled)
	SIGNAL_HANDLER
	if(skill_level < SKILL_LEVEL_FAMILIAR && prob(20))
		*cancelled = TRUE
		user.balloon_alert(user, "Fumbled bolt!")
		return
	if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
		*clear_amount = gun.jam_num
		user.visible_message(SPAN_NOTICE("\The [visual_actor(user)] smoothly clears the jam in \the [gun]!"), SPAN_NOTICE("You smoothly clear the jam in \the [gun]!"))
		user.balloon_alert(user, "Tap-rack-bang!")
	else if(skill_level >= SKILL_LEVEL_TRAINED)
		*clear_amount = 2

/datum/component/skill/firearms/proc/handle_jam_check(mob/living/user, obj/item/gun/projectile/gun, effective_jam_chance)
	SIGNAL_HANDLER
	if(skill_level < SKILL_LEVEL_FAMILIAR)
		*effective_jam_chance = *effective_jam_chance + 5
	else if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
		*effective_jam_chance = *effective_jam_chance * 0.5

/datum/component/skill/firearms/proc/handle_gun_load(mob/living/user, obj/item/gun/projectile/gun, obj/item/ammo)
	SIGNAL_HANDLER
	if(skill_level >= SKILL_LEVEL_PROFESSIONAL && istype(ammo, /obj/item/ammo_magazine))
		user.setClickCooldown(0)
		user.balloon_alert(user, "Quick-loaded!")
	else if(skill_level >= SKILL_LEVEL_TRAINED)
		user.setClickCooldown(0.2 SECONDS)

/datum/component/skill/firearms/proc/handle_gun_unload(mob/living/user, obj/item/gun/projectile/gun, force_drop_mag, retention_mode)
	SIGNAL_HANDLER
	if(skill_level >= SKILL_LEVEL_TRAINED)
		if(retention_mode)
			*retention_mode = magazine_retention
		return
	if(skill_level >= SKILL_LEVEL_FAMILIAR)
		return
	var/drop_chance = unsteadied ? 30 : 15
	if(prob(drop_chance))
		*force_drop_mag = TRUE
		user.balloon_alert(user, "Dropped mag!")

/datum/component/skill/firearms/proc/handle_tactical_reload(mob/living/user, obj/item/gun/projectile/gun, obj/item/ammo_magazine/new_mag, tactical_reload, retention_mode)
	SIGNAL_HANDLER
	if(skill_level >= SKILL_LEVEL_TRAINED)
		*tactical_reload = TRUE
		if(retention_mode)
			*retention_mode = magazine_retention

/datum/component/skill/firearms/proc/handle_offhand_accuracy(mob/living/user, obj/item/gun/offhand_gun, decreased_accuracy)
	SIGNAL_HANDLER
	if(skill_level >= SKILL_LEVEL_PROFESSIONAL)
		*decreased_accuracy = max(0, *decreased_accuracy - 2)
	else if(skill_level >= SKILL_LEVEL_TRAINED)
		*decreased_accuracy = max(0, *decreased_accuracy - 1)
