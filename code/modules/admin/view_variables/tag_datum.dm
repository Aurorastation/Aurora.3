/client/proc/vv_toggle_tag(datum/target)
	var/datum/weakref/tagged = WEAKREF(target)
	var/tag_index = holder.tagged_datums?.Find(tagged)
	if(tag_index)
		LAZYREMOVE(holder.tagged_datums, tagged)
		vv_update_display(target, "tagged", "")
		for(var/index in tag_index to length(holder.tagged_datums))
			var/datum/weakref/shifted_tag = holder.tagged_datums[index]
			var/datum/shifted_target = shifted_tag.resolve()
			if(shifted_target)
				vv_update_display(shifted_target, "tagged", VV_MSG_TAGGED(index))
	else
		LAZYADD(holder.tagged_datums, tagged)
		vv_update_display(target, "tagged", VV_MSG_TAGGED(length(holder.tagged_datums)))

/client/proc/vv_open_tagged_datum()
	var/list/choices = list()
	for(var/datum/weakref/tagged as anything in holder.tagged_datums?.Copy())
		var/datum/tagged_target = tagged.resolve()
		if(QDELETED(tagged_target))
			LAZYREMOVE(holder.tagged_datums, tagged)
		else
			choices["[tagged_target] ([REF(tagged_target)])"] = tagged
	var/choice = tgui_input_list(mob, "Select a tagged datum", "Tagged Datums", choices)
	var/datum/weakref/tagged = choices[choice]
	if(tagged && check_rights(0, FALSE, mob))
		debug_variables_open(tagged.resolve())
