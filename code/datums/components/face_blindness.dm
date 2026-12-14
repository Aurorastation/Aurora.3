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

/// A policy only: self-recognition and HUD compensation are handled by can_recognize().
/datum/component/face_blindness/proc/recognizes_face(mob/living/carbon/human/person)
	return recognizes_species_group(person.species?.get_face_recognition_group())

/// Also used for photographed faces, whose species is recorded at capture time.
/datum/component/face_blindness/proc/recognizes_species_group(species_group)
	return FALSE

/datum/component/face_blindness/other_species/recognizes_species_group(species_group)
	var/own_group = owner.species?.get_face_recognition_group()
	// An unset category must not make unrelated, uncategorized species equivalent.
	return own_group && species_group && own_group == species_group

/datum/component/face_blindness/proc/has_identification_hud()
	if(hasHUD(owner, SEC_HUDTYPE) || hasHUD(owner, MED_HUDTYPE))
		return TRUE
	// RIG optical modules supply glasses through process_rig(), rather than
	// through the glasses slot inspected by hasHUD(). Require the deployed optics.
	var/obj/item/rig/rig = owner.back
	if(!istype(rig) || rig.offline || (rig.helmet && rig.helmet != owner.head))
		return FALSE
	var/obj/item/rig_module/vision/visor = rig.visor
	var/obj/item/clothing/glasses/optics = visor?.vision_mode?.glasses
	return visor?.active && optics?.active && (optics.is_sec_hud() || optics.is_med_hud())

/datum/component/face_blindness/proc/can_recognize(mob/living/carbon/human/person)
	return person == owner || has_identification_hud() || recognizes_face(person)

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
	if(has_identification_hud())
		clear_images()
		return
	// Track all humans, so entering view does not briefly reveal someone's name.
	// The periodic pass also catches HUD toggles, species changes, and direct
	// appearance edits which do not go through the normal overlay update path.
	for(var/mob/living/carbon/human/person as anything in GLOB.human_mob_list)
		update_person(person)

/datum/component/face_blindness/proc/update_person(mob/living/carbon/human/person)
	var/image/face_blindness/name_image = name_images[person]
	if(QDELETED(person) || person == owner || recognizes_face(person))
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
	if(name_image.source_appearance == person.appearance)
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
	name_image.name = "Unknown"
	name_image.override = TRUE

/datum/component/face_blindness/proc/on_person_updated(mob/living/carbon/human/person)
	SIGNAL_HANDLER
	if(viewing_client && !has_identification_hud())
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
/datum/component/face_blindness/proc/obscure_message(message, list/face_identities = null)
	if(!istext(message) || has_identification_hud())
		return message
	var/list/replacements = list()
	var/list/display_names = list()
	var/has_obscured_name = FALSE
	var/list/people = isnull(face_identities) ? GLOB.human_mob_list : face_identities
	for(var/person as anything in people)
		var/person_name
		var/recognized
		if(istype(person, /datum/photographed_face))
			var/datum/photographed_face/face = person
			person_name = face.visible_name
			recognized = face.subject?.resolve() == owner || recognizes_species_group(face.species_group)
		else if(ishuman(person))
			var/mob/living/carbon/human/human = person
			person_name = human.name
			recognized = human == owner || recognizes_face(human)
		if(!length(person_name))
			continue
		for(var/display_name in list(person_name, html_encode(person_name)))
			if(!findtextEx(message, display_name))
				continue
			// If two people share a name, do not erase the viewer's own name or
			// the name of someone whose face they can recognize.
			if(!(display_name in replacements))
				var/insert_at = 1
				while(insert_at <= length(display_names) && length(display_names[insert_at]) >= length(display_name))
					insert_at++
				display_names.Insert(insert_at, display_name)
				replacements[display_name] = recognized ? display_name : "Unknown"
			else if(recognized)
				replacements[display_name] = display_name
			if(!recognized)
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
	if(!recognition || recognition.can_recognize(src))
		return name
	var/id_name = include_id ? get_id_name("") : null
	return id_name ? "Unknown (as [id_name])" : "Unknown"

/// Apply facial recognition only after a message's perceived sense is known.
/mob/proc/obscure_visible_message(message, list/face_identities = null)
	var/datum/component/face_blindness/recognition = GetComponent(/datum/component/face_blindness)
	return recognition ? recognition.obscure_message(message, face_identities) : message
