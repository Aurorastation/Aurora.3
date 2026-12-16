// One processing pass emits one burst. Bound emitters can be queued again.
/datum/effect_system/sparks
	var/amount = 1
	var/list/spread = list()

/datum/effect_system/sparks/New(atom/movable/loc, start_immediately = TRUE, amt = 1, list/spread_dirs = list())
	// Configure everything before the emitter can enter the processing queue.
	..(FALSE)
	if(!QDELETED(loc))
		set_loc(loc)
	amount = max(0, round(amt))
	spread = spread_dirs ? spread_dirs.Copy() : list()
	if(start_immediately && location)
		queue()

// Map effect emitters use the older effect-system interface.
/datum/effect_system/sparks/proc/attach(atom/target)
	bind(target)

/datum/effect_system/sparks/proc/set_up(n = 1, cardinals_only = FALSE, turf/spawn_at, direction = NONE)
	amount = max(0, round(n))
	set_loc(spawn_at)
	if(direction)
		spread = list(direction)
	else
		spread = cardinals_only ? GLOB.cardinals.Copy() : GLOB.alldirs.Copy()

/datum/effect_system/sparks/proc/start()
	queue()


/datum/effect_system/sparks/process()
	if(holder && QDELETED(holder))
		return EFFECT_DESTROY
	. = ..()
	var/turf/spawn_at = location
	if(!spawn_at || amount <= 0)
		return .
	// Sound belongs to the burst, rather than stacking once per particle.
	playsound(spawn_at, SFX_SPARKS, 100, TRUE, extrarange = SHORT_RANGE_SOUND_EXTRARANGE)
	for(var/index = 1, index <= amount, index++)
		// The first particle remains on the source tile, as before.
		var/direction = index > 1 && length(spread) ? pick(spread) : NONE
		emit_particle(spawn_at, direction)

/datum/effect_system/sparks/proc/emit_particle(turf/spawn_at, direction)
	var/obj/effect/visual/sparks/particle = new(spawn_at)
	particle.start(direction)
	return particle
