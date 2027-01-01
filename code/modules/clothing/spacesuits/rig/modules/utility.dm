/* Contains:
 * /obj/item/rig_module/device
 * /obj/item/rig_module/device/healthscanner
 * /obj/item/rig_module/device/drill
 * /obj/item/rig_module/device/orescanner
 * /obj/item/rig_module/device/rfd_c
 * /obj/item/rig_module/device/anomaly_scanner
 * /obj/item/rig_module/maneuvering_jets
 * /obj/item/rig_module/foam_sprayer
 * /obj/item/rig_module/device/broadcaster
 * /obj/item/rig_module/chem_dispenser
 * /obj/item/rig_module/chem_dispenser/injector
 * /obj/item/rig_module/chem_dispenser/injector/paramedic
 * /obj/item/rig_module/voice
 * /obj/item/rig_module/device/paperdispenser
 * /obj/item/rig_module/device/pen
 * /obj/item/rig_module/device/stamp
 * /obj/item/rig_module/actuators
 * /obj/item/rig_module/actuators/combat
 */

/// Device-type modules create a contained /obj/item, which can then be used with middle-click.
/obj/item/rig_module/device
	name = "mounted device"
	desc = "Some kind of hardsuit mount."
	module_type = MODULETYPE_USABLE_ACTIVE
	disruptive = FALSE
	use_power_cost = 5

	var/device_type
	var/obj/item/device

/obj/item/rig_module/device/Initialize()
	. = ..()
	if(device_type)
		device = new device_type(src)

/obj/item/rig_module/device/Destroy()
	if(!ispath(src.device))
		QDEL_NULL(src.device)
	src.device = null

	. = ..()

/obj/item/rig_module/device/proc/handle_device_engage(atom/target, mob/user)
	var/resolved = target.attackby(device, user)
	if(!resolved && device && target)
		if(device.afterattack(target, user, TRUE))
			return TRUE
		else
			return FALSE
	return TRUE

/obj/item/rig_module/device/healthscanner
	name = "health scanner module"
	desc = "A hardsuit-mounted health scanner."
	icon_state = "scanner"
	interface_name = "health scanner"
	interface_desc = "Shows an informative health readout when used on a subject."
	construction_cost = list(MATERIAL_GLASS = 5250, MATERIAL_STEEL = 2500)
	construction_time = 300

	engage_string = "Run Diagnostic"

	device_type = /obj/item/healthanalyzer

	category = MODULE_MEDICAL

/obj/item/rig_module/device/healthscanner/engage(atom/target, mob/user)
	if(!..() || !device)
		return FALSE

	var/obj/item/healthanalyzer/our_device = device
	if(!target || user == target)
		our_device.attack_self(user)
		return TRUE
	if(!target.Adjacent(user))
		return FALSE

	return handle_device_engage(target, user)

/obj/item/rig_module/device/drill
	name = "hardsuit diamond drill mount"
	desc = "A very heavy diamond-tipped drill."
	icon_state = "drill"
	module_type = MODULETYPE_USABLE_ACTIVE
	interface_name = "mounted drill"
	interface_desc = "A diamond-tipped industrial drill."
	suit_overlay_active = "mounted-drill"
	use_power_cost = 0.2
	construction_cost = list(MATERIAL_STEEL = 55000, MATERIAL_GLASS = 2250, MATERIAL_SILVER = 5250, MATERIAL_DIAMOND = 3750)
	construction_time = 350

	device_type = /obj/item/pickaxe/diamonddrill

	category = MODULE_UTILITY

/obj/item/rig_module/device/drill/engage(atom/target, mob/user)
	if(!target || !device || !target.Adjacent(user) || !..())
		return FALSE
	return handle_device_engage(target, user)

/obj/item/rig_module/device/basicdrill
	name = "hardsuit drill mount"
	desc = "A very heavy basic drill."
	icon_state = "drill"
	interface_name = "mounted drill"
	interface_desc = "A basic industrial drill."
	suit_overlay_active = "mounted-drill"
	use_power_cost = 0.1

	device_type = /obj/item/pickaxe/drill

	category = MODULE_UTILITY

/obj/item/rig_module/device/basicdrill/engage(atom/target, mob/user)
	if(!target || !device || !target.Adjacent(user) || !..())
		return FALSE
	return handle_device_engage(target, user)

/obj/item/rig_module/device/anomaly_scanner
	name = "hardsuit anomaly scanner"
	desc = "You think it's called an Elder Sarsparilla or something."
	icon_state = "eldersasparilla"
	interface_name = "Alden-Saraspova counter"
	interface_desc = "An exotic particle detector commonly used by xenoarchaeologists."
	engage_string = "Begin Scan"
	device_type = /obj/item/ano_scanner

	category = MODULE_UTILITY

/obj/item/rig_module/device/anomaly_scanner/engage(atom/target, mob/user)
	if(!..() || !device)
		return FALSE
	device.attack_self(user)
	return TRUE

/obj/item/rig_module/device/orescanner
	name = "ore scanner module"
	desc = "A clunky old ore scanner."
	icon_state = "scanner"
	interface_name = "ore detector"
	interface_desc = "A sonar system for detecting large masses of ore."
	engage_string = "Begin Scan"
	device_type = /obj/item/mining_scanner

	category = MODULE_UTILITY

/obj/item/rig_module/device/rfd_c
	name = "RFD-C mount"
	desc = "A cell-powered rapid construction device for a hardsuit."
	icon_state = "rcd"
	suit_overlay_active = "mounted-rfd"
	interface_name = "mounted RFD-C"
	interface_desc = "A device for building or removing walls. Cell-powered."
	module_type = MODULETYPE_USABLE_ACTIVE
	engage_string = "Configure RFD-C"
	construction_cost = list(MATERIAL_STEEL = 30000, MATERIAL_PHORON = 12500, MATERIAL_SILVER = 10000, MATERIAL_GOLD = 10000)
	construction_time = 1000

	device_type = /obj/item/rfd/construction/mounted
	/// Name of the atom (or mode, if deconstructing) to display in the UI. Default for RFD-C is a wall.
	var/current_setting = "wall"

	category = MODULE_UTILITY

/obj/item/rig_module/device/rfd_c/proc/get_current_setting()
	var/obj/item/rfd/construction/mounted/our_device = device
	switch(our_device?.mode)
		if(RFD_FLOORS_AND_WALL)
			return "Floors & Wall"
		if(RFD_WINDOW_AND_FRAME)
			return "Window & Frame"
		if(RFD_AIRLOCK)
			return "Airlock"
		if(RFD_DECONSTRUCT)
			return "Deconstruct"
	// How?
	return "ERROR - CONSULT MANUFACTURER"

/obj/item/rig_module/device/rfd_c/get_configuration()
	. = ..()
	.["rfd_settings"] = add_ui_configuration("Configure RFD-C Settings", "button", get_current_setting())

/obj/item/rig_module/device/rfd_c/configure_edit(key, value, mob/user)
	var/obj/item/rfd/construction/mounted/our_device = device
	switch(key)
		if("rfd_settings")
			our_device.attack_self(user)

/obj/item/rig_module/device/rfd_c/engage(atom/target, mob/user)
	if(!..() || !device)
		return FALSE

	var/obj/item/rfd/construction/mounted/our_device = device
	if(!target)
		our_device.attack_self(user)
		return TRUE

	var/turf/T = get_turf(target)
	if(istype(T) && !T.Adjacent(get_turf(src)))
		return FALSE

	// Stop generating infinite devices please, and thank you.
	if(istype(target, /obj/structure/machinery/disposal))
		return FALSE

	return handle_device_engage(target, user)

/obj/item/rig_module/chem_dispenser
	name = "mounted chemical dispenser"
	desc = "A complex web of tubing and needles suitable for hardsuit use."
	suit_overlay_active = "mounted-injector"
	interface_desc = "Dispenses loaded chemicals directly into the wearer's (or adjacent target's) bloodstream."
	icon_state = "injector"
	module_type = MODULETYPE_USABLE_ACTIVE
	disruptive = TRUE
	confined_use = TRUE
	construction_cost = list(MATERIAL_STEEL=10000, MATERIAL_GLASS =9250, MATERIAL_GOLD =2500, MATERIAL_SILVER =4250, MATERIAL_PHORON=5500)
	construction_time = 400

	engage_string = "Inject"

	interface_name = "integrated chemical dispenser"
	interface_desc = "Dispenses loaded chemicals directly into the wearer's bloodstream."

	charges = list(
		list("tricordrazine",	"tricordrazine",	/singleton/reagent/tricordrazine,		80),
		list("mortaphenyl",		"mortaphenyl",		/singleton/reagent/mortaphenyl,			80),
		list("dexalin plus",	"dexalinp",			/singleton/reagent/dexalin/plus,		80),
		list("thetamycin",		"thetamycin",		/singleton/reagent/thetamycin,			80),
		list("dylovene",		"dylovene",			/singleton/reagent/dylovene,			80),
		list("glucose",			"glucose",			/singleton/reagent/nutriment/glucose,	80),
		list("hyronalin",		"hyronalin",		/singleton/reagent/hyronalin,			80),
		list("synaptizine",		"synaptizine",		/singleton/reagent/synaptizine,			80),
		list("radium",			"radium",			/singleton/reagent/radium,				80)
		)

	var/max_reagent_volume = 80 //Used when refilling.

	category = MODULE_HEAVY_COMBAT

/obj/item/rig_module/chem_dispenser/ninja
	interface_desc = "Dispenses loaded chemicals directly into the wearer's (or adjacent target's) bloodstream. This variant is made to be extremely light and flexible."

	//just over a syringe worth of each. Want more? Go refill. Gives the ninja another reason to have to show their face.
	charges = list(
		list("tricordrazine",	"tricordrazine",	/singleton/reagent/tricordrazine,		20),
		list("mortaphenyl",		"mortaphenyl",		/singleton/reagent/mortaphenyl,			20),
		list("dexalin plus",	"dexalinp",			/singleton/reagent/dexalin/plus,		20),
		list("thetamycin",		"thetamycin",		/singleton/reagent/thetamycin,			20),
		list("dylovene",		"dylovene",			/singleton/reagent/dylovene,			20),
		list("glucose",			"glucose",			/singleton/reagent/nutriment/glucose,	80),
		list("hyronalin",		"hyronalin",		/singleton/reagent/hyronalin,			20),
		list("synaptizine",		"synaptizine",		/singleton/reagent/synaptizine,			20),
		list("radium",			"radium",			/singleton/reagent/radium,				20)
		)
	disruptive = FALSE
	category = MODULE_UTILITY

/obj/item/rig_module/chem_dispenser/accepts_item(var/obj/item/input_item, var/mob/living/user)
	if(!input_item.is_open_container())
		return FALSE

	if(!input_item.reagents || !input_item.reagents.total_volume)
		to_chat(user, SPAN_WARNING("\The [input_item] is empty."))
		return FALSE

	// Magical chemical filtration system, do not question it.
	var/total_transferred = 0
	for(var/_R in input_item.reagents.reagent_volumes)
		for(var/chargetype in charges)
			var/datum/rig_charge/charge = charges[chargetype]
			if(charge.product_type == _R)

				var/chems_to_transfer = input_item.reagents.reagent_volumes[_R]

				if((charge.charges + chems_to_transfer) > max_reagent_volume)
					chems_to_transfer = max_reagent_volume - charge.charges

				charge.charges += chems_to_transfer
				input_item.reagents.remove_reagent(_R, chems_to_transfer)
				total_transferred += chems_to_transfer

				break

	if(total_transferred)
		to_chat(user, SPAN_NOTICE("You transfer [total_transferred] units into the suit reservoir."))
	else
		to_chat(user, SPAN_WARNING("None of the reagents seem suitable."))
	return TRUE

/obj/item/rig_module/chem_dispenser/engage(atom/target, mob/user)
	if(!..())
		return FALSE

	var/mob/living/carbon/human/H = holder.wearer

	if(!charge_selected)
		balloon_alert(user, "no chem selected!")
		return FALSE

	var/datum/rig_charge/charge = charges[charge_selected]

	if(!charge)
		return FALSE

	var/chems_to_use = 5
	if(charge.charges <= 0)
		balloon_alert(user, "out of chem!")
		return FALSE
	else if(charge.charges < chems_to_use)
		chems_to_use = charge.charges

	var/mob/living/carbon/target_mob
	if(target)
		if(istype(target,/mob/living/carbon))
			target_mob = target
		else
			return FALSE
	else
		target_mob = H

	if(!H.Adjacent(target_mob))
		to_chat(user, SPAN_WARNING("You are not close enough to inject them!"))
		return FALSE

	if(target_mob != user)
		to_chat(user, SPAN_NOTICE("You inject [target_mob.get_name_for(user)] with [chems_to_use] unit\s of [charge.display_name]."))

	if(!target_mob.incapacitated(INCAPACITATION_DISABLED))
		to_chat(target_mob, SPAN_NOTICE("<b>You feel a rushing in your veins as [chems_to_use] unit\s of [charge.display_name] [chems_to_use == 1 ? "is" : "are"] injected.</b>"))
	target_mob.reagents.add_reagent(charge.product_type, chems_to_use)

	charge.charges -= chems_to_use
	if(charge.charges < 0)
		charge.charges = 0

	playsound(src,'sound/items/reagent_containers/liquid/plastic_bottle_liquid_slosh1.ogg',25,1)

	return TRUE

/obj/item/rig_module/chem_dispenser/combat
	name = "combat chemical injector"
	desc = "A complex web of tubing and needles suitable for hardsuit use."

	charges = list(
		list("synaptizine",		"synaptizine",		/singleton/reagent/synaptizine,			30),
		list("hyperzine",		"hyperzine",		/singleton/reagent/hyperzine,			30),
		list("oxycomorphine",	"oxycomorphine",	/singleton/reagent/oxycomorphine,		30),
		list("nutrients",		"glucose",			/singleton/reagent/nutriment/glucose,	80)
		)

	interface_name = "combat chem dispenser"

	category = MODULE_LIGHT_COMBAT

/obj/item/rig_module/chem_dispenser/vaurca
	name = "vaurca combat chemical injector"
	desc = "A complex web of tubing and needles suitable for vaurcan hardsuit use."

	charges = list(
		list("synaptizine",		"synaptizine",		/singleton/reagent/synaptizine,		30),
		list("hyperzine",		"hyperzine",		/singleton/reagent/hyperzine,		30),
		list("oxycomorphine",	"oxycomorphine",	/singleton/reagent/oxycomorphine,	30),
		list("phoron",			"phoron",			/singleton/reagent/toxin/phoron,	60),
		list("kois",			"k'ois paste",		/singleton/reagent/kois,			80)
		)

	interface_name = "vaurca combat chem dispenser"

	category = MODULE_VAURCA

/obj/item/rig_module/chem_dispenser/offworlder
	name = "chemical injector"
	desc = "A complex web of tubing and needles suitable for hardsuit use."

	charges = list(
		list("dexalin",			"dexalin",			/singleton/reagent/dexalin,			5),
		list("inaprovaline",	"inaprovaline",		/singleton/reagent/inaprovaline,	5),
		list("RMT supplement",	"RMT supplement",	/singleton/reagent/rmt,				25),
		)

	interface_name = "chem dispenser"

	category = MODULE_GENERAL

/obj/item/rig_module/chem_dispenser/injector
	name = "mounted chemical injector"
	desc = "A complex web of tubing and a large needle suitable for hardsuit use."
	module_type = MODULETYPE_USABLE_ACTIVE
	construction_cost = list(MATERIAL_STEEL = 10000, MATERIAL_GLASS = 9250, MATERIAL_GOLD = 2500, MATERIAL_SILVER = 4250, MATERIAL_PHORON = 5500)
	construction_time = 400

	interface_name = "mounted chem injector"
	interface_desc = "Dispenses loaded chemicals directly into the wearer's (or adjacent target's) bloodstream. This variant is made to be extremely light and flexible."

	category = MODULE_MEDICAL

/obj/item/rig_module/chem_dispenser/injector/paramedic //downgraded version
	charges = list(
		list("tricordrazine",	"tricordrazine",	/singleton/reagent/tricordrazine,	40),
		list("perconol",		"perconol",			/singleton/reagent/perconol,		40),
		list("dexalin",			"dexalin",			/singleton/reagent/dexalin,			40),
		list("inaprovaline",	"inaprovaline",		/singleton/reagent/inaprovaline,	40)
		)

/obj/item/rig_module/voice
	name = "hardsuit voice synthesizer"
	desc = "A speaker box and sound processor."
	icon_state = "megaphone"
	module_type = MODULETYPE_TOGGLE
	disruptive = FALSE
	confined_use = TRUE

	interface_name = "voice synthesizer"
	interface_desc = "A flexible and powerful voice modulator system. Can mimic both names and accents."

	var/obj/item/voice_changer/voice_holder

	category = MODULE_SPECIAL

/obj/item/rig_module/voice/Initialize(mapload, ...)
	. = ..()

	voice_holder = new(src)
	voice_holder.active = 0

/obj/item/rig_module/voice/Destroy()
	QDEL_NULL(voice_holder)

	. = ..()

/obj/item/rig_module/voice/installed()
	..()
	holder.speech = src

/obj/item/rig_module/voice/get_configuration()
	. = ..()
	.["configure"] = add_ui_configuration(engage_string, "button", "Name: [voice_holder?.name], Accent: [voice_holder?.current_accent]")

/obj/item/rig_module/voice/configure_edit(key, value, user)
	switch(key)
		if("configure")
			engage(null, user)

/obj/item/rig_module/voice/engage(atom/target, mob/user)
	if(!..())
		return FALSE

	var/choice= tgui_input_list(user, "Would you like to set the name or accent for the synthesizer?", src, list("Set Name", "Set Accent"))

	if(!choice)
		return FALSE

	switch(choice)
		if("Set Name")
			var/raw_choice = sanitize(input(user, "Please enter a new name.") as text|null, MAX_NAME_LEN)
			if(!raw_choice)
				return FALSE
			voice_holder.voice = raw_choice
			message_user(user, SPAN_NOTICE("You set the synthesizer to mimic <b>[raw_choice]</b>."), SPAN_NOTICE("\The [user] set the speech synthesizer to mimic <b>[voice_holder.voice]</b>."))
		if("Set Accent")
			var/raw_choice = tgui_input_list(user, "Please choose an accent to mimick.", "Accent Mimicry", SSrecords.accents)
			if(!raw_choice)
				return FALSE
			voice_holder.current_accent = raw_choice
			message_user(user, SPAN_NOTICE("You set the synthesizer to mimic the [raw_choice] accent."), SPAN_NOTICE("\The [user] set the speech synthesizer the [raw_choice] accent."))
	return TRUE

/obj/item/rig_module/voice/activate(mob/user)
	if(!..())
		return
	voice_holder.active = TRUE
	message_user(user, SPAN_NOTICE("You enable the speech synthesizer. Name: [voice_holder?.name], Accent: [voice_holder?.current_accent]"), SPAN_NOTICE("\The [user] enables the speech synthesizer."))
	return TRUE

/obj/item/rig_module/voice/deactivate(mob/user)
	if(!..())
		return FALSE

	voice_holder.active = FALSE
	message_user(user, SPAN_NOTICE("You disable the speech synthesizer."), SPAN_NOTICE("\The [user] disables the speech synthesizer."))
	return TRUE

/obj/item/rig_module/maneuvering_jets
	name = "hardsuit maneuvering jets"
	desc = "A compact gas thruster system for a hardsuit."
	icon_state = "thrusters"
	module_type = MODULETYPE_TOGGLE
	disruptive = FALSE
	construction_cost = list(MATERIAL_STEEL = 15000, MATERIAL_GLASS = 4250, MATERIAL_SILVER = 4250, MATERIAL_URANIUM = 5250)
	construction_time = 300

	interface_name = "maneuvering jets"
	interface_desc = "An inbuilt EVA maneuvering system that runs off the hardsuit air supply."

	var/obj/item/tank/jetpack/rig/jets
	/// Do we have stabilizers? If yes the user won't move from inertia.
	var/stabilize = TRUE

	category = MODULE_GENERAL

/obj/item/rig_module/maneuvering_jets/Destroy()
	QDEL_NULL(jets)
	. = ..()

/obj/item/rig_module/maneuvering_jets/get_configuration()
	. = ..()
	.["stabilizers"] = add_ui_configuration("Stabilizers", "bool", stabilize)

/obj/item/rig_module/maneuvering_jets/configure_edit(key, value, mob/user)
	switch(key)
		if("stabilizers")
			if(engage(src, user))
				jets.toggle_rockets_stabilization(user)
				stabilize = jets.stabilization_on

/obj/item/rig_module/maneuvering_jets/activate(mob/user)
	if(!..())
		return FALSE
	if(!jets.on)
		jets.enable_jetpack(user)
		stabilize = jets.stabilization_on
	return TRUE

/obj/item/rig_module/maneuvering_jets/deactivate(mob/user)
	if(!..())
		return FALSE
	if(jets.on)
		jets.disable_jetpack(user)
	return TRUE

/obj/item/rig_module/maneuvering_jets/New()
	..()
	jets = new(src)
	stabilize = jets.stabilization_on

/obj/item/rig_module/maneuvering_jets/installed()
	..()
	jets.holder = holder

/obj/item/rig_module/maneuvering_jets/removed()
	..()
	jets.holder = null

/obj/item/rig_module/device/paperdispenser
	name = "hardsuit paper dispenser"
	desc = "Crisp sheets."
	icon_state = "paper"
	interface_name = "paper dispenser"
	interface_desc = "Dispenses warm, clean, and crisp sheets of paper."
	engage_string = "Dispense"
	device_type = /obj/item/paper_bin

	category = MODULE_GENERAL

/obj/item/rig_module/device/paperdispenser/engage(atom/target, mob/user)
	if(!..() || !device)
		return FALSE

	if(!target)
		device.attack_hand(user)
		return TRUE

/obj/item/rig_module/device/pen
	name = "mounted pen"
	desc = "For mecha John Hancocks."
	icon_state = "pen"
	module_type = MODULETYPE_USABLE
	interface_name = "mounted pen"
	interface_desc = "Signatures with style(tm)."
	engage_string = "Change color"
	device_type = /obj/item/pen/multi

	category = MODULE_GENERAL

/obj/item/rig_module/device/stamp
	name = "mounted internal affairs stamp"
	desc = "DENIED."
	module_type = MODULETYPE_USABLE
	icon_state = "stamp"
	interface_name = "mounted stamp"
	interface_desc = "Leave your mark."
	engage_string = "Toggle stamp type"
	var/iastamp
	var/deniedstamp

	category = MODULE_GENERAL

/obj/item/rig_module/device/stamp/Initialize()
	. = ..()

	iastamp = new /obj/item/stamp/internalaffairs(src)
	deniedstamp = new /obj/item/stamp/denied(src)
	device = iastamp

/obj/item/rig_module/device/stamp/Destroy()
	QDEL_NULL(iastamp)
	QDEL_NULL(deniedstamp)

	. = ..()

/obj/item/rig_module/device/stamp/engage(atom/target, mob/user)
	if(!..() || !device)
		return FALSE

	if(!target)
		if(device == iastamp)
			device = deniedstamp
			message_user(user, SPAN_NOTICE("You set \the [src] to the denied stamp."), SPAN_NOTICE("\The [user] set \the [src] to the denied stamp."))
		else if(device == deniedstamp)
			device = iastamp
			message_user(user, SPAN_NOTICE("You set \the [src] to the internal affairs stamp."), SPAN_NOTICE("\The [user] set \the [src] to the internal affairs stamp."))
		return TRUE

/obj/item/rig_module/device/decompiler
	name = "mounted matter decompiler"
	desc = "A drone matter decompiler reconfigured for hardsuit use."
	icon_state = "ewar"
	interface_name = "mounted matter decompiler"
	interface_desc = "Eats trash like no one's business."

	device_type = /obj/item/matter_decompiler

	category = MODULE_GENERAL

/obj/item/rig_module/actuators
	name = "leg actuators"
	desc = "A set of electromechanical actuators, for safe traversal of multilevelled areas."
	icon_state = "actuators"
	module_type = MODULETYPE_USABLE_ACTIVE
	interface_name = "leg actuators"
	interface_desc = "Allows you to fall from heights and dash up to <b>4</b> tiles at once. To jump onto ledges, stand adjacent and facing a climbable wall (one with a walkable turf above it), then target your own turf to rapidly climb to the turf above!"

	construction_cost = list(MATERIAL_STEEL=15000, MATERIAL_GLASS = 1250, MATERIAL_SILVER =5250)
	construction_time = 300

	disruptive = FALSE

	active_power_cost = 1
	use_power_cost = 20
	module_cooldown = 25

	/// Determines whether or not the actuators can do special combat oriented tasks,
	/// such as leaping faster, or grappling targets.
	var/combatType = 0
	/// Determines how far the actuators allow you to leap (radius, inclusive).
	var/leapDistance = 4
	category = MODULE_GENERAL

/obj/item/rig_module/actuators/combat
	name = "military grade leg actuators"
	desc = "A set of high-powered hydraulic actuators, for improved traversal of multilevelled areas."
	interface_name = "combat leg actuators"
	interface_desc = "Allows you to fall from heights and dash up to <b>7</b> tiles at once. To jump onto ledges, stand adjacent and facing a climbable wall (one with a walkable turf above it), \
	then target your own turf to <b>instantly</b> leap to the turf above! These leg actuators also let you aggressively lunge and grab people by targeting them directly with your dash ability. The actuators require <b>10 seconds</b> between leaps."
	combatType = 1
	leapDistance = 7

	use_power_cost = 50
	module_cooldown = 10 SECONDS // Longer than the three life ticks of knockdown from do_leap().

	category = MODULE_LIGHT_COMBAT

/obj/item/rig_module/actuators/get_configuration()
	. = ..()
	.["fall_damping"] = add_ui_configuration("Fall Damping", "bool", active)

/obj/item/rig_module/actuators/configure_edit(key, value, mob/user)
	switch(key)
		if("fall_damping")
			active = !active
			balloon_alert(user, "fall damping [active ? "active" : "inactive"]!")

/obj/item/rig_module/actuators/engage(atom/target, mob/user)
	if(!target)
		return TRUE

	var/mob/living/carbon/human/H = holder?.wearer
	if(!H || !user || !user.canClick() || !H.canClick())
		return FALSE
	if(H.throwing || (H.status_flags & LEAPING))
		to_chat(user, SPAN_WARNING("You are already leaping!"))
		return FALSE

	if (!isturf(H.loc))
		to_chat(user, SPAN_WARNING("You cannot leap out of your current location!"))
		return FALSE

	var/turf/T = get_turf(target)

	if (!T || T.density)
		to_chat(user, SPAN_WARNING("You cannot leap at solid walls!"))
		return FALSE

	// Saved, we need it more than 1 place.
	var/dist = max(get_dist(T, get_turf(H)), 0)

	if (dist)
		for (var/A in T)
			var/atom/aa = A
			if (combatType && ismob(aa))
				continue

			if (aa.density && !(aa.atom_flags & ATOM_FLAG_CHECKS_BORDER))
				to_chat(user, SPAN_WARNING("You cannot leap at a location with solid objects on it!"))
				return FALSE

	if (T.z != H.z || dist > leapDistance)
		to_chat(user, SPAN_WARNING("You cannot leap at such a distant object!"))
		return FALSE

	. = ..()
	if(!.)
		return FALSE

	// Resolve turf clicks to the actual victim before calling the mob-only grapple.
	if(combatType && dist)
		var/mob/living/leap_target = istype(target, /mob/living) ? target : locate(/mob/living) in T
		if(leap_target)
			. = H.do_leap(leap_target, leapDistance, FALSE)
			if(.)
				user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
			return .

	user.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)
	H.setClickCooldown(DEFAULT_ATTACK_COOLDOWN)

	// If dist -> horizontal leap. Otherwise, the user clicked the turf that they're
	// currently on. Which means they want to do a vertical leap upwards!
	if (dist)
		H.visible_message(SPAN_WARNING("\The [visual_actor(H)] leaps horizontally at \the [T]!"),
			SPAN_WARNING("You leap horizontally at \the [T]!"),
			SPAN_WARNING("You hear an electric <i>whirr</i> followed by a weighty thump!"))
		H.face_atom(T)
		H.throw_at(T, leapDistance, 1, spin = FALSE)
		return TRUE
	else
		var/turf/current_turf = get_turf(src)
		var/turf/simulated/open/TA = GET_TURF_ABOVE(current_turf)
		if (!istype(TA))
			to_chat(user, SPAN_WARNING("There is a ceiling above you that stop you from leaping upwards!"))
			return FALSE

		for (var/atom/A in TA)
			if (!A.CanPass(src, TA, 1.5, 0))
				to_chat(user, SPAN_WARNING("\The [A] blocks you!"))
				return FALSE

		var/turf/leapEnd = get_step(TA, H.dir)
		var/valid_climbable = is_valid_turf(leapEnd)
		if(!valid_climbable)
			to_chat(user, SPAN_WARNING("There is no valid ledge to scale ahead of you!"))
			return

		H.visible_message(SPAN_NOTICE("\The [visual_actor(H)] leaps up, out of view!"), SPAN_NOTICE("You leap up!"))

		// This setting is necessary even for combat type, to stop you from moving onto
		// the turf, falling back down, and then getting forcemoved to the final destination.
		TA.add_climber(H, CLIMBER_NO_EXIT)

		H.forceMove(TA)

		// Combat type actuators are better, they allow you to jump instantly onto
		// a ledge. Regular actuators make you have to climb the rest of the way.
		if (!combatType)
			H.visible_message(SPAN_NOTICE("\The [visual_actor(H)] starts pulling [H.get_pronoun("himself")] up onto the [valid_climbable]."), SPAN_NOTICE("You start pulling yourself up onto \the [valid_climbable]."))
			if (!do_after(H, 4 SECONDS))
				H.visible_message(SPAN_WARNING("\The [visual_actor(H)] is interrupted and falls!"), SPAN_DANGER("You are interrupted and fall back down!"))

				// Climbers will auto-fall if they exit the turf. This is for in case
				// something else interrupts them.
				if (H.loc == TA)
					TA.remove_climber(H)
					ADD_FALLING_ATOM(H)

				return TRUE

			H.visible_message(SPAN_NOTICE("\The [visual_actor(H)] finishes climbing onto \the [valid_climbable]."), SPAN_NOTICE("You finish climbing onto \the [valid_climbable]."))
		else
			H.visible_message(SPAN_WARNING("\The [visual_actor(H)] lands on \the [valid_climbable] with a heavy slam!"), SPAN_WARNING("You land on \the [valid_climbable] with a heavy thud!"))

		// open/Exited() removes from climbers.
		H.forceMove(leapEnd)
		return TRUE

/obj/item/rig_module/actuators/proc/is_valid_turf(var/turf/T)
	if(!T || istype(T, /turf/space) || T.density || T.contains_dense_objects())
		return null
	if(isopenturf(T))
		var/obj/structure/lattice/L = locate() in T
		if(L)
			return L.name
		var/turf/leapBelow = GET_TURF_BELOW(T)
		if(leapBelow.density)
			return leapBelow.name
		else if(T.contains_dense_objects())
			return "structure"
		else
			return null
	return T.name

/obj/item/rig_module/cooling_unit
	name = "mounted cooling unit"
	module_type = MODULETYPE_TOGGLE
	origin_tech = list(TECH_MAGNET = 2, TECH_MATERIAL = 2, TECH_ENGINEERING = 3)
	interface_name = "mounted cooling unit"
	interface_desc = "A heat sink with liquid cooled radiator."
	icon_state = "suitcooler"
	var/charge_consumption = 1
	var/max_cooling = 24
	var/thermostat = T20C

	category = MODULE_GENERAL

/obj/item/rig_module/cooling_unit/process()
	if(!active)
		return passive_power_cost

	var/mob/living/carbon/human/H = holder.wearer

	var/env_temp = get_environment_temperature()
	var/temp_adj = min(H.bodytemperature - max(thermostat, env_temp), max_cooling)

	if (temp_adj < 0.5)
		return passive_power_cost

	H.bodytemperature = max(T0C, H.bodytemperature - temp_adj)
	active_power_cost = round((temp_adj/max_cooling)*charge_consumption)

	return active_power_cost

/obj/item/rig_module/cooling_unit/proc/get_environment_temperature()
	if(ishuman(loc))
		var/mob/living/carbon/human/H = loc
		if(istype(H.loc, /obj/structure/machinery/atmospherics/unary/cryo_cell))
			var/obj/structure/machinery/atmospherics/unary/cryo_cell/C = H.loc
			return C.air_contents.temperature

	var/turf/T = get_turf(src)
	if(istype(T, /turf/space) || !isturf(T))
		return FALSE	//space has no temperature, this just makes sure the cooling unit works in space

	var/datum/gas_mixture/environment = T.return_air()
	if(!environment)
		return FALSE

	return environment.temperature

/obj/item/rig_module/boring
	name = "burrowing lasers"
	desc = "A set of precise boring lasers designed to carve a hole beneath the user."
	icon_state = "actuators"
	interface_name = "boring laser"
	interface_desc = "Allows you to burrow to the z-level below."
	module_type = MODULETYPE_USABLE

	disruptive = 1

	use_power_cost = 5
	module_cooldown = 25

	category = MODULE_VAURCA

/obj/item/rig_module/boring/engage(atom/target, mob/user)
	if (!..())
		return FALSE

	playsound(src,'sound/magic/lightningbolt.ogg',60,1)
	var/turf/T = get_turf(holder.wearer)
	if(istype(T, /turf/simulated))
		if(istype(T, /turf/simulated/mineral) || istype(T, /turf/simulated/wall))
			T.ChangeTurf(T.baseturf)
		else
			T.ChangeTurf(/turf/space)
	return TRUE

GLOBAL_LIST_EMPTY(lattice_users)

/obj/item/rig_module/lattice
	name = "neural lattice"
	desc = "A probing mind collar that synchronizes the subject's pain receptors with all other neural lattices on the local grid."
	icon_state = "actuators"
	interface_name = "neural lattice"
	interface_desc = "Synchronize neural lattice to reduce pain."
	module_type = MODULETYPE_USABLE

	disruptive = FALSE

	module_type = MODULETYPE_TOGGLE
	confined_use = TRUE

	category = MODULE_VAURCA

/obj/item/rig_module/lattice/activate()
	if (!..())
		return FALSE

	var/mob/living/carbon/human/H = holder.wearer
	to_chat(H, SPAN_NOTICE("Neural lattice engaged. Pain receptors altered."))
	GLOB.lattice_users.Add(H)

/obj/item/rig_module/lattice/deactivate()
	if (!..())
		return FALSE

	var/mob/living/carbon/human/H = holder.wearer
	to_chat(H, SPAN_NOTICE("Neural lattice disengaged. Pain receptors restored."))
	GLOB.lattice_users.Remove(H)

/obj/item/rig_module/foam_sprayer
	name = "mounted foam sprayer"
	desc = "A shoulder-mounted metal foam sprayer."
	module_type = MODULETYPE_USABLE_ACTIVE
	icon_state = "actuators"

	suit_overlay_active = "mounted-gun"

	interface_name = "integrated foam sprayer"
	interface_desc = "Projects a line of metal foam where the user selects."

	use_power_cost = 150

	var/spray_distance = 5

	category = MODULE_GENERAL

/obj/item/rig_module/foam_sprayer/engage(atom/target, mob/user)
	if(!..())
		return FALSE

	if(!target)
		return FALSE

	target = get_turf(target)
	holder.wearer.visible_message("<b>[visual_actor(user)]</b> sprays metal foam at \the [visual_actor(target)]!", SPAN_NOTICE("You spray metal foam at \the [visual_actor(target)]."))
	var/list/turf_list = getline(user, get_turf(target))
	turf_list -= turf_list[1] // remove the tile we're on
	var/counter = spray_distance
	var/turf/previous_turf
	for(var/t in turf_list)
		var/turf/T = t
		if(!counter)
			break
		if(T.contains_dense_objects() || istype(T, /turf/space))
			break
		if(previous_turf && LinkBlocked(previous_turf, T))
			break
		if(counter == spray_distance)
			new /obj/effect/effect/foam/spray/initial(t, TRUE)
		else
			new /obj/effect/effect/foam/spray(t, TRUE)
		counter--
		previous_turf = T
		sleep(1)
	return TRUE

/obj/item/rig_module/recharger
	name = "weapon recharge module"
	desc = "A specialised power cable designed to connect an energy weapon to a hardsuit's power supply."
	module_type = MODULETYPE_TOGGLE
	icon_state = "powersink"
	interface_name = "integrated weapon recharger"
	interface_desc = "Can connect to an energy weapon, recharging it off the hardsuit's power supply. Drag the weapon onto the hardsuit control module to connect it."
	category = MODULE_LIGHT_COMBAT
	disruptive = FALSE
	confined_use = TRUE
	/// The gun charging off our hardsuit
	var/obj/item/gun/energy/connected

/obj/item/rig_module/recharger/engage(atom/target, mob/user)
	if (!..())
		return FALSE

	if(!connected)
		to_chat(user, SPAN_NOTICE("\The [src] does not have a connected energy weapon to charge!"))
		return FALSE

	if(!active)
		balloon_alert(user, "module inactive!")
		return FALSE

	to_chat(user, SPAN_NOTICE("\The [connected] is now connected to your hardsuit power supply. Deactivate this module to disconnect it."))
	return TRUE

/obj/item/rig_module/recharger/deactivate(mob/user)
	if (!..())
		return FALSE
	if(connected)
		balloon_alert(user, "[connected] disconnected!")
		connected.disconnect()


	return TRUE
