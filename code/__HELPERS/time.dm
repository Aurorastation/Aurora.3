#define TIME_OFFSET GLOB.config.time_offset

var/roundstart_hour = 0
var/round_start_time

//Returns the world time in english
/proc/worldtime2text(time = world.time, timeshift = 1)
	if(!roundstart_hour)
		roundstart_hour = REALTIMEOFDAY - (TIME_OFFSET HOURS)
	return timeshift ? time2text(time+roundstart_hour, "hh:mm") : time2text(time, "hh:mm")

/proc/worldtime2hours()
	if (!roundstart_hour)
		worldtime2text()
	. = text2num(time2text(world.time+roundstart_hour, "hh"))

/proc/worldtime2minutes()
	if (!roundstart_hour)
		worldtime2text()
	. = text2num(time2text(world.time+roundstart_hour, "mm"))

/proc/worlddate2text()
	return num2text(GLOB.game_year) + "-" + time2text(world.timeofday, "MM-DD")

/proc/time_stamp()
	return time2text(world.timeofday, "hh:mm:ss")


/**
 * Check if specific day of the year
 *
 * * month - month in integer form
 * * day - day in integer form
 *
 * Returns TRUE if the passed month/day is the current server world date
 */
/proc/isDay(var/month, var/day)
	if(isnum(month) && isnum(day))
		// Get the current month
		var/MM = text2num(time2text(world.timeofday, "MM"))
		// Get the current day
		var/DD = text2num(time2text(world.timeofday, "DD"))
		if(month == MM && day == DD)
			return 1

		// Uncomment this out when debugging!
		//else
			//return 1

var/real_round_start_time

/**
 * Real time since round has started, in ticks.
 */
/proc/get_round_duration()
	return real_round_start_time ? (REALTIMEOFDAY - real_round_start_time) : 0

/**
 * Real time since round has started, in hours and minutes.
 */
/proc/get_round_duration_formatted()
	var/duration = get_round_duration()
	var/hour = "[ round(duration / ( 1 HOUR) ) ]"
	var/minute = "[ round(duration / (1 MINUTE) ) % 60 ]"
	if(length(hour) == 1)
		hour = "0" + hour
	if(length(minute) == 1)
		minute = "0" + minute

	return "[hour]:[minute]"

/var/midnight_rollovers = 0
/var/rollovercheck_last_timeofday = 0
/proc/update_midnight_rollover()
	// TIME IS GOING BACKWARDS!
	if (world.timeofday < rollovercheck_last_timeofday)
		midnight_rollovers += 1
	rollovercheck_last_timeofday = world.timeofday
	return midnight_rollovers

/**
 * Returns the current UTC day count since January 1, 2000.
 */
/proc/get_current_irl_day()
	return round(world.realtime / (1 DAY))

/**
 * Returns the elapsed IRL days (including fractional days) between a saved (day, timeofday) pair and a target (day, timeofday) pair.
 */
/proc/get_elapsed_irl_days(saved_day, saved_timeofday, current_day = get_current_irl_day(), current_timeofday = world.timeofday)
	return (current_day - saved_day) + ((current_timeofday - saved_timeofday) / (1 DAY))

/**
 * Returns timestamp in a SQL- and ISO 8601-friendly format.
 */
/proc/SQLtime(timevar)
	if(!timevar)
		timevar = world.realtime
	return time2text(timevar, "YYYY-MM-DD hh:mm:ss")

/**
 * Returns "watch handle" (really just a timestamp :V)
 */
/proc/start_watch()
	return REALTIMEOFDAY

/**
 * Returns number of seconds elapsed.
 * @param wh number The "Watch Handle" from start_watch(). (timestamp)
 */
/proc/stop_watch(wh)
	return round(0.1 * (REALTIMEOFDAY - wh), 0.1)

/**
 * Returns a text value of a given # of deciseconds in hours, minutes, or seconds.
 */
/proc/DisplayTimeText(time_value, round_seconds_to = 0.1)
	var/second = FLOOR_FLOAT(time_value * 0.1, round_seconds_to)
	if(!second)
		return "right now"
	if(second < 60)
		return "[second] second[(second != 1)? "s":""]"
	var/minute = FLOOR_FLOAT(second / 60, 1)
	second = FLOOR_FLOAT(MODULUS(second, 60), round_seconds_to)
	var/secondT
	if(second)
		secondT = " and [second] second[(second != 1)? "s":""]"
	if(minute < 60)
		return "[minute] minute[(minute != 1)? "s":""][secondT]"
	var/hour = FLOOR_FLOAT(minute / 60, 1)
	minute = MODULUS(minute, 60)
	var/minuteT
	if(minute)
		minuteT = " and [minute] minute[(minute != 1)? "s":""]"
	if(hour < 24)
		return "[hour] hour[(hour != 1)? "s":""][minuteT][secondT]"
	var/day = FLOOR_FLOAT(hour / 24, 1)
	hour = MODULUS(hour, 24)
	var/hourT
	if(hour)
		hourT = " and [hour] hour[(hour != 1)? "s":""]"
	return "[day] day[(day != 1)? "s":""][hourT][minuteT][secondT]"

/**
 * Returns a text value of a given # of deciseconds in hours, minutes, or seconds.
 * Returns time in style of 00, 00:00, OR 00:00:00.
 */
/proc/DisplayTimeTextDense(time_value, round_seconds_to = 0.1)
	var/second = FLOOR_FLOAT(time_value * 0.1, round_seconds_to)
	if(second < 60 && second > 9)
		return "[second]"
	else if (second < 10)
		return "0[second]"
	var/minute = FLOOR_FLOAT(second / 60, 1)
	second = FLOOR_FLOAT(MODULUS(second, 60), round_seconds_to)
	var/secondT
	if(second)
		if(second > 9)
			secondT = "[second]"
		else if(second)
			secondT = "0[second]"
		else
			secondT = "00"
	if(minute < 60 && minute > 9)
		return "[minute]:[secondT]"
	else if (minute < 10)
		return "0[minute]:[secondT]"
	var/hour = FLOOR_FLOAT(minute / 60, 1)
	minute = MODULUS(minute, 60)
	var/minuteT
	if(minute)
		if(minute > 9)
			minuteT = "[minute]"
		else if(minute)
			minuteT = "0[minute]"
		else
			minuteT = "00"
	if(hour > 9)
		return "[hour]:[minuteT]:[secondT]"
	else
		return "0[hour]:[minuteT]:[secondT]"

/**
 * The current time on Adhomai
 */
/proc/tajaran_time()
	var/adhomian_time = worldtime2hours()
	var/adhomian_minute = worldtime2minutes()
	var/adhomian_day = tajaran_date()
	if(ISEVEN(adhomian_day))
		adhomian_time += 24
	if(adhomian_minute < 10) // make it display 5:08 instead of 5:8 when the time is in single digits
		adhomian_minute = "0[adhomian_minute]"
	return "[adhomian_time]:[adhomian_minute]"

/**
 * The current month/season on Adhomai
 */
/proc/tajaran_month()
	var/static/months = list("Menshe-aysaif", "Sil'nryy-aysaif", "Menshe-rhazzimy", "Sil'nryy-rhazzimy")

	var/adhomian_month = text2num(time2text(world.time, "MM"))

	adhomian_month = months[Ceiling(adhomian_month/3)]

	return adhomian_month

/**
 * The current date on Adhomai
 */
/proc/tajaran_date()
	var/adhomian_day = text2num(time2text(world.time, "DD"))
	var/current_month = text2num(time2text(world.time, "MM"))
	switch(current_month)
		if(2, 5, 8, 11)
			adhomian_day += 31
		if(6, 9, 12)
			adhomian_day += 61
		if(3)
			adhomian_day += 59 + isLeap(text2num(time2text(world.realtime, "YYYY"))) // we can conveniently use the result of `isLeap` to add 1 when we are in a leap year

	adhomian_day = FLOOR(adhomian_day / 2, 1)

	return adhomian_day

/**
 * The current year on Adhomai
 */
/proc/tajaran_year()
	return GLOB.game_year + 1158

/**
 * The full year, month and date on Adhomai
 */
/proc/tajaran_full_date()
	var/adhomian_month = text2num(time2text(world.time, "MM"))
	adhomian_month = Ceiling(adhomian_month/3)
	return "[tajaran_year()]-[adhomian_month]-[tajaran_date()]"

/**
 * Returns TRUE if the provided year/month/day form a valid birthdate.
 * Allows signed years so ancient species can have birth years before year 1.
 */
/proc/is_valid_birthdate(year, month, day)
	if(!isnum(year) || !isnum(month) || !isnum(day))
		return FALSE

	if(month < 1 || month > 12)
		return FALSE

	var/list/days_in_month = list(31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
	var/max_day = days_in_month[month]

	if(month == 2 && isLeap(year))
		max_day = 29

	return day >= 1 && day <= max_day

/**
 * Formats a year/month/day into a stored birthdate string.
 * Positive year example: 2440-01-01
 * Negative year example: -27532-01-01
 */
/proc/format_birthdate(year, month, day)
	var/month_text = month < 10 ? "0[month]" : "[month]"
	var/day_text = day < 10 ? "0[day]" : "[day]"

	return "[year]-[month_text]-[day_text]"

/**
 * Parses a stored birthdate string into list("year", "month", "day").
 * Supports both YYYY-MM-DD and signed negative years like -27532-01-01.
 */
/proc/parse_birthdate(birthdate)
	if(!birthdate)
		return null

	var/first_dash = findtext(birthdate, "-", 2)
	if(!first_dash)
		return null

	var/second_dash = findtext(birthdate, "-", first_dash + 1)
	if(!second_dash)
		return null

	var/year = text2num(copytext(birthdate, 1, first_dash))
	var/month = text2num(copytext(birthdate, first_dash + 1, second_dash))
	var/day = text2num(copytext(birthdate, second_dash + 1))

	if(isnull(year) || isnull(month) || isnull(day))
		return null

	if(!is_valid_birthdate(year, month, day))
		return null

	return list(
		"year" = year,
		"month" = month,
		"day" = day
	)

/**
 * Formats a stored birthdate for player-facing display.
 * Negative stored years are shown as BCE while storage remains signed numeric.
 */
/proc/display_birthdate(birthdate)
	var/list/parsed_birthdate = parse_birthdate(birthdate)
	if(!parsed_birthdate)
		return birthdate

	var/year = parsed_birthdate["year"]
	var/month = parsed_birthdate["month"]
	var/day = parsed_birthdate["day"]

	var/month_text = month < 10 ? "0[month]" : "[month]"
	var/day_text = day < 10 ? "0[day]" : "[day]"

	if(year < 0)
		return "[abs(year)] BCE-[month_text]-[day_text]"

	return "[year]-[month_text]-[day_text]"

/**
 * Converts an existing numeric age into a fallback birthdate.
 * Used for migration from legacy age-only characters.
 */
/proc/birthdate_from_age(age)
	age = text2num(age)
	if(!age)
		age = 30

	return format_birthdate(GLOB.game_year - age, 1, 1)

/**
 * Calculates current character age from a stored birthdate.
 */
/proc/birthdate_to_age(birthdate)
	var/list/parsed_birthdate = parse_birthdate(birthdate)
	if(!parsed_birthdate)
		return null

	var/year = parsed_birthdate["year"]
	var/month = parsed_birthdate["month"]
	var/day = parsed_birthdate["day"]

	var/current_month = text2num(time2text(world.timeofday, "MM"))
	var/current_day = text2num(time2text(world.timeofday, "DD"))

	var/age = GLOB.game_year - year

	if(current_month < month || (current_month == month && current_day < day))
		age--

	return age
/**
 * Shifts a stored birthdate by a number of years while preserving month/day when possible.
 * If the target year cannot support the original day, such as February 29 on a non-leap year,
 * the day is reduced until the date is valid.
 */
/proc/shift_birthdate_year(birthdate, year_shift)
	var/list/parsed_birthdate = parse_birthdate(birthdate)
	if(!parsed_birthdate)
		return null

	var/year = parsed_birthdate["year"] + year_shift
	var/month = parsed_birthdate["month"]
	var/day = parsed_birthdate["day"]

	while(day > 1 && !is_valid_birthdate(year, month, day))
		day--

	if(!is_valid_birthdate(year, month, day))
		return null

	return format_birthdate(year, month, day)
