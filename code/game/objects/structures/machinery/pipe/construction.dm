/obj/item/pipe
	name = "pipe"
	desc = "A pipe"
	var/pipe_type = 0
	//var/pipe_dir = 0
	var/pipename
	var/connect_types = CONNECT_TYPE_REGULAR
	force = 16
	icon = 'icons/obj/pipe-item.dmi'
	icon_state = "simple"
	item_state = "buildpipe"
	randpixel = 5
	w_class = WEIGHT_CLASS_NORMAL
	level = 2
	obj_flags = OBJ_FLAG_ROTATABLE

/obj/item/pipe/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	var/pipe_color_check = color || PIPE_COLOR_GREY
	var/found_color_name = "Unknown"
	for(var/color_name in GLOB.pipe_colors)
		var/color_value = GLOB.pipe_colors[color_name]
		if(pipe_color_check == color_value)
			found_color_name = color_name
			break
	. += "This pipe is: <span style='color:[pipe_color_check == PIPE_COLOR_GREY ? COLOR_GRAY : pipe_color_check]'>[capitalize(found_color_name)]</span>"

/obj/item/pipe/New(var/loc, var/pipe_type, var/dir, var/obj/structure/machinery/atmospherics/make_from)
	..()
	if (make_from)
		src.set_dir(make_from.dir)
		src.pipename = make_from.name
		color = make_from.pipe_color
		var/is_bent
		if  (make_from.initialize_directions in list(NORTH|SOUTH, WEST|EAST))
			is_bent = 0
		else
			is_bent = 1
		if     (istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/heat_exchanging/junction))
			src.pipe_type = PIPE_JUNCTION
			connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_HE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/heat_exchanging))
			src.pipe_type = PIPE_HE_STRAIGHT + is_bent
			connect_types = CONNECT_TYPE_HE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/visible/supply) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/hidden/supply))
			src.pipe_type = PIPE_SUPPLY_STRAIGHT + is_bent
			connect_types = CONNECT_TYPE_SUPPLY
			src.color = PIPE_COLOR_BLUE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/visible/scrubbers) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/hidden/scrubbers))
			src.pipe_type = PIPE_SCRUBBERS_STRAIGHT + is_bent
			connect_types = CONNECT_TYPE_SCRUBBER
			src.color = PIPE_COLOR_RED
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/visible/fuel) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/hidden/fuel))
			src.pipe_type = PIPE_FUEL_STRAIGHT + is_bent
			connect_types = CONNECT_TYPE_FUEL
			src.color = PIPE_COLOR_YELLOW
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/visible/aux) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/hidden/aux))
			src.pipe_type = PIPE_AUX_STRAIGHT + is_bent
			connect_types = CONNECT_TYPE_AUX
			src.color = PIPE_COLOR_CYAN
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/visible/universal) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple/hidden/universal))
			src.pipe_type = PIPE_UNIVERSAL
			connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_SUPPLY|CONNECT_TYPE_SCRUBBER|CONNECT_TYPE_FUEL|CONNECT_TYPE_AUX
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/simple))
			src.pipe_type = PIPE_SIMPLE_STRAIGHT + is_bent
		else if(istype(make_from, /obj/structure/machinery/atmospherics/portables_connector/fuel))
			src.pipe_type = PIPE_CONNECTOR_FUEL
			connect_types = CONNECT_TYPE_FUEL
		else if(istype(make_from, /obj/structure/machinery/atmospherics/portables_connector/aux))
			src.pipe_type = PIPE_CONNECTOR_AUX
			connect_types = CONNECT_TYPE_AUX
		else if(istype(make_from, /obj/structure/machinery/atmospherics/portables_connector))
			src.pipe_type = PIPE_CONNECTOR
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/visible/supply) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/hidden/supply))
			src.pipe_type = PIPE_SUPPLY_MANIFOLD
			connect_types = CONNECT_TYPE_SUPPLY
			src.color = PIPE_COLOR_BLUE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/visible/scrubbers) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/hidden/scrubbers))
			src.pipe_type = PIPE_SCRUBBERS_MANIFOLD
			connect_types = CONNECT_TYPE_SCRUBBER
			src.color = PIPE_COLOR_RED
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/visible/fuel) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/hidden/fuel))
			src.pipe_type = PIPE_FUEL_MANIFOLD
			connect_types = CONNECT_TYPE_FUEL
			src.color = PIPE_COLOR_YELLOW
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/visible/aux) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold/hidden/aux))
			src.pipe_type = PIPE_AUX_MANIFOLD
			connect_types = CONNECT_TYPE_AUX
			src.color = PIPE_COLOR_CYAN
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold))
			src.pipe_type = PIPE_MANIFOLD
		else if(istype(make_from, /obj/structure/machinery/atmospherics/unary/vent_pump/aux))
			src.pipe_type = PIPE_AUX_UVENT
			connect_types = CONNECT_TYPE_AUX
		else if(istype(make_from, /obj/structure/machinery/atmospherics/unary/vent_pump))
			src.pipe_type = PIPE_UVENT
		else if(istype(make_from, /obj/structure/machinery/atmospherics/valve))
			src.pipe_type = PIPE_MVALVE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/pump/high_power))
			src.pipe_type = PIPE_VOLUME_PUMP
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/pump/fuel))
			src.pipe_type = PIPE_PUMP_FUEL
			connect_types = CONNECT_TYPE_FUEL
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/pump/aux))
			src.pipe_type = PIPE_PUMP_AUX
			connect_types = CONNECT_TYPE_AUX
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/pump))
			src.pipe_type = PIPE_PUMP
		else if(istype(make_from, /obj/structure/machinery/atmospherics/unary/vent_scrubber))
			src.pipe_type = PIPE_SCRUBBER
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/passive_gate/scrubbers))
			connect_types = CONNECT_TYPE_SCRUBBER
			src.pipe_type = PIPE_PASSIVE_GATE_SCRUBBER
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/passive_gate/supply))
			connect_types = CONNECT_TYPE_SUPPLY
			src.pipe_type = PIPE_PASSIVE_GATE_SUPPLY
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/passive_gate/fuel))
			connect_types = CONNECT_TYPE_FUEL
			src.pipe_type = PIPE_PASSIVE_GATE_FUEL
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/passive_gate/aux))
			connect_types = CONNECT_TYPE_AUX
			src.pipe_type = PIPE_PASSIVE_GATE_AUX
		else if(istype(make_from, /obj/structure/machinery/atmospherics/binary/passive_gate))
			src.pipe_type = PIPE_PASSIVE_GATE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/unary/heat_exchanger))
			src.pipe_type = PIPE_HEAT_EXCHANGE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/tvalve/mirrored))
			src.pipe_type = PIPE_MTVALVEM
		else if(istype(make_from, /obj/structure/machinery/atmospherics/tvalve))
			src.pipe_type = PIPE_MTVALVE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/visible/supply) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/supply))
			src.pipe_type = PIPE_SUPPLY_MANIFOLD4W
			connect_types = CONNECT_TYPE_SUPPLY
			src.color = PIPE_COLOR_BLUE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/visible/scrubbers) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/scrubbers))
			src.pipe_type = PIPE_SCRUBBERS_MANIFOLD4W
			connect_types = CONNECT_TYPE_SCRUBBER
			src.color = PIPE_COLOR_RED
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/visible/fuel) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/fuel))
			src.pipe_type = PIPE_FUEL_MANIFOLD4W
			connect_types = CONNECT_TYPE_FUEL
			src.color = PIPE_COLOR_YELLOW
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/visible/aux) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/aux))
			src.pipe_type = PIPE_AUX_MANIFOLD4W
			connect_types = CONNECT_TYPE_AUX
			src.color = PIPE_COLOR_CYAN
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/manifold4w))
			src.pipe_type = PIPE_MANIFOLD4W
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/visible/supply) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/hidden/supply))
			src.pipe_type = PIPE_SUPPLY_CAP
			connect_types = CONNECT_TYPE_SUPPLY
			src.color = PIPE_COLOR_BLUE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/visible/scrubbers) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/hidden/scrubbers))
			src.pipe_type = PIPE_SCRUBBERS_CAP
			connect_types = CONNECT_TYPE_SCRUBBER
			src.color = PIPE_COLOR_RED
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/visible/fuel) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/hidden/fuel))
			src.pipe_type = PIPE_FUEL_CAP
			connect_types = CONNECT_TYPE_FUEL
			src.color = PIPE_COLOR_YELLOW
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/visible/aux) || istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap/hidden/aux))
			src.pipe_type = PIPE_AUX_CAP
			connect_types = CONNECT_TYPE_AUX
			src.color = PIPE_COLOR_CYAN
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/cap))
			src.pipe_type = PIPE_CAP
		else if(istype(make_from, /obj/structure/machinery/atmospherics/omni/mixer))
			src.pipe_type = PIPE_OMNI_MIXER
		else if(istype(make_from, /obj/structure/machinery/atmospherics/omni/filter))
			src.pipe_type = PIPE_OMNI_FILTER
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/vent_passive))
			src.pipe_type = PIPE_PVENT
///// Z-Level stuff
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/up/supply))
			src.pipe_type = PIPE_SUPPLY_UP
			connect_types = CONNECT_TYPE_SUPPLY
			src.color = PIPE_COLOR_BLUE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/up/scrubbers))
			src.pipe_type = PIPE_SCRUBBERS_UP
			connect_types = CONNECT_TYPE_SCRUBBER
			src.color = PIPE_COLOR_RED
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/up/fuel))
			src.pipe_type = PIPE_FUEL_UP
			connect_types = CONNECT_TYPE_FUEL
			src.color = PIPE_COLOR_YELLOW
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/up/aux))
			src.pipe_type = PIPE_AUX_UP
			connect_types = CONNECT_TYPE_AUX
			src.color = PIPE_COLOR_CYAN
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/up))
			src.pipe_type = PIPE_UP
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/down/supply))
			src.pipe_type = PIPE_SUPPLY_DOWN
			connect_types = CONNECT_TYPE_SUPPLY
			src.color = PIPE_COLOR_BLUE
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/down/scrubbers))
			src.pipe_type = PIPE_SCRUBBERS_DOWN
			connect_types = CONNECT_TYPE_SCRUBBER
			src.color = PIPE_COLOR_RED
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/down/fuel))
			src.pipe_type = PIPE_FUEL_DOWN
			connect_types = CONNECT_TYPE_FUEL
			src.color = PIPE_COLOR_YELLOW
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/down/aux))
			src.pipe_type = PIPE_AUX_DOWN
			connect_types = CONNECT_TYPE_AUX
			src.color = PIPE_COLOR_CYAN
		else if(istype(make_from, /obj/structure/machinery/atmospherics/pipe/zpipe/down))
			src.pipe_type = PIPE_DOWN
///// Z-Level stuff
	else
		src.pipe_type = pipe_type
		src.set_dir(dir)
		if (pipe_type == 27 || pipe_type == 28 || pipe_type == 31 || pipe_type == 33 || pipe_type == 35 || pipe_type == 37 || pipe_type == 39)
			connect_types = CONNECT_TYPE_SUPPLY
			src.color = PIPE_COLOR_BLUE
		else if (pipe_type == 29 || pipe_type == 30 || pipe_type == 32 || pipe_type == 34 || pipe_type == 36 || pipe_type == 38 || pipe_type == 40)
			connect_types = CONNECT_TYPE_SCRUBBER
			src.color = PIPE_COLOR_RED
		else if (pipe_type == 44 || pipe_type == 45 || pipe_type == 48 || pipe_type == 50 || pipe_type == 52 || pipe_type == 54 || pipe_type == 56)
			connect_types = CONNECT_TYPE_FUEL
			src.color = PIPE_COLOR_YELLOW
		else if (pipe_type == 46 || pipe_type == 47 || pipe_type == 49 || pipe_type == 51 || pipe_type == 53 || pipe_type == 55 || pipe_type == 57)
			connect_types = CONNECT_TYPE_AUX
			src.color = PIPE_COLOR_CYAN
		else if (pipe_type == 2 || pipe_type == 3)
			connect_types = CONNECT_TYPE_HE
		else if (pipe_type == 6)
			connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_HE
		else if (pipe_type == 26)
			connect_types = CONNECT_TYPE_REGULAR|CONNECT_TYPE_SUPPLY|CONNECT_TYPE_SCRUBBER|CONNECT_TYPE_FUEL|CONNECT_TYPE_AUX
	//src.pipe_dir = get_pipe_dir()
	update()

/obj/item/pipe/Initialize(mapload)
	. = ..()
	randpixel_xy()

//update the name and icon of the pipe item depending on the type

/obj/item/pipe/proc/update()
	var/list/nlist = list(
		"pipe",
		"bent pipe",
		"h/e pipe",
		"bent h/e pipe",
		"connector",
		"manifold",
		"junction",
		"uvent",
		"mvalve",
		"pump",
		"scrubber",
		"gas filter",
		"gas mixer",
		"pressure regulator",
		"high power pump",
		"heat exchanger",
		"t-valve",
		"4-way manifold",
		"pipe cap",
///// Z-Level stuff
		"pipe up",
		"pipe down",
///// Z-Level stuff
		"gas filter m",
		"gas mixer t",
		"gas mixer m",
		"omni mixer",
		"omni filter",
///// Supply and scrubbers pipes
		"universal pipe adapter",
		"supply pipe",
		"bent supply pipe",
		"scrubbers pipe",
		"bent scrubbers pipe",
		"supply manifold",
		"scrubbers manifold",
		"supply 4-way manifold",
		"scrubbers 4-way manifold",
		"supply pipe up",
		"scrubbers pipe up",
		"supply pipe down",
		"scrubbers pipe down",
		"supply pipe cap",
		"scrubbers pipe cap",
		"t-valve m",
		"scrubbers pressure regulator",
		"supply pressure regulator",
///// Fuel and auxiliary pipes
		"fuel pipe",
		"bent fuel pipe",
		"auxiliary pipe",
		"bent auxiliary pipe",
		"fuel manifold",
		"auxiliary manifold",
		"fuel 4-way manifold",
		"auxiliary 4-way manifold",
		"fuel pipe up",
		"auxiliary pipe up",
		"fuel pipe down",
		"auxiliary pipe down",
		"fuel pipe cap",
		"auxiliary pipe cap",
		"fuel pressure regulator",
		"auxiliary pressure regulator",
		"fuel gas pump",
		"auxiliary gas pump",
		"fuel connector",
		"auxiliary connector",
		"auxiliary unary vent",
		"passive vent"
	)
	name = nlist[pipe_type+1] + " fitting"
	var/list/islist = list(
		"simple",
		"simple",
		"he",
		"he",
		"connector",
		"manifold",
		"junction",
		"uvent",
		"mvalve",
		"pump",
		"scrubber",
		"filter",
		"mixer",
		"passivegate",
		"volumepump",
		"heunary",
		"mtvalve",
		"manifold4w",
		"cap",
///// Z-Level stuff
		"cap",
		"cap",
///// Z-Level stuff
		"m_filter",
		"t_mixer",
		"m_mixer",
		"omni_mixer",
		"omni_filter",
///// Supply and scrubbers pipes
		"universal",
		"simple",
		"simple",
		"simple",
		"simple",
		"manifold",
		"manifold",
		"manifold4w",
		"manifold4w",
		"cap",
		"cap",
		"cap",
		"cap",
		"cap",
		"cap",
		"mtvalvem",
		"passivegate",
		"passivegate",
///// Fuel and auxiliary pipes
		"simple",
		"simple",
		"simple",
		"simple",
		"manifold",
		"manifold",
		"manifold4w",
		"manifold4w",
		"cap",
		"cap",
		"cap",
		"cap",
		"cap",
		"cap",
		"passivegate",
		"passivegate",
		"pump",
		"pump",
		"connector",
		"connector",
		"uvent",
		"pvent"
	)
	icon_state = islist[pipe_type + 1]

//called when a turf is attacked with a pipe item
/obj/item/pipe/afterattack(turf/simulated/floor/target, mob/user, proximity)
	if(!proximity) return
	if(istype(target))
		user.drop_from_inventory(src, target)
	else
		return ..()

// rotate the pipe item clockwise

/obj/item/pipe/rotate()
	. = ..()
	sanitize_dir()

/obj/item/pipe/proc/sanitize_dir()
	if(pipe_type in list(PIPE_SIMPLE_STRAIGHT, PIPE_SUPPLY_STRAIGHT, PIPE_SCRUBBERS_STRAIGHT, PIPE_FUEL_STRAIGHT, PIPE_UNIVERSAL, PIPE_HE_STRAIGHT, PIPE_MVALVE))
		if(dir == 2)
			set_dir(1)
		else if(dir == 8)
			set_dir(4)
	else if(pipe_type in list(PIPE_MANIFOLD4W, PIPE_SUPPLY_MANIFOLD4W, PIPE_SCRUBBERS_MANIFOLD4W, PIPE_FUEL_MANIFOLD4W, PIPE_AUX_MANIFOLD4W))
		set_dir(2)

/obj/item/pipe/Move()
	. = ..()
	if ((pipe_type in list (PIPE_SIMPLE_BENT, PIPE_SUPPLY_BENT, PIPE_SCRUBBERS_BENT, PIPE_FUEL_BENT, PIPE_AUX_BENT, PIPE_HE_BENT)) \
		&& (src.dir in GLOB.cardinals))
		src.set_dir(src.dir|turn(src.dir, 90))
	else if (pipe_type in list (PIPE_SIMPLE_STRAIGHT, PIPE_SUPPLY_STRAIGHT, PIPE_SCRUBBERS_STRAIGHT, PIPE_FUEL_STRAIGHT, PIPE_AUX_STRAIGHT, PIPE_UNIVERSAL, PIPE_HE_STRAIGHT, PIPE_MVALVE))
		if(dir==2)
			set_dir(1)
		else if(dir==8)
			set_dir(4)
	return

// returns all pipe's endpoints

/obj/item/pipe/proc/get_pipe_dir()
	if (!dir)
		return 0
	var/flip = turn(dir, 180)
	var/cw = turn(dir, -90)
	var/acw = turn(dir, 90)

	switch(pipe_type)
		if(	PIPE_SIMPLE_STRAIGHT,
			PIPE_HE_STRAIGHT,
			PIPE_JUNCTION,
			PIPE_PUMP,
			PIPE_PUMP_FUEL,
			PIPE_PUMP_AUX,
			PIPE_VOLUME_PUMP,
			PIPE_PASSIVE_GATE,
			PIPE_PASSIVE_GATE_SCRUBBER,
			PIPE_PASSIVE_GATE_SUPPLY,
			PIPE_PASSIVE_GATE_FUEL,
			PIPE_PASSIVE_GATE_AUX,
			PIPE_MVALVE,
			PIPE_SUPPLY_STRAIGHT,
			PIPE_SCRUBBERS_STRAIGHT,
			PIPE_FUEL_STRAIGHT,
			PIPE_AUX_STRAIGHT,
			PIPE_UNIVERSAL
		)
			return dir|flip
		if(PIPE_SIMPLE_BENT, PIPE_HE_BENT, PIPE_SUPPLY_BENT, PIPE_SCRUBBERS_BENT, PIPE_FUEL_BENT, PIPE_AUX_BENT)
			return dir //dir|acw
		if(PIPE_CONNECTOR,PIPE_CONNECTOR_FUEL,PIPE_CONNECTOR_AUX,PIPE_UVENT,PIPE_AUX_UVENT,PIPE_SCRUBBER,PIPE_HEAT_EXCHANGE,PIPE_PVENT)
			return dir
		if(PIPE_MANIFOLD4W, PIPE_SUPPLY_MANIFOLD4W, PIPE_SCRUBBERS_MANIFOLD4W, PIPE_FUEL_MANIFOLD4W, PIPE_AUX_MANIFOLD4W, PIPE_OMNI_MIXER, PIPE_OMNI_FILTER)
			return dir|flip|cw|acw
		if(PIPE_MANIFOLD, PIPE_SUPPLY_MANIFOLD, PIPE_SCRUBBERS_MANIFOLD, PIPE_FUEL_MANIFOLD, PIPE_AUX_MANIFOLD)
			return flip|cw|acw
		if(PIPE_GAS_FILTER, PIPE_GAS_MIXER, PIPE_MTVALVE)
			return dir|flip|cw
		if(PIPE_GAS_FILTER_M, PIPE_GAS_MIXER_M, PIPE_MTVALVEM)
			return dir|flip|acw
		if(PIPE_GAS_MIXER_T)
			return dir|cw|acw
		if(PIPE_CAP, PIPE_SUPPLY_CAP, PIPE_SCRUBBERS_CAP, PIPE_FUEL_CAP, PIPE_AUX_CAP)
			return dir
///// Z-Level stuff
		if(PIPE_UP,PIPE_DOWN,PIPE_SUPPLY_UP,PIPE_SUPPLY_DOWN,PIPE_SCRUBBERS_UP,PIPE_SCRUBBERS_DOWN,PIPE_FUEL_UP,PIPE_FUEL_DOWN,PIPE_AUX_UP,PIPE_AUX_DOWN)
			return dir
///// Z-Level stuff
	return 0

/obj/item/pipe/proc/get_pdir() //endpoints for regular pipes

	var/flip = turn(dir, 180)
//	var/cw = turn(dir, -90)
//	var/acw = turn(dir, 90)

	if (!(pipe_type in list(PIPE_HE_STRAIGHT, PIPE_HE_BENT, PIPE_JUNCTION)))
		return get_pipe_dir()
	switch(pipe_type)
		if(PIPE_HE_STRAIGHT,PIPE_HE_BENT)
			return 0
		if(PIPE_JUNCTION)
			return flip
	return 0

// return the h_dir (heat-exchange pipes) from the type and the dir

/obj/item/pipe/proc/get_hdir() //endpoints for h/e pipes

//	var/flip = turn(dir, 180)
//	var/cw = turn(dir, -90)

	switch(pipe_type)
		if(PIPE_HE_STRAIGHT)
			return get_pipe_dir()
		if(PIPE_HE_BENT)
			return get_pipe_dir()
		if(PIPE_JUNCTION)
			return dir
		else
			return 0

/obj/item/pipe/attack_self(mob/user as mob)
	return rotate()

/obj/item/pipe/attackby(obj/item/attacking_item, mob/user)
	..()
	//*
	if (attacking_item.tool_behaviour != TOOL_WRENCH && !istype(attacking_item, /obj/item/pipewrench))
		return ..()
	var/static/list/convertible_pipes = list(
		PIPE_SIMPLE_STRAIGHT, PIPE_SIMPLE_BENT,
		PIPE_SCRUBBERS_STRAIGHT, PIPE_SCRUBBERS_BENT,
		PIPE_SUPPLY_STRAIGHT, PIPE_SUPPLY_BENT,
		PIPE_FUEL_STRAIGHT, PIPE_FUEL_BENT,
		PIPE_AUX_STRAIGHT, PIPE_AUX_BENT
	)
	var/static/list/straight_pipes = list(
		PIPE_SIMPLE_STRAIGHT,
		PIPE_SCRUBBERS_STRAIGHT,
		PIPE_SUPPLY_STRAIGHT,
		PIPE_FUEL_STRAIGHT,
		PIPE_AUX_STRAIGHT
	)
	if(istype(attacking_item, /obj/item/pipewrench) && (pipe_type in convertible_pipes))
		var/skill = get_atmospherics_skill(user)
		var/list/options
		if(skill >= SKILL_LEVEL_TRAINED)
			options = list("Fasten Pipe", "Toggle Straight/Bent", "Standard Layer", "Scrubber Layer", "Supply Layer", "Fuel Layer", "Aux Layer")
		else
			options = list("Fasten Pipe", "Toggle Straight/Bent", "Cycle Pipe Layer")
		var/action = tgui_input_list(user, "Select pipe wrench action:", "Pipe Wrench", options, "Fasten Pipe")
		if(!action || QDELETED(src) || !user.Adjacent(src))
			return TRUE
		if(action != "Fasten Pipe")
			var/convert_delay = get_pipe_convert_delay(user)
			if(convert_delay > 0)
				if(!attacking_item.use_tool(src, user, convert_delay, volume = 50))
					return TRUE
				if(QDELETED(src))
					return TRUE
			else
				attacking_item.play_tool_sound(get_turf(src), 50)

			var/is_straight = (pipe_type in straight_pipes)
			switch(action)
				if("Toggle Straight/Bent")
					switch(pipe_type)
						if(PIPE_SIMPLE_STRAIGHT)
							pipe_type = PIPE_SIMPLE_BENT
						if(PIPE_SIMPLE_BENT)
							pipe_type = PIPE_SIMPLE_STRAIGHT
						if(PIPE_SCRUBBERS_STRAIGHT)
							pipe_type = PIPE_SCRUBBERS_BENT
						if(PIPE_SCRUBBERS_BENT)
							pipe_type = PIPE_SCRUBBERS_STRAIGHT
						if(PIPE_SUPPLY_STRAIGHT)
							pipe_type = PIPE_SUPPLY_BENT
						if(PIPE_SUPPLY_BENT)
							pipe_type = PIPE_SUPPLY_STRAIGHT
						if(PIPE_FUEL_STRAIGHT)
							pipe_type = PIPE_FUEL_BENT
						if(PIPE_FUEL_BENT)
							pipe_type = PIPE_FUEL_STRAIGHT
						if(PIPE_AUX_STRAIGHT)
							pipe_type = PIPE_AUX_BENT
						if(PIPE_AUX_BENT)
							pipe_type = PIPE_AUX_STRAIGHT
				if("Cycle Pipe Layer")
					switch(pipe_type)
						if(PIPE_SIMPLE_STRAIGHT)
							pipe_type = PIPE_SCRUBBERS_STRAIGHT
						if(PIPE_SIMPLE_BENT)
							pipe_type = PIPE_SCRUBBERS_BENT
						if(PIPE_SCRUBBERS_STRAIGHT)
							pipe_type = PIPE_SUPPLY_STRAIGHT
						if(PIPE_SCRUBBERS_BENT)
							pipe_type = PIPE_SUPPLY_BENT
						if(PIPE_SUPPLY_STRAIGHT)
							pipe_type = PIPE_FUEL_STRAIGHT
						if(PIPE_SUPPLY_BENT)
							pipe_type = PIPE_FUEL_BENT
						if(PIPE_FUEL_STRAIGHT)
							pipe_type = PIPE_AUX_STRAIGHT
						if(PIPE_FUEL_BENT)
							pipe_type = PIPE_AUX_BENT
						if(PIPE_AUX_STRAIGHT)
							pipe_type = PIPE_SIMPLE_STRAIGHT
						if(PIPE_AUX_BENT)
							pipe_type = PIPE_SIMPLE_BENT
				if("Standard Layer")
					pipe_type = is_straight ? PIPE_SIMPLE_STRAIGHT : PIPE_SIMPLE_BENT
				if("Scrubber Layer")
					pipe_type = is_straight ? PIPE_SCRUBBERS_STRAIGHT : PIPE_SCRUBBERS_BENT
				if("Supply Layer")
					pipe_type = is_straight ? PIPE_SUPPLY_STRAIGHT : PIPE_SUPPLY_BENT
				if("Fuel Layer")
					pipe_type = is_straight ? PIPE_FUEL_STRAIGHT : PIPE_FUEL_BENT
				if("Aux Layer")
					pipe_type = is_straight ? PIPE_AUX_STRAIGHT : PIPE_AUX_BENT
			update()
			return TRUE

	if (!isturf(src.loc))
		return TRUE
	if (pipe_type in list (PIPE_SIMPLE_STRAIGHT, PIPE_SUPPLY_STRAIGHT, PIPE_SCRUBBERS_STRAIGHT, PIPE_FUEL_STRAIGHT, PIPE_AUX_STRAIGHT, PIPE_HE_STRAIGHT, PIPE_MVALVE))
		if(dir==2)
			set_dir(1)
		else if(dir==8)
			set_dir(4)
	else if (pipe_type in list(PIPE_MANIFOLD4W, PIPE_SUPPLY_MANIFOLD4W, PIPE_SCRUBBERS_MANIFOLD4W, PIPE_FUEL_MANIFOLD4W, PIPE_AUX_MANIFOLD4W, PIPE_OMNI_MIXER, PIPE_OMNI_FILTER))
		set_dir(2)
	var/pipe_dir = get_pipe_dir()

	for(var/obj/structure/machinery/atmospherics/M in src.loc)
		if((M.initialize_directions & pipe_dir) && M.check_connect_types_construction(M,src))	// matches at least one direction on either type of pipe & same connection type
			to_chat(user, SPAN_WARNING("There is already a pipe of the same type at this location."))
			return TRUE
	// no conflicts found

	var/fasten_delay = get_pipe_fasten_delay(user, attacking_item)
	if(fasten_delay > 0)
		to_chat(user, SPAN_NOTICE("You begin fastening \the [src]..."))
		if(!attacking_item.use_tool(src, user, fasten_delay, volume = 50))
			return TRUE
		if(QDELETED(src) || !isturf(src.loc))
			return TRUE
		for(var/obj/structure/machinery/atmospherics/M in src.loc)
			if((M.initialize_directions & pipe_dir) && M.check_connect_types_construction(M,src))
				to_chat(user, SPAN_WARNING("There is already a pipe of the same type at this location."))
				return TRUE

	var/pipefailtext = SPAN_WARNING("There's nothing to connect this pipe section to!") //(with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)"

	//TODO: Move all of this stuff into the various pipe constructors.
	switch(pipe_type)
		if(PIPE_SIMPLE_STRAIGHT, PIPE_SIMPLE_BENT)
			var/obj/structure/machinery/atmospherics/pipe/simple/P = new( src.loc )
			P.pipe_color = color
			P.set_dir(src.dir)
			P.initialize_directions = pipe_dir
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext)
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_SUPPLY_STRAIGHT, PIPE_SUPPLY_BENT)
			var/obj/structure/machinery/atmospherics/pipe/simple/hidden/supply/P = new( src.loc )
			P.color = color
			P.set_dir(src.dir)
			P.initialize_directions = pipe_dir
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext)
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_SCRUBBERS_STRAIGHT, PIPE_SCRUBBERS_BENT)
			var/obj/structure/machinery/atmospherics/pipe/simple/hidden/scrubbers/P = new( src.loc )
			P.color = color
			P.set_dir(src.dir)
			P.initialize_directions = pipe_dir
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext)
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_FUEL_STRAIGHT, PIPE_FUEL_BENT)
			var/obj/structure/machinery/atmospherics/pipe/simple/hidden/fuel/P = new( src.loc )
			P.color = color
			P.set_dir(src.dir)
			P.initialize_directions = pipe_dir
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext)
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_AUX_STRAIGHT, PIPE_AUX_BENT)
			var/obj/structure/machinery/atmospherics/pipe/simple/hidden/aux/P = new( src.loc )
			P.color = color
			P.set_dir(src.dir)
			P.initialize_directions = pipe_dir
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext)
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_UNIVERSAL)
			var/obj/structure/machinery/atmospherics/pipe/simple/hidden/universal/P = new( src.loc )
			P.color = color
			P.set_dir(src.dir)
			P.initialize_directions = pipe_dir
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext)
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_HE_STRAIGHT, PIPE_HE_BENT)
			var/obj/structure/machinery/atmospherics/pipe/simple/heat_exchanging/P = new ( src.loc )
			P.set_dir(src.dir)
			P.initialize_directions = pipe_dir //this var it's used to know if the pipe is bent or not
			P.initialize_directions_he = pipe_dir
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext)
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_CONNECTOR)		// connector
			var/obj/structure/machinery/atmospherics/portables_connector/C = new( src.loc )
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			if (pipename)
				C.name = pipename
			var/turf/T = C.loc
			C.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			C.update_underfloor_from_turf()
			C.atmos_init()
			C.build_network()
			if (C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_CONNECTOR_FUEL)		// connector
			var/obj/structure/machinery/atmospherics/portables_connector/fuel/C = new( src.loc )
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			if (pipename)
				C.name = pipename
			var/turf/T = C.loc
			C.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			C.update_underfloor_from_turf()
			C.atmos_init()
			C.build_network()
			if (C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_CONNECTOR_AUX)		// connector
			var/obj/structure/machinery/atmospherics/portables_connector/aux/C = new( src.loc )
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			if (pipename)
				C.name = pipename
			var/turf/T = C.loc
			C.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			C.update_underfloor_from_turf()
			C.atmos_init()
			C.build_network()
			if (C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_MANIFOLD)		//manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold/M = new( src.loc )
			M.pipe_color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (QDELETED(M))
				to_chat(usr, pipefailtext)
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()

		if(PIPE_SUPPLY_MANIFOLD)		//manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold/hidden/supply/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()

		if(PIPE_SCRUBBERS_MANIFOLD)		//manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold/hidden/scrubbers/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()

		if(PIPE_FUEL_MANIFOLD)		//manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold/hidden/fuel/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()

		if(PIPE_AUX_MANIFOLD)		//manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold/hidden/aux/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()

		if(PIPE_MANIFOLD4W)		//4-way manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold4w/M = new( src.loc )
			M.pipe_color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (QDELETED(M))
				to_chat(usr, pipefailtext)
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()
			if (M.node4)
				M.node4.atmos_init()
				M.node4.build_network()

		if(PIPE_SUPPLY_MANIFOLD4W)		//4-way manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/supply/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			M.connect_types = src.connect_types
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()
			if (M.node4)
				M.node4.atmos_init()
				M.node4.build_network()

		if(PIPE_SCRUBBERS_MANIFOLD4W)		//4-way manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/scrubbers/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			M.connect_types = src.connect_types
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()
			if (M.node4)
				M.node4.atmos_init()
				M.node4.build_network()

		if(PIPE_FUEL_MANIFOLD4W)		//4-way manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/fuel/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			M.connect_types = src.connect_types
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()
			if (M.node4)
				M.node4.atmos_init()
				M.node4.build_network()

		if(PIPE_AUX_MANIFOLD4W)		//4-way manifold
			var/obj/structure/machinery/atmospherics/pipe/manifold4w/hidden/aux/M = new( src.loc )
			M.color = color
			M.set_dir(dir)
			M.initialize_directions = pipe_dir
			M.connect_types = src.connect_types
			//M.New()
			var/turf/T = M.loc
			M.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			M.update_underfloor_from_turf()
			M.atmos_init()
			if (!M)
				to_chat(usr, "There's nothing to connect this manifold to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			M.build_network()
			if (M.node1)
				M.node1.atmos_init()
				M.node1.build_network()
			if (M.node2)
				M.node2.atmos_init()
				M.node2.build_network()
			if (M.node3)
				M.node3.atmos_init()
				M.node3.build_network()
			if (M.node4)
				M.node4.atmos_init()
				M.node4.build_network()

		if(PIPE_JUNCTION)
			var/obj/structure/machinery/atmospherics/pipe/simple/heat_exchanging/junction/P = new ( src.loc )
			P.set_dir(src.dir)
			P.initialize_directions = src.get_pdir()
			P.initialize_directions_he = src.get_hdir()
			P.atmos_init()
			if (QDELETED(P))
				to_chat(usr, pipefailtext) //"There's nothing to connect this pipe to! (with how the pipe code works, at least one end needs to be connected to something, otherwise the game deletes the segment)")
				return TRUE
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_UVENT)		//unary vent
			var/obj/structure/machinery/atmospherics/unary/vent_pump/V = new( src.loc )
			V.set_dir(dir)
			V.initialize_directions = pipe_dir
			if (pipename)
				V.name = pipename
			var/turf/T = V.loc
			V.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			V.update_underfloor_from_turf()
			V.atmos_init()
			V.build_network()
			if (V.node)
				V.node.atmos_init()
				V.node.build_network()

		if(PIPE_AUX_UVENT)		//unary vent
			var/obj/structure/machinery/atmospherics/unary/vent_pump/aux/V = new( src.loc )
			V.set_dir(dir)
			V.initialize_directions = pipe_dir
			if (pipename)
				V.name = pipename
			var/turf/T = V.loc
			V.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			V.update_underfloor_from_turf()
			V.atmos_init()
			V.build_network()
			if (V.node)
				V.node.atmos_init()
				V.node.build_network()

		if(PIPE_MVALVE)		//manual valve
			var/obj/structure/machinery/atmospherics/valve/V = new( src.loc)
			V.set_dir(dir)
			V.initialize_directions = pipe_dir
			if (pipename)
				V.name = pipename
			var/turf/T = V.loc
			V.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			V.update_underfloor_from_turf()
			V.atmos_init()
			V.build_network()
			if (V.node1)
				V.node1.atmos_init()
				V.node1.build_network()
			if (V.node2)
				V.node2.atmos_init()
				V.node2.build_network()

		if(PIPE_PVENT) //passive vent
			var/obj/structure/machinery/atmospherics/pipe/vent_passive/V = new (src.loc)
			V.set_dir(dir)
			V.initialize_directions = pipe_dir
			if(pipename)
				V.name = pipename
			var/turf/T = V.loc
			V.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			V.update_underfloor_from_turf()
			V.build_network()
			V.atmos_init()
			if (V.node1)
				V.node1.atmos_init()
				V.node1.build_network()

		if(PIPE_PUMP)		//gas pump
			var/obj/structure/machinery/atmospherics/binary/pump/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_PUMP_FUEL)		//gas pump
			var/obj/structure/machinery/atmospherics/binary/pump/fuel/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_PUMP_AUX)		//gas pump
			var/obj/structure/machinery/atmospherics/binary/pump/aux/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_SCRUBBER)		//scrubber
			var/obj/structure/machinery/atmospherics/unary/vent_scrubber/S = new(src.loc)
			S.set_dir(dir)
			S.initialize_directions = pipe_dir
			if (pipename)
				S.name = pipename
			var/turf/T = S.loc
			S.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			S.update_underfloor_from_turf()
			S.atmos_init()
			S.build_network()
			if (S.node)
				S.node.atmos_init()
				S.node.build_network()

		if(PIPE_MTVALVE)		//manual t-valve
			var/obj/structure/machinery/atmospherics/tvalve/V = new(src.loc)
			V.set_dir(dir)
			V.initialize_directions = pipe_dir
			if (pipename)
				V.name = pipename
			var/turf/T = V.loc
			V.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			V.update_underfloor_from_turf()
			V.atmos_init()
			V.build_network()
			if (V.node1)
				V.node1.atmos_init()
				V.node1.build_network()
			if (V.node2)
				V.node2.atmos_init()
				V.node2.build_network()
			if (V.node3)
				V.node3.atmos_init()
				V.node3.build_network()

		if(PIPE_MTVALVEM)		//manual t-valve
			var/obj/structure/machinery/atmospherics/tvalve/mirrored/V = new(src.loc)
			V.set_dir(dir)
			V.initialize_directions = pipe_dir
			if (pipename)
				V.name = pipename
			var/turf/T = V.loc
			V.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			V.update_underfloor_from_turf()
			V.atmos_init()
			V.build_network()
			if (V.node1)
				V.node1.atmos_init()
				V.node1.build_network()
			if (V.node2)
				V.node2.atmos_init()
				V.node2.build_network()
			if (V.node3)
				V.node3.atmos_init()
				V.node3.build_network()

		if(PIPE_CAP)
			var/obj/structure/machinery/atmospherics/pipe/cap/C = new(src.loc)
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			C.atmos_init()
			C.build_network()
			if(C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_SUPPLY_CAP)
			var/obj/structure/machinery/atmospherics/pipe/cap/hidden/supply/C = new(src.loc)
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			C.atmos_init()
			C.build_network()
			if(C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_SCRUBBERS_CAP)
			var/obj/structure/machinery/atmospherics/pipe/cap/hidden/scrubbers/C = new(src.loc)
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			C.atmos_init()
			C.build_network()
			if(C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_FUEL_CAP)
			var/obj/structure/machinery/atmospherics/pipe/cap/hidden/fuel/C = new(src.loc)
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			C.atmos_init()
			C.build_network()
			if(C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_AUX_CAP)
			var/obj/structure/machinery/atmospherics/pipe/cap/hidden/aux/C = new(src.loc)
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			C.atmos_init()
			C.build_network()
			if(C.node)
				C.node.atmos_init()
				C.node.build_network()

		if(PIPE_PASSIVE_GATE)		//passive gate
			var/obj/structure/machinery/atmospherics/binary/passive_gate/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_PASSIVE_GATE_SCRUBBER)
			var/obj/structure/machinery/atmospherics/binary/passive_gate/scrubbers/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_PASSIVE_GATE_SUPPLY)
			var/obj/structure/machinery/atmospherics/binary/passive_gate/supply/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_PASSIVE_GATE_FUEL)
			var/obj/structure/machinery/atmospherics/binary/passive_gate/fuel/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_PASSIVE_GATE_AUX)
			var/obj/structure/machinery/atmospherics/binary/passive_gate/aux/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_VOLUME_PUMP)		//volume pump
			var/obj/structure/machinery/atmospherics/binary/pump/high_power/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()

		if(PIPE_HEAT_EXCHANGE)		// heat exchanger
			var/obj/structure/machinery/atmospherics/unary/heat_exchanger/C = new( src.loc )
			C.set_dir(dir)
			C.initialize_directions = pipe_dir
			if (pipename)
				C.name = pipename
			var/turf/T = C.loc
			C.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			C.update_underfloor_from_turf()
			C.atmos_init()
			C.build_network()
			if (C.node)
				C.node.atmos_init()
				C.node.build_network()
///// Z-Level stuff
		if(PIPE_UP)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/up/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_DOWN)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/down/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_SUPPLY_UP)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/up/supply/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_SUPPLY_DOWN)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/down/supply/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_SCRUBBERS_UP)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/up/scrubbers/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_SCRUBBERS_DOWN)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/down/scrubbers/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_FUEL_UP)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/up/fuel/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_FUEL_DOWN)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/down/fuel/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_AUX_UP)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/up/aux/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
		if(PIPE_AUX_DOWN)
			var/obj/structure/machinery/atmospherics/pipe/zpipe/down/aux/P = new(src.loc)
			P.set_dir(dir)
			P.initialize_directions = pipe_dir
			if (pipename)
				P.name = pipename
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
			if (P.node1)
				P.node1.atmos_init()
				P.node1.build_network()
			if (P.node2)
				P.node2.atmos_init()
				P.node2.build_network()
///// Z-Level stuff
		if(PIPE_OMNI_MIXER)
			var/obj/structure/machinery/atmospherics/omni/mixer/P = new(loc)
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()
		if(PIPE_OMNI_FILTER)
			var/obj/structure/machinery/atmospherics/omni/filter/P = new(loc)
			var/turf/T = P.loc
			P.level = T.underfloor_accessibility < UNDERFLOOR_INTERACTABLE ? 2 : 1
			P.update_underfloor_from_turf()
			P.atmos_init()
			P.build_network()

	attacking_item.play_tool_sound(get_turf(src), 50)
	user.visible_message( \
		"[visual_actor(user)] fastens the [visual_actor(src)].", \
		SPAN_NOTICE("You have fastened the [visual_actor(src)]."), \
		"You hear ratchet.")
	qdel(src)	// remove the pipe item

	return TRUE
	//TODO: DEFERRED

// ensure that setterm() is called for a newly connected pipeline



/obj/item/pipe_meter
	name = "meter"
	desc = "A meter that can be laid on pipes"
	icon = 'icons/obj/pipe-item.dmi'
	icon_state = "meter"
	item_state = "buildpipe"
	w_class = WEIGHT_CLASS_BULKY

/obj/item/pipe_meter/attackby(obj/item/attacking_item, mob/user)
	if (attacking_item.tool_behaviour == TOOL_WRENCH || istype(attacking_item, /obj/item/pipewrench))
		if(!locate(/obj/structure/machinery/atmospherics/pipe, src.loc))
			to_chat(user, SPAN_WARNING("You need to fasten it to a pipe"))
			return 1
		var/fasten_delay = get_pipe_fasten_delay(user, attacking_item)
		if(fasten_delay > 0)
			to_chat(user, SPAN_NOTICE("You begin fastening \the [src] to the pipe..."))
			if(!attacking_item.use_tool(src, user, fasten_delay, volume = 50))
				return TRUE
			if(QDELETED(src) || !locate(/obj/structure/machinery/atmospherics/pipe, src.loc))
				return TRUE
		else
			attacking_item.play_tool_sound(get_turf(src), 50)
		new/obj/structure/machinery/meter( src.loc )
		to_chat(user, SPAN_NOTICE("You have fastened the meter to the pipe"))
		qdel(src)
		return TRUE
	return ..()
