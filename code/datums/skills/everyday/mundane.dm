/singleton/skill/scavenging
	name = "Scavenging"
	description = "Users of this skill are adept at sifting through trash piles and debris. " \
		+ "Higher ranks in this skill significantly reduce the time it takes to search trash piles and provide a chance to uncover a bonus item, " \
		+ "drawing from pools tailored to your occupational skills if you have any."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	category = /singleton/skill_category/everyday
	subcategory = SKILL_SUBCATEGORY_MUNDANE
	component_type = SCAVENGING_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have no modifiers to scavenging.",
		SKILL_LEVEL_FAMILIAR = \
			" - You search trash piles 2 seconds faster.<br>" \
			+ " - You have a +10% increased chance to find an item when searching a trash pile.<br>" \
			+ " - You have a -5% reduced chance to injure your hand on a failed search.<br>" \
			+ " - You have a 15% chance to find a bonus item when searching a trash pile.",
		SKILL_LEVEL_TRAINED = \
			" - You search trash piles 4 seconds faster.<br>" \
			+ " - You have a +20% increased chance to find an item when searching a trash pile.<br>" \
			+ " - You have a -10% reduced chance to injure your hand on a failed search.<br>" \
			+ " - You have a 30% chance to find a bonus item when searching a trash pile.",
		SKILL_LEVEL_PROFESSIONAL = \
			" - You search trash piles 6 seconds faster.<br>" \
			+ " - You have a +30% increased chance to find an item when searching a trash pile.<br>" \
			+ " - You have a -15% reduced chance to injure your hand on a failed search.<br>" \
			+ " - You have a 45% chance to find a bonus item when searching a trash pile."
	)
