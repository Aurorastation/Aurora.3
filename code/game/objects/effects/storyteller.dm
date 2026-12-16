// this is wordy as hell but it works and is easy to read
/obj/effect/landmark/normal_round_storyteller
	name = "storyteller spawner for non-odyssey rounds"

/obj/effect/landmark/normal_round_storyteller/Initialize(mapload)
	..()
	if(!SSodyssey.non_odyssey_storyteller_landmark)
		SSodyssey.non_odyssey_storyteller_landmark = src
		return INITIALIZE_HINT_NORMAL
	else
		return INITIALIZE_HINT_QDEL

/obj/effect/landmark/normal_round_storyteller/Destroy()
	if(SSodyssey.non_odyssey_storyteller_landmark == src)
		SSodyssey.non_odyssey_storyteller_landmark = null
	return ..()
