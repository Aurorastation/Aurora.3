/datum/armor
	/// Our parent, what this armor datum is attached to.
	var/atom/parent
	var/list/armor_values
	/// Actual radiation armor supplied by the quirk, accounting for the armor cap.
	var/quirk_radiation_bonus = 0
	var/full_block_message = "Your armor absorbs the blow!"
	var/partial_block_message = "Your armor softens the blow!"

	/// If this armour component should be hidden on examine.
	var/hidden = FALSE

	/// This controls how some armor types such as mech armor work.
	var/armor_flags = ARMOR_TYPE_STANDARD

	/// Armour functions based on a system of pips.
	/// attack_pips < defense_pips = no damage is dealt through armour.
	/// attack_pips == defense_pips = [equal_pip_multiplier] * damage is dealt through armour.
	/// attack_pips > defense_pips = [over_pip_multiplier] * damage is dealt through armour.
	/// Armour should ALWAYS sustain FULL damage from bullets.

	/// [equal_pip_multiplier] determines how much damage is dealt through armour when damage_pips == armor_pips.
	var/equal_pip_multiplier = 0.2
	/// [over_pip_multiplier] determines the multiplier to damage that exceeds pips. Should never go higher than 1, only below.
	var/over_pip_multiplier = 1

	/// Used with ARMOR_TYPE_RIG.
	var/sealed = FALSE

/datum/armor/New(atom/armor_parent, list/armor, armor_type, hidden)
	..()
	if(!isatom(armor_parent))
		return FALSE
	parent = armor_parent
	if(armor)
		armor_values = armor.Copy()
	if(armor_type)
		armor_flags = armor_type
	if(hidden)
		hidden = TRUE

/datum/armor/Destroy(force)
	if(istype(parent))
		parent.armor_datum = null
	return ..()

/**
 * Takes in incoming damage value
 * Applies state changes to self, holder, and whatever else caused by damage mitigation
 * Returns modified damage, a list to allow for flag modification or damage conversion, in the same format as the arguments.
 */
/datum/armor/proc/apply_damage_modifications(damage, damage_type, damage_flags, mob/living/victim, penetration_pips, silent = FALSE, check_armor)
	if(armor_flags & ARMOR_TYPE_EXOSUIT)
		if(prob(get_blocked(damage_type, damage_flags, penetration_pips) * 100)) //extra removal of sharp and edge on account of us being big robots
			damage_flags &= ~(DAMAGE_FLAG_SHARP | DAMAGE_FLAG_EDGE)

	if(damage <= 0)
		return args.Copy()

	// TODOMATT: This all needs cleaning up to make more sense in the context of pips, but it works enough for now.
	var/blocked = get_blocked(damage_type, damage_flags, penetration_pips, damage, check_armor)
	on_blocking(damage, damage_type, damage_flags, penetration_pips, blocked, victim)

	// Blocking values that mean the damage was under armor, so all dangerous flags are removed (edge/sharp)
	if(blocked == equal_pip_multiplier)
		if(damage_flags & DAMAGE_FLAG_LASER)
			damage *= FLUIDLOSS_CONC_BURN/FLUIDLOSS_WIDE_BURN
		damage_flags &= ~(DAMAGE_FLAG_SHARP | DAMAGE_FLAG_EDGE | DAMAGE_FLAG_LASER | DAMAGE_FLAG_BULLET)
	if(damage_type == DAMAGE_RADIATION)
		damage = max(0, damage - 100 * blocked)
		silent = TRUE
	damage *= 1 - blocked

	if(!silent)
		if(blocked == 0)
			to_chat(victim, SPAN_NOTICE(full_block_message))
		else if(blocked == equal_pip_multiplier)
			to_chat(victim, SPAN_NOTICE(partial_block_message))
	return args.Copy()

/datum/armor/proc/on_blocking(damage, damage_type, damage_flags, penetration_pips, blocked, mob/living/victim)

/**
 * A simpler proc used as a helper for above but can also be used externally. Does not modify state.
 * Returns a value between 0 and 1, representing the percentage of damage blocked by this armor datum.
 * penetration_pips determines the tier of armor penetration.
 * See comments at the top of the file for details.
 * Returns the multiplier of damage blocked.
 */
/datum/armor/proc/get_blocked(damage_type, damage_flags, penetration_pips = 0, damage = 0, check_armor)
	var/key = check_armor
	if(!key)
		key = get_armor_key(damage_type, damage_flags)
	if(!key)
		return 0
	var/armor = max(0, get_value(key))
	if(!armor)
		return 0

	if(penetration_pips > armor)
		return max(1 - over_pip_multiplier, 0)
	else if(penetration_pips == armor)
		return max(1 - equal_pip_multiplier, 0)
	else
		return 1

/datum/armor/proc/get_value(key)
	if(isnull(armor_values[key]))
		return 0
	if(armor_flags & ARMOR_TYPE_RIG)
		if(key == BIO && sealed)
			return 4
	return min(armor_values[key], 4)

/datum/armor/proc/set_value(key, newval)
	armor_values[key] = clamp(newval, 0, 4)

/// Refresh or remove the quirk's bonus without stacking it or deleting natural armor.
/datum/armor/proc/set_quirk_radiation_resistance(enabled)
	set_value(RAD, get_value(RAD) - quirk_radiation_bonus)
	quirk_radiation_bonus = 0
	if(enabled)
		var/base_rad_armor = get_value(RAD)
		set_value(RAD, base_rad_armor + ARMOR_RAD_MINOR)
		quirk_radiation_bonus = get_value(RAD) - base_rad_armor

// There is a disconnect between legacy damage and armor code. This here helps bridge the gap.
/proc/get_armor_key(damage_type, damage_flags)
	var/key
	switch(damage_type)
		if(DAMAGE_BRUTE)
			if(damage_flags & DAMAGE_FLAG_BULLET)
				key = BULLET
			else if(damage_flags & DAMAGE_FLAG_EXPLODE)
				key = BOMB
			else
				key = MELEE
		if(DAMAGE_BURN)
			if(damage_flags & DAMAGE_FLAG_LASER)
				key = LASER
			else if(damage_flags & DAMAGE_FLAG_EXPLODE)
				key = BOMB
			else if(damage_flags & DAMAGE_FLAG_FIRE)
				key = FIRE
			else
				key = ENERGY
		if (DAMAGE_TOXIN)
			if(damage_flags & DAMAGE_FLAG_BIO)
				key = BIO // Otherwise just not blocked by default.
		if (DAMAGE_RADIATION)
			key = RAD
	return key

///Helper proc for calculating material armor values.
/datum/armor/proc/calculate_material_armor(amount)
	var/result = 1 - MATERIAL_ARMOR_COEFFICENT * amount / (1 + MATERIAL_ARMOR_COEFFICENT * abs(amount))
	result = result * 100
	result = abs(result - 100)
	// transform into a pip
	result = round(result / 20, 1)
	return round(result)

/// Calculates fire resistance from the material's ignition/melting point, conductivity, and opacity. These numbers need tweaks when fire damage is in, they were chosen pretty arbitarily.
/datum/armor/proc/calculate_material_fire_armor(singleton/material/material, armor_modifier = 1)
	var/fire_threshold = isnull(material.ignition_point) ? material.melting_point : min(material.ignition_point, material.melting_point) //Use the worse of ignition or melting point, so wood isn't magically excellent fire armor.
	var/temperature_resistance = clamp(fire_threshold / 6000, 0, 1) //Map the melting/ignition point values from Kelvin to more or less 0-100.
	var/conductivity = isnull(material.conductivity) ? 10 : material.conductivity //If the material is set to conductive, but has no conductivity value, default to 10.
	var/insulation = 1 - clamp(conductivity / 100, 0, 1)
	var/fire_resistance = (temperature_resistance * 0.7) + (insulation * 0.3)
	fire_resistance *= clamp(material.opacity, 0, 1) //Reduce the effect if the material isn't opaque, glass lets in lots of heat through radiation.
	return calculate_material_armor(fire_resistance * 20 * armor_modifier)

///Calculates and sets the armor values based on the material an object is made from. Parameters are a material, a multiplier and if it should overwrite existing values.
/datum/armor/proc/calculate_material_armor_values(singleton/material/material, armor_modifier = 1, overwrite = FALSE)
	var/melee_armor = calculate_material_armor(material.protectiveness * armor_modifier)
	var/bullet_armor = calculate_material_armor((material.protectiveness * (material.hardness / 100) * armor_modifier) * 0.7)
	var/laser_armor = calculate_material_armor((material.protectiveness * (material.reflectivity + 1) * armor_modifier) * 0.7)
	if(material.opacity != 1)
		laser_armor *= max(material.opacity - 0.3, 0) // Glass and such has an opacity of 0.3, but lasers should go through glass armor entirely.

	var/list/material_armor_values = list(
		MELEE = melee_armor,
		BULLET = bullet_armor,
		LASER = laser_armor,
		FIRE = calculate_material_fire_armor(material, armor_modifier), //Too much to squeeze in one line, it gets its own proc.
		ENERGY = calculate_material_armor((material.protectiveness * armor_modifier) * 0.4),
		BOMB = calculate_material_armor((material.protectiveness * armor_modifier) * 0.5),
		RAD = calculate_material_armor(max((material.weight * armor_modifier * 5) - 70, 0)) // Weight 15 (glass): 5%, Weight 23(steel): 45%, Weight 32 (lead): 90%. Material armour doesn't cover limbs, so 90% isn't as good as it seems. Low-weight materials provide no radiation armor.
	)

	if(overwrite) //Prepare a fresh list
		armor_values = list()
	else if(!islist(armor_values)) //If list of values exist, make one.
		armor_values = list()

	for(var/armor_type in material_armor_values)
		if(overwrite || isnull(armor_values[armor_type])) //If we're overwriting, or the value doesn't exist
			set_value(armor_type, material_armor_values[armor_type])

// Used for natural armor for species.
/datum/armor/natural
	full_block_message = "Your natural armor blocks the blow!"
	partial_block_message = "Your natural armor softens the blow!"

/datum/armor/toggle
	var/active = TRUE

/datum/armor/toggle/proc/toggle(new_state)
	active = new_state

/datum/armor/toggle/get_value(key)
	return active ? ..() : 0
