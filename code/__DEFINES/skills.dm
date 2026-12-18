/// You don't know anything about this subject.
#define SKILL_LEVEL_UNFAMILIAR	 	1
/// You're familiar with this subject, either by reading into it or by doing some courses.
#define SKILL_LEVEL_FAMILIAR		2
/// You've been formally trained in this subject. Typically, this is the minimum level for a job.
#define SKILL_LEVEL_TRAINED			3
/// You have some training and a good amount of experience in this subject.
#define SKILL_LEVEL_PROFESSIONAL	4

/// An everyday skill is a skill that can be picked up normally. Think like mixing a drink, growing a plant, cooking, and so on.
#define SKILL_CATEGORY_EVERYDAY			"Everyday"
	#define SKILL_SUBCATEGORY_SERVICE		"Service"
	#define SKILL_SUBCATEGORY_MUNDANE		"Mundane"
	#define SKILL_SUBCATEGORY_PHYSICAL		"Physical"

/// Occupational skills are the skills necessary for you to do your job to a minimum degree.
#define SKILL_CATEGORY_OCCUPATIONAL 	"Occupational"
	#define SKILL_SUBCATEGORY_MEDICAL		"Medical"
	#define SKILL_SUBCATEGORY_ENGINEERING	"Engineering"
	#define SKILL_SUBCATEGORY_SCIENCE		"Science"
	#define SKILL_SUBCATEGORY_OPERATIONS    "Operations"

	#define PILOTING_CLASS_SHUTTLE 1
	#define PILOTING_CLASS_TWO 	2 // Most overmap ships
	#define PILOTING_CLASS_MAX 	3 // Only the SCCV Horizon normally

///A combat skill is a skill that has a direct effect in combat. These have an increased cost.
#define SKILL_CATEGORY_COMBAT			"Combat"
	#define SKILL_SUBCATEGORY_RANGED		"Ranged"
	#define SKILL_SUBCATEGORY_MELEE			"Melee"
	#define SKILL_SUBCATEGORY_SUPPORT		"Support"

#define BASE_SKILL_POINTS_COMBAT					4
#define BASE_SKILL_POINTS_OCCUPATIONAL				8
#define BASE_SKILL_POINTS_EVERYDAY					8

/// Skill domain flags indicating whether a skill is mental, physical, or both.
#define SKILL_FLAG_MENTAL				(1<<0)
#define SKILL_FLAG_PHYSICAL				(1<<1)

/// How much morale each rank of the Cooking skill adds to the moodlet provided by food that character prepares.
#define COOKING_MOODLET_VALUE_PER_RANK 5

/// How much morale each rank above Familiar of the Pharmacology skill adds to the moodlet provided by pills that character compounds.
#define PHARMACOLOGY_MOODLET_VALUE_PER_RANK 5

/// Critical success on a difficulty class. Obtained by rolling a nat 20 or +10 over the DC. Used for skills at the moment, will be used for more later.
#define ROLL_RESULT_CRITICAL_SUCCESS 2
/// Normal success on a difficulty class. Obtained by rolling equal or higher than the DC. Used for skills at the moment, will be used for more later.
#define ROLL_RESULT_SUCCESS 1
/// Normal failure on a difficulty class. Obtained by rolling less than the DC. Used for skills at the moment, will be used for more later.
#define ROLL_RESULT_FAILURE 0
/// Critical failure on a difficulty class. Obtained by rolling a nat 1 or -10 under the DC. Used for skills at the moment, will be used for more later.
#define ROLL_RESULT_CRITICAL_FAILURE -1

/// Magazine retention preferences for Professional Firearms tactical reloads and unloads.
#define MAG_RETENTION_DROP		"Drop"
#define MAG_RETENTION_TOSS		"Toss"
#define MAG_RETENTION_HOLD		"Hold"
#define MAG_RETENTION_RETAIN	"Retain"
