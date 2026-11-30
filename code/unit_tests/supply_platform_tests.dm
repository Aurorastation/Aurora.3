/datum/unit_test/supply_pad_computer_lifecycle
	name = "CARGO: Supply pads and their computers are independent linked objects"
	groups = list("map", "overmap")

/datum/unit_test/supply_pad_computer_lifecycle/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the supply pad test.")
	var/turf/landing_turf = locate(8, 8, test_z)
	TEST_ASSERT_NOTNULL(landing_turf, "Could not locate a turf for the supply pad test.")
	var/obj/structure/machinery/supply_endpoint/platform/pad = new(landing_turf)
	var/turf/computer_turf = locate(9, 7, test_z)
	TEST_ASSERT_EQUAL(pad.get_docking_turf(), landing_turf, "The pad's landing position is not its own tile.")
	TEST_ASSERT_EQUAL(pad.get_console_turf(), computer_turf, "The computer is not at the southeast corner of the pad.")
	TEST_ASSERT_NULL(pad.linked_console, "A standalone pad created a computer of its own.")
	TEST_ASSERT_EQUAL(length(pad.get_loading_turfs()), 9, "The landing pad does not have a 3x3 loading area.")
	TEST_ASSERT_EQUAL(length(pad.platform_tiles) + 1, 9, "The pad and its surrounding grating do not form nine tiles.")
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
	TEST_PASS("Pads and computers link in either spawn order, reject competing controllers, and survive each other's deletion.")
	return TRUE

/datum/unit_test/supply_pad_deployment_kits
	name = "CARGO: Both supply pad packs deploy the selected pad and its separate computer"
	groups = list("map", "overmap")

/datum/unit_test/supply_pad_deployment_kits/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the supply pack test.")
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

// Keep transfer tests independent of map power, sector positions, and radio announcements.
/obj/structure/machinery/supply_endpoint/receiver/transfer_test
	requires_external_power = FALSE
	var/arrival_warnings = 0

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/warn_pod_arrival(obj/structure/supply_pod/pod)
	arrival_warnings++

/obj/structure/machinery/supply_endpoint/platform/transfer_test
	var/arrival_warnings = 0

/obj/structure/machinery/supply_endpoint/platform/transfer_test/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	return TRUE

/obj/structure/machinery/supply_endpoint/platform/transfer_test/warn_pod_arrival(obj/structure/supply_pod/pod)
	arrival_warnings++

/datum/unit_test/supply_pod_transfer
	name = "CARGO: Supply pods leave the map, warn of arrival, and retain their cargo"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_transfer/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the supply transfer test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/machinery/supply_console/computer = new(platform.get_console_turf())
	TEST_ASSERT(!computer.landing_alarm.on, "The landing beacon started on without an incoming pod.")
	var/obj/structure/supply_pod/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	var/obj/item/cargo = new(pod)

	TEST_ASSERT(pod.begin_transit(receiver, platform), "A docked pod could not begin transit.")
	TEST_ASSERT_NULL(pod.loc, "The pod remained on the map during transit.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Departure removed the pod's cargo.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_LAUNCHING, "The departure skipped its launch phase.")
	TEST_ASSERT_NOTNULL(pod.launch_visual, "Departure did not create the takeoff visual.")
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
	TEST_ASSERT(receiver.busy && platform.busy, "The controls were released before touchdown.")
	TEST_ASSERT(computer.landing_alarm.on, "The landing beacon stopped before touchdown.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, platform, "The pod failed to dock at its destination.")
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

/datum/unit_test/supply_pod_failed_delivery
	name = "CARGO: Failed supply deliveries return or eject their cargo and release the receiver"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_failed_delivery/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the supply recovery test.")
	var/turf/origin_turf = locate(8, 8, test_z)
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(origin_turf)
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/pod = new(origin_turf)
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	var/obj/item/cargo = new(pod)
	var/obj/structure/closet/crate/destination_obstruction = new(get_turf(platform))

	TEST_ASSERT(pod.begin_transit(receiver, platform), "The test pod could not depart.")
	deltimer(pod.launch_timer)
	pod.finish_launch()
	pod.attempt_arrival()
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_RECOVERY_PENDING, "An obstructed destination did not trigger recovery.")
	TEST_ASSERT_EQUAL(pod.transit_destination, receiver, "Recovery did not target the origin.")
	TEST_ASSERT_EQUAL(pod.get_remaining_travel_time(), SUPPLY_POD_RECOVERY_DELAY / (1 SECOND), "Recovery did not reset the countdown.")
	TEST_ASSERT_EQUAL(receiver.arrival_warnings, 1, "Recovery did not warn the origin of the return.")
	TEST_ASSERT_NULL(pod.loc, "The recovering pod appeared on the map before its return.")
	pod.arrival_time = world.time
	pod.process(1)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.current_endpoint, receiver, "The pod did not return to a clear origin.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Recovery lost the cargo.")
	TEST_ASSERT(!receiver.busy && !platform.busy, "Recovery left an endpoint busy.")

	// A blocked origin must release cargo instead of leaving an unusable assigned pod.
	var/obj/structure/closet/crate/origin_obstruction = new(origin_turf)
	TEST_ASSERT(pod.begin_transit(receiver, platform), "The returned pod could not depart again.")
	deltimer(pod.launch_timer)
	pod.finish_launch()
	pod.attempt_arrival()
	pod.attempt_recovery()
	TEST_ASSERT(QDELETED(pod), "A failed emergency landing left a stranded pod.")
	TEST_ASSERT(!QDELETED(cargo), "A failed emergency landing deleted the cargo.")
	TEST_ASSERT_EQUAL(cargo.loc, origin_turf, "The failed recovery did not eject cargo at the origin.")
	TEST_ASSERT_NULL(receiver.active_pod, "The failed recovery prevented the receiver from making a replacement pod.")
	TEST_ASSERT(!receiver.busy && !platform.busy, "The failed recovery left an endpoint busy.")
	qdel(cargo)
	qdel(origin_obstruction)
	qdel(destination_obstruction)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Obstructed deliveries recover to their origin; failed recovery preserves cargo and frees the receiver.")
	return TRUE

/datum/unit_test/supply_pod_touchdown_damage
	name = "CARGO: Supply pod impact damages occupants at touchdown, after the descent"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_touchdown_damage/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the pod impact test.")
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(locate(8, 8, test_z))
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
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
	pod.process(1)
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), 0, "The pod struck a new occupant before the descent finished.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "The pod did not finish landing.")
	TEST_ASSERT(pod.density, "The landed pod did not restore its collision.")
	TEST_ASSERT(victim.getBruteLoss() > 0, "The pod did not injure the person underneath it at touchdown.")
	TEST_ASSERT_EQUAL(escaping.getBruteLoss(), 0, "The pod injured someone who moved clear before touchdown.")
	var/impact_damage = victim.getBruteLoss()
	pod.process(1)
	TEST_ASSERT_EQUAL(victim.getBruteLoss(), impact_damage, "The pod applied impact damage again after docking.")
	qdel(victim)
	qdel(escaping)
	qdel(pod)
	qdel(platform)
	qdel(receiver)
	TEST_PASS("Pod impact occurs once at touchdown and only injures occupants who are still on the landing tile.")
	return TRUE

/datum/unit_test/supply_pod_endpoint_deletion
	name = "CARGO: Removing supply endpoints during launch does not lose cargo or leave transit effects"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_endpoint_deletion/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the endpoint deletion test.")
	var/turf/origin_turf = locate(8, 8, test_z)
	var/obj/structure/machinery/supply_endpoint/receiver/transfer_test/receiver = new(origin_turf)
	var/obj/structure/machinery/supply_endpoint/platform/transfer_test/platform = new(locate(14, 8, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	var/obj/structure/supply_pod/pod = new(origin_turf)
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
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
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the scheduled landing test.")
	receiver = new(locate(8, 20, test_z))
	platform = new(locate(14, 20, test_z))
	TEST_ASSERT(receiver.connect_endpoint(platform, null), "The test endpoints could not connect.")
	pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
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

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/get_drop_site(obj/effect/shuttle_landmark/zone)
	return test_site

/obj/structure/machinery/supply_endpoint/receiver/transfer_test/drop_test/get_drop_shuttles()
	return test_shuttle ? list(test_shuttle) : list()

/datum/unit_test/supply_pod_away_drop
	name = "CARGO: One-way drops use nearby shuttle landing zones and preserve cargo on failed delivery"
	groups = list("map", "overmap")

/datum/unit_test/supply_pod_away_drop/start_test()
	var/test_z = SSatlas.current_map.overmap_z
	TEST_ASSERT(test_z, "An initialized overmap is required for the away drop test.")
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

	var/obj/structure/supply_pod/pod = new(get_turf(receiver))
	receiver.active_pod = pod
	pod.owning_receiver = receiver
	pod.current_endpoint = receiver
	var/obj/item/cargo = new(pod)
	TEST_ASSERT(!receiver.launch_drop(source_nav, null), "An unlisted navpoint was accepted through the launch action.")
	var/list/obstructions = list()
	for(var/turf/target in expected_turfs)
		obstructions += new /obj/structure/closet/crate(target)
	TEST_ASSERT(!receiver.launch_drop(zone, null), "The pod departed for a fully obstructed zone.")
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "A refused drop changed the pod's state.")
	QDEL_LIST(obstructions)
	TEST_ASSERT(receiver.launch_drop(zone, null), "The pod could not depart for an existing clear landing zone.")
	TEST_ASSERT(pod.drop_landing_turf in expected_turfs, "The randomly selected landing tile was outside the zone.")
	TEST_ASSERT_EQUAL(cargo.loc, pod, "Departure lost the delivery's cargo.")
	// Block the selected tile during transit: the pod must find another tile in the same zone.
	var/turf/blocked_target = pod.drop_landing_turf
	var/obj/structure/closet/crate/late_obstruction = new(blocked_target)
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_ARRIVING, "The one-way pod did not begin its landing animation.")
	TEST_ASSERT(pod.loc in expected_turfs, "The pod landed outside the targeted landing zone.")
	TEST_ASSERT(pod.loc != blocked_target, "The pod did not avoid a newly obstructed landing tile.")
	pod.arrival_time = world.time
	pod.process(1)
	TEST_ASSERT_EQUAL(pod.pod_state, SUPPLY_POD_DOCKED, "The one-way pod never touched down.")
	TEST_ASSERT(pod.one_way_delivery, "The delivered pod did not switch to independent unloading.")
	TEST_ASSERT_NULL(pod.owning_receiver, "The one-way delivery still belonged to the receiver.")
	TEST_ASSERT_NULL(receiver.active_pod, "The receiver could not manufacture a replacement after delivery.")
	TEST_ASSERT(!receiver.busy, "The delivery left the receiver busy.")
	pod.open_pod(null)
	TEST_ASSERT(isturf(cargo.loc), "Opening the delivered pod did not unload its cargo.")
	TEST_ASSERT(get_dist(cargo, pod) <= SUPPLY_PAD_RADIUS, "The delivered cargo was unloaded outside the local area.")
	qdel(late_obstruction)

	// Losing range in flight must return the next pod with cargo and its assignment intact.
	var/obj/structure/supply_pod/returning = new(get_turf(receiver))
	receiver.active_pod = returning
	returning.owning_receiver = receiver
	returning.current_endpoint = receiver
	var/obj/item/returning_cargo = new(returning)
	TEST_ASSERT(receiver.launch_drop(zone, null), "The receiver could not launch another pod after its one-way delivery.")
	site.forceMove(locate(9, 5, test_z))
	returning.arrival_time = world.time
	returning.process(1)
	TEST_ASSERT_EQUAL(returning.pod_state, SUPPLY_POD_RECOVERY_PENDING, "Losing drop range did not start recovery.")
	TEST_ASSERT_NULL(returning.drop_zone, "Recovery retained the cancelled drop target.")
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
