/**
 * Viewer-specific facial recognition. Subtypes override recognizes_face() to
 * supply new policies without duplicating the name, message, or HUD handling.
 * Only humanoids are affected; voices and written names are deliberately separate.
 */
/datum/component/face_blindness
	var/mob/living/carbon/human/owner
	/// Client currently receiving our name overrides, retained for logout cleanup.
	var/client/viewing_client
	/// Human -> client-only appearance. These never change the human's shared name.
	var/list/name_images = list()

/datum/component/face_blindness/Initialize()
	if(!ishuman(parent))
		return COMPONENT_INCOMPATIBLE
	owner = parent

/datum/component/face_blindness/RegisterWithParent()
	RegisterSignal(owner, COMSIG_MOB_AFTER_LOGIN, PROC_REF(on_login))
	RegisterSignal(owner, COMSIG_MOB_LOGOUT, PROC_REF(on_logout))
	RegisterSignal(SSdcs, COMSIG_GLOB_ATOM_AFTER_POST_INIT, PROC_REF(on_atom_created))
	START_PROCESSING(SSprocessing, src)
	process()

/datum/component/face_blindness/UnregisterFromParent()
	UnregisterSignal(owner, list(COMSIG_MOB_AFTER_LOGIN, COMSIG_MOB_LOGOUT))
	UnregisterSignal(SSdcs, COMSIG_GLOB_ATOM_AFTER_POST_INIT)

/datum/component/face_blindness/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	clear_images()
	. = ..()
	owner = null
	return .

/// A policy only: self-recognition and HUD compensation are handled by get_identified_name().
/datum/component/face_blindness/proc/recognizes_face(mob/living/carbon/human/person)
	return recognizes_species_group(person.species?.get_face_recognition_group())

/// Shared species-group policy for recognition variants.
/datum/component/face_blindness/proc/recognizes_species_group(species_group)
	return FALSE

/datum/component/face_blindness/other_species/recognizes_species_group(species_group)
	var/own_group = owner.species?.get_face_recognition_group()
	// An unset category must not make unrelated, uncategorized species equivalent.
	return own_group && species_group && own_group == species_group

/datum/component/face_blindness/proc/has_identification_hud(hud_type = null)
	if((!hud_type || hud_type == SEC_HUDTYPE) && hasHUD(owner, SEC_HUDTYPE))
		return TRUE
	if((!hud_type || hud_type == MED_HUDTYPE) && hasHUD(owner, MED_HUDTYPE))
		return TRUE
	// RIG optical modules supply glasses through process_rig(), rather than
	// through the glasses slot inspected by hasHUD(). Require the deployed optics.
	var/obj/item/rig/rig = owner.back
	if(!istype(rig) || rig.offline || (rig.helmet && rig.helmet != owner.head))
		return FALSE
	var/obj/item/rig_module/vision/visor = rig.visor
	var/obj/item/clothing/glasses/optics = visor?.vision_mode?.glasses
	if(!visor?.active || !optics?.active)
		return FALSE
	return ((!hud_type || hud_type == SEC_HUDTYPE) && optics.is_sec_hud()) || ((!hud_type || hud_type == MED_HUDTYPE) && optics.is_med_hud())

/// Only public records available to an active, NTNet-connected HUD may supply an identity.
/// Return the record's name rather than revealing a disguised wearer's real name.
/datum/component/face_blindness/proc/get_hud_record_name(record_name)
	if(!length(record_name) || !has_identification_hud())
		return null
	// HUDs use ordinary wireless coverage at the wearer's location, including
	// relay/core outages and NTNet's normal always-available network levels.
	if(!(GLOB.ntnet_global?.get_signal_for_endpoint(owner) > 0))
		return null
	var/datum/record/general/record = SSrecords.find_record("name", record_name)
	if(!istype(record))
		return null
	if(istype(record.security) && has_identification_hud(SEC_HUDTYPE))
		return record.name
	if(istype(record.medical) && has_identification_hud(MED_HUDTYPE))
		return record.name
	return null

/// Null means that neither facial recognition nor a HUD record identifies this person.
/datum/component/face_blindness/proc/get_identified_name(mob/living/carbon/human/person)
	if(person == owner || recognizes_face(person))
		return person.name
	return get_hud_record_name(person.get_id_name("") || person.get_visible_name())

/datum/component/face_blindness/proc/on_login()
	SIGNAL_HANDLER
	process()

/datum/component/face_blindness/proc/on_logout()
	SIGNAL_HANDLER
	clear_images()

/datum/component/face_blindness/proc/on_atom_created(datum/source, atom/created)
	SIGNAL_HANDLER
	if(viewing_client && ishuman(created))
		update_person(created)

/datum/component/face_blindness/process(seconds_per_tick)
	if(viewing_client != owner.client)
		clear_images()
		viewing_client = owner.client
	if(!viewing_client)
		return
	// Track all humans, so entering view does not briefly reveal someone's name.
	// The periodic pass also catches HUD toggles, species changes, and direct
	// appearance edits which do not go through the normal overlay update path.
	for(var/mob/living/carbon/human/person as anything in GLOB.human_mob_list)
		update_person(person)

/datum/component/face_blindness/proc/update_person(mob/living/carbon/human/person)
	var/image/face_blindness/name_image = name_images[person]
	if(QDELETED(person))
		if(name_image)
			remove_person(person)
		return
	var/identified_name = get_identified_name(person) || "Unknown"
	if(identified_name == person.name)
		if(name_image)
			remove_person(person)
		return
	if(!name_image)
		name_image = new /image/face_blindness
		name_image.loc = person
		name_images[person] = name_image
		RegisterSignal(person, COMSIG_QDELETING, PROC_REF(on_person_deleted))
		RegisterSignal(person, COMSIG_ATOM_OVERLAYS_UPDATED, PROC_REF(on_person_updated))
		RegisterSignal(person, COMSIG_HUMAN_IDENTITY_UPDATED, PROC_REF(on_person_updated))
		RegisterSignal(person, COMSIG_ATOM_DIR_CHANGE, PROC_REF(on_person_turned))
	viewing_client.images |= name_image
	if(name_image.source_appearance == person.appearance && name_image.name == identified_name)
		return
	name_image.source_appearance = person.appearance
	// Copy the actual sprite, including clothing, damage, and invisibility.
	// Let the override inherit the live color, alpha, and transform rather than
	// applying those effects twice or freezing animations of those properties.
	name_image.appearance = person.appearance
	name_image.color = null
	name_image.alpha = 255
	name_image.transform = null
	name_image.appearance_flags &= ~(RESET_COLOR | RESET_ALPHA | RESET_TRANSFORM)
	name_image.name = identified_name
	name_image.override = TRUE

/datum/component/face_blindness/proc/on_person_updated(mob/living/carbon/human/person)
	SIGNAL_HANDLER
	if(viewing_client)
		update_person(person)

/datum/component/face_blindness/proc/on_person_turned(mob/living/carbon/human/person, old_dir, new_dir)
	SIGNAL_HANDLER
	var/image/name_image = name_images[person]
	if(name_image)
		name_image.dir = new_dir

/datum/component/face_blindness/proc/on_person_deleted(mob/living/carbon/human/person)
	SIGNAL_HANDLER
	remove_person(person)

/datum/component/face_blindness/proc/remove_person(mob/living/carbon/human/person)
	var/image/name_image = name_images[person]
	if(viewing_client)
		viewing_client.images -= name_image
	name_images -= person
	UnregisterSignal(person, list(COMSIG_QDELETING, COMSIG_ATOM_OVERLAYS_UPDATED, COMSIG_HUMAN_IDENTITY_UPDATED, COMSIG_ATOM_DIR_CHANGE))
	qdel(name_image)

/datum/component/face_blindness/proc/clear_images()
	for(var/mob/living/carbon/human/person as anything in name_images.Copy())
		remove_person(person)
	viewing_client = null

/**
 * Legacy visible messages have already interpolated their actors' names. Replace
 * those display names only in visual text, never in HTML attributes, speech,
 * radio, records, or ID cards. Match all names in one pass so replacements cannot
 * rewrite one another, and prefer longer names when one is a prefix of another.
 */
/datum/component/face_blindness/proc/obscure_message(message)
	if(!istext(message))
		return message
	var/list/replacements = list()
	var/list/display_names = list()
	var/has_obscured_name = FALSE
	for(var/mob/living/carbon/human/human as anything in GLOB.human_mob_list)
		var/person_name = human.name
		if(!length(person_name))
			continue
		var/encoded_name = html_encode(person_name)
		// Avoid record lookups for the many people absent from this message.
		if(!findtextEx(message, person_name) && !findtextEx(message, encoded_name))
			continue
		var/identified_name = get_identified_name(human)
		var/replacement_name = identified_name || "Unknown"
		for(var/display_name in list(person_name, encoded_name))
			if(!findtextEx(message, display_name))
				continue
			// If two people share a name, do not erase the viewer's own name or
			// the name of someone whose face they can recognize.
			if(!(display_name in replacements))
				var/insert_at = 1
				while(insert_at <= length(display_names) && length(display_names[insert_at]) >= length(display_name))
					insert_at++
				display_names.Insert(insert_at, display_name)
				replacements[display_name] = display_name == person_name ? replacement_name : html_encode(replacement_name)
			else if(identified_name == person_name)
				replacements[display_name] = display_name
			if(identified_name != person_name)
				has_obscured_name = TRUE
	if(!has_obscured_name)
		return message
	var/list/patterns = list()
	for(var/display_name in display_names)
		patterns += REGEX_QUOTE(display_name)
	var/regex/name_pattern = regex(@{"(<[^>]*>)|(?<!\w)("} + jointext(patterns, "|") + @{")(?!\w)"}, "g")
	var/list/result = list()
	var/position = 1
	while(name_pattern.Find(message, position))
		result += copytext(message, position, name_pattern.index)
		result += name_pattern.group[1] || replacements[name_pattern.group[2]]
		position = name_pattern.index + length(name_pattern.match)
	result += copytext(message, position)
	return result.Join()

/// Distinguishes identity-only overrides from disguises which hide turf-list entries.
/image/face_blindness
	var/source_appearance

/// A viewer-aware name for visual interfaces. Written identities use their own paths.
/atom/proc/get_name_for(mob/viewer, include_id = FALSE)
	return name

/mob/living/carbon/human/get_name_for(mob/viewer, include_id = FALSE)
	var/datum/component/face_blindness/recognition = viewer?.GetComponent(/datum/component/face_blindness)
	if(!recognition)
		return name
	var/identified_name = recognition.get_identified_name(src)
	if(identified_name)
		return identified_name
	var/id_name = include_id ? get_id_name("") : null
	return id_name ? "Unknown (as [id_name])" : "Unknown"

/// Apply facial recognition only after a message's perceived sense is known.
/mob/proc/obscure_visible_message(message)
	var/datum/component/face_blindness/recognition = GetComponent(/datum/component/face_blindness)
	return recognition ? recognition.obscure_message(message) : message
