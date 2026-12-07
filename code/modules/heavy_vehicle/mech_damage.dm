/// Returns TRUE if an incoming attack should target the pilot after protection and evasive maneuvers.
/mob/living/heavy_vehicle/proc/should_target_pilot(atom/attack_source = null)
	if(!is_pilot_exposed(attack_source))
		return FALSE

	// Environmental effects cannot be avoided by twisting the torso.
	if(attack_source && !incapacitated() && !lockdown && !maintenance_protocols)
		var/cancelled = FALSE
		// First check any signal registers on the mech in case components wish to interrupt the pilot injury.
		// Such as a hypothetical "Hardened cockpit" module, or some cockpit energy shielding.
		SEND_SIGNAL(src, COMSIG_MECH_AVOID_PILOT_HIT, &cancelled)

		// Relay to the mech's pilots to check for piloting skill or other factors like cybernetic wired reflexes.
		// Yes this does intentionally mean the rare few dual-cockpit mechs have two piloting skill rolls. You have two people who can reactively torso twist after all.
		if (length(pilots))
			for(var/mob/living/pilot in pilots)
				SEND_SIGNAL(pilot, COMSIG_MECH_AVOID_PILOT_HIT_RELAYED, src, &cancelled)
		if(cancelled)
			return FALSE

	return TRUE

/// Returns TRUE if cockpit coverage, hatch position, and shields expose the pilot to this attack.
/mob/living/heavy_vehicle/proc/is_pilot_exposed(atom/attack_source = null)
	if(!body || !LAZYLEN(pilots)) //If there is no pilot, or the mech somehow doesn't have a body don't try hit the pilot.
		return FALSE

	var/incoming_attack_direction = attack_source ? get_dir(src, attack_source) : null

	if (istype(hardpoints[HARDPOINT_BACK], /obj/item/mecha_equipment/shield)) //If the mech has a shield.
		var/obj/item/mecha_equipment/shield/shield = hardpoints[HARDPOINT_BACK]
		if (shield.active && shield.aura && shield.aura.active) //If the shield is active.
			if (incoming_attack_direction && (dir & incoming_attack_direction)) //If the attack comes from the front and the shield is active, the pilot is protected.
				return FALSE

	if(!prob(body.pilot_coverage)) //If the cockpit doesn't cover the pilot completely, attacks have a chance to hit the pilot instead of the mech.
		return TRUE

	if(!hatch_closed) //Open hatches only expose the pilot to attacks from the front and a little bit from the sides.
		if(incoming_attack_direction)
			if (dir & incoming_attack_direction)
				if(prob(body.cockpit_hatch_size)) //80% chance to hit the pilot from the front if the hatch is open. If this is 100% turrets will shoot mechs with open hatches forever.
					return TRUE
			if ((turn(dir, 90) & incoming_attack_direction) || (turn(dir, -90) & incoming_attack_direction))
				if(prob(body.cockpit_hatch_size / 4)) //20% chance to hit the pilot from the sides if the hatch is open.
					return TRUE

	return FALSE

/mob/living/heavy_vehicle/apply_effect(var/effect = 0,var/effecttype = STUN, var/blocked = 0)
	if(!effect || (blocked >= 100))
		return 0

	if(should_target_pilot())
		if(effect > 0 && effecttype == DAMAGE_RADIATION)
			var/mob/living/pilot = pick(pilots)
			return pilot.apply_effect(effect, effecttype, blocked)
	if(!(effecttype in list(DAMAGE_PAIN, STUTTER, EYE_BLUR, DROWSY, STUN, WEAKEN)))
		. = ..()

/mob/living/heavy_vehicle/hitby(atom/movable/hitting_atom, skipcatch, hitpush, blocked, datum/thrownthing/throwingdatum)
	if(should_target_pilot(hitting_atom))
		var/mob/living/pilot = pick(pilots)
		return pilot.hitby(arglist(args))
	. = ..()

/mob/living/heavy_vehicle/bullet_act(obj/projectile/hitting_projectile, def_zone, piercing_hit)
	if(should_target_pilot(hitting_projectile?.starting))
		var/mob/living/pilot = pick(pilots)
		if(pilot)
			return pilot.bullet_act(hitting_projectile, def_zone, piercing_hit)
	return ..()

/mob/living/heavy_vehicle/get_armors_by_zone(def_zone, damage_type, damage_flags, check_armor)
	. = ..()
	if(body)
		if(body.mech_armor)
			var/body_armor = body.mech_armor.GetComponent(/datum/component/armor)
			if(body_armor)
				. += body_armor
		else
			var/chassis_armor = body.GetComponent(/datum/component/armor)
			if(chassis_armor)
				. += chassis_armor

/mob/living/heavy_vehicle/updatehealth()
	maxhealth = body.mech_health
	health = maxhealth-(getFireLoss()+getBruteLoss())

/mob/living/heavy_vehicle/adjustFireLoss(var/amount, var/obj/item/mech_component/C)
	if(C)
		C.take_burn_damage(amount)
		C.update_component_damage()
	else
		var/list/components = list(body, arms, legs, head)
		components = shuffle(components)
		for(var/obj/item/mech_component/MC in components)
			MC.take_burn_damage(amount)
			MC.update_component_damage()
			break

/mob/living/heavy_vehicle/adjustBruteLoss(var/amount, var/obj/item/mech_component/C)
	if(C)
		C.take_brute_damage(amount)
		C.update_component_damage()
	else
		var/list/components = list(body, arms, legs, head)
		components = shuffle(components)
		for(var/obj/item/mech_component/MC in components)
			MC.take_brute_damage(amount)
			MC.update_component_damage()
			break

/mob/living/heavy_vehicle/proc/zoneToComponent(var/zone)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_BE_PURE(TRUE)
	RETURN_TYPE(/obj/item/mech_component)

	switch(zone)
		if(BP_EYES, BP_HEAD)
			return head
		if(BP_L_ARM, BP_R_ARM)
			return arms
		if(BP_L_LEG, BP_R_LEG)
			return legs
		else
			return body

/mob/living/heavy_vehicle/apply_damage(damage = 0, damagetype = DAMAGE_BRUTE, def_zone, used_weapon, damage_flags = 0, armor_pen, silent = FALSE, check_armor)
	if(!damage)
		return 0

	var/list/after_armor = modify_damage_by_armor(def_zone, damage, damagetype, damage_flags, src, armor_pen, TRUE, check_armor)
	damage = after_armor[1]
	damagetype = after_armor[2]

	if(!damage)
		return 0

	var/target = zoneToComponent(def_zone)

	if(target == body && body.damage_state == MECH_COMPONENT_DAMAGE_DAMAGED_TOTAL) //If the cockpit is destroyed, subsequent damage is applied to the pilot, modified by the mech's armour.
		if(body && LAZYLEN(pilots))
			var/mob/living/pilot = pick(pilots)
			if(prob(body.cockpit_hatch_size))
				visible_message(SPAN_DANGER("\The [used_weapon] pierces the mangled cockpit of \the [src], striking the pilot inside!"))
				queue_voice_alarm('sound/mecha/betty_cockpit_breach.ogg', 1.6 SECONDS, 15 SECONDS)
				pilot.apply_damage(damage * body.cockpit_pilot_damage_multiplier, damagetype, def_zone, used_weapon, damage_flags, armor_pen * body.cockpit_pilot_armour_piercing_multiplier, silent = FALSE, check_armor = check_armor)

	//Only 2 types of damage concern mechs and vehicles
	switch(damagetype)
		if(DAMAGE_BRUTE)
			adjustBruteLoss(damage, target)
		if(DAMAGE_BURN)
			adjustFireLoss(damage, target)

	if((damagetype == DAMAGE_BRUTE || damagetype == DAMAGE_BURN) && prob(25+(damage*2)))
		if(prob(damage))
			queue_voice_alarm('sound/mecha/betty_internal_damage.ogg', 2.2 SECONDS, 10 SECONDS)
			queue_voice_alarm('sound/mecha/betty_critical_damage.ogg', 1.9 SECONDS, 15 SECONDS)
		spark(src, 3)
	updatehealth()
	play_damage_hit_visual(damage, damagetype)

	return 1

/mob/living/heavy_vehicle/getFireLoss()
	var/total = 0
	for(var/obj/item/mech_component/MC in list(arms, legs, body, head))
		if(MC)
			total += MC.burn_damage
	return total

/mob/living/heavy_vehicle/getBruteLoss()
	var/total = 0
	for(var/obj/item/mech_component/MC in list(arms, legs, body, head))
		if(MC)
			total += MC.brute_damage
	return total

/mob/living/heavy_vehicle/emp_act(severity)
	. = ..()
	if(. & EMP_PROTECT_SELF)
		var/obj/item/cell/C = get_cell()
		if(C.charge > 1000) //Don't completely run a mech out of power this way.
			var/power_used = use_cell_power(1000 / severity)
			var/percent_power_used = 0
			if(C && C.maxcharge)
				percent_power_used = round((power_used / C.maxcharge) * 100)
			visible_message(SPAN_NOTICE("\The [src]'s active EM defenses flash brightly, negating the EMP!"))
			for(var/pilot in pilots)
				if(ismob(pilot))
					to_chat(pilot, SPAN_NOTICE("Your mech reports that negating the EMP cost [(percent_power_used)]% charge."))
		else
			for(var/pilot in pilots)
				if(ismob(pilot))
					to_chat(pilot, SPAN_DANGER("Your mech's EMP countermeasures deactivate as power levels drop too low."))
	else
		var/ratio = get_blocked_ratio(null, DAMAGE_BURN, null, (4-severity) * 20)
		emp_damage += round((12 - (severity*3))*( 1 - ratio))
		queue_voice_alarm('sound/mecha/betty_emp.ogg', 2.9 SECONDS, 12 SECONDS)

	update_emp_protection()

/// Updates ambient damage particles and heat-shimmer filters based on component damage.
/mob/living/heavy_vehicle/proc/update_damage_visuals()
	if(QDELETED(src))
		return

	var/worst_state = MECH_COMPONENT_DAMAGE_UNDAMAGED
	for(var/obj/item/mech_component/MC in list(body, head, arms, legs))
		if(MC && MC.damage_state > worst_state)
			worst_state = MC.damage_state

	if(worst_state != damage_visual_tier)
		damage_visual_tier = worst_state
		if(worst_state <= MECH_COMPONENT_DAMAGE_UNDAMAGED)
			if(damage_emitter)
				remove_vis_contents(damage_emitter)
				QDEL_NULL(damage_emitter)
		else
			if(!damage_emitter)
				damage_emitter = new(null)
				damage_emitter.pixel_x = -offset_x
				damage_emitter.pixel_y = -offset_y
				add_vis_contents(damage_emitter)
			var/particle_key
			switch(worst_state)
				if(MECH_COMPONENT_DAMAGE_DAMAGED)
					particle_key = "mech damage light"
					damage_emitter.alpha = 90
				if(MECH_COMPONENT_DAMAGE_DAMAGED_BAD)
					particle_key = "mech damage medium"
					damage_emitter.alpha = 120
				if(MECH_COMPONENT_DAMAGE_DAMAGED_TOTAL)
					particle_key = "mech damage critical"
					damage_emitter.alpha = 150
			if(particle_key && GLOB.all_particles[particle_key])
				damage_emitter.particles = GLOB.all_particles[particle_key]

	var/heavy_burn = (maxhealth > 0 && getFireLoss() >= maxhealth * 0.4)
	if(heavy_burn)
		if(!get_filter("mech_heat_shimmer"))
			add_filter("mech_heat_shimmer", 5, wave_filter(x = 0, y = 1, size = 1, offset = 0))
			animate(get_filter("mech_heat_shimmer"), offset = 1, time = 1 SECOND, loop = -1)
			queue_voice_alarm('sound/mecha/betty_overheat.ogg', 2.0 SECONDS, 15 SECONDS)
	else
		remove_filter("mech_heat_shimmer")

/// Plays a brief impact shake and color flash when the mech takes significant damage.
/mob/living/heavy_vehicle/proc/play_damage_hit_visual(var/damage, var/damagetype)
	if(QDELETED(src) || damage < 5)
		return

	var/shake_x = rand(-2, 2)
	var/shake_y = rand(-1, 1)
	if(shake_x || shake_y)
		animate(src, pixel_x = offset_x + shake_x, pixel_y = offset_y + shake_y, time = 0.5, flags = ANIMATION_PARALLEL)
		animate(pixel_x = offset_x, pixel_y = offset_y, time = 1)

	var/list/flash_matrix
	if(damagetype == DAMAGE_BURN)
		flash_matrix = list(1.4,0,0,0, 0,1.15,0,0, 0,0,0.9,0, 0,0,0,1, 0.2,0.08,0,0)
	else
		flash_matrix = list(1.3,0,0,0, 0,1.3,0,0, 0,0,1.3,0, 0,0,0,1, 0.15,0.15,0.15,0)

	add_filter("mech_hit", 10, color_matrix_filter(flash_matrix))
	transition_filter("mech_hit", list("color" = COLOR_MATRIX_IDENTITY), 2)
	addtimer(CALLBACK(src, TYPE_PROC_REF(/atom, remove_filter), "mech_hit"), 2.5, TIMER_UNIQUE | TIMER_OVERRIDE)

/mob/living/heavy_vehicle/fall_impact(levels_fallen, stopped_early = FALSE, var/damage_mod = 1)
	// No gravity, stop falling into spess!
	var/area/area = get_area(src)
	if(isspace(loc) || (area && !area.has_gravity()))
		return FALSE

	visible_message(SPAN_DANGER("\The [src] falls and lands on \the [loc]!"), "", SPAN_DANGER("You hear a thud!"))

	var/z_velocity = 5 * (levels_fallen**2) // 1z - 5, 2z - 20, 3z - 45
	var/damage = max((z_velocity + rand(-10, 10)) * damage_mod, 0)

	apply_damage(damage, DAMAGE_BRUTE, BP_L_LEG) // can target any leg, it will be changed to the proper component

	playsound(loc, 'sound/effects/bang.ogg', 100, 1)
	playsound(loc, 'sound/effects/bamf.ogg', 100, 1)
	return TRUE

/mob/living/heavy_vehicle/get_bullet_impact_effect_type(var/def_zone)
	return BULLET_IMPACT_METAL
