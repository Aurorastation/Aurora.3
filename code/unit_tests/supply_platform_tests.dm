/area/supply_platform_test
	name = "Supply pod test floor"
	requires_power = FALSE
	has_gravity = FALSE
	nevergravity = TRUE
	base_turf = /turf/unsimulated/floor

/// Keep equipment off the live overmap and provide actual ground at the away-drop navpoints.
/// The asynchronous flight test uses its own level so later tests cannot disturb its flight.
/datum/unit_test/proc/get_supply_test_z(test_key)
	var/static/list/test_levels = list()
	var/static/list/test_areas = list()
	if(!test_key)
		test_key = async ? "async" : "sync"
	var/test_z = test_levels[test_key]
	var/area/supply_platform_test/test_area = test_areas[test_key]
	if(!test_z)
		var/datum/space_level/test_level = SSmapping.add_new_zlevel("Supply pod tests ([test_key])", ZTRAITS_AWAY, contain_turfs = FALSE)
		test_z = test_level.z_value
		test_area = new
		test_levels[test_key] = test_z
		test_areas[test_key] = test_area

	var/list/test_turfs = block(locate(1, 1, test_z), locate(38, 30, test_z))
	// An assertion can return before a test's own cleanup. Remove its equipment before reuse.
	// Follow released contents through pod -> passenger -> equipment or gestalt nymphs.
	for(var/cleanup_pass in 1 to 3)
		for(var/turf/T in test_turfs)
			for(var/atom/movable/thing in T.contents.Copy())
				qdel(thing)
	for(var/turf/T in test_turfs)
		T = T.ChangeTurf(/turf/unsimulated/floor)
		T.change_area(get_area(T), test_area)
	return test_z

/datum/unit_test/supply_pad_computer_lifecycle
	name = "CARGO: Supply pads and their computers are independent linked objects"
	groups = list("map", "overmap")

/datum/unit_test/supply_pad_computer_lifecycle/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the supply pad test.")
	var/turf/landing_turf = locate(8, 8, test_z)
	TEST_ASSERT_NOTNULL(landing_turf, "Could not locate a turf for the supply pad test.")
	var/obj/structure/machinery/supply_endpoint/platform/pad = new(landing_turf)
	var/turf/computer_turf = locate(9, 7, test_z)
	TEST_ASSERT_EQUAL(pad.get_docking_turf(), landing_turf, "The pad's landing position is not its own tile.")
	TEST_ASSERT_EQUAL(pad.get_console_turf(), computer_turf, "The computer is not at the southeast corner of the pad.")
	TEST_ASSERT_NULL(pad.linked_console, "A standalone pad created a computer of its own.")
	TEST_ASSERT_EQUAL(length(pad.get_loading_turfs()), 9, "The landing pad does not have a 3x3 loading area.")
	TEST_ASSERT_EQUAL(length(pad.platform_tiles), 9, "The pad did not create nine real grates.")
	for(var/obj/structure/lattice/catwalk/indoor/grate/grate in pad.platform_tiles)
		if(get_turf(grate) == landing_turf)
			TEST_ASSERT_EQUAL(grate.type, /obj/structure/lattice/catwalk/indoor/grate/slate, "The landing tile is not a slate grate.")
		else
			TEST_ASSERT_EQUAL(grate.type, /obj/structure/lattice/catwalk/indoor/grate, "The surrounding tiles are not standard grates.")
	var/list/platform_parts = pad.platform_tiles.Copy() + pad.platform_railings + pad.platform_border
	var/obj/structure/railing/supply_platform/north_railing
	for(var/obj/structure/railing/supply_platform/railing in pad.platform_railings)
		if(railing.dir == NORTH && get_turf(railing) == get_step(landing_turf, NORTHEAST))
			north_railing = railing
			break
	TEST_ASSERT_NOTNULL(north_railing, "The top-right north-facing railing is missing.")
	for(var/overlay_entry in north_railing.atom_overlay_cache)
		var/image/rail_overlay = overlay_entry
		TEST_ASSERT(rail_overlay.icon_state != "corneroverlay0", "The north-facing rail retained a stale corner overlay from its initial direction.")
	var/overlay_count = length(north_railing.atom_overlay_cache)
	north_railing.update_icon()
	north_railing.update_icon()
	TEST_ASSERT_EQUAL(length(north_railing.atom_overlay_cache), overlay_count, "Refreshing the railing accumulated old overlays.")

	var/obj/structure/machinery/supply_console/computer = new(computer_turf)
	var/obj/structure/machinery/rotating_alarm/landing_alarm = computer.landing_alarm
	TEST_ASSERT_NOTNULL(landing_alarm, "The computer did not provide its landing beacon.")
	TEST_ASSERT_EQUAL(landing_alarm.loc, computer, "The beacon is not mounted on the computer.")
	TEST_ASSERT_EQUAL(computer.linked_pad, pad, "A computer in the matching corner did not automatically link to its pad.")
	TEST_ASSERT_EQUAL(pad.linked_console, computer, "The pad did not retain its separate linked computer.")
	var/list/control_data = computer.ui_data(null)
	TEST_ASSERT(control_data["pad_linked"], "The computer's UI did not report its linked pad.")
	TEST_ASSERT_EQUAL(control_data["endpoint_type"], "platform", "The computer did not obtain its controls from the linked pad.")

	var/obj/structure/machinery/supply_console/other_computer = new(locate(7, 7, test_z))
	TEST_ASSERT(!other_computer.link_to_pad(pad), "A second computer took over an assigned pad.")
	qdel(other_computer)
	TEST_ASSERT(!QDELETED(landing_alarm.spin_effect), "Deleting another computer deleted this beacon's light effect.")
	qdel(computer)
	TEST_ASSERT(QDELETED(landing_alarm), "Deleting the computer left its landing beacon behind.")
	TEST_ASSERT(!QDELETED(pad), "Deleting the computer also deleted its landing pad.")
	TEST_ASSERT_NULL(pad.linked_console, "Deleting the computer left a stale link on the pad.")
	for(var/atom/part in platform_parts)
		TEST_ASSERT(!QDELETED(part), "Deleting the computer deleted part of the pad's grating or railings.")

	computer = new(computer_turf)
	TEST_ASSERT_EQUAL(computer.linked_pad, pad, "A replacement computer could not link to the surviving pad.")
	qdel(pad)
	TEST_ASSERT(!QDELETED(computer), "Deleting the landing pad also deleted its computer.")
	TEST_ASSERT_NULL(computer.linked_pad, "Deleting the pad left a stale link on its computer.")
	for(var/atom/part in platform_parts)
		TEST_ASSERT(QDELETED(part), "Deleting the pad left its grating or railings behind.")
	control_data = computer.ui_data(null)
	TEST_ASSERT(!control_data["pad_linked"], "The surviving computer did not return to pad selection.")

	// The reverse spawn order must also work for mapped or separately spawned components.
	pad = new(landing_turf)
	TEST_ASSERT_EQUAL(computer.linked_pad, pad, "A pad placed after its computer did not link automatically.")
	computer.forceMove(locate(12, 12, test_z))
	TEST_ASSERT(!computer.has_linked_pad(), "A computer retained control after moving away from the pad.")
	TEST_ASSERT_NULL(pad.linked_console, "An out-of-range computer kept the pad reserved.")
	qdel(computer)
	qdel(pad)
	var/obj/structure/lattice/catwalk/indoor/grate/slate/mapped_grate = new(landing_turf)
	pad = new(landing_turf)
	TEST_ASSERT_EQUAL(length(pad.platform_tiles), 8, "The pad duplicated or took ownership of an existing landing grate.")
	var/obj/structure/lattice/catwalk/indoor/grate/removed_grate = pad.platform_tiles[1]
	removed_grate.anchored = FALSE
	removed_grate.forceMove(locate(14, 14, test_z))
	qdel(pad)
	TEST_ASSERT(!QDELETED(mapped_grate), "Removing the pad deleted its pre-existing mapped grate.")
	TEST_ASSERT(!QDELETED(removed_grate), "Removing the pad deleted a grate that had been salvaged and moved away.")
	qdel(mapped_grate)
	qdel(removed_grate)
	TEST_PASS("Pads and computers link in either spawn order, reject competing controllers, and survive each other's deletion.")
	return TRUE

/datum/unit_test/supply_pad_deployment_kits
	name = "CARGO: Both supply pad packs deploy the selected pad and its separate computer"
	groups = list("map", "overmap")

/datum/unit_test/supply_pad_deployment_kits/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the supply pack test.")
	var/turf/user_turf = locate(10, 10, test_z)
	TEST_ASSERT_NOTNULL(user_turf, "Could not locate a turf for the supply pack test.")
	for(var/kit_type in list(/obj/item/supply_platform_kit, /obj/item/supply_platform_kit/receiver))
		var/obj/item/supply_platform_kit/kit = new kit_type
		for(var/deployment_direction in list(NORTH, SOUTH, EAST, WEST))
			var/turf/pad_turf = get_step(user_turf, deployment_direction)
			var/turf/computer_turf = kit.get_deployment_console_turf(pad_turf, deployment_direction)
			var/list/footprint = kit.get_deployment_turfs(pad_turf)
			TEST_ASSERT_EQUAL(length(footprint), 25, "The placement preview does not cover the full pad and border.")
			TEST_ASSERT(computer_turf in footprint, "The computer's position falls outside the deployment footprint.")
			var/turf/border_turf = get_step(get_step(pad_turf, NORTH), NORTH)
			var/obj/structure/closet/crate/obstruction = new(border_turf)
			TEST_ASSERT_EQUAL(kit.get_deployment_obstruction(border_turf, null), obstruction, "The preview did not detect an obstruction on the outer border.")
			var/can_deploy_obstructed = kit.can_deploy_at(pad_turf, null, deployment_direction)
			qdel(obstruction)
			TEST_ASSERT(!can_deploy_obstructed, "A pack accepted an obstructed deployment footprint.")
			var/obj/structure/lattice/catwalk/indoor/grate/existing_grate = new(pad_turf)
			TEST_ASSERT(!kit.can_deploy_at(pad_turf, null, deployment_direction), "A pack accepted existing grating inside its landing platform.")
			qdel(existing_grate)
			TEST_ASSERT(kit.can_deploy_at(pad_turf, null, deployment_direction), "A clear deployment footprint was rejected.")

			var/obj/structure/machinery/supply_endpoint/pad = kit.deploy_pad(pad_turf, deployment_direction)
			TEST_ASSERT(istype(pad, kit.pad_type), "The pack deployed the wrong type of supply pad.")
			TEST_ASSERT_EQUAL(pad.get_docking_turf(), pad_turf, "The deployed landing tile differs from the preview.")
			TEST_ASSERT_EQUAL(get_dir(user_turf, pad), deployment_direction, "The pad was placed to the side instead of in front of the user.")
			TEST_ASSERT_NOTNULL(pad.linked_console, "The deployment pack did not provide a linked computer.")
			TEST_ASSERT_EQUAL(get_turf(pad.linked_console), computer_turf, "The deployed computer differs from its preview position.")
			TEST_ASSERT_EQUAL(pad.linked_console.linked_pad, pad, "The deployed computer did not link back to the pad.")
			qdel(pad.linked_console)
			qdel(pad)
		qdel(kit)
	TEST_PASS("Both packs deploy the correct pad and linked computer in every orientation, using the same footprint as their preview.")
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/transfer_test
	requires_external_power = FALSE

/obj/structure/machinery/supply_endpoint/receiver/horizon/transfer_test/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/transfer_test/warn_pod_arrival(obj/structure/supply_pod/pod)
	return

/datum/unit_test/supply_horizon_receiver
	name = "CARGO: Horizon receiver supports two independent pods through one nearby computer"
	groups = list("map", "overmap")

/datum/unit_test/supply_horizon_receiver/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the Horizon receiver test.")
	var/obj/structure/machinery/supply_endpoint/receiver/horizon/transfer_test/receiver = new(locate(8, 8, test_z))
	TEST_ASSERT_NULL(receiver.second_bay, "The mapped Horizon receiver spawned its second landing pad automatically.")
	var/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/second_bay = new(locate(8, 10, test_z))
	TEST_ASSERT_EQUAL(receiver.second_bay, second_bay, "The separately mapped second landing pad did not link to Bay 1.")
	TEST_ASSERT_EQUAL(second_bay.assembly, receiver, "Bay 2 did not retain its shared receiver.")
	TEST_ASSERT_EQUAL(length(receiver.platform_tiles), 0, "The mapped receiver spawned extra grating.")
	TEST_ASSERT_EQUAL(length(receiver.platform_border), 0, "The assembly still has curbs or stairs.")
	TEST_ASSERT_EQUAL(length(receiver.platform_railings), 0, "The mapped receiver spawned extra railings.")
	TEST_ASSERT_EQUAL(length(second_bay.platform_tiles), 0, "The second bay created a duplicate platform.")
	var/obj/structure/lattice/catwalk/indoor/grate/mapped_tile = new(locate(9, 8, test_z))
	var/obj/structure/railing/supply_platform/mapped_railing = new(locate(9, 7, test_z))
	var/list/platform_parts = list(mapped_tile, mapped_railing)

	// This computer is six tiles from both landing centres, but five from the grating.
	var/obj/structure/machinery/supply_console/computer = new(locate(2, 10, test_z))
	TEST_ASSERT_EQUAL(computer.linked_pad, receiver, "A Horizon computer within linking range did not connect automatically.")
	TEST_ASSERT(computer.controls_pad(second_bay), "Automatic console linking did not give control of Bay 2.")
	computer.unlink_pad()
	var/list/data = computer.ui_data(null)
	var/found_receiver = FALSE
	for(var/list/pad_data in data["pads"])
		if(pad_data["ref"] == REF(receiver))
			found_receiver = TRUE
	TEST_ASSERT(found_receiver, "A Horizon receiver within five tiles of its grating was not offered for linking.")
	TEST_ASSERT(computer.link_to_pad(second_bay), "The computer could not link through the second bay.")
	TEST_ASSERT_EQUAL(computer.linked_pad, receiver, "Linking through the second bay did not select the shared assembly.")
	TEST_ASSERT(computer.controls_pad(receiver) && computer.controls_pad(second_bay), "The computer does not control both bays.")
	data = computer.ui_data(null)
	TEST_ASSERT_EQUAL(length(data["bays"]), 2, "The computer did not expose both bays to the selector.")
	TEST_ASSERT_EQUAL(receiver.get_control_target(list("bay" = 2)), second_bay, "Selecting Bay 2 routes commands to the wrong endpoint.")
	TEST_ASSERT_NULL(receiver.get_control_target(list("bay" = 3)), "An invalid bay selection was accepted.")
	TEST_ASSERT_EQUAL(second_bay.get_metal_storage(), receiver, "Bay 2 does not use the shared steel reserve.")
	TEST_ASSERT_EQUAL(receiver.get_metal_capacity(), 2 * receiver.pod_metal_cost, "The steel reserve cannot hold two pods' construction cost.")
	computer.forceMove(locate(1, 10, test_z))
	TEST_ASSERT(!computer.has_linked_pad(), "A computer more than five tiles from the platform retained control.")
	TEST_ASSERT_NULL(second_bay.linked_console, "Moving the computer out of range left Bay 2 reserved.")
	computer.forceMove(locate(2, 10, test_z))
	TEST_ASSERT(computer.link_to_pad(receiver), "The computer could not reconnect after returning within range.")

	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/first_platform = new(locate(18, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/second_platform = new(locate(24, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/third_platform = new(locate(30, 8, test_z))
	var/list/available = first_platform.get_control_data(null)
	var/receiver_choices = 0
	for(var/list/choice in available["receivers"])
		TEST_ASSERT(choice["ref"] != REF(second_bay), "The platform advertised a specific Horizon bay.")
		if(choice["ref"] == REF(receiver))
			receiver_choices++
	TEST_ASSERT_EQUAL(receiver_choices, 1, "The platform did not offer exactly one shared Horizon receiver.")
	TEST_ASSERT(receiver.connect_endpoint(first_platform, null), "Bay 1 could not establish its connection.")
	TEST_ASSERT(second_bay.connect_endpoint(second_platform, null), "Bay 2 could not establish an independent connection.")
	TEST_ASSERT_EQUAL(first_platform.linked_horizon, receiver, "The first platform did not connect to the shared controller.")
	TEST_ASSERT_EQUAL(second_platform.linked_horizon, receiver, "The second platform did not connect to the shared controller.")
	TEST_ASSERT_NULL(first_platform.linked_endpoint, "Connecting a platform permanently assigned it to a bay.")
	TEST_ASSERT(!receiver.connect_platform(third_platform, null), "The shared computer accepted more than two platforms.")
	var/obj/structure/supply_pod/first_pod = new(get_turf(receiver))
	var/obj/structure/supply_pod/second_pod = new /obj/structure/supply_pod/personnel(get_turf(second_bay))
	receiver.active_pod = first_pod
	first_pod.owning_receiver = receiver
	first_pod.current_endpoint = receiver
	second_bay.active_pod = second_pod
	second_pod.owning_receiver = second_bay
	second_pod.current_endpoint = second_bay
	TEST_ASSERT(computer.refuel_pod(receiver, null), "The shared computer could not refuel Bay 1's pod.")
	TEST_ASSERT(computer.refuel_pod(second_bay, null), "The shared computer could not refuel Bay 2's pod.")
	TEST_ASSERT(!computer.delayed_launch, "Delayed launch was enabled by default.")
	computer.delayed_launch = TRUE
	TEST_ASSERT(computer.schedule_launch(receiver, "send", list("ref" = REF(first_platform)), null), "The shared controller could not schedule a launch.")
	TEST_ASSERT_EQUAL(first_pod.get_remaining_launch_delay(), 10, "The scheduled launch does not wait ten seconds.")
	TEST_ASSERT_NULL(first_pod.overmap_marker, "A delayed launch appeared on the overmap before departure.")
	TEST_ASSERT(computer.landing_alarm.on, "The shared beacon did not start for a scheduled departure.")
	TEST_ASSERT(!receiver.launch_to_platform(second_bay, first_platform, null), "A countdown did not reserve its selected destination.")
	TEST_ASSERT(computer.schedule_launch(second_bay, "send", list("ref" = REF(second_platform)), null), "The other bay could not schedule its own departure.")
	TEST_ASSERT(first_pod.cancel_scheduled_launch(), "The shared controller's countdown could not be cancelled.")
	TEST_ASSERT(computer.landing_alarm.on, "Cancelling one bay stopped the other bay's departure warning.")
	TEST_ASSERT(second_pod.cancel_scheduled_launch(), "The other bay's countdown could not be cancelled.")
	TEST_ASSERT(!computer.landing_alarm.on, "The shared beacon stayed on after both departures were cancelled.")
	TEST_ASSERT_NULL(first_platform.linked_endpoint, "Cancelling a countdown did not free its destination.")
	TEST_ASSERT_EQUAL(first_platform.linked_horizon, receiver, "Cancelling a countdown disconnected its platform.")
	TEST_ASSERT(computer.schedule_launch(receiver, "send", list("ref" = REF(first_platform)), null), "A cancelled launch could not be scheduled again.")
	first_pod.scheduled_launch_time = -1
	TEST_ASSERT(first_pod.complete_scheduled_launch(), "The shared controller could not launch after its countdown.")
	TEST_ASSERT(!computer.landing_alarm.on, "The shared departure warning did not stop at takeoff.")
	computer.delayed_launch = FALSE
	TEST_ASSERT(receiver.launch_to_platform(second_bay, second_platform, null), "Bay 1's flight blocked Bay 2's launch.")
	TEST_ASSERT(receiver.busy && second_bay.busy, "Both flights did not reserve their respective bays.")
	data = computer.ui_data(null)
	var/list/bays = data["bays"]
	var/list/first_data = bays[1]
	var/list/second_data = bays[2]
	TEST_ASSERT_EQUAL(first_data["linked_id"], first_platform.network_id, "Bay 1 displays the wrong connection.")
	TEST_ASSERT_EQUAL(second_data["linked_id"], second_platform.network_id, "Bay 2 displays the wrong connection.")
	TEST_ASSERT(second_data["pod_personnel"], "Bay 2 displays the other bay's pod type.")
	first_pod.finish_transit(first_platform)
	first_pod.finish_landing()
	TEST_ASSERT(!receiver.busy && second_bay.busy, "Landing at Bay 1's destination released Bay 2's busy state.")
	second_pod.finish_transit(second_platform)
	second_pod.finish_landing()
	var/obj/structure/machinery/supply_console/platform_computer = new(first_platform.get_console_turf())
	TEST_ASSERT(platform_computer.schedule_launch(first_platform, "send", list(), null), "A planetside platform could not schedule a return.")
	TEST_ASSERT(first_pod.cancel_scheduled_launch(), "A queued return could not be cancelled.")
	TEST_ASSERT(receiver.has_valid_connection(first_platform), "Cancelling a return stranded its away-site pod.")
	TEST_ASSERT(receiver.launch_pod(first_platform, receiver, null), "The first pod could not return to Bay 1.")
	TEST_ASSERT(second_bay.launch_pod(second_platform, second_bay, null), "The second pod could not return to Bay 2.")
	first_pod.finish_transit(receiver)
	second_pod.finish_transit(second_bay)
	TEST_ASSERT(computer.landing_alarm.on, "The shared beacon did not warn of the incoming pods.")
	first_pod.finish_landing()
	TEST_ASSERT(computer.landing_alarm.on, "The shared beacon stopped while Bay 2 was still landing.")
	second_pod.finish_landing()
	TEST_ASSERT(!computer.landing_alarm.on, "The shared beacon remained on after both pods landed.")
	TEST_ASSERT_EQUAL(first_pod.current_endpoint, receiver, "The first pod landed in the wrong bay.")
	TEST_ASSERT_EQUAL(second_pod.current_endpoint, second_bay, "The second pod landed in the wrong bay.")
	TEST_ASSERT_NULL(receiver.linked_endpoint, "Returning home did not release Bay 1's temporary route.")
	TEST_ASSERT_NULL(first_platform.linked_endpoint, "Returning home left its platform assigned to a bay.")
	TEST_ASSERT_EQUAL(length(receiver.connected_platforms), 2, "Completing a trip removed a persistent platform connection.")
	TEST_ASSERT(computer.refuel_pod(receiver, null) && computer.refuel_pod(second_bay, null), "The pods could not refuel for cross-bay deliveries.")
	TEST_ASSERT(receiver.launch_to_platform(receiver, second_platform, null), "Bay 1 could not send to the other platform.")
	TEST_ASSERT(!receiver.launch_to_platform(second_bay, second_platform, null), "Both pods reserved the same destination.")
	TEST_ASSERT_NULL(second_bay.linked_endpoint, "A refused destination left the other bay reserved.")
	TEST_ASSERT(receiver.launch_to_platform(second_bay, first_platform, null), "Bay 2 could not send to the other platform.")
	TEST_ASSERT(!receiver.disconnect_platform(second_platform, null), "A platform was disconnected with a pod still in flight.")
	first_pod.finish_transit(second_platform)
	first_pod.finish_landing()
	second_pod.finish_transit(first_platform)
	second_pod.finish_landing()
	TEST_ASSERT(receiver.launch_pod(second_platform, receiver, null), "The cross-bay delivery could not return to Bay 1.")
	TEST_ASSERT(second_bay.launch_pod(first_platform, second_bay, null), "The cross-bay delivery could not return to Bay 2.")
	first_pod.finish_transit(receiver)
	first_pod.finish_landing()
	second_pod.finish_transit(second_bay)
	second_pod.finish_landing()
	TEST_ASSERT(receiver.disconnect_platform(first_platform, null), "An idle platform could not be disconnected from the shared controller.")
	TEST_ASSERT(receiver.connect_platform(first_platform, null), "A disconnected platform could not reconnect.")
	first_pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(receiver.launch_to_platform(receiver, first_platform, null), "The recovery test delivery could not depart.")
	qdel(first_platform)
	TEST_ASSERT_EQUAL(first_pod.pod_state, SUPPLY_POD_RECOVERY_PENDING, "Deleting a connected platform did not recover its pod.")
	TEST_ASSERT_EQUAL(length(receiver.connected_platforms), 1, "Deleting a platform did not free its connection slot.")
	TEST_ASSERT_EQUAL(second_platform.linked_horizon, receiver, "Deleting one platform disconnected the other platform.")
	first_pod.arrival_time = world.time
	first_pod.process(1)
	first_pod.arrival_time = world.time
	first_pod.process(1)
	TEST_ASSERT_EQUAL(first_pod.current_endpoint, receiver, "The deleted platform's pod did not return home.")
	first_platform = new(locate(18, 8, test_z))
	TEST_ASSERT(receiver.connect_platform(first_platform, null), "A replacement platform could not use the freed connection slot.")

	qdel(second_bay)
	TEST_ASSERT(computer.controls_pad(receiver), "Deleting Bay 2 detached the computer from Bay 1.")
	TEST_ASSERT_EQUAL(first_platform.linked_horizon, receiver, "Deleting Bay 2 broke the shared controller's connection.")
	TEST_ASSERT_NULL(second_platform.linked_endpoint, "Deleting Bay 2 left a stale remote connection.")
	second_bay = new(locate(8, 10, test_z))
	TEST_ASSERT_EQUAL(receiver.second_bay, second_bay, "A replacement mapped landing pad could not join the surviving receiver.")
	TEST_ASSERT(computer.controls_pad(second_bay), "The existing computer did not gain control of the replacement landing pad.")
	qdel(receiver)
	TEST_ASSERT_NULL(first_platform.linked_horizon, "Deleting the shared controller left the first platform connected.")
	TEST_ASSERT_NULL(second_platform.linked_horizon, "Deleting the shared controller left the second platform connected.")
	TEST_ASSERT(!QDELETED(second_bay), "Deleting Bay 1 deleted the separately mapped second landing pad.")
	TEST_ASSERT_NULL(second_bay.assembly, "Deleting Bay 1 left a stale assembly reference on Bay 2.")
	TEST_ASSERT(!QDELETED(computer), "Deleting the receiver deleted its separate computer.")
	TEST_ASSERT_NULL(computer.linked_pad, "Deleting the receiver left the computer linked to it.")
	for(var/atom/part in platform_parts)
		TEST_ASSERT(!QDELETED(part), "Deleting the Horizon receiver deleted a separately mapped platform component.")
		qdel(part)
	// The pads must also pair when Bay 2 exists before Bay 1, as during map loading.
	receiver = new(locate(8, 8, test_z))
	TEST_ASSERT_EQUAL(receiver.second_bay, second_bay, "Bay 1 did not find an existing mapped Bay 2.")
	qdel(receiver)
	qdel(second_bay)
	qdel(computer)
	qdel(first_platform)
	qdel(second_platform)
	qdel(third_platform)
	qdel(platform_computer)
	TEST_PASS("The two bays transfer independently, share a five-tile computer link and arrival beacon, and clean up their connections.")
	return TRUE

/datum/unit_test/supply_horizon_console_autolink
	name = "CARGO: Mapped Horizon pod controls link in any initialization order"
	groups = list("map", "overmap")

/datum/unit_test/supply_horizon_console_autolink/start_test()
	var/list/orders = list(
		list("console", "hub", "bay"),
		list("console", "bay", "hub"),
		list("hub", "console", "bay"),
		list("hub", "bay", "console"),
		list("bay", "console", "hub"),
		list("bay", "hub", "console")
	)
	for(var/list/order in orders)
		var/test_z = get_supply_test_z()
		var/obj/structure/machinery/supply_endpoint/receiver/horizon/transfer_test/receiver
		var/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/bay
		var/obj/structure/machinery/supply_console/computer
		// Six tiles from Bay 2's grating: this console must never acquire either bay.
		var/obj/structure/machinery/supply_console/out_of_range = new(locate(8, 17, test_z))
		for(var/part in order)
			switch(part)
				if("hub")
					receiver = new(locate(8, 8, test_z))
				if("bay")
					bay = new(locate(8, 10, test_z))
				if("console")
					// Only Bay 2's grating is within five turfs; neither diagonal check can find this.
					computer = new(locate(8, 16, test_z))
		TEST_ASSERT_EQUAL(computer.linked_pad, receiver, "The console did not find its Horizon hub in initialization order [jointext(order, ", ")].")
		TEST_ASSERT(computer.controls_pad(receiver) && computer.controls_pad(bay), "Automatic setup did not give the console both bays.")
		TEST_ASSERT_NULL(out_of_range.linked_pad, "Automatic setup connected a console outside manual linking range.")
		var/obj/structure/machinery/supply_console/other_computer = new(locate(9, 15, test_z))
		TEST_ASSERT_NULL(other_computer.linked_pad, "Another console stole an already controlled Horizon hub.")
		TEST_ASSERT_EQUAL(bay.linked_console, computer, "Another console replaced Bay 2's controls.")
		var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(24, 8, test_z))
		var/list/data = platform.get_control_data(null)
		var/available = FALSE
		for(var/list/choice in data["receivers"])
			if(choice["ref"] == REF(receiver))
				available = TRUE
		TEST_ASSERT(available, "Miners could not select the automatically linked Horizon hub.")
		qdel(other_computer)
		qdel(out_of_range)
		qdel(computer)
		qdel(platform)
		qdel(bay)
		qdel(receiver)
	TEST_PASS("Horizon controls auto-link both bays within five turfs, respect existing ownership, and advertise the hub to miners.")
	return TRUE

// Keep transfer tests independent of map power, sector positions, and radio announcements.
/obj/structure/machinery/supply_endpoint/receiver/transfer_test
	requires_external_power = FALSE
	var/arrival_warnings = 0
	var/test_in_range = TRUE

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	return test_in_range

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/warn_pod_arrival(obj/structure/supply_pod/pod)
	arrival_warnings++

/obj/structure/machinery/supply_endpoint/platform/transfer_test
	var/arrival_warnings = 0

/obj/structure/machinery/supply_endpoint/platform/transfer_test/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	return TRUE

/obj/structure/machinery/supply_endpoint/platform/transfer_test/warn_pod_arrival(obj/structure/supply_pod/pod)
	arrival_warnings++

/datum/unit_test/supply_pod_countdown
	name = "CARGO: Pod countdowns do not add a second from fractional world times"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_countdown/start_test()
	var/test_z = get_supply_test_z()
	var/obj/structure/supply_pod/pod = new(locate(8, 8, test_z))
	for(var/current_time in list(0, 0.1, 1.3, 14.02, 28.04, 123.7, 1000.1, 16384.1, 65536.3))
		for(var/duration in list(SUPPLY_POD_RECOVERY_DELAY, SUPPLY_POD_LAUNCH_DELAY, SUPPLY_POD_TRAVEL_TIME))
			var/deadline = current_time + duration
			TEST_ASSERT_EQUAL(pod.get_countdown_seconds(deadline, current_time), duration / (1 SECOND), "Floating-point time added a spurious countdown second.")
			deadline += 0.1 SECONDS
			TEST_ASSERT_EQUAL(pod.get_countdown_seconds(deadline, current_time), duration / (1 SECOND) + 1, "A genuine partial second was not rounded up.")
	TEST_ASSERT_EQUAL(pod.get_countdown_seconds(100, 100), 0, "An elapsed countdown remained positive.")
	TEST_ASSERT_EQUAL(pod.get_countdown_seconds(99, 100), 0, "An expired countdown remained positive.")
	TEST_ASSERT_EQUAL(pod.get_countdown_seconds(100 + 0.001 SECONDS, 100), 1, "An active countdown displayed zero before its deadline.")
	pod.scheduled_launch_time = world.time + SUPPLY_POD_LAUNCH_DELAY
	TEST_ASSERT_EQUAL(pod.get_remaining_launch_delay(), SUPPLY_POD_LAUNCH_DELAY / (1 SECOND), "The launch countdown did not use normalized display rounding.")
	pod.arrival_time = world.time + SUPPLY_POD_RECOVERY_DELAY
	TEST_ASSERT_EQUAL(pod.get_remaining_travel_time(), SUPPLY_POD_RECOVERY_DELAY / (1 SECOND), "The recovery countdown did not use normalized display rounding.")
	qdel(pod)
	TEST_PASS("Launch, flight, and recovery countdowns handle fractional timestamps without hiding genuine partial seconds or finishing early.")
	return TRUE

/datum/unit_test/supply_pod_delayed_launch
	name = "CARGO: Optional ten-second launch delays preserve boarding, reservations, and cancellation"
	groups = list("map", "overmap")
	var/pod_type = /obj/structure/supply_pod

/datum/unit_test/supply_pod_delayed_launch/personnel
	name = "CARGO: Personnel can board during the optional launch countdown"
	pod_type = /obj/structure/supply_pod/personnel

/datum/unit_test/supply_pod_delayed_launch/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the delayed launch test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 14, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(18, 14, test_z))
	var/obj/structure/machinery/supply_console/computer = new(receiver.get_console_turf())
	var/obj/structure/machinery/supply_console/return_computer = new(platform.get_console_turf())
	TEST_ASSERT(!computer.delayed_launch, "The launch delay did not start disabled.")
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/pod = new pod_type(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(computer.schedule_launch(receiver, "send", list(), null), "The computer could not schedule a transfer.")
	TEST_ASSERT(computer.landing_alarm.on, "Scheduling a launch did not start the origin's rotating alarm.")
	TEST_ASSERT(!return_computer.landing_alarm.on, "The destination sounded its arrival alarm before the pod departed.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "Scheduling a launch moved the pod before the delay elapsed.")
	TEST_ASSERT_EQUAL(pod.fuel, SUPPLY_POD_FUEL_CAPACITY, "Scheduling a launch consumed fuel early.")
	TEST_ASSERT(receiver.busy && platform.busy, "The countdown did not reserve both pads.")
	TEST_ASSERT(!pod.complete_scheduled_launch(), "The pod departed before its ten-second deadline.")
	var/mob/living/carbon/human/passenger
	if(istype(pod, /obj/structure/supply_pod/personnel))
		var/obj/structure/supply_pod/personnel/personnel = pod
		passenger = new(get_step(receiver, SOUTH))
		TEST_ASSERT(personnel.board_person(passenger, passenger), "A passenger could not board during the countdown.")
	pod.scheduled_launch_time = -1
	TEST_ASSERT(pod.complete_scheduled_launch(), "The countdown did not launch its pod after the deadline.")
	TEST_ASSERT(!computer.landing_alarm.on, "The departure alarm did not stop after takeoff.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_LAUNCHING, "The delayed launch did not enter the normal launch animation.")
	TEST_ASSERT_EQUAL(pod.fuel, SUPPLY_POD_FUEL_PER_FLIGHT, "The delayed launch consumed the wrong fuel quantity.")
	pod.finish_transit(platform)
	pod.finish_landing()
	TEST_ASSERT(return_computer.schedule_launch(platform, "send", list(), null), "The return countdown could not start.")
	TEST_ASSERT(return_computer.landing_alarm.on, "The return countdown did not start its origin alarm.")
	TEST_ASSERT(pod.cancel_scheduled_launch(), "The return countdown could not be cancelled.")
	TEST_ASSERT(!return_computer.landing_alarm.on, "Cancelling the return countdown left its alarm running.")
	TEST_ASSERT(!receiver.busy && !platform.busy, "Cancelling the countdown left a pad busy.")
	TEST_ASSERT(platform.has_valid_connection(receiver), "Cancelling a return disconnected its pod.")
	TEST_ASSERT(return_computer.schedule_launch(platform, "send", list(), null), "The return could not be scheduled again.")
	pod.scheduled_launch_time = -1
	TEST_ASSERT(pod.complete_scheduled_launch(), "The delayed return did not launch.")
	pod.finish_transit(receiver)
	pod.finish_landing()
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(computer.schedule_launch(receiver, "send", list(), null), "The late-validation countdown could not start.")
	// Simulate fuel being lost after the countdown was armed.
	pod.fuel = 0
	pod.scheduled_launch_time = -1
	TEST_ASSERT(!pod.complete_scheduled_launch(), "The delayed launch did not recheck its fuel at departure.")
	TEST_ASSERT(!computer.landing_alarm.on, "A refused delayed launch left its departure alarm running.")
	TEST_ASSERT(!receiver.busy && !platform.busy && !pod.scheduled_launch_timer, "A refused delayed launch left reservations or its timer behind.")
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(computer.schedule_launch(receiver, "send", list(), null), "The computer deletion countdown could not start.")
	qdel(computer)
	TEST_ASSERT(!pod.scheduled_launch_timer && !receiver.busy && !platform.busy, "Deleting the controlling computer left its launch armed.")
	computer = new(receiver.get_console_turf())
	TEST_ASSERT(computer.schedule_launch(receiver, "send", list(), null), "The platform deletion countdown could not start.")
	qdel(platform)
	TEST_ASSERT(!pod.scheduled_launch_timer && !receiver.busy, "Deleting the destination left its delayed launch armed.")
	TEST_ASSERT(!computer.landing_alarm.on, "Deleting the destination left the departure alarm running.")
	TEST_ASSERT_EQUAL(pod.current_endpoint, receiver, "A cancelled countdown moved the pod away from its origin.")
	qdel(pod)
	if(passenger)
		qdel(passenger)
	qdel(computer)
	qdel(return_computer)
	qdel(receiver)
	TEST_PASS("Launch delays wait ten seconds, allow boarding, preserve return routes, recheck fuel, and clean up on cancellation/deletion.")
	return TRUE

/datum/unit_test/supply_pod_fuel
	name = "CARGO: Computers refuel pods from replaceable hydrogen tanks and preserve return fuel"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_fuel/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the supply fuel test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 14, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(18, 14, test_z))
	var/turf/computer_turf = receiver.get_console_turf()
	var/obj/structure/machinery/supply_console/computer = new(computer_turf)
	var/mob/living/carbon/human/user = new(get_step(computer, SOUTH))
	TEST_ASSERT(computer.controls_pad(receiver), "The fuel computer did not link to the receiver.")
	TEST_ASSERT(istype(computer.fuel_tank, /obj/item/tank/hydrogen), "A newly spawned computer has no hydrogen tank.")
	TEST_ASSERT(computer.get_available_fuel() >= SUPPLY_POD_FUEL_CAPACITY, "The supplied tank cannot fuel a round trip.")
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The fuel test endpoints could not connect.")
	for(var/pod_type in list(/obj/structure/supply_pod, /obj/structure/supply_pod/personnel))
		var/obj/structure/supply_pod/pod = new pod_type(get_turf(receiver))
		receiver.active_pod = pod
		pod.owning_receiver = receiver
		pod.current_endpoint = receiver
		TEST_ASSERT_EQUAL(pod.fuel, 0, "A new pod created free fuel.")
		TEST_ASSERT(!pod.begin_transit(receiver, platform), "An empty pod bypassed the fuel requirement.")
		TEST_ASSERT(!receiver.busy && !platform.busy, "A refused launch reserved the pads.")
		var/obj/item/tank/tank = computer.fuel_tank
		if(computer.get_available_fuel() < SUPPLY_POD_FUEL_CAPACITY)
			tank.air_contents.adjust_gas(GAS_HYDROGEN, SUPPLY_POD_FUEL_CAPACITY)
		tank.air_contents.adjust_gas(GAS_OXYGEN, 0.5)
		var/hydrogen_before = computer.get_available_fuel()
		var/oxygen_before = tank.air_contents.get_gas(GAS_OXYGEN)
		TEST_ASSERT(computer.refuel_pod(receiver, null), "The computer could not refuel a docked pod.")
		TEST_ASSERT_EQUAL(pod.fuel, SUPPLY_POD_FUEL_CAPACITY, "Refueling did not fill the pod's reserve.")
		TEST_ASSERT(abs(computer.get_available_fuel() - (hydrogen_before - pod.fuel)) < 0.001, "Refueling did not conserve hydrogen between tank and pod.")
		TEST_ASSERT_EQUAL(tank.air_contents.get_gas(GAS_OXYGEN), oxygen_before, "Refueling consumed a non-fuel gas.")
		var/fuel_after_refill = computer.get_available_fuel()
		TEST_ASSERT(!computer.refuel_pod(receiver, null), "A full pod could be refueled again.")
		TEST_ASSERT_EQUAL(computer.get_available_fuel(), fuel_after_refill, "Refueling a full pod wasted tank fuel.")
		TEST_ASSERT(receiver.launch_pod(receiver, platform, null), "A fueled pod could not depart.")
		TEST_ASSERT_EQUAL(pod.fuel, SUPPLY_POD_FUEL_PER_FLIGHT, "Departure consumed the pod's return reserve.")
		TEST_ASSERT(!computer.refuel_pod(receiver, null), "A pod could be refueled in flight.")
		TEST_ASSERT(computer.eject_fuel_tank(null), "The computer could not eject its tank during flight.")
		TEST_ASSERT_EQUAL(computer.get_available_fuel(), 0, "An ejected tank continued supplying the computer.")
		pod.finish_transit(platform)
		pod.finish_landing()
		TEST_ASSERT(receiver.launch_pod(platform, receiver, null), "A pod with return fuel could not come home without a tank in the computer.")
		TEST_ASSERT_EQUAL(pod.fuel, 0, "The return flight did not consume its fuel.")
		pod.finish_transit(receiver)
		pod.finish_landing()
		TEST_ASSERT(!computer.refuel_pod(receiver, null), "The computer supplied fuel without a tank.")
		if(tank.air_contents.get_gas(GAS_HYDROGEN) <= 0)
			tank.air_contents.adjust_gas(GAS_HYDROGEN, SUPPLY_POD_FUEL_PER_FLIGHT)
		TEST_ASSERT(user.put_in_hands(tank), "The replacement tank could not be picked up.")
		TEST_ASSERT(computer.insert_fuel_tank(tank, user), "A hydrogen tank could not be reinstalled.")
		tank.air_contents.adjust_gas(GAS_HYDROGEN, 0.5 * SUPPLY_POD_FUEL_PER_FLIGHT - computer.get_available_fuel())
		TEST_ASSERT(computer.refuel_pod(receiver, null), "The computer could not transfer a partial tank.")
		TEST_ASSERT_EQUAL(pod.fuel, 0.5 * SUPPLY_POD_FUEL_PER_FLIGHT, "A partial refill created excess fuel.")
		TEST_ASSERT(!pod.has_launch_fuel(receiver, null), "Less than one flight's fuel allowed a one-way launch.")
		tank.air_contents.adjust_gas(GAS_HYDROGEN, 0.5 * SUPPLY_POD_FUEL_PER_FLIGHT)
		TEST_ASSERT(computer.refuel_pod(receiver, null), "The pod could not be topped up to one flight.")
		TEST_ASSERT(pod.has_launch_fuel(receiver, null), "One flight's fuel did not allow a one-way delivery.")
		TEST_ASSERT(!pod.begin_transit(receiver, platform), "An outbound transfer launched without reserving return fuel.")
		TEST_ASSERT_EQUAL(pod.fuel, SUPPLY_POD_FUEL_PER_FLIGHT, "A refused launch consumed fuel.")
		tank.air_contents.adjust_gas(GAS_HYDROGEN, SUPPLY_POD_FUEL_PER_FLIGHT)
		TEST_ASSERT(computer.refuel_pod(receiver, null), "The pod could not be topped up for a round trip.")
		TEST_ASSERT_EQUAL(pod.fuel, SUPPLY_POD_FUEL_CAPACITY, "The top-up overfilled the pod.")
		qdel(pod)
	var/obj/item/tank/last_tank = computer.fuel_tank
	TEST_ASSERT(computer.eject_fuel_tank(null), "The empty fuel tank could not be ejected.")
	var/obj/item/tank/oxygen/wrong_tank = new(get_turf(user))
	TEST_ASSERT(user.put_in_hands(wrong_tank), "The non-fuel tank could not be picked up.")
	TEST_ASSERT(!computer.insert_fuel_tank(wrong_tank, user), "The computer accepted a tank without hydrogen.")
	qdel(wrong_tank)
	last_tank.air_contents.adjust_gas(GAS_HYDROGEN, SUPPLY_POD_FUEL_PER_FLIGHT)
	TEST_ASSERT(user.put_in_hands(last_tank) && computer.insert_fuel_tank(last_tank, user), "The final fuel tank could not be installed.")
	qdel(computer)
	TEST_ASSERT(!QDELETED(last_tank) && last_tank.loc == computer_turf, "Deleting the computer destroyed its replaceable tank.")
	qdel(last_tank)
	qdel(user)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Both pod types conserve hydrogen, reserve return fuel, reject insufficient fuel, and keep their onboard reserve when the tank is removed.")
	return TRUE

/datum/unit_test/supply_pod_phoron_fuel
	name = "CARGO: Pods use half a mol of phoron per flight and keep fuel types separate"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_phoron_fuel/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the phoron fuel test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 14, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(18, 14, test_z))
	var/obj/structure/machinery/supply_console/computer = new(receiver.get_console_turf())
	var/mob/living/carbon/human/user = new(get_step(computer, SOUTH))
	var/obj/item/tank/hydrogen/starter_tank = computer.fuel_tank
	TEST_ASSERT(computer.eject_fuel_tank(null), "The starter hydrogen tank could not be removed.")
	qdel(starter_tank)
	var/obj/item/tank/phoron/tank = new(get_turf(user))
	TEST_ASSERT(user.put_in_hands(tank) && computer.insert_fuel_tank(tank, user), "The computer rejected a phoron tank.")
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The phoron test endpoints could not connect.")
	tank.air_contents.adjust_gas(GAS_OXYGEN, 0.5)
	for(var/pod_type in list(/obj/structure/supply_pod, /obj/structure/supply_pod/personnel))
		var/obj/structure/supply_pod/pod = new pod_type(get_turf(receiver))
		receiver.active_pod = pod
		pod.owning_receiver = receiver
		pod.current_endpoint = receiver
		tank.air_contents.adjust_gas(GAS_HYDROGEN, -computer.get_available_fuel(GAS_HYDROGEN))
		tank.air_contents.adjust_gas(GAS_PHORON, SUPPLY_POD_FUEL_CAPACITY - computer.get_available_fuel(GAS_PHORON))
		TEST_ASSERT(computer.refuel_pod(receiver, null), "A pod could not be refueled from phoron.")
		TEST_ASSERT_EQUAL(pod.phoron_fuel, SUPPLY_POD_FUEL_CAPACITY, "Phoron did not fill the pod's physical fuel reserve.")
		TEST_ASSERT_EQUAL(pod.fuel, 0, "A phoron refill created hydrogen.")
		TEST_ASSERT_EQUAL(computer.get_available_fuel(), 0, "A phoron refill did not deduct the tank's gas.")
		TEST_ASSERT_EQUAL(pod.get_remaining_flights(), 4, "Two mol of phoron did not provide four flights.")
		for(var/flight = 1, flight <= 4, flight++)
			var/obj/structure/machinery/supply_endpoint/origin = pod.current_endpoint
			var/obj/structure/machinery/supply_endpoint/destination = origin == receiver ? platform : receiver
			TEST_ASSERT(receiver.launch_pod(origin, destination, null), "A fueled phoron flight was refused.")
			TEST_ASSERT_EQUAL(pod.phoron_fuel, SUPPLY_POD_FUEL_CAPACITY - flight * SUPPLY_POD_PHORON_PER_FLIGHT, "A flight consumed the wrong quantity of phoron.")
			pod.finish_transit(destination)
			pod.finish_landing()
		TEST_ASSERT(!receiver.launch_pod(receiver, platform, null), "An exhausted phoron pod could launch again.")
		tank.air_contents.adjust_gas(GAS_PHORON, SUPPLY_POD_PHORON_PER_FLIGHT)
		TEST_ASSERT(computer.refuel_pod(receiver, null), "A half-mol phoron refill was refused.")
		TEST_ASSERT(pod.has_launch_fuel(receiver, null), "Half a mol of phoron did not permit a one-way delivery.")
		TEST_ASSERT(!pod.begin_transit(receiver, platform), "Half a mol of phoron bypassed the round-trip fuel reserve.")
		TEST_ASSERT_EQUAL(pod.phoron_fuel, SUPPLY_POD_PHORON_PER_FLIGHT, "A refused flight consumed phoron.")
		// A partially filled phoron pod must refuse hydrogen, including fractional top-ups.
		tank.air_contents.adjust_gas(GAS_HYDROGEN, 0.5)
		TEST_ASSERT(!computer.refuel_pod(receiver, null), "A phoron pod accepted a hydrogen top-up.")
		TEST_ASSERT_EQUAL(pod.fuel, 0, "An incompatible refill added hydrogen to a phoron pod.")
		TEST_ASSERT_EQUAL(computer.get_available_fuel(GAS_HYDROGEN), 0.5, "A refused refill consumed the other fuel.")
		tank.air_contents.adjust_gas(GAS_PHORON, SUPPLY_POD_PHORON_PER_FLIGHT)
		TEST_ASSERT(computer.refuel_pod(receiver, null), "A phoron pod could not be topped up with phoron.")
		TEST_ASSERT_EQUAL(pod.phoron_fuel, 1, "A matching refill did not complete the phoron return reserve.")
		TEST_ASSERT_EQUAL(pod.fuel, 0, "Refilling from a mixed tank contaminated the pod with hydrogen.")
		TEST_ASSERT(receiver.launch_pod(receiver, platform, null), "The topped-up phoron pod could not depart.")
		pod.finish_transit(platform)
		pod.finish_landing()
		TEST_ASSERT(receiver.launch_pod(platform, receiver, null), "The topped-up phoron pod could not return.")
		TEST_ASSERT_EQUAL(pod.get_fuel_amount(), 0, "The phoron round trip did not empty the reserve.")
		pod.finish_transit(receiver)
		pod.finish_landing()
		TEST_ASSERT(computer.refuel_pod(receiver, null), "An empty phoron pod could not switch to hydrogen.")
		TEST_ASSERT_EQUAL(pod.fuel, 0.5, "Switching fuel types did not load the available hydrogen.")
		TEST_ASSERT_EQUAL(pod.phoron_fuel, 0, "Switching to hydrogen left phoron in the pod.")
		tank.air_contents.adjust_gas(GAS_PHORON, SUPPLY_POD_PHORON_PER_FLIGHT)
		TEST_ASSERT(!computer.refuel_pod(receiver, null), "A hydrogen pod accepted a phoron top-up.")
		tank.air_contents.adjust_gas(GAS_HYDROGEN, SUPPLY_POD_FUEL_CAPACITY - pod.fuel)
		TEST_ASSERT(computer.refuel_pod(receiver, null), "A hydrogen pod could not be topped up with hydrogen.")
		TEST_ASSERT_EQUAL(pod.fuel, SUPPLY_POD_FUEL_CAPACITY, "A hydrogen top-up did not fill the reserve.")
		TEST_ASSERT_EQUAL(pod.phoron_fuel, 0, "A hydrogen top-up also loaded phoron from the tank.")
		TEST_ASSERT(receiver.launch_pod(receiver, platform, null), "The hydrogen pod could not depart after switching fuels.")
		pod.finish_transit(platform)
		pod.finish_landing()
		TEST_ASSERT(receiver.launch_pod(platform, receiver, null), "The hydrogen pod could not return after switching fuels.")
		pod.finish_transit(receiver)
		pod.finish_landing()
		TEST_ASSERT(computer.refuel_pod(receiver, null), "An empty hydrogen pod could not switch back to phoron.")
		TEST_ASSERT_EQUAL(pod.phoron_fuel, SUPPLY_POD_PHORON_PER_FLIGHT, "Switching back to phoron loaded the wrong quantity.")
		TEST_ASSERT_EQUAL(pod.fuel, 0, "Switching back to phoron left hydrogen in the pod.")
		tank.air_contents.adjust_gas(GAS_PHORON, SUPPLY_POD_FUEL_CAPACITY)
		tank.air_contents.adjust_gas(GAS_HYDROGEN, SUPPLY_POD_FUEL_CAPACITY)
		TEST_ASSERT(computer.refuel_pod(receiver, null), "A pod could not be refueled from a mixed tank.")
		TEST_ASSERT_EQUAL(pod.phoron_fuel, SUPPLY_POD_FUEL_CAPACITY, "Refilling from a mixed tank did not prefer phoron.")
		TEST_ASSERT_EQUAL(pod.get_fuel_amount(), SUPPLY_POD_FUEL_CAPACITY, "Mixed refueling exceeded the pod's physical capacity.")
		TEST_ASSERT_EQUAL(computer.get_available_fuel(GAS_HYDROGEN), SUPPLY_POD_FUEL_CAPACITY, "A phoron refill unnecessarily drained the tank's hydrogen.")
		TEST_ASSERT_EQUAL(tank.air_contents.get_gas(GAS_OXYGEN), 0.5, "Refueling drained a non-fuel gas.")
		var/list/data = computer.ui_data(null)
		TEST_ASSERT_EQUAL(data["pod_fuel_phoron"], SUPPLY_POD_FUEL_CAPACITY, "The computer did not report the pod's phoron.")
		TEST_ASSERT_EQUAL(data["pod_fuel_flights"], 4, "The computer did not report phoron's increased range.")
		// Reject invalid state even if fuel was inserted without the console's checks.
		pod.fuel = 0.5
		TEST_ASSERT(!pod.begin_transit(receiver, platform), "A manually mixed fuel reserve bypassed the launch checks.")
		TEST_ASSERT(!computer.refuel_pod(receiver, null), "A manually mixed fuel reserve could still be topped up.")
		qdel(pod)
	qdel(computer)
	qdel(tank)
	qdel(user)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Both pod types consume half-mol phoron, reject incompatible top-ups, switch fuels only when empty, and preserve return reserves.")
	return TRUE

/datum/unit_test/supply_pod_transfer
	name = "CARGO: Supply pods leave the map, warn of arrival, and retain their cargo"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_transfer/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the supply transfer test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/machinery/supply_console/computer = new(platform.get_console_turf())
	TEST_ASSERT_EQUAL(computer.linked_pad, platform, "The arrival console did not link to the destination platform.")
	TEST_ASSERT_EQUAL(platform.linked_console, computer, "The destination platform retained a different arrival console.")
	TEST_ASSERT(!computer.landing_alarm.on, "The landing beacon started on without an incoming pod.")
	var/obj/structure/supply_pod/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/obj/item/cargo = new(pod)

	TEST_ASSERT(pod.begin_transit(receiver, platform), "A docked pod could not begin transit.")
	TEST_ASSERT_EQUAL(pod.loc, pod.transit_container, "The in-flight pod was not stored in its transit container.")
	TEST_ASSERT_NOTNULL(pod.transit_container, "The flight did not create a transit container.")
	TEST_ASSERT_EQUAL(get_area(pod), get_area(receiver), "The in-flight pod lost its sending platform's mapped area.")
	TEST_ASSERT(!(pod in receiver.loc.contents), "The in-flight pod still occupied the landing tile.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Departure removed the pod's cargo.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_LAUNCHING, "The departure skipped its launch phase.")
	TEST_ASSERT_NOTNULL(pod.launch_visual, "Departure did not create the takeoff visual.")
	var/obj/effect/temp_visual/supply_pod_particles/exhaust/launch_exhaust = pod.launch_visual.exhaust
	TEST_ASSERT_NOTNULL(launch_exhaust?.particles, "Takeoff did not provide thruster particles.")
	TEST_ASSERT(receiver.busy && platform.busy, "Departure did not reserve both pads.")
	TEST_ASSERT(pod in SSprocessing.processing, "Departure did not start processing the flight deadline.")
	var/list/receiver_data = receiver.get_control_data(null)
	var/list/platform_data = platform.get_control_data(null)
	TEST_ASSERT_EQUAL(receiver_data["pod_eta"], SUPPLY_POD_TRAVEL_TIME / (1 SECOND), "The receiver did not show the full trip countdown.")
	TEST_ASSERT_EQUAL(platform_data["pod_eta"], receiver_data["pod_eta"], "The destination did not show the same countdown.")
	TEST_ASSERT(platform_data["pod_exists"] && platform_data["pod_incoming"], "The destination did not report its incoming pod.")

	// Advance the callbacks without sleeping or leaving their scheduled copies behind.
	deltimer(pod.launch_timer)
	pod.finish_launch()
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_IN_TRANSIT, "The pod did not finish launching.")
	TEST_ASSERT_NULL(pod.launch_visual, "The departure visual survived the launch phase.")
	TEST_ASSERT(QDELETED(launch_exhaust), "The takeoff thrusters survived the launch visual.")
	TEST_ASSERT(!computer.landing_alarm.on, "The landing beacon started before the ten-second warning.")
	deltimer(pod.warning_timer)
	pod.arrival_time = world.time + SUPPLY_POD_WARNING_TIME
	pod.warn_arrival()
	TEST_ASSERT_EQUAL(platform.arrival_warnings, 1, "The destination did not issue an arrival warning.")
	TEST_ASSERT(computer.landing_alarm.on, "The ten-second warning did not start the console's landing beacon.")
	deltimer(pod.warning_timer)
	pod.warn_arrival()
	TEST_ASSERT_EQUAL(platform.arrival_warnings, 1, "The countdown repeated the arrival announcement.")
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_IN_TRANSIT, "The pod landed before its countdown expired.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_ARRIVING, "The pod skipped its descent phase.")
	var/obj/effect/temp_visual/supply_pod_particles/exhaust/landing_exhaust = pod.landing_exhaust
	TEST_ASSERT_NOTNULL(landing_exhaust?.particles, "The descent did not provide braking thruster particles.")
	TEST_ASSERT(receiver.busy && platform.busy, "The controls were released before touchdown.")
	TEST_ASSERT(computer.landing_alarm.on, "The landing beacon stopped before touchdown.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, platform, "The pod failed to dock at its destination.")
	TEST_ASSERT(QDELETED(landing_exhaust), "Braking thrusters remained active after touchdown.")
	TEST_ASSERT_NULL(pod.landing_exhaust, "Touchdown retained a stale braking emitter.")
	TEST_ASSERT_EQUAL(pod.loc, get_turf(platform), "The pod did not physically arrive on the destination pad.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Arrival lost the pod's cargo.")
	TEST_ASSERT(!receiver.busy && !platform.busy, "Arrival did not release both pads.")
	TEST_ASSERT(!computer.landing_alarm.on, "The console's landing beacon remained on after arrival.")
	TEST_ASSERT(!(pod in SSprocessing.processing), "The docked pod continued processing a flight deadline.")
	TEST_ASSERT_NULL(pod.warning_timer, "The warning timer was not cleared.")
	TEST_ASSERT_EQUAL(pod.get_remaining_travel_time(), 0, "The countdown continued after docking.")

	receiver.request_disconnect(null)
	platform.request_disconnect(null)
	TEST_ASSERT_EQUAL(receiver.linked_endpoint, platform, "A disconnect stranded the pod away from its receiver.")
	TEST_ASSERT_EQUAL(platform.linked_endpoint, receiver, "The planetside disconnect stranded the pod.")
	qdel(cargo)
	qdel(pod)
	qdel(computer)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Transit preserves cargo, clears the launch tile, warns once, and prevents a disconnect from stranding the pod.")
	return TRUE

/datum/unit_test/radial_spalling
	name = "PROJECTILES: Radial spall leaves cleanable fragments within its configured radius"
	groups = list("map", "overmap")
	var/scatter_radius = 2

/datum/unit_test/radial_spalling/one_turf
	name = "PROJECTILES: Radial spall supports a smaller full-circle burst"
	scatter_radius = 1

/datum/unit_test/radial_spalling/start_test()
	var/test_z = get_supply_test_z()
	var/turf/centre = locate(14, 8, test_z)
	var/obj/effect/source = new(centre)
	source.pixel_y = 32
	spawn_radial_spalling(source, 8, scatter_radius)
	var/list/projectiles = list()
	var/list/directions = list()
	for(var/turf/T in RANGE_TURFS(scatter_radius, centre))
		for(var/obj/projectile/bullet/pellet/fragment/spall/radial/fragment in T)
			if(fragment.firer == source)
				projectiles += fragment
				directions |= get_dir(centre, fragment)
	TEST_ASSERT_EQUAL(length(projectiles), 8, "The reusable spalling burst did not launch its requested number of fragments.")
	if(scatter_radius == 1)
		TEST_ASSERT_EQUAL(length(directions), 8, "A full radial burst did not fire in all eight directions.")
	for(var/obj/projectile/bullet/pellet/fragment/spall/radial/fragment as anything in projectiles)
		TEST_ASSERT(fragment.scatter_radius >= 1 && fragment.scatter_radius <= scatter_radius, "A radial fragment received a travel limit outside the requested range.")
		for(var/step in 1 to 4)
			if(QDELETED(fragment))
				break
			TEST_ASSERT(get_dist(fragment, centre) <= fragment.scatter_radius, "A radial fragment escaped its individual travel limit.")
			fragment.pixel_move(1)
		TEST_ASSERT(QDELETED(fragment), "A radial fragment did not stop at its range limit.")
	var/debris_count = 0
	for(var/turf/T in RANGE_TURFS(scatter_radius + 1, centre))
		for(var/obj/effect/decal/cleanable/spall/debris in T)
			TEST_ASSERT(get_dist(debris, centre) <= scatter_radius, "Radial spall left debris beyond its configured radius.")
			TEST_ASSERT(!debris.density, "Spent spall blocked the floor.")
			TEST_ASSERT(debris.clean_with_basic_cleaner(), "Spent spall could not be swept away.")
			debris_count++
	TEST_ASSERT(debris_count > 0, "The reusable radial spall subtype did not leave floor fragments.")
	qdel(source)
	TEST_PASS("Radial spall launches around an elevated source, respects its configured radius, and leaves cleanable floor fragments.")
	return TRUE

/datum/unit_test/supply_pod_roof_entry
	name = "CARGO: Unprepared indoor drops show roof entry and sealing without changing hull or atmosphere"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_roof_entry/start_test()
	var/test_z = get_supply_test_z()
	var/turf/target = locate(14, 8, test_z)
	target = target.ChangeTurf(/turf/simulated/floor/plating)
	target.set_outside(OUTSIDE_NO, TRUE)
	var/obj/structure/supply_pod/pod = new(locate(8, 8, test_z))
	var/obj/effect/shuttle_landmark/supply_drop_test/zone = new(target)
	TEST_ASSERT(!pod.needs_roof_entry(target, null), "An ordinary flight triggered one-way roof entry.")
	pod.drop_target = zone
	TEST_ASSERT(pod.needs_roof_entry(target, null), "An unprepared indoor drop did not require roof entry.")
	target.set_outside(OUTSIDE_YES, TRUE)
	TEST_ASSERT(!pod.needs_roof_entry(target, null), "An outdoor drop triggered roof entry.")
	target.set_outside(OUTSIDE_NO, TRUE)
	var/obj/structure/machinery/supply_endpoint/platform/pad = new(target)
	TEST_ASSERT(!pod.needs_roof_entry(target, null), "A physically prepared landing pad triggered roof entry.")
	TEST_ASSERT(!pod.needs_roof_entry(target, pad), "A pad transfer triggered roof entry.")
	qdel(pad)
	var/turf/roof = GET_TURF_ABOVE(target)
	var/roof_type = roof?.type
	var/floor_type = target.type
	var/datum/gas_mixture/original_air = target.return_air()
	TEST_ASSERT_NOTNULL(original_air, "The roof-entry fixture has no atmosphere.")
	var/original_pressure = XGM_PRESSURE(original_air)
	var/obj/effect/temp_visual/supply_pod_particles/roof_entry/entry = new(target)
	TEST_ASSERT_NOTNULL(entry.particles, "Roof entry did not produce flying fragments.")
	var/list/flying_fragments = list()
	for(var/turf/T in RANGE_TURFS(SUPPLY_POD_ROOF_SHRAPNEL_RADIUS, target))
		for(var/obj/projectile/bullet/pellet/fragment/spall/radial/supply_pod/fragment in T)
			if(fragment.firer == entry)
				flying_fragments += fragment
	TEST_ASSERT(length(flying_fragments) >= 10 && length(flying_fragments) <= 14, "Roof entry did not scatter its larger burst of flying fragments.")
	for(var/obj/projectile/bullet/pellet/fragment/spall/radial/supply_pod/fragment as anything in flying_fragments)
		TEST_ASSERT(fragment.scatter_radius == 1 || fragment.scatter_radius == 2, "A roof fragment did not receive a one- or two-turf travel limit.")
		for(var/step in 1 to 4)
			if(QDELETED(fragment))
				break
			TEST_ASSERT(get_dist(fragment, target) <= fragment.scatter_radius, "A roof fragment travelled beyond its individual limit.")
			fragment.pixel_move(1)
		TEST_ASSERT(QDELETED(fragment), "A roof fragment outlived its short flight.")
	var/list/fragments = list()
	for(var/turf/T in RANGE_TURFS(SUPPLY_POD_ROOF_SHRAPNEL_RADIUS + 1, target))
		for(var/obj/effect/decal/cleanable/supply_pod_roof_fragments/fragment in T)
			TEST_ASSERT(!fragment.density, "Roof debris blocked movement or unloading.")
			TEST_ASSERT(get_dist(fragment, target) <= SUPPLY_POD_ROOF_SHRAPNEL_RADIUS, "Roof debris landed beyond two turfs from the entry.")
			fragments += fragment
	TEST_ASSERT(length(fragments) > 0, "The roof fragments did not leave debris where they stopped.")
	TEST_ASSERT(entry.seal_entry(), "The pod's roof entry did not seal.")
	TEST_ASSERT(!entry.seal_entry(), "The sealing sequence repeated after completion.")
	TEST_ASSERT_EQUAL(target.type, floor_type, "Roof entry changed the compartment's floor.")
	roof = GET_TURF_ABOVE(target)
	TEST_ASSERT_EQUAL(roof?.type, roof_type, "Roof entry damaged the overhead hull.")
	TEST_ASSERT_EQUAL(target.return_air(), original_air, "Roof entry replaced the compartment's atmosphere.")
	TEST_ASSERT_EQUAL(XGM_PRESSURE(original_air), original_pressure, "Roof entry vented the compartment.")
	for(var/obj/effect/decal/cleanable/supply_pod_roof_fragments/fragment in fragments)
		TEST_ASSERT(fragment.clean_with_basic_cleaner(), "Roof fragments could not be cleaned normally.")
	qdel(entry)
	qdel(pod)
	qdel(zone)
	TEST_PASS("Roof entry only occurs indoors without a pad, leaves cleanable debris, seals once, and preserves hull and pressure.")
	return TRUE

/// Calibrated target: these tests exercise damage and cover, independently of combat miss rolls.
/mob/living/carbon/human/supply_shrapnel_test/calculate_zone_with_miss_chance(zone, miss_chance_mod)
	return zone

/datum/unit_test/supply_pod_roof_shrapnel
	name = "CARGO: Roof-entry shrapnel injures bystanders within two turfs but stops at intact cover"
	groups = list("map", "overmap")
	var/bystander_species = SPECIES_HUMAN

/datum/unit_test/supply_pod_roof_shrapnel/ipc
	name = "CARGO: Roof-entry shrapnel also injures exposed IPC bystanders"
	bystander_species = SPECIES_IPC_G1

/datum/unit_test/supply_pod_roof_shrapnel/start_test()
	var/test_z = get_supply_test_z()
	var/turf/entry_turf = locate(14, 8, test_z)
	var/turf/target_turf = locate(16, 8, test_z)
	var/mob/living/carbon/human/supply_shrapnel_test/bystander = new(target_turf, bystander_species)
	var/obj/projectile/bullet/pellet/fragment/spall/radial/supply_pod/fragment = new(entry_turf)
	TEST_ASSERT(fragment.preparePixelProjectile(bystander, entry_turf), "The test roof fragment could not be aimed.")
	fragment.def_zone = BP_CHEST
	fragment.fire()
	for(var/step in 1 to 4)
		if(QDELETED(fragment))
			break
		fragment.pixel_move(1)
	TEST_ASSERT(bystander.getBruteLoss() > 0, "Flying roof debris did not injure an exposed bystander.")
	TEST_ASSERT(bystander.getBruteLoss() <= SUPPLY_POD_ROOF_SHRAPNEL_DAMAGE, "A single roof fragment inflicted excessive damage.")
	qdel(fragment)
	qdel(bystander)

	bystander = new(target_turf, bystander_species)
	var/obj/structure/window/reinforced/full/cover = new(locate(15, 8, test_z))
	var/original_health = cover.health
	fragment = new(entry_turf)
	TEST_ASSERT(fragment.preparePixelProjectile(bystander, entry_turf), "The covered test shot could not be aimed.")
	fragment.def_zone = BP_CHEST
	fragment.fire()
	for(var/step in 1 to 4)
		if(QDELETED(fragment))
			break
		fragment.pixel_move(1)
	TEST_ASSERT(QDELETED(fragment), "Cover did not stop the roof fragment.")
	TEST_ASSERT_EQUAL(cover.health, original_health, "Roof debris damaged the compartment's glazing.")
	TEST_ASSERT_EQUAL(bystander.getBruteLoss(), 0, "Roof debris passed through cover to injure a bystander.")
	qdel(cover)
	qdel(bystander)

	fragment = new(entry_turf)
	var/turf/out_of_range = locate(17, 8, test_z)
	TEST_ASSERT(fragment.preparePixelProjectile(out_of_range, entry_turf), "The boundary test fragment could not be aimed.")
	TEST_ASSERT(!fragment.Move(out_of_range, EAST), "A roof fragment could move outside its two-turf boundary.")
	TEST_ASSERT(QDELETED(fragment), "An out-of-range roof fragment remained active.")
	for(var/turf/T in RANGE_TURFS(SUPPLY_POD_ROOF_SHRAPNEL_RADIUS, entry_turf))
		for(var/obj/effect/decal/cleanable/supply_pod_roof_fragments/debris in T)
			qdel(debris)
	TEST_PASS("Roof fragments injure exposed bystanders, respect the two-turf boundary, and stop at undamaged windows.")
	return TRUE

/datum/unit_test/supply_pod_touchdown_obstruction
	name = "CARGO: A descending pod shoves a loose crate off its pad"
	groups = list("map", "overmap")
	var/zone_drop = FALSE
	var/concurrent_drop = FALSE
	var/anchored_obstacle = FALSE

/datum/unit_test/supply_pod_touchdown_obstruction/anchored
	name = "CARGO: A pod avoids an anchored obstacle and remains usable off-center on its pad"
	anchored_obstacle = TRUE

/datum/unit_test/supply_pod_touchdown_obstruction/zone
	name = "CARGO: A descending pod shoves loose crates out of a shuttle drop zone"
	zone_drop = TRUE

/datum/unit_test/supply_pod_touchdown_obstruction/zone/anchored
	name = "CARGO: A pod selects the nearest clear turf in its shuttle zone around an anchored obstacle"
	anchored_obstacle = TRUE

/datum/unit_test/supply_pod_touchdown_obstruction/zone/concurrent
	name = "CARGO: Two descending pods cannot occupy the same shuttle drop tile"
	concurrent_drop = TRUE

/datum/unit_test/supply_pod_touchdown_obstruction/start_test()
	var/test_z = get_supply_test_z()
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/effect/overmap/visitable/supply_drop_test/home
	var/obj/effect/overmap/visitable/supply_drop_test/site
	var/obj/effect/shuttle_landmark/supply_drop_test/source_nav
	var/obj/effect/shuttle_landmark/supply_drop_test/zone
	var/datum/shuttle/supply_drop_test/shuttle
	var/area/supply_drop_test/footprint
	var/list/source_areas = list()
	var/turf/source_turf
	var/turf/landing_turf = get_turf(platform)
	if(zone_drop)
		home = new(locate(5, 5, test_z))
		site = new(locate(6, 5, test_z))
		site.map_z = list(test_z)
		receiver.test_home = home
		receiver.test_site = site
		source_nav = new(locate(25, 20, test_z))
		zone = new(locate(25, 25, test_z))
		source_nav.set_dir(SOUTH)
		zone.set_dir(SOUTH)
		site.generic_waypoints = list(zone)
		shuttle = new
		shuttle.current_location = source_nav
		receiver.test_shuttle = shuttle
		source_turf = get_turf(source_nav)
		footprint = new
		var/list/source_turfs = list(source_turf)
		if(anchored_obstacle)
			source_turfs += get_step(source_turf, EAST)
			source_turfs += get_step(get_step(source_turf, EAST), EAST)
		for(var/turf/T in source_turfs)
			source_areas[T] = get_area(T)
			T.change_area(get_area(T), footprint)
		shuttle.shuttle_area = list(footprint)
		landing_turf = get_turf(zone)
		landing_turf.set_outside(OUTSIDE_YES, TRUE)
	var/obj/structure/supply_pod/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/obj/item/payload = new(pod)
	TEST_ASSERT(zone_drop ? receiver.launch_drop(zone, null) : receiver.launch_pod(receiver, platform, null), "The test pod could not depart.")
	if(zone_drop)
		pod.drop_landing_turf = landing_turf
	pod.finish_launch()
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/other_receiver
	var/obj/structure/supply_pod/other_pod
	if(concurrent_drop)
		other_receiver = new(locate(8, 14, test_z))
		other_receiver.test_home = home
		other_receiver.test_site = site
		other_receiver.test_shuttle = shuttle
		other_pod = new(get_turf(other_receiver))
		other_receiver.active_pod = other_pod
		other_pod.owning_receiver = other_receiver
		other_pod.current_endpoint = other_receiver
		other_pod.fuel = SUPPLY_POD_FUEL_CAPACITY
		TEST_ASSERT(other_receiver.launch_drop(zone, null), "The second pod could not acquire the clear landing tile.")
		other_pod.finish_launch()
	pod.attempt_arrival()
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_ARRIVING, "The pod did not start its clear approach.")
	var/obj/structure/closet/crate/obstruction
	if(concurrent_drop)
		// Both flights selected this tile before either arrived. Exercise the final guard with both descending.
		TEST_ASSERT(other_pod.finish_transit(null), "The second accepted flight could not begin descent.")
		TEST_ASSERT(!other_pod.density, "The second pod must still be airborne for this regression.")
	else
		obstruction = new(landing_turf)
		obstruction.anchored = anchored_obstacle
	var/mob/living/carbon/human/bystander = new(landing_turf)
	if(concurrent_drop)
		TEST_ASSERT(!pod.finish_landing(), "The pod overlapped another descending pod on its only valid tile.")
		TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_RECOVERY_PENDING, "An unavailable drop zone did not initiate recovery.")
		TEST_ASSERT_EQUAL(pod.loc, pod.transit_container, "The aborted pod remained on the obstructed landing tile.")
		TEST_ASSERT_EQUAL(bystander.getBruteLoss(), 0, "An aborted touchdown still damaged a bystander.")
	else
		TEST_ASSERT(pod.finish_landing(), "The pod could not clear or avoid its obstruction.")
		TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "The pod did not finish its adjusted landing.")
		if(anchored_obstacle)
			TEST_ASSERT_EQUAL(obstruction.loc, landing_turf, "Landing displaced an anchored obstacle.")
			TEST_ASSERT_EQUAL(get_dist(pod, landing_turf), 1, "The pod did not choose the nearest valid landing turf.")
			TEST_ASSERT_EQUAL(bystander.getBruteLoss(), 0, "The pod damaged someone at its abandoned landing tile.")
			if(zone_drop)
				TEST_ASSERT_EQUAL(pod.loc, get_step(landing_turf, EAST), "The pod landed outside the closest part of its shuttle zone.")
			else
				TEST_ASSERT(pod.is_docked_at(platform), "An off-center pod lost its platform docking state.")
		else
			TEST_ASSERT_EQUAL(pod.loc, landing_turf, "The pod moved away after clearing its loose obstacle.")
			TEST_ASSERT_EQUAL(get_dist(obstruction, landing_turf), 1, "The loose crate was not shoved to an adjacent tile.")
			TEST_ASSERT(bystander.getBruteLoss() > 0, "Clearing an obstacle prevented normal touchdown impact.")
	TEST_ASSERT_EQUAL(payload.loc, pod, "Adjusting touchdown lost the pod's payload.")
	qdel(bystander)
	qdel(obstruction)
	if(concurrent_drop)
		TEST_ASSERT(other_pod.finish_landing(), "The remaining pod could not land after the conflicting pod withdrew.")
		TEST_ASSERT(other_pod.density && get_turf(other_pod) == landing_turf, "The successful pod did not occupy its landing tile.")
		pod.attempt_recovery()
		TEST_ASSERT(pod.finish_landing(), "The aborted pod did not return to its clear origin.")
		TEST_ASSERT_EQUAL(pod.current_endpoint, receiver, "Recovery did not dock the aborted pod at home.")
	else if(anchored_obstacle && !zone_drop)
		var/obj/structure/machinery/supply_console/computer = new(platform.get_console_turf())
		TEST_ASSERT(computer.refuel_pod(platform, null), "An off-center pod could not be refueled.")
		computer.delayed_launch = TRUE
		TEST_ASSERT(computer.schedule_launch(platform, "send", list(), null), "An off-center pod could not schedule its return.")
		pod.scheduled_launch_time = -1
		TEST_ASSERT(pod.complete_scheduled_launch(), "An off-center pod could not complete its delayed launch.")
		qdel(computer)
	qdel(payload)
	qdel(pod)
	qdel(other_pod)
	qdel(other_receiver)
	qdel(platform)
	qdel(receiver)
	qdel(zone)
	qdel(source_nav)
	qdel(shuttle)
	qdel(site)
	qdel(home)
	for(var/turf/T in source_areas)
		T.change_area(footprint, source_areas[T])
	qdel(footprint)
	TEST_PASS("Pods shove loose cargo, avoid anchored obstacles within their landing area, retain their controls, and recover when no alternative exists.")
	return TRUE

/datum/unit_test/supply_pod_failed_delivery
	name = "CARGO: Failed supply deliveries return or eject their cargo and release the receiver"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_failed_delivery/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the supply recovery test.")
	var/turf/origin_turf = locate(8, 8, test_z)
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(origin_turf)
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/pod = new(origin_turf)
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/obj/item/cargo = new(pod)
	var/list/destination_obstructions = list()
	for(var/turf/T in platform.get_loading_turfs())
		var/obj/structure/closet/crate/obstruction = new(T)
		obstruction.anchored = TRUE
		destination_obstructions += obstruction

	TEST_ASSERT(pod.begin_transit(receiver, platform), "The test pod could not depart.")
	deltimer(pod.launch_timer)
	pod.finish_launch()
	pod.attempt_arrival()
	TEST_ASSERT(!pod.finish_landing(), "A completely obstructed platform still allowed touchdown.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_RECOVERY_PENDING, "A completely obstructed destination did not trigger recovery.")
	TEST_ASSERT_EQUAL(pod.transit_destination, receiver, "Recovery did not target the origin.")
	TEST_ASSERT_EQUAL(pod.get_remaining_travel_time(), SUPPLY_POD_RECOVERY_DELAY / (1 SECOND), "Recovery did not reset the countdown.")
	TEST_ASSERT_EQUAL(receiver.arrival_warnings, 1, "Recovery did not warn the origin of the return.")
	TEST_ASSERT_EQUAL(pod.loc, pod.transit_container, "The recovering pod was not inside its mapped transit container.")
	TEST_ASSERT_EQUAL(get_area(pod), get_area(receiver), "Recovery lost the origin's mapped area.")
	pod.arrival_time = world.time
	pod.process(1)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, receiver, "The pod did not return to a clear origin.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Recovery lost the cargo.")
	TEST_ASSERT(!receiver.busy && !platform.busy, "Recovery left an endpoint busy.")

	// A blocked origin must release cargo instead of leaving an unusable assigned pod.
	var/list/origin_obstructions = list()
	for(var/turf/T in receiver.get_loading_turfs())
		var/obj/structure/closet/crate/obstruction = new(T)
		obstruction.anchored = TRUE
		origin_obstructions += obstruction
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The returned pod could not depart again.")
	deltimer(pod.launch_timer)
	pod.finish_launch()
	pod.attempt_arrival()
	TEST_ASSERT(!pod.finish_landing(), "The obstructed destination unexpectedly accepted the second flight.")
	pod.attempt_recovery()
	TEST_ASSERT(QDELETED(pod), "A failed emergency landing left a stranded pod.")
	TEST_ASSERT(!QDELETED(cargo), "A failed emergency landing deleted the cargo.")
	TEST_ASSERT_EQUAL(cargo.loc, origin_turf, "The failed recovery did not eject cargo at the origin.")
	TEST_ASSERT_NULL(receiver.active_pod, "The failed recovery prevented the receiver from making a replacement pod.")
	TEST_ASSERT(!receiver.busy && !platform.busy, "The failed recovery left an endpoint busy.")
	qdel(cargo)
	QDEL_LIST(origin_obstructions)
	QDEL_LIST(destination_obstructions)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Obstructed deliveries recover to their origin; failed recovery preserves cargo and frees the receiver.")
	return TRUE

/datum/unit_test/supply_pod_touchdown_damage
	name = "CARGO: Supply pod impact damages occupants at touchdown, after the descent"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_touchdown_damage/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the pod impact test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The test pod could not depart.")
	var/turf/landing_turf = get_turf(platform)
	var/mob/living/carbon/human/escaping = new(landing_turf)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_ARRIVING, "The pod did not begin its descent.")
	TEST_ASSERT_EQUAL(escaping.getBruteLoss(), 0, "The pod damaged someone before touchdown.")
	TEST_ASSERT(!pod.density, "The airborne pod blocked movement through its landing tile.")
	TEST_ASSERT_NULL(pod.current_endpoint, "The airborne pod was already docked.")
	TEST_ASSERT(!pod.load_from_endpoint(platform, null), "Cargo controls worked before touchdown.")
	escaping.forceMove(get_step(landing_turf, WEST))
	var/mob/living/carbon/human/victim = new(landing_turf)
	var/list/obstructions = list()
	var/turf/clear_target = get_step(landing_turf, NORTH)
	for(var/direction in GLOB.alldirs)
		if(direction != NORTH)
			obstructions += new /obj/structure/closet/crate(get_step(landing_turf, direction))
	var/list/knockback_targets = pod.get_impact_knockback_turfs(victim)
	TEST_ASSERT_EQUAL(length(knockback_targets), 1, "Knockback did not exclude obstructed adjacent tiles.")
	TEST_ASSERT(clear_target in knockback_targets, "Knockback did not find the one clear adjacent tile.")
	pod.process(1)
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 0, "The pod struck a new occupant before the descent finished.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "The pod did not finish landing.")
	TEST_ASSERT(pod.density, "The landed pod did not restore its collision.")
	TEST_ASSERT(victim.getBruteLoss() > 0, "The pod did not injure the person underneath it at touchdown.")
	TEST_ASSERT(victim.stunned > 0 && victim.weakened > 0 && victim.lying, "Touchdown did not stun and floor the victim.")
	var/obj/item/organ/external/chest = victim.get_organ(BP_CHEST)
	for(var/body_zone in BP_ALL_LIMBS)
		var/obj/item/organ/external/limb = victim.get_organ(body_zone)
		TEST_ASSERT(limb.get_damage() > 0, "The pod did not damage the victim's [body_zone].")
		if(body_zone != BP_CHEST)
			TEST_ASSERT(chest.get_damage() > limb.get_damage(), "The chest did not receive the largest share of impact damage.")
	TEST_ASSERT_NOTNULL(victim.throwing, "The impact did not throw the victim clear of the pod.")
	TEST_ASSERT_EQUAL(victim.throwing.target_turf, clear_target, "The throw targeted an obstructed or non-adjacent tile.")
	// The throw must finish on arrival, even if the tick's movement budget is only one tile.
	TEST_ASSERT(!victim.has_gravity(landing_turf), "The knockback test requires a zero-gravity landing area.")
	var/datum/thrownthing/knockback = victim.throwing
	knockback.start_time = world.time - 1 SECOND
	knockback.tick()
	TEST_ASSERT_EQUAL(victim.loc, clear_target, "The victim did not land on the free adjacent tile.")
	TEST_ASSERT_NULL(victim.throwing, "The victim kept flying beyond the adjacent tile in zero gravity.")
	TEST_ASSERT(QDELETED(knockback), "The completed knockback retained its throw datum.")
	TEST_ASSERT(!(victim in SSthrowing.processing), "The landed victim remained registered for throwing.")
	TEST_ASSERT_EQUAL(victim.inertia_dir, NONE, "The landed victim retained zero-gravity momentum.")
	TEST_ASSERT_NULL(victim.GetComponent(/datum/component/drift), "The landed victim retained an active drift component.")
	TEST_ASSERT_EQUAL(escaping.getBruteLoss(), 0, "The pod injured someone who moved clear before touchdown.")
	var/impact_damage = victim.getBruteLoss()
	pod.process(1)
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), impact_damage, "The pod applied impact damage again after docking.")
	// An enclosed landing tile still applies the impact without throwing into an obstacle.
	obstructions += new /obj/structure/closet/crate(clear_target)
	var/mob/living/carbon/human/trapped = new(landing_turf)
	pod.impact_docking_area(landing_turf, platform)
	TEST_ASSERT(trapped.getBruteLoss() > 0 && trapped.weakened > 0, "An enclosed landing tile prevented impact damage or knockdown.")
	TEST_ASSERT_EQUAL(trapped.loc, landing_turf, "The pod threw a victim into an obstructed adjacent tile.")
	TEST_ASSERT_NULL(trapped.throwing, "The pod started a throw when no adjacent tile was free.")
	qdel(trapped)
	qdel(victim)
	qdel(escaping)
	QDEL_LIST(obstructions)
	qdel(pod)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Pod impact occurs once at touchdown and only injures occupants who are still on the landing tile.")
	return TRUE

/datum/unit_test/supply_pod_endpoint_deletion
	name = "CARGO: Removing supply endpoints during launch does not lose cargo or leave transit effects"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_endpoint_deletion/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the endpoint deletion test.")
	var/turf/origin_turf = locate(8, 8, test_z)
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(origin_turf)
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/pod = new(origin_turf)
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/obj/item/cargo = new(pod)
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The test pod could not depart.")
	qdel(platform)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_RECOVERY_PENDING, "Deleting the destination during launch did not start recovery.")
	TEST_ASSERT_NULL(pod.launch_timer, "Recovery left the original launch timer scheduled.")
	TEST_ASSERT_NULL(pod.launch_visual, "Recovery left the departure visual behind.")
	pod.attempt_recovery()
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, receiver, "The pod did not return after its destination was deleted.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Deleting the destination lost the cargo.")

	platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The receiver could not connect to a replacement platform.")
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The recovered pod could not depart.")
	qdel(receiver)
	pod.attempt_recovery()
	TEST_ASSERT(QDELETED(pod), "Deleting the receiver left a stranded pod.")
	TEST_ASSERT(!QDELETED(cargo), "Deleting the receiver lost the cargo.")
	TEST_ASSERT_EQUAL(cargo.loc, origin_turf, "The emergency landing did not use the remembered origin tile.")
	TEST_ASSERT(!platform.busy, "Deleting the receiver left the surviving platform busy.")
	qdel(cargo)
	qdel(platform)
	TEST_PASS("Endpoint deletion cancels launch effects and either returns the pod or ejects its cargo at the remembered origin.")
	return TRUE

/datum/unit_test/supply_pod_scheduled_landing
	name = "CARGO: Supply pods actually land when the flight countdown expires"
	groups = list("map", "overmap")
	async = TRUE
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform
	var/obj/structure/supply_pod/pod
	var/obj/item/cargo
	var/timeout

/datum/unit_test/supply_pod_scheduled_landing/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the scheduled landing test.")
	receiver = new(locate(8, 20, test_z))
	platform = new(locate(14, 20, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	cargo = new(pod)
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The test pod could not depart.")
	// Shorten the flight, but let the subsystem handle launch and landing without manual calls.
	pod.arrival_time = world.time + SUPPLY_POD_LAUNCH_TIME + 1 SECOND
	timeout = pod.arrival_time + 10 SECONDS
	return TRUE

/datum/unit_test/supply_pod_scheduled_landing/check_result()
	var/landed = pod && !QDELETED(pod) && pod.pod_state == SUPPLY_POD_DOCKED && pod.current_endpoint == platform && pod.loc == get_turf(platform)
	if(!landed && world.time < timeout)
		return FALSE
	var/cargo_preserved = cargo && !QDELETED(cargo) && cargo.loc == pod
	var/endpoints_released = !receiver.busy && !platform.busy
	var/processing_stopped = !(pod in SSprocessing.processing)
	qdel(cargo)
	qdel(pod)
	qdel(platform)
	qdel(receiver)
	TEST_ASSERT(landed, "The countdown expired but the pod never landed through normal subsystem processing.")
	TEST_ASSERT(cargo_preserved, "The scheduled flight lost its cargo.")
	TEST_ASSERT(endpoints_released, "The scheduled landing left the endpoints busy.")
	TEST_ASSERT(processing_stopped, "The landed pod remained registered for flight processing.")
	TEST_PASS("The real processing subsystem lands the pod and releases the endpoints after the flight deadline.")
	return TRUE

/obj/structure/supply_pod/overmap_test
	var/list/test_sectors = list()

/obj/structure/supply_pod/overmap_test/get_overmap_sector(atom/source)
	return test_sectors[source] || ..()

/obj/structure/supply_pod/personnel/overmap_test
	var/list/test_sectors = list()

/obj/structure/supply_pod/personnel/overmap_test/get_overmap_sector(atom/source)
	return test_sectors[source] || ..()

/datum/unit_test/personnel_pod_overmap_view
	name = "CARGO: Personnel pod passengers and carried companions follow their flight dot"
	groups = list("map", "overmap")
	var/use_mech = FALSE

/datum/unit_test/personnel_pod_overmap_view/mech
	name = "CARGO: Podded mech occupants follow their flight dot and regain their cabin view"
	use_mech = TRUE

/datum/unit_test/personnel_pod_overmap_view/start_test()
	var/test_z = get_supply_test_z()
	var/obj/effect/overmap/visitable/supply_drop_test/home = new(locate(5, 5, test_z))
	var/obj/effect/overmap/visitable/supply_drop_test/site = new(locate(6, 5, test_z))
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/personnel/overmap_test/pod = new(get_turf(receiver))
	pod.test_sectors[receiver] = home
	pod.test_sectors[platform] = site
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/mob/living/carbon/human/person = new(locate(7, 8, test_z), SPECIES_IPC_G1)
	var/obj/item/mmi/digital/posibrain/brain = new(person)
	TEST_ASSERT(person.put_in_hands(brain), "The passenger could not carry the test brain.")
	var/obj/item/holder/diona/holder = new(person)
	var/mob/living/carbon/alien/diona/nymph = new(holder)
	holder.contained = nymph
	TEST_ASSERT(person.put_in_hands(holder), "The passenger could not carry the test nymph.")
	var/mob/living/heavy_vehicle/premade/ripley/mech
	if(use_mech)
		mech = new(locate(8, 7, test_z))
		mech.hatch_closed = FALSE
		TEST_ASSERT(mech.enter(person, TRUE), "The passenger could not enter the test mech.")
		new /mob/living/carbon/human(mech)
		TEST_ASSERT(pod.board_mech(mech), "The mech could not board the pod.")
	else
		TEST_ASSERT(pod.board_person(person, person), "The passenger could not board the pod.")
	var/list/occupants = pod.get_all_contents_of_type(/mob/living)
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The occupied pod could not depart.")
	TEST_ASSERT_NULL(pod.transit_view_target, "Passengers viewed the overmap before takeoff completed.")
	pod.finish_launch()
	var/obj/effect/supply_pod_overmap_marker/marker = pod.overmap_marker
	TEST_ASSERT_NOTNULL(marker, "The occupied pod did not create its flight dot.")
	TEST_ASSERT_EQUAL(pod.transit_view_target, marker, "Passengers did not view their own flight dot.")
	for(var/mob/living/viewer as anything in occupants)
		TEST_ASSERT(viewer in pod.transit_viewers, "A nested passenger was excluded from the flight camera.")
		var/list/view_target = list(viewer.loc)
		SEND_SIGNAL(viewer, COMSIG_MOB_RESET_VIEW, view_target)
		TEST_ASSERT_EQUAL(view_target[1], marker, "A life or mech camera reset displaced a passenger's flight view.")
	pod.begin_recovery()
	TEST_ASSERT_EQUAL(pod.transit_view_target, marker, "Recovery interrupted the passenger's overmap view.")
	pod.finish_transit(receiver)
	pod.finish_landing()
	TEST_ASSERT_NULL(pod.transit_view_target, "Landing kept the passenger camera on a deleted flight dot.")
	TEST_ASSERT_EQUAL(length(pod.transit_viewers), 0, "Landing retained flight-view subscriptions.")
	for(var/mob/living/viewer as anything in occupants)
		var/list/view_target = list(viewer.loc)
		SEND_SIGNAL(viewer, COMSIG_MOB_RESET_VIEW, view_target)
		TEST_ASSERT_EQUAL(view_target[1], viewer.loc, "Landing did not release a passenger's normal view.")
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The pod could not start a second flight.")
	pod.finish_launch()
	marker = pod.overmap_marker
	qdel(pod)
	TEST_ASSERT(QDELETED(marker), "Deleting an occupied pod left its flight camera behind.")
	for(var/mob/living/viewer as anything in occupants)
		TEST_ASSERT(!QDELETED(viewer), "Deleting the pod destroyed an occupant.")
		var/list/view_target = list(viewer.loc)
		SEND_SIGNAL(viewer, COMSIG_MOB_RESET_VIEW, view_target)
		TEST_ASSERT_EQUAL(view_target[1], viewer.loc, "Deleting the pod retained a passenger's remote eye.")
	qdel(person)
	qdel(mech)
	qdel(platform)
	qdel(receiver)
	qdel(site)
	qdel(home)
	TEST_PASS("Passengers, mech occupants, and carried companions follow their pod during flight and recovery, then regain normal views.")
	return TRUE

/datum/unit_test/supply_pod_overmap_marker
	name = "CARGO: Overmap pod dots follow flights, moving destinations, recovery, and map wrapping"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_overmap_marker/start_test()
	var/test_z = get_supply_test_z()
	var/obj/effect/overmap/visitable/supply_drop_test/home = new(locate(5, 5, test_z))
	var/obj/effect/overmap/visitable/supply_drop_test/site = new(locate(6, 5, test_z))
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/overmap_test/pod = new(get_turf(receiver))
	pod.test_sectors[receiver] = home
	pod.test_sectors[platform] = site
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/obj/item/cargo = new(pod)
	TEST_ASSERT_NULL(pod.overmap_marker, "A docked pod appeared as an active flight.")
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The test pod could not depart.")
	TEST_ASSERT_NULL(pod.overmap_marker, "The flight dot appeared before takeoff finished.")
	pod.finish_launch()
	var/obj/effect/supply_pod_overmap_marker/marker = pod.overmap_marker
	TEST_ASSERT_NOTNULL(marker, "Takeoff did not create an overmap dot.")
	TEST_ASSERT_EQUAL(get_turf(marker), get_turf(home), "The flight dot did not start at the departure sector.")
	TEST_ASSERT_EQUAL(marker.destination, site, "The flight dot targeted the wrong sector.")
	marker.last_update_time = world.time - 10 SECONDS
	marker.arrival_time = world.time + 10 SECONDS
	marker.process(0)
	TEST_ASSERT_EQUAL(marker.x * world.icon_size + marker.pixel_x, 5.5 * world.icon_size, "The dot did not move halfway along its route.")
	site.forceMove(locate(7, 5, test_z))
	marker.process(0)
	TEST_ASSERT_EQUAL(marker.x * world.icon_size + marker.pixel_x, 5.5 * world.icon_size, "The dot teleported when its destination moved.")
	marker.last_update_time = world.time - 10 SECONDS
	marker.process(0)
	TEST_ASSERT_EQUAL(marker.x * world.icon_size + marker.pixel_x, 6.25 * world.icon_size, "The dot did not accelerate toward its moving destination.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Moving the dot displaced the pod's cargo.")
	var/marker_position = marker.x * world.icon_size + marker.pixel_x
	pod.begin_recovery()
	TEST_ASSERT_EQUAL(pod.overmap_marker, marker, "Recovery replaced the in-flight dot instead of redirecting it.")
	TEST_ASSERT_EQUAL(marker.x * world.icon_size + marker.pixel_x, marker_position, "Recovery teleported the dot to a pad.")
	TEST_ASSERT_EQUAL(marker.destination, home, "Recovery did not turn the dot toward home.")
	pod.finish_transit(receiver)
	TEST_ASSERT(QDELETED(marker), "The dot remained on the map during landing.")
	TEST_ASSERT_NULL(pod.overmap_marker, "Landing retained a stale flight dot.")
	pod.finish_landing()

	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The pod could not begin another flight.")
	pod.finish_launch()
	receiver.test_in_range = FALSE
	TEST_ASSERT(!receiver.has_valid_connection(platform), "An out-of-range route remained available for new launches.")
	pod.attempt_arrival()
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_ARRIVING, "A launched pad transfer aborted when its target left launch range.")
	pod.finish_landing()
	receiver.test_in_range = TRUE
	TEST_ASSERT(pod.begin_transit(platform, receiver), "The pod could not return from its platform.")
	pod.finish_launch()
	TEST_ASSERT_EQUAL(get_turf(pod.overmap_marker), get_turf(site), "The return dot did not start at the away site.")
	TEST_ASSERT_EQUAL(pod.overmap_marker.destination, home, "The return dot did not target home.")
	pod.finish_transit(receiver)
	pod.finish_landing()

	var/obj/effect/shuttle_landmark/supply_drop_test/zone = new(locate(25, 25, test_z))
	var/datum/shuttle/supply_drop_test/shuttle = new
	pod.fuel = SUPPLY_POD_FUEL_PER_FLIGHT
	TEST_ASSERT(pod.begin_drop(receiver, site, zone, shuttle, get_turf(zone)), "The pod could not begin a one-way flight.")
	pod.finish_launch()
	marker = pod.overmap_marker
	TEST_ASSERT_NOTNULL(marker, "The one-way delivery did not create a flight dot.")
	TEST_ASSERT_EQUAL(marker.destination, site, "The one-way dot did not target its away site.")
	qdel(pod)
	TEST_ASSERT(QDELETED(marker), "Deleting an airborne pod left a phantom dot.")

	var/map_span = SSatlas.current_map.overmap_size - 1
	marker = new(locate(map_span, map_span, test_z))
	site.forceMove(locate(1, 1, test_z))
	TEST_ASSERT(marker.plot_route(site, world.time + 20 SECONDS), "An edge-crossing route was rejected.")
	marker.last_update_time = world.time - 10 SECONDS
	marker.arrival_time = world.time + 10 SECONDS
	marker.process(0)
	TEST_ASSERT_EQUAL(marker.x, 1, "The edge-crossing dot took the long route across the map.")
	TEST_ASSERT_EQUAL(marker.pixel_x, -world.icon_size / 2, "The edge-crossing dot was not halfway through its short wrapped route.")
	TEST_ASSERT_EQUAL(marker.y, 1, "The edge-crossing dot did not wrap vertically.")
	TEST_ASSERT_EQUAL(marker.pixel_y, -world.icon_size / 2, "The dot did not follow the short route across the map's corner.")
	site.forceMove(locate(3, 2, test_z))
	marker.last_update_time = world.time - 1 SECOND
	marker.arrival_time = world.time
	marker.process(0)
	TEST_ASSERT_EQUAL(get_turf(marker), get_turf(site), "The dot did not catch its moving destination by the arrival deadline.")
	TEST_ASSERT_EQUAL(marker.pixel_x, 0, "The dot finished its flight short of its target.")
	TEST_ASSERT_EQUAL(marker.pixel_y, 0, "The dot finished its flight short of its target vertically.")
	qdel(marker)
	qdel(cargo)
	qdel(zone)
	qdel(shuttle)
	qdel(platform)
	qdel(receiver)
	qdel(site)
	qdel(home)
	TEST_PASS("Flight dots track normal and one-way deliveries, redirect recovery, wrap map edges, and disappear on landing or deletion.")
	return TRUE

// Test-only sectors and navpoints avoid registering fabricated maps or shuttle routes globally.
/obj/effect/overmap/visitable/supply_drop_test/Initialize()
	SHOULD_CALL_PARENT(FALSE)
	return INITIALIZE_HINT_NORMAL

/obj/effect/shuttle_landmark/supply_drop_test/Initialize()
	SHOULD_CALL_PARENT(FALSE)
	clean_name = "Supply drop test landing zone"
	return INITIALIZE_HINT_NORMAL

/datum/shuttle/supply_drop_test
	name = "Supply drop test shuttle"
	can_rotate = TRUE

/datum/shuttle/supply_drop_test/New()
	SHOULD_CALL_PARENT(FALSE)

/area/supply_drop_test
	name = "Supply drop test footprint"
	requires_power = FALSE

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test
	var/obj/effect/overmap/visitable/test_home
	var/obj/effect/overmap/visitable/test_site
	var/datum/shuttle/test_shuttle

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/get_drop_origin_sector()
	return test_home

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/get_drop_site(atom/zone)
	return test_site

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/get_drop_shuttles()
	return test_shuttle ? list(test_shuttle) : list()

/datum/unit_test/supply_pod_away_drop
	name = "CARGO: One-way drops use nearby shuttle landing zones and preserve cargo on failed delivery"
	groups = list("map", "overmap")
	var/pod_type = /obj/structure/supply_pod
	var/payload_type = /obj/item
	var/hydrogen_fuel = SUPPLY_POD_FUEL_PER_FLIGHT
	var/phoron_fuel = 0

/datum/unit_test/supply_pod_away_drop/personnel
	name = "CARGO: Personnel drops preserve passengers through delivery and recovery"
	pod_type = /obj/structure/supply_pod/personnel
	payload_type = /mob/living/carbon/human

/datum/unit_test/supply_pod_away_drop/phoron
	name = "CARGO: Phoron-powered one-way drops deliver cargo and recover safely"
	hydrogen_fuel = 0
	phoron_fuel = SUPPLY_POD_PHORON_PER_FLIGHT

/datum/unit_test/supply_pod_away_drop/personnel/phoron
	name = "CARGO: Phoron-powered personnel drops deliver passengers and recover safely"
	hydrogen_fuel = 0
	phoron_fuel = SUPPLY_POD_PHORON_PER_FLIGHT

/datum/unit_test/supply_pod_away_drop/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the away drop test.")
	var/obj/effect/overmap/visitable/supply_drop_test/home = new(locate(5, 5, test_z))
	var/obj/effect/overmap/visitable/supply_drop_test/site = new(locate(6, 5, test_z))
	site.map_z = list(test_z)
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/receiver = new(locate(8, 8, test_z))
	receiver.test_home = home
	receiver.test_site = site
	var/obj/effect/shuttle_landmark/supply_drop_test/source_nav = new(locate(25, 25, test_z))
	var/obj/effect/shuttle_landmark/supply_drop_test/zone = new(locate(32, 25, test_z))
	source_nav.set_dir(SOUTH)
	zone.set_dir(SOUTH)
	site.generic_waypoints = list(zone)
	var/datum/shuttle/supply_drop_test/shuttle = new
	shuttle.current_location = source_nav
	receiver.test_shuttle = shuttle
	// An asymmetric three-tile footprint catches both rotation and out-of-zone scatter.
	var/area/supply_drop_test/footprint = new
	var/list/old_areas = list()
	for(var/turf/source in list(get_turf(source_nav), get_step(source_nav, EAST), get_step(source_nav, SOUTH)))
		old_areas[source] = get_area(source)
		source.change_area(get_area(source), footprint)
	shuttle.shuttle_area = list(footprint)
	var/list/expected_turfs = list(get_turf(zone), get_step(zone, EAST), get_step(zone, SOUTH))
	var/list/candidates = get_supply_drop_turfs(zone, shuttle)
	TEST_ASSERT_EQUAL(length(candidates), 3, "The drop footprint did not match the shuttle's landing zone.")
	for(var/turf/target in candidates)
		TEST_ASSERT(target in expected_turfs, "The drop footprint included a tile outside the landing zone.")
	zone.set_dir(NORTH)
	candidates = get_supply_drop_turfs(zone, shuttle)
	TEST_ASSERT_EQUAL(length(candidates), 3, "Rotating the landing zone lost part of the footprint.")
	TEST_ASSERT((get_step(zone, WEST) in candidates) && (get_step(zone, NORTH) in candidates), "The drop footprint ignored the landing zone's direction.")
	zone.set_dir(SOUTH)

	TEST_ASSERT(receiver.can_target_drop_site(site), "An adjacent away site was rejected.")
	TEST_ASSERT(!receiver.can_target_drop_site(home), "The ship could target its own map as an away site.")
	var/list/zones = receiver.get_drop_zones()
	TEST_ASSERT_EQUAL(zones[zone], shuttle, "The existing shuttle landing zone was not offered as a drop target.")
	site.forceMove(locate(7, 5, test_z))
	TEST_ASSERT(!receiver.can_target_drop_site(site), "A site two tiles away was accepted.")
	TEST_ASSERT_EQUAL(length(receiver.get_drop_zones()), 0, "Out-of-range landing zones remained available.")
	site.forceMove(get_turf(home))
	TEST_ASSERT(receiver.can_target_drop_site(site), "A co-located away site was rejected.")
	site.forceMove(locate(6, 5, test_z))

	var/obj/structure/supply_pod/pod = new pod_type(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = hydrogen_fuel
	pod.phoron_fuel = phoron_fuel
	var/atom/movable/cargo = new payload_type(pod)
	TEST_ASSERT(!receiver.launch_drop(source_nav, null), "An unlisted navpoint was accepted through the launch action.")
	var/list/obstructions = list()
	for(var/turf/target in expected_turfs)
		obstructions += new /obj/structure/closet/crate(target)
	TEST_ASSERT(!receiver.launch_drop(zone, null), "The pod departed for a fully obstructed zone.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "A refused drop changed the pod's state.")
	TEST_ASSERT_EQUAL(pod.get_remaining_flights(), 1, "A refused drop consumed fuel.")
	QDEL_LIST(obstructions)
	var/obj/structure/machinery/supply_console/computer = new(receiver.get_console_turf())
	computer.delayed_launch = TRUE
	TEST_ASSERT(computer.schedule_launch(receiver, "drop", list("ref" = REF(zone)), null), "The one-way delivery could not be scheduled.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "The one-way delivery departed before its countdown.")
	site.forceMove(locate(9, 5, test_z))
	pod.scheduled_launch_time = -1
	TEST_ASSERT(!pod.complete_scheduled_launch(), "The delayed delivery launched after its site moved out of range.")
	TEST_ASSERT_EQUAL(pod.get_remaining_flights(), 1, "The cancelled delivery consumed fuel.")
	TEST_ASSERT(!receiver.busy, "The cancelled delivery left its receiver busy.")
	site.forceMove(locate(6, 5, test_z))
	TEST_ASSERT(computer.schedule_launch(receiver, "drop", list("ref" = REF(zone)), null), "The one-way delivery could not be scheduled again.")
	pod.scheduled_launch_time = -1
	TEST_ASSERT(pod.complete_scheduled_launch(), "The pod could not depart for an existing clear landing zone after its countdown.")
	TEST_ASSERT_EQUAL(pod.get_fuel_amount(), 0, "A one-way drop did not consume exactly one flight's fuel.")
	TEST_ASSERT(pod.drop_landing_turf in expected_turfs, "The randomly selected landing tile was outside the zone.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Departure lost the delivery's cargo.")
	site.forceMove(locate(9, 5, test_z))
	pod.warn_arrival()
	TEST_ASSERT(pod.has_valid_drop_route(), "An accepted landing zone became invalid after moving out of launch range.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_LAUNCHING, "The landing warning recalled an out-of-range pod.")
	// A loose crate introduced during transit is shoved aside at touchdown.
	var/turf/blocked_target = pod.drop_landing_turf
	var/obj/structure/closet/crate/late_obstruction = new(blocked_target)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_ARRIVING, "The one-way pod did not begin its landing animation.")
	TEST_ASSERT(pod.loc in expected_turfs, "The pod landed outside the targeted landing zone.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "The one-way pod never touched down.")
	TEST_ASSERT_EQUAL(pod.loc, blocked_target, "A movable crate forced the pod away from its accepted landing tile.")
	TEST_ASSERT(late_obstruction.loc != blocked_target, "The one-way pod did not shove its loose obstacle aside.")
	TEST_ASSERT(pod.one_way_delivery, "The delivered pod did not switch to independent unloading.")
	TEST_ASSERT_NULL(pod.owning_receiver, "The one-way delivery still belonged to the receiver.")
	TEST_ASSERT_NULL(receiver.active_pod, "The receiver could not manufacture a replacement after delivery.")
	TEST_ASSERT(!receiver.busy, "The delivery left the receiver busy.")
	pod.open_pod(null)
	TEST_ASSERT(isturf(cargo.loc), "Opening the delivered pod did not unload its cargo.")
	TEST_ASSERT(get_dist(cargo, pod) <= SUPPLY_PAD_RADIUS, "The delivered cargo was unloaded outside the local area.")
	qdel(late_obstruction)

	// An existing out-of-range destination is valid; removal of its landing zone still recovers.
	site.forceMove(locate(6, 5, test_z))
	var/obj/structure/supply_pod/returning = new pod_type(get_turf(receiver))
	receiver.active_pod = returning
	returning.owning_receiver = receiver
	returning.current_endpoint = receiver
	returning.fuel = hydrogen_fuel
	returning.phoron_fuel = phoron_fuel
	var/atom/movable/returning_cargo = new payload_type(returning)
	TEST_ASSERT(receiver.launch_drop(zone, null), "The receiver could not launch another pod after its one-way delivery.")
	site.forceMove(locate(9, 5, test_z))
	TEST_ASSERT(returning.has_valid_drop_route(), "Losing launch range invalidated a flight already underway.")
	site.generic_waypoints = list()
	returning.arrival_time = world.time
	returning.process(1)
	TEST_ASSERT_EQUAL(returning.pod_state, SUPPLY_POD_RECOVERY_PENDING, "Removing the destination landing zone did not start recovery.")
	TEST_ASSERT_NULL(returning.drop_target, "Recovery retained the cancelled drop target.")
	returning.arrival_time = world.time
	returning.process(1)
	returning.arrival_time = world.time
	returning.process(1)
	TEST_ASSERT_EQUAL(returning.current_endpoint, receiver, "The failed drop did not return to its receiver.")
	TEST_ASSERT_EQUAL(returning_cargo.loc, returning, "The failed drop lost its cargo.")
	TEST_ASSERT_EQUAL(receiver.active_pod, returning, "Recovery lost the receiver's pod assignment.")
	qdel(returning_cargo)
	qdel(returning)
	qdel(cargo)
	qdel(pod)
	qdel(computer)
	qdel(receiver)
	qdel(zone)
	qdel(source_nav)
	qdel(shuttle)
	qdel(site)
	qdel(home)
	for(var/turf/source in old_areas)
		source.change_area(footprint, old_areas[source])
	qdel(footprint)
	TEST_PASS("One-way drops respect range and shuttle footprints, unload without a pad, free the receiver, and recover failed deliveries.")
	return TRUE

/datum/unit_test/supply_pod_beacon_delivery
	name = "CARGO: Pods target remote fixed bluespace beacons and recover from lost or blocked targets"
	groups = list("map", "overmap")
	var/pod_type = /obj/structure/supply_pod
	var/payload_type = /obj/item

/datum/unit_test/supply_pod_beacon_delivery/personnel
	name = "CARGO: Personnel pods deliver passengers to remote fixed bluespace beacons"
	pod_type = /obj/structure/supply_pod/personnel
	payload_type = /mob/living/carbon/human

/datum/unit_test/supply_pod_beacon_delivery/start_test()
	var/test_z = get_supply_test_z()
	var/target_z = get_supply_test_z("beacons")
	var/obj/effect/overmap/visitable/supply_drop_test/home = new(locate(5, 5, test_z))
	var/obj/effect/overmap/visitable/supply_drop_test/site = new(locate(6, 5, test_z))
	home.map_z = list(test_z)
	site.map_z = list(target_z)
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/receiver = new(locate(8, 8, test_z))
	receiver.test_home = home
	receiver.test_site = site
	var/obj/structure/machinery/bluespace_beacon/local_beacon = new(locate(12, 12, test_z))
	TEST_ASSERT(!receiver.can_target_drop_beacon(local_beacon), "A beacon on the sending z-level was accepted.")
	var/obj/item/radio/beacon/portable_beacon = new(locate(12, 12, target_z))
	TEST_ASSERT(!receiver.is_valid_drop_target(portable_beacon), "A portable radio beacon was accepted as a fixed pod destination.")
	var/obj/structure/machinery/bluespace_beacon/beacon = new(locate(14, 14, target_z))
	TEST_ASSERT(receiver.can_target_drop_beacon(beacon), "A fixed beacon on an adjacent site's separate z-level was rejected.")
	receiver.test_site = home
	TEST_ASSERT(!receiver.can_target_drop_beacon(beacon), "A beacon on another deck of the sending ship was accepted.")
	receiver.test_site = site
	site.forceMove(locate(7, 5, test_z))
	TEST_ASSERT(!receiver.can_target_drop_beacon(beacon), "A beacon more than one overmap tile away was accepted.")
	site.forceMove(locate(6, 5, test_z))
	beacon.stat |= BROKEN
	TEST_ASSERT(!receiver.can_target_drop_beacon(beacon), "A broken beacon was accepted.")
	beacon.stat &= ~BROKEN
	qdel(beacon.beacon)
	TEST_ASSERT(!receiver.can_target_drop_beacon(beacon), "A fixed beacon without its teleporter signal was accepted.")
	beacon.beacon = new /obj/item/radio/beacon/fixed(get_turf(beacon))
	var/list/data = receiver.get_control_data(null)
	var/list/beacons = data["drop_beacons"]
	TEST_ASSERT_EQUAL(length(beacons), 1, "The receiver did not list exactly its eligible remote fixed beacon.")
	var/list/beacon_data = beacons[1]
	TEST_ASSERT_EQUAL(beacon_data["ref"], REF(beacon), "The receiver advertised a different beacon.")
	// The Intrepid's fixed beacon is inside a registered shuttle area.
	var/area/beacon_area = get_area(beacon)
	SSshuttle.shuttle_areas |= beacon_area
	TEST_ASSERT(!can_land_supply_pod(get_turf(beacon)), "Untargeted shuttle-zone drops were allowed inside another shuttle.")
	var/list/candidates = get_supply_drop_turfs(beacon, null)
	TEST_ASSERT_EQUAL(length(candidates), 25, "The beacon did not provide its full five-by-five landing region.")
	TEST_ASSERT(get_turf(beacon) in candidates, "The beacon's own clear tile was excluded from its landing region.")
	for(var/turf/target in candidates)
		TEST_ASSERT(target.z == beacon.z && get_dist(beacon, target) <= 2, "The beacon offered a turf more than two tiles away.")
	var/turf/dense_ground = get_step(beacon, NORTH)
	dense_ground.density = TRUE
	var/list/clear_candidates = get_supply_drop_turfs(beacon, null)
	TEST_ASSERT(!(dense_ground in clear_candidates), "The beacon offered a dense turf as a landing spot.")
	dense_ground.density = FALSE
	var/obj/structure/closet/crate/obstruction = new(get_turf(beacon))
	clear_candidates = get_supply_drop_turfs(beacon, null)
	TEST_ASSERT_EQUAL(length(clear_candidates), 24, "Blocking one beacon-region tile blocked the remaining clear tiles.")
	TEST_ASSERT(!(get_turf(beacon) in clear_candidates), "The beacon offered a tile occupied by a dense object.")
	qdel(obstruction)

	var/obj/structure/supply_pod/pod = new pod_type(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_PER_FLIGHT
	var/atom/movable/payload = new payload_type(pod)
	var/list/obstructions = list()
	for(var/turf/target in candidates)
		obstructions += new /obj/structure/closet/crate(target)
	TEST_ASSERT(!receiver.launch_drop(beacon, null), "The pod departed for a fully obstructed beacon region.")
	TEST_ASSERT_EQUAL(pod.get_remaining_flights(), 1, "A refused beacon drop consumed fuel.")
	QDEL_LIST(obstructions)
	var/obj/structure/machinery/supply_console/computer = new(receiver.get_console_turf())
	TEST_ASSERT(computer.schedule_launch(receiver, "drop", list("ref" = REF(beacon)), null), "A beacon delivery could not be scheduled.")
	site.forceMove(locate(8, 5, test_z))
	pod.scheduled_launch_time = -1
	TEST_ASSERT(!pod.complete_scheduled_launch(), "The delayed delivery launched after its beacon moved out of range.")
	TEST_ASSERT_EQUAL(pod.get_remaining_flights(), 1, "An invalidated delayed beacon delivery consumed fuel.")
	TEST_ASSERT(!receiver.busy, "The cancelled beacon delivery left its dock busy.")
	site.forceMove(locate(6, 5, test_z))
	TEST_ASSERT(receiver.launch_drop(beacon, null), "The pod could not depart for an eligible beacon.")
	for(var/turf/target in candidates)
		var/obj/structure/closet/crate/blocker = new(target)
		blocker.anchored = TRUE
		obstructions += blocker
	pod.arrival_time = world.time
	pod.process(1)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_RECOVERY_PENDING, "A fully obstructed beacon region did not initiate recovery.")
	QDEL_LIST(obstructions)
	pod.arrival_time = world.time
	pod.process(1)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, receiver, "A failed beacon delivery did not return home.")
	TEST_ASSERT_EQUAL(payload.loc, pod, "Recovery lost the beacon delivery's payload.")

	pod.fuel = SUPPLY_POD_FUEL_PER_FLIGHT
	TEST_ASSERT(receiver.launch_drop(beacon, null), "The recovered pod could not depart again.")
	qdel(beacon)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_RECOVERY_PENDING, "Deleting the destination beacon did not initiate recovery.")
	pod.arrival_time = world.time
	pod.process(1)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, receiver, "Deleting the beacon stranded the pod away from home.")

	beacon = new(locate(14, 14, target_z))
	pod.fuel = SUPPLY_POD_FUEL_PER_FLIGHT
	TEST_ASSERT(computer.schedule_launch(receiver, "drop", list("ref" = REF(beacon)), null), "The final beacon delivery could not be scheduled.")
	pod.scheduled_launch_time = -1
	TEST_ASSERT(pod.complete_scheduled_launch(), "The scheduled beacon delivery did not depart.")
	site.forceMove(locate(9, 5, test_z))
	pod.warn_arrival()
	TEST_ASSERT(pod.has_valid_drop_route(), "A beacon moving out of launch range cancelled its accepted delivery.")
	var/turf/original_landing_turf = pod.drop_landing_turf
	obstruction = new(original_landing_turf)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_ARRIVING, "The pod did not descend toward its accepted beacon landing tile.")
	TEST_ASSERT(pod.z == beacon.z && get_dist(pod, beacon) <= 2, "The pod descended more than two tiles from its beacon.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "The beacon delivery did not finish landing.")
	TEST_ASSERT_EQUAL(pod.loc, original_landing_turf, "A loose crate diverted the pod from its beacon landing tile.")
	TEST_ASSERT(obstruction.loc != original_landing_turf, "The beacon delivery did not shove its loose obstacle aside.")
	TEST_ASSERT(pod.one_way_delivery && !pod.owning_receiver && !receiver.active_pod, "A completed beacon delivery did not release its shipboard dock.")
	TEST_ASSERT_EQUAL(payload.loc, pod, "The successful beacon delivery lost its payload.")
	TEST_ASSERT_EQUAL(pod.get_fuel_amount(), 0, "The beacon delivery did not consume exactly one flight's fuel.")
	pod.open_pod(null)
	TEST_ASSERT(pod.open, "The delivered pod could not be opened inside the shuttle.")
	TEST_ASSERT(isturf(payload.loc) && get_area(payload) == beacon_area, "The delivery could not unload its payload inside the target shuttle.")
	qdel(obstruction)
	SSshuttle.shuttle_areas -= beacon_area
	qdel(payload)
	qdel(pod)
	qdel(computer)
	qdel(receiver)
	qdel(beacon)
	TEST_ASSERT(!(beacon in GLOB.bluespace_beacons), "The destroyed beacon remained available as a pod target.")
	qdel(local_beacon)
	qdel(portable_beacon)
	qdel(site)
	qdel(home)
	TEST_PASS("Beacon deliveries choose clear ground within two tiles, avoid late obstructions, and preserve payloads on recovery.")
	return TRUE

/datum/unit_test/personnel_pod_boarding
	name = "CARGO: Personnel pods board people directly, reject loose cargo, and preserve passengers"
	groups = list("map", "overmap")

/datum/unit_test/personnel_pod_boarding/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the personnel boarding test.")
	var/turf/pod_turf = locate(8, 8, test_z)
	var/obj/structure/supply_pod/personnel/pod = new(pod_turf)
	var/mob/living/carbon/human/first = new(get_step(pod_turf, SOUTH))
	var/mob/living/carbon/human/second = new(get_step(pod_turf, EAST))
	var/mob/living/carbon/human/third = new(get_step(pod_turf, WEST))
	var/obj/item/carried_equipment = new(first)
	TEST_ASSERT(pod.board_person(first, first), "A person could not board by interacting with the pod.")
	TEST_ASSERT_EQUAL(first.loc, pod, "Boarding did not move the person into the cabin.")
	TEST_ASSERT_EQUAL(pod.icon_state, "transport_pod", "An occupied personnel pod does not use its closed sprite.")
	TEST_ASSERT(pod.can_launch_payload(null), "A passenger's carried equipment prevented launch.")
	TEST_ASSERT(pod.board_person(second, second), "The second passenger could not board.")
	TEST_ASSERT(!pod.board_person(third, third), "The pod allowed more than two passengers.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 2, "The pod did not count its occupied seats.")
	var/examine_text = jointext(pod.get_examine_text(third, 1, TRUE), "\n")
	TEST_ASSERT(findtext(examine_text, "examine_passenger=[REF(first)]") && findtext(examine_text, "examine_passenger=[REF(second)]"), "The pod's examine text does not link to both passengers.")
	TEST_ASSERT(pod.eject_person(first), "The first passenger could not leave the docked pod.")
	TEST_ASSERT(!pod.open && pod.density, "The cabin opened while another passenger remained inside.")
	TEST_ASSERT_EQUAL(pod.icon_state, "transport_pod", "The pod used its open sprite with a passenger still inside.")
	examine_text = jointext(pod.get_examine_text(third, 1, TRUE), "\n")
	TEST_ASSERT(!findtext(examine_text, "examine_passenger=[REF(first)]"), "The pod still lists a passenger who has left.")
	third.a_intent = I_GRAB
	pod.attack_hand(third)
	TEST_ASSERT_EQUAL(second.loc, pod_turf, "Grab intent did not remove the remaining passenger.")
	TEST_ASSERT(pod.open && !pod.density, "The empty cabin did not open after its last passenger left.")
	TEST_ASSERT_EQUAL(pod.icon_state, "transport_pod_open", "The empty personnel pod does not use its open sprite.")
	TEST_ASSERT(pod.board_person(first, first) && pod.board_person(second, second), "Passengers could not board again after being removed.")
	TEST_ASSERT(pod.close_pod(null), "The personnel pod's biological lock prevented it from closing.")
	TEST_ASSERT(!pod.load_from_endpoint(null, third), "The personnel pod used bulk cargo loading.")
	var/obj/item/loose_cargo = new(pod)
	TEST_ASSERT(!pod.can_launch_payload(null), "The personnel pod accepted loose cargo.")
	qdel(loose_cargo)
	var/obj/structure/supply_pod/cargo_pod = new(get_step(pod_turf, NORTH))
	third.forceMove(cargo_pod)
	TEST_ASSERT(!cargo_pod.can_launch_payload(null), "The cargo pod lost its prohibition on carrying people.")
	third.forceMove(get_step(pod_turf, WEST))

	pod.remember_recovery_turf(pod_turf)
	pod.pod_state = SUPPLY_POD_IN_TRANSIT
	pod.moveToNullspace()
	TEST_ASSERT_NULL(get_area(first), "The passenger status test did not enter unmapped transit.")
	var/list/passenger_status = first.get_status_tab_items()
	TEST_ASSERT(islist(passenger_status), "The passenger's status panel failed while the pod had no mapped area.")
	TEST_ASSERT("Intent: [first.a_intent]" in passenger_status, "The passenger status panel stopped updating during transit.")
	TEST_ASSERT(pod.enter_transit(), "The pod could not recover a mapped transit location from its saved origin.")
	TEST_ASSERT_EQUAL(get_area(first), get_area(pod_turf), "The passenger did not retain the origin's mapped area during transit.")
	TEST_ASSERT(!pod.eject_person(first), "A passenger could leave the pod during flight.")
	TEST_ASSERT(!pod.open_pod(null), "The cabin could be opened during transit.")
	TEST_ASSERT_EQUAL(first.loc, pod, "A refused exit removed the passenger from the cabin.")
	var/datum/gas_mixture/air = pod.return_air_for_internal_lifeform(first)
	TEST_ASSERT_NOTNULL(air, "The personnel pod had no breathing air while in nullspace.")
	TEST_ASSERT(air.get_gas(GAS_OXYGEN) > 0, "The pod's cabin had no oxygen.")
	TEST_ASSERT_EQUAL(air.temperature, T20C, "The pod's cabin air was not at a safe temperature.")
	first.breathe()
	TEST_ASSERT_EQUAL(first.getOxyLoss(), 0, "The passenger could not breathe inside the pod during transit.")
	qdel(pod)
	TEST_ASSERT(!QDELETED(first) && !QDELETED(second), "Deleting the pod deleted its passengers.")
	TEST_ASSERT_EQUAL(first.loc, pod_turf, "Deleting the pod did not release a passenger at the fallback turf.")
	TEST_ASSERT_EQUAL(second.loc, pod_turf, "Deleting the pod lost its second passenger.")
	TEST_ASSERT_EQUAL(carried_equipment.loc, first, "The passenger lost their equipment during rescue.")
	qdel(cargo_pod)
	qdel(first)
	qdel(second)
	qdel(third)
	TEST_PASS("Personnel pods carry two people with equipment, reject cargo, provide breathing air, and release passengers on destruction.")
	return TRUE

/mob/living/atom_say_test_listener/supply_pod/finish_say_message(datum/say_message/msg)
	return

/datum/unit_test/personnel_pod_speech
	name = "CARGO: Airborne personnel pods contain local speech but preserve radio communication"
	groups = list("map", "overmap", "speech")

/datum/unit_test/personnel_pod_speech/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the pod speech test.")
	var/turf/location = locate(8, 8, test_z)
	var/obj/structure/supply_pod/personnel/pod = new(location)
	var/mob/living/atom_say_test_listener/supply_pod/speaker = new(pod)
	var/mob/living/atom_say_test_listener/supply_pod/passenger = new(pod)
	var/mob/living/atom_say_test_listener/supply_pod/outsider = new(get_step(location, EAST))
	var/obj/atom_say_test_receiver/microphone = new(location)
	speaker.add_language(LANGUAGE_TCB)
	passenger.add_language(LANGUAGE_TCB)
	outsider.add_language(LANGUAGE_TCB)
	var/datum/say_message/message = speaker.build_say_message("Docked cabin speech", GLOB.all_languages[LANGUAGE_TCB])
	message.message_range = 1
	TEST_ASSERT(speaker.send_speech(message, list(), 0), "The docked passenger could not speak.")
	TEST_ASSERT_EQUAL(length(outsider.messages), 1, "The docked pod unexpectedly blocked local speech.")
	for(var/flight_state in list(SUPPLY_POD_LAUNCHING, SUPPLY_POD_IN_TRANSIT, SUPPLY_POD_ARRIVING, SUPPLY_POD_RECOVERY_PENDING))
		pod.pod_state = flight_state
		speaker.messages.Cut()
		passenger.messages.Cut()
		outsider.messages.Cut()
		microphone.received = 0
		message = speaker.build_say_message("Sealed cabin speech", GLOB.all_languages[LANGUAGE_TCB])
		message.message_range = 1
		TEST_ASSERT(speaker.send_speech(message, list(), 0), "An airborne passenger could not speak inside the cabin.")
		TEST_ASSERT_EQUAL(length(passenger.messages), 1, "The other passenger could not hear speech inside the same pod.")
		TEST_ASSERT_EQUAL(length(outsider.messages), 0, "Speech escaped the airborne pod.")
		TEST_ASSERT_EQUAL(microphone.received, 0, "An outside microphone picked up speech from the airborne pod.")
		passenger.messages.Cut()
		message = outsider.build_say_message("Outside cabin speech", GLOB.all_languages[LANGUAGE_TCB])
		message.message_range = 1
		TEST_ASSERT(outsider.send_speech(message, list(), 0), "The outside speaker could not speak.")
		TEST_ASSERT_EQUAL(length(passenger.messages), 0, "Outside local speech entered the airborne pod.")
		message = speaker.build_say_message("Radio transmission", GLOB.all_languages[LANGUAGE_TCB])
		message.say_mode = SAYMODE_RADIO
		TEST_ASSERT(outsider.get_clarity(message, FALSE) != CLARITY_NONE, "The sealed cabin also blocked radio speech.")
	pod.pod_state = SUPPLY_POD_DOCKED
	TEST_ASSERT(outsider.can_receive_local_speech(speaker), "Touchdown did not restore local speech propagation.")
	qdel(pod)
	qdel(speaker)
	qdel(passenger)
	qdel(outsider)
	qdel(microphone)
	TEST_PASS("Local speech stays inside an airborne pod, including launch/descent/recovery, while passengers retain radio communication.")
	return TRUE

/datum/unit_test/personnel_pod_internal_mobs
	name = "CARGO: Personnel pods allow installed brains, carried positronics, and carried nymphs without extra seats"
	groups = list("map", "overmap")

/datum/unit_test/personnel_pod_internal_mobs/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the internal passenger test.")
	var/turf/pod_turf = locate(8, 8, test_z)
	var/obj/structure/supply_pod/personnel/pod = new(pod_turf)
	var/mob/living/carbon/human/ipc = new(get_step(pod_turf, SOUTH), SPECIES_IPC_G1)
	var/obj/item/organ/internal/machine/posibrain/brain = ipc.internal_organs_by_name[BP_BRAIN]
	TEST_ASSERT(istype(brain), "The G1 passenger did not receive a positronic brain.")
	TEST_ASSERT_NOTNULL(brain.stored_mmi?.brainmob, "The G1 passenger has no internal MMI brain mob.")
	TEST_ASSERT(pod.board_person(ipc, ipc), "The G1 passenger could not board.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 1, "The G1's brain occupied an extra seat.")
	TEST_ASSERT(length(pod.get_all_contents_of_type(/mob/living)) > 1, "The regression fixture did not include the G1's nested brain mob.")
	TEST_ASSERT(pod.can_launch_payload(null), "The G1's installed positronic brain prevented launch.")
	var/obj/item/mmi/digital/posibrain/carried_brain = new(ipc)
	TEST_ASSERT(ipc.put_in_hands(carried_brain), "The IPC could not hold the positronic brain.")
	TEST_ASSERT(pod.can_launch_payload(null), "A carried positronic brain prevented the passenger from launching.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 1, "A carried positronic brain occupied a passenger slot.")
	qdel(carried_brain)
	var/obj/item/mmi/digital/posibrain/loose_brain = new(pod)
	TEST_ASSERT(!pod.can_launch_payload(null), "A loose positronic brain bypassed the requirement to be carried.")
	qdel(loose_brain)
	var/obj/item/holder/diona/held_nymph = new(ipc)
	var/mob/living/carbon/alien/diona/nymph = new(held_nymph)
	held_nymph.contained = nymph
	TEST_ASSERT(ipc.put_in_hands(held_nymph), "The IPC could not hold the nymph.")
	TEST_ASSERT(pod.can_launch_payload(null), "A nymph carried in a holder prevented launch.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 1, "A carried nymph occupied a passenger slot.")
	nymph.forceMove(pod)
	TEST_ASSERT(!pod.can_launch_payload(null), "A loose nymph bypassed the requirement to be carried.")
	nymph.forceMove(held_nymph)
	qdel(held_nymph)
	TEST_ASSERT_NULL(held_nymph.loc, "Deleting the nymph holder did not complete its parent cleanup.")
	TEST_ASSERT(!QDELETED(nymph) && nymph.loc == ipc, "Deleting the nymph holder did not safely release its living occupant.")
	qdel(nymph)
	var/mob/living/carbon/human/carried_person = new(ipc)
	TEST_ASSERT(!pod.can_launch_payload(null), "A carried person bypassed the separate-seat requirement.")
	qdel(carried_person)
	var/mob/living/carbon/human/gestalt = new(get_step(pod_turf, EAST), SPECIES_DIONA)
	gestalt.topup_nymphs()
	TEST_ASSERT(length(gestalt.get_all_contents_of_type(/mob/living)) > 1, "The gestalt passenger has no constituent nymphs.")
	TEST_ASSERT(pod.board_person(gestalt, gestalt), "The gestalt passenger could not board.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 2, "The body components changed the number of seated passengers.")
	TEST_ASSERT(pod.can_launch_payload(null), "The gestalt's own nymphs prevented launch.")
	var/mob/living/carbon/alien/diona/foreign_nymph = new(gestalt)
	TEST_ASSERT(pod.can_launch_payload(null), "A carried foreign nymph prevented launch.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 2, "A carried foreign nymph occupied a third passenger slot.")
	qdel(foreign_nymph)
	qdel(pod)
	qdel(ipc)
	qdel(gestalt)
	TEST_PASS("Installed brains, carried positronics, and carried nymphs do not occupy seats; loose cargo and hidden people remain rejected.")
	return TRUE

/datum/unit_test/personnel_pod_mechs
	name = "CARGO: A mech fills the personnel pod and carries all its internal occupants without extra slots"
	groups = list("map", "overmap")

/datum/unit_test/personnel_pod_mechs/start_test()
	var/test_z = get_supply_test_z()
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/personnel/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/mob/living/carbon/human/passenger = new(locate(7, 8, test_z))
	TEST_ASSERT(pod.board_person(passenger, passenger), "The human passenger could not board.")
	var/obj/structure/machinery/supply_console/computer = new(receiver.get_console_turf())
	TEST_ASSERT(computer.schedule_launch(receiver, "send", list(), null), "The launch could not be scheduled.")
	var/mob/living/heavy_vehicle/premade/ripley/mech = new(locate(8, 7, test_z))
	var/mob/living/carbon/human/pilot = new(locate(8, 6, test_z), SPECIES_IPC_G1)
	mech.hatch_closed = FALSE
	TEST_ASSERT(mech.enter(pilot, TRUE), "The IPC pilot could not enter the test mech.")
	var/obj/item/mmi/digital/posibrain/carried_brain = new(pilot)
	TEST_ASSERT(pilot.put_in_hands(carried_brain), "The mech pilot could not hold the positronic brain.")
	var/obj/item/holder/diona/held_nymph = new(pilot)
	var/mob/living/carbon/alien/diona/nymph = new(held_nymph)
	held_nymph.contained = nymph
	TEST_ASSERT(pilot.put_in_hands(held_nymph), "The mech pilot could not hold the nymph.")
	mech.Move(get_turf(pod), NORTH)
	TEST_ASSERT(mech.loc != pod, "A mech boarded a pod that already held a human passenger.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 1, "A rejected mech changed the occupied pod's capacity.")
	TEST_ASSERT(pod.eject_person(passenger), "The human could not leave during the countdown.")
	passenger.forceMove(locate(7, 8, test_z))
	mech.Move(get_turf(pod), NORTH)
	TEST_ASSERT_EQUAL(mech.loc, pod, "The mech did not board the empty pod during its countdown.")
	TEST_ASSERT_EQUAL(pilot.loc, mech, "Boarding the pod removed the mech's pilot.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 2, "The mech did not occupy both passenger slots.")
	TEST_ASSERT(pod.can_launch_payload(null), "A legitimate mech pilot or their carried companions prevented launch.")
	var/examine_text = jointext(pod.get_examine_text(passenger, 1, TRUE), "\n")
	TEST_ASSERT(findtext(examine_text, "examine_passenger=[REF(mech)]"), "The pod's examine text did not list its mech passenger.")
	var/obj/item/storage/backpack/compartment = new(mech)
	var/mob/living/carbon/human/inside_passenger = new(compartment)
	TEST_ASSERT(pod.can_launch_payload(null), "An additional person inside a mech compartment prevented launch.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 2, "The mech's internal passenger was counted separately.")
	TEST_ASSERT(!pod.board_person(passenger, passenger), "A human could board alongside a mech that fills the pod.")
	passenger.forceMove(pod)
	TEST_ASSERT(!pod.can_launch_payload(null), "A forced human passenger outside the mech bypassed its full capacity.")
	passenger.forceMove(locate(7, 8, test_z))
	var/mob/living/heavy_vehicle/premade/ripley/second_mech = new(locate(9, 8, test_z))
	second_mech.Move(get_turf(pod), WEST)
	TEST_ASSERT(second_mech.loc != pod, "A full pod admitted another mech.")
	pod.scheduled_launch_time = -1
	TEST_ASSERT(pod.complete_scheduled_launch(), "The pod could not launch with a mech and its internal occupants.")
	mech.relaymove(pilot, NORTH)
	TEST_ASSERT_EQUAL(mech.loc, pod, "The pilot drove the mech out of an airborne pod.")
	TEST_ASSERT(!mech.Move(get_turf(receiver), SOUTH), "Direct movement escaped the airborne pod.")
	mech.eject(pilot, TRUE)
	TEST_ASSERT_EQUAL(pilot.loc, mech, "The pilot ejected through an airborne pod.")
	TEST_ASSERT_EQUAL(get_area(pilot), get_area(receiver), "The mech pilot lost their mapped transit area.")
	pod.arrival_time = world.time
	pod.process(1)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, platform, "The mech pod did not land at its destination.")
	TEST_ASSERT_EQUAL(pilot.loc, mech, "Landing removed the pilot from the mech.")
	TEST_ASSERT_EQUAL(inside_passenger.loc, compartment, "The mech's internal passenger was lost during transit.")
	mech.relaymove(pilot, NORTH)
	TEST_ASSERT_EQUAL(mech.loc, get_turf(platform), "The pilot could not leave the docked pod with their mech.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 0, "The departing mech did not release both passenger slots.")
	TEST_ASSERT(pod.open && !pod.density, "The emptied personnel pod did not reopen.")
	inside_passenger.forceMove(get_turf(platform))
	qdel(compartment)
	TEST_ASSERT(pod.board_mech(mech), "The mech could not board again while docked.")
	pod.pod_state = SUPPLY_POD_IN_TRANSIT
	qdel(mech)
	TEST_ASSERT(!QDELETED(pilot) && pilot.loc == pod, "Destroying a contained mech lost its pilot or ejected them outside the airborne pod.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 1, "The destroyed mech did not release its slot to its surviving pilot.")
	pod.pod_state = SUPPLY_POD_DOCKED
	second_mech.forceMove(get_step(platform, EAST))
	TEST_ASSERT(!pod.board_mech(second_mech), "Another mech boarded alongside the surviving human pilot.")
	TEST_ASSERT(pod.eject_person(pilot), "The surviving pilot could not leave the pod.")
	TEST_ASSERT(pod.board_mech(second_mech), "Another mech could not board after the pod was emptied.")
	qdel(pod)
	TEST_ASSERT(!QDELETED(second_mech) && !QDELETED(pilot), "Deleting the pod destroyed its mech or passenger.")
	TEST_ASSERT_EQUAL(second_mech.loc, get_turf(platform), "Deleting the pod did not release its mech.")
	TEST_ASSERT_EQUAL(pilot.loc, get_turf(platform), "Deleting the pod did not release its surviving passenger.")
	qdel(nymph)
	qdel(held_nymph)
	qdel(carried_brain)
	qdel(mech)
	qdel(second_mech)
	qdel(pilot)
	qdel(inside_passenger)
	qdel(passenger)
	qdel(computer)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("A mech requires an empty pod, fills both slots, and carries every internal occupant without counting them separately.")
	return TRUE

/datum/unit_test/personnel_pod_pad_transfer
	name = "CARGO: Personnel pods carry passengers between pads and allow departure after touchdown"
	groups = list("map", "overmap")

/datum/unit_test/personnel_pod_pad_transfer/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the personnel transfer test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/personnel/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	pod.fuel = SUPPLY_POD_FUEL_CAPACITY
	var/mob/living/carbon/human/passenger = new(get_step(receiver, SOUTH))
	TEST_ASSERT(pod.board_person(passenger, passenger), "The passenger could not board.")
	var/list/control_data = receiver.get_control_data(null)
	TEST_ASSERT(control_data["pod_personnel"], "The computer did not identify its personnel pod.")
	TEST_ASSERT_EQUAL(control_data["pod_capacity"], 1, "The computer did not report the seated passenger.")
	TEST_ASSERT(receiver.launch_pod(receiver, platform, null), "The biological safety check blocked a valid personnel transfer.")
	TEST_ASSERT_EQUAL(get_area(passenger), get_area(receiver), "Launching removed the passenger's mapped area.")
	var/obj/effect/supply_pod_transit/original_container = pod.transit_container
	qdel(original_container)
	TEST_ASSERT(!QDELETED(pod) && !QDELETED(passenger), "Deleting the transit container deleted its pod or passenger.")
	TEST_ASSERT(pod.transit_container && pod.transit_container != original_container, "Deleting the transit container did not provide a replacement.")
	TEST_ASSERT_EQUAL(get_area(passenger), get_area(receiver), "Replacing a transit container lost the passenger's mapped area.")
	var/obj/effect/supply_pod_transit/replacement_container = pod.transit_container
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT(!pod.eject_person(passenger), "The passenger could exit before the descent finished.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(passenger.loc, pod, "The passenger was not transported inside the pod.")
	TEST_ASSERT_EQUAL(pod.current_endpoint, platform, "The personnel pod did not dock at the destination.")
	TEST_ASSERT_NULL(pod.transit_container, "The landed pod retained a transit container.")
	TEST_ASSERT(QDELETED(replacement_container), "Landing left the mapped transit container behind.")
	TEST_ASSERT_EQUAL(passenger.getBruteLoss(), 0, "Touchdown damaged the person inside the cabin.")
	pod.relaymove(passenger, NORTH)
	TEST_ASSERT_EQUAL(passenger.loc, get_turf(platform), "The passenger could not leave by moving after touchdown.")
	TEST_ASSERT_EQUAL(pod.get_used_capacity(), 0, "An exited passenger still occupied a seat.")
	qdel(passenger)
	qdel(pod)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Personnel pods use normal pad transfers and keep passengers aboard until touchdown.")
	return TRUE

/datum/unit_test/supply_pod_salvage
	name = "CARGO: Empty docked pods salvage half their construction cost without losing payloads"
	groups = list("map", "overmap")
	var/one_way_delivery = FALSE

/datum/unit_test/supply_pod_salvage/one_way
	name = "CARGO: Empty one-way pods salvage half their construction cost without losing payloads"
	one_way_delivery = TRUE

/datum/unit_test/supply_pod_salvage/start_test()
	var/test_z = get_supply_test_z()
	TEST_ASSERT(test_z, "Could not prepare a test floor for the pod salvage test.")
	var/turf/pod_turf = locate(8, 8, test_z)
	for(var/pod_type in list(/obj/structure/supply_pod, /obj/structure/supply_pod/personnel))
		for(var/construction_cost in list(SUPPLY_POD_METAL_COST, 12))
			var/obj/structure/supply_pod/pod = new pod_type(pod_turf)
			pod.construction_metal_cost = construction_cost
			pod.one_way_delivery = one_way_delivery
			TEST_ASSERT(pod.can_salvage(), "An empty landed pod was not eligible for disassembly.")
			var/atom/movable/payload
			if(istype(pod, /obj/structure/supply_pod/personnel))
				payload = new /mob/living/carbon/human(pod)
			else
				payload = new /obj/item(pod)
			TEST_ASSERT(!pod.salvage_pod(null), "An occupied or loaded pod could be cut apart.")
			TEST_ASSERT(!QDELETED(payload) && payload.loc == pod, "Refused salvage lost the pod's payload.")
			payload.forceMove(pod_turf)
			qdel(payload)
			pod.pod_state = SUPPLY_POD_ARRIVING
			TEST_ASSERT(!pod.salvage_pod(null), "A pod could be salvaged before touchdown.")
			pod.pod_state = SUPPLY_POD_DOCKED
			var/list/existing_steel = list()
			for(var/obj/item/stack/material/steel/stack in pod_turf)
				existing_steel += stack
			TEST_ASSERT(pod.salvage_pod(null), "An empty landed pod could not be salvaged.")
			TEST_ASSERT(QDELETED(pod), "Salvage left the pod available for another refund.")
			var/recovered_sheets = 0
			for(var/obj/item/stack/material/steel/stack in pod_turf)
				if(!(stack in existing_steel))
					recovered_sheets += stack.amount
					qdel(stack)
			TEST_ASSERT_EQUAL(recovered_sheets, FLOOR(construction_cost / 2, 1), "The pod did not return half its recorded construction cost, rounded down, in steel.")
	TEST_PASS("Empty landed cargo and personnel pods return half their recorded steel cost while occupied and airborne pods remain protected.")
	return TRUE
