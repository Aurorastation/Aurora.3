/singleton/origin_item
	var/name = "generic origin item"
	var/desc = DESC_PARENT
	/// Big red text. Should only be used if not following it would incur a bwoink.
	var/important_information
	/// A list of the origin traits given by this culture item.
	var/list/origin_traits = list()
	/// Format for the following list: "Characters from this origin: [list entry], [list entry]."
	/// One list item per trait.
	var/list/origin_traits_descriptions = list()
	/// A list of skills given by this origin. Assoc list of skill singleton type to level.
	var/list/given_skills = list()

/singleton/origin_item/culture
	name = "generic culture"
	var/list/singleton/origin_item/origin/possible_origins = list()
	/// Additional origin paths available to specific species, keyed by species name.
	var/list/species_origins

/// Returns the origin paths available to this species, optionally restricted by a ghost role.
/singleton/origin_item/culture/proc/get_possible_origins(species_name, list/origin_restriction)
	var/list/origins = possible_origins
	var/list/additional_origins = species_origins?[species_name]
	if(length(additional_origins))
		origins = origins + additional_origins
	if(length(origin_restriction))
		return origins & origin_restriction
	return origins

/singleton/origin_item/origin
	name = "generic origin"
	var/list/datum/accent/possible_accents = list()
	var/list/datum/citizenship/possible_citizenships = list()
	var/list/datum/religion/possible_religions = list()

/singleton/origin_item/proc/on_apply(var/mob/living/carbon/human/H)
	var/static/list/quirk_migrated_traits = list(
		TRAIT_ORIGIN_COLD_RESISTANCE,
		TRAIT_ORIGIN_HOT_RESISTANCE,
		TRAIT_ORIGIN_ALCOHOL_RESISTANCE,
		TRAIT_ORIGIN_DRUG_RESISTANCE,
		TRAIT_ORIGIN_TOX_RESISTANCE,
		TRAIT_ORIGIN_PAIN_RESISTANCE,
		TRAIT_ORIGIN_STAMINA_BONUS,
		TRAIT_ORIGIN_IGNORE_CAPSAICIN
	)
	for(var/trait in origin_traits)
		if(trait in quirk_migrated_traits)
			continue
		ADD_TRAIT(H, trait, CULTURE_TRAIT)

/singleton/origin_item/proc/on_remove(var/mob/living/carbon/human/H)
	for(var/trait in origin_traits)
		REMOVE_TRAIT(H, trait, CULTURE_TRAIT)

/mob/living/carbon/human/proc/set_culture(var/singleton/origin_item/OI)
	var/singleton/origin_item/culture/old_culture = culture
	if(!istype(OI))
		crash_with("Invalid culture supplied: [OI]!")
	culture = OI
	if(old_culture)
		old_culture.on_remove(src)
	OI.on_apply(src)

/mob/living/carbon/human/proc/set_origin(var/singleton/origin_item/OI)
	var/singleton/origin_item/origin/old_origin = origin
	if(!istype(OI))
		crash_with("Invalid origin supplied: [OI]!")
	origin = OI
	if(old_origin)
		old_origin.on_remove(src)
	OI.on_apply(src)

/singleton/origin_item/culture/proc/get_custom_time()
	return FALSE
