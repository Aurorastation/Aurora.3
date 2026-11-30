GLOBAL_VAR(create_object_html)

/datum/admins/proc/create_object(var/mob/user)
	if (!GLOB.create_object_html)
		var/objectjs = null
		objectjs = jointext(typesof(/obj), ";")
		GLOB.create_object_html = file2text('html/create_object.html')
		GLOB.create_object_html = replacetext(GLOB.create_object_html, "null /* object types */", "\"[objectjs]\"")

	user << browse(replacetext(GLOB.create_object_html, "/* ref src */", "[REF(src)]"), "window=create_object;size=600x600")
