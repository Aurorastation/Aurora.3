/*
 * core/tools.dm
 * Tools used to manipulate integrated electronics, such as wiring, debugging, and assembly maintenance helpers.
 */

#define WIRE     "wire"
#define WIRING   "wiring"
#define UNWIRE   "unwire"
#define UNWIRING "unwiring"

/obj/item/integrated_electronics/wirer
	name = "circuit wirer"
	desc = "It's a small wiring tool, with a wire roll, electric soldering iron, wire cutter, and more in one package. \
	The wires used are generally useful for small electronics, such as circuitboards and breadboards, as opposed to larger wires \
	used for power or data transmission."
	icon = 'icons/obj/assemblies/electronic_tools.dmi'
	icon_state = "wirer-wire"
	item_state = "wirer"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	w_class = WEIGHT_CLASS_SMALL
	var/datum/integrated_io/selected_io
	var/mode = WIRE

/obj/item/integrated_electronics/wirer/update_icon()
	icon_state = "wirer-[mode]"

/obj/item/integrated_electronics/wirer/proc/wire(var/datum/integrated_io/io, mob/user)
	if(!io.holder.assembly)
		to_chat(user, SPAN_WARNING("\The [io.holder] needs to be secured inside an assembly first."))
		return

	switch (mode)
		if (WIRE)
			selected_io = io
			to_chat(user, SPAN_NOTICE("You attach a data wire to \the [selected_io.holder]'s [selected_io.name] data channel."))
			mode = WIRING
			update_icon()

		if (WIRING)
			if(io == selected_io)
				to_chat(user, SPAN_WARNING("Wiring \the [selected_io.holder]'s [selected_io.name] into itself is rather pointless."))
				return
			if(io.io_type != selected_io.io_type)
				to_chat(user, SPAN_WARNING("Those two types of channels are incompatable.  The first is a [selected_io.io_type], \
				while the second is a [io.io_type]."))

				return
			if(io.holder.assembly && io.holder.assembly != selected_io.holder.assembly)
				to_chat(user, SPAN_WARNING("Both \the [io.holder] and \the [selected_io.holder] need to be inside the same assembly."))
				return
			selected_io.linked |= io
			io.linked |= selected_io

			to_chat(user, SPAN_NOTICE("You connect \the [selected_io.holder]'s [selected_io.name] to \the [io.holder]'s [io.name]."))
			mode = WIRE
			update_icon()
			selected_io.holder.interact(user) // This is to update the UI.
			selected_io = null

		if (UNWIRE)
			selected_io = io
			if(!io.linked.len)
				to_chat(user, SPAN_WARNING("There is nothing connected to \the [selected_io] data channel."))
				selected_io = null
				return
			to_chat(user, SPAN_NOTICE("You prepare to detach a data wire from \the [selected_io.holder]'s [selected_io.name] data channel."))
			mode = UNWIRING
			update_icon()

		if (UNWIRING)
			if(io == selected_io)
				to_chat(user, SPAN_WARNING("You can't wire a pin into each other, so unwiring \the [selected_io.holder] from \
											the same pin is rather moot."))

				return
			if(selected_io in io.linked)
				io.linked.Remove(selected_io)
				selected_io.linked.Remove(io)
				to_chat(user, "<span class='notice'>You disconnect \the [selected_io.holder]'s [selected_io.name] from \
				\the [io.holder]'s [io.name].</span>")
				selected_io.holder.interact(user) // This is to update the UI.
				selected_io = null
				mode = UNWIRE
				update_icon()
			else
				to_chat(user, SPAN_WARNING("\The [selected_io.holder]'s [selected_io.name] and \the [io.holder]'s \
											[io.name] are not connected."))


/obj/item/integrated_electronics/wirer/attack_self(mob/user)
	switch(mode)
		if(WIRE)
			mode = UNWIRE
		if(WIRING)
			if(selected_io)
				to_chat(user, SPAN_NOTICE("You decide not to wire the data channel."))
			selected_io = null
			mode = WIRE
		if(UNWIRE)
			mode = WIRE
		if(UNWIRING)
			if(selected_io)
				to_chat(user, SPAN_NOTICE("You decide not to disconnect the data channel."))
			selected_io = null
			mode = UNWIRE
	update_icon()
	to_chat(user, SPAN_NOTICE("You set \the [src] to [mode]."))

#undef WIRE
#undef WIRING
#undef UNWIRE
#undef UNWIRING

/obj/item/integrated_electronics/debugger
	name = "circuit debugger"
	desc = "This small tool allows one working with custom machinery to directly set data to a specific pin, useful for writing \
	settings to specific circuits, or for debugging purposes.  It can also pulse activation pins."
	icon = 'icons/obj/assemblies/electronic_tools.dmi'
	icon_state = "debugger"
	obj_flags = OBJ_FLAG_CONDUCTABLE
	item_flags = ITEM_FLAG_NO_BLUDGEON
	w_class = WEIGHT_CLASS_SMALL
	var/data_to_write = null
	var/accepting_refs = 0

/obj/item/integrated_electronics/debugger/attack_self(mob/user)
	var/type_to_use = input("Please choose a type to use.","[src] type setting") as null|anything in list("string","number","ref", "null")
	if(!CanInteract(user, GLOB.physical_state))
		return

	var/new_data = null
	switch(type_to_use)
		if("string")
			accepting_refs = 0
			new_data = sanitize(input("Now type in a string.","[src] string writing") as null|text, MAX_MESSAGE_LEN, 1, 0, 1)
			if(istext(new_data) && CanInteract(user, GLOB.physical_state))
				data_to_write = new_data
				to_chat(user, SPAN_NOTICE("You set \the [src]'s memory to \"[new_data]\"."))
		if("number")
			accepting_refs = 0
			new_data = input("Now type in a number.","[src] number writing") as null|num
			if(isnum(new_data) && CanInteract(user, GLOB.physical_state))
				data_to_write = new_data
				to_chat(user, SPAN_NOTICE("You set \the [src]'s memory to [new_data]."))
		if("ref")
			accepting_refs = 1
			to_chat(user, "<span class='notice'>You turn \the [src]'s ref scanner on.  Slide it across \
			an object for a ref of that object to save it in memory.</span>")
		if("null")
			data_to_write = null
			to_chat(user, SPAN_NOTICE("You set \the [src]'s memory to absolutely nothing."))

/obj/item/integrated_electronics/debugger/afterattack(atom/target, mob/living/user, proximity)
	if(accepting_refs && proximity)
		data_to_write = WEAKREF(target)
		visible_message(SPAN_NOTICE("[visual_actor(user)] slides [src]'s ref scanner over \the [visual_actor(target)]."), visible_message_flags = LOCAL_MESSAGE)
		to_chat(user, "<span class='notice'>You set \the [src]'s memory to a reference to [target.name] \[Ref\].  The ref scanner is \
		now off.</span>")
		accepting_refs = 0

/obj/item/integrated_electronics/debugger/proc/write_data(var/datum/integrated_io/io, mob/user)
	switch (io.io_type)
		if (DATA_CHANNEL)
			io.write_data_to_pin(data_to_write)
			var/data_to_show = data_to_write
			if(isweakref(data_to_write))
				var/datum/weakref/w = data_to_write
				var/atom/A = w.resolve()
				data_to_show = A.name
			to_chat(user, SPAN_NOTICE("You write '[data_to_write ? data_to_show : "NULL"]' to the '[io]' pin of \the [io.holder]."))
		if (PULSE_CHANNEL)
			io.holder.check_then_do_work(ignore_power = TRUE)
			to_chat(user, SPAN_NOTICE("You pulse \the [io.holder]'s '[io]' pin."))

	io.holder.interact(user) // This is to update the UI.

/obj/item/integrated_electronics/detailer
	name = "assembly detailer"
	desc = "A combination autopainter and flash anodizer designed to give electronic assemblies a colorful, wear-resistant finish."
	icon = 'icons/obj/assemblies/electronic_tools.dmi'
	icon_state = "detailer"
	item_flags = ITEM_FLAG_NO_BLUDGEON
	w_class = WEIGHT_CLASS_SMALL
	// User-selected detail color used for assembly and wearable overlays.
	var/detail_color = COLOR_ASSEMBLY_WHITE
	var/static/list/color_list = list(
		"black" = COLOR_ASSEMBLY_BLACK,
		"machine gray" = COLOR_ASSEMBLY_BGRAY,
		"white" = COLOR_ASSEMBLY_WHITE,
		"red" = COLOR_ASSEMBLY_RED,
		"orange" = COLOR_ASSEMBLY_ORANGE,
		"beige" = COLOR_ASSEMBLY_BEIGE,
		"brown" = COLOR_ASSEMBLY_BROWN,
		"gold" = COLOR_ASSEMBLY_GOLD,
		"yellow" = COLOR_ASSEMBLY_YELLOW,
		"gurkha" = COLOR_ASSEMBLY_GURKHA,
		"light green" = COLOR_ASSEMBLY_LGREEN,
		"green" = COLOR_ASSEMBLY_GREEN,
		"light blue" = COLOR_ASSEMBLY_LBLUE,
		"blue" = COLOR_ASSEMBLY_BLUE,
		"purple" = COLOR_ASSEMBLY_PURPLE,
		"hot pink" = COLOR_ASSEMBLY_HOT_PINK
		)

/obj/item/integrated_electronics/detailer/Initialize()
	update_icon()
	return ..()

/obj/item/integrated_electronics/detailer/update_icon()
	ClearOverlays()
	var/image/detail_overlay = image('icons/obj/assemblies/electronic_tools.dmi', "detailer-color")
	detail_overlay.color = detail_color
	AddOverlays(detail_overlay)

/obj/item/integrated_electronics/detailer/attack_self(mob/user)
	var/color_choice = input(user, "Select color.", "Assembly Detailer", detail_color) as null|anything in color_list
	if(!color_choice)
		return
	if(!in_range(src, user))
		return
	detail_color = color_list[color_choice]
	update_icon()

/obj/item/storage/bag/circuits
	name = "circuit kit"
	desc = "A kit containing basic tools and parts for circuit projects."
	icon = 'icons/obj/assemblies/electronic_tools.dmi'
	icon_state = "circuit_kit"
	w_class = WEIGHT_CLASS_NORMAL
	display_contents_with_number = 0
	can_hold = list(
		/obj/item/integrated_circuit,
		/obj/item/storage/bag/circuits/mini,
		/obj/item/electronic_assembly,
		/obj/item/integrated_electronics,
		/obj/item/crowbar,
		/obj/item/integrated_electronics/wirer,
		/obj/item/integrated_electronics/debugger,
		/obj/item/integrated_electronics/detailer
	)
	make_exact_fit = TRUE

/obj/item/storage/bag/circuits/basic/fill()
	new /obj/item/storage/bag/circuits/mini/arithmetic(src)
	new /obj/item/storage/bag/circuits/mini/trig(src)
	new /obj/item/storage/bag/circuits/mini/input(src)
	new /obj/item/storage/bag/circuits/mini/output(src)
	new /obj/item/storage/bag/circuits/mini/memory(src)
	new /obj/item/storage/bag/circuits/mini/logic(src)
	new /obj/item/storage/bag/circuits/mini/time(src)
	new /obj/item/storage/bag/circuits/mini/reagents(src)
	new /obj/item/storage/bag/circuits/mini/transfer(src)
	new /obj/item/storage/bag/circuits/mini/converter(src)
	new /obj/item/storage/bag/circuits/mini/power(src)

	new /obj/item/electronic_assembly(src)
	new /obj/item/assembly/electronic_assembly(src)
	new /obj/item/assembly/electronic_assembly(src)
	new /obj/item/integrated_electronics/wirer(src)
	new /obj/item/integrated_electronics/debugger(src)
	new /obj/item/integrated_electronics/detailer(src)
	new /obj/item/crowbar(src)

/obj/item/storage/bag/circuits/all/fill()
	..()
	new /obj/item/storage/bag/circuits/mini/arithmetic/all(src)
	new /obj/item/storage/bag/circuits/mini/trig/all(src)
	new /obj/item/storage/bag/circuits/mini/input/all(src)
	new /obj/item/storage/bag/circuits/mini/output/all(src)
	new /obj/item/storage/bag/circuits/mini/memory/all(src)
	new /obj/item/storage/bag/circuits/mini/logic/all(src)
	new /obj/item/storage/bag/circuits/mini/smart/all(src)
	new /obj/item/storage/bag/circuits/mini/manipulation/all(src)
	new /obj/item/storage/bag/circuits/mini/time/all(src)
	new /obj/item/storage/bag/circuits/mini/reagents/all(src)
	new /obj/item/storage/bag/circuits/mini/transfer/all(src)
	new /obj/item/storage/bag/circuits/mini/converter/all(src)
	new /obj/item/storage/bag/circuits/mini/power/all(src)

	new /obj/item/electronic_assembly(src)
	new /obj/item/electronic_assembly/medium(src)
	new /obj/item/electronic_assembly/large(src)
	new /obj/item/electronic_assembly/drone(src)
	new /obj/item/integrated_electronics/wirer(src)
	new /obj/item/integrated_electronics/debugger(src)
	new /obj/item/integrated_electronics/detailer(src)
	new /obj/item/crowbar(src)

/obj/item/storage/bag/circuits/mini
	name = "circuit box"
	desc = "Stores circuits by category for easier organization."
	w_class = WEIGHT_CLASS_SMALL
	display_contents_with_number = TRUE
	pickup_blacklist = list(
						/obj/item/storage/bag/circuits
							)
	can_hold = list(/obj/item/integrated_circuit)
	var/spawn_flags_to_use = IC_SPAWN_DEFAULT
	var/list/spawn_types = list()

/obj/item/storage/bag/circuits/mini/fill()
	spawn_types = typecacheof(spawn_types)
	for (var/thing in typecache_filter_list(SSelectronics.all_integrated_circuits, spawn_types))
		var/obj/item/integrated_circuit/IC = thing
		if (IC.spawn_flags & spawn_flags_to_use)
			for (var/i in 1 to 4)
				new IC.type(src)

/obj/item/storage/bag/circuits/mini/arithmetic
	name = "arithmetic circuit box"
	desc = "Contains arithmetic and numeric utility circuits."
	icon_state = "box_arithmetic"
	spawn_types = list(
		/obj/item/integrated_circuit/arithmetic
	)

/obj/item/storage/bag/circuits/mini/arithmetic/all // Don't believe this will ever be needed.
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/trig
	name = "trig circuit box"
	desc = "Contains trigonometric circuits."
	icon_state = "box_trig"
	spawn_types = list(
		/obj/item/integrated_circuit/trig
	)

/obj/item/storage/bag/circuits/mini/trig/all // Ditto
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/input
	name = "input circuit box"
	desc = "Contains circuits that read data from the surrounding environment."
	icon_state = "box_input"
	spawn_types = list(
		/obj/item/integrated_circuit/input
	)

/obj/item/storage/bag/circuits/mini/input/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/output
	name = "output circuit box"
	desc = "Contains circuits that display, announce, or transmit data."
	icon_state = "box_output"
	spawn_types = list(
		/obj/item/integrated_circuit/output
	)

/obj/item/storage/bag/circuits/mini/output/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/memory
	name = "memory circuit box"
	desc = "Contains memory circuits for storing circuit data."
	icon_state = "box_memory"
	spawn_types = list(
		/obj/item/integrated_circuit/memory
	)

/obj/item/storage/bag/circuits/mini/memory/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/logic
	name = "logic circuit box"
	desc = "Contains logic circuits for boolean-style control and comparisons."
	icon_state = "box_logic"
	spawn_types = list(
		/obj/item/integrated_circuit/logic
	)

/obj/item/storage/bag/circuits/mini/logic/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/time
	name = "time circuit box"
	desc = "Contains timer and clock circuits."
	icon_state = "box_time"
	spawn_types = list(
		/obj/item/integrated_circuit/time
	)

/obj/item/storage/bag/circuits/mini/time/fill()
	var/list/basic_time_circuits = list(
		/obj/item/integrated_circuit/time/delay,
		/obj/item/integrated_circuit/time/delay/five_sec,
		/obj/item/integrated_circuit/time/delay/one_sec,
		/obj/item/integrated_circuit/time/delay/half_sec,
		/obj/item/integrated_circuit/time/delay/tenth_sec,
		/obj/item/integrated_circuit/time/ticker/fast,
		/obj/item/integrated_circuit/time/ticker,
		/obj/item/integrated_circuit/time/ticker/slow,
		/obj/item/integrated_circuit/time/ticker/very_slow,
		/obj/item/integrated_circuit/time/clock
	)
	for(var/circuit_type in basic_time_circuits)
		for(var/i in 1 to 4)
			new circuit_type(src)

/obj/item/storage/bag/circuits/mini/time/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/time/all/fill()
	var/list/all_time_circuits = list(
		/obj/item/integrated_circuit/time/delay,
		/obj/item/integrated_circuit/time/delay/five_sec,
		/obj/item/integrated_circuit/time/delay/one_sec,
		/obj/item/integrated_circuit/time/delay/half_sec,
		/obj/item/integrated_circuit/time/delay/tenth_sec,
		/obj/item/integrated_circuit/time/delay/custom,
		/obj/item/integrated_circuit/time/ticker/rapid,
		/obj/item/integrated_circuit/time/ticker/fast,
		/obj/item/integrated_circuit/time/ticker,
		/obj/item/integrated_circuit/time/ticker/slow,
		/obj/item/integrated_circuit/time/ticker/very_slow,
		/obj/item/integrated_circuit/time/ticker/custom,
		/obj/item/integrated_circuit/time/clock
	)
	for(var/circuit_type in all_time_circuits)
		for(var/i in 1 to 4)
			new circuit_type(src)

/obj/item/storage/bag/circuits/mini/reagents
	name = "reagent circuit box"
	desc = "Contains circuits for handling reagents and containers."
	icon_state = "box_reagents"
	spawn_types = list(
		/obj/item/integrated_circuit/reagent
	)

/obj/item/storage/bag/circuits/mini/reagents/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/transfer
	name = "transfer circuit box"
	desc = "Contains circuits for routing data between pins and devices."
	icon_state = "box_transfer"
	spawn_types = list(
		/obj/item/integrated_circuit/transfer
	)

/obj/item/storage/bag/circuits/mini/transfer/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/converter
	name = "converter circuit box"
	desc = "Contains circuits for converting data between supported formats."
	icon_state = "box_converter"
	spawn_types = list(
		/obj/item/integrated_circuit/converter
	)

/obj/item/storage/bag/circuits/mini/converter/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/smart
	name = "smart box"
	desc = "Contains smart control circuits for navigation and automation."
	icon_state = "box_ai"
	spawn_types = list(
		/obj/item/integrated_circuit/smart
	)

/obj/item/storage/bag/circuits/mini/smart/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/manipulation
	name = "manipulation box"
	desc = "Contains circuits that perform physical actions through an assembly."
	icon_state = "box_manipulation"
	spawn_types = list(
		/obj/item/integrated_circuit/manipulation
	)

/obj/item/storage/bag/circuits/mini/manipulation/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH

/obj/item/storage/bag/circuits/mini/power
	name = "power circuit box"
	desc = "Contains circuits that generate, receive, or transmit power."
	icon_state = "box_power"
	spawn_types = list(
		/obj/item/integrated_circuit/passive/power,
		/obj/item/integrated_circuit/power
	)

/obj/item/storage/bag/circuits/mini/power/all
	spawn_flags_to_use = IC_SPAWN_DEFAULT|IC_SPAWN_RESEARCH
