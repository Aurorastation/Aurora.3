/singleton/quirk_category
	var/name = "Miscellaneous"
	var/sort_order = 0

/singleton/quirk_category/physical
	name = "Physical"
	sort_order = 1

/singleton/quirk_category/sensory
	name = "Sensory"
	sort_order = 2

/singleton/quirk_category/mental
	name = "Mental"
	sort_order = 3

/singleton/quirk_category/psionic
	name = "Psionic"
	sort_order = 4

/**
 * A character quirk prototype.
 *
 * Override on_spawn() for arbitrary behavior such as changing mob variables or
 * editing skill components. Simple component- and element-backed quirks can set
 * component_type or element_type without overriding the proc.
 */
/singleton/quirk
	var/name = "Unnamed Quirk"
	var/description = "No description provided."
	var/category = /singleton/quirk_category/physical
	/// Positive costs spend points; negative costs grant points (only for quirks that substantially penalize every role at all times).
	var/point_cost = 0
	/// Slots may only have a zero or positive cost.
	var/slot_cost = 1
	/// Optional list of values presented as a selector when this quirk is chosen.
	var/list/selections
	/// Quirk type paths that cannot coexist with this quirk, including mandatory background grants.
	var/list/conflicting_quirks = list()
	/// Names used by the retired disability preference, for automatic migration.
	var/list/legacy_names = list()
	/// Optional convenience hooks. Quirks are not required to use any of these.
	var/component_type
	var/element_type
	var/background_trait
	/// Track granting sources for reversible effects that are not backed by a trait.
	var/track_sources = FALSE

/**
 * Returns whether this quirk may be selected for the supplied character
 * preferences. Override this to inspect culture, origin, citizenship, species,
 * or any other character preference.
 *
 * For example, a Dominian-only quirk can compare preferences.culture against
 * the string form of /singleton/origin_item/culture/dominia.
 */
/singleton/quirk/proc/can_select(datum/preferences/preferences)
	if(!is_eligible(preferences))
		return FALSE
	if(is_required_for_background(preferences))
		return TRUE
	for(var/quirk_type in conflicting_quirks)
		var/singleton/quirk/conflicting_quirk = GET_SINGLETON(quirk_type)
		if((quirk_type in preferences?.quirks) || conflicting_quirk.is_required_for_background(preferences))
			return FALSE
	return TRUE

/// Origin and species restrictions. Ineligible quirks are hidden; conflicts with other quirks remain visible.
/singleton/quirk/proc/is_eligible(datum/preferences/preferences)
	return TRUE

/// Message shown when can_select() rejects this quirk.
/singleton/quirk/proc/get_unavailable_reason(datum/preferences/preferences)
	if(length(conflicting_quirks))
		var/list/conflicting_names = list()
		for(var/quirk_type in conflicting_quirks)
			var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
			conflicting_names += quirk.name
		return "Cannot be combined with [english_list(conflicting_names)]."
	return "This quirk is unavailable with your current character preferences."

/// Returns TRUE if the character's origin or culture grants this quirk for free.
/singleton/quirk/proc/is_free_for_background(datum/preferences/preferences)
	if(!preferences)
		return FALSE
	if(is_required_for_background(preferences))
		return TRUE
	var/singleton/origin_item/origin = GET_SINGLETON(text2path(preferences.origin))
	var/singleton/origin_item/culture = GET_SINGLETON(text2path(preferences.culture))
	return (type in origin?.free_quirks) || (type in culture?.free_quirks)

/// Mandatory quirks are derived from the current origin and culture, rather than saved as player selections.
/singleton/quirk/proc/is_required_for_background(datum/preferences/preferences)
	if(!preferences)
		return FALSE
	var/singleton/origin_item/origin = GET_SINGLETON(text2path(preferences.origin))
	var/singleton/origin_item/culture = GET_SINGLETON(text2path(preferences.culture))
	return (type in origin?.mandatory_quirks) || (type in culture?.mandatory_quirks)

/// Returns the point cost for this quirk given the character's current preferences.
/singleton/quirk/proc/get_point_cost(datum/preferences/preferences)
	return is_free_for_background(preferences) ? 0 : point_cost

/// Returns the slot cost for this quirk given the character's current preferences.
/singleton/quirk/proc/get_slot_cost(datum/preferences/preferences)
	return is_free_for_background(preferences) ? 0 : slot_cost

/// Returns the description shown in character setup for this quirk.
/singleton/quirk/proc/get_description(datum/preferences/preferences)
	if(is_required_for_background(preferences))
		return "[description] (Required by your character's background.)"
	if(is_free_for_background(preferences))
		return "[description] (Free from your character's background.)"
	return description

/*
 * Skill modifications
 *
 * Reserved for the later skill-modifier implementation. This hook is
 * intentionally not called yet.
 */
/singleton/quirk/proc/modify_skills(mob/character, selection)
	return

/singleton/quirk/proc/on_spawn(mob/character, selection)
	if(!character)
		return
	if(component_type)
		character.AddComponent(component_type)
	if(element_type)
		character.AddElement(element_type)
	if(background_trait)
		ADD_TRAIT(character, background_trait, TRAIT_SOURCE_QUIRK)

/**
 * Late chargen hook fired after equipment, loadout items, custom items,
 * augments, and organ replacements have finished spawning.
 * Use this for direct modifications to spawned organs, limbs, or gear.
 */
/singleton/quirk/proc/on_post_spawn(mob/character, selection)
	return

/// Adjusts skill_level on all skill components matching skill_flag by delta.
/singleton/quirk/proc/modify_skill_domain_levels(mob/living/carbon/human/character, skill_flag, delta)
	if(!character)
		return
	var/list/seen_components = list()
	for(var/singleton/skill/skill as anything in SSskills.all_skills)
		var/component_type = skill.component_type
		if(!component_type || !(skill.skill_flags & skill_flag) || (component_type in seen_components))
			continue
		seen_components[component_type] = TRUE
		var/datum/component/skill/skill_comp = character.LoadComponent(component_type, SKILL_LEVEL_UNFAMILIAR)
		if(istype(skill_comp))
			skill_comp.skill_level += delta
			if(istype(skill_comp, /datum/component/skill/tenacity))
				var/datum/component/skill/tenacity/tenacity = skill_comp
				tenacity.quirk_skill_modifier += delta

/singleton/quirk/face_blindness
	name = "Face Blindness"
	description = "You cannot recognize other people by their faces. On examination, their worn ID can still identify them. Security and medical HUDs with an NTNet connection can identify people with matching records, and voice recognition is unaffected."
	category = /singleton/quirk_category/sensory
	selections = list("Everyone", "Other species")
	/// Add new recognition policies here; presentation code is shared by all variants.
	var/list/recognition_types = list(
		"Everyone" = /datum/component/face_blindness,
		"Other species" = /datum/component/face_blindness/other_species
	)

/singleton/quirk/face_blindness/on_spawn(mob/living/carbon/human/character, selection)
	..()
	var/recognition_type = recognition_types[selection]
	if(recognition_type)
		character.AddComponent(recognition_type)

/singleton/quirk/face_blindness/get_description(datum/preferences/preferences)
	return "[description] Choose Everyone to affect all other people, or Other species to recognize members of your own overarching species normally (including its subspecies)."

/singleton/quirk/nearsighted
	slot_cost = 0
	name = "Nearsightedness"
	description = "Without prescription glasses your vision is impaired."
	category = /singleton/quirk_category/sensory
	legacy_names = list("Nearsightedness")

/singleton/quirk/nearsighted/on_spawn(mob/living/carbon/human/character, selection)
	..()
	character.disabilities |= NEARSIGHTED
	if(character.dna)
		character.dna.SetSEState(GLASSESBLOCK, 1, 0)

/singleton/quirk/nearsighted/on_post_spawn(mob/living/carbon/human/character, selection)
	if(character.glasses)
		var/obj/item/clothing/glasses/worn_glasses = character.glasses
		worn_glasses.prescription = 7
	else
		character.equip_to_slot_or_del(new /obj/item/clothing/glasses/regular(character), slot_glasses_str, TRUE)

/singleton/quirk/stutter
	slot_cost = 0
	name = "Stuttering"
	description = "You have a chronic stutter and involuntarily repeat sounds."
	category = /singleton/quirk_category/mental
	legacy_names = list("Stuttering")

/singleton/quirk/stutter/on_spawn(mob/living/carbon/human/character, selection)
	character.disabilities |= STUTTERING

/singleton/quirk/deuteranopia
	slot_cost = 0
	name = "Deuteranopia"
	description = "You have difficulty perceiving green."
	category = /singleton/quirk_category/sensory
	legacy_names = list("Deuteranopia")

/singleton/quirk/deuteranopia/on_spawn(mob/living/carbon/human/character, selection)
	character.add_client_color(/datum/client_color/deuteranopia, TRUE)

/singleton/quirk/protanopia
	slot_cost = 0
	name = "Protanopia"
	description = "You have difficulty perceiving red."
	category = /singleton/quirk_category/sensory
	legacy_names = list("Protanopia")

/singleton/quirk/protanopia/on_spawn(mob/living/carbon/human/character, selection)
	character.add_client_color(/datum/client_color/protanopia, TRUE)

/singleton/quirk/tritanopia
	slot_cost = 0
	name = "Tritanopia"
	description = "You have difficulty perceiving blue and yellow."
	category = /singleton/quirk_category/sensory
	legacy_names = list("Tritanopia")

/singleton/quirk/tritanopia/on_spawn(mob/living/carbon/human/character, selection)
	character.add_client_color(/datum/client_color/tritanopia, TRUE)

/singleton/quirk/total_colorblind
	slot_cost = 0
	name = "Total Colorblindness"
	description = "You cannot see color, only black, white, and shades of gray."
	category = /singleton/quirk_category/sensory
	legacy_names = list("Total Colorblindness")

/singleton/quirk/total_colorblind/on_spawn(mob/living/carbon/human/character, selection)
	character.add_client_color(/datum/client_color/monochrome, TRUE)

/singleton/quirk/ultravision
	slot_cost = 0
	name = "Ultraviolet Trichromacy"
	description = "You see in a Green-Blue-Ultraviolet spectrum."
	category = /singleton/quirk_category/sensory
	legacy_names = list("Ultraviolet Trichromacy")

/singleton/quirk/ultravision/on_spawn(mob/living/carbon/human/character, selection)
	character.add_client_color(/datum/client_color/ultravision, TRUE)

/singleton/quirk/deaf
	slot_cost = 0
	name = "Deafness"
	description = "You are unable to perceive sound."
	category = /singleton/quirk_category/sensory
	legacy_names = list("Deafness")

/singleton/quirk/deaf/on_spawn(mob/living/carbon/human/character, selection)
	character.sdisabilities |= DEAF

/singleton/quirk/asthma
	slot_cost = 0
	name = "Asthma"
	description = "You are prone to inflammation in the lungs."
	legacy_names = list("Asthma")

/singleton/quirk/asthma/on_spawn(mob/living/carbon/human/character, selection)
	character.disabilities |= ASTHMA
	if(character.max_stamina)
		character.max_stamina *= 0.8
		character.stamina = character.max_stamina

/singleton/quirk/hemophilia
	slot_cost = 0
	name = "Hemophilia"
	description = "Your blood lacks clotting factors, causing wounds to take twice as long to stop bleeding."
	element_type = /datum/element/hemophilia
	legacy_names = list("Hemophilia")
	var/trait_type = TRAIT_DISABILITY_HEMOPHILIA

/singleton/quirk/hemophilia/on_spawn(mob/living/carbon/human/character, selection)
	..()
	ADD_TRAIT(character, trait_type, DISABILITY_TRAIT)

/singleton/quirk/hemophilia/major
	name = "Major Hemophilia"
	description = "Your blood lacks all clotting factors, causing wounds to never stop bleeding."
	element_type = /datum/element/hemophilia/major
	legacy_names = list("Major Hemophilia")
	trait_type = TRAIT_DISABILITY_HEMOPHILIA_MAJOR

/singleton/quirk/hemophilia/major/can_select(datum/preferences/preferences)
	return !(/singleton/quirk/organ_scarring/heart in preferences?.quirks) && !(/singleton/quirk/will_to_die in preferences?.quirks) && !(/singleton/quirk/pathetic in preferences?.quirks)

/singleton/quirk/hemophilia/major/get_unavailable_reason(datum/preferences/preferences)
	return "Cannot be combined with Scarred Organ: Heart, Will To Die, or Pathetic."

ABSTRACT_TYPE(/singleton/quirk/organ_scarring)
	name = "Organ Scarring"
	slot_cost = 0
	var/affected_organ

/singleton/quirk/organ_scarring/on_post_spawn(mob/living/carbon/human/character, selection)
	var/obj/item/organ/internal/affecting = character.internal_organs_by_name[affected_organ]
	if(affecting)
		affecting.set_max_damage(initial(affecting.max_damage) * 0.5)

#define ORGAN_QUIRK(ORGAN_PATH, ORGAN_NAME, ORGAN_TAG, DESCRIPTION) \
/singleton/quirk/organ_scarring/##ORGAN_PATH { \
	name = "Scarred Organ: " + ##ORGAN_NAME; \
	description = DESCRIPTION; \
	affected_organ = ##ORGAN_TAG; \
	legacy_names = list("Scarred Organ: " + ##ORGAN_NAME); \
}

ORGAN_QUIRK(brain, "Brain", BP_BRAIN, "Your Brain is permanently scarred, halving its health and imposing a -0.5 rank penalty to all mental skills.")
/singleton/quirk/organ_scarring/brain
	point_cost = -2
	slot_cost = 1

/singleton/quirk/organ_scarring/brain/on_post_spawn(mob/living/carbon/human/character, selection)
	..()
	modify_skill_domain_levels(character, SKILL_FLAG_MENTAL, -0.5)
ORGAN_QUIRK(eyes, "Eyes", BP_EYES, "Your Eyes are permanently scarred and have reduced health.")
ORGAN_QUIRK(heart, "Heart", BP_HEART, "Your Heart is permanently scarred, reducing its health, pumping efficiency, blood regeneration, and resistance to fibrillation.")
/singleton/quirk/organ_scarring/heart
	point_cost = -1
	slot_cost = 1

/singleton/quirk/organ_scarring/heart/can_select(datum/preferences/preferences)
	return !(/singleton/quirk/will_to_die in preferences?.quirks) && !(/singleton/quirk/pathetic in preferences?.quirks) && !(/singleton/quirk/hemophilia/major in preferences?.quirks)

/singleton/quirk/organ_scarring/heart/get_unavailable_reason(datum/preferences/preferences)
	if(/singleton/quirk/hemophilia/major in preferences?.quirks)
		return "Cannot be combined with Major Hemophilia."
	return "Cannot be combined with Will To Die or Pathetic: combined circulation penalties can cause brain damage without an injury."

/singleton/quirk/organ_scarring/heart/on_post_spawn(mob/living/carbon/human/character, selection)
	..()
	var/obj/item/organ/internal/heart/heart = character?.internal_organs_by_name[BP_HEART]
	if(!istype(heart))
		return
	heart.fibrillation_stop_risk *= 1.5
	heart.shock_stage_for_fibrillation *= 0.8
	heart.blood_regen_modifier *= 0.9
	heart.quirk_pump_multiplier *= 0.9
	heart.thready_pump_modifier *= 1.5
ORGAN_QUIRK(lungs, "Lungs", BP_LUNGS, "Your Lungs are permanently scarred and have reduced health.")
ORGAN_QUIRK(liver, "Liver", BP_LIVER, "Your Liver is permanently scarred, reducing its health and impairing its ability to filter toxins and reagents.")
/singleton/quirk/organ_scarring/liver/element_type = /datum/element/liver_scarring
ORGAN_QUIRK(kidneys, "Kidneys", BP_KIDNEYS, "Your Kidneys are permanently scarred and have reduced health.")
ORGAN_QUIRK(stomach, "Stomach", BP_STOMACH, "Your Stomach is permanently scarred and has reduced health.")
ORGAN_QUIRK(appendix, "Appendix", BP_APPENDIX, "Your Appendix is permanently scarred and has reduced health.")

#undef ORGAN_QUIRK

ABSTRACT_TYPE(/singleton/quirk/broken)
	name = "Broken Limb"
	slot_cost = 0
	var/affected_limb

#define BROKEN_QUIRK(LIMB_PATH, LIMB_NAME, LIMB_TAG, ELEMENT_TYPE) \
/singleton/quirk/broken/##LIMB_PATH { \
	name = "Broken Limb: " + ##LIMB_NAME; \
	description = "Your " + ##LIMB_NAME + " suffers from a permanent injury that impairs your physical capabilities."; \
	affected_limb = ##LIMB_TAG; \
	element_type = ##ELEMENT_TYPE; \
	legacy_names = list("Broken Limb: " + ##LIMB_NAME); \
}

BROKEN_QUIRK(left_arm, "Left Arm", BP_L_ARM, /datum/element/limb_injury/upper/arm)
BROKEN_QUIRK(right_arm, "Right Arm", BP_R_ARM, /datum/element/limb_injury/upper/arm)
BROKEN_QUIRK(left_hand, "Left Hand", BP_L_HAND, /datum/element/limb_injury/upper/hand)
BROKEN_QUIRK(right_hand, "Right Hand", BP_R_HAND, /datum/element/limb_injury/upper/hand)
BROKEN_QUIRK(left_leg, "Left Leg", BP_L_LEG, /datum/element/limb_injury/lower/leg)
BROKEN_QUIRK(right_leg, "Right Leg", BP_R_LEG, /datum/element/limb_injury/lower/leg)
BROKEN_QUIRK(left_foot, "Left Foot", BP_L_FOOT, /datum/element/limb_injury/lower/foot)
BROKEN_QUIRK(right_foot, "Right Foot", BP_R_FOOT, /datum/element/limb_injury/lower/foot)

#undef BROKEN_QUIRK

/singleton/quirk/psi_sensitivity
	name = "Psi-sensitivity"
	description = "Your natural sensitivity to psychic phenomena differs from the norm."
	category = /singleton/quirk_category/psionic
	selections = list("High", "Low")
	legacy_names = list("High Psi-sensitivity", "Low Psi-sensitivity")

/singleton/quirk/psi_sensitivity/on_spawn(mob/character, selection)
	if(selection == "High")
		character.AddComponent(HIGH_PSI_SENSITIVITY_COMPONENT)
	else if(selection == "Low")
		character.AddComponent(LOW_PSI_SENSITIVITY_COMPONENT)

/singleton/quirk/photosensitivity
	track_sources = TRUE
	slot_cost = 0
	name = "Photosensitivity"
	description = "Bright light causes pain and degraded vision without eye protection."
	category = /singleton/quirk_category/sensory
	element_type = /datum/element/light_sensitivity
	legacy_names = list("Photosensitivity")

/singleton/quirk/nyctophobia
	track_sources = TRUE
	slot_cost = 0
	name = "Nyctophobia"
	description = "You have a fear of the dark."
	category = /singleton/quirk_category/mental
	element_type = /datum/element/dark_afraid
	legacy_names = list("Nyctophobia")

/singleton/quirk/frail
	name = "Frail"
	description = "You have a weaker physical build, reducing your carrying capacity, melee impact, and resistance to being overpowered."
	category = /singleton/quirk_category/physical
	point_cost = -1
	element_type = /datum/element/frail

/singleton/quirk/hand_tremors
	name = "Hand Tremors"
	description = "Your hands shake persistently, hurting your aim with firearms and surgical precision while periodically spasming and forcing you to drop held items."
	category = /singleton/quirk_category/physical
	component_type = /datum/component/hand_tremors
	point_cost = -1

/singleton/quirk/steady_hands
	name = "Steady Hands"
	description = "Your hands are unusually steady, improving firearm accuracy and surgical speed and precision."
	category = /singleton/quirk_category/physical
	point_cost = 3
	element_type = /datum/element/steady_hands

/singleton/quirk/iron_stomach
	name = "Iron Stomach"
	description = "Your digestive system is unusually resilient, letting your liver filter toxins faster and preventing involuntary vomiting from incompatible or unpalatable food."
	category = /singleton/quirk_category/physical
	point_cost = 1
	element_type = /datum/element/liver_scarring/iron_stomach

/singleton/quirk/green_thumb
	name = "Green Thumb"
	description = "You have a knack for tending plants, harvesting faster and with higher yields."
	category = /singleton/quirk_category/mental
	point_cost = 1
	element_type = /datum/element/green_thumb

/singleton/quirk/butcher_instinct
	name = "Butcher's Instinct"
	description = "You know how to break down carcasses cleanly, yielding extra meat and parts."
	category = /singleton/quirk_category/mental
	point_cost = 1
	element_type = /datum/element/butcher_instinct

/singleton/quirk/athletic
	name = "Athletic"
	description = "You have a strong, well-trained build, increasing your carrying capacity, melee impact, and unarmed prowess."
	category = /singleton/quirk_category/physical
	point_cost = 3
	element_type = /datum/element/frail/athletic

/singleton/quirk/strong_heart
	conflicting_quirks = list(/singleton/quirk/gigantism)
	name = "Strong Heart"
	description = "Your heart is exceptionally resilient, improving blood regeneration, pumping efficiency, and resistance to fibrillation."
	category = /singleton/quirk_category/physical
	point_cost = 2

/singleton/quirk/strong_heart/on_post_spawn(mob/living/carbon/human/character, selection)
	var/obj/item/organ/internal/heart/heart = character?.internal_organs_by_name[BP_HEART]
	if(!istype(heart))
		return
	heart.set_max_damage(initial(heart.max_damage) * 1.25)
	heart.fibrillation_stop_risk *= 0.7
	heart.shock_stage_for_fibrillation *= 1.15
	heart.blood_regen_modifier *= 1.1
	heart.quirk_pump_multiplier *= 1.1

/singleton/quirk/quick_clotting
	name = "Quick Clotting"
	description = "Your blood clots rapidly, reducing bloodloss from cuts and arterial wounds."
	category = /singleton/quirk_category/physical
	point_cost = 2
	element_type = /datum/element/hemophilia/quick_clotting

/singleton/quirk/high_lung_capacity
	name = "High Lung Capacity"
	description = "Your lungs are unusually resilient, granting extra stamina and increased lung health."
	category = /singleton/quirk_category/physical
	point_cost = 5

/singleton/quirk/high_lung_capacity/on_spawn(mob/living/carbon/human/character, selection)
	..()
	if(character.max_stamina)
		character.max_stamina *= 1.2
		character.stamina = character.max_stamina

/singleton/quirk/high_lung_capacity/on_post_spawn(mob/living/carbon/human/character, selection)
	var/obj/item/organ/internal/lungs = character?.internal_organs_by_name[BP_LUNGS]
	if(lungs)
		lungs.set_max_damage(initial(lungs.max_damage) * 1.25)

/singleton/quirk/sharp_mind
	name = "Sharp Mind"
	description = "You are quick to grasp complex subjects, gaining a +0.15 rank bonus to all mental skills."
	category = /singleton/quirk_category/mental
	point_cost = 6 // Intentionally requires a substantial negative quirk to pair with it.
	slot_cost = 3

/singleton/quirk/sharp_mind/on_post_spawn(mob/living/carbon/human/character, selection)
	modify_skill_domain_levels(character, SKILL_FLAG_MENTAL, 0.15)

/singleton/quirk/peak_physicality
	name = "Peak Physicality"
	description = "Your body is conditioned to its limits, gaining a +0.5 rank bonus to all physical skills."
	category = /singleton/quirk_category/physical
	point_cost = 6 // Intentionally requires a substantial negative quirk to pair with it.
	slot_cost = 3

/singleton/quirk/peak_physicality/can_select(datum/preferences/preferences)
	return !(/singleton/quirk/pathetic in preferences?.quirks)

/singleton/quirk/peak_physicality/get_unavailable_reason(datum/preferences/preferences)
	return "Cannot be combined with Pathetic."

/singleton/quirk/peak_physicality/on_post_spawn(mob/living/carbon/human/character, selection)
	modify_skill_domain_levels(character, SKILL_FLAG_PHYSICAL, 0.5)

/singleton/quirk/pathetic
	name = "Pathetic"
	description = "Your body is severely out of condition, imposing a -1.0 rank penalty to all physical skills."
	category = /singleton/quirk_category/physical
	point_cost = -1

/singleton/quirk/pathetic/can_select(datum/preferences/preferences)
	return !(/singleton/quirk/peak_physicality in preferences?.quirks) && !(/singleton/quirk/organ_scarring/heart in preferences?.quirks) && !(/singleton/quirk/hemophilia/major in preferences?.quirks)

/singleton/quirk/pathetic/get_unavailable_reason(datum/preferences/preferences)
	if(/singleton/quirk/hemophilia/major in preferences?.quirks)
		return "Cannot be combined with Major Hemophilia."
	if(/singleton/quirk/organ_scarring/heart in preferences?.quirks)
		return "Cannot be combined with Scarred Organ: Heart: combined circulation penalties can cause brain damage without an injury."
	return "Cannot be combined with Peak Physicality."

/singleton/quirk/pathetic/on_post_spawn(mob/living/carbon/human/character, selection)
	modify_skill_domain_levels(character, SKILL_FLAG_PHYSICAL, -1.0)

/singleton/quirk/will_to_die
	name = "Will To Die"
	description = "Inverts your Tenacity skill into a penalty instead of a bonus, granting quirk points equal to the points spent in Tenacity."
	category = /singleton/quirk_category/mental

/singleton/quirk/will_to_die/proc/get_tenacity_points(datum/preferences/preferences)
	if(!preferences)
		return 0
	var/tenacity_level = preferences.skills?[/singleton/skill/tenacity]
	if(!tenacity_level)
		return 0
	var/singleton/skill/tenacity = GET_SINGLETON(/singleton/skill/tenacity)
	return tenacity?.get_cost(tenacity_level) || 0

/singleton/quirk/will_to_die/can_select(datum/preferences/preferences)
	return get_tenacity_points(preferences) > 0 && !(/singleton/quirk/organ_scarring/heart in preferences?.quirks) && !(/singleton/quirk/hemophilia/major in preferences?.quirks)

/singleton/quirk/will_to_die/get_unavailable_reason(datum/preferences/preferences)
	if(/singleton/quirk/hemophilia/major in preferences?.quirks)
		return "Cannot be combined with Major Hemophilia."
	if(/singleton/quirk/organ_scarring/heart in preferences?.quirks)
		return "Cannot be combined with Scarred Organ: Heart: combined circulation penalties can cause brain damage without an injury."
	return "Requires at least 1 point spent in Tenacity."

/singleton/quirk/will_to_die/get_point_cost(datum/preferences/preferences)
	return -get_tenacity_points(preferences)

/singleton/quirk/will_to_die/on_post_spawn(mob/living/carbon/human/character, selection)
	var/datum/component/skill/tenacity/tenacity = character?.GetComponent(TENACITY_SKILL_COMPONENT)
	if(istype(tenacity))
		tenacity.inverted = TRUE

/singleton/quirk/sanguine
	name = "Sanguine"
	description = "Your mood swings to greater extremes, increasing both maximum morale bonuses and penalties by 50%."
	category = /singleton/quirk_category/mental
	// Points disparity between Sanguine and Saturnine is intentional, Sanguine is dramatically more impactful.
	point_cost = 3

/singleton/quirk/sanguine/can_select(datum/preferences/preferences)
	return !(/singleton/quirk/saturnine in preferences?.quirks)

/singleton/quirk/sanguine/get_unavailable_reason(datum/preferences/preferences)
	return "Cannot be combined with Saturnine."

/singleton/quirk/sanguine/on_post_spawn(mob/living/carbon/human/character, selection)
	var/datum/component/morale/morale = character?.GetComponent(MORALE_COMPONENT)
	morale?.scale_contributions(1.5)

/singleton/quirk/saturnine
	name = "Saturnine"
	description = "Your temperament stays muted, tightening both maximum morale bonuses and penalties by 50%."
	category = /singleton/quirk_category/mental
	point_cost = -1

/singleton/quirk/saturnine/can_select(datum/preferences/preferences)
	return !(/singleton/quirk/sanguine in preferences?.quirks)

/singleton/quirk/saturnine/get_unavailable_reason(datum/preferences/preferences)
	return "Cannot be combined with Sanguine."

/singleton/quirk/saturnine/on_post_spawn(mob/living/carbon/human/character, selection)
	var/datum/component/morale/morale = character?.GetComponent(MORALE_COMPONENT)
	morale?.scale_contributions(0.5)

/singleton/quirk/cold_resistance
	name = "Cold Acclimatization"
	description = "You are acclimatised to cold environments and suffer less from low temperatures."
	category = /singleton/quirk_category/physical
	point_cost = 1
	background_trait = TRAIT_ORIGIN_COLD_RESISTANCE

/singleton/quirk/heat_resistance
	name = "Heat Acclimatization"
	description = "You are acclimatised to hot environments and suffer less from high temperatures."
	category = /singleton/quirk_category/physical
	point_cost = 1
	background_trait = TRAIT_ORIGIN_HOT_RESISTANCE

/singleton/quirk/alcohol_resistance
	conflicting_quirks = list(/singleton/quirk/alcohol_weakness)
	name = "Alcohol Tolerance"
	description = "You have a high tolerance to alcoholic drinks."
	category = /singleton/quirk_category/physical
	point_cost = 1
	background_trait = TRAIT_ORIGIN_ALCOHOL_RESISTANCE

/singleton/quirk/drug_resistance
	conflicting_quirks = list(/singleton/quirk/drug_weakness)
	name = "Drug Tolerance"
	description = "You have a higher tolerance to recreational drugs."
	category = /singleton/quirk_category/physical
	point_cost = 1
	background_trait = TRAIT_ORIGIN_DRUG_RESISTANCE

/singleton/quirk/toxin_resistance
	name = "Toxin Resistance"
	description = "Your body has a heightened resistance to toxins."
	category = /singleton/quirk_category/physical
	point_cost = 2
	background_trait = TRAIT_ORIGIN_TOX_RESISTANCE

/singleton/quirk/pain_resistance
	conflicting_quirks = list(/singleton/quirk/pain_weakness)
	name = "Pain Tolerance"
	description = "You are more resistant to pain than the average person."
	category = /singleton/quirk_category/physical
	point_cost = 2
	background_trait = TRAIT_ORIGIN_PAIN_RESISTANCE

/singleton/quirk/alcohol_weakness
	name = "Alcohol Weakness"
	description = "You experience intoxication effects at two-thirds of your species' usual blood alcohol thresholds."
	category = /singleton/quirk_category/physical
	background_trait = TRAIT_ALCOHOL_WEAKNESS
	conflicting_quirks = list(/singleton/quirk/alcohol_resistance)

/singleton/quirk/alcohol_weakness/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	return character_species && character_species.ethanol_resistance != -1

/singleton/quirk/drug_weakness
	name = "Drug Weakness"
	description = "Recreational drugs affect you more strongly, increasing their effective potency."
	category = /singleton/quirk_category/physical
	background_trait = TRAIT_DRUG_WEAKNESS
	conflicting_quirks = list(/singleton/quirk/drug_resistance)

/singleton/quirk/drug_weakness/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	return character_species && !(character_species.flags & NO_BLOOD)

/singleton/quirk/pain_weakness
	name = "Pain Weakness"
	description = "Your organic limbs gain an extra point of pain whenever they receive pain, before painkillers take effect."
	category = /singleton/quirk_category/physical
	point_cost = -1
	background_trait = TRAIT_PAIN_WEAKNESS
	conflicting_quirks = list(/singleton/quirk/pain_resistance)

/singleton/quirk/pain_weakness/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	return character_species && !(character_species.flags & NO_PAIN) && character_species.pain_mod > 0

/singleton/quirk/brittle_bones
	name = "Brittle Bones"
	description = "Your organic bones can fracture at half the usual limb damage threshold."
	category = /singleton/quirk_category/physical
	point_cost = -1
	background_trait = TRAIT_BRITTLE_BONES

/singleton/quirk/brittle_bones/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	return character_species && !(character_species.flags & (IS_MECHANICAL | IS_PLANT)) && length(character_species.has_limbs)

/singleton/quirk/dwarfism
	name = "Dwarfism"
	description = "Your height must be 1 to 15 cm below your species' usual minimum. Your effective mass for lifting and hauling is reduced by 5%. It is 3% easier to disarm/push you. Your chance to escape grabs is reduced by 3%."
	category = /singleton/quirk_category/physical
	element_type = /datum/element/dwarfism
	conflicting_quirks = list(/singleton/quirk/gigantism)

/singleton/quirk/dwarfism/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	if(!character_species || istype(character_species, /datum/species/bug) || character_species.species_height == HEIGHT_NOT_USED || (character_species.flags & (IS_MECHANICAL | IS_PLANT)))
		return FALSE
	return character_species.height_min > HEIGHT_QUIRK_EXTENSION

/singleton/quirk/gigantism
	name = "Gigantism"
	description = "Your height must be 1 to 15 cm above your species' usual maximum. Your organic heart pumps blood 10% less efficiently, and actions cost 5% more stamina."
	category = /singleton/quirk_category/physical
	background_trait = TRAIT_GIGANTISM
	conflicting_quirks = list(/singleton/quirk/dwarfism, /singleton/quirk/strong_heart)

/singleton/quirk/gigantism/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	if(!character_species || istype(character_species, /datum/species/bug) || character_species.species_height == HEIGHT_NOT_USED || (character_species.flags & (IS_MECHANICAL | IS_PLANT | NO_BLOOD)))
		return FALSE
	return ispath(character_species.has_organ[BP_HEART], /obj/item/organ/internal/heart)

/singleton/quirk/stamina_bonus
	name = "Endurance"
	description = "You have slightly higher stamina reserves."
	category = /singleton/quirk_category/physical
	point_cost = 1
	background_trait = TRAIT_ORIGIN_STAMINA_BONUS

/singleton/quirk/ignore_capsaicin
	conflicting_quirks = list(/singleton/quirk/spice_weakness)
	name = "Spice Tolerance"
	description = "You are unaffected by spicy foods and capsaicin."
	category = /singleton/quirk_category/sensory
	point_cost = 1
	background_trait = TRAIT_ORIGIN_IGNORE_CAPSAICIN

/singleton/quirk/spice_weakness
	name = "Spice Weakness"
	description = "Ingested capsaicin causes discomfort at half the usual dose and twice the usual pain per reaction."
	category = /singleton/quirk_category/sensory
	background_trait = TRAIT_SPICE_WEAKNESS
	conflicting_quirks = list(/singleton/quirk/ignore_capsaicin)

/singleton/quirk/spice_weakness/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	return character_species && !(character_species.flags & NO_PAIN)

/singleton/quirk/rad_resistance
	track_sources = TRUE
	name = "Radiation Resistance"
	description = "You have a minor innate resistance to radiation."
	category = /singleton/quirk_category/physical
	point_cost = 2

/singleton/quirk/rad_resistance/on_spawn(mob/living/carbon/human/character, selection)
	..()
	var/datum/component/armor/armor_component = character.LoadComponent(character.species.natural_armor_type, list())
	armor_component.set_quirk_radiation_resistance(TRUE)

/singleton/quirk/no_animal_protein
	name = "Animal Protein Intolerance"
	description = "Eating animal protein other than seafood makes you sick."
	category = /singleton/quirk_category/physical
	background_trait = TRAIT_ORIGIN_NO_ANIMAL_PROTEIN

/singleton/quirk/no_animal_protein/is_eligible(datum/preferences/preferences)
	var/datum/species/character_species = GLOB.all_species[preferences?.species]
	return character_species && !istype(character_species, /datum/species/unathi)

/singleton/quirk/electronic_warfare
	name = "Hivenet Electronic Warfare"
	description = "You are more capable in Hivenet electronic warfare."
	category = /singleton/quirk_category/mental
	background_trait = TRAIT_ORIGIN_ELECTRONIC_WARFARE

/singleton/quirk/electronic_warfare/is_eligible(datum/preferences/preferences)
	return istype(GLOB.all_species[preferences?.species], /datum/species/bug) && is_required_for_background(preferences)

/// Removes the reversible effects used by background quirks.
/singleton/quirk/proc/on_remove(mob/character)
	if(background_trait)
		REMOVE_TRAIT(character, background_trait, TRAIT_SOURCE_QUIRK)
	if(element_type)
		character.RemoveElement(element_type)

/singleton/quirk/rad_resistance/on_remove(mob/living/carbon/human/character)
	..()
	var/datum/component/armor/armor_component = character.GetComponent(character.species.natural_armor_type)
	armor_component?.set_quirk_radiation_resistance(FALSE)

/mob
	/// Quirk type paths mapped to lists of granting source strings, for reversible background effects.
	var/list/background_quirk_sources = list()

/// Apply a background effect once, even when both character selections and origins grant it.
/mob/proc/add_background_quirk(quirk_type, source)
	var/list/sources = background_quirk_sources[quirk_type]
	if(!length(sources))
		sources = list()
		background_quirk_sources[quirk_type] = sources
		var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
		quirk.on_spawn(src)
	sources |= source

/// Remove an effect only when its final granting source is removed.
/mob/proc/remove_background_quirk(quirk_type, source)
	var/list/sources = background_quirk_sources[quirk_type]
	if(!(source in sources))
		return
	sources -= source
	if(!length(sources))
		background_quirk_sources -= quirk_type
		var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
		quirk.on_remove(src)
