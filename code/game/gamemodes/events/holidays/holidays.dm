//Uncommenting ALLOW_HOLIDAYS in config.txt will enable Holidays
GLOBAL_VAR(Holiday)

//Just thinking ahead! Here's the foundations to a more robust Holiday event system.
//It's easy as hell to add stuff. Just set Holiday to something using the switch (or something else)
//then use if(Holiday == "MyHoliday") to make stuff happen on that specific day only
//Please, Don't spam stuff up with easter eggs, I'd rather somebody just delete this than people cause
//the game to lag even more in the name of one-day content.

//////////////////////////////////////////////////////////////////////////////////////////////////////////
//ALSO, MOST IMPORTANTLY: Don't add stupid stuff! Discuss bonus content with Project-Heads first please!//
//////////////////////////////////////////////////////////////////////////////////////////////////////////
//																							~Carn

/hook/startup/proc/updateHoliday()
	Get_Holiday()
	return 1

//sets up the Holiday global variable. Shouldbe called on game configuration or something.
/proc/Get_Holiday()
	if(!GLOB.Holiday)	return		// Holiday stuff was not enabled in the config!

	GLOB.Holiday = null				// reset our switch now so we can recycle it as our Holiday name

	var/YY	=	text2num(time2text(world.timeofday, "YY")) 	// get the current year
	var/MM	=	text2num(time2text(world.timeofday, "MM")) 	// get the current month
	var/DD	=	text2num(time2text(world.timeofday, "DD")) 	// get the current day

	//Main switch. If any of these are too dumb/inappropriate, or you have better ones, feel free to change whatever
	switch(MM)
		if(1)	//Jan
			switch(DD)
				if(1)							GLOB.Holiday = "New Year's Day"
				if(2)							GLOB.Holiday = "Xanan Founding Day"
				if(9)							GLOB.Holiday = "Tajaran Coming of Dawn"
				if(15)							GLOB.Holiday = "New Kingdom of Adhomai Ice Waltz"
				if(18)							GLOB.Holiday = "Red Coalition Secession Day"
				if (22)
					if(YY==23)					GLOB.Holiday = "Lunarian Zhongqiu Jie Festival"

		if(2)	//Feb
			switch(DD)
				if(1)							GLOB.Holiday = "C'thur Independence Day"
				if(3)							GLOB.Holiday = "Dominian Feast of Devotion"
				if(10)
					if(YY==24)					GLOB.Holiday = "Lunarian Zhongqiu Jie Festival and New Gibson Thorrablot"
					else						GLOB.Holiday = "New Gisbon Thorrablot"

				if(14)							GLOB.Holiday = "Valentine's Day"
				if(29)							GLOB.Holiday = "Leap Day"


		if(3)	//Mar
			switch(DD)
				if(4)							GLOB.Holiday = "People's Republic of Adhomai Victory Day"
				if(11)							GLOB.Holiday = "Assunzioni Assumption of the Fading Lights"
				if(17)							GLOB.Holiday = "St. Patrick's Day"
				if(20)							GLOB.Holiday = "Spring Vernal Equinox"
				if(28)							GLOB.Holiday = "All-Xanu Peace Day"
				if(31)
					if(YY == 24)  				GLOB.Holiday = "Easter"

		if(4)	//Apr
			switch(DD)
				if(1)							GLOB.Holiday = "April Fool's Day"
				if(3)							GLOB.Holiday = "Dominian Feast of Faith"
				if(9)
					GLOB.Holiday = "Silversun Festival of the Silver Seas"
					if(YY == 23 && prob(50))				GLOB.Holiday = "Easter"
				if(20)
					if(YY == 25) 				GLOB.Holiday = "Easter"
				if(22)							GLOB.Holiday = "Earth Day"

		if(5)	//May
			switch(DD)
				if(1)							GLOB.Holiday = "International Workers' Day"
				if(5)							GLOB.Holiday = "Tau Ceti Republic Day"
				if(6)							GLOB.Holiday = "Eridani Diversity Day"
				if(14)							GLOB.Holiday = "Galatean Graduation Day"
				if(22)							GLOB.Holiday = "Dominian Worker's Day"
				if(30)							GLOB.Holiday = "People's Republic of Adhomai President's Day"

		if(6)	//Jun
			switch(DD)
				if(6)							GLOB.Holiday = "Mictlani Tago de Eksterterano"
				if(8)							GLOB.Holiday = "Northern Wildlands Intervention Day"
				if(14)
					GLOB.Holiday = "New Gibson Remembrance Day"
					if(prob(50))				GLOB.Holiday = "Skrell Qu'Qyu-Poxii"
				if(15)							GLOB.Holiday = "Colettish Republic Day"
				if(19) GLOB.Holiday = "Thyellan Neon Night Rememberance Day"
				if(18)							GLOB.Holiday = "Callistean Landfall Day"
				if(22)							GLOB.Holiday = "Colettish Civil Guard Day"
				if(26)							GLOB.Holiday = "Callistean Pigeon Day"

		if(7)	//Jul
			switch(DD)
				if(1)							GLOB.Holiday = "Xanan Election Day"
				if(4)
					GLOB.Holiday = "DPRA Democratic Revolution Day"
					if(prob(50))				GLOB.Holiday = "DPRA Liberation Day"
				if(7)							GLOB.Holiday = "Dominian Founding Day"
				if(16)							GLOB.Holiday = "Lunarian Apollo Day"
				if(17)							GLOB.Holiday = "Solarian Reunification Day"
				if(29)							GLOB.Holiday = "Dominian Victory Day"


		if(8)	//Aug
			switch(DD)
				if(1)							GLOB.Holiday = "Himean Independence Day"
				if(13)							GLOB.Holiday = "Xanan Independence Day"
				if(19)							GLOB.Holiday = "Damascene Independence Day"
				if(21)							GLOB.Holiday = "Venusian Ascension Day"
				if(27)							GLOB.Holiday = "Vaurca Hive War Commemoration"

		if(9)	//Sep
			switch(DD)
				if(3)							GLOB.Holiday = "Dominian Feast of Joy"
				if(5)							GLOB.Holiday = "Si'akh Final Judgement Day"
				if(19)							GLOB.Holiday = "Talk-Like-a-Pirate Day"
				if(24)							GLOB.Holiday = "Tau Ceti Heritage Day"

		if(10)	//Oct
			switch(DD)
				if(1)							GLOB.Holiday = "Frontier Victory Day"
				if(5)							GLOB.Holiday = "Colettish Colonization Day"
				if(9)							GLOB.Holiday = "K'lax Technology Day"
				if(16)							GLOB.Holiday = "Galatean Federation Day"
				if(27)							GLOB.Holiday = "New Kingdom of Adhomai Day of Rightful Restoration"
				if(31)
					GLOB.Holiday = "Halloween"
					if(YY == 24)  				GLOB.Holiday = "Halloween and the day of Shi-rra Arr’Kahata"

		if(11)	//Nov
			switch(DD)
				if(1)							GLOB.Holiday = "Dia de los Muertos"
				if(17)							GLOB.Holiday = "Dominian Navy Day"
				if(18)							GLOB.Holiday = "Kulkarni Day"
				if(24)							GLOB.Holiday = "Konyang Independence Day"
				if(26)							GLOB.Holiday = "Tajaran Armistice Day"
				if(28)							GLOB.Holiday = "Interstellar Peace Day"

		if(12)	//Dec
			switch(DD)
				if(3)							GLOB.Holiday = "Dominian Feast of Renewal"
				if(7)							GLOB.Holiday = "Unathi Keeping of Memories"
				if(15)							GLOB.Holiday = "Lunarian Pervoprohodets Day"
				if(24)							GLOB.Holiday = "Christmas Eve"
				if(25)							GLOB.Holiday = "Christmas"
				if(26)							GLOB.Holiday = "Boxing Day"
				if(27)							GLOB.Holiday = "New Gibson Unity Day"
				if(31)							GLOB.Holiday = "New Year's Eve"

	if(!GLOB.Holiday)
		//Friday the 13th
		if(DD == 13)
			if(time2text(world.timeofday, "DDD") == "Fri")
				GLOB.Holiday = "Friday the 13th"

//Allows GA and GM to set the Holiday variable
/client/proc/Set_Holiday(T as text|null)
	set name = "Set Holiday"
	set category = "Fun"
	set desc = "Force-set the Holiday variable to make the game think it's a certain day. Set to 'None' to unset the Holiday"
	if(!check_rights(R_SERVER))
		return FALSE

	if(!T)
		T = tgui_input_text(src, "Type in a holiday below, or type 'None' to unset any holiday", "What Holiday is today?", "")
		if(!T)
			return FALSE
	else if (T == "None")
		GLOB.Holiday = null
		message_admins(SPAN_NOTICE("ADMIN: Event: [key_name(src)] unset today's Holiday."))
		log_admin("[key_name(src)] unset today's Holiday")
		return TRUE

	GLOB.Holiday = T

	Holiday_Game_Start()

	message_admins(SPAN_NOTICE("ADMIN: Event: [key_name(src)] force-set Holiday to \"[GLOB.Holiday]\""))
	log_admin("[key_name(src)] force-set Holiday to \"[GLOB.Holiday]\"")
	return TRUE

//Run at the  start of a round
/proc/Holiday_Game_Start()
	if(GLOB.Holiday)
		to_world(SPAN_NOTICE("and..."))
		to_world(FONT_LARGE("Happy [GLOB.Holiday] Everybody!"))
		switch(GLOB.Holiday)			//special holidays
			if("Easter")
				Easter_Game_Start()
			if("Christmas Eve","Christmas")
				Christmas_Game_Start()

	return
