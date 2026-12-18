#define MAX_KEYBINDING_KEYS 3

#define CATEGORY_CLIENT "CLIENT"
#define CATEGORY_EMOTE "EMOTE"
#define CATEGORY_ADMIN "ADMIN"
#define CATEGORY_STORYTELLER "STORYTELLER"
#define CATEGORY_CARBON "CARBON"
#define CATEGORY_HUMAN "HUMAN"
#define CATEGORY_DEXTROUS "DEXTROUS"
#define CATEGORY_ROBOT "ROBOT"
#define CATEGORY_AI "AI"
#define CATEGORY_MISC "MISC"
#define CATEGORY_MOVEMENT "MOVEMENT"
#define CATEGORY_COMMUNICATION "COMMUNICATION"

#define WEIGHT_HIGHEST 0
#define WEIGHT_ADMIN 10
#define WEIGHT_CLIENT 20
#define WEIGHT_ROBOT 30
#define WEIGHT_MOB 40
#define WEIGHT_LIVING 50
#define WEIGHT_DEAD 60
#define WEIGHT_EMOTE 70
#define WEIGHT_AI 80
#define WEIGHT_LOWEST 999

///if the running average click latency is above this amount then clicks will never queue and will execute immediately
#define MAXIMUM_CLICK_LATENCY (0.5 DECISECONDS)

//Signals

//General
#define COMSIG_KB_ACTIVATED (1<<0)

///Signal sent when a keybind is deactivated
#define DEACTIVATE_KEYBIND(A) "[A]_DEACTIVATED"

/// Sent to the user's mob before an action: (turf/target).
#define COMSIG_KB_DOWN(binding_name) ("keybinding_" + (binding_name) + "_down")

/// Raw key pressed on an input focus: (key, client/user, full_key).
#define COMSIG_INPUT_KEY_DOWN "input_key_down"
/// Raw key released on an input focus: (key, client/user).
#define COMSIG_INPUT_KEY_UP "input_key_up"
/// Held input processed by a focus: (client/user, direction). Return COMSIG_KB_ACTIVATED to override movement.
#define COMSIG_INPUT_KEY_LOOP "input_key_loop"

#define MAX_KEYPRESS_COMMANDLENGTH 16
#define MAX_COMMANDS_PER_KEY 5
#define MAX_KEYPRESS_AUTOKICK 50
#define HELD_KEY_BUFFER_LENGTH 15
