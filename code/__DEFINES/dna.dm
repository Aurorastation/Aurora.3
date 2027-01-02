// Bitflags for mutations.
#define STRUCDNASIZE 27
#define   UNIDNASIZE 13

// Generic mutations:
#define COLD_RESISTANCE BITFLAG(0)
#define XRAY            BITFLAG(1)
#define HULK            BITFLAG(2)
#define CLUMSY          BITFLAG(3)
#define FAT             BITFLAG(4)
#define HUSK            BITFLAG(5)
#define NOCLONE         BITFLAG(6)
#define LASER_EYES      BITFLAG(7)  // Harm intent - click anywhere to shoot lasers from eyes.
#define SKELETON        BITFLAG(8)

// Other Mutations:
#define mNobreath       BITFLAG(9) // No need to breathe.
#define mRemote         BITFLAG(10) // Remote viewing.
#define mRegen          BITFLAG(11) // Health regeneration.
#define mRun            BITFLAG(12) // No slowdown.
#define mRemotetalk     BITFLAG(13) // Remote talking.
#define mMorph          BITFLAG(14) // Hanging appearance.
#define mHallucination  BITFLAG(15) // Hallucinations.
#define mFingerprints   BITFLAG(16) // No fingerprints.
#define mShock          BITFLAG(17) // Insulated hands.
#define mSmallsize      BITFLAG(18) // Table climbing.

// disabilities
#define NEARSIGHTED 	1
#define EPILEPSY    	2
#define COUGHING    	4
#define STUTTERING  	8
#define DUMB            16
#define PACIFIST        32
#define ASTHMA 			64

// sdisabilities
#define BLIND 0x1
#define MUTE  0x2
#define DEAF  0x4

#define DNA_BLOCK_SIZE 3

// Buffer datatype flags.
#define DNA2_BUF_UI 1
#define DNA2_BUF_UE 2
#define DNA2_BUF_SE 4

// The way blocks are handled badly needs a rewrite, this is horrible.
// Too much of a project to handle at the moment, TODO for later.
GLOBAL_VAR_INIT(BLINDBLOCK, 0)
GLOBAL_VAR_INIT(DEAFBLOCK, 0)
GLOBAL_VAR_INIT(HULKBLOCK, 0)
GLOBAL_VAR_INIT(TELEBLOCK, 0)
GLOBAL_VAR_INIT(FIREBLOCK, 0)
GLOBAL_VAR_INIT(XRAYBLOCK, 0)
GLOBAL_VAR_INIT(CLUMSYBLOCK, 0)
GLOBAL_VAR_INIT(FAKEBLOCK, 0)
GLOBAL_VAR_INIT(COUGHBLOCK, 0)
GLOBAL_VAR_INIT(GLASSESBLOCK, 0)
GLOBAL_VAR_INIT(EPILEPSYBLOCK, 0)
GLOBAL_VAR_INIT(TWITCHBLOCK, 0)
GLOBAL_VAR_INIT(STUTTERBLOCK, 0)
GLOBAL_VAR_INIT(MONKEYBLOCK, STRUCDNASIZE)

GLOBAL_VAR_INIT(BLOCKADD, 0)
GLOBAL_VAR_INIT(DIFFMUT, 0)

GLOBAL_VAR_INIT(HEADACHEBLOCK, 0)
GLOBAL_VAR_INIT(NOBREATHBLOCK, 0)
GLOBAL_VAR_INIT(REMOTEVIEWBLOCK, 0)
GLOBAL_VAR_INIT(REGENERATEBLOCK, 0)
GLOBAL_VAR_INIT(INCREASERUNBLOCK, 0)
GLOBAL_VAR_INIT(REMOTETALKBLOCK, 0)
GLOBAL_VAR_INIT(MORPHBLOCK, 0)
GLOBAL_VAR_INIT(BLENDBLOCK, 0)
GLOBAL_VAR_INIT(HALLUCINATIONBLOCK, 0)
GLOBAL_VAR_INIT(NOPRINTSBLOCK, 0)
GLOBAL_VAR_INIT(SHOCKIMMUNITYBLOCK, 0)
GLOBAL_VAR_INIT(SMALLSIZEBLOCK, 0)
