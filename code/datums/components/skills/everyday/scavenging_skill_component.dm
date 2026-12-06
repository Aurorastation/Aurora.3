/datum/component/skill/scavenging
	/// Reduction in trash pile search time per rank above Unfamiliar.
	var/search_speedup_per_rank = 2 SECONDS
	/// Percentage increase to base item find chance per rank above Unfamiliar.
	var/find_chance_per_rank = 10
	/// Percentage reduction to failed-search injury chance per rank above Unfamiliar.
	var/injury_chance_reduction_per_rank = 5
	/// Percentage chance to find a bonus item per rank above Unfamiliar.
	var/bonus_item_chance_per_rank = 15
	/// Cached personalized bonus loot table built on first trash pile search.
	var/list/personalized_bonus_loot

	/// Mapping of occupational skill component types to weighted lists of bonus items.
	var/static/list/occupational_loot_tables = list(
		// Engineering
		ELECTRICAL_ENGINEERING_SKILL_COMPONENT = list(
			/obj/item/stack/cable_coil = 6,
			/obj/item/cell = 4,
			/obj/item/cell/high = 3,
			/obj/item/cell/super = 1,
			/obj/item/screwdriver = 3,
			/obj/item/wirecutters = 3,
			/obj/item/multitool = 2,
			/obj/item/airlock_electronics = 2,
			/obj/item/airlock_electronics/secure = 1,
			/obj/item/stock_parts/capacitor = 2,
		),
		MECHANICAL_ENGINEERING_SKILL_COMPONENT = list(
			/obj/item/stack/material/steel = 6,
			/obj/item/stack/rods = 5,
			/obj/item/stack/material/glass = 4,
			/obj/item/stack/material/plasteel = 2,
			/obj/item/wrench = 2,
			/obj/item/crowbar = 2,
			/obj/item/weldingtool = 2,
			/obj/item/extinguisher/mini = 2,
			/obj/item/storage/belt/utility = 1,
		),
		ATMOSPHERICS_SYSTEMS_SKILL_COMPONENT = list(
			/obj/item/wrench = 4,
			/obj/item/analyzer = 4,
			/obj/item/stack/material/steel = 4,
			/obj/item/stack/material/glass/reinforced = 3,
			/obj/item/crowbar = 2,
			/obj/item/tank/emergency_oxygen/engi = 3,
			/obj/item/tank/emergency_oxygen/double = 1,
			/obj/item/extinguisher/mini = 2,
		),
		REACTOR_SYSTEMS_SKILL_COMPONENT = list(
			/obj/item/clothing/glasses/meson = 3,
			/obj/item/geiger = 3,
			/obj/item/geiger/dosimeter = 2,
			/obj/item/stack/material/lead = 4,
			/obj/item/cell/high = 2,
			/obj/item/cell/super = 1,
			/obj/item/stack/material/deuterium = 1,
		),
		// Medical
		MEDICINE_SKILL_COMPONENT = list(
			/obj/item/stack/medical/bruise_pack = 5,
			/obj/item/stack/medical/ointment = 5,
			/obj/item/stack/medical/splint = 3,
			/obj/item/stack/medical/advanced/bruise_pack = 2,
			/obj/item/stack/medical/advanced/ointment = 2,
			/obj/item/healthanalyzer = 2,
			/obj/item/reagent_containers/hypospray/autoinjector/pouch_auto/inaprovaline = 2,
			/obj/item/bodybag = 2,
			/obj/item/clothing/glasses/hud/health = 1,
		),
		SURGERY_SKILL_COMPONENT = list(
			/obj/item/stack/medical/bruise_pack = 4,
			/obj/item/stack/medical/advanced/bruise_pack = 2,
			/obj/item/surgery/scalpel = 2,
			/obj/item/surgery/hemostat = 2,
			/obj/item/surgery/retractor = 2,
			/obj/item/surgery/cautery = 2,
			/obj/item/stack/nanopaste = 1,
			/obj/item/bodybag/cryobag = 1,
		),
		PHARMACOLOGY_SKILL_COMPONENT = list(
			/obj/item/reagent_containers/syringe = 5,
			/obj/item/reagent_containers/glass/beaker = 4,
			/obj/item/reagent_containers/glass/beaker/vial = 4,
			/obj/item/reagent_containers/pill/pouch_pill/inaprovaline = 3,
			/obj/item/reagent_containers/pill/pouch_pill/dylovene = 3,
			/obj/item/reagent_containers/pill/pouch_pill/dexalin = 2,
			/obj/item/storage/pill_bottle/antitox = 1,
			/obj/item/storage/pill_bottle/bicaridine = 1,
			/obj/item/reagent_containers/hypospray/autoinjector/pouch_auto/dylovene = 2,
		),
		ANATOMY_SKILL_COMPONENT = list(
			/obj/item/stack/medical/bruise_pack = 5,
			/obj/item/stack/medical/splint = 4,
			/obj/item/stack/medical/ointment = 3,
			/obj/item/healthanalyzer = 2,
			/obj/item/reagent_containers/hypospray/autoinjector/pouch_auto/adrenaline = 2,
			/obj/item/clothing/glasses/hud/health = 1,
		),
		FORENSICS_SKILL_COMPONENT = list(
			/obj/item/evidencebag = 5,
			/obj/item/forensics/slide = 4,
			/obj/item/forensics/sample_kit = 3,
			/obj/item/evidencebag/sample = 3,
			/obj/item/measuring_tape = 2,
		),
		// Operations
		ROBOTICS_SKILL_COMPONENT = list(
			/obj/item/stack/cable_coil = 5,
			/obj/item/stack/material/steel = 4,
			/obj/item/flash = 3,
			/obj/item/stock_parts/manipulator = 3,
			/obj/item/stock_parts/scanning_module = 3,
			/obj/item/cell = 2,
			/obj/item/stack/nanopaste = 2,
			/obj/item/robot_parts/robot_component/actuator = 1,
			/obj/item/robot_parts/robot_component/camera = 1,
			/obj/item/robot_parts/robot_component/diagnosis_unit = 1,
		),
		PILOT_SPACECRAFT_SKILL_COMPONENT = list(
			/obj/item/flashlight/flare = 5,
			/obj/item/cell/device = 4,
			/obj/item/crowbar = 3,
			/obj/item/analyzer = 2,
			/obj/item/tank/emergency_oxygen = 3,
			/obj/item/pinpointer = 1,
		),
		PILOT_MECHS_SKILL_COMPONENT = list(
			/obj/item/weldingtool = 4,
			/obj/item/wrench = 4,
			/obj/item/stack/cable_coil = 4,
			/obj/item/cell/mecha = 2,
			/obj/item/robot_parts/robot_component/armor/mech = 1,
			/obj/item/robot_parts/robot_component/jetpack = 1,
		),
		CONDITIONING_SKILL_COMPONENT = list(
			/obj/item/crowbar = 4,
			/obj/item/flashlight/flare = 4,
			/obj/item/stack/rods = 4,
			/obj/item/stack/material/steel = 3,
			/obj/item/crowbar/hydraulic_rescue_tool = 1,
			/obj/item/extinguisher/mini = 2,
		),
		// Science
		RESEARCH_SKILL_COMPONENT = list(
			/obj/item/stock_parts/capacitor = 4,
			/obj/item/stock_parts/matter_bin = 4,
			/obj/item/stock_parts/micro_laser = 4,
			/obj/item/stock_parts/scanning_module = 4,
			/obj/item/stock_parts/manipulator = 4,
			/obj/item/stock_parts/console_screen = 3,
			/obj/item/stock_parts/capacitor/adv = 1,
			/obj/item/stock_parts/matter_bin/adv = 1,
			/obj/item/stock_parts/micro_laser/high = 1,
			/obj/item/disk/data = 2,
		),
		XENOBOTANY_SKILL_COMPONENT = list(
			/obj/item/seeds/random = 8,
			/obj/item/wirecutters/clippers = 3,
			/obj/item/analyzer/plant_analyzer = 2,
			/obj/item/reagent_containers/spray/plantbgone = 2,
		),
		XENOBIOLOGY_SKILL_COMPONENT = list(
			/obj/item/reagent_containers/syringe = 4,
			/obj/item/reagent_containers/glass/beaker = 4,
			/obj/item/reagent_containers/food/snacks/monkeycube/wrapped = 3,
			/obj/item/slime_extract/grey = 2,
			/obj/item/slime_extract/metal = 1,
			/obj/item/slime_extract/orange = 1,
			/obj/item/slime_extract/yellow = 1,
			/obj/item/cell/slime = 1,
		),
		ARCHAOLOGY_SKILL_COMPONENT = list(
			/obj/item/evidencebag = 4,
			/obj/item/forensics/sample_kit = 3,
			/obj/item/pickaxe/brush = 3,
			/obj/item/pickaxe/hand = 3,
			/obj/item/measuring_tape = 3,
			/obj/item/ano_scanner = 2,
			/obj/item/depth_scanner = 2,
			/obj/item/core_sampler = 2,
			/obj/item/beacon_locator = 1,
			/obj/item/storage/bag/fossils = 2,
		),
	)

/datum/component/skill/scavenging/Initialize(level)
	. = ..()
	if(!parent)
		return

	RegisterSignal(parent, COMSIG_TRASH_PILE_SEARCH, PROC_REF(modify_search), override = TRUE)
	RegisterSignal(parent, COMSIG_TRASH_PILE_SEARCHED, PROC_REF(on_trash_pile_searched), override = TRUE)

/datum/component/skill/scavenging/Destroy(force)
	if(!parent)
		return ..()

	UnregisterSignal(parent, COMSIG_TRASH_PILE_SEARCH)
	UnregisterSignal(parent, COMSIG_TRASH_PILE_SEARCHED)
	return ..()

/datum/component/skill/scavenging/proc/modify_search(mob/owner, atom/pile, search_time, find_chance, injury_chance, list/modifiers)
	SIGNAL_HANDLER
	if(!personalized_bonus_loot)
		build_personalized_loot(owner, pile)
	var/ranks_above_unfamiliar = max(skill_level - SKILL_LEVEL_UNFAMILIAR, 0)
	var/time_reduction = search_speedup_per_rank * ranks_above_unfamiliar
	var/find_bonus = find_chance_per_rank * ranks_above_unfamiliar
	var/injury_reduction = injury_chance_reduction_per_rank * ranks_above_unfamiliar
	var/bonus_chance = bonus_item_chance_per_rank * ranks_above_unfamiliar
	*search_time = max(*search_time - time_reduction, 1 SECOND)
	*find_chance = min(*find_chance + find_bonus, 100)
	*injury_chance = *injury_chance - injury_reduction
	if(modifiers && ranks_above_unfamiliar > 0)
		modifiers += "Scavenging (-[round(time_reduction / (1 SECOND), 0.1)]s, +[find_bonus]% find, -[injury_reduction]% injury, +[bonus_chance]% bonus item)"

/// Handles rolling for and granting a bonus item after a successful trash pile search.
/datum/component/skill/scavenging/proc/on_trash_pile_searched(mob/living/owner, atom/pile, obj/item/found_item)
	SIGNAL_HANDLER
	if(!istype(owner))
		return
	var/ranks_above_unfamiliar = max(skill_level - SKILL_LEVEL_UNFAMILIAR, 0)
	var/bonus_chance = bonus_item_chance_per_rank * ranks_above_unfamiliar
	if(bonus_chance <= 0 || !prob(bonus_chance))
		return
	var/datum/element/searchable/trash_pile/trash_ele = SSdcs.GetElement(list(/datum/element/searchable/trash_pile))
	var/obj/item/bonus_item = get_bonus_item() || trash_ele?.produce_item(pile)
	if(bonus_item)
		owner.put_in_hands(bonus_item)
		to_chat(owner, SPAN_NOTICE("Your scavenging skills help you spot \a [bonus_item] as well!"))

/// Merges weighted item entries from source into target, scaling weights by weight_multiplier.
/datum/component/skill/scavenging/proc/merge_weighted_list(list/target, list/source, weight_multiplier = 1)
	for(var/path in source)
		var/added_weight = source[path] * weight_multiplier
		if(path in target)
			target[path] += added_weight
		else
			target[path] = added_weight

/// Generates and caches a personalized bonus loot list combining trash pile lists and relevant occupational skill lists.
/datum/component/skill/scavenging/proc/build_personalized_loot(mob/owner, atom/pile)
	personalized_bonus_loot = list()
	var/datum/element/searchable/trash_pile/trash_ele = SSdcs.GetElement(list(/datum/element/searchable/trash_pile))
	if(trash_ele)
		merge_weighted_list(personalized_bonus_loot, trash_ele.alpha_loot)
		merge_weighted_list(personalized_bonus_loot, trash_ele.beta_loot)

	if(!owner)
		return

	for(var/skill_comp in occupational_loot_tables)
		var/level = GET_SKILL_LEVEL(owner, skill_comp)
		if(level >= SKILL_LEVEL_FAMILIAR)
			var/rank_multiplier = 2 * (level - SKILL_LEVEL_UNFAMILIAR)
			merge_weighted_list(personalized_bonus_loot, occupational_loot_tables[skill_comp], rank_multiplier)

/// Selects and spawns a bonus item from the cached personalized loot list, ensuring stacks are partial.
/datum/component/skill/scavenging/proc/get_bonus_item()
	if(!length(personalized_bonus_loot))
		return null

	var/chosen_path = pickweight(personalized_bonus_loot)
	if(ispath(chosen_path, /obj/item/stack))
		var/obj/item/stack/stack_proto = chosen_path
		var/partial_cap = min(5, max(1, initial(stack_proto.max_amount) - 1))
		return new chosen_path(null, rand(1, partial_cap))
	return new chosen_path()
