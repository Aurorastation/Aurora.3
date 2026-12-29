/singleton/origin_item
	var/name = "generic origin item"
	var/desc = DESC_PARENT
	/// Big red text. Should only be used if not following it would incur a bwoink.
	var/important_information
	/// Quirk type paths available for zero points and slots, but still optional.
	var/list/free_quirks = list()
	/// Quirk type paths always granted by this origin or culture, at no cost.
	var/list/mandatory_quirks = list()
	/// Format for the following list: "Characters from this origin: [list entry], [list entry]."
	/// One list item per effect not already represented by a quirk.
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

/// Builds character setup text from the lore description, remaining origin effects, and current quirk grants.
/singleton/origin_item/proc/get_description(for_confirmation = FALSE)
	. = desc
	if(length(origin_traits_descriptions))
		var/background_kind = istype(src, /singleton/origin_item/culture) ? "culture" : "origin"
		. += " Characters from this [background_kind] [english_list(origin_traits_descriptions)]."

	// The confirmation alert displays plain text, while the character sheet renders HTML.
	var/quirk_prefix = for_confirmation ? "\n\n" : " <div class='preference-form__quirks'>"
	var/quirk_suffix = for_confirmation ? "" : "</div>"
	var/list/mandatory_names = list()
	for(var/quirk_type in mandatory_quirks)
		var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
		mandatory_names += html_encode(quirk.name)
	if(length(mandatory_names))
		. += "[quirk_prefix]Mandatory quirks (automatically applied at no cost): [english_list(mandatory_names)].[quirk_suffix]"

	var/list/free_names = list()
	for(var/quirk_type in free_quirks - mandatory_quirks)
		var/singleton/quirk/quirk = GET_SINGLETON(quirk_type)
		free_names += html_encode(quirk.name)
	if(length(free_names))
		. += "[quirk_prefix]Optional quirks available to select for free (no points or slots): [english_list(free_names)].[quirk_suffix]"

	if(for_confirmation)
		if(important_information)
			. += "\n\nImportant: [important_information]"
		. = html_decode(strip_html_properly(replacetext(., "</p><p>", "\n\n")))

/singleton/origin_item/proc/on_apply(var/mob/living/carbon/human/H)
	for(var/quirk_type in mandatory_quirks)
		H.add_background_quirk(quirk_type, REF(src))

/singleton/origin_item/proc/on_remove(var/mob/living/carbon/human/H)
	for(var/quirk_type in mandatory_quirks)
		H.remove_background_quirk(quirk_type, REF(src))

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
