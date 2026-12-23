/obj/item/circuitboard/unary_atmos
	board_type = BOARD_MACHINE
	var/machine_dir = SOUTH
	var/init_dirs = SOUTH
	flatpak_required_skills = list(ATMOSPHERICS_SYSTEMS_SKILL_COMPONENT = SKILL_LEVEL_TRAINED)

/obj/item/circuitboard/unary_atmos/construct(var/obj/structure/machinery/atmospherics/unary/U)
	//TODO: Move this stuff into the relevant constructor when pipe/construction.dm is cleaned up.
	U.dir = src.machine_dir
	U.initialize_directions = src.init_dirs
	U.atmos_init()
	U.build_network()
	if (U.node)
		U.node.atmos_init()
		U.node.build_network()

/obj/item/circuitboard/unary_atmos/heater
	name = T_BOARD("gas heating system")
	build_path = /obj/structure/machinery/atmospherics/unary/temperature/heater
	origin_tech = list(TECH_POWER = 2, TECH_ENGINEERING = 1)
	req_components = list(
							"/obj/item/stack/cable_coil" = 5,
							"/obj/item/stock_parts/matter_bin" = 1,
							"/obj/item/stock_parts/capacitor" = 2,
							"/obj/item/stock_parts/manipulator" = 1)

/obj/item/circuitboard/unary_atmos/cooler
	name = T_BOARD("gas cooling system")
	build_path = /obj/structure/machinery/atmospherics/unary/temperature/freezer
	origin_tech = list(TECH_MAGNET = 2, TECH_ENGINEERING = 2)
	req_components = list(
							"/obj/item/stack/cable_coil" = 5,
							"/obj/item/stock_parts/matter_bin" = 1,
							"/obj/item/stock_parts/capacitor" = 2,
							"/obj/item/stock_parts/manipulator" = 1)
