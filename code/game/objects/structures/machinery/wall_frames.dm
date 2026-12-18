/obj/item/frame
	crafting_category = CRAFTING_CATEGORY_MACHINES_DEVICES
	name = "frame"
	desc = "Used for building machines."
	icon = 'icons/obj/monitors.dmi'
	icon_state = ""
	obj_flags = OBJ_FLAG_CONDUCTABLE
	var/build_machine_type
	var/refund_amt = 2
	var/refund_type = /obj/item/stack/material/steel

/obj/item/frame/assembly_hints()
	. = list()
	. += ..()
	. += "It could be installed by using it on an adjacent <b>wall</b>."

/obj/item/frame/attackby(obj/item/attacking_item, mob/user)
	if (attacking_item.tool_behaviour == TOOL_WRENCH)
		new refund_type( get_turf(src.loc), refund_amt)
		qdel(src)
		return TRUE
	return ..()

/obj/item/frame/proc/try_build(turf/on_wall, mob/user)
	if(!build_machine_type)
		return

	if (get_dist(on_wall,usr)>1)
		return

	var/ndir = get_dir(usr,on_wall)
	if (!(ndir in GLOB.cardinals))
		to_chat(user, SPAN_WARNING("You need to stand in front of the wall, directly, to build \the [src]!"))
		return

	var/turf/loc = get_turf(usr)
	var/area/A = loc.loc
	if (!istype(loc, /turf/simulated/floor))
		to_chat(usr, SPAN_WARNING("\The [src] cannot be placed on this spot."))
		return
	if (istype(A, /area/space) || istype(A, /area/mine))
		to_chat(usr, SPAN_WARNING("\The [src] cannot be placed in this area."))
		return

	if(gotwallitem(loc, ndir))
		to_chat(usr, SPAN_WARNING("There's already an item on this wall!"))
		return

	var/obj/structure/machinery/M = new build_machine_type(loc, ndir, 1)
	M.fingerprints = src.fingerprints
	M.fingerprintshidden = src.fingerprintshidden
	M.fingerprintslast = src.fingerprintslast
	user.remove_from_mob(src) //Prevents gripper duplication
	qdel(src)

/obj/item/frame/fire_alarm
	STACK_RECIPE(fire_alarm_frame, MATERIAL_STEEL, "fire alarm frame", 2, required_tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "fire alarm frame"
	desc = "Used for building fire alarms."
	icon_state = "firealarm"
	build_machine_type = /obj/structure/machinery/firealarm

/obj/item/frame/air_alarm
	STACK_RECIPE(air_alarm_frame, MATERIAL_STEEL, "air alarm frame", 2, required_tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "air alarm frame"
	desc = "Used for building air alarms."
	icon_state = "alarm_bitem"
	build_machine_type = /obj/structure/machinery/alarm

/obj/item/frame/light
	crafting_category = CRAFTING_CATEGORY_LIGHTING
	STACK_RECIPE(light_fixture_frame, MATERIAL_STEEL, "light fixture frame", 2, required_tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "light fixture frame"
	desc = "Used for building lights."
	icon = 'icons/obj/machinery/light.dmi'
	icon_state = "tube-construct-item"
	build_machine_type = /obj/structure/machinery/light_construct

/obj/item/frame/light/small
	STACK_RECIPE(small_light_fixture_frame, MATERIAL_STEEL, "small light fixture frame", 1, required_tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "small light fixture frame"
	icon_state = "bulb-construct-item"
	refund_amt = 1
	build_machine_type = /obj/structure/machinery/light_construct/small

/obj/item/frame/light/spot
	STACK_RECIPE(spotlight_fixture_frame, MATERIAL_STEEL, "spotlight fixture frame", 3, required_tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "spotlight fixture frame"
	icon_state = "slight-construct-item"
	refund_amt = 3
	build_machine_type = /obj/structure/machinery/light_construct/spot
