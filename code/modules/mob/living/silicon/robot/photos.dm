/mob/living/silicon/robot/proc/get_photo_ai()
	return connected_ai

/mob/living/silicon/robot/proc/photosync()
	var/mob/living/silicon/ai/master_ai = get_photo_ai()
	var/obj/item/camera/siliconcam/master_cam = master_ai?.ai_camera
	if(!master_cam || !ai_camera)
		return

	var/synced = FALSE
	// Sync borg images to the master AI.
	// We don't care about syncing the other way around
	for(var/obj/item/photo/borg_photo in ai_camera.aipictures)
		var/copied = FALSE
		for(var/obj/item/photo/ai_photo in master_cam.aipictures)
			if(borg_photo.id == ai_photo.id)
				copied = TRUE
				break
		if(!copied)
			master_cam.injectaialbum(borg_photo.copy(1), " (synced from [name])")
			synced = TRUE

	if(synced)
		to_chat(src, SPAN_NOTICE("Images synced with AI. Local images will be retained in the case of loss of connection with the AI."))
