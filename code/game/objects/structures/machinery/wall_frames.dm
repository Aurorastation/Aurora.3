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
	CRAFTING_RECIPE(fire_alarm_frame, list(MATERIAL_STEEL = 2), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "fire alarm frame"
	desc = "Used for building fire alarms."
	icon_state = "firealarm"
	build_machine_type = /obj/structure/machinery/firealarm

/obj/item/frame/air_alarm
	CRAFTING_RECIPE(air_alarm_frame, list(MATERIAL_STEEL = 2), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "air alarm frame"
	desc = "Used for building air alarms."
	icon_state = "alarm_bitem"
	build_machine_type = /obj/structure/machinery/alarm

/obj/item/frame/light
	CRAFTING_RECIPE(light_fixture_frame, list(MATERIAL_STEEL = 2), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	crafting_category = CRAFTING_CATEGORY_LIGHTING
	name = "light fixture frame"
	desc = "Used for building lights."
	icon = 'icons/obj/machinery/light.dmi'
	icon_state = "tube-construct-item"
	build_machine_type = /obj/structure/machinery/light_construct

/obj/item/frame/light/small
	CRAFTING_RECIPE(small_light_fixture_frame, list(MATERIAL_STEEL = 1), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_FAMILIAR))
	name = "small light fixture frame"
	icon_state = "bulb-construct-item"
	refund_amt = 1
	build_machine_type = /obj/structure/machinery/light_construct/small

/obj/item/frame/light/spot
	CRAFTING_RECIPE(spotlight_fixture_frame, list(MATERIAL_STEEL = 3), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "spotlight fixture frame"
	icon_state = "slight-construct-item"
	refund_amt = 3
	build_machine_type = /obj/structure/machinery/light_construct/spot

/obj/item/frame/airlock_controller
	CRAFTING_RECIPE(airlock_controller_frame, list(MATERIAL_STEEL = 2), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "airlock controller frame"
	icon = 'icons/obj/airlock_machines.dmi'
	icon_state = "airlock_control_off"
	build_machine_type = /obj/structure/machinery/embedded_controller/radio/airlock/airlock_controller

/obj/item/frame/airlock_sensor
	CRAFTING_RECIPE(airlock_sensor_frame, list(MATERIAL_STEEL = 2), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "airlock sensor frame"
	icon = 'icons/obj/airlock_machines.dmi'
	icon_state = "airlock_sensor_off"
	build_machine_type = /obj/structure/machinery/airlock_sensor

/obj/item/frame/access_button
	CRAFTING_RECIPE(access_button_frame, list(MATERIAL_STEEL = 2), tool = TOOL_SCREWDRIVER, required_skills_hard = alist(MECHANICAL_ENGINEERING_SKILL_COMPONENT = SKILL_LEVEL_TRAINED))
	name = "access button frame"
	icon = 'icons/obj/airlock_machines.dmi'
	icon_state = "access_button_off"
	refund_amt = 1
	build_machine_type = /obj/structure/machinery/access_button
