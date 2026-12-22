/*
	Datum-based species. Should make for much cleaner and easier to maintain race code.
*/

/datum/species

	// Descriptors and strings.
	/// Species name.
	var/name
	/// Pluralized name (since "[name]s" is not always valid).
	var/name_plural
	/// If TRUE, the species' name won't be visible on examine.
	var/hide_name = FALSE
	/// Shortened form of the name, for code use. Must be exactly 3 letter long, and all lowercase.
	var/short_name
	/// A name for this overarching species, ie 'Human', 'Skrell', 'IPC'. only used in character creation.
	var/category_name
	/// A brief lore summary for use in the chargen screen.
	var/blurb = "A completely nondescript species."
	/// Average height of the species
	var/species_height = HEIGHT_NOT_USED
	var/height_min = 120
	var/height_max = 350
	var/bodytype
	var/age_min = 18
	var/age_max = 85
	var/economic_modifier = 0
	var/list/default_genders = list(MALE, FEMALE)
	var/list/selectable_pronouns = list(MALE, FEMALE, PLURAL)

	// Icon/appearance vars.
	/// Used to blend parts and icons onto this, to avoid clipping issues.
	var/canvas_icon = 'icons/mob/base_32.dmi'
	/// Normal icon set.
	var/icobase = 'icons/mob/human_races/human/r_human.dmi'
	/// Mutated icon set.
	var/deform = 'icons/mob/human_races/human/r_def_human.dmi'
	var/skeleton_icon = 'icons/mob/human_races/r_skeleton.dmi'
	var/preview_icon = 'icons/mob/human_races/human/human_preview.dmi'
	var/bandages_icon

	// Damage overlay and masks.
	var/damage_overlays = 'icons/mob/human_races/masks/dam_human.dmi'
	var/damage_mask = 'icons/mob/human_races/masks/dam_mask_human.dmi'
	var/blood_mask = 'icons/mob/human_races/masks/blood_human.dmi'
	var/onfire_overlay = 'icons/mob/burning/burning_generic.dmi'

	/// If set, draws this from icobase when mob is prone.
	var/prone_icon
	var/icon_x_offset = 0
	var/icon_y_offset = 0
	var/typing_indicator_x_offset = 0
	var/typing_indicator_y_offset = 0

	/// Horizontal offset in pixel used as a baseline for the runechat images (chat text above the mob when it talks)
	var/floating_chat_x_offset = null

	/// Vertical offset in pixel used as a baseline for the runechat images (chat text above the mob when it talks)
	var/floating_chat_y_offset = 8

	// Special consideration should be made when adding new emote types to different species, as they'll be able to initiate it, but
	// their target might not be able to reciprocate the emote in any way
	/// An associated list of list, where a list of body parts are the key for a specific emote (ex: list(BP_L_ARM, BP_R_ARM) = /singleton/overhead_emote/highfive)
	var/list/overhead_emote_types = list(
		list(BP_L_ARM, BP_R_ARM) = /singleton/overhead_emote/highfive,
		list(BP_L_HAND, BP_R_HAND) = /singleton/overhead_emote/fistbump
	)

	/// Icon for eyes.
	var/eyes = "eyes_s"
	/// DMI file for eyes, mostly for none 32x32 species.
	var/eyes_icons = 'icons/mob/human_face/eyes.dmi'
	/// Eyes will overlay over darkness (glow)
	var/has_floating_eyes
	/// The icon blending mode to use for eyes.
	var/eyes_icon_blend = ICON_ADD
	var/blood_type = "blood"
	/// Red.
	var/blood_color = COLOR_HUMAN_BLOOD
	/// Pink.
	var/flesh_color = "#FFC896"
	/// The color of the species' name in the examine text. Defaults to flesh_color if unset.
	var/examine_color
	/// Used by changelings. Should also be used for icon previes..
	var/base_color
	/// Name of tail state in species effects icon file.
	var/tail
	/// If set, the icon to obtain tail animation states from.
	var/tail_animation
	var/tail_hair
	var/list/selectable_tails
	/// Used for mob icon cache string.
	var/race_key = 0
	/// Used for mob icon generation for non-32x32 species.
	var/icon/icon_template
	var/mob_size	= MOB_MEDIUM
	/// The weight of the mob. Affects if the mob can be easily lifted or not. Separate from size, as some mobs may be big but not particularly heavy.
	var/mob_weight = MOB_WEIGHT_MEDIUM
	/// The strength of the mob. A bonus to the checks on lifting/throwing other mobs.
	var/mob_strength = MOB_STRENGTH_NORMAL
	var/show_ssd = "in a deep slumber"
	var/short_sighted
	var/bald = 0

	// Light
	var/light_range = null
	var/light_power = null
	var/light_color = null

	// Language/culture vars.
	/// Default language is used when 'say' is used without modifiers.
	var/default_language = "Ceti Basic"
	/// Default racial language, if any.
	var/language = "Ceti Basic"
	/// The names of secondary languages that are available to this species.
	var/list/secondary_langs = list()
	/// A list of sounds to potentially play when speaking.
	var/list/speech_sounds
	/// The likelihood of a speech sound playing.
	var/list/speech_chance
	/// How many secondary languages are available to select at character creation
	var/num_alternate_languages = 0
	/// The language to use when determining names for this species, or null to use the first name/last name generator
	var/name_language = "Ceti Basic"

	// Combat vars.
	/// Point at which the mob will enter crit.
	var/total_health = 200
	/// Ratio at which the mob will stop autohealing a wound. For brute damage.
	var/autoheal_brute_ratio = 0.5
	/// Ratio at which the mob will stop autohealing a wound. For burn damage.
	var/autoheal_burn_ratio = 0.5
	/// Possible unarmed attacks that the mob will use in combat,
	var/list/unarmed_types = list(
		/datum/unarmed_attack,
		/datum/unarmed_attack/bite
	)
	/// For empty hand harm-intent attack
	var/list/unarmed_attacks = null
	var/standing_jump_range = 2
	var/list/maneuvers = list(
		/singleton/maneuver/leap,
		/singleton/maneuver/kick
	)

	/// Pain multiplier
	var/pain_mod =      1
	/// Physical damage multiplier.
	var/brute_mod =     1
	/// Burn damage multiplier.
	var/burn_mod =      1
	/// Oxyloss modifier
	var/oxy_mod =       1
	/// Toxloss modifier
	var/toxins_mod =    1
	/// Radiation modifier
	var/radiation_mod = 1
	/// Stun from blindness modifier.
	var/flash_mod =     1
	/// Fall damage modifier, further modified by brute damage modifier
	var/fall_mod =      1
	/// How easily this species is grabbed. Multiplied against grab upgrade cooldown.
	var/grab_mod =      1
	/// Reagent metabolism modifier
	var/metabolism_mod = 1
	/// How fast this species bleeds.
	var/bleed_mod = 1
	/// Blood volume.
	var/blood_volume = DEFAULT_BLOOD_AMOUNT
	/// Multiplicative time modifier on syringe injections
	var/injection_mod = 1

	/// Same flags as glasses.
	var/vision_flags = DEFAULT_SIGHT
	/// If set, this species has this level of inherent eye protection.
	var/inherent_eye_protection
	/// If TRUE, this species' eyes are not damaged by phoron.
	var/eyes_are_impermeable = FALSE
	/// Used in resist.dm to check if they can break hand/leg cuffs
	var/break_cuffs = FALSE
	/// If true, the species always succeeds at climbing.
	var/natural_climbing = FALSE
	/// The coefficient to the climbing speed of the individual = 60 SECONDS * climb_coeff
	var/climb_coeff = 1.25

	/// The species' default grab type.
	var/grab_type = /singleton/grab/normal/passive

	// Death vars.
	var/respawn_type = CREW
	var/meat_type = /obj/item/reagent_containers/food/snacks/meat/human
	var/gibber_type = /obj/effect/gibspawner/human
	var/single_gib_type = /obj/effect/decal/cleanable/blood/gibs
	var/remains_type = /obj/effect/decal/remains/xeno
	var/dust_remains_type =  /obj/effect/decal/remains/xeno/burned
	var/gibbed_anim = "gibbed-h"
	var/death_sound
	var/death_message = "falls limp and stops moving..."
	var/death_message_range = 2
	var/knockout_message = "has been knocked unconscious!"
	var/halloss_message = "slumps to the ground, too weak to continue fighting."
	var/halloss_message_self = "You're in too much pain to keep going..."
	/// Passive message displayed to user when injured
	var/list/pain_messages = list("It hurts so much", "You really need some painkillers", "Dear god, the pain")
	var/list/pain_item_drop_cry = list("screams in pain and ", "lets out a sharp cry and ", "cries out and ")

	// External Organ Pain Damage
	var/organ_low_pain_message = "<b>Your %PARTNAME% hurts.</b>"
	var/organ_med_pain_message = "<b><font size=4>Your %PARTNAME% hurts badly!</font></b>"
	var/organ_high_pain_message = "<b><font size=5>Your %PARTNAME% is screaming out in pain!</font></b>"

	var/organ_low_burn_message = SPAN_DANGER("Your %PARTNAME% burns.")
	var/organ_med_burn_message = SPAN_DANGER("<font size=4>Your %PARTNAME% burns horribly!</font>")
	var/organ_high_burn_message = SPAN_DANGER("<font size=5>Your %PARTNAME% feels like it's on fire!</font>")

	var/list/stutter_verbs = list("stammers", "stutters")

	// Environment tolerance/life processes vars.
	/// Used for metabolizing reagents.
	var/reagent_tag
	/// Minimum partial pressure safe for breathing, kPa
	var/breath_pressure = 16
	/// Non-oxygen gas breathed, if any
	var/breath_type = GAS_OXYGEN
	/// Poisonous air
	var/poison_type = GAS_PHORON
	/// Exhaled gas type.
	var/exhale_type = GAS_CO2
	/// The fraction of air used, relative to the default carbon breath volume (1/2 L)
	var/breath_vol_mul = 1
	/// The efficiency of breathing, relative to the default carbon breath efficiency (1/6)
	var/breath_eff_mul = 1
	/// Cold damage level 1 below this point
	var/cold_level_1 = 260
	/// Cold damage level 2 below this point
	var/cold_level_2 = 200
	/// Cold damage level 3 below this point
	var/cold_level_3 = 120
	/// Heat damage level 1 above this point
	var/heat_level_1 = 360
	/// Heat damage level 2 above this point
	var/heat_level_2 = 400
	/// Heat damage level 3 above this point
	var/heat_level_3 = 1000
	/// Species will gain this much temperature (in degrees kelvin per second)
	var/passive_temp_gain = 0
	/// Dangerously high pressure
	var/hazard_high_pressure = HAZARD_HIGH_PRESSURE
	/// High pressure warning
	var/warning_high_pressure = WARNING_HIGH_PRESSURE
	/// Low pressure warning
	var/warning_low_pressure = WARNING_LOW_PRESSURE
	/// Dangerously low pressure
	var/hazard_low_pressure = HAZARD_LOW_PRESSURE
	/// If set, mob will be damaged in light over this value and heal in light below its negative
	var/light_dam
	/// If set, this mob will have a breathing sound
	var/breathing_sound = 'sound/voice/monkey.ogg'

	/// Non-IS_SYNTHETIC species will try to stabilize at this temperature. (also affects temperature processing)
	var/body_temperature = 310.15 //37°C
	/// When body temperature reaches or passes this threshold, species is considered too hot
	var/heat_discomfort_level = 315 //41°C
	/// When body temperature reaches or passes this threshold, species is considered too cold
	var/cold_discomfort_level = 285 //11°C
	/// Aesthetic messages about feeling warm.
	var/list/heat_discomfort_strings = list(
		"You feel sweat drip down your neck.",
		"You feel uncomfortably warm.",
		"Your skin prickles in the heat."
		)
	/// Aesthetic messages about feeling chilly.
	var/list/cold_discomfort_strings = list(
		"You feel chilly.",
		"You shiver suddenly.",
		"Your chilly flesh stands out in goosebumps."
		)

	// Order matters, higher pain level should be higher up
	var/list/pain_emotes_with_pain_level = list(
		list(/singleton/emote/audible/scream, /singleton/emote/audible/whimper, /singleton/emote/audible/moan, /singleton/emote/audible/cry) = 70,
		list(/singleton/emote/audible/grunt, /singleton/emote/audible/groan, /singleton/emote/audible/moan) = 40,
		list(/singleton/emote/audible/grunt, /singleton/emote/audible/groan) = 10,
	)

	// HUD data vars.
	var/datum/hud_data/hud
	var/hud_type
	var/health_hud_intensity = 1
	/// Set this to specify where exactly the healths HUD element appears
	var/healths_x
	/// Set this to tweak where the overlays on top of the healths HUD element goes
	var/healths_overlay_x = 0

	var/list/equip_overlays
	var/list/equip_adjust

	// Body/form vars.
	/// Species-specific verbs.
	var/list/inherent_verbs
	/// Species-specific spells.
	var/list/inherent_spells
	/// Can use small items.
	var/has_fine_manipulation = 1
	/// The lower, the thicker the skin and better the insulation.
	var/siemens_coefficient = 1
	/// Various specific features.
	var/flags = 0
	/// Appearance/display related features.
	var/appearance_flags = 0
	/// Flags that specify who can spawn as this species
	var/spawn_flags = 0
	/// Passive movement speed malus (or boost, if negative)
	var/slowdown = 0
	/// Lesser form, if any (ie. monkey for humans)
	var/primitive_form
	/// Greater form, if any, ie. human for monkeys.
	var/greater_form
	var/holder_type
	/// Relative rarity/collector value for this species.
	var/rarity_value = 1
	/// How well the mob resists alcohol, lower values get drunk faster, higher values need to drink more
	var/ethanol_resistance = 1
	/// How sensitive the species is to minute tastes. Higher values means less sensitive. Lower values means more sensitive.
	var/taste_sensitivity = TASTE_NORMAL

	/// The maximum stamina this species has. Determines how long it can sprint
	var/stamina	=	100
	/// Flat amount of stamina species recovers per proc
	var/stamina_recovery = 3
	/// The percentage of bonus speed you get when sprinting. 0.4 = 40%
	var/sprint_speed_factor = 0.7
	/// Multiplier on stamina cost for sprinting
	var/sprint_cost_factor = 0.9
	/// When stamina runs out, the mob takes oxyloss up til this value. Then collapses and drops to walk
	var/exhaust_threshold = 50

	// Pulse modifiers
	var/low_pulse = 40
	var/norm_pulse = 60
	var/fast_pulse = 90
	var/v_fast_pulse = 120
	var/max_pulse = 160

	// Blood pressure modifiers
	var/bp_base_systolic = 120
	var/bp_base_disatolic = 80

	// Hearing sensitivity
	var/hearing_sensitivity = HEARING_NORMAL

	// Eating & nutrition related stuff
	/// Can eat some mobs. Values can be GLUT_TINY, GLUT_SMALLER, GLUT_ANYTHING, GLUT_ITEM_TINY, GLUT_ITEM_NORMAL, GLUT_ITEM_ANYTHING, GLUT_PROJECTILE_VOMIT
	var/gluttonous = 0
	/// How much stuff they can stick in their stomach
	var/stomach_capacity = 5
	var/allowed_eat_types = TYPE_ORGANIC
	/// Multiplier on maximum nutrition
	var/max_nutrition_factor = 1
	/// Multiplier on passive nutrition losses
	var/nutrition_loss_factor = 1

	/// Multiplier on maximum thirst
	var/max_hydration_factor = 1
	/// Multiplier on passive thirst losses
	var/hydration_loss_factor = 1

	/// Determines the organs that the species spawns with and which required-organ checks are conducted.
	var/list/has_organ = list(
		BP_BRAIN =    /obj/item/organ/internal/brain,
		BP_EYES =     /obj/item/organ/internal/eyes,
		BP_HEART =    /obj/item/organ/internal/heart,
		BP_LUNGS =    /obj/item/organ/internal/lungs,
		BP_LIVER =    /obj/item/organ/internal/liver,
		BP_KIDNEYS =  /obj/item/organ/internal/kidneys,
		BP_STOMACH =  /obj/item/organ/internal/stomach,
		BP_APPENDIX = /obj/item/organ/internal/appendix
		)
	/// If set, this organ is required for vision. Defaults to BP_EYES if the species has them.
	var/vision_organ
	/// If set, this organ is required to breathe. Defaults to BP_LUNGS if the species has them.
	var/breathing_organ

	/// Mapping of limbs/external organs to their actual path.
	var/list/has_limbs = list(
		BP_CHEST =  list("path" = /obj/item/organ/external/chest),
		BP_GROIN =  list("path" = /obj/item/organ/external/groin),
		BP_HEAD =   list("path" = /obj/item/organ/external/head),
		BP_L_ARM =  list("path" = /obj/item/organ/external/arm),
		BP_R_ARM =  list("path" = /obj/item/organ/external/arm/right),
		BP_L_LEG =  list("path" = /obj/item/organ/external/leg),
		BP_R_LEG =  list("path" = /obj/item/organ/external/leg/right),
		BP_L_HAND = list("path" = /obj/item/organ/external/hand),
		BP_R_HAND = list("path" = /obj/item/organ/external/hand/right),
		BP_L_FOOT = list("path" = /obj/item/organ/external/foot),
		BP_R_FOOT = list("path" = /obj/item/organ/external/foot/right)
		)

	var/natural_armor_type = /datum/component/armor/natural
	/// An associative list of target zones (ex. BP_CHEST, BP_MOUTH) mapped to all possible keys associated. Used for non-standard organs like extra arms.
	var/list/limb_mapping = list(
		BP_L_ARM = list(BP_L_ARM),
		BP_R_ARM = list(BP_R_ARM),
		BP_L_HAND = list(BP_L_HAND),
		BP_R_HAND = list(BP_R_HAND),
	)

	var/list/reverse_limb_mapping
	/// Carry-only grippers: pocket-sized items, no tools, attacks, or supporting grips.
	var/list/restricted_grasp_slots
	/// Explicit swap pairs of slot IDs. The first pair is primary and is the fallback for unpaired grips.
	var/list/held_item_slot_pairs = list(list(BP_L_HAND, BP_R_HAND))
	/// The tail grip is supported by the existing lower-body organ.
	var/has_tail_grip = FALSE

	var/list/natural_armor

	// Bump vars
	/// What are we considered to be when bumped?
	var/bump_flag = HUMAN
	/// What can we push?
	var/push_flags = ~HEAVY
	/// What can we swap place with?
	var/swap_flags = ~HEAVY

	var/pass_flags = 0

	/// What marks are left when walking
	var/obj/effect/decal/cleanable/blood/tracks/move_trail = /obj/effect/decal/cleanable/blood/tracks/footprints/barefoot

	var/default_h_style = "Bald"
	var/default_f_style = "Shaved"
	var/default_g_style = "None"

	var/list/possible_cultures = list(
		/singleton/origin_item/culture/unknown
	)

	/// What zombie species they become
	var/zombie_type
	/// Default, can be used for species specific falling sounds
	var/bodyfall_sound = SFX_BODYFALL
	/// Same as above but for footsteps without shoes
	var/footsound = SFX_FOOTSTEP_BLANK
	/// Sets the base "tint" of the species' sprite, which is then adjusted by the skin tone
	var/list/character_color_presets

	/// The lower bound for the skin tone value, the lower, the "lighter" they'll appear
	var/lower_skin_tone_bound = 30

	/// The upper bound for the skin tone value, the higher, the "darker" they'll appear
	var/upper_skin_tone_bound = 220

	/// What internal organs can be changed in character setup
	var/list/alterable_internal_organs = list(BP_HEART, BP_EYES, BP_LUNGS, BP_LIVER, BP_BRAIN, BP_KIDNEYS, BP_STOMACH, BP_APPENDIX)
	var/list/possible_external_organs_modifications = list("Normal","Amputated","Prosthesis")
	/// These are the prefixes of the icon states in talk.dmi.
	var/list/possible_speech_bubble_types = list("default")

	var/use_alt_hair_layer = FALSE

	/// Species psionics. FALSE for no psionics. Otherwise, set to the PSI_RANK define you want.
	var/has_psionics = FALSE
	/// Number of psi points in character creation.
	var/character_creation_psi_points = 0
	/// Is this species psionically deaf?
	var/psi_deaf = FALSE
	/// Which species-unique robolimb types can this species take?
	var/list/valid_prosthetics

	/// Modifiers for the available skill points for this species. Assoc list of SKILL_CATEGORY to number.
	var/list/skill_points_modifiers = list(
		SKILL_CATEGORY_EVERYDAY = 1,
		SKILL_CATEGORY_OCCUPATIONAL = 1,
		SKILL_CATEGORY_COMBAT = 1
	)

	//Sleeping stuff
	/// Does this species sleep standing up?
	var/sleeps_upright = FALSE
	/// Whether this species snores or not.
	var/snores = TRUE
	/// The key of the emote to play when this species is sleeping, if it snores.
	var/snore_key = "snore"
	/// Whether this species can choose to sleep indefinitely
	var/indefinite_sleep = FALSE
	/// The default lighting alpha of this species. Override to set innate NVGs.
	var/default_lighting_alpha = LIGHTING_PLANE_ALPHA_VISIBLE

	/// Controls whether this species spawns with a Morale Component.
	var/has_morale = TRUE

	/// A list of species components that should only EVER apply to this species. This is because some components must be removed if the species changes (imagine changing from IPC to human as a merc).
	var/list/species_components

	var/list/default_emotes = list()

	// Vars used for Autohiss
	var/has_autohiss = FALSE
	var/list/autohiss_basic_map = null
	var/list/autohiss_extra_map = null
	var/list/autohiss_exempt = null
	var/list/autohiss_basic_extend = null
	var/list/autohiss_extra_extend = null
	var/autohiss_extender = "..."
	var/ignore_subsequent = FALSE

	/**
	 * The "Mass Modifier" used to set the starting mass of a player character for a given species.
	 * This should always be written as REFERENCE_MASS_SPECIES / REFERENCE_MASS_HUMAN
	 * This division by REFERENCE_MASS_HUMAN will be algebraically cancelled out,
	 * when multiplied by the humanoid character's standard mass (which happens to be REFERENCE_MASS_HUMAN)
	 *
	 * This is a pure number ratio (kg / kg), it has no SI Units.
	 */
	var/mass_modifier = REFERENCE_MASS_HUMAN / REFERENCE_MASS_HUMAN

/datum/species/proc/get_eyes(var/mob/living/carbon/human/H)
	return

/datum/species/New()
	ENFORCE_POSITIVE_SPECIES_MASS(mass_modifier)
	if(hud_type)
		hud = new hud_type()
	else
		hud = new()

	//If the species has eyes, they are the default vision organ
	if(!vision_organ && has_organ[BP_EYES])
		vision_organ = BP_EYES

	// Same, but for lungs.
	if (!breathing_organ && has_organ[BP_LUNGS])
		breathing_organ = BP_LUNGS

	unarmed_attacks = list()
	for(var/u_type in unarmed_types)
		unarmed_attacks += new u_type()

	reverse_limb_mapping = list()
	for(var/limb_name in limb_mapping)
		for(var/mapped_limb in limb_mapping[limb_name])
			if(!reverse_limb_mapping[mapped_limb])
				reverse_limb_mapping[mapped_limb] = list()
			reverse_limb_mapping[mapped_limb] |= limb_name

/datum/species/proc/get_station_variant()
	return name

/// Keep valid heights when changing species. Missing or out-of-range heights use the species average.
/datum/species/proc/sanitize_height(height)
	if(istext(height))
		height = text2num(height)
	return sanitize_integer(height, height_min, height_max, species_height)

/// The height masks only fit standard 32px bodies. Larger forms (Bulwarks, Breeders and Warforms) use icon_template.
/datum/species/proc/supports_sprite_height()
	return species_height != HEIGHT_NOT_USED && (spawn_flags & CAN_JOIN) && !icon_template

/// Signed pixel change for a height in centimetres, shared by character setup and rendering.
/datum/species/proc/get_height_offset(height)
	if(!height || !supports_sprite_height())
		return 0

	// Keep the same five-centimetre tolerance as the height comparison on examine.
	if(height <= HEIGHT_CLASS_SHORT)
		return -2
	if(height < HEIGHT_CLASS_AVERAGE - 5)
		return -1
	if(height <= HEIGHT_CLASS_AVERAGE + 5)
		return 0
	if(height < HEIGHT_CLASS_TALL)
		return 1
	if(height < (HEIGHT_CLASS_TALL + HEIGHT_CLASS_HUGE) / 2)
		return 2
	return 3

/// Nearest height in the requested direction that changes the sprite by a pixel, or null at either limit.
/datum/species/proc/get_next_height(height, direction)
	if(direction != -1 && direction != 1)
		return null

	var/current_offset = get_height_offset(height)
	var/limit = direction > 0 ? height_max : height_min
	if(get_height_offset(limit) == current_offset)
		return null

	var/candidate = height + direction
	while(candidate >= height_min && candidate <= height_max)
		if(get_height_offset(candidate) != current_offset)
			return candidate
		candidate += direction
	return null

/datum/species/proc/get_bodytype()
	if(!bodytype)
		bodytype = name
	return bodytype

/datum/species/proc/get_surgery_overlay_icon(var/mob/living/carbon/human/H)
	return 'icons/mob/surgery.dmi'

/datum/species/proc/get_environment_discomfort(var/mob/living/carbon/human/H, var/msg_type)

	if(!prob(5))
		return

	var/covered = 0 // Basic coverage can help.
	for(var/obj/item/clothing/clothes in H)
		if(H.is_holding(clothes))
			continue
		if((clothes.body_parts_covered & UPPER_TORSO) && (clothes.body_parts_covered & LOWER_TORSO) && !clothes.no_overheat)
			covered = 1
			break

	switch(msg_type)
		if("cold")
			if(!covered)
				to_chat(H, SPAN_DANGER("[pick(cold_discomfort_strings)]"))
		if("heat")
			if(covered)
				to_chat(H, SPAN_DANGER("[pick(heat_discomfort_strings)]"))

/datum/species/proc/sanitize_name(var/name)
	return sanitizeName(name)

/datum/species/proc/get_random_name(var/gender)
	if(!name_language)
		if(gender == FEMALE)
			return capitalize(pick(GLOB.first_names_female)) + " " + capitalize(pick(GLOB.last_names))
		else
			return capitalize(pick(GLOB.first_names_male)) + " " + capitalize(pick(GLOB.last_names))

	var/datum/language/species_language = GLOB.all_languages[name_language]
	if(!species_language)
		species_language = GLOB.all_languages[default_language]
	if(!species_language)
		return "unknown"
	return species_language.get_random_name(gender)

/datum/species/proc/before_equip(mob/living/carbon/human/H, visualsOnly = FALSE, datum/job/J)
	return

/datum/species/proc/after_equip(mob/living/carbon/human/H, visualsOnly = FALSE, datum/job/J)
	return

/datum/species/proc/create_organs(var/mob/living/carbon/human/H) //Handles creation of mob organs.
	for(var/obj/item/organ/organ in H.contents)
		if((organ in H.organs) || (organ in H.internal_organs))
			H.drop_from_inventory(organ, null, FALSE, TRUE)
			qdel(organ)

	if(H.organs)                  H.organs.Cut()
	if(H.internal_organs)         H.internal_organs.Cut()
	if(H.organs_by_name)          H.organs_by_name.Cut()
	if(H.internal_organs_by_name) H.internal_organs_by_name.Cut()
	if(H.bad_external_organs)     H.bad_external_organs.Cut()
	if(H.bad_internal_organs)     H.bad_internal_organs.Cut()

	var/datum/component/armor/armor_component = H.GetComponent(natural_armor_type)
	if(armor_component)
		qdel(armor_component)

	H.organs = list()
	H.internal_organs = list()
	H.organs_by_name = list()
	H.internal_organs_by_name = list()

	for(var/limb_type in has_limbs)
		var/list/organ_data = has_limbs[limb_type]
		var/limb_path = organ_data["path"]
		var/obj/item/organ/O = new limb_path(H)
		organ_data["descriptor"] = O.name

	if(has_tail_grip && tail)
		var/obj/item/organ/external/groin/lower_body = H.organs_by_name[BP_GROIN]
		lower_body?.register_tail_grip()

	// Select after registration so limb creation order cannot leave an extra grip active.
	var/list/starting_slots = list(BP_L_HAND) | H.get_primary_held_item_slots()
	for(var/slot in starting_slots)
		if(H.select_held_item_slot(slot))
			break

	for(var/organ_tag in has_organ)
		var/organ_type = has_organ[organ_tag]
		var/obj/item/organ/O = new organ_type(H,1)
		if(organ_tag != O.organ_tag)
			warning("[O.type] has a default organ tag \"[O.organ_tag]\" that differs from the species' organ tag \"[organ_tag]\". Updating organ_tag to match.")
			O.organ_tag = organ_tag
		H.internal_organs_by_name[organ_tag] = O

	if(H.isSynthetic())
		for(var/obj/item/organ/external/E in H.organs)
			if(E.status & ORGAN_CUT_AWAY || E.is_stump()) continue
			E.robotize(E.robotize_type)
		for(var/obj/item/organ/I in H.internal_organs)
			I.robotize(I.robotize_type)

	if(isvaurca(H))
		for (var/obj/item/organ/external/E in H.organs)
			if ((E.status & ORGAN_CUT_AWAY) || (E.status & ORGAN_DESTROYED))
				continue
			E.status |= ORGAN_ADV_ROBOT
		for(var/obj/item/organ/I in H.internal_organs)
			I.status |= ORGAN_ADV_ROBOT

	if(natural_armor)
		H.AddComponent(natural_armor_type, natural_armor)

	if(has_morale)
		H.LoadComponent(MORALE_COMPONENT)

/datum/species/proc/tap(var/mob/living/carbon/human/H,var/mob/living/target)
	if(H.on_fire)
		target.fire_stacks += 1
		target.IgniteMob()
		H.visible_message(SPAN_DANGER("[H] taps [target], setting [target.get_pronoun("his")] ablaze!"), \
						SPAN_WARNING("You tap [target], setting [target.get_pronoun("him")] ablaze!"))
		msg_admin_attack("[key_name(H)] spread fire to [target.name] ([target.ckey]) (<A href='byond://?_src_=holder;adminplayerobservecoodjump=1;X=[H.x];Y=[H.y];Z=[H.z]'>JMP</a>)",ckey=key_name(H),ckey_target=key_name(target))
	else
		H.visible_message(SPAN_NOTICE("[H] taps [target] to get [target.get_pronoun("his")] attention!"), \
						SPAN_NOTICE("You tap [target] to get [target.get_pronoun("his")] attention!"))

/datum/species/proc/remove_inherent_verbs(var/mob/living/carbon/human/H)
	if(inherent_verbs)
		for(var/verb_path in inherent_verbs)
			remove_verb(H, verb_path)

	if(inherent_spells)
		for(var/spell_path in inherent_spells)
			for(var/spell/spell in H.spell_list)
				if(istype(spell, spell_path))
					H.remove_spell(spell)

	if(length(species_components))
		for(var/comp_type in species_components)
			for(var/datum/component/comp in H.GetComponents(comp_type))
				qdel(comp)

/datum/species/proc/add_inherent_verbs(var/mob/living/carbon/human/H)
	if(inherent_verbs)
		for(var/verb_path in inherent_verbs)
			add_verb(H, verb_path)

	if(inherent_spells)
		for(var/spell_path in inherent_spells)
			H.add_spell(new spell_path, "const_spell_ready")

	return

/// Handles anything not already covered by basic species assignment. Keepgene (kpg) value should only be used by genetics.
/datum/species/proc/handle_post_spawn(mob/living/carbon/human/H, kpg = 0)
	add_inherent_verbs(H)
	H.mob_bump_flag = bump_flag
	H.mob_swap_flags = swap_flags
	H.mob_push_flags = push_flags
	H.pass_flags = pass_flags
	H.mob_size = mob_size
	H.mob_weight = mob_weight
	H.mob_strength = mob_strength
	H.eat_types = allowed_eat_types
	if(!kpg)
		if(islesserform(H))
			H.dna.SetSEState(MONKEYBLOCK,1)
		else
			H.dna.SetSEState(MONKEYBLOCK,0)
	if(!H.client || !H.client.prefs || !H.client.prefs.gender)
		H.gender = pick(default_genders)
		H.pronouns = H.gender
	if(has_psionics)
		H.set_psi_rank(has_psionics)

	if(length(species_components))
		for(var/comp_type in species_components)
			H.AddComponent(comp_type)

/datum/species/proc/handle_death(var/mob/living/carbon/human/H, var/gibbed = 0) //Handles any species-specific death events (such as dionaea nymph spawns).
	return

// Only used for alien plasma weeds atm, but could be used for Dionaea later.
/datum/species/proc/handle_environment_special(var/mob/living/carbon/human/H)
	return

// Used to update alien icons for aliens.
/datum/species/proc/handle_login_special(var/mob/living/carbon/human/H)
	if(has_autohiss && H.client)
		H.client.autohiss_mode = H.client.prefs.autohiss_setting

// As above.
/datum/species/proc/handle_logout_special(var/mob/living/carbon/human/H)
	return

// Builds the HUD using species-specific icons and usable slots.
/datum/species/proc/build_hud(var/mob/living/carbon/human/H)
	return

//Used by xenos understanding larvae and dionaea understanding nymphs.
/datum/species/proc/can_understand(var/mob/other)
	return

// Called when using the shredding behavior.
/datum/species/proc/can_shred(var/mob/living/carbon/human/H, var/ignore_intent)

	if(!ignore_intent && H.a_intent != I_HURT)
		return 0

	for(var/datum/unarmed_attack/attack in unarmed_attacks)
		if(!attack.is_usable(H))
			continue
		if(attack.shredding)
			return 1

	return 0

// Called in life() when the mob has no client.
/datum/species/proc/handle_npc(var/mob/living/carbon/human/H)
	return

/datum/species/proc/get_vision_flags(var/mob/living/carbon/human/H)
	return vision_flags

/datum/species/proc/handle_vision(var/mob/living/carbon/human/H)
	var/list/vision = H.get_accumulated_vision_handlers()
	H.update_sight()
	if(H.machine && H.machine.check_eye(H) >= 0 && H.client.eye != H)
		var/sight_flags = H.sight

		// we inherit sight flags from the machine
		sight_flags &= ~(get_vision_flags(H))
		sight_flags &= ~(H.equipment_vision_flags)
		sight_flags &= ~(vision[1])

		sight_flags |= H.machine.check_eye(H)

		H.set_sight(sight_flags)
	else
		H.set_sight(H.sight|get_vision_flags(H)|H.equipment_vision_flags|vision[1])

	if(H.stat == DEAD)
		return 1

	if(!H.druggy)
		if(H.seer)
			var/obj/effect/rune/R = locate(/obj/effect/rune) in get_turf(H)
			if(R && R.type == /datum/rune/see_invisible)
				H.set_see_invisible(SEE_INVISIBLE_CULT)
		if(H.see_invisible != SEE_INVISIBLE_CULT && H.equipment_see_invis)
			H.set_see_invisible(min(H.see_invisible, H.equipment_see_invis))

	if(H.equipment_tint_total >= TINT_BLIND)
		H.eye_blind = max(H.eye_blind, 1)

	if(!H.client)//no client, no screen to update
		return 1

	H.set_fullscreen(H.eye_blind || H.eyes_are_closed(), "blind", /atom/movable/screen/fullscreen/blind)
	H.set_fullscreen(H.stat == UNCONSCIOUS, "blackout", /atom/movable/screen/fullscreen/blackout)

	if(GLOB.config.welder_vision)
		if(H.equipment_tint_total)
			H.overlay_fullscreen("welder", /atom/movable/screen/fullscreen/impaired, H.equipment_tint_total, 0.5 SECONDS)
		else
			H.clear_fullscreen("welder")
	var/how_nearsighted = get_how_nearsighted(H)
	H.set_fullscreen(how_nearsighted, "nearsighted", /atom/movable/screen/fullscreen/oxy, how_nearsighted)
	H.set_fullscreen(H.eye_blurry, "blurry", /atom/movable/screen/fullscreen/blurry)

	if(H.druggy)
		H.client.screen += GLOB.global_hud.druggy
	if(H.druggy > 5)
		H.add_client_color(/datum/client_color/oversaturated)
	else
		H.remove_client_color(/datum/client_color/oversaturated)

	for(var/overlay in H.equipment_overlays)
		H.client.screen |= overlay

	var/obj/item/organ/internal/eyes/night/NE = H.get_eyes()
	if(istype(NE) && NE.night_vision && NE.can_change_invisible())
		H.lighting_alpha = LIGHTING_PLANE_ALPHA_SOMEWHAT_INVISIBLE
		H.update_sight()

	return 1

/datum/species/proc/get_how_nearsighted(var/mob/living/carbon/human/H)
	var/prescriptions = short_sighted
	if(H.disabilities & NEARSIGHTED)
		prescriptions += 7
	if(H.equipment_prescription)
		prescriptions -= H.equipment_prescription
	return clamp(prescriptions, 0, 7)

// pre_move is set to TRUE when the mob checks whether it's even possible to move, so resources aren't drained until after the move completes
// once the mob moves and its loc actually changes, the pre_move is set to FALSE and all the proper resources are drained
/datum/species/proc/handle_sprint_cost(var/mob/living/carbon/human/H, var/cost, var/pre_move)
	if (!H.exhaust_threshold)
		return 1 // Handled.

	cost += H.getOxyLoss() * 0.1 //The less oxygen we get, the more we strain.
	cost *= H.sprint_cost_factor
	if(H.is_drowsy())
		cost *= 1.25
	if (H.stamina == -1)
		stack_trace("Error: Species with special sprint mechanics has not overridden cost function.")
		return 0

	var/obj/item/organ/internal/augment/calf_override/C = H.internal_organs_by_name[BP_AUG_CALF_OVERRIDE]
	if(C && !C.is_broken() && C.online)
		cost = 0
		if(!pre_move)
			C.do_run_act()

	var/remainder = 0
	if (H.stamina > cost)
		if(!pre_move)
			H.stamina -= cost
			H.hud_used.move_intent.update_move_icon(H)
		return 1
	else if (H.stamina > 0)
		remainder = cost - H.stamina
		if(!pre_move)
			H.stamina = 0
	else
		remainder = cost

	if(!pre_move && (H.disabilities & ASTHMA))
		H.adjustOxyLoss(remainder*0.15)

	if(!pre_move && (H.disabilities & COUGHING))
		H.adjustHalLoss(remainder*0.1)

	if(!pre_move && breathing_organ && has_organ[breathing_organ])
		var/obj/item/organ/O = H.internal_organs_by_name[breathing_organ]
		if(O.is_bruised())
			H.adjustOxyLoss(remainder*0.15)
			H.adjustHalLoss(remainder*0.25)
		H.adjustOxyLoss(remainder * 0.2) //Keeping oxyloss small when out of stamina to prevent old issue where running until exhausted sometimes gave you brain damage.

	var/shock = H.get_shock()
	if(!pre_move)
		H.adjustHalLoss(remainder*0.3)
		H.updatehealth()
		if((shock >= 10) && prob(shock *2))
			H.flash_pain(shock)

	if((shock + H.getOxyLoss()*2) >= (exhaust_threshold * 0.8))
		H.m_intent = M_WALK
		H.hud_used.move_intent.update_move_icon(H)
		to_chat(H, SPAN_DANGER("You're too exhausted to run anymore!"))
		H.flash_pain(shock)
		return 0

	if(!pre_move)
		H.hud_used.move_intent.update_move_icon(H)
	return 1

/datum/species/proc/get_light_color(mob/living/carbon/human/H)
	return

/datum/species/proc/can_breathe_water()
	return FALSE

/datum/species/proc/handle_trail(var/mob/living/carbon/human/H, var/turf/T)
	var/list/trail_info = list()
	if(H.shoes)
		var/obj/item/clothing/shoes/S = H.shoes
		if(istype(S))
			S.handle_movement(T, H.m_intent == M_RUN ? TRUE : FALSE)
			if(S.track_footprint)
				if(S.blood_DNA)
					trail_info["footprint_DNA"] = S.blood_DNA
				trail_info["footprint_color"] = S.blood_color
				S.track_footprint--
	else
		if(H.track_footprint)
			if(H.feet_blood_DNA)
				trail_info["footprint_DNA"] = H.feet_blood_DNA
			trail_info["footprint_color"] = H.footprint_color
			H.track_footprint--

	return trail_info

/datum/species/proc/deploy_trail(var/mob/living/carbon/human/H, var/turf/T)
	var/list/trail_info = handle_trail(H, T)
	if(length(trail_info))
		var/track_path = trail_info["footprint_type"]
		T.add_tracks(track_path ? track_path : H.species.get_move_trail(H), trail_info["footprint_DNA"], H.dir, 0, trail_info["footprint_color"]) // Coming
		var/turf/simulated/from = get_step(H, REVERSE_DIR(H.dir))
		if(istype(from))
			from.add_tracks(track_path ? track_path : H.species.get_move_trail(H), trail_info["footprint_DNA"], 0, H.dir, trail_info["footprint_color"]) // Going

/datum/species/proc/get_move_trail(var/mob/living/carbon/human/H)
	if(H.lying)
		return /obj/effect/decal/cleanable/blood/tracks/body
	else if(H.shoes || (H.wear_suit && (H.wear_suit.body_parts_covered & FEET)))
		var/obj/item/clothing/shoes
		if(H.wear_suit && (H.wear_suit.body_parts_covered & FEET))
			shoes = H.wear_suit
			. = shoes.move_trail
		if(H.shoes && !.)
			shoes = H.shoes
			. = shoes.move_trail
	if(!.)
		return move_trail

/datum/species/proc/bullet_act(var/obj/projectile/P, var/def_zone, var/mob/living/carbon/human/H)
	return 0

/datum/species/proc/handle_speech_problems(mob/living/carbon/human/H, message, say_verb, message_mode, message_range)
	return

/datum/species/proc/handle_speech_sound(mob/living/carbon/human/H, list/current_flags)
	if(speech_sounds && prob(speech_chance))
		current_flags[1] = sound(pick(speech_sounds))
		current_flags[2] = 50
	else
		playsound(H, 'sound/effects/speech.ogg', 30, FALSE, use_reverb = FALSE)
	return current_flags

/datum/species/proc/get_vision_organ(mob/living/carbon/human/H)
	return H.internal_organs_by_name[vision_organ]

/datum/species/proc/set_default_hair(var/mob/living/carbon/human/H)
	H.h_style = H.species.default_h_style
	H.f_style = H.species.default_f_style
	H.g_style = H.species.default_g_style
	H.update_hair()

/datum/species/proc/set_default_tail(var/mob/living/carbon/human/H)
	H.set_tail_style(H.species.tail)

/**
 * DEPRECATED: Use `/datum/movespeed_modifier` instead
 */
/datum/species/proc/get_species_tally(var/mob/living/carbon/human/H)
	return 0

/datum/species/proc/equip_later_gear(var/mob/living/carbon/human/H) //this handles anything not covered by survival gear, it is only called after everything else is equiped to the mob
	return

/datum/species/proc/get_cloning_variant()
	return name

/datum/species/proc/handle_death_check(var/mob/living/carbon/human/H)
	return FALSE

/datum/species/proc/get_digestion_product()
	return /singleton/reagent/nutriment

/datum/species/proc/has_psionics()
	return has_psionics

/datum/species/proc/handle_despawn()
	return

/datum/species/proc/handle_strip(var/mob/user, var/mob/living/carbon/human/H, var/action)
	return

/datum/species/proc/get_strip_actions(var/mob/living/carbon/human/H)
	return list()

/datum/species/proc/get_pain_emote(var/mob/living/carbon/human/H, var/pain_power)
	if(flags & NO_PAIN)
		return
	for(var/pain_emotes in pain_emotes_with_pain_level)
		var/pain_level = pain_emotes_with_pain_level[pain_emotes]
		if(pain_power >= pain_level)
			// This assumes that if a pain-level has been defined it also has a list of emotes to go with it
			var/singleton/emote/E = GET_SINGLETON(pick(pain_emotes))
			return E.key

/datum/species/proc/get_injection_modifier()
	return injection_mod

/datum/species/proc/is_naturally_insulated()
	return FALSE

/datum/species/proc/bypass_food_fullness(var/mob/living/carbon/human/H) //proc used to see if the species can eat more than their nutrition value allows
	return FALSE

// the records var is so that untagged shells can appear human
/datum/species/proc/get_species(var/reference, var/mob/living/carbon/human/H, var/records)
	if(reference)
		return src
	return name

/**
 * Handles EMP act for a specie
 *
 * * hit_mob - The mob that was hit by the EMP (aka the mob that is this specie)
 * * severity - The severity of the EMP, one of the EMP_ defines in empulse.dm
 *
 * returns a bitfield with the EMP_PROTECT_* defines to determine what should happen from the mob perspective
 */
/datum/species/proc/handle_emp_act(mob/living/carbon/human/hit_mob, severity)
	SHOULD_NOT_SLEEP(TRUE)
	SHOULD_CALL_PARENT(FALSE)
	return NONE

/**
 * DEPRECATED: Use `/datum/movespeed_modifier` instead
 */
/datum/species/proc/handle_movement_tally(var/mob/living/carbon/human/H)
	var/tally = 0
	if(istype(H.buckled_to, /obj/structure/bed/stool/chair/office/wheelchair))
		for(var/organ_name in list(BP_L_HAND,BP_R_HAND,BP_L_ARM,BP_R_ARM))
			var/obj/item/organ/external/E = H.get_organ(organ_name)
			if(!E || E.is_stump())
				tally += 4
			else if(E.status & ORGAN_SPLINTED)
				tally += 0.5
			else if(E.status & ORGAN_BROKEN)
				tally += 1.5
	else
		for(var/organ_name in list(BP_L_FOOT,BP_R_FOOT,BP_L_LEG,BP_R_LEG))
			var/obj/item/organ/external/E = H.get_organ(organ_name)
			if(!E || E.is_stump())
				tally += 4
			else if((E.status & ORGAN_BROKEN) || (E.tendon_status() & TENDON_CUT))
				tally += 1.5
			else if((E.status & ORGAN_SPLINTED) || (E.tendon_status() & TENDON_BRUISED))
				tally += 0.5
	return tally

/datum/species/proc/handle_stance_damage(var/mob/living/carbon/human/H, var/damage_only = FALSE)
	var/static/support_limbs = list(
		BP_L_LEG = BP_R_LEG,
		BP_L_FOOT = BP_R_FOOT,
		BP_R_LEG = BP_L_LEG,
		BP_R_FOOT = BP_L_FOOT
	)

	var/has_opposite_limb = FALSE
	var/stance_damage = 0
	for(var/limb_tag in list(BP_L_LEG, BP_L_FOOT, BP_R_LEG, BP_R_FOOT))
		var/obj/item/organ/external/E = H.organs_by_name[limb_tag]
		if(!E || (E.status & (ORGAN_MUTATED|ORGAN_DEAD)) || E.is_stump()) //should just be !E.is_usable() here but dislocation screws that up.
			has_opposite_limb = H.get_organ(support_limbs[limb_tag])
			if(!has_opposite_limb)
				stance_damage += 10 //No walking for you with no supporting limb, buddy.
				break
			else
				stance_damage += 2
		else if (E.is_malfunctioning())
			//malfunctioning only happens intermittently so treat it as a missing limb when it procs
			stance_damage += 2
			if(!damage_only && prob(10))
				H.visible_message(SPAN_WARNING("\The [H]'s [E.name] [pick("twitches", "shudders")] and sparks!"))
				spark(H, 5)
		else if (E.is_broken() || !E.is_usable())
			stance_damage += 1
		else if (ORGAN_IS_DISLOCATED(E))
			stance_damage += 0.5

	// Canes and crutches help you stand (if the latter is ever added)
	// One cane mitigates a broken leg+foot, or a missing foot.
	// No double caning allowed, sorry. Canes also don't work if you're missing a functioning pair of feet or legs.
	if(has_opposite_limb)
		var/obj/item/cane/C = H.get_held_type(/obj/item/cane)
		if(C?.can_support)
			stance_damage -=2

	return stance_damage

/datum/species/proc/can_hold_s_store(var/obj/item/I)
	return FALSE

/datum/species/proc/can_double_fireman_carry()
	return FALSE

/datum/species/proc/has_stamina_for_pushup(var/mob/living/carbon/human/human)
	return human.stamina > (human.max_stamina / 10)

/datum/species/proc/drain_stamina(var/mob/living/carbon/human/human, var/stamina_cost)
	SEND_SIGNAL(human, COMSIG_STAMINA_DRAIN_MODIFIERS, &stamina_cost)
	human.stamina -= stamina_cost
	human.hud_used.move_intent.update_move_icon(human)

/datum/species/proc/handle_middle_mouse_click(var/atom/target)
	return

/datum/species/proc/can_use_guns()
	return TRUE

/datum/species/proc/get_species_record_sex(var/mob/living/carbon/human/H)
	return H.gender

/**
 * The message which displays when this species falls asleep
 */
/datum/species/proc/sleep_msg(var/mob/M)
	M.visible_message(SPAN_NOTICE("\The [M] lies down, falling asleep."))
	to_chat(M, SPAN_NOTICE("You lie down, falling asleep."))

/**
 * Shown when this species is asleep and examined
 */
/datum/species/proc/sleep_examine_msg(var/mob/M)
	return SPAN_NOTICE("[M.get_pronoun("He")] appears to be fast asleep.\n")

/**
 * This proc is used to override speech checks for human mobs.
 * If it returns FALSE, the mob will not be able to speak.
 * Make sure to give the user the relevant error message in the override.
 */
/datum/species/proc/can_speak(mob/living/carbon/human/speaker, datum/language/speaking, message)
	return TRUE

/**
 * This proc handles the species temperature regulation. By default, it just adds `passive_temp_gain` to the human's bodytemperature.
 * Can be overridden for more complex calculations.
 */

/datum/species/proc/handle_temperature_regulation(mob/living/carbon/human/human, seconds_per_tick)
	human.bodytemperature += passive_temp_gain * seconds_per_tick

/**
 * Gets a modifier for a skill category based on the character age or other species things.
 * Must return a list with all three skill categories to a modifier (example: list(SKILL_CATEGORY_EVERYDAY = 1.5) )
 */
/datum/species/proc/modify_skill_points(singleton/skill_category/skill_category, age)
	var/list/skill_age_modifiers = list(
		SKILL_CATEGORY_EVERYDAY = 1,
		SKILL_CATEGORY_OCCUPATIONAL = 1,
		SKILL_CATEGORY_COMBAT = 1
	)
	return skill_age_modifiers

/datum/species/proc/get_limb_from_zone(var/limb)
	. = length(LAZYACCESS(limb_mapping, limb)) ? pick(limb_mapping[limb]) : limb
