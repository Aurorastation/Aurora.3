/singleton/skill/electrical_engineering
	name = "Electrical Engineering"
	description = "\[MENTAL SKILL\] Electrical engineering covers usage and maintenance of various electrical systems, such as wiring. Also helps with quickly using emitters."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_FAMILIAR
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_ENGINEERING
	required = TRUE
	component_type = ELECTRICAL_ENGINEERING_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no experience working with electrical systems." \
			+ " - (With Unfamiliar Reactors System experience) It takes you an extra 6 seconds to activate an emitter.",
		SKILL_LEVEL_FAMILIAR = "You have some experience working with electrical systems, though are not formally trained.<br>" \
			+ " - (If higher than Reactor Systems' rank) It takes you an extra 4.5 seconds to activate an emitter.<BR>" \
			+ " - You can use a power cell to attempt emergency power bypasses on piloting consoles when they're unpowered.<br>" \
			+ " - You can recognize what a few wires do in electrical devices by sight.<br>" \
			+ " - You are 2.5% more likely to succeed when performing surgeries on an IPC.<br>" \
			+ " - You can perform surgeries 5% faster on an IPC.",
		SKILL_LEVEL_TRAINED = "You have formal training in electrical engineering concepts, equivalent to a Bachelor's Degree.<br>" \
			+ " - (If higher than Reactor Systems' rank) It takes you an extra 3 seconds to activate an emitter.<BR>" \
			+ " - You can use a power cell to attempt emergency power bypasses on piloting consoles when they're unpowered.<br>" \
			+ " - You can recognize what several wires do in electrical devices by sight.<br>" \
			+ " - You are 5% more likely to succeed when performing surgeries on an IPC.<br>" \
			+ " - You can perform surgeries 10% faster on an IPC.",
		SKILL_LEVEL_PROFESSIONAL = "You have many years of training in electrical related Engineering concepts, equivalent to a Master's Degree or better.<br>" \
			+ " - It takes you no extra time to use an emitter.<BR>" \
			+ " - You can use a power cell to attempt emergency power bypasses on piloting consoles when they're unpowered.<BR>" \
			+ " - You can recognize what many wires do in electrical devices by sight.<br>" \
			+ " - You can Alt-Click electrical machinery with a multitool to tune it: SMES/battery racks (capacity or I/O), rechargers/cell chargers (efficiency or power draw), exosuit docks (charge or repair speed), shield capacitors/generators, tesla coils (+20% absorption), and gravity generators (-20% active power draw).<br>" \
			+ " - You are 7.5% more likely to succeed when performing surgeries on an IPC.<br>" \
			+ " - You can perform surgeries 15% faster on an IPC." \
	)

/singleton/skill/mechanical_engineering
	name = "Mechanical Engineering"
	description = "\[PHYSICAL & MENTAL SKILL\] Mechanical engineering has to do with general construction of objects, walls, windows, and so on. \
			This skill is also commonly used for crafting items out of raw materials, and heavily governs the quality of said objects. \
			It also modifies the damage you deal when attacking structures such as airlocks and windows."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_FAMILIAR
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_ENGINEERING
	skill_flags = SKILL_FLAG_PHYSICAL | SKILL_FLAG_MENTAL
	required = TRUE
	component_type = MECHANICAL_ENGINEERING_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no experience working with physical machinery.<br>" \
			+ " - Items you craft will typically be of low quality.<br>" \
			+ " - You take twice as long to craft anything.<br>" \
			+ " - You cannot craft any object that requires this skill.<br>" \
			+ " - Most flatpaks take 10 seconds longer to deploy.",
		SKILL_LEVEL_FAMILIAR = "You have some experience working with physical machinery, though are not formally trained.<br>" \
			+ " - Items you craft will be of slightly lower than average quality.<br>" \
			+ " - You take 50% longer to craft anything.<br>" \
			+ " - Most flatpaks take 5 seconds longer to deploy.<br>" \
			+ " - You deal 10% more damage when attacking structures such as airlocks, windows, and machinery.<br>" \
			+ " - You can repair exosuits 25% faster<br>" \
			+ " - Each use of a welder on an exosuit repairs 5 more damage.<br>" \
			+ " - You can recognize what a few wires do in mechanical devices by sight.<br>" \
			+ " - You are 2.5% more likely to succeed when performing surgeries on an IPC.<br>" \
			+ " - You can perform surgeries 5% faster on an IPC.",
		SKILL_LEVEL_TRAINED = "You have formal training in general Engineering concepts, equivalent to a Bachelor's Degree. <br>" \
			+ " - You can craft items at the standard speed.<br>" \
			+ " - Items you craft are generally at average quality.<br>" \
			+ " - Most flatpaks take no extra time to deploy.<br>" \
			+ " - You deal 15% more damage when attacking structures such as airlocks, windows, and machinery.<br>" \
			+ " - You can repair exosuits 50% faster<br>" \
			+ " - Each use of a welder on an exosuit repairs 10 more damage.<br>" \
			+ " - You can recognize what several wires do in mechanical devices by sight.<br>" \
			+ " - You are 5% more likely to succeed when performing surgeries on an IPC.<br>" \
			+ " - You can perform surgeries 10% faster on an IPC.",
		SKILL_LEVEL_PROFESSIONAL = "You have many years of training in general Engineering concepts, equivalent to a Master's Degree or better.<br>" \
			+ " - You can craft items 50% faster.<br>" \
			+ " - Items you craft are of much higher quality on average.<br>" \
			+ " - You can Alt-Click fabricators, protolathes, synthetic fabricators, circuit imprinters, and biogenerators with a multitool to tune one of two efficiency/speed modes, or crusher pistons for 25% faster cycling.<br>" \
			+ " - Most flatpaks take 5 seconds less to deploy.<br>" \
			+ " - You deal 20% more damage when attacking structures such as airlocks, windows, and machinery.<br>" \
			+ " - You can repair exosuits 75% faster<br>" \
			+ " - Each use of a welder on an exosuit repairs 15 more damage.<br>" \
			+ " - You can recognize what many wires do in mechanical devices by sight.<br>" \
			+ " - You are 7.5% more likely to succeed when performing surgeries on an IPC.<br>" \
			+ " - You can perform surgeries 15% faster on an IPC.",
	)

/singleton/skill/atmospherics_systems
	name = "Atmospherics Systems"
	description = "\[PHYSICAL & MENTAL SKILL\] Atmospherics Systems encompasses pipework and pressurized fitting maintenance, gas analysis and pressure diagnostics, canister and regulator handling, stationary atmospheric machinery configuration, and emergency breach/fire control."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_FAMILIAR
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_ENGINEERING
	// Physical is intuitive & fits the benefits, but also means a physically-inept character with the Pathetic quirk mentally knows
	// less gas data somhow? I guess a solution would be to reflavor the extra gas data as some physical technique/trick??
	skill_flags = SKILL_FLAG_PHYSICAL | SKILL_FLAG_MENTAL
	required = TRUE
	component_type = ATMOSPHERICS_SYSTEMS_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no experience working with atmospherics systems.<br>" \
			+ " - You fasten, unfasten, and convert pipes slowly, and cannot safely unfasten overpressurized (>200 kPa) fittings even with a pipe wrench.<br>" \
			+ " - Gas Analyzers you use only identify common everyday gases, grouping industrial or hazardous gases as unidentified.<br>" \
			+ " - You set pressure regulators with slight imprecision, take longer to configure complex atmospherics machinery, and forget to close canister release valves when pulling holding tanks.<br>" \
			+ " - You deploy/deflate inflatable barriers, weld vents, and operate fire extinguishers more slowly.",
		SKILL_LEVEL_FAMILIAR = "You have some experience working with atmospherics systems, though are not formally trained.<br>" \
			+ " - You can recognize what a few wires do in atmospherics devices by sight.<br>" \
			+ " - You can unfasten overpressurized pipes with a pipe wrench, and feel temperature and pressure vibrations when examining pipes, canisters, and tanks.<br>" \
			+ " - Gas Analyzers you use display standard molar and percentage breakdowns for all gases.<br>" \
			+ " - You set pressure regulators accurately and automatically close canister release valves when removing holding tanks.<br>" \
			+ " - You deploy/deflate inflatable barriers and weld vents faster, and use fire extinguishers with a shorter cooldown and 15% better reagent conservation.<br>" \
			+ " - You have a 25% chance to reflexively exhale and negate lung ruptures when exposed to low pressure or vacuum.",
		SKILL_LEVEL_TRAINED = "You have formal training in general Engineering concepts, equivalent to a Bachelor's Degree.<br>" \
			+ " - You can recognize what some wires do in atmospherics devices by sight.<br>" \
			+ " - You fasten, unfasten, and bleed pressurized pipes faster, and can directly select pipe layers in a single step with a pipe wrench.<br>" \
			+ " - Examining pipes, canisters, and tanks estimates their pressure and temperature brackets, and Gas Analyzers display partial pressures (kPa) and hazard tags.<br>" \
			+ " - You configure complex atmospherics machinery without delay, connect portables faster, and can assemble atmospherics machinery and consoles from flatpaks.<br>" \
			+ " - You deploy/deflate inflatable barriers and weld vents faster, and use fire extinguishers with a shorter cooldown and 30% better reagent conservation.<br>" \
			+ " - You have a 50% chance to reflexively exhale and negate lung ruptures when exposed to low pressure or vacuum.",
		SKILL_LEVEL_PROFESSIONAL = "You have many years of specialized training in Atmospherics Systems, equivalent to a Master's Degree or better.<br>" \
			+ " - You can recognize what many wires do in atmospherics devices by sight.<br>" \
			+ " - You fasten and convert pipes and connect portable canisters/pumps instantaneously with a pipe wrench, and unfasten pressurized lines rapidly.<br>" \
			+ " - Examining pipes, canisters, and tanks reveals near-exact pressures, temperatures, and structural fatigue warnings.<br>" \
			+ " - Gas Analyzers you use display full molar breakdowns, heat capacity (J/K), and fuel/oxidizer combustion and auto-ignition assessments.<br>" \
			+ " - You deploy/deflate inflatable barriers and weld vents at maximum speed, and use fire extinguishers with minimal cooldown and 45% better reagent conservation.<br>" \
			+ " - You can Alt-Click unary and portable atmospherics machinery with a multitool to tune it: coolers/heaters (+20% capacity), portable scrubbers/pumps (+20% rate/power, -15% power loss), and room vents/scrubbers (+25% throughput).<br>" \
			+ " - You can Ctrl-Shift-Click binary atmospherics machinery with a multitool to tune it: gas pumps (+20% capacity) and oxygen regenerators (+15% carbon efficiency, -15% intake power draw)." \
			+ " - You have a 100% chance to reflexively exhale and negate lung ruptures when exposed to low pressure or vacuum."
	)

/singleton/skill/reactor_systems
	name = "Reactor Systems"
	description = "\[MENTAL SKILL\] Reactor systems envelops anything used for reactors, such as the computers and gyrotrons for the INDRA. It helps with quickly using emitters, \
				and is also necessary to correctly interpret information from reactor monitoring programs."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_FAMILIAR
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_ENGINEERING
	required = TRUE
	component_type = REACTOR_SYSTEMS_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no experience working with reactor systems.<br>" \
			+ " - You cannot interact with Reactor or Gas Turbine computers.<br>" \
			+ " - You cannot discern technical diagnostics when examining a Supermatter crystal.",
		SKILL_LEVEL_FAMILIAR = "You have some experience working with reactor systems, though are not formally trained.<br>" \
			+ " - You can view INDRA core telemetry in read-only mode, but cannot control cores, gyrotrons, injectors, or kinetic harvesters.<br>" \
			+ " - You can operate Gas Turbine control computers and inspect Portable Generator output.<br>" \
			+ " - You can assess general stability when examining a Supermatter crystal, and tell inert glowing goo apart from radioactive puddles.<br>" \
			+ " - You can use a power cell to attempt emergency power bypasses on unpowered ship consoles.<br>" \
			+ " - You are 5% more likely to succeed and 10% faster when performing power/reactor surgeries on an IPC.",
		SKILL_LEVEL_TRAINED = "You have formal training in general Engineering concepts, equivalent to a Bachelor's Degree.<br>" \
			+ " - You can fully operate INDRA reactor computers, gyrotrons, injectors, and kinetic harvesters.<br>" \
			+ " - You can read exact integrity, power, and temperature thresholds on Supermatter crystals, plus diagnostics on ship thrusters, fuel rods, and RTGs.<br>" \
			+ " - You can spot wiring or safety tampering when examining emitters and particle accelerator control boxes.<br>" \
			+ " - You are 10% more likely to succeed and 20% faster when performing power/reactor surgeries on an IPC.",
		SKILL_LEVEL_PROFESSIONAL = "You have many years of training in general Engineering concepts, equivalent to a Master's Degree or better.<br>" \
			+ " - You can compress INDRA fuel rods using 20% fewer materials (4 sheets or 80u reagent).<br>" \
			+ " - You can Alt-Click reactor machinery with a multitool to tune it: portable generators (+20% output, 15% less fuel), gyrotrons/emitters (-15% power draw), kinetic harvesters (1.25x sheet extraction), gas turbines (+15% productivity), ship thrusters (-15% burn draw), and RTGs (+20% output).<br>" \
			+ " - You can read integrity trends and gas reaction efficiency when examining a Supermatter crystal.<br>" \
			+ " - You can view efficiency, productivity, and overheat cooldown diagnostics on Gas Turbine computers.<br>" \
			+ " - You are 15% more likely to succeed and 30% faster when performing power/reactor surgeries on an IPC." \
	)
