// Interface for humans.
/obj/item/rig/proc/trigger_self_destruct()
	set name = "Detonate Hardsuit"
	set desc = "Trigger the hardsuit's self-destruct module, even while incapacitated."
	set category = "Hardsuit.Module Control"
	set src = usr.contents

	var/obj/item/rig_module/self_destruct/module = locate() in installed_modules
	if(module)
		module.do_engage(null, usr)

/obj/item/rig/verb/hardsuit_interface()
	set name = "Open Hardsuit Interface"
	set desc = "Open the hardsuit system interface."
	set category = "Hardsuit.Core Functions"
	set src = usr.contents

	if(wearer && wearer.back == src)
		ui_interact(usr)

/obj/item/rig/verb/toggle_vision()
	set name = "Toggle Visor"
	set desc = "Turns your rig visor off or on."
	set category = "Hardsuit.Module Control"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(!check_power_cost(usr))
		return

	if(canremove)
		to_chat(usr, SPAN_WARNING("The suit is not active."))
		return

	if(!check_suit_access(usr))
		return

	if(!visor)
		to_chat(usr, SPAN_WARNING("The hardsuit does not have a configurable visor."))
		return

	if(!visor.active)
		visor.activate(usr)
	else
		visor.deactivate(usr)

/obj/item/rig/proc/toggle_helmet()
	set name = "Toggle Helmet"
	set desc = "Deploys or retracts your helmet."
	set category = "Hardsuit.Part Toggles"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(use_check_and_message(usr))
		return

	if(!check_suit_access(usr))
		return

	toggle_piece("helmet",wearer)

/obj/item/rig/proc/toggle_chest()
	set name = "Toggle Chestpiece"
	set desc = "Deploys or retracts your chestpiece."
	set category = "Hardsuit.Part Toggles"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(use_check_and_message(usr))
		return

	if(!check_suit_access(usr))
		return

	toggle_piece(BP_CHEST,wearer)

/obj/item/rig/proc/toggle_gauntlets()
	set name = "Toggle Gauntlets"
	set desc = "Deploys or retracts your gauntlets."
	set category = "Hardsuit.Part Toggles"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(use_check_and_message(usr))
		return

	if(!check_suit_access(usr))
		return

	toggle_piece("gauntlets",wearer)

/obj/item/rig/proc/toggle_boots()
	set name = "Toggle Boots"
	set desc = "Deploys or retracts your boots."
	set category = "Hardsuit.Part Toggles"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(use_check_and_message(usr))
		return

	if(!check_suit_access(usr))
		return

	toggle_piece("boots",wearer)

/obj/item/rig/verb/deploy_suit()
	set name = "Deploy All Hardsuit Parts"
	set desc = "Deploys helmet, gloves and boots."
	set category = "Hardsuit.Core Functions"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(use_check_and_message(usr))
		return

	if(!check_suit_access(usr))
		return

	if(!check_power_cost(usr))
		return

	deploy(wearer)

/obj/item/rig/verb/retract_suit()
	set name = "Retract All Hardsuit Parts"
	set desc = "Retracts helmet, gloves and boots."
	set category = "Hardsuit.Core Functions"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(use_check_and_message(usr))
		return

	if(!check_suit_access(usr))
		return

	if(!check_power_cost(usr))
		return

	retract(wearer)

/obj/item/rig/verb/toggle_seals_verb()
	set name = "Engage/Disengage Hardsuit"
	set desc = "Activates or deactivates your hardsuit."
	set category = "Hardsuit.Core Functions"
	set src = usr.contents

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(use_check_and_message(usr))
		return

	if(!check_suit_access(usr))
		return

	toggle_seals(wearer)

/obj/item/rig/verb/switch_vision_mode()
	set name = "Switch Vision Mode"
	set desc = "Switches between available vision modes."
	set category = "Hardsuit.Module Control"
	set src = usr.contents

	if(malfunction_check(usr))
		return

	if(!check_power_cost(usr, 0, 0, 0, 0))
		return

	if(canremove)
		to_chat(usr, SPAN_WARNING("The suit is not active."))
		return

	if(!visor)
		to_chat(usr, SPAN_WARNING("The hardsuit does not have a configurable visor."))
		return

	if(!visor.active)
		visor.activate(usr)

	if(!visor.active)
		to_chat(usr, SPAN_WARNING("The visor is suffering a hardware fault and cannot be configured."))
		return

	visor.do_engage(null, usr)

/obj/item/rig/verb/alter_voice()
	set name = "Configure Voice Synthesiser"
	set desc = "Toggles or configures your voice synthesizer."
	set category = "Hardsuit.Module Control"
	set src = usr.contents

	if(malfunction_check(usr))
		return

	if(canremove)
		to_chat(usr, SPAN_WARNING("The suit is not active."))
		return

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(!speech)
		to_chat(usr, SPAN_WARNING("The hardsuit does not have a speech synthesiser."))
		return

	speech.do_engage(null, usr)

/obj/item/rig/verb/select_module()
	set name = "Select Module"
	set desc = "Selects a module as your primary system."
	set category = "Hardsuit.Module Control"
	set src = usr.contents

	if(malfunction_check(usr))
		return

	if(!check_power_cost(usr, 0, 0, 0, 0))
		return

	if(canremove)
		to_chat(usr, SPAN_WARNING("The suit is not active."))
		return

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	var/list/selectable = list()
	for(var/obj/item/rig_module/module in installed_modules)
		if(module.module_type == MODULETYPE_USABLE_ACTIVE)
			selectable |= module

	var/obj/item/rig_module/module = tgui_input_list(usr, "Which module do you wish to select?", "Select Module", selectable)

	if(!istype(module))
		selected_module = null
		to_chat(usr, SPAN_NOTICE("<b>Primary system is now: deselected.</b>"))
		return

	selected_module = module
	to_chat(usr, SPAN_NOTICE("<b>Primary system is now: [selected_module.interface_name].</b>"))

/obj/item/rig/verb/toggle_module()
	set name = "Toggle Module"
	set desc = "Toggle a system module."
	set category = "Hardsuit.Module Control"
	set src = usr.contents

	if(malfunction_check(usr))
		return

	if(!check_power_cost(usr, 0, 0, 0, 0))
		return

	if(canremove)
		to_chat(usr, SPAN_WARNING("The suit is not active."))
		return

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	var/list/selectable = list()
	for(var/obj/item/rig_module/module in installed_modules)
		if(module.module_type == MODULETYPE_TOGGLE)
			selectable |= module

	var/obj/item/rig_module/module = tgui_input_list(usr, "Which module do you wish to toggle?", "Toggle Module", selectable)

	if(!istype(module))
		return

	if(module.active)
		to_chat(usr, "<font color='blue'><b>You attempt to deactivate \the [module.interface_name].</b></font>")
		module.deactivate(usr)
	else
		to_chat(usr, "<font color='blue'><b>You attempt to activate \the [module.interface_name].</b></font>")
		module.activate(usr)

/obj/item/rig/verb/engage_module()
	set name = "Engage Module"
	set desc = "Engages a system module."
	set category = "Hardsuit.Module Control"
	set src = usr.contents

	if(malfunction_check(usr))
		return

	if(canremove)
		to_chat(usr, SPAN_WARNING("The suit is not active."))
		return

	if(!istype(wearer) || !wearer.back == src)
		to_chat(usr, SPAN_WARNING("The hardsuit is not being worn."))
		return

	if(!check_power_cost(usr, 0, 0, 0, 0))
		return

	var/list/selectable = list()
	for(var/obj/item/rig_module/module in installed_modules)
		if(module.module_type == MODULETYPE_USABLE)
			selectable |= module

	var/obj/item/rig_module/module = tgui_input_list(usr, "Which module do you wish to engage?", "Engage Module", selectable)

	if(!istype(module))
		return

	to_chat(usr, "<font color='blue'><b>You attempt to engage the [module.interface_name].</b></font>")
	module.do_engage(null, usr)
