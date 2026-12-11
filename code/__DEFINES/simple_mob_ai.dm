// Polaris-style datum AI intelligence levels.
#define AI_INTELLIGENCE_DUMB 1
#define AI_INTELLIGENCE_NORMAL 2
#define AI_INTELLIGENCE_SMART 3

// Results returned by mob AI interfaces.
#define AI_MOVEMENT_ON_COOLDOWN -1
#define AI_MOVEMENT_FAILED 0
#define AI_MOVEMENT_SUCCESS 1

#define AI_ATTACK_ON_COOLDOWN -1
#define AI_ATTACK_FAILED 0
#define AI_ATTACK_SUCCESS 1

// Datum AI stances. These deliberately do not reuse the legacy hostile mob
// stance defines; an AI holder is the authority for its own state.
#define AI_STANCE_SLEEP 0
#define AI_STANCE_IDLE 1
#define AI_STANCE_ALERT 2
#define AI_STANCE_APPROACH 3
#define AI_STANCE_FIGHT 4
#define AI_STANCE_BLINDFIGHT 5
#define AI_STANCE_REPOSITION 6
#define AI_STANCE_MOVE 7
#define AI_STANCE_FOLLOW 8
#define AI_STANCE_FLEE 9
#define AI_STANCE_DISABLED 10
#define AI_STANCE_SPECIAL 11

#define AI_STANCES_COMBAT list(AI_STANCE_ALERT, AI_STANCE_APPROACH, AI_STANCE_FIGHT, AI_STANCE_BLINDFIGHT, AI_STANCE_REPOSITION, AI_STANCE_FLEE)
