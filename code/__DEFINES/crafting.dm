#define CRAFTING_CATEGORY_TOOLS "Tools"
#define CRAFTING_CATEGORY_WEAPONS "Weapons"
#define CRAFTING_CATEGORY_WEAPON_PARTS "Weapon Parts"
#define CRAFTING_CATEGORY_ARMOR_SHIELDS "Armor & Shields"
#define CRAFTING_CATEGORY_CLOTHING_JEWELRY "Clothing & Jewelry"
#define CRAFTING_CATEGORY_DOORS_WINDOWS "Doors & Windows"
#define CRAFTING_CATEGORY_FLOORING "Flooring"
#define CRAFTING_CATEGORY_LIGHTING "Lighting"
#define CRAFTING_CATEGORY_FARMING "Farming"
#define CRAFTING_CATEGORY_MEDICAL "Medical"
#define CRAFTING_CATEGORY_SECURITY_TRAPS "Security & Traps"
#define CRAFTING_CATEGORY_MACHINES_DEVICES "Machines & Devices"
#define CRAFTING_CATEGORY_STORAGE "Storage"
#define CRAFTING_CATEGORY_FURNITURE "Furniture"
#define CRAFTING_CATEGORY_HOUSEWARES "Housewares"
#define CRAFTING_CATEGORY_CONSTRUCTION "Construction"

/// Material families supported by /singleton/material/generate_recipes().
#define CRAFTING_SHAPED "shaped"
#define CRAFTING_STRUCTURAL "structural"
#define CRAFTING_HARD "hard"
#define CRAFTING_VERY_HARD "very hard"
#define CRAFTING_TOOL_SHAPING "material shaping"
#define CRAFTING_TOOL_ASSEMBLY "material assembly"

/// Declare on the product type. The id names a static var unique in its inheritance chain.
/// The menu uses the product's initial name unless title is supplied.
/// CRAFTING_RECIPE(wrench, list(/obj/item/stack/rods = 1), tool = TOOL_HAMMER, time = 6)
/// CRAFTING_RECIPE(torch, list(/obj/item/torch = 1, /obj/item/reagent_containers/glass/rag = 1))
/// See /proc/register_crafting_definition for batch sizes, placement, and skills.
#define CRAFTING_RECIPE(id, args...) var/static/craft_##id = register_crafting_definition(__TYPE__, args)
