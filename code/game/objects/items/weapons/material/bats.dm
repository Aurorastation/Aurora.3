/obj/item/material/twohanded/baseballbat
	CRAFTING_RECIPE(baseball_bat, list(CRAFTING_SHAPED = 10), title = "baseball bat", time = 20, on_floor = TRUE, tool = CRAFTING_TOOL_SHAPING, required_skills_soft = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "bat"
	desc = "HOME RUN!"
	icon_state = "metalbat0"
	base_icon = "metalbat"
	item_state = "metalbat"
	throwforce = 7
	attack_verb = list("smashed", "beaten", "slammed", "smacked", "struck", "battered", "bonked")
	default_material = MATERIAL_WOOD
	force_divisor = 1.1           // 22 when wielded with weight 20 (steel)
	unwielded_force_divisor = 0.7 // 15 when unwielded based on above.
	slot_flags = SLOT_BACK
	equip_sound = null

//Predefined materials go here.
/obj/item/material/twohanded/baseballbat/metal/Initialize(newloc, material_key)
	. = ..(newloc, MATERIAL_STEEL)

/obj/item/material/twohanded/baseballbat/uranium/Initialize(newloc, material_key)
	. = ..(newloc, MATERIAL_URANIUM)

/obj/item/material/twohanded/baseballbat/gold/Initialize(newloc, material_key)
	. = ..(newloc, MATERIAL_GOLD)

/obj/item/material/twohanded/baseballbat/platinum/Initialize(newloc, material_key)
	. = ..(newloc, MATERIAL_PLATINUM)

/obj/item/material/twohanded/baseballbat/diamond/Initialize(newloc, material_key)
	. = ..(newloc, MATERIAL_DIAMOND)
