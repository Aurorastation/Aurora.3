// Included only by tools/lighting/run_smoke.py; no production world startup or services.
/world
	maxx = 16
	maxy = 16
	maxz = 2
	turf = /turf/unsimulated/floor
	area = /area/lighting_smoke

/area/lighting_smoke
	name = "Lighting smoke test"
	requires_power = FALSE
	static_lighting = TRUE

/obj/effect/lighting_smoke
	light_range = 3
	light_power = 1

/obj/effect/lighting_smoke/movable
	light_system = MOVABLE_LIGHT
	light_on = TRUE

/obj/effect/lighting_smoke/directional
	light_system = DIRECTIONAL_LIGHT
	light_on = TRUE

/obj/effect/lighting_smoke/hybrid
	light_system = HYBRID_LIGHT

/obj/effect/lighting_smoke/hybrid/conical
	light_mask_type = /atom/movable/lighting_mask/conical

/obj/effect/lighting_smoke/hybrid/rotating
	light_mask_type = /atom/movable/lighting_mask/rotating_conical

/world/New()
	CAN_BE_REDEFINED(TRUE)
	spawn(0)
		var/datum/lighting_smoke_suite/suite = new
		suite.run_checks()
		suite.check_fixture_lighting()
		suite.check_overlay_offsets()
		suite.check_skybox()
		suite.check_deck_rendering()
		world.log << "LIGHTING_SMOKE_RESULT checks=[suite.checks] failures=[suite.failures]"
		text2file("checks=[suite.checks] failures=[suite.failures]", "lighting-smoke.test.result")
		del(world)

/world/Del()
	CAN_BE_REDEFINED(TRUE)
	return

/datum/lighting_smoke_suite
	var/checks = 0
	var/failures = 0
	var/neighbor_notified = FALSE

/datum/lighting_smoke_suite/proc/check(condition, message)
	checks++
	if(!condition)
		failures++
		world.log << "FAIL: [message]"

/datum/lighting_smoke_suite/proc/drain()
	SSlighting.fire(FALSE, TRUE)
	check(!length(SSlighting.mask_queue), "hybrid queue drains")

/datum/lighting_smoke_suite/proc/on_neighbor_created(turf/source, turf/neighbor, direction)
	SIGNAL_HANDLER
	neighbor_notified = direction == DOWN && neighbor == GET_TURF_BELOW(source)

/datum/lighting_smoke_suite/proc/check_fixture_lighting()
	var/turf/site = locate(12, 12, 1)
	var/obj/structure/machinery/computer/shuttle_control/multi/lift/wall/robotics/panel = new(site)
	check(panel.light_on && panel.light_range < 2 && panel.light_power < 1, "lift controls cast less light than a computer")
	panel.stat |= NOPOWER
	panel.update_icon()
	check(!panel.light_on, "unpowered lift controls go dark")
	qdel(panel)

	var/obj/structure/machinery/portable_atmospherics/canister/air/tank = new(site)
	tank.update_icon()
	tank.ImmediateOverlayUpdate()
	var/indicator_visible = FALSE
	for(var/mutable_appearance/overlay as anything in tank.overlays)
		if(overlay.icon_state == "can-o3" && overlay.plane == GET_NEW_PLANE(ABOVE_LIGHTING_PLANE, 1))
			indicator_visible = TRUE
	check(indicator_visible && !tank.light_on, "full canister shows its pressure indicator without illuminating the tank")
	qdel(tank)

	site = site.ChangeTurf(/turf/simulated/floor/plating)
	var/obj/structure/machinery/atmospherics/unary/cryo_cell/cell = new(site)
	cell.update_underfloor_from_turf()
	check(cell.plane == MUTATE_PLANE(GAME_PLANE, site) && cell.layer == ABOVE_HUMAN_LAYER, "a cryo cell stays in front of walls after floor updates")
	qdel(cell)

	var/obj/structure/machinery/r_n_d/weapons_analyzer/analyzer = new(site)
	var/obj/item/laser_assembly/assembly = new(analyzer)
	analyzer.item = assembly
	analyzer.update_icon()
	var/mutable_appearance/preview = analyzer.atom_overlay_cache[1]
	check(preview.pixel_z == 12 && preview.pixel_w == 4 && !preview.pixel_y, "the analyzer raises the preview without changing its depth")
	analyzer.item = null
	analyzer.update_icon()
	check(!length(analyzer.atom_overlay_cache), "removing the item clears the analyzer preview")
	qdel(assembly)
	qdel(analyzer)

	var/obj/structure/machinery/cell_charger/rack/charger = new(site)
	var/obj/item/cell/battery = new(site)
	battery.forceMove(charger)
	charger.update_icon()
	charger.ImmediateOverlayUpdate()
	var/cell_visible = FALSE
	var/indicators = 0
	for(var/mutable_appearance/part as anything in charger.overlays)
		if(part.pixel_w != -11 || part.pixel_z != 9 || part.pixel_x || part.pixel_y)
			continue
		if(part.icon_state == "charger_cell")
			cell_visible = TRUE
		else if(part.icon_state == "charger_indicator")
			indicators++
	check(cell_visible && indicators == 2, "the top cell and both indicator overlays stay in front of the rack")
	var/icon/loaded = getFlatIcon(charger)
	battery.moveToNullspace()
	charger.update_icon()
	charger.ImmediateOverlayUpdate()
	var/icon/unloaded = getFlatIcon(charger)
	check(loaded.Width() == unloaded.Width() + 11 && loaded.Height() == unloaded.Height() + 9, "flattened rack images include the upper-left slot offsets")
	qdel(battery)
	qdel(charger)

	// Racks collect loose items on their tile during LateInitialize.
	var/obj/structure/weapons_rack/rack = new(locate(13, 12, 1))
	var/obj/item/gun/projectile/shotgun/pump/unloaded/shotgun = new(rack)
	rack.update_icon()
	var/obj/effect/holder = rack.vis_contents[1]
	var/mutable_appearance/weapon = holder.atom_overlay_cache[1]
	check((holder.vis_flags & VIS_INHERIT_PLANE) && length(holder.filters), "the weapon rack mask follows its deck")
	check(weapon.plane == FLOAT_PLANE && weapon.layer == FLOAT_LAYER, "weapon previews stay inside the masked group")
	rack.toggle_lock()
	var/mutable_appearance/shutter = rack.atom_overlay_cache[1]
	check(shutter.icon_state == "locked_overlay" && shutter.layer > holder.layer, "the lock covers the weapon previews")
	rack.toggle_lock()
	shotgun.moveToNullspace()
	rack.update_icon()
	check(!length(holder.atom_overlay_cache) && !length(rack.atom_overlay_cache), "an empty unlocked rack clears its weapon previews and shutter")
	qdel(shotgun)
	qdel(rack)

	var/obj/structure/cable/green/wire = new(site)
	var/obj/structure/lattice/catwalk/indoor/grate/smooth/grate = new(site)
	check(!wire.invisibility && wire.plane == grate.plane && wire.layer < grate.layer, "wiring is visible through a smooth grate on plating")
	check(!site.can_lay_cable(), "a closed grate still blocks cable work")
	qdel(grate)
	check(site.can_lay_cable(), "removing the grate restores access to the plating")
	qdel(wire)

/datum/lighting_smoke_suite/proc/check_overlay_offsets()
	var/turf/site = locate(9, 12, 1)
	for(var/charger_type in list(/obj/structure/machinery/recharger, /obj/structure/machinery/recharger/wallcharger))
		var/obj/structure/machinery/recharger/charger = new charger_type(site)
		charger.stat |= NOPOWER
		charger.panel_open = TRUE
		charger.update_icon()
		var/mutable_appearance/panel = charger.atom_overlay_cache[1]
		check(charger.icon_state == initial(charger.icon_state), "unpowered [charger.name] retains its casing")
		check(panel.icon_state == "npanel_open" && (panel.icon_state in icon_states(panel.icon)), "[charger.name] uses an existing open panel sprite")
		check(!panel.pixel_x && !panel.pixel_y && panel.pixel_w == charger.panel_offset_x && panel.pixel_z == charger.panel_offset_y, "[charger.name] panel stays in front of the casing")
		charger.panel_open = FALSE
		charger.update_icon()
		check(!length(charger.atom_overlay_cache), "closing [charger.name] removes the panel")
		qdel(charger)

	var/obj/structure/bigDelivery/parcel = new(site)
	parcel.examtext = "test"
	parcel.label_y = 4
	parcel.sortTag = "Cargo"
	parcel.update_icon()
	var/mutable_appearance/label = parcel.atom_overlay_cache[1]
	var/mutable_appearance/destination = parcel.atom_overlay_cache[2]
	check(label.pixel_z == 4 && !label.pixel_y && destination.pixel_z == 9 && !destination.pixel_y, "both parcel markings draw in front of the wrapping")
	qdel(parcel)

/datum/lighting_smoke_suite/proc/check_deck_rendering()
	var/turf/site = locate(5, 12, 1)
	var/turf/simulated/lava/lava = site.ChangeTurf(/turf/simulated/lava)
	lava.smooth_icon()
	check(lava.plane == GET_NEW_PLANE(FLOOR_PLANE, 1) && lava.layer == LOW_FLOOR_LAYER && length(lava.atom_overlay_cache), "smoothed lava draws on the lower floor")

	var/turf/floor = locate(7, 12, 1)
	var/obj/effect/decal/cleanable/foam/foam = new(floor, 2)
	var/obj/effect/effect/water/spray = new(floor)
	check(!spray.Move(null) && spray.loc == floor, "an extinguisher particle rejects a missing drift destination")
	qdel(spray)
	var/obj/item/crowbar/tool = new(floor)
	check(foam.plane == floor.plane && foam.plane < tool.plane, "extinguisher foam stays below objects on the lower deck")
	var/obj/effect/decal/cleanable/foam/extra = new(floor, 3)
	check(QDELETED(extra) && foam.amount == 5, "repeated foam applications merge")
	var/list/ordered = sort_atoms_by_layer(list(tool, foam, floor))
	check(ordered[1] == floor && ordered[2] == foam && ordered[3] == tool, "photos draw floor layers before ordinary items")

	var/obj/structure/mirror/mirror = new(floor)
	var/obj/effect/reflection/reflection = mirror.ref.resolve()
	var/atom/movable/mirror_reflection/reflected_floor = reflection.reflections[floor]
	var/atom/movable/mirror_reflection/reflected_tool = reflection.reflections[tool]
	check(reflected_floor && reflected_tool && reflected_floor.layer < reflected_tool.layer, "a mirror draws the floor behind reflected objects")
	check(reflection.plane == tool.plane && !reflection.reflections[foam], "the mirror stays on its deck and excludes off-plane effects")
	qdel(mirror)
	qdel(foam)
	qdel(tool)

	var/obj/effect/elevator/animation_overlay/hatch/left/left = new()
	var/obj/effect/elevator/animation_overlay/hatch/right/right = new()
	var/obj/effect/elevator/animation_overlay/platform = new()
	check((left.vis_flags & VIS_INHERIT_PLANE) && (right.vis_flags & VIS_INHERIT_PLANE) && (platform.vis_flags & VIS_INHERIT_PLANE), "both cargo hatches and the platform follow the shaft's deck")
	qdel(left)
	qdel(right)
	qdel(platform)

	var/obj/item/paper_bundle/bundle = new(floor)
	var/obj/item/paper/front = new(bundle)
	var/obj/item/paper/back = new(bundle)
	bundle.pages = list(front, back)
	bundle.amount = 2
	bundle.update_icon()
	var/mutable_appearance/sheet = bundle.underlays[2]
	check(!sheet.pixel_y && sheet.pixel_z == -1, "offset paper stays behind the front page and clip on SIDE_MAP")
	qdel(bundle)

	// Only exercise the visual setup, without starting AI or registering a ghost role.
	SSatoms.map_loader_begin(REF(src))
	var/mob/living/simple_animal/hostile/carp/carp = new(floor)
	var/mob/living/silicon/robot/drone/construction/matriarch/drone = new(floor)
	SSatoms.map_loader_stop(REF(src))
	carp.update_plane_from_z()
	carp.update_emissive_block()
	carp.set_stat(DEAD)
	carp.update_icon()
	check(carp.generic_emissive_blocker.icon_state == carp.icon_dead, "a dead carp no longer masks light with its living sprite")
	drone.update_plane_from_z()
	drone.update_emissive_block()
	drone.setup_eye_cache()
	check(drone.eye_emissive.plane == drone.generic_emissive_blocker.plane && drone.eye_emissive.layer > drone.generic_emissive_blocker.layer, "matriarch eyes draw above their own blocker")
	drone.layer = HIDING_MOB_LAYER
	drone.setup_eye_cache()
	check(!drone.eye_emissive, "a hiding drone still suppresses its eye glow")
	qdel(carp)
	qdel(drone)

/datum/lighting_smoke_suite/proc/check_skybox()
	// A client can build its HUD while map loading defers regular atom initialization.
	SSatoms.map_loader_begin(REF(src))
	var/mob/abstract/new_player/lobby = new
	var/datum/plane_master_group/main/group = new("early login")
	var/atom/movable/screen/plane_master/rendering_plate/game_plate/game = group.get_plane(RENDER_PLANE_GAME)
	check(game?.home == group && game.offset_already_updated, "the game plate has its offset before the lobby HUD is shown")
	group.show_plane(game, lobby)
	check(game.get_relay_to(RENDER_PLANE_MASTER), "the lobby game plate relays directly to the master plane without FOV")
	game.hide_from(lobby)
	qdel(lobby)
	var/atom/movable/screen/plane_master/parallax/parallax = group.get_plane(PLANE_SPACE_PARALLAX)
	var/atom/movable/screen/parallax_home/home = new
	SSatlas.current_sector = new /datum/space_sector/tau_ceti
	SSparallax.build_space_appearances()
	SSparallax.skybox_layer_cache["1"] = list("sector_icon" = "ceti")
	home.sync_layers(1, TRUE)
	SSatoms.map_loader_stop(REF(src))
	check(parallax?.home == group && parallax.offset_already_updated, "early login initializes the parallax plane immediately")
	check(parallax?.get_relay_to(GET_NEW_PLANE(PLANE_SPACE_PARALLAX, 1)), "early login mirrors the skybox to the lower deck")
	check(SSatoms.initialized == INITIALIZATION_INNEW_REGULAR, "the map loader restores normal initialization")
	qdel(group)

	var/turf/space/space_type = /turf/space
	check(SSparallax.space_appearance:icon_state == initial(space_type.icon_state), "space falls back to its normal tile before parallax is ready")
	var/atom/movable/screen/parallax_layer/skybox/backdrop/backdrop = locate() in home.parallax_layers
	check(home.has_valid_layers() && backdrop.icon_state == "ceti", "initial skybox displays the current sector")
	SSparallax.skybox_layer_cache["1"] = list("sector_icon" = "star_nursery")
	home.sync_layers(1, TRUE)
	check(backdrop.icon_state == "star_nursery", "a sector change replaces the backdrop without changing decks")
	SSparallax.skybox_layer_cache["2"] = SSparallax.skybox_layer_cache["1"]
	home.sync_layers(2, TRUE)
	check(home.current_sector_z == 2 && (backdrop in home.vis_contents), "connected decks sharing a skybox still update their z level")
	var/atom/movable/screen/parallax_layer/skybox/dust/dust = locate() in home.parallax_layers
	home.sync_layers(2, FALSE)
	check(dust.speed == 0, "static parallax stops foreground dust")
	home.sync_layers(2, TRUE)
	check(dust.speed == initial(dust.speed) && (dust in home.vis_contents), "animated parallax reuses the dust layer and restores its speed")
	home.vis_contents -= backdrop
	check(!home.has_valid_layers(), "a detached backdrop invalidates the cached layers")
	home.vis_contents += backdrop
	qdel(backdrop)
	check(!home.has_valid_layers(), "remaining layers cannot hide a deleted backdrop")
	home.sync_layers(2, TRUE)
	check(home.has_valid_layers() && home.applied_skybox_data == SSparallax.skybox_layer_cache["2"], "a deleted layer is rebuilt even when the sector has not changed")
	qdel(home)
	SSparallax.skybox_layer_cache.Cut()

/datum/lighting_smoke_suite/proc/run_checks()
	GLOB.config.starlight = FALSE
	SSatlas.current_map = new /datum/map/runtime
	SSmapping.add_new_zlevel("Lower deck", list(ZTRAIT_UP = TRUE), contain_turfs = FALSE)
	SSmapping.add_new_zlevel("Upper deck", list(ZTRAIT_DOWN = TRUE), contain_turfs = FALSE)
	SSatoms.initialized = INITIALIZATION_INNEW_REGULAR
	// The DMM loader grows the world after linking decks. The lower row initializes first.
	world.maxy += 1
	var/turf/new_lower = locate(1, world.maxy, 1)
	var/turf/new_upper = GET_TURF_ABOVE(new_lower)
	check(istype(new_upper) && GET_TURF_BELOW(new_upper) == new_lower, "expanded rows connect both decks")
	SSlighting.started = TRUE
	SSlighting.initialized = TRUE
	for(var/turf/T in world)
		T.update_plane_from_z()
		T.static_lighting_build_overlay()
	var/turf/lower = locate(8, 8, 1)
	var/turf/upper = locate(8, 8, 2)
	var/datum/plane_master_group/group = new("smoke")
	var/atom/movable/screen/plane_master/lower_floor = group.get_plane(lower.plane)
	var/atom/movable/screen/plane_master/upper_floor = group.get_plane(upper.plane)
	check(lower_floor && upper_floor && lower_floor != upper_floor, "connected decks have separate floor plane masters")
	check(lower_floor?.real_plane == upper_floor?.real_plane && lower_floor?.offset == 1 && upper_floor?.offset == 0, "floor masters use the mapped deck offsets")
	for(var/offset in 0 to 1)
		var/atom/movable/screen/plane_master/roof = group.get_plane(GET_NEW_PLANE(ROOF_PLANE, offset))
		var/atom/movable/screen/plane_master/canopy = group.get_plane(GET_NEW_PLANE(TREE_CANOPY_PLANE, offset))
		var/world_plate = GET_NEW_PLANE(RENDER_PLANE_UNLIT_GAME, offset)
		check((world_plate in roof.render_relay_planes) && (world_plate in canopy.render_relay_planes), "roofs and trees receive deck lighting at offset [offset]")
		check(canopy.plane > roof.plane, "trees remain above tents at offset [offset]")
		var/atom/movable/render_plane_relay/canopy_relay = canopy.get_relay_to(world_plate)
		check(canopy_relay?.mouse_opacity == MOUSE_OPACITY_ICON && !roof.mouse_opacity, "the tree relay passes pixel clicks while tent roofs stay click-through at offset [offset]")
	var/atom/movable/screen/plane_master/lower_game = group.get_plane(GET_NEW_PLANE(RENDER_PLANE_GAME, 1))
	var/atom/movable/screen/plane_master/upper_game = group.get_plane(RENDER_PLANE_GAME)
	var/obj/effect/temp_visual/magattract_trace/trace = new(lower, get_step(lower, EAST))
	check(trace.plane == GET_NEW_PLANE(DISPLACEMENT_PLANE, 1), "MagAttract draws on the originating deck's displacement plane")
	check(lower_game.get_filter("displacer") && !upper_game.get_filter("displacer"), "MagAttract enables distortion only on its own deck")
	var/obj/effect/temp_visual/magattract_trace/second_trace = new(lower, get_step(lower, WEST))
	qdel(trace)
	check(lower_game.get_filter("displacer"), "overlapping MagAttract effects keep distortion active")
	qdel(second_trace)
	check(!lower_game.get_filter("displacer"), "the last MagAttract effect releases distortion")
	qdel(group)
	var/turf/glass = locate(4, 4, 2)
	var/turf/visible_below = GET_TURF_BELOW(glass)
	ADD_TURF_TRANSPARENCY(glass, TRAIT_SOURCE_FLOORING)
	check(visible_below in glass.vis_contents, "new transparent flooring displays the connected lower turf immediately")
	ADD_TURF_TRANSPARENCY(glass, TRAIT_SOURCE_INHERENT)
	REMOVE_TURF_TRANSPARENCY(glass, TRAIT_SOURCE_FLOORING)
	check(visible_below in glass.vis_contents, "a second transparency source keeps the lower turf visible")
	REMOVE_TURF_TRANSPARENCY(glass, TRAIT_SOURCE_INHERENT)
	check(!(visible_below in glass.vis_contents), "removing the final transparency source clears the lower turf")
	var/obj/effect/lighting_smoke/static_source = new(lower)
	drain()
	check(static_source.static_light && !static_source.light, "default producer is static")
	check(!static_source.light_on, "static emission works with default light_on false")
	check(lower.get_lumcount() > 0, "static corners contribute to turf lumcount")
	check(upper.static_lighting_object.current_underlay.alpha == 255, "static light underlay has full intensity")
	check(lower.static_lighting_object.current_underlay.plane == GET_NEW_PLANE(LIGHTING_PLANE, 1), "static underlay uses affected turf offset")
	static_source.set_light(4, 2, COLOR_RED)
	drain()
	check(static_source.static_light.light_range == 4 && static_source.static_light.light_color == COLOR_RED, "static setters refresh source")
	static_source.set_light(0)
	check(!static_source.static_light, "static zero range deletes producer")
	static_source.set_light(3)
	var/obj/effect/container = new(lower)
	var/obj/effect/inner_container = new(container)
	static_source.forceMove(inner_container)
	container.forceMove(upper)
	drain()
	check(static_source.static_light.source_turf == upper, "nested static source moves without spatial-grid membership")
	check(static_source.static_light.top_atom == container, "nested static source tracks outermost holder")
	static_source.forceMove(lower)
	var/obj/effect/lighting_smoke/hybrid/hybrid = new(lower)
	var/obj/effect/lighting_smoke/hybrid/other = new(locate(10, 8, 1))
	var/obj/effect/lighting_smoke/hybrid/conical/conical = new(upper)
	var/obj/effect/lighting_smoke/hybrid/rotating/rotating = new(upper)
	var/turf/shadow_wall = locate(9, 8, 1)
	shadow_wall.set_opacity(TRUE)
	drain()
	check(hybrid.light && !hybrid.static_light, "hybrid owns only mask source")
	check(hybrid.light.our_mask.times_calculated > 0, "mask queue calculates shadows")
	check(length(hybrid.light.our_mask.shadows), "opaque geometry generates hybrid shadows")
	check(hybrid.light.our_mask.shadow_target != other.light.our_mask.shadow_target, "same-offset masks have isolated shadow targets")
	check(hybrid.light.our_mask.shadow_target != conical.light.our_mask.shadow_target, "cross-offset masks have isolated shadow targets")
	check(conical.light.mask_holder.plane == LIGHTING_PLANE, "hybrid holder has offset plane")
	check(conical.light.our_mask.plane == conical.light.mask_holder.plane, "mask and holder share plane")
	conical.forceMove(inner_container)
	container.set_dir(EAST)
	check(conical.light.our_mask.current_angle == dir2angle(EAST) - 180, "hybrid direction callback follows enclosing holder")
	container.forceMove(lower)
	drain()
	check(conical.light.our_mask.plane == GET_NEW_PLANE(LIGHTING_PLANE, 1), "nested hybrid source replans across offsets")
	conical.forceMove(upper)
	conical.set_dir(WEST)
	check(conical.light.our_mask.current_angle == dir2angle(WEST) - 180, "direction callback rebinds after extraction")
	var/atom/movable/lighting_mask/old_mask = hybrid.light.our_mask
	hybrid.moveToNullspace()
	drain()
	check(!length(old_mask.affecting_turfs), "nullspace clears hybrid turf reverse links")
	check(!hybrid.light.mask_holder.loc, "nullspace removes the hybrid visual holder")
	hybrid.forceMove(lower)
	var/obj/effect/lighting_smoke/movable/mobile = new(lower)
	var/obj/effect/lighting_smoke/directional/directional = new(lower)
	check(!mobile.light && !mobile.static_light, "movable component never creates hybrid/static source")
	check(!directional.light && !directional.static_light, "directional component never creates hybrid/static source")
	var/datum/component/overlay_lighting/mobile_component = mobile.GetComponent(/datum/component/overlay_lighting)
	var/datum/component/overlay_lighting/directional_component = directional.GetComponent(/datum/component/overlay_lighting)
	check(mobile_component && !mobile_component.directional, "movable remains radial")
	check(directional_component?.directional && directional_component.cone, "directional retains cone")
	mobile.forceMove(upper)
	check(mobile_component.visible_mask.plane == O_LIGHTING_VISUAL_PLANE, "movable cross-z visual replane")
	directional.forceMove(upper)
	check(directional_component.cone.plane == O_LIGHTING_VISUAL_PLANE, "directional cross-z cone replane")
	mobile.set_light_on(FALSE)
	check(!mobile_component.currently_displaying, "movable toggle off removes visual")
	mobile.set_light_on(TRUE)
	check(mobile_component.currently_displaying, "movable toggle on restores visual")
	directional.set_light(0)
	check(!directional_component.currently_displaying && !directional.light, "aggregate setter safely disables directional light")
	directional.set_light(3)
	check(/obj/structure/machinery/floodlight::light_system == DIRECTIONAL_LIGHT, "industrial floodlight classification")
	check(/obj/structure/machinery/power/radial_floodlight::light_system == MOVABLE_LIGHT, "radial floodlight classification")
	check(/obj/vehicle::light_system == DIRECTIONAL_LIGHT, "vehicle classification")
	var/datum/element/light_eater/eater = new
	for(var/atom/source as anything in list(static_source, hybrid, mobile, directional))
		check(eater.devour(source, src), "light eater accepts [source.light_system] producer")
		source.set_light(4, 2)
		source.set_light_power(2)
		source.set_light_on(TRUE)
		check(source.light_power == 0 && !source.light && !source.static_light, "eaten producer cannot relight ([source.light_system])")
	check(length(plane_probe_atom_lines(other, "hybrid")), "debugger accepts canonical hybrid")
	check(length(plane_probe_lighting_object_lines(lower.static_lighting_object, lower, "static")), "debugger accepts static underlay")
	check(!(other.light.our_mask in lower.hybrid_lights_affecting), "wall blocks the far-side turf")
	shadow_wall.set_opacity(FALSE)
	check(other.light.our_mask in SSlighting.mask_queue, "opening a shadow caster queues its light")
	drain()
	check(other.light.our_mask in lower.hybrid_lights_affecting, "opening wall illuminates the far-side turf")
	lower.set_opacity(TRUE)
	check(other.light.our_mask in SSlighting.mask_queue, "opacity change queues hybrid recalculation")
	lower.set_opacity(FALSE)
	drain()
	var/datum/static_lighting_object/transferred = lower.static_lighting_object
	RegisterSignal(upper, COMSIG_TURF_MULTIZ_NEW, PROC_REF(on_neighbor_created))
	var/turf/replaced = lower.ChangeTurf(/turf/unsimulated/floor/plating)
	UnregisterSignal(upper, COMSIG_TURF_MULTIZ_NEW)
	check(neighbor_notified, "replacing a turf notifies the existing deck above")
	check(replaced.static_lighting_object == transferred && transferred.affected_turf == replaced, "turf replacement rebinds static datum")
	check(other.light.our_mask in replaced.hybrid_lights_affecting, "turf replacement preserves hybrid reverse links")
	drain()
	var/area/A = upper.loc
	A.set_base_lighting(COLOR_BLUE, 127)
	check(A.lighting_effects[2].plane == GET_NEW_PLANE(LIGHTING_PLANE, 1), "base lighting keeps per-offset appearance")
	var/turf/unlit = locate(1, 1, 2)
	check(unlit.luminosity, "base lighting illuminates distant turf")
	A.set_base_lighting(new_alpha = 0)
	check(!unlit.luminosity && !unlit.get_lumcount(), "removing base lighting restores darkness")
	for(var/atom/source as anything in list(static_source, hybrid, other, conical, rotating, mobile, directional, container))
		qdel(source)
	drain()
