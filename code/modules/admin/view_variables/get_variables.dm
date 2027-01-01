/client/proc/vv_prompt_value(title, current, autodetect = FALSE, allow_done = FALSE)
	var/list/types = list("Text", "Number", "Type path", "Reference", "Client", "Icon", "File", "Empty list", "Marked datum", "Null")
	if(allow_done)
		types.Insert(1, "Done")
	var/kind
	if(autodetect)
		if(istext(current))
			kind = "Text"
		else if(isnum(current))
			kind = "Number"
		else if(ispath(current))
			kind = "Type path"
		else if(isloc(current))
			kind = "Reference"
		else if(istype(current, /client))
			kind = "Client"
		else if(isicon(current))
			kind = "Icon"
		else if(isfile(current))
			kind = "File"
	if(!kind)
		kind = tgui_input_list(mob, "Select a value type", title, types)
	var/value
	switch(kind)
		if("Done")
			return list()
		if("Null")
			return list(null)
		if("Text")
			value = input(mob, "Enter text", title, istext(current) ? current : "") as null|text
		if("Number")
			value = input(mob, "Enter a number", title, isnum(current) ? current : 0) as null|num
		if("Type path")
			var/path = input(mob, "Enter a type path", title, ispath(current) ? "[current]" : "") as null|text
			value = text2path(path)
		if("Reference")
			value = input(mob, "Select a reference", title) as null|mob|obj|turf|area in world
		if("Client")
			value = input(mob, "Select a client", title) as null|anything in GLOB.clients
		if("Icon")
			value = input(mob, "Select an icon", title) as null|icon
		if("File")
			value = input(mob, "Select a file", title) as null|file
		if("Empty list")
			value = list()
		if("Marked datum")
			value = holder?.marked_datum
	if(!isnull(value))
		return list(value)
