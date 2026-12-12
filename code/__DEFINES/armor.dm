// Armor will turn attacks into less dangerous (e.g. turning cut into bruise), so keep that in mind when decided what armor value to use.
// Some levels are marked with what they intend to block in such way.
#define  ARMOR_TYPE_STANDARD		1
#define  ARMOR_TYPE_EXOSUIT			2
#define  ARMOR_TYPE_RIG				4

#define  ARMOR_BALLISTIC_MINOR		10
#define  ARMOR_BALLISTIC_SMALL		25
#define  ARMOR_BALLISTIC_PISTOL		30
#define  ARMOR_BALLISTIC_MEDIUM		40
#define  ARMOR_BALLISTIC_CARBINE    45 //Reduces polymer round damage to 15.3.
#define  ARMOR_BALLISTIC_MAJOR      55 //Reduces 762 round damage to 18.
#define  ARMOR_BALLISTIC_RIFLE		60 //Used by security ballistic armour. Drops 762 down to 11.2 damage.
#define  ARMOR_BALLISTIC_AP			75
#define  ARMOR_BALLISTIC_HEAVY		100

#define  ARMOR_LASER_MINOR			10
#define  ARMOR_LASER_SMALL			25
#define  ARMOR_LASER_KEVLAR			30
#define  ARMOR_LASER_PISTOL			35
#define  ARMOR_LASER_MEDIUM			40 // Drops midlasers down to 22.5 damage.
#define  ARMOR_LASER_RIFLE			45 // Drops midlasers down to 18 damage.
#define  ARMOR_LASER_MAJOR			55 // Drops midlasers down to 9 damage.
#define  ARMOR_LASER_AP				70
#define  ARMOR_LASER_HEAVY			100

#define  ARMOR_MELEE_MINOR			5
#define  ARMOR_MELEE_SMALL			10
#define  ARMOR_MELEE_KNIVES			15
#define	 ARMOR_MELEE_MEDIUM			20
#define  ARMOR_MELEE_KEVLAR			25
#define  ARMOR_MELEE_RESISTANT		30
#define  ARMOR_MELEE_MAJOR			50
#define  ARMOR_MELEE_VERY_HIGH		70
#define  ARMOR_MELEE_SHIELDED		100

//#define  ARMOR_BIO_MINOR			10
#define  ARMOR_BIO_SMALL			25
//#define  ARMOR_BIO_RESISTANT		50
//#define  ARMOR_BIO_STRONG			75
//#define  ARMOR_BIO_SHIELDED			100

//#define  ARMOR_RAD_MINOR			10
#define  ARMOR_RAD_SMALL			25
//#define  ARMOR_RAD_RESISTANT		40
//#define  ARMOR_RAD_STRONG			70
//#define  ARMOR_RAD_SHIELDED			100

//#define  ARMOR_BOMB_MINOR			10
//#define  ARMOR_BOMB_PADDED			30
//#define  ARMOR_BOMB_RESISTANT		60
//#define  ARMOR_BOMB_SHIELDED		100

//#define  ARMOR_ENERGY_MINOR			10
#define  ARMOR_ENERGY_SMALL			25
//#define  ARMOR_ENERGY_RESISTANT		40
//#define  ARMOR_ENERGY_STRONG		75
//#define  ARMOR_ENERGY_SHIELDED		100

/// If this armour plate is broken or not.
#define ARMOUR_PLATE_BROKEN			1

/**
 * New armour takes a lot of inspiration from the implementation used on Azure Peak. The way it works is essentially
 * that armour values and damage given function on a 4-pip system. Each "dot" represents a caliber or damage tier.
 * Damage that is below the defense pips is fully mitigated, with full damage going to the armour.
 * Damage that is equal to the defense pips is only 80% mitigated, with full damage going to the armour.
 * Damage that is above the defense pips fully penetrates, with full damage also going to the armour.
 * This allows us to finally do away with our old, very opaque version percentage-based damage mitigation.
 * In addition, damage in general being fully mitigated leads to more counterplay options and less "well I got shot three times so I'm dead" situations.
 */

// These defines are named in order of what they're supposed to block.
// Pistols should generally have 0 AP pips, thus being fully stopped by pistol-caliber armour.
// It follows thus that carbines have 1 pip, rifles 2, and heavy weapons 3.
// Only super ultra insane weapons should really have 4 pips. Like, really overpowered stuff.

// Ballistics
/// Pistol-calibers. 9mm, .45
#define ARMOR_BALLISTIC_PISTOL_CALIBER		1
/// Intermediate calibers. .357, 5.56
#define ARMOR_BALLISTIC_INTERMED_CALIBER	2
/// Full-power calibers. 7.62mm
#define ARMOR_BALLISTIC_FULL_CALIBER		3
/// Heavy calibers. 14.5mm, sluggers
#define ARMOR_BALLISTIC_HEAVY_CALIBER		4

// Melee
/// Steel fabricated weapons.
#define ARMOR_MELEE_STEEL					1
/// Plasteel fabricated weapons.
#define ARMOR_MELEE_PLASTEEL				2
/// Plastitanium fabricated weapons.
#define ARMOR_MELEE_PLASTITANIUM			3
/// Plasma weapons. USE CAREFULLY.
#define ARMOR_MELEE_PLASMA					4

// Lasers
/// Low-heat lasers. Adhomian crank lasers.
#define ARMOR_LASER_LOW_HEAT				1
/// Medium heat lasers. Energy pistols, carbines.
#define ARMOR_LASER_MEDIUM_HEAT				2
/// High heat lasers. Laser rifles, laser snipers.
#define ARMOR_LASER_HIGH_HEAT				3
/// Phoron-class lasers.
#define ARMOR_LASER_EXTREME_HEAT			4

// Bio
#define ARMOR_BIO_MINOR						1
#define ARMOR_BIO_RESISTANT					2
#define ARMOR_BIO_STRONG					3
#define ARMOR_BIO_SHIELDED					4

// Radiation
#define ARMOR_RAD_MINOR						1
#define ARMOR_RAD_RESISTANT					2
#define ARMOR_RAD_STRONG					3
#define ARMOR_RAD_SHIELDED					4

// Bombs
#define ARMOR_BOMB_MINOR					1
#define ARMOR_BOMB_PADDED					2
#define ARMOR_BOMB_RESISTANT				3
#define ARMOR_BOMB_SHIELDED					4

// Energy
#define ARMOR_ENERGY_MINOR					1
#define ARMOR_ENERGY_RESISTANT				2
#define ARMOR_ENERGY_STRONG					3
#define ARMOR_ENERGY_SHIELDED				4
