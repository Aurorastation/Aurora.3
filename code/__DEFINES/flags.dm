// Turf MZ flags.
#define ZM_ALLOW_ATMOS     4	// If this turf permits passage of air.

///EMP will protect itself.
#define EMP_PROTECT_SELF (1<<0)
///EMP will protect the contents from also being EMPed.
#define EMP_PROTECT_CONTENTS (1<<1)
///EMP will protect the wires.
#define EMP_PROTECT_WIRES (1<<2)

///Protects against all EMP types.
#define EMP_PROTECT_ALL (EMP_PROTECT_SELF | EMP_PROTECT_CONTENTS | EMP_PROTECT_WIRES)

// Flags bitmask

/// If a dense atom (potentially) only blocks movements from a given direction, i.e. window panes
#define ATOM_FLAG_CHECKS_BORDER FLAG(1)
/// Used for atoms if they don't want to get a blood overlay.
#define ATOM_FLAG_NO_BLOOD FLAG(2)
/// Reagents do not react in this containers
#define ATOM_FLAG_NO_REACT FLAG(3)
/// Is an open container for chemistry purposes
#define ATOM_FLAG_OPEN_CONTAINER FLAG(4)
/// Reagent container that can pour its contents with a lid on.
#define ATOM_FLAG_POUR_CONTAINER FLAG(5)
/// Should we use the initial icon for display? Mostly used by overlay only objects
#define ATOM_FLAG_HTML_USE_INITIAL_ICON FLAG(6)
/// If a dense atom like a platform does not allow movement through it like a window pane BUT allows pickup.
#define ATOM_FLAG_ALWAYS_ALLOW_PICKUP FLAG(7)
/// A reagent container that can dispense when being attacked by another container.
#define ATOM_FLAG_DISPENSER FLAG(8)
/// While dense, this atom covers lower-layer atoms on its turf.
#define ATOM_FLAG_OBSCURES_BELOW FLAG(9)

#define ATOM_AWAITING_OVERLAY_UPDATE FLAG(10)
/// Allows reaching this atom through directional window panes on its own turf.
#define ATOM_FLAG_ADJACENT_EXCEPTION FLAG(11)

// Movable flags.

/// Does this object require proximity checking in Enter()?
#define MOVABLE_FLAG_PROXMOVE FLAG(1)
///Is this an effect that should move?
#define MOVABLE_FLAG_EFFECTMOVE FLAG(2)
///Shuttle transition will delete this.
#define MOVABLE_FLAG_DEL_SHUTTLE FLAG(3)
/// Movable has reduced stamina cost/speed reduction when pulled.
#define MOVABLE_FLAG_WHEELED BITFLAG(4)

// Atom flags

/// Use when this shouldn't be obscured by large icons.
#define CRITICAL_ATOM FLAG(20)

// Obj flags

/// Can this object be rotated?
#define OBJ_FLAG_ROTATABLE FLAG(0)
/// This object can be rotated even while anchored
#define OBJ_FLAG_ROTATABLE_ANCHORED FLAG(1)
/// Can this take a signaler? only in use for machinery
#define OBJ_FLAG_SIGNALER FLAG(2)
/// Will prevent mobs from falling
#define OBJ_FLAG_NOFALL FLAG(3)
/// Object moves with shuttle transition even if turf below is a background turf.
#define OBJ_FLAG_MOVES_UNSUPPORTED FLAG(4)
#define OBJ_FLAG_CONDUCTABLE FLAG(5)
/// This object remains interactable even when another object obscures it.
#define OBJ_FLAG_IGNORES_ISOBSCURED FLAG(6)

// Item flags
/// When an item has this it produces no "X has been hit by Y with Z" message with the default handler.
#define ITEM_FLAG_NO_BLUDGEON FLAG(0)
/// Does not get contaminated by phoron.
#define ITEM_FLAG_PHORON_GUARD FLAG(1)
/// Prevents syringes, parapens and hyposprays if equiped to slot_suit or slot_head_str.
#define ITEM_FLAG_THICK_MATERIAL FLAG(2)
/// Functions with internals
#define ITEM_FLAG_AIRTIGHT FLAG(3)
///Prevents from slipping on wet floors, in space, etc.
#define ITEM_FLAG_NO_SLIP FLAG(4)
/// Blocks the effect that chemical clouds would have on a mob -- glasses, mask and helmets ONLY! (NOTE: flag shared with ONESIZEFITSALL)
#define ITEM_FLAG_BLOCK_GAS_SMOKE_EFFECT FLAG(5)
/// At the moment, masks with this flag will not prevent eating even if they are covering your face.
#define ITEM_FLAG_FLEXIBLE_MATERIAL FLAG(6)
/// Allows syringes and hyposprays to inject, even if the material is thick
#define ITEM_FLAG_INJECTION_PORT FLAG(7)
/// When applied to footwear, this makes it so that they don't trigger things like landmines and mouse traps
#define ITEM_FLAG_LIGHT_STEP FLAG(8)
/// whether wearing this item will protect you from loud noises such as flashbangs | this only works for ear slots or the head slot
#define ITEM_FLAG_SOUND_PROTECTION FLAG(9)
/// won't block flavourtext when worn on equipment slot
#define ITEM_FLAG_SHOW_FLAVOR_TEXT FLAG(10)
/// Uses the special held maptext system, which sets a specific maptext if the item is in possession of a mob.
#define ITEM_FLAG_HELD_MAP_TEXT FLAG(11)
/// Cannot be moved from its current inventory slot. Mostly for augments, modules, and other "attached" items.
#define ITEM_FLAG_NO_MOVE FLAG(12)
/// Can be used for surgery, giving the "You're not sure what you can do with this." message if no surgery is available.
#define ITEM_FLAG_SURGERY FLAG(13)

// Deployable-item lifecycle flags.
#define DEPLOY_ON_INITIALIZE FLAG(14)
#define IS_DEPLOYED FLAG(15)
#define DEPLOYED_NO_PICKUP FLAG(16)
#define DEPLOYED_WRENCH_DISASSEMBLE FLAG(17)

///All the cardinal direction bitflags.
#define ALL_CARDINALS (NORTH|SOUTH|EAST|WEST)

/// SSoverlays. Target the normal overlay cache.
#define ATOM_ICON_CACHE_NORMAL FLAG(0)

/// SSoverlays. Target the protected overlay cache.
#define ATOM_ICON_CACHE_PROTECTED FLAG(1)

/// SSoverlays. Target both normal and protected overlay caches.
#define ATOM_ICON_CACHE_ALL (ATOM_ICON_CACHE_NORMAL | ATOM_ICON_CACHE_PROTECTED)
