/client/proc/vv_admin_delete(datum/target)
	if(!check_rights(R_DEBUG))
		return
	if(tgui_alert(mob, "Delete [target] ([target.type])?", "Confirmation", list("Yes", "No")) != "Yes" || QDELETED(target) || !check_rights(R_DEBUG, FALSE, mob))
		return
	vv_log_datum_action(target, "deleted")
	if(isturf(target))
		var/turf/target_turf = target
		target_turf.ChangeTurf(/turf/space)
	else
		qdel(target)
