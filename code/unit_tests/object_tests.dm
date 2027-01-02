/**
 * Tests whether or not all mapped in machinery appear in the SSmachinery.machinery
 * list after round start.
 *
 * It's not exactly the most robust, but it'll catch basic faults in new machinery
 * design.
 */
/datum/unit_test/machinery_global_test
	name = "OBJECTS: Machinery Global List Test"
	groups = list("map")

/datum/unit_test/machinery_global_test/start_test()
	var/list/all_types = list()
	var/list/unfound_types = list()

	for (var/obj/structure/machinery/M in world)
		if (!LAZYISIN(SSmachinery.machinery, M) && !QDELETED(M))
			if (!unfound_types[M.type])
				unfound_types[M.type] = 1
			else
				unfound_types[M.type]++

		if (!all_types[M.type])
			all_types[M.type] = 1

	if (unfound_types.len)
		for (var/t in unfound_types)
			TEST_FAIL("[unfound_types[t]] instances of [t] not found in SSmachinery.machinery.")

		TEST_FAIL("\[[unfound_types.len] / [all_types.len]\] mapped in machinery types were not found in SSmachinery.machinery.")
	else
		TEST_PASS("All \[[all_types.len]\] mapped in machinery types were found in SSmachinery.machinery.")

	return 1

/**
 * Tests that each floor's construction stack can install exactly that floor.
 */
/datum/unit_test/flooring_build_type_conflicts
	name = "OBJECTS: Flooring construction inputs are unique"
	groups = list("map")

/datum/unit_test/flooring_build_type_conflicts/start_test()
	var/list/buildable_floors = list()
	var/list/decls = GET_SINGLETON_SUBTYPE_MAP(/singleton/flooring)
	for(var/flooring_type in decls)
		var/singleton/flooring/flooring = decls[flooring_type]
		if(flooring.build_type)
			buildable_floors += flooring

	var/turf/test_location = locate(1, 1, 1)
	var/found_conflict = FALSE
	for(var/singleton/flooring/flooring as anything in buildable_floors)
		var/obj/item/stack/stack = flooring.drop_build_stack(test_location)
		if(!flooring.accepts_build_material(stack))
			TEST_FAIL("[flooring.type] does not accept its own construction stack ([stack?.type]).")
			found_conflict = TRUE
			qdel(stack)
			continue
		for(var/singleton/flooring/other as anything in buildable_floors)
			if(other != flooring && other.accepts_build_material(stack))
				TEST_FAIL("[stack.type] can build both [flooring.type] and [other.type].")
				found_conflict = TRUE
		qdel(stack)

	if(!found_conflict)
		TEST_PASS("Each flooring construction stack matches exactly one floor.")

	return TRUE

/datum/unit_test/vv_cyclic_list
	name = "VV: Cyclic list expansion"
	groups = list("objects")

/datum/unit_test/vv_cyclic_list/start_test()
	var/list/outer = list(null)
	var/list/inner = list(outer)
	outer[1] = inner
	var/result = make_view_variables_value(null, outer)
	outer.Cut()
	inner.Cut()
	TEST_ASSERT(findtext(result, "Vars=[REF(outer)]"), "View Variables must render a recursive list reference as a link.")
	return TRUE
