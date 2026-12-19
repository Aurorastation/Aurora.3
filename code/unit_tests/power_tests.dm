/datum/unit_test/roundstart_cable_connectivity
	name = "POWER: Roundstart Cables that are Connected Share Powernets"
	groups = list("map")

/datum/unit_test/roundstart_cable_connectivity/proc/find_connected_neighbours(var/obj/structure/cable/C)
	. = list()
	if(C.d1 != 0)
		. += get_connected_neighbours(C, C.d1)
	if(C.d2 != 0)
		. += get_connected_neighbours(C, C.d2)

/datum/unit_test/roundstart_cable_connectivity/proc/get_connected_neighbours(var/obj/structure/cable/self, var/dir)
	var/turf/T = get_step(get_turf(self), dir)
	var/reverse = REVERSE_DIR(dir)

	. = list() //can have multiple connected neighbours for a dir, e.g. Y-junctions
	for(var/obj/structure/cable/other in T)
		if(other.d1 == reverse || other.d2 == reverse)
			. += other

/datum/unit_test/roundstart_cable_connectivity/start_test()
	var/failed = 0
	var/list/found_cables = list()

	//there is a cable list, but for testing purposes we search every cable in the world
	for(var/obj/structure/cable/C in world)
		if(C in found_cables)
			continue
		var/list/to_search = list(C)
		var/list/searched = list()
		while(to_search.len)
			var/obj/structure/cable/next = to_search[to_search.len]
			to_search.len--
			searched += next
			for(var/obj/structure/cable/other in get_connected_neighbours(next))
				if(other in searched)
					continue
				if(next.powernet != other.powernet)
					TEST_FAIL("Cable at ([next.x], [next.y], [next.z]) did not share powernet with connected neighbour at ([other.x], [other.y], [other.z])")
					failed++
				to_search += other

		found_cables += searched

	if(failed)
		TEST_FAIL("Found [failed] bad cables.")
	else
		TEST_PASS("All connected roundstart cables have matching powernets.")

	return 1


/datum/unit_test/areas_apc_uniqueness
	name = "POWER: Each area should have at most one APC."
	groups = list("map")

/datum/unit_test/areas_apc_uniqueness/start_test()
	var/failed = 0
	for(var/area/A in world)
		var/obj/structure/machinery/power/apc/found_apc = null
		for(var/obj/structure/machinery/power/apc/APC in A)
			if(!found_apc)
				found_apc = APC
				continue
			TEST_FAIL("Duplicated APCs in area: [A.name]. #1: [log_info_line(found_apc)]  #2: [log_info_line(APC)]")
			failed++

	if(failed)
		TEST_FAIL("Found [failed] duplicate APCs.")
	else
		TEST_PASS("No areas with duplicated APCs have been found.")
	return 1

/datum/unit_test/area_power_tally_accuracy
	name = "POWER: All areas must have accurate power use values."
	groups = list("map")

/datum/unit_test/area_power_tally_accuracy/start_test()
	var/failed = FALSE
	var/list/channel_names = list("equip", "light", "environ")
	for(var/area/A in world)
		var/list/old_values = list(A.used_equip, A.used_light, A.used_environ)
		A.retally_power()
		var/list/new_values = list(A.used_equip, A.used_light, A.used_environ)
		for(var/i in 1 to length(old_values))
			if(abs(old_values[i] - new_values[i]) > 1) // Round because there can in fact be roundoff error here apparently.
				failed = TRUE
				TEST_FAIL("The area [A.name] had improper power use values on the [channel_names[i]] channel: was [old_values[i]] but should be [new_values[i]].")

	if(failed)
		TEST_FAIL("At least one area had improper power use values")
	else
		TEST_PASS("All areas had accurate power use values.")
	return 1

/datum/unit_test/jumper_cables
	name = "POWER: Jumper cables supply one area or wired machine"
	groups = list("machinery")

/datum/unit_test/jumper_cables/start_test()
	// Use an unpowered area without switching off equipment used by other tests.
	var/turf/location
	for(var/turf/space/candidate in world)
		if(candidate.x <= TRANSITIONEDGE + /obj/item/jumper_cables::cable_length + 1 || candidate.y <= TRANSITIONEDGE + 1)
			continue
		if(!istype(candidate.loc, /area/space) || get_step(candidate, WEST)?.loc != candidate.loc || get_step(candidate, SOUTH)?.loc != candidate.loc)
			continue
		if(!istype(get_step(candidate, NORTH), /turf/space) || !istype(get_step(candidate, NORTHWEST), /turf/space))
			continue
		location = candidate
		break
	TEST_ASSERT(location, "No unpowered test turf found.")
	var/area/test_area = get_area(location)
	var/mob/living/carbon/human/user = new(location)
	var/obj/item/jumper_cables/leads = new(location)
	var/obj/item/storage/backpack/cell/pack = new(location)
	TEST_ASSERT(user.put_in_active_hand(leads), "Could not hold the cables.")
	TEST_ASSERT(user.equip_to_slot_if_possible(pack, slot_back_str), "Could not wear the cell backpack.")

	var/obj/structure/machinery/vending/engivend/noid/vendor = new(get_step(location, WEST))
	var/obj/structure/machinery/door/airlock/glass/door = new(get_step(location, SOUTH))
	TEST_ASSERT((vendor.stat & NOPOWER) && !door.arePowerSystemsOn(), "Both machines must start unpowered.")
	leads.resolve_attackby(vendor, user)
	TEST_ASSERT_NULL(vendor.jumper_cables, "An empty pack powered the vendor.")

	var/obj/item/cell/first = new(pack)
	var/obj/item/cell/high/second = new(pack)
	first.charge = vendor.vend_power_usage * CELLRATE / 2
	var/old_oneoff = test_area.oneoff_equip
	leads.resolve_attackby(vendor, user)
	TEST_ASSERT(vendor.operable() && !door.arePowerSystemsOn(), "The connection did not isolate the vendor.")
	vendor.power_change()
	TEST_ASSERT(vendor.powered() && vendor.operable(), "An area update cancelled portable power.")
	var/datum/data/vending_product/product = vendor.product_records[1]
	var/old_stock = product.amount
	vendor.vend(product, user)
	TEST_ASSERT_EQUAL(product.amount, old_stock - 1, "The vendor failed to vend.")
	TEST_ASSERT(!first.charge && second.charge < second.maxcharge, "The vend did not draw across both cells.")
	TEST_ASSERT_EQUAL(test_area.oneoff_equip, old_oneoff, "The vend also billed the area.")
	var/old_load = test_area.used_equip
	vendor.update_use_power(POWER_USE_IDLE)
	var/old_charge = second.charge
	leads.process(1)
	TEST_ASSERT(second.charge < old_charge, "Idle consumption did not drain the pack.")
	TEST_ASSERT_EQUAL(test_area.used_equip, old_load, "The area was also billed for idle consumption.")
	leads.attack_self(user)
	TEST_ASSERT((vendor.stat & NOPOWER) && !vendor.jumper_cables, "Disconnecting left the vendor powered.")
	TEST_ASSERT_EQUAL(test_area.used_equip, old_load + vendor.idle_power_usage, "Disconnecting did not restore the area load.")
	leads.resolve_attackby(vendor, user)
	pack.remove_from_storage(second, location)
	TEST_ASSERT(!leads.connected && !vendor.powered(), "Removing the last charged cell left the vendor powered.")
	pack.handle_item_insertion(second, TRUE, user)
	leads.resolve_attackby(vendor, user)
	TEST_ASSERT(vendor.powered(), "The vendor did not reconnect after refilling the backpack.")
	user.drop_item()
	TEST_ASSERT(!leads.connected && !vendor.powered(), "Dropping the leads left the vendor powered.")
	TEST_ASSERT(user.put_in_active_hand(leads), "Could not pick the cables back up.")
	qdel(vendor)

	leads.resolve_attackby(door, user)
	TEST_ASSERT(door.arePowerSystemsOn(), "An airlock on the environment channel did not power up.")
	door.locked = TRUE
	TEST_ASSERT(!door.can_open(), "Jumper cables bypassed the bolts.")
	door.locked = FALSE
	old_charge = second.charge
	user.swap_hand()
	door.attack_hand(user)
	TEST_ASSERT(door.operating && second.charge < old_charge, "The airlock did not start opening on cell power.")
	user.swap_hand()
	var/datum/beam/access_cable/beam = leads.cable_beam
	TEST_ASSERT(istype(beam) && beam.visual, "The jumper cables did not create a smooth cable.")
	var/obj/effect/ebeam/access_cable/visual = beam.visual
	// The top of the cable sprite must land on the center of the airlock one tile south.
	var/matrix/cable_transform = visual.transform
	TEST_ASSERT_EQUAL(cable_transform.c + cable_transform.b * world.icon_size / 2, 0, "The cable missed the airlock horizontally.")
	TEST_ASSERT_EQUAL(cable_transform.f + cable_transform.e * world.icon_size / 2, -world.icon_size, "The cable missed the airlock vertically.")
	user.set_glide_size(8)
	TEST_ASSERT(step(user, NORTHWEST), "Could not take a diagonal step with the cables.")
	TEST_ASSERT(beam.visual == visual && visual.loc == user.loc && length(beam.elements) == 1, "Moving rebuilt or detached the cable.")
	TEST_ASSERT(beam.origin_glide.offset_x == world.icon_size && beam.origin_glide.offset_y == -world.icon_size, "The cable missed part of the diagonal step.")
	TEST_ASSERT(door.arePowerSystemsOn(), "Moving within reach interrupted power.")
	user.forceMove(locate(location.x - leads.cable_length - 1, location.y, location.z))
	TEST_ASSERT(!leads.connected && !door.arePowerSystemsOn(), "Walking out of reach did not unplug the airlock.")
	TEST_ASSERT(QDELETED(visual), "The cable remained visible after disconnecting.")
	qdel(door)
	user.forceMove(location)

	var/obj/structure/machinery/power/radial_floodlight/light = new(get_step(location, WEST))
	light.anchored = TRUE
	leads.resolve_attackby(light, user)
	old_charge = second.charge
	user.swap_hand()
	light.attack_hand(user)
	light.process()
	TEST_ASSERT(light.on && !light.powernet, "The wired light failed without a cable knot.")
	leads.process(1)
	TEST_ASSERT_EQUAL(second.charge, old_charge - light.active_power_usage * CELLRATE, "The wired light must pay for just one draw.")
	var/datum/powernet/network = new
	network.add_machine(light)
	network.avail = light.active_power_usage
	light.process()
	TEST_ASSERT(!network.load && !network.newavail, "The jumper connection drew from or backfed the powernet.")
	// A machine using the standard wire macros must see only its own supply, even on a loaded net.
	network.load = 100
	old_charge = second.charge
	TEST_ASSERT_EQUAL(POWER_AVAIL(light), old_charge / CELLRATE, "Wired availability ignored the attached cell.")
	TEST_ASSERT_EQUAL(POWER_LOAD(light), 0, "The grid load leaked into the portable supply.")
	TEST_ASSERT_EQUAL(POWER_SURPLUS(light), old_charge / CELLRATE, "Grid load reduced the portable surplus.")
	var/draw = POWER_DRAW(light, 1000)
	TEST_ASSERT_EQUAL(draw, 1000, "The wired preview used grid availability.")
	TEST_ASSERT_EQUAL(second.charge, old_charge, "Checking the power draw drained the cell.")
	DRAW_POWER(light, draw)
	TEST_ASSERT_EQUAL(second.charge, old_charge - draw * CELLRATE, "The standard draw did not bill the cell once.")
	TEST_ASSERT_EQUAL(network.load, 100, "The standard draw also billed the grid.")
	user.swap_hand()
	leads.attack_self(user)
	TEST_ASSERT_EQUAL(POWER_DRAW(light, 1000), network.avail - network.load, "The standard draw did not return to grid surplus.")
	network.load = 0
	light.process()
	TEST_ASSERT(light.on && network.load == light.active_power_usage, "The light did not resume using its wire.")
	leads.resolve_attackby(light, user)
	second.charge = 1
	light.process()
	TEST_ASSERT(!light.on && !leads.connected && !second.charge, "An insufficient supply kept the light running.")
	qdel(light)
	if(!QDELETED(network))
		qdel(network)

	user.swap_hand()
	var/obj/item/cell/loose = new(location)
	TEST_ASSERT(user.put_in_active_hand(loose), "Could not hold a loose cell.")
	loose.resolve_attackby(leads, user)
	TEST_ASSERT_EQUAL(loose.loc, leads, "The cell was not clipped onto the cables.")
	TEST_ASSERT_EQUAL(leads.get_cell(), loose, "The clipped cell was not detected.")
	user.swap_hand()
	TEST_ASSERT_EQUAL(user.get_active_hand(), leads, "Could not select the cables after clipping the cell.")
	var/obj/structure/machinery/power/emitter/emitter = new(get_step(location, WEST))
	TEST_ASSERT(emitter.accepts_jumper_cables() && user.Adjacent(emitter) && !emitter.IsObscured(), "The emitter is not accessible.")
	leads.resolve_attackby(emitter, user)
	TEST_ASSERT_EQUAL(leads.cell_holder, leads, "The cables did not select the clipped cell over the worn pack.")
	TEST_ASSERT_EQUAL(emitter.jumper_cables, leads, "The emitter did not receive a connection.")
	TEST_ASSERT_EQUAL(POWER_AVAIL(emitter), loose.charge / CELLRATE, "The clipped cell did not supply the emitter.")
	qdel(emitter)
	TEST_ASSERT_NULL(leads.connected, "Deleting a machine left the leads attached.")

	var/obj/structure/machinery/power/terminal/terminal = new(get_step(location, WEST))
	TEST_ASSERT(!terminal.accepts_jumper_cables(), "A power terminal accepted a portable supply.")
	qdel(terminal)

	// Shield equipment draws from a cable under its tile rather than a registered powernet.
	var/obj/structure/machinery/shield_capacitor/capacitor = new(get_step(location, WEST))
	capacitor.anchored = TRUE
	capacitor.change_power_consumption(0, POWER_USE_ACTIVE)
	leads.resolve_attackby(capacitor, user)
	TEST_ASSERT_EQUAL(leads.connected, capacitor, "A zero charge setting prevented attaching the cables.")
	capacitor.change_power_consumption(1000, POWER_USE_ACTIVE)
	old_charge = loose.charge
	capacitor.process()
	leads.process(1)
	TEST_ASSERT_EQUAL(capacitor.stored_charge, 1000, "The shield capacitor did not receive its configured charge.")
	TEST_ASSERT_EQUAL(loose.charge, old_charge - 1000 * CELLRATE, "The shield capacitor was billed incorrectly.")
	qdel(capacitor)

	var/obj/structure/machinery/shieldwallgen/wall = new(get_step(location, WEST))
	wall.anchored = TRUE
	leads.resolve_attackby(wall, user)
	TEST_ASSERT(wall.power() && wall.storedpower == wall.active_power_usage, "The shield generator could not use portable power.")
	leads.attack_self(user)
	TEST_ASSERT(!wall.power(), "A disconnected shield generator still detected a wire.")
	qdel(wall)

	// The beacon has no area demand and does not need a cable knot for a portable draw.
	var/obj/structure/machinery/power/tesla_beacon/beacon = new(get_step(location, WEST))
	leads.resolve_attackby(beacon, user)
	TEST_ASSERT(beacon.jumper_cables == leads && HAS_POWER_CONNECTION(beacon) && !beacon.powernet, "A wired consumer needed a physical network.")
	old_charge = loose.charge
	beacon.active = TRUE
	beacon.process()
	TEST_ASSERT_EQUAL(loose.charge, old_charge - 1500 * CELLRATE, "The beacon did not bill the requested wattage.")
	loose.charge = 1
	TEST_ASSERT_EQUAL(POWER_DRAW(beacon, 1500), loose.charge / CELLRATE, "The preview exceeded the remaining cell charge.")
	DRAW_POWER(beacon, 1500)
	TEST_ASSERT(!loose.charge && !leads.connected && !HAS_POWER_CONNECTION(beacon), "The depleted beacon retained its connection.")
	qdel(beacon)
	leads.attack_self(user)
	TEST_ASSERT(user.is_holding(loose), "The clipped cell was not recovered.")
	qdel(loose)
	qdel(leads)
	qdel(pack)
	qdel(user)
	TEST_PASS("Cables isolated both power paths and released their connections.")
	return TRUE
