/singleton/cargo_item/glasssheets
	category = "engineering"
	name = "glass sheets"
	supplier = "hephaestus"
	description = "50 sheets of glass."
	price = 55
	items = list(
		/obj/item/stack/material/glass/full
	)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/plasteelsheets
	category = "engineering"
	name = "plasteel sheets"
	supplier = "hephaestus"
	description = "50 sheets of plasteel."
	price = 120
	items = list(
		/obj/item/stack/material/plasteel/full
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/plasticsheets
	category = "engineering"
	name = "plastic sheets"
	supplier = "hephaestus"
	description = "50 sheets of plastic."
	price = 45
	items = list(
		/obj/item/stack/material/plastic/full
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/steelsheets
	category = "engineering"
	name = "steel sheets"
	supplier = "hephaestus"
	description = "50 sheets of steel."
	price = 75
	items = list(
		/obj/item/stack/material/steel/full
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/woodplanks
	category = "engineering"
	name = "wood planks"
	supplier = "hephaestus"
	description = "50 planks of wood."
	price = 65
	items = list(
		/obj/item/stack/material/wood/full
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/phoronsheets
	category = "engineering"
	name = "phoron crystals"
	supplier = "hephaestus"
	description = "A bunch of 50 phoron crystals. Highly valuable."
	price = 2250
	items = list(
		/obj/item/stack/material/phoron/full
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/cardboardsheets
	category = "engineering"
	name = "cardboard sheets"
	supplier = "orion"
	description = "50 sheets of cardboard."
	price = 10
	items = list(
		/obj/item/stack/material/cardboard/full
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/carpet
	category = "engineering"
	name = "carpet (x10)"
	supplier = "hephaestus"
	description = "Ten carpet sheets. It is the same size as a normal floor tile!"
	price = 60
	items = list(
		/obj/item/stack/tile/carpet
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 10

/singleton/cargo_item/antifuelgrenade
	category = "engineering"
	name = "antifuel grenade"
	supplier = "hephaestus"
	description = "This grenade is loaded with a foaming antifuel compound -- the twenty-fifth century standard for eliminating industrial spills."
	price = 45
	items = list(
		/obj/item/grenade/chem_grenade/antifuel
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/circuitboard_bubbleshield
	category = "engineering"
	name = T_BOARD("bubble shield generator")
	supplier = "hephaestus"
	description = "Looks like a circuit. Probably is."
	price = 250
	items = list(
		/obj/item/circuitboard/shield_gen
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/circuitboard_hullshield
	category = "engineering"
	name = T_BOARD("hull shield generator")
	supplier = "hephaestus"
	description = "Looks like a circuit. Probably is."
	price = 250
	items = list(
		/obj/item/circuitboard/shield_gen_ex
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/circuitboard_shieldcapacitor
	category = "engineering"
	name = T_BOARD("shield capacitor")
	supplier = "hephaestus"
	description = "Looks like a circuit. Probably is."
	price = 250
	items = list(
		/obj/item/circuitboard/shield_cap
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/circuitboard_solarcontrol
	category = "engineering"
	name = T_BOARD("solar control console")
	supplier = "hephaestus"
	description = "Looks like a circuit. Probably is."
	price = 250
	items = list(
		/obj/item/circuitboard/solar_control
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/coolanttank
	category = "engineering"
	name = "coolant tank"
	supplier = "hephaestus"
	description = "A tank of industrial coolant."
	price = 10
	items = list(
		/obj/structure/reagent_dispensers/coolanttank
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "box"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/disposalpipedispenser
	category = "engineering"
	name = "Disposal Pipe Dispenser"
	supplier = "hephaestus"
	description = "It dispenses bigger pipes for things to travel through. No, the pipes aren't green."
	price = 30
	items = list(
		/obj/structure/machinery/pipedispenser/disposal/orderable
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "box"
	groupable = FALSE
	spawn_amount = 1

/singleton/cargo_item/toolbox
	category = "engineering"
	name = "mechanical toolbox"
	supplier = "hephaestus"
	description = "Danger. Very robust."
	price = 45
	items = list(
		/obj/item/storage/toolbox/mechanical
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/electricaltoolbox
	category = "engineering"
	name = "electrical toolbox"
	supplier = "hephaestus"
	description = "Danger. Very robust."
	price = 45
	items = list(
		/obj/item/storage/toolbox/electrical
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/emergencytoolbox
	category = "engineering"
	name = "emergency toolbox"
	supplier = "hephaestus"
	description = "Danger. Very robust."
	price = 42
	items = list(
		/obj/item/storage/toolbox/emergency
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/emaccelerationchamber
	category = "engineering"
	name = "EM Acceleration Chamber"
	supplier = "hephaestus"
	description = "Part of a Particle Accelerator."
	price = 1550
	items = list(
		/obj/structure/particle_accelerator/fuel_chamber
	)
	access = list(/datum/access/horizon/ce::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/emcontainmentgridcenter
	category = "engineering"
	name = "EM Containment Grid Center"
	supplier = "hephaestus"
	description = "Part of a Particle Accelerator."
	price = 1550
	items = list(
		/obj/structure/particle_accelerator/particle_emitter/center
	)
	access = list(/datum/access/horizon/ce::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/emcontainmentgridleft
	category = "engineering"
	name = "EM Containment Grid Left"
	supplier = "hephaestus"
	description = "Part of a Particle Accelerator."
	price = 1550
	items = list(
		/obj/structure/particle_accelerator/particle_emitter/left
	)
	access = list(/datum/access/horizon/ce::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/emcontainmentgridright
	category = "engineering"
	name = "EM Containment Grid Right"
	supplier = "hephaestus"
	description = "Part of a Particle Accelerator."
	price = 1550
	items = list(
		/obj/structure/particle_accelerator/particle_emitter/right
	)
	access = list(/datum/access/horizon/ce::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/emergencybluespacerelaycircuit
	category = "engineering"
	name = "emergency bluespace relay circuit"
	supplier = "hephaestus"
	description = "Looks like a circuit. Probably is."
	price = 620
	items = list(
		/obj/item/circuitboard/bluespacerelay
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/emitter
	category = "engineering"
	name = "emitter"
	supplier = "hephaestus"
	description = "It is a heavy duty industrial laser."
	price = 1850
	items = list(
		/obj/structure/machinery/power/emitter
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/doorlock_engineering
	category = "engineering"
	name = "magnetic door lock - engineering"
	supplier = "hephaestus"
	description = "A large, ID locked device used for completely locking down airlocks. It is painted with Engineering colors."
	price = 48
	items = list(
		/obj/item/magnetic_lock/engineering
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/engineeringvoidsuit
	category = "engineering"
	name = "engineering voidsuit"
	supplier = "hephaestus"
	description = "A special suit that protects against hazardous, low pressure environments. Has radiation shielding."
	price = 800
	items = list(
		/obj/item/clothing/suit/space/void/engineering
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/engineeringvoidsuithelmet
	category = "engineering"
	name = "engineering voidsuit helmet"
	supplier = "hephaestus"
	description = "A special helmet designed for work in a hazardous, low-pressure environment. Has radiation shielding."
	price = 500
	items = list(
		/obj/item/clothing/head/helmet/space/void/engineering
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/fieldgenerator
	category = "engineering"
	name = "Field Generator"
	supplier = "hephaestus"
	description = "A large thermal battery that projects a high amount of energy when powered."
	price = 250
	items = list(
		/obj/structure/machinery/field_generator
	)
	access = list(/datum/access/horizon/armory::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/fireaxe
	category = "engineering"
	name = "fireaxe"
	supplier = "hephaestus"
	description = "The fire axe is a wooden handled axe with a heavy steel head intended for firefighting use."
	price = 25
	items = list(
		/obj/item/material/twohanded/fireaxe
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/fireextinguisher
	category = "engineering"
	name = "fire extinguisher"
	supplier = "hephaestus"
	description = "A handheld fire extinguisher for controlling fires and cooling overheated equipment."
	price = 50
	items = list(
		/obj/item/extinguisher
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/extinguisherrefill
	category = "engineering"
	name = "extinguisher refill"
	supplier = "hephaestus"
	description = "A single-use extinguisher refill containing monoammonium phosphate."
	price = 40
	items = list(
		/obj/item/reagent_containers/extinguisher_refill/filled
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/weldingbackpack
	category = "engineering"
	name = "welding backpack"
	supplier = "hephaestus"
	description = "An empty heavy-duty backpack with a capacity of 350 units of welding fuel."
	price = 120
	items = list(
		/obj/item/reagent_containers/weldpack/empty
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/fueltank
	category = "engineering"
	name = "fuel tank"
	supplier = "hephaestus"
	description = "A tank filled with welding fuel."
	price = 600
	items = list(
		/obj/structure/reagent_dispensers/fueltank
	)
	container_type = "box"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/extinguishertank
	category = "engineering"
	name = "extinguisher tank"
	supplier = "hephaestus"
	description = "A tank filled with extinguisher fluid."
	price = 600
	items = list(
		/obj/structure/reagent_dispensers/extinguisher
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "box"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/dosimeter
	category = "engineering"
	name = "combination dosimeter"
	supplier = "hephaestus"
	description = "A wrist-worn radiation monitor that measures both the current dose rate and accumulated exposure."
	price = 350
	items = list(
		/obj/item/geiger/dosimeter
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/hardhat
	category = "engineering"
	name = "hard hat"
	supplier = "hephaestus"
	description = "A piece of headgear used in dangerous working conditions to protect the head. Comes with a built-in flashlight."
	price = 7
	items = list(
		/obj/item/clothing/head/hardhat
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/hazardvest
	category = "engineering"
	name = "hazard vest"
	supplier = "hephaestus"
	description = "A high-visibility vest used in work zones."
	price = 5
	items = list(
		/obj/item/clothing/suit/storage/hazardvest
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/toolbelt
	category = "engineering"
	name = "full toolbelt"
	supplier = "hephaestus"
	description = "A toolbelt, filled with basic mechanics' tools."
	price = 80
	items = list(
		/obj/item/storage/belt/utility/full
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/highcapacitypowercell
	category = "engineering"
	name = "high-capacity power cell"
	supplier = "hephaestus"
	description = "A high-capacity rechargable electrochemical power cell."
	price = 45
	items = list(
		/obj/item/cell/high
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/powercell
	category = "engineering"
	name = "power cell"
	supplier = "hephaestus"
	description = "A rechargable electrochemical power cell."
	price = 20
	items = list(
		/obj/item/cell
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/hoistkit
	category = "engineering"
	name = "hoist kit"
	supplier = "hephaestus"
	description = "A setup kit for a hoist that can be used to lift things. The hoist will deploy in the direction you're facing."
	price = 40
	items = list(
		/obj/item/hoist_kit
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/inflatablebarrierbox
	category = "engineering"
	name = "inflatable barrier box"
	supplier = "hephaestus"
	description = "Contains inflatable walls and doors."
	price = 65
	items = list(
		/obj/item/storage/bag/inflatable
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/insulatedgloves
	category = "engineering"
	name = "insulated gloves"
	supplier = "hephaestus"
	description = "These gloves will protect the wearer from electric shock."
	price = 72
	items = list(
		/obj/item/clothing/gloves/yellow
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/tajaranelectricalgloves
	category = "engineering"
	name = "tajaran electrical gloves"
	supplier = "hephaestus"
	description = "These gloves will protect the wearer from electric shock. Made special for Tajaran use."
	price = 74
	items = list(
		/obj/item/clothing/gloves/yellow/specialt
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/unathielectricalgloves
	category = "engineering"
	name = "unathi electrical gloves"
	supplier = "hephaestus"
	description = "These gloves will protect the wearer from electric shock. Made special for Unathi use."
	price = 74
	items = list(
		/obj/item/clothing/gloves/yellow/specialu
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/debugger
	category = "engineering"
	name = "debugger"
	supplier = "hephaestus"
	description = "Used to debug electronic equipment."
	price = 12
	items = list(
		/obj/item/debugger
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 2

/singleton/cargo_item/powerdrill
	category = "engineering"
	name = "impact wrench"
	supplier = "hephaestus"
	description = "Wrenches and screws things. Faster."
	price = 12
	items = list(
		/obj/item/powerdrill
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/paintgun
	category = "engineering"
	name = "paint gun"
	supplier = "hephaestus"
	description = "Useful for designating areas and pissing off coworkers."
	price = 25
	items = list(
		/obj/item/paint_sprayer
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/particleacceleratorcontrolcomputer
	category = "engineering"
	name = "Particle Accelerator Control Computer"
	supplier = "hephaestus"
	description = "This controls the density of the particles."
	price = 2250
	items = list(
		/obj/structure/machinery/particle_accelerator/control_box
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/particlefocusingemlens
	category = "engineering"
	name = "Particle Focusing EM Lens"
	supplier = "hephaestus"
	description = "Part of a Particle Accelerator."
	price = 1250
	items = list(
		/obj/structure/particle_accelerator/power_box
	)
	access = list(/datum/access/horizon/ce::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/portableladder
	category = "engineering"
	name = "portable ladder"
	supplier = "hephaestus"
	description = "A lightweight deployable ladder, which you can use to move up or down. Or alternatively, you can bash some faces in."
	price = 40
	items = list(
		/obj/item/ladder_mobile
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/radiationhood
	category = "engineering"
	name = "radiation Hood"
	supplier = "hephaestus"
	description = "A hood with radiation protective properties. Label: Made with lead, do not eat insulation."
	price = 70
	items = list(
		/obj/item/clothing/head/radiation
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/radiationsuit
	category = "engineering"
	name = "radiation suit"
	supplier = "hephaestus"
	description = "A suit that protects against radiation. Label: Made with lead, do not eat insulation."
	price = 120
	items = list(
		/obj/item/clothing/suit/radiation
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/singularitygenerator
	category = "engineering"
	name = "singularity generator"
	supplier = "hephaestus"
	description = "Used to generate a Singularity. It is not adviced to use this on the asteroid."
	price = 17000
	items = list(
		/obj/structure/machinery/the_singularitygen
	)
	access = list(/datum/access/horizon/heads::id)
	container_type = "box"
	groupable = FALSE
	spawn_amount = 1

/singleton/cargo_item/superconductivemagneticcoil
	category = "engineering"
	name = "superconductive magnetic coil"
	supplier = "hephaestus"
	description = "Standard superconductive magnetic coil with average capacity and I/O rating."
	price = 800
	items = list(
		/obj/item/smes_coil
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/supermattercore
	category = "engineering"
	name = "supermatter crystal"
	supplier = "hephaestus"
	description = "An unstable, radioactive crystal that forms the power source of several experimental ships and stations. Extremely dangerous."
	price = 18500
	items = list(
		/obj/structure/machinery/power/supermatter
	)
	access = list(/datum/access/horizon/captain::id)
	container_type = "box"
	groupable = FALSE
	spawn_amount = 1

/singleton/cargo_item/thermoelectricgenerator
	category = "engineering"
	name = "thermoelectric generator kit"
	supplier = "hephaestus"
	description = "A kit that comes with a thermoelectric generator and two circulators that attach to it. For usage in high-power energy generation."
	price = 1200
	items = list(
		/obj/structure/machinery/power/generator,
		/obj/structure/machinery/atmospherics/binary/circulator,
		/obj/structure/machinery/atmospherics/binary/circulator
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "box"
	groupable = FALSE
	spawn_amount = 1

/singleton/cargo_item/solarpanelassembly
	category = "engineering"
	name = "solar panel assembly"
	supplier = "hephaestus"
	description = "A solar panel assembly kit, allows constructions of a solar panel, or with a tracking circuit board, a solar tracker."
	price = 350
	items = list(
		/obj/item/solar_assembly
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 5

/singleton/cargo_item/trackerelectronics
	category = "engineering"
	name = "tracker electronics"
	supplier = "hephaestus"
	description = "Electronic guidance systems for a solar array."
	price = 100
	items = list(
		/obj/item/tracker_electronics
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/weldinghelmet
	category = "engineering"
	name = "welding helmet"
	supplier = "hephaestus"
	description = "A head-mounted face cover designed to protect the wearer completely from space-arc eye."
	price = 20
	items = list(
		/obj/item/clothing/head/welding
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/alphaparticlegenerationarray
	category = "engineering"
	name = "Alpha Particle Generation Array"
	supplier = "hephaestus"
	description = "Part of a Particle Accelerator."
	price = 1550
	items = list(
		/obj/structure/particle_accelerator/end_cap
	)
	access = list(/datum/access/horizon/ce::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/rad_collector
	category = "engineering"
	name = "radiation collector array"
	supplier = "hephaestus"
	description = "A radiation collector array. Used to augment the power generation of a generator that emits ionising radiation."
	price = 650
	items = list(
		/obj/structure/machinery/power/rad_collector
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = FALSE
	spawn_amount = 1

/singleton/cargo_item/engineeringcart
	category = "engineering"
	name = "engineering cart"
	supplier = "hephaestus"
	description = "A cart for your engineering-related storage needs."
	price = 100
	items = list(
		/obj/structure/cart/storage/engineeringcart
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/weldingtool
	category = "engineering"
	name = "welding tool"
	supplier = "hephaestus"
	description = "A welding tool with a small fuel tank, for cutting and joining metal."
	price = 25
	items = list(
		/obj/item/weldingtool
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/wrench
	category = "engineering"
	name = "wrench"
	supplier = "hephaestus"
	description = "A steel wrench for tightening and loosening bolts."
	price = 10
	items = list(
		/obj/item/wrench
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/crowbar
	category = "engineering"
	name = "crowbar"
	supplier = "hephaestus"
	description = "A steel crowbar, for prying things open."
	price = 8
	items = list(
		/obj/item/crowbar
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/screwdriver
	category = "engineering"
	name = "screwdriver"
	supplier = "hephaestus"
	description = "A screwdriver with a changeable head, for driving screws."
	price = 6
	items = list(
		/obj/item/screwdriver
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/wirecutters
	category = "engineering"
	name = "wirecutters"
	supplier = "hephaestus"
	description = "A pair of wirecutters, for cutting cables and wires."
	price = 8
	items = list(
		/obj/item/wirecutters
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/multitool
	category = "engineering"
	name = "multitool"
	supplier = "hephaestus"
	description = "A handheld device for interfacing with and configuring machinery."
	price = 25
	items = list(
		/obj/item/multitool
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/cablecoil
	category = "engineering"
	name = "cable coil"
	supplier = "hephaestus"
	description = "A coil of insulated power cable."
	price = 12
	items = list(
		/obj/item/stack/cable_coil
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/steelrods
	category = "engineering"
	name = "steel rods"
	supplier = "hephaestus"
	description = "60 steel rods, for reinforcing structures and repairing damaged floors."
	price = 30
	items = list(
		/obj/item/stack/rods/full
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/floortiles
	category = "engineering"
	name = "floor tiles"
	supplier = "hephaestus"
	description = "60 standard floor tiles, for repairing or replacing flooring."
	price = 35
	items = list(
		/obj/item/stack/tile/floor/full_stack
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/airlockelectronics
	category = "engineering"
	name = "airlock electronics"
	supplier = "hephaestus"
	description = "A circuit board that controls an airlock's access settings."
	price = 15
	items = list(
		/obj/item/airlock_electronics
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/airlockelectronics_secure
	category = "engineering"
	name = "secure airlock electronics"
	supplier = "hephaestus"
	description = "A tamper-resistant circuit board for airlocks, with more robust access controls."
	price = 40
	items = list(
		/obj/item/airlock_electronics/secure
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/apccontrolmodule
	category = "engineering"
	name = "APC control module"
	supplier = "hephaestus"
	description = "A power control module, for building or repairing an area power controller."
	price = 30
	items = list(
		/obj/item/module/power_control
	)
	access = list(/datum/access/horizon/engine::id)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/watertank
	category = "engineering"
	name = "water tank"
	supplier = "orion"
	description = "A tank filled with water."
	price = 350
	items = list(
		/obj/structure/reagent_dispensers/watertank
	)
	container_type = "box"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/flare
	category = "engineering"
	name = "flare"
	supplier = "hephaestus"
	description = "Good for illuminating dark areas or burning someones face off."
	price = 8
	items = list(
		/obj/item/flashlight/flare
	)
	container_type = "crate"
	groupable = TRUE
	spawn_amount = 1

/singleton/cargo_item/steel_barricade_kits
	category = "engineering"
	name = "steel barricade kits"
	supplier = "zavodskoi"
	description = "Five ready-to-assemble steel barricade kits."
	price = 55
	items = list(/obj/item/stack/barricade/full)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/plasteel_barricade_kits
	category = "engineering"
	name = "folding plasteel barricade kits"
	supplier = "zavodskoi"
	description = "Five ready-to-assemble folding plasteel barricade kits."
	price = 140
	items = list(/obj/item/stack/barricade/plasteel/full)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/wooden_barricade_kits
	category = "engineering"
	name = "wooden barricade kits"
	supplier = "hephaestus"
	description = "Five ready-to-assemble wooden barricade kits."
	price = 45
	items = list(/obj/item/stack/barricade/wood/full)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/empty_sandbags
	category = "engineering"
	name = "empty sandbags"
	supplier = "hephaestus"
	description = "Fifty empty sandbags, to be filled on site."
	price = 30
	items = list(/obj/item/stack/sandbags_empty/full)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/filled_sandbags
	category = "engineering"
	name = "filled sandbags"
	supplier = "hephaestus"
	description = "Twenty-five filled sandbags, ready for stacking."
	price = 45
	items = list(/obj/item/stack/sandbags/full)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/liquidbags
	category = "engineering"
	name = "liquid bags"
	supplier = "zavodskoi"
	description = "Twenty-five bags filled with impact-resistant non-Newtonian fluid, ready for stacking."
	price = 90
	items = list(/obj/item/stack/liquidbags/half_full)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/barbed_wire
	category = "engineering"
	name = "barbed wire"
	supplier = "hephaestus"
	description = "Fifty lengths of barbed wire for fortifications."
	price = 60
	items = list(/obj/item/stack/barbed_wire/full)
	container_type = "crate"
	groupable = TRUE

/singleton/cargo_item/portable_barricade
	category = "engineering"
	name = "portable folding barricade"
	supplier = "zavodskoi"
	description = "A reusable portable composite barricade."
	price = 45
	items = list(/obj/item/stack/folding_barricade)
	container_type = "crate"
	groupable = TRUE
