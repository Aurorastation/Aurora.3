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

/// CRAFTING_RECIPE(torch, "Torch", list(/obj/item/torch = 1, /obj/item/reagent_containers/glass/rag = 1))
/// Register once for the declaring product, independent of instances and subtypes.
/// The id names the static var and must be unique within the inheritance chain.
/// Use a /datum/crafting_recipe beside the product for custom matching or assembly.
#define CRAFTING_RECIPE(id, title, args...) var/static/craft_##id = register_crafting_definition(/datum/crafting_recipe, new /datum/crafting_recipe(title, __TYPE__, args))

/// STACK_RECIPE(wrench, /obj/item/stack/rods, "wrench", 1, time = 6, required_tool = TOOL_HAMMER)
/// The remaining arguments follow /datum/stack_recipe/New, starting with req_amount.
#define STACK_RECIPE(id, ingredient, title, args...) var/static/craft_##id = register_crafting_definition(ingredient, new /datum/stack_recipe(title, __TYPE__, args))
