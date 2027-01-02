#define SIGNAL_ADDTRAIT(trait_ref) "addtrait [trait_ref]"
#define SIGNAL_REMOVETRAIT(trait_ref) "removetrait [trait_ref]"
// trait accessor defines
#define ADD_TRAIT(target, trait, source) \
	do { \
		var/list/_L; \
		if (!target.status_traits) { \
			target.status_traits = list(); \
			_L = target.status_traits; \
			_L[trait] = list(source); \
			SEND_SIGNAL(target, SIGNAL_ADDTRAIT(trait), trait); \
		} else { \
			_L = target.status_traits; \
			if (_L[trait]) { \
				_L[trait] |= list(source); \
			} else { \
				_L[trait] = list(source); \
				SEND_SIGNAL(target, SIGNAL_ADDTRAIT(trait), trait); \
			} \
		} \
	} while (0)
#define REMOVE_TRAIT(target, trait, sources) \
	do { \
		var/list/_L = target.status_traits; \
		var/list/_S; \
		if (sources && !islist(sources)) { \
			_S = list(sources); \
		} else { \
			_S = sources\
		}; \
		if (_L && _L[trait]) { \
			for (var/_T in _L[trait]) { \
				if ((!_S && (_T != ROUNDSTART_TRAIT)) || (_T in _S)) { \
					_L[trait] -= _T \
				} \
			};\
			if (!length(_L[trait])) { \
				_L -= trait; \
				SEND_SIGNAL(target, SIGNAL_REMOVETRAIT(trait), trait); \
			}; \
			if (!length(_L)) { \
				target.status_traits = null \
			}; \
		} \
	} while (0)
#define REMOVE_TRAIT_NOT_FROM(target, trait, sources) \
	do { \
		var/list/_traits_list = target.status_traits; \
		var/list/_sources_list; \
		if (sources && !islist(sources)) { \
			_sources_list = list(sources); \
		} else { \
			_sources_list = sources\
		}; \
		if (_traits_list && _traits_list[trait]) { \
			for (var/_trait_source in _traits_list[trait]) { \
				if (!(_trait_source in _sources_list)) { \
					_traits_list[trait] -= _trait_source \
				} \
			};\
			if (!length(_traits_list[trait])) { \
				_traits_list -= trait; \
				SEND_SIGNAL(target, SIGNAL_REMOVETRAIT(trait), trait); \
			}; \
			if (!length(_traits_list)) { \
				target.status_traits = null \
			}; \
		} \
	} while (0)
#define REMOVE_TRAITS_NOT_IN(target, sources) \
	do { \
		var/list/_L = target.status_traits; \
		var/list/_S = sources; \
		if (_L) { \
			for (var/_T in _L) { \
				_L[_T] &= _S;\
				if (!length(_L[_T])) { \
					_L -= _T; \
					SEND_SIGNAL(target, SIGNAL_REMOVETRAIT(_T), _T); \
					}; \
				};\
			if (!length(_L)) { \
				target.status_traits = null\
			};\
		}\
	} while (0)
#define REMOVE_TRAITS_IN(target, sources) \
	do { \
		var/list/_L = target.status_traits; \
		var/list/_S = sources; \
		if (sources && !islist(sources)) { \
			_S = list(sources); \
		} else { \
			_S = sources\
		}; \
		if (_L) { \
			for (var/_T in _L) { \
				_L[_T] -= _S;\
				if (!length(_L[_T])) { \
					_L -= _T; \
					SEND_SIGNAL(target, SIGNAL_REMOVETRAIT(_T)); \
					}; \
				};\
			if (!length(_L)) { \
				target.status_traits = null\
			};\
		}\
	} while (0)
#define HAS_TRAIT(target, trait) (target.status_traits ? (target.status_traits[trait] ? TRUE : FALSE) : FALSE)
#define HAS_TRAIT_FROM(target, trait, source) (target.status_traits ? (target.status_traits[trait] ? (source in target.status_traits[trait]) : FALSE) : FALSE)
#define HAS_TRAIT_FROM_ONLY(target, trait, source) (\
	target.status_traits ?\
		(target.status_traits[trait] ?\
			((source in target.status_traits[trait]) && (length(target.status_traits) == 1))\
			: FALSE)\
		: FALSE)
#define HAS_TRAIT_NOT_FROM(target, trait, source) (target.status_traits ? (target.status_traits[trait] ? (length(target.status_traits[trait] - source) > 0) : FALSE) : FALSE)
/// Returns a list of trait sources for this trait.
#define GET_TRAIT_SOURCES(target, trait) (target.status_traits?[trait] || list())

// common trait sources
#define TRAIT_GENERIC "generic"
#define GENERIC_ITEM_TRAIT "generic_item"
#define DISABILITY_TRAIT "disability"

#define TRAIT_SOURCE_INHERENT "t_s_inherent"
#define TRAIT_SOURCE_FLOORING "t_s_flooring"
/// cannot be removed without admin intervention
#define ROUNDSTART_TRAIT "roundstart"
#define CULTURE_TRAIT "culture"

#define INNATE_TRAIT "innate"

//important_recursive_contents traits
/*
 * Used for movables that need to be updated, via COMSIG_ENTER_AREA and COMSIG_EXIT_AREA, when transitioning areas.
 * Use [/atom/movable/proc/become_area_sensitive(trait_source)] to properly enable it. How you remove it isn't as important.
 */
#define TRAIT_AREA_SENSITIVE "area-sensitive"

// every hearing sensitive atom has this trait
#define TRAIT_HEARING_SENSITIVE "hearing_sensitive"

/// Atom is currently under flooring or another underfloor cover.
#define TRAIT_UNDERFLOOR "underfloor"

/// Atom is visible to T-ray scanners while hidden under flooring.
#define TRAIT_T_RAY_VISIBLE "t_ray_visible"

/// forces the mob to speak gibberish, like highly damaged borgs
#define TRAIT_SPEAKING_GIBBERISH "speaking_gibberish"

/// Mob does not need to breathe.
#define TRAIT_NO_BREATHE "no_breathe"

/// Mob has pressure immunity.
#define TRAIT_PRESSURE_IMMUNITY "pressure_immunity"

/// Trait sourced from changeling abilities.
#define TRAIT_SOURCE_CHANGELING "changeling"

/// Mob is psionically deaf.
#define TRAIT_PSIONICALLY_DEAF "psionically_deaf"

/// Zona bovinae absorbed, used by Loner to track a mob that has had its ZB consumed. Doesn't make them psi-deaf.
#define TRAIT_ZONA_BOVINAE_ABSORBED "bovinae_absorbed"

/// lets mobs that traditionally don't hallucinate, hallucinate
#define TRAIT_BYPASS_HALLUCINATION_RESTRICTION "bypassing_hallucination_restriction"

/// This mob should never close UI even if it doesn't have a client
#define TRAIT_PRESERVE_UI_WITHOUT_CLIENT "preserve_ui_without_client"

/// when mobs are viewing something via a computer, currently used for the helm computer
#define TRAIT_COMPUTER_VIEW "computer_view"

// IPC OVERLOADER OVERDOSE STATES
#define TRAIT_SOURCE_OVERLOADER "overloader"
#define TRAIT_OVERLOADER_OD_INITIAL "overloader_od_initial"
#define TRAIT_OVERLOADER_OD_MEDIUM "overloader_od_medium"
#define TRAIT_OVERLOADER_OD_EFFECT "overloader_od_effect"

/// Traits given by psionics.
#define TRAIT_SOURCE_PSIONICS "psionics"

/// Traits given by augments
#define TRAIT_SOURCE_AUGMENT "augment"

/// This trait makes Check_Shoegrip return TRUE. Used for magboot-like behaviour.
#define TRAIT_SHOE_GRIP "shoe_grip"

/// Lets a mob walk on solid decks in zero gravity when it can stand.
#define TRAIT_ZERO_GRAVITY_FOOTING "zero_gravity_footing"

/// Trait is added from a species verb.
#define TRAIT_SOURCE_SPECIES_VERB "species_verb"

/// Trait is added from a character quirk.
#define TRAIT_SOURCE_QUIRK "quirk"

/// Lowers the blood alcohol thresholds for intoxication effects.
#define TRAIT_ALCOHOL_WEAKNESS "alcohol_weakness"

/// Increases the effective potency of recreational drugs.
#define TRAIT_DRUG_WEAKNESS "drug_weakness"

/// Increases pain gained by organic limbs.
#define TRAIT_PAIN_WEAKNESS "pain_weakness"

/// Lowers the damage threshold for fractures in organic limbs.
#define TRAIT_BRITTLE_BONES "brittle_bones"

/// Halves the ingested capsaicin dose needed for discomfort and doubles the resulting pain.
#define TRAIT_SPICE_WEAKNESS "spice_weakness"

/// Reduces organic heart pumping efficiency for characters with Gigantism.
#define TRAIT_GIGANTISM "gigantism"

/// Prevents involuntary vomiting from unpalatable or incompatible food and drink.
#define TRAIT_IRON_STOMACH "iron_stomach"

// DISABILITY TRAITS

/// Causes the mob to take twice as long to clot their wounds
#define TRAIT_DISABILITY_HEMOPHILIA "disability_hemophilia"

/// Causes the mob to never clot their wounds
#define TRAIT_DISABILITY_HEMOPHILIA_MAJOR "disability_hemophilia_major"

/// hnnnnnnnggggg..... you're pretty good....
#define TRAIT_NICE_SHOT "nice_shot"
/// Mobs with this trait cannot be hit by projectiles, meaning the projectiles will just go through.
#define TRAIT_UNHITTABLE_BY_PROJECTILES "unhittable_by_projectiles"
///This mob is currently blocking a projectile.
#define TRAIT_BLOCKING_PROJECTILES "blocking_projectiles"

/// This trait is used for double shuttle seats in a single tile, used in handling occupant density.
#define TRAIT_DOUBLE_SEATS "double_seats"

/// Apply this to make a mob passable by other mobs.
#define TRAIT_UNDENSE "undense"

/// The mob is being moved without placing its feet on the ground.
#define TRAIT_NO_FOOTFALL "no_footfall"

/// Skips the vertical offset from elevated walking surfaces.
#define TRAIT_IGNORE_ELEVATION "ignore_elevation"

/// Trait comes from leaning on a wall.
#define TRAIT_SOURCE_WALL_LEANING "wall_leaning"

/// Trait comes from shifting away from the center of a tile.
#define TRAIT_SOURCE_PIXEL_SHIFT "pixel_shift"

/// Phoron worm burrow.
#define TRAIT_SOURCE_WORM_BURROW "worm_burrow"

/// Trait given on mob death.
#define TRAIT_SOURCE_MOB_DEATH "mob_death"

/// Trait given when the mob lies down.
#define TRAIT_SOURCE_LYING_DOWN "lying_down"

/// A trait gained by leaning against something
#define TRAIT_LEANING "leaning"

/// traits transparent turf
#define TURF_Z_TRANSPARENT_TRAIT "turf_z_transparent"

/// Unlinks gliding from movement speed, meaning that there will be a delay between movements rather than a single move movement between tiles
#define TRAIT_NO_GLIDE "no_glide"

/// A visual distortion plane is currently in use for the given z layer.
#define TRAIT_DISTORTION_IN_USE(z_layer) "distortion_in_use_#[z_layer]"

/// The escape-menu render plane should be visible.
#define TRAIT_ESCAPE_MENU_OPEN "escape_menu_open"

/// The parallax render planes should be visible.
#define TRAIT_PARALLAX_DISPLAYED "parallax_displayed"

/// Field of view masking is active for this mob.
#define TRAIT_FOV_APPLIED "fov_applied"

/// MOB CATEGORY traits used for pattern matching certain subtypes of mobs
#define TRAIT_SOURCE_MOB_CATEGORY "mob_category"
/// All "Space Fauna" EG: Space Carp
#define TRAIT_MC_SPACE_FAUNA "space_fauna"

/// Gloves give you an instant aggressive grab
#define TRAIT_AGGRESSIVE_GRAB "aggressive_grab"
/// All living plant/fungal fauna EG: Pine Trees, Walking Mushrooms, Killer Tomatoes
#define TRAIT_MC_PLANT "plant_fauna"

/// Allows the mob to operate ship and shuttle consoles regardless of Pilot: Spacecraft skill level, without granting any skill bonuses.
#define TRAIT_CAN_PILOT_SHIPS "can_pilot_ships"
