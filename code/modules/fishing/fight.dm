// Adapted from Azure Peak's fish_movement.dm and Fishing.tsx. Fixed 50 ms steps
// keep the original acceleration and bounce behaviour independent of the browser frame rate.
#define FISHING_STEP_SECONDS 0.05
#define FISHING_TRACK_HEIGHT 1000
#define FISHING_FISH_HEIGHT 50
#define FISHING_FISH_MAX (FISHING_TRACK_HEIGHT - FISHING_FISH_HEIGHT)

/datum/fish_movement
	var/position = 0
	var/velocity = 0
	var/target
	var/velocity_limit = 0
	var/short_speed = 400
	var/long_speed = 200
	var/short_chance = 2.25
	var/long_chance = 0.0625
	var/acceleration
	var/interruptible = TRUE
	var/steps = 0

/datum/fish_movement/New(difficulty)
	..()
	position = rand(0, FISHING_FISH_MAX * 0.8)
	acceleration = 0.3 * difficulty + 0.5
	short_chance = jump_chance(short_chance, difficulty)
	long_chance = jump_chance(long_chance, difficulty)

/// Azure Peak's curve scales frequent jumps smoothly up to 100% at maximum difficulty.
/datum/fish_movement/proc/jump_chance(chance, difficulty)
	if(chance <= 1)
		return chance * difficulty
	var/right_angle = 1.570796
	return 100 * (difficulty / 100) ** (right_angle * (1 - arctan(chance / right_angle) / 90))

/datum/fish_movement/proc/move()
	steps++
	if(!isnull(target) && abs(target - position) < 6)
		target = null
	if(steps % 2 && (interruptible || isnull(target)) && prob(long_chance))
		var/above = FISHING_FISH_MAX - position
		var/distance = (above >= 100 && prob(above / max(position, 1) * 100)) ? above : -position
		target = position + distance * rand(75, 100) / 100
		velocity_limit = long_speed
	if(!isnull(target))
		velocity = velocity * 0.9 + (target - position) * acceleration * FISHING_STEP_SECONDS
	else if(steps % 2 && prob(short_chance))
		var/direction = (position > FISHING_FISH_MAX - 100 || (position >= 100 && prob(50))) ? -1 : 1
		target = clamp(position + direction * rand(100, 200), 0, FISHING_FISH_MAX)
		velocity_limit = short_speed
	velocity = clamp(velocity, -velocity_limit, velocity_limit)
	position = clamp(position + velocity * FISHING_STEP_SECONDS, 0, FISHING_FISH_MAX)

/datum/fish_movement/slow
	short_chance = 0
	long_chance = 1.5
	long_speed = 150
	interruptible = FALSE

/datum/fish_movement/zippy
	short_chance = parent_type::short_chance * 3

/datum/fish_movement/accelerando
	var/base_acceleration

/datum/fish_movement/accelerando/New(difficulty)
	..()
	base_acceleration = acceleration

/datum/fish_movement/accelerando/move()
	var/multiplier = 1 + min(1, steps * FISHING_STEP_SECONDS / 30)
	acceleration = base_acceleration * multiplier
	short_speed = initial(short_speed) * multiplier
	long_speed = initial(long_speed) * multiplier
	..()

/datum/fish_movement/choppy
	var/actual_position

/datum/fish_movement/choppy/move()
	var/last_position = position
	if(!isnull(actual_position))
		position = actual_position
	..()
	actual_position = position
	if(steps % 10)
		position = last_position

/datum/fish_movement/plunger

/datum/fish_movement/plunger/move()
	..()
	if(position >= FISHING_FISH_MAX * 0.96)
		target = 0
		velocity_limit = short_speed
		velocity = -short_speed

/// Only the direction of the player's input crosses the network. All scoring runs here.
/datum/fishing_fight
	var/datum/fish_movement/fish
	var/bait_position
	var/bait_height
	var/bait_speed = 0
	var/gravity = 800
	var/lift = 1200
	var/bounce
	var/bidirectional
	var/auto_reel
	/// -1 lowers a minnow lure, 0 releases the reel, 1 reels up.
	var/input_direction = 0
	var/completion
	var/gain = 5
	var/loss
	var/time_limit
	var/steps = 0
	var/on_target_steps = 0

/datum/fishing_fight/New(obj/item/fishing_rod/rod, obj/item/caught_fish/species, water_difficulty, bite_delay)
	..()
	var/difficulty = initial(species.difficulty) + water_difficulty + rod.difficulty
	if(istype(rod.bait, initial(species.favourite_bait)))
		difficulty -= 5
	difficulty = clamp(difficulty, 6, 75)
	var/fish_movement_type = initial(species.fish_movement_type)
	fish = new fish_movement_type(difficulty)
	bait_height = 360 - round(difficulty * 1.3)
	bait_position = clamp(fish.position + rand(-100, 100) - bait_height / 2, 0, FISHING_TRACK_HEIGHT - bait_height)
	time_limit = (50 SECONDS) - (35 SECONDS) * clamp((difficulty - 15) / 60, 0, 1)
	completion = 30 - difficulty * 0.15
	loss = rod.line.drain
	bounce = rod.hook.bounce
	bidirectional = istype(rod.hook, /obj/item/fishing_tackle/hook/minnow)
	if(rod.rig)
		gain++
		if(!istype(rod.rig, /obj/item/fishing_tackle/rig/sinker))
			gravity *= 0.75
	auto_reel = rod.auto_reel
	if(auto_reel)
		lift *= 0.75
		completion *= 1.3
	else if(bite_delay < 1 SECOND)
		completion *= 0.82
	else if(bite_delay >= 2.5 SECONDS)
		completion *= 1.2
	else if(bite_delay >= 2 SECONDS)
		completion *= 1.4

/datum/fishing_fight/Destroy()
	QDEL_NULL(fish)
	return ..()

/// Timers round up to whole server ticks. Keep movement and scoring on the same clock as the countdown.
/datum/fishing_fight/proc/advance_to(elapsed)
	var/target_steps = round(min(elapsed, time_limit) / (FISHING_STEP_SECONDS SECONDS))
	while(steps < target_steps && completion > 0 && completion < 100)
		advance()

/datum/fishing_fight/proc/advance()
	fish.move()
	if(auto_reel)
		var/distance = fish.position + FISHING_FISH_HEIGHT / 2 - bait_position - bait_height / 2
		input_direction = abs(distance) <= bait_height * 0.3 ? 0 : SIGN(distance)
		if(!bidirectional && input_direction < 0)
			input_direction = 0

	var/previous = bait_position
	var/upper_limit = FISHING_TRACK_HEIGHT - bait_height
	bait_position += bait_speed * FISHING_STEP_SECONDS
	if(bait_position > upper_limit || bait_position < 0)
		bait_position = clamp(bait_position, 0, upper_limit)
		bait_speed = (abs(bait_speed) > 150 && SIGN(bait_speed) != input_direction) ? -bait_speed * bounce : 0

	// Sweep between positions so a fast hook can't skip across a fish in a single step.
	var/overlap = max(previous, bait_position) + bait_height >= fish.position && min(previous, bait_position) <= fish.position + FISHING_FISH_HEIGHT
	var/acceleration = input_direction ? lift * input_direction : -gravity
	if(bidirectional && !input_direction)
		acceleration = -SIGN(bait_speed) * gravity
	var/change = acceleration * (overlap ? 0.6 : 1) * FISHING_STEP_SECONDS
	if(change * bait_speed < 0)
		bait_speed += SIGN(change) * min(abs(bait_speed), abs(change) * 1.8)
	if(bidirectional && !input_direction)
		bait_speed = SIGN(bait_speed) * max(0, abs(bait_speed) - abs(change))
	else
		bait_speed = clamp(bait_speed + change, -1800, 1800)

	steps++
	if(overlap)
		on_target_steps++
	completion = clamp(completion + (overlap ? gain : -loss) * FISHING_STEP_SECONDS, 0, 100)

/datum/fishing_fight/proc/size_multiplier()
	// Five seconds of grace keep the rating stable at the start of a fight.
	var/ratio = (on_target_steps * FISHING_STEP_SECONDS + 5) / (steps * FISHING_STEP_SECONDS + 5)
	if(ratio >= 0.75)
		return 1.3
	if(ratio >= 0.45)
		return 1
	return 0.8

#undef FISHING_FISH_MAX
#undef FISHING_FISH_HEIGHT
#undef FISHING_TRACK_HEIGHT
#undef FISHING_STEP_SECONDS
