// Damage things. TODO: Merge these down to reduce on defines.
// Way to waste perfectly good damage-type names (DAMAGE_BRUTE) on this... If you were really worried about case sensitivity, you could have just used lowertext(damagetype) in the proc.
#define DAMAGE_BRUTE     "brute"
#define DAMAGE_BURN      "fire"
#define DAMAGE_TOXIN     "toxin"
#define DAMAGE_OXY       "oxy"
#define DAMAGE_CLONE     "clone"
#define DAMAGE_PAIN      "pain"
#define DAMAGE_RADIATION "radiation"

// Injury types for wounds
#define INJURY_TYPE_CUT "cut"
#define INJURY_TYPE_BRUISE "bruise"
#define INJURY_TYPE_BURN "burn"
#define INJURY_TYPE_PIERCE "pierce"
#define INJURY_TYPE_LASER "laser"

#define DAMAGE_FLAG_EDGE      1
#define DAMAGE_FLAG_SHARP     2
#define DAMAGE_FLAG_LASER     4
#define DAMAGE_FLAG_BULLET    8
#define DAMAGE_FLAG_EXPLODE   16
/// Makes apply_damage calls without specified zone distribute damage rather than randomly choose organ (for humans)
#define DAMAGE_FLAG_DISPERSED 32
#define DAMAGE_FLAG_BIO       64
#define DAMAGE_FLAG_PSIONIC   128
/// Ignores prosthetics when applying damage, for things like radiation poisoning and toxins.
#define DAMAGE_FLAG_IGNORE_PROSTHETICS 256
/// Open flames and lava, distinct from lasers and other burns.
#define DAMAGE_FLAG_FIRE      512
/// Damage that should NOT cause critical hits/conditions. Think damage applied to the mob by a condition.
#define DAMAGE_FLAG_NO_CRITICAL 1024

#define STUN      "stun"
#define WEAKEN    "weaken"
#define PARALYZE  "paralize"
#define SLUR      "slur"
#define STUTTER   "stutter"
#define EYE_BLUR  "eye_blur"
#define DROWSY    "drowsy"
#define INCINERATE "incinerate"

#define FIRE_DAMAGE_MODIFIER 0.0215 // Higher values result in more external fire damage to the skin. (default 0.0215)
#define  AIR_DAMAGE_MODIFIER 2.025  // More means less damage from hot air scalding lungs, less = more damage. (default 2.025)

// Organ status defines.
#define ORGAN_CUT_AWAY   (1<<0)
#define ORGAN_BLEEDING   (1<<1)
#define ORGAN_BROKEN     (1<<2)
#define ORGAN_DESTROYED  (1<<3)
#define ORGAN_ROBOT      (1<<4)
#define ORGAN_SPLINTED   (1<<5)
#define ORGAN_DEAD       (1<<6)
#define ORGAN_MUTATED    (1<<7)
#define ORGAN_ASSISTED   (1<<8)
#define ORGAN_ADV_ROBOT  (1<<9)
#define ORGAN_PLANT      (1<<10)
#define ORGAN_ARTERY_CUT (1<<11)
#define ORGAN_LIFELIKE   (1<<12)   // Robotic, made to appear organic.
#define ORGAN_NYMPH   	 (1<<13)
#define ORGAN_ZOMBIFIED  (1<<14)

// the largest bitflag, in the WORLD
#define ORGAN_DAMAGE_STATES ORGAN_CUT_AWAY|ORGAN_BLEEDING|ORGAN_BROKEN|ORGAN_DESTROYED|ORGAN_SPLINTED|ORGAN_DEAD|ORGAN_MUTATED|ORGAN_ARTERY_CUT

// Limb behaviour defines.
///Can this organ be amputated?
#define ORGAN_CAN_AMPUTATE BITFLAG(0)
///Can this organ break?
#define ORGAN_CAN_BREAK    BITFLAG(1)
///Can this organ allow you to stand?
#define ORGAN_CAN_STAND    BITFLAG(2)
///Can this organ be maimed?
#define ORGAN_CAN_MAIM     BITFLAG(3)
///Does this organ have tendons?
#define ORGAN_HAS_TENDON   BITFLAG(4)
/// Does this organ heal from overkill?
#define ORGAN_HEALS_OVERKILL BITFLAG(5)

#define TENDON_BRUISED (1<<0)
#define TENDON_CUT     (1<<1)

#define DROPLIMB_EDGE 0
#define DROPLIMB_BLUNT 1
#define DROPLIMB_BURN 2

// Damage above this value must be repaired with surgery.
#define ROBOLIMB_SELF_REPAIR_CAP 30

// Detachable prosthetic interface states.
#define PROSTHETIC_DETACHMENT_SECURED              0
#define PROSTHETIC_DETACHMENT_HUB_OPEN             1
#define PROSTHETIC_DETACHMENT_CONNECTION_DISABLED 2
#define PROSTHETIC_DETACHMENT_SAFETIES_RELEASED   3
#define PROSTHETIC_DETACHMENT_ANCHORS_RELEASED    4

//Germs and infections.
#define GERM_LEVEL_AMBIENT  110 // Maximum germ level you can reach by standing still.
#define GERM_LEVEL_MOVE_CAP 200 // Maximum germ level you can reach by running around.

#define INFECTION_LEVEL_ONE   100
#define INFECTION_LEVEL_TWO   500
#define INFECTION_LEVEL_THREE 1000

//Blood levels. These are percentages based on the species blood_volume var.
#define BLOOD_VOLUME_SAFE    85
#define BLOOD_VOLUME_OKAY    70
#define BLOOD_VOLUME_BAD     60
#define BLOOD_VOLUME_SURVIVE 30

// These control the amount of blood lost from burns. The loss is calculated so
// that dealing just enough burn damage to kill the player will cause the given
// proportion of their max blood volume to be lost
// (e.g. 0.6 == 60% lost if 200 burn damage is taken).
#define FLUIDLOSS_WIDE_BURN 0.3 //for burns from heat applied over a wider area, like from fire
#define FLUIDLOSS_CONC_BURN 0.2 //for concentrated burns, like from lasers

// The bandage levels a limb can have, basically how badly bandaged up their are
#define BANDAGE_LEVEL_NONE 0
#define BANDAGE_LEVEL_LIGHT 1
#define BANDAGE_LEVEL_MEDIUM 2
#define BANDAGE_LEVEL_HEAVY 3
