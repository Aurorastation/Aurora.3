# Grab System

There's two parts to the grab system. There's the grab object: /obj/item/grab
and there's the grab datum: /singleton/grab. Each grab datum is a singleton and the
system interacts with the rest of the code base through the grab object.

Each stage of the grab is a child of the grab datum for that grab type. For normal
there's /singleton/grab/normal/passive, /singleton/grab/normal/aggressive etc. and they
get their general behaviours from their parent /singleton/grab/normal.

Grab intent starts grips on movable objects and mobs. Ctrl-click also creates
a grip, or releases an existing grip on the target. After registering a humanoid
body's hand slots, initial selection prefers the left hand, then another hand in
the primary pair.

People can return a passive hold on the person holding them. Both passive grips
retain their normal sprite offsets and permit movement. A reciprocal passive
hold also makes both participants face each other; one-way dragging does not
force the puller to face the person being dragged. A reciprocal passive
grip checks range after the moving holder's follow hook has run, so the temporary
separation during a step does not break the embrace. A blocked follow still
breaks an out-of-range grip; stronger incoming holds still prevent new grabs.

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

With a loose item grabbed, clicking its current turf snaps its center of mass
to the table placement grid within that tile. Both paths use the shared item
`align_to_grid()` helper. Grab positioning changes only pixel offsets and keeps
the grip. Structures, mobs, anchored items, and
buckled items are excluded. Object offsets persist through dragging and release;
mobs retain their normal grab poses.

The unused `ProcessGrabs()` and `handle_grab_damage()` stubs have been removed.
This lifecycle does not add dragging injuries; that behavior requires a separate
movement/damage implementation and gameplay validation.

Item wielding uses `/datum/hand_reservation` through `reserve_support_hand()` and
`release_support_hand()`. A reservation records the item, holder, primary slot,
and supporting slot; its offhand placeholder can occupy only that supporting
slot. Guns, two-handed melee weapons, picks/drills, packages, ship ammunition,
shock paddles, and fireman carries use this ownership model. `on_support_lost()` unwields a weapon or drops cargo
that cannot be held with one hand. Never find and delete arbitrary offhands from
the holder's other hands. Selecting a slot outside an item's reservation preserves
its two-handed grip. Selecting its supporting slot applies the item's usual
unwield/block rule, even when arriving from an unrelated hand or tail; selecting
the primary slot again preserves the grip.

Cargo picked up from the floor may reserve its support before equipping the
primary item. That pending reservation must occupy the recorded primary slot
within the next tick or it is released. Removing either hand, moving the primary
item, and deleting either participant also invalidate the reservation. Vaurca have four playable hand slots.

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

Carried passengers synchronize from `/mob/living/Moved()` after reservation and
buckle validation, before checking range. This covers scripted relocations and
vertical movement as well as client steps. Entering a container releases the
carry. Positioning does not force-move a passenger already on the holder's turf.

Vertical following also runs from `Moved()`, before grip range/state effects.
Each direct target crosses once; a living target follows its own grabs, and
already-arrived targets are skipped to terminate cycles and avoid duplicate
movement. Both turfs' `CanZPass()` and destination collision checks must allow
the crossing. Blocked or anchored targets stay behind and their grips release.
The client movement hook handles ordinary horizontal dragging only.
Horizontal following uses the old pulling rule: a target stays put when it is
directly adjacent after the step. Targets farther away or diagonally offset
attempt to follow toward the holder's previous turf.
Help-intent swaps preflight their participants and loads, then advance loads before
forced movement can invalidate their grips. A dense load takes its holder's old
tile while the passer steps into the load's vacated tile. Blocked arrangements
leave everyone in place, and the initiating client's hook applies grab effects once.
Stair ascents use the opening above the lower step and the stair exit, so a solid
floor beside the opening does not prevent following the staircase. When a load
reaches the lower step before its holder, a valid grip on that unanchored load
allows the holder to descend onto the same step. Other obstacles still block the
descent. Stairs do not run a second independent grab-moving loop.

Hand rendering resolves handedness from the slot's sprite mapping or the species'
limb mapping. All occupied slots on a side contribute overlays; an empty or
removed slot cannot erase another hand's sprite. Slot-specific item icons and
states fall back to the ordinary left/right assets. HUD selection uses slot IDs,
uses readable labels, and refreshes status and gun controls without attacking the
item in the newly selected hand. Species define `held_item_slot_pairs` as a list of
independent two-slot lists, using the same IDs registered by their organs. The
first pair is primary: X switches within the selected pair, and an unpaired grip
or a missing partner falls back to an existing primary slot. X never cycles from
the primary hands into extra pairs or tails. Pairing is independent of sprite
handedness, registration order, and `restricted_grasp_slots`, so full and restricted
hands can use the same configuration. Other living mob types can override
`get_held_item_slot_pairs()` to provide their own pairs.

Extra slots normally sit just above the main hands. All non-primary slots and
their held items shift upward together to clear visible gun controls or open
storage, whichever is higher. Additional rows preserve their relative spacing;
hiding gun controls or closing storage returns them to the lowest clear position.
Custom primary slot IDs work without changing the HUD code.

Rebuilds preserve one button per slot; deleting
the HUD deletes its hand buttons.

A mob has one visual grip at a time. Its carrier takes priority, then a same-tile
hold, then the greatest total shift; the oldest grip wins ties. Other grips still
apply their gameplay restrictions. Turning a same-tile holder refreshes the
victim's direction and offsets. Same-tile grips honor their plane/layer settings;
a carried passenger keeps its buckle layer. Releasing a grip recalculates the
pose from any remaining grips and restores defaults when none remain.

Carrying, throwing a grabbed mob, and taking a grabbed load up a ladder use
`get_lift_capacity()` against the target's effective mass. Dragging may exceed
that capacity and adds mass-based delay once per distinct target, regardless of
how many hands grip it. Per-grip effort slowdown is separate. Resistance uses
categorical mob strength and weight, the existing species grab modifier, and a
signed size advantage: a larger victim is harder to hold. Fractional results use
a whole-number chance-table index, clamped to the table and 0-100 percent. Grip
examination describes its available actions, and tightening during cooldown gives
feedback. These rules require gameplay balance validation before release.

The implementation stages for lifecycle, owned supporting hands, movement,
rendering/HUD, and player feedback are in place. The remaining validation is a
BYOND compile and runtime tests, followed by multiplayer gameplay checks. The
repository's Dreamchecker can check syntax and types without compiling the game.
The mob unit-test group includes regression cases for hand slots, reservations,
carry cleanup and rollback, movement across decks and stairs, HUD rebuilding,
visual grip ownership, resistance arithmetic, physical loads, prosthetic removal,
and robot gripper fallback.

Before release, validate these scenarios in game:

- Pick up, wield, swap selection, drop either hand, and lose a supporting limb
  with each weapon, package, ammunition item, and defibrillator.
- Carry a passenger while walking, turning, climbing ladders/stairs, changing
  decks, falling, entering a container, being unbuckled, and deleting either mob.
- Drag an object, a buckled passenger's chair, and a chain of mobs through open
  crossings and crossings blocked by floors, catwalks, doors, or anchored objects.
- Retarget or release a grip during an upgrade, struggle, choke, weapon action,
  or disposal insertion; the pending action must not affect a later grip.
- Regenerate or remove a hand with its HUD open; verify selection, icons, cuffs,
  unusable-limb indicators, gun controls, cloak rendering, and HUD visibility.
- Compare resistance and lifting for different sizes, species, incapacitation,
  body weights, and conditioning levels.

Vaurca species inheriting `/datum/species/bug` have four playable hands. The upper
graspers share their side's arm parent and existing hand artwork, with distinct
organ tags, inventory slots, and HUD buttons above the main hands or gun controls.
Left/right limb mappings include both graspers on each side. Dedicated upper-hand
art remains a visual follow-up; runtime validation is still required. Dragging
injuries remain a separate gameplay change; this implementation adds no damage.
