/client/proc/vv_mark_datum(list/href_list)
	if(!check_rights(0))	return

	var/datum/D = GET_VV_TARGET
	if(!istype(D))
		to_chat(usr, "This can only be done to instances of type /datum")
		return

	var/datum/previous = holder.marked_datum
	holder.marked_datum = D
	if(previous && previous != D)
		vv_update_display(previous, "marked", "")
	vv_update_display(D, "marked", VV_MSG_MARKED)
	return TRUE
