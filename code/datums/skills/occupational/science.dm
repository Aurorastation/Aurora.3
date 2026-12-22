/singleton/skill/research
	name = "Research"
	description = "\[MENTAL SKILL\] The Research skill governs your ability to conduct scientific research, iterate on designs in R&D and unlock the secrets of the universe. Currently only implemented for modular lasers. "
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_TRAINED
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_SCIENCE
	component_type = RESEARCH_SKILL_COMPONENT

/singleton/skill/xenobotany
	name = "Xenobotany"
	description = "\[MENTAL SKILL\] Xenobotany is the scientific study, genetic sequencing, and directed modification of alien and domestic flora. " \
		+ "Ranks in this skill improve your efficiency with genetic extraction and bioballistic splicing machinery, decode obfuscated plant gene masks, " \
		+ "bias plant mutations and floral somatorays toward favorable traits, enhance Plant Analyzer and field inspection readouts, " \
		+ "and allow you to safely sample and combat hazardous or invasive flora."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_TRAINED
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_SCIENCE
	component_type = XENOBOTANY_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no knowledge of Xenobotany.",
		SKILL_LEVEL_FAMILIAR = "You have a passing experience with Xenobotany.<br>" \
			+ " - You cause less genetic degradation in the Lysis-Isolation Centrifuge and suffer lower failure chances and decay in the Bioballistic Delivery System.<br>" \
			+ " - You can calibrate the Floral Somatoray's targeted gene selector, and your somatoray shots have a 30% chance (up from 20%) to take effect.<br>" \
			+ " - Mutations you induce via somatorays or mutagenic reagents never cause withering plant cancer and have a 25% chance (up from 15%) to trigger subspecies shifts.<br>" \
			+ " - Taking tissue samples from trays, vines, or wild exoplanet flora deals less damage to the plant and preserves wild flora.<br>" \
			+ " - Plant Analyzers can scan wild exoplanet flora and spreading vines, displaying exact numerical tolerance profiles and live tray diagnostics.<br>" \
			+ " - Examining trays, seed packets, produce, and wild flora reveals exact health, toxin/weed/pest levels, potency, genetic decay, and hazard warnings.<br>" \
			+ " - You have a 50% chance to avoid stings, thorns, and spore releases when handling or harvesting hazardous plants, a 25% chance to evade lashing vine tendrils, +25% chance (up to 80%) to free entangled victims, +25% damage against spreading vines, +10% melee damage against hostile plant fauna, and harvest one additional part when butchering plant fauna.",
		SKILL_LEVEL_TRAINED = "You have formal training and laboratory experience in Xenobotany.<br>" \
			+ " - You decode the 6 foundational/agronomic gene masks (Pigment, Environment, Hardiness, Vigour, Diet, and Metabolism) in the Centrifuge, Bioballistic Editor, Floral Somatoray, and on flora data disks.<br>" \
			+ " - You further reduce Centrifuge degradation, Bioballistic splicing failure/decay, and the Yield/Endurance penalty when splicing Biochemistry genes.<br>" \
			+ " - Your Floral Somatoray shots have a 45% chance to take effect, yield rays grant greater bonus yield, and mutations you induce bias trait rolls positively with a 35% subspecies shift chance.<br>" \
			+ " - Plant Analyzers reveal the full Genetic Chemical Synthesis Profile of unplanted seeds and growing plants, exact gas consumption/exudation types, and specific mutant subspecies names.<br>" \
			+ " - Examining seed packets reveals Potency, Yield, Endurance, Maturation/Production, and genetic hazard warnings by sight.<br>" \
			+ " - Harvesting wild exoplanet flora has a 50% chance to salvage a viable seed packet alongside the produce.<br>" \
			+ " - You safely handle stinging/thorny produce barehanded, harvest sporous plants without triggering spore clouds, have an 80% chance to avoid thorns when stepping over vines, a 50% chance to evade lashing vine tendrils, +50% chance (up to 80%) to free entangled victims, +50% damage against spreading vines, +15% melee damage against hostile plant fauna, and harvest two additional parts when butchering plant fauna.",
		SKILL_LEVEL_PROFESSIONAL = "You have extensive experience and academic mastery in Xenobotany.<br>" \
			+ " - You automatically decode all 12 obfuscated plant gene masks across all xenobotany machinery, disks, and tools, and examining flora data disks reveals their exact encoded trait values.<br>" \
			+ " - You suffer minimal genome degradation in the Centrifuge and Bioballistic Editor, and suffer zero Yield, Endurance, or gas output loss when splicing Biochemistry genes.<br>" \
			+ " - Your Floral Somatoray shots have a 60% chance to take effect, and mutations you induce strongly bias traits upward with a 45% subspecies shift chance.<br>" \
			+ " - Plant Analyzers append a complete Decoded Gene Locus Reference table that can be printed for the laboratory, and examining produce or wild flora identifies the exact chemicals they contain.<br>" \
			+ " - Taking tissue samples never exhausts a plant and has a 25% chance to divide the cutting into a second bonus seed packet; harvesting wild exoplanet flora always salvages a seed packet.<br>" \
			+ " - You have a 75% chance (up to 80%) to evade lashing vine tendrils while mobile, +75% chance (up to 80%) to free entangled victims from vines, deal +75% damage against spreading vines, deal +20% melee damage against hostile plant fauna, and harvest three additional parts when butchering plant fauna.",
	)

/singleton/skill/archaeology
	name = "Xenoarchaeology"
	description = "\[MENTAL SKILL\] Xenoarchaeology is the study, excavation, and analysis of ancient alien relics, geological strata, and anomalous phenomena. " \
		+ "Ranks in this skill improve your speed and precision when excavating or mining, enhance the information gleaned from xenoarchaeological scanners and lab equipment, " \
		+ "and provide situational bonuses when handling anomalies, relics, mineral deposits, and expedition site traps."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_TRAINED
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_SCIENCE
	component_type = ARCHAOLOGY_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no knowledge of Xenoarchaeology.",
		SKILL_LEVEL_FAMILIAR = "You have a passing experience with Xenoarchaeology and geology.<br>" \
			+ " - You excavate and measure rock faces, boulders, and asteroid soil 15% faster.<br>" \
			+ " - Examining mineral deposits reveals if something is buried within the rock strata.<br>" \
			+ " - You have a +15% chance to harvest bonus ore from mineral deposits, and a 40% chance (up from 15%) to preserve unexcavated artifact boulders when mining.<br>" \
			+ " - Delicate finds are 15% less likely to crumble without a suspension field, and strange rocks are less likely to crumble when struck.<br>" \
			+ " - You gain +5% passive Anomaly Protection and halve the chance of accidentally triggering touch artifacts when bumping them.<br>" \
			+ " - Examining excavated relics, mounds, and sarcophagi warns you of rigged power cells, buried mines, booby traps, and anomalous properties.<br>" \
			+ " - You gain a +5% situational bonus to trap disarming and landmine defusal (5% faster), and have a chance to spot and avoid traps and tripwires when walking.",
		SKILL_LEVEL_TRAINED = "You have formal training and field experience in Xenoarchaeology.<br>" \
			+ " - You excavate and measure rock faces, boulders, and asteroid soil 30% faster.<br>" \
			+ " - Precision picks automatically stop and warn you before over-excavating a buried find or collapsing a boulder.<br>" \
			+ " - You have a +30% chance to harvest bonus ore from mineral deposits, and a 65% chance to preserve unexcavated artifact boulders when mining.<br>" \
			+ " - Delicate finds are 40% less likely to crumble without a suspension field, and strange rocks never crumble when struck.<br>" \
			+ " - Depth scanners display the exact Suspension Field type required, and Alden-Saraspova counters indicate the direction to the nearest artifact with no distance noise.<br>" \
			+ " - The Anomaly Analyzer and Radiocarbon Spectrometer complete scans 25% faster when you initiate them.<br>" \
			+ " - You gain +10% passive Anomaly Protection and never accidentally trigger touch artifacts when bumping them bare-handed.<br>" \
			+ " - You have a high chance to spot and avoid traps and mines while moving, gain a +10% situational bonus to trap disarming and landmine defusal (10% faster, including defusing standstill mines beneath your own feet), safely unprime buried mines when digging open mounds, and disarm sarcophagus traps.",
		SKILL_LEVEL_PROFESSIONAL = "You have extensive experience and academic mastery in Xenoarchaeology.<br>" \
			+ " - Grants the <b>Survey for Traps</b> active ability, scanning your full visual range to highlight nearby landmines, tripwires, concealed punji traps, and booby-trapped sarcophagi on screen by type and uncovering hidden traps.<br>" \
			+ " - You excavate and measure rock faces, boulders, and asteroid soil 50% faster.<br>" \
			+ " - You automatically estimate exact excavation depth when examining or using precision picks on rock faces and boulders without needing a measuring tape.<br>" \
			+ " - You have a +45% chance to harvest bonus ore from mineral deposits, and a 90% chance to preserve unexcavated artifact boulders when mining.<br>" \
			+ " - Delicate finds are 65% less likely to crumble without a suspension field, and finds extracted within the clearance zone are always extracted cleanly.<br>" \
			+ " - Depth scanners reveal the true excavation depth of boulders and whether they contain an artifact.<br>" \
			+ " - The Anomaly Analyzer scans 50% faster, detects dormant secondary effects, and identifies exact activation stimuli.<br>" \
			+ " - The Radiocarbon Spectrometer scans 50% faster and suffers 50% less vacuum seal degradation.<br>" \
			+ " - You gain +15% passive Anomaly Protection, never trip on tripwires, have a 90% chance while walking (50% while running) to avoid stepping on traps or mines, and gain a +15% situational bonus to trap disarming and landmine defusal (15% faster).",
	)

/singleton/skill/xenobiology
	name = "Xenobiology"
	description = "\[MENTAL SKILL\] Xenobiology is the study of the research and cataloguing of alien lifeforms. It is necessary not only for the proper detailing of \
		alien creatures, but also for their processing, such as with slimes. " \
		+ "Having this skill at least at the \"Trained\" rank is required to extract cores from slimes. " \
		+ "Ranks in this skill improve slime husbandry, core extraction, xenofauna containment and sampling, and cross-species surgery."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_PROFESSIONAL
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_SCIENCE
	component_type = XENOBIOLOGY_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no knowledge of Xenobiology.",
		SKILL_LEVEL_FAMILIAR = "You have a passing experience with Xenobiology.<br>" \
			+ " - You can recognize what a few wires do in xenobiological sciences hardware by sight.<br>" \
			+ " - Feeding slimes builds friendship faster, slimes obey your voice commands at lower friendship, and you are +15% more likely to wrestle feeding slimes off.<br>" \
			+ " - Examining slimes reveals their hunger, growth readiness, and agitation state.<br>" \
			+ " - You operate Slime Core Extractors and Stasis Cages 15% faster, and Docilers recharge 15% faster.<br>" \
			+ " - You collect +1 bonus reagent unit when milking xenofauna, +5 bonus tissue volume when sampling fauna, +10% melee damage against Xenofauna, and +1 additional part when butchering Xenofauna.<br>" \
			+ " - You are +2.5% more likely to succeed and 5% faster when performing surgery on a patient of a different species.",
		SKILL_LEVEL_TRAINED = "You have a moderate experience with Xenobiology.<br>" \
			+ " - You can recognize what several wires do in xenobiological sciences hardware by sight, and can manually extract cores from dead slimes.<br>" \
			+ " - You can soothe agitated non-rabid slimes on help intent, command slimes to stop without losing friendship, and wrestle feeding slimes off +30% more reliably.<br>" \
			+ " - Slime Scanners display exact core counts, discipline, agitation, and bonded friend counts.<br>" \
			+ " - You operate Slime Core Extractors and Stasis Cages 30% faster, have a 10% chance to recover an extra slime core, gain +1 bonus use from Extract Enhancers, and Docilers recharge 30% faster.<br>" \
			+ " - You collect +2 bonus reagent units when milking xenofauna, +10 bonus tissue volume when sampling fauna, +15% melee damage against Xenofauna, and +2 additional parts when butchering Xenofauna.<br>" \
			+ " - You are +5% more likely to succeed and 10% faster when performing surgery on a patient of a different species.",
		SKILL_LEVEL_PROFESSIONAL = "You have extensive experience with Xenobiology.<br>" \
			+ " - Grants the <b>Bond / Command Xenofauna</b> active ability, allowing you to bond with one subdued or dociled tameable xenofauna creature as a defensive companion that follows your orders.<br>" \
			+ " - You can recognize what many wires do in xenobiological sciences hardware by sight.<br>" \
			+ " - Slimes you feed gain +2 bonus friendship, never lose friendship with you while starving, and you wrestle feeding slimes off +45% more reliably.<br>" \
			+ " - Slime Scanners display raw mutation chance and body temperature safety margins.<br>" \
			+ " - You operate Slime Core Extractors and Stasis Cages 45% faster, have a 25% chance to recover an extra slime core, gain +2 bonus uses from Extract Enhancers, and Docilers recharge 50% faster.<br>" \
			+ " - You collect +3 bonus reagent units when milking xenofauna, +15 bonus tissue volume when sampling fauna, +20% melee damage against Xenofauna, and +3 additional parts (plus bonus products) when butchering Xenofauna.<br>" \
			+ " - You are +7.5% more likely to succeed and 15% faster when performing surgery on a patient of a different species.",
	)
