#define MAX_KEYBINDING_KEYS 3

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
