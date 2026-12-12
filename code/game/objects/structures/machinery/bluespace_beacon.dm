GLOBAL_LIST_EMPTY(bluespace_beacons)

/obj/structure/machinery/bluespace_beacon
	name = "bluespace beacon"
	desc = "A device that draws power from bluespace and creates a permanent tracking beacon."
	icon = 'icons/obj/objects.dmi'
	icon_state = "floor_beaconf"
	/// Underfloor
	level = 1
	layer = 2.5
	anchored = TRUE
	idle_power_usage = 0
	var/obj/item/radio/beacon/beacon

/obj/structure/machinery/bluespace_beacon/Initialize(mapload, d, populate_components, is_internal)
	. = ..()
	var/turf/T = loc
	beacon = new /obj/item/radio/beacon/fixed(T)
	GLOB.bluespace_beacons += src
	hide(!T.is_plating())

/obj/structure/machinery/bluespace_beacon/Destroy()
	GLOB.bluespace_beacons -= src
	QDEL_NULL(beacon)
	return ..()

/**
 * Update the invisibility and icon
 */
/obj/structure/machinery/bluespace_beacon/hide(var/intact)
	set_invisibility(intact ? 101 : 0)
	update_icon()

/obj/structure/machinery/bluespace_beacon/update_icon()
	var/state="floor_beacon"

	if(invisibility)
		icon_state = "[state]f"
	else
		icon_state = "[state]"
