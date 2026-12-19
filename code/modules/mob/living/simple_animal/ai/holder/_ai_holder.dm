// Reasons a target stopped being usable. These let the holder distinguish
// "gone from sight" from "dead/ally/invulnerable" and react appropriately.
#define AI_TARGET_VALID 0
#define AI_TARGET_INVISIBLE 1
#define AI_TARGET_NO_SIGHT 2
#define AI_TARGET_ALLY 3
#define AI_TARGET_DEAD 4
#define AI_TARGET_INVINCIBLE 5

// Holder debug verbosity.
#define AI_LOG_OFF 0
#define AI_LOG_ERROR 1
#define AI_LOG_WARNING 2
#define AI_LOG_INFO 3
#define AI_LOG_DEBUG 4
#define AI_LOG_TRACE 5

#define AI_COMM_SAY "say"
#define AI_COMM_AUDIBLE_EMOTE "audible emote"
#define AI_COMM_VISUAL_EMOTE "visual emote"
