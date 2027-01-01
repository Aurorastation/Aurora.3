/obj/item/pai_cable/proc/plugin(obj/structure/machinery/M as obj, mob/user as mob)
	if(istype(M, /obj/structure/machinery/door) || istype(M, /obj/structure/machinery/camera))
		user.visible_message("[visual_actor(user)] inserts [src] into a data port on [M].", "You insert [src] into a data port on [M].", "You hear the satisfying click of a wire jack fastening into place.")
		user.drop_from_inventory(src,M)
		src.machine = M
	else
		user.visible_message("[visual_actor(user)] dumbly fumbles to find a place on [M] to plug in [src].", "There aren't any ports on [M] that match the jack belonging to [src].")
