# Grab System

There's two parts to the grab system. There's the grab object: /obj/item/grab
and there's the grab datum: /singleton/grab. Each grab datum is a singleton and the
system interacts with the rest of the code base through the grab object.

Each stage of the grab is a child of the grab datum for that grab type. For normal
there's /singleton/grab/normal/passive, /singleton/grab/normal/aggressive etc. and they
get their general behaviours from their parent /singleton/grab/normal.

State changes go through `/obj/item/grab/proc/change_grab_state()`. The grab object
owns its state version, action guards, and participant signals. The singleton
contains shared behavior only. A transition invalidates pending actions, calls the
old state's `on_exit()`, updates positioning and visuals, and refreshes the victim's
posture/restraint and the grabber's equipment slowdown. Upgrades and explicit
transfers then run `enter_as_up()`; downgrades do not restart upgrade timers.

`/mob/living/proc/process_grabs()` is the life-tick entry point. It validates ownership
and range before dispatching state effects. Do not process grab effects from
`update_canmove()`: that routine computes natural posture first and applies all
incoming grip restrictions afterward. Destruction removes participant signals and
incoming-grip references before refreshing those restrictions.

Delayed callbacks must capture `state_version` and revalidate it after yielding.
Changing target zones increments the version even when the selector later returns
to the original zone. A retargeted struggle starts new upgrade/resistance timers.

The unused `ProcessGrabs()` and `handle_grab_damage()` stubs have been removed.
This lifecycle does not add dragging injuries; that behavior requires a separate
movement/damage implementation and gameplay validation.

Item wielding uses `/datum/hand_reservation` through `reserve_support_hand()` and
`release_support_hand()`. A reservation records the item, holder, primary slot,
and supporting slot; its offhand placeholder can occupy only that supporting
slot. Guns, two-handed melee weapons, packages, ship ammunition, shock paddles, and
fireman carries use this ownership model. `on_support_lost()` unwields a weapon or drops cargo
that cannot be held with one hand. Never find and delete arbitrary offhands from
the holder's other hands.

Cargo picked up from the floor may reserve its support before equipping the
primary item. That pending reservation must occupy the recorded primary slot
within the next tick or it is released. Removing either hand, moving the primary
item, and deleting either participant also invalidate the reservation. Extra
playable hands remain disabled.

A fireman carry has one `/obj/item/grab` and one `/obj/item/offhand/carry` support
owned by its reservation. `get_active_grabs()` reports only the primary grip, so
movement and grab effects cannot process the passenger twice. Carry completion
reserves the support hand before changing grab state, then buckles the passenger;
a failed buckle restores the previous state and releases the reservation.

Buckle permission checks the primary grip's reservation, its holder, its support
type, and both recorded hand slots. Releasing support puts the passenger down and
ends the primary grab. An explicit transition to an ordinary grab releases the
reservation and unbuckles the passenger while preserving the primary grab.
Carry validation also detects external unbuckling on the next processing pass.
