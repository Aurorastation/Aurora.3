// All mobs have attributes that determine certain characteristics about them.
// This system is based on Pathfinder's attributes. A base attribute is -0.
// A default human, average in everything, should sit at 0 in every attribute.
// Steps up and down are meant to be quite significant to be easy to understand. An attribute at -1 or +1 should be felt.
/datum/component/attributes
	/// Strength determines a character's physical strength. Fairly self explainatory.
	var/strength = 0
	/// Dexterity determines a character's skill with long range weapons, and for the future, their ability to dodge attacks, and their general agility.
	var/dexterity = 0
	/// Constitution determines a character's toughness and stamina. For example, blood volume thresholds should be affected by CON, as well as organ health, critical hit thresholds, and so on.
	var/constitution = 0
	/// Intelligence determines a character's mental acuity and knowledge. Will be used for things such as crafting speed, languages, skills, and so on.
	var/intelligence = 0
	/// Speed is pretty much what it says on the tin. In the future, all multiplier-based speed buffs and debuffs will go here.
	var/speed = 0

/datum/component/attributes/Initialize(list/starting_attributes)
	if(!isliving(parent))
		return COMPONENT_INCOMPATIBLE

	if(length(starting_attributes))
		for(var/attribute in starting_attributes)
			switch(attribute)
				if(ATTRIBUTE_STRENGTH)
					strength = starting_attributes[attribute]
				if(ATTRIBUTE_DEXTERITY)
					dexterity = starting_attributes[attribute]
				if(ATTRIBUTE_CONSTITUTION)
					constitution = starting_attributes[attribute]
				if(ATTRIBUTE_INTELLIGENCE)
					intelligence = starting_attributes[attribute]
				if(ATTRIBUTE_SPEED)
					speed = starting_attributes[attribute]

	RegisterSignal(parent, COMSIG_ATTRIBUTE_GET_MULTIPLIER, PROC_REF(get_statistic_multiplier))

	. = ..()

/**
 * Returns a multiplier based on the given statistic for general usage.
 * Each step is generally 0.2 in the positive or negative direction.
 */
/datum/component/attributes/proc/get_statistic_multiplier(mob/living/target, attribute, base_multiplier = 1, base_step = 0.2)
	SIGNAL_HANDLER
	switch(attribute)
		if(ATTRIBUTE_STRENGTH)
			return base_multiplier + (strength * base_step)
		if(ATTRIBUTE_DEXTERITY)
			return base_multiplier + (dexterity * base_step)
		if(ATTRIBUTE_CONSTITUTION)
			return base_multiplier + (constitution * base_step)
		if(ATTRIBUTE_INTELLIGENCE)
			return base_multiplier + (intelligence * base_step)
		if(ATTRIBUTE_SPEED)
			return base_multiplier + (speed * base_step)

/**
 * Returns a player-facing value for the attribute. It basically just slams a + or - in front.
 */
/datum/component/attributes/proc/get_statistic_text(attribute)
	if(attribute >= 0)
		return "+[attribute]"
	else
		return "-[attribute]"
