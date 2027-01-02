#define SURGERY_FAILURE -1

// organ open flags
#define ORGAN_CLOSED            0
#define ORGAN_OPEN_INCISION     1 // skin incision OR hatch unscrewed
#define ORGAN_OPEN_KEYHOLE	  	1.5 // skin incision + keyhole
#define ORGAN_OPEN_RETRACTED    2 // skin retracted
#define ORGAN_ENCASED_OPEN      2.5 // bones e.g. ribcage sawed open
#define ORGAN_ENCASED_RETRACTED 3 // bones retracted OR hatch opened

// facial surgery
#define FACE_NORMAL             0
#define FACE_CUT_OPEN           1
#define FACE_RETRACTED          2
#define FACE_ALTERED            3

//bone repair
#define BONE_PRE_OP             0
#define BONE_GLUED              1
#define BONE_SET                2

//cavity
#define CAVITY_CLOSED           0
#define CAVITY_OPEN             1

//macros
#define IS_ORGAN_FULLY_OPEN affected.open == ((affected.encased || affected.robotic) ? ORGAN_ENCASED_RETRACTED : ORGAN_OPEN_RETRACTED)

//skill difficulty ratings
#define SURGERY_DIFFICULTY_TRIVIAL 10
#define SURGERY_DIFFICULTY_EASY 15
#define SURGERY_DIFFICULTY_MEDIUM 20
#define SURGERY_DIFFICULTY_HARD 25
#define SURGERY_DIFFICULTY_EXTREME 33

// self-surgery and pain modifiers
#define SELF_SURGERY_SUCCESS_PENALTY 50
#define SELF_SURGERY_TIME_MULTIPLIER 1.5
#define SURGERY_PAIN_TIME_MODIFIER 0.01

#define SURGERY_NEEDS_INCISION BITFLAG(4)
#define SURGERY_NEEDS_RETRACTED BITFLAG(5)
#define SURGERY_NEEDS_ENCASEMENT BITFLAG(6)

#define SUPPORT_REPAIR_UNSTARTED 0
#define SUPPORT_REPAIR_PREPARED 1
#define SUPPORT_REPAIR_REALIGNED 2
