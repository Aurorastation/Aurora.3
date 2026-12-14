#define MAX_KEYBINDING_KEYS 3
#define MAX_HELD_KEYS 15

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
