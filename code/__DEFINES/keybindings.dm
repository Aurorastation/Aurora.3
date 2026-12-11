#define MAX_KEYBINDING_KEYS 3
#define MAX_HELD_KEYS 15

/// Sent to the input focus before an action: (client/user, turf/target, mouse_x, mouse_y).
#define COMSIG_KB_DOWN(binding_name) ("keybinding_" + (binding_name) + "_down")
/// Sent to the input focus when an action is released: (client/user).
#define COMSIG_KB_UP(binding_name) ("keybinding_" + (binding_name) + "_up")
	#define COMSIG_KB_ACTIVATED (1<<0)

/// Raw key pressed on an input focus: (key, client/user, full_key).
#define COMSIG_INPUT_KEY_DOWN "input_key_down"
/// Raw key released on an input focus: (key, client/user).
#define COMSIG_INPUT_KEY_UP "input_key_up"
/// Held input processed by a focus: (client/user, direction). Return COMSIG_KB_ACTIVATED to override movement.
#define COMSIG_INPUT_KEY_LOOP "input_key_loop"
