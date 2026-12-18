/singleton/flooring/glass
	name = "glass floor"
	desc = "A clear, load-bearing glass panel in a metal frame."
	icon = 'icons/turf/flooring/glass.dmi'
	icon_base = "glass"
	descriptor = "glass panel"
	build_type = /obj/item/stack/material
	build_material = MATERIAL_GLASS
	build_time = 3 SECONDS
	covers_open_space = TRUE
	has_damage_range = 2
	flags = TURF_REMOVE_CROWBAR | TURF_CAN_BREAK | TURF_CAN_BURN

/singleton/flooring/glass/get_break_overlay(turf/simulated/floor/floor)
	return floor.get_damage_overlay("glass-damaged[floor.broken + 1]")

/singleton/flooring/glass/get_burn_overlay(turf/simulated/floor/floor)
	return floor.get_damage_overlay("burned[floor.burnt]")

/singleton/flooring/glass/get_base_icon_state(turf/simulated/floor/floor)
	var/junction = 0
	var/turf/simulated/floor/neighbor
	CALCULATE_NEIGHBORS(floor, junction, neighbor, istype(neighbor) && neighbor.flooring == src)
	return "[icon_base]-[junction]"

/singleton/flooring/glass/on_install(turf/simulated/floor/floor)
	..()
	ADD_TRAIT(floor, TURF_Z_TRANSPARENT_TRAIT, TRAIT_SOURCE_FLOORING)
	floor.enable_zmimic()

/singleton/flooring/glass/on_remove(turf/simulated/floor/floor)
	..()
	REMOVE_TRAIT(floor, TURF_Z_TRANSPARENT_TRAIT, TRAIT_SOURCE_FLOORING)
	floor.disable_zmimic()

/singleton/flooring/glass/get_zmimic_backdrop(turf/simulated/floor/floor)
	if(istype(SSatlas.current_map, /datum/map/sccv_horizon) && is_station_level(floor.z) && istype(floor.loc, /area/horizon) && !istype(floor.loc, /area/horizon/exterior))
		var/static/mutable_appearance/plating = mutable_appearance('icons/turf/flooring/plating.dmi', "plating", TURF_LAYER, OPEN_SPACE_PLANE_END)
		return plating

/singleton/flooring/glass/reinforced
	name = "reinforced glass floor"
	desc = "A clear, load-bearing reinforced glass panel in a metal frame."
	icon = 'icons/turf/flooring/reinf_glass.dmi'
	icon_base = "reinf_glass"
	build_material = MATERIAL_GLASS_REINFORCED
	blast_reinforcement = 1

/singleton/flooring/glass/borosilicate
	name = "borosilicate glass floor"
	desc = "A heat-resistant glass panel in a metal frame."
	icon = 'icons/turf/flooring/borosilicate_glass.dmi'
	icon_base = "borosilicate_glass"
	build_material = MATERIAL_GLASS_PHORON
	flags = TURF_REMOVE_CROWBAR | TURF_CAN_BREAK

/singleton/flooring/glass/borosilicate/reinforced
	name = "reinforced borosilicate glass floor"
	desc = "A heat-resistant reinforced glass panel in a metal frame."
	icon = 'icons/turf/flooring/reinf_borosilicate_glass.dmi'
	icon_base = "reinf_borosilicate_glass"
	build_material = MATERIAL_GLASS_REINFORCED_PHORON
	blast_reinforcement = 1

/turf/simulated/floor/glass
	name = "glass floor"
	icon = 'icons/turf/flooring/glass.dmi'
	icon_state = "glass-0"
	initial_flooring = /singleton/flooring/glass
	flooring_open_base = /turf/space

/turf/simulated/floor/glass/reinforced
	name = "reinforced glass floor"
	icon = 'icons/turf/flooring/reinf_glass.dmi'
	icon_state = "reinf_glass-0"
	initial_flooring = /singleton/flooring/glass/reinforced

/turf/simulated/floor/glass/borosilicate
	name = "borosilicate glass floor"
	icon = 'icons/turf/flooring/borosilicate_glass.dmi'
	icon_state = "borosilicate_glass-0"
	initial_flooring = /singleton/flooring/glass/borosilicate

/turf/simulated/floor/glass/borosilicate/reinforced
	name = "reinforced borosilicate glass floor"
	icon = 'icons/turf/flooring/reinf_borosilicate_glass.dmi'
	icon_state = "reinf_borosilicate_glass-0"
	initial_flooring = /singleton/flooring/glass/borosilicate/reinforced
