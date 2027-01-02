//Helper proc to check if you can hit them or not.
/proc/check_trajectory(atom/target as mob|obj, atom/firer as mob|obj, pass_flags=PASSTABLE|PASSGLASS|PASSGRILLE|PASSRAILING, obj_flags=null, item_flags=null, list/modifiers = null)
	if(!istype(target) || !istype(firer))
		return 0

	var/obj/projectile/test/trace = new /obj/projectile/test(get_turf(firer)) //Making the test....

	//Set the flags and pass flags to that of the real projectile...
	if(!isnull(obj_flags))
		trace.obj_flags = obj_flags
	trace.pass_flags = pass_flags

	trace.preparePixelProjectile(target, firer, modifiers)
	trace.firer = firer

	trace.fire()
	while(!QDELETED(trace) && trace.loc && trace.fired && trace.trajectory)
		trace.process()

	var/list/trajectory_hits = trace.hit
	if(!QDELETED(trace))
		qdel(trace)
	return trajectory_hits

//"Tracing" projectile
/obj/projectile/test //Used to see if you can hit them.
	invisibility = INVISIBILITY_ABSTRACT //Nope!  Can't see me!
	speed = 0
	do_not_log = TRUE
	damage = 0
	accuracy = 99
	var/list/hit = list()

/obj/projectile/test/process_hit(turf/T, atom/target, atom/bumped, hit_something = FALSE)
	if(target && target != src)
		hit |= target
	return ..()

/obj/projectile/test/on_hit(atom/target, blocked, def_zone)
	SHOULD_CALL_PARENT(FALSE)
	return
