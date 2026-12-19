
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
// Depth scanner - scans rock turfs / boulders and tells players if there is anything interesting inside, logs all finds + coordinates + times

//also known as the x-ray diffractor
/obj/item/depth_scanner
	name = "depth analysis scanner"
	desc = "Used to check spatial depth and density of rock outcroppings."
	icon = 'icons/obj/item/scanner.dmi'
	icon_state = "depth_scanner"
	item_state = "depth_scanner"
	contained_sprite = TRUE
	w_class = WEIGHT_CLASS_SMALL
	slot_flags = SLOT_BELT
	var/list/positive_locations = list()
	var/datum/depth_scan/current
	var/datum/device_power_supply/power_supply
	var/scan_power_cost = 10

/obj/item/depth_scanner/Initialize()
	. = ..()
	power_supply = new(src, /obj/item/cell/device, FALSE)

/obj/item/depth_scanner/Destroy()
	QDEL_NULL(power_supply)
	return ..()

/obj/item/depth_scanner/emp_act(severity)
	. = ..()
	power_supply.emp_act(severity)

/obj/item/depth_scanner/feedback_hints(mob/user, distance, is_adjacent)
	. += ..()
	if(distance <= 1)
		if(power_supply?.cell)
			. += "Its power cell has <b>[round(power_supply.cell.percent())]%</b> charge remaining."
		else
			. += SPAN_WARNING("It has no power cell installed.")

/obj/item/depth_scanner/mechanics_hints(mob/user, distance, is_adjacent)
	. += ..()
	. += "A standard device cell powers twenty-five scans."

/obj/item/depth_scanner/get_cell()
	return power_supply?.cell

/obj/item/depth_scanner/attack_hand(mob/user)
	if(user.is_holding_offhand(src) && power_supply?.cell)
		power_supply.eject_cell(user)
		return
	return ..()

/obj/item/depth_scanner/attackby(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/cell))
		power_supply.install_cell(attacking_item, user)
		return
	return ..()

/datum/depth_scan
	var/time = ""
	var/coords = ""
	var/depth = 0
	var/clearance = 0
	var/record_index = 1
	var/dissonance_spread = 1
	var/material = "unknown"
	var/is_boulder = FALSE

/proc/get_suspension_field_name(carrier_material)
	switch(carrier_material)
		if("carbon")
			return "Diffracted Carbon Dioxide Laser"
		if("potassium")
			return "Potassium Refrigerant Cloud"
		if("nitrogen")
			return "Nitrogen Tracer Field"
		if("mercury")
			return "Mercury Dispersion Wave"
		if("iron")
			return "Iron Wafer Conduction Field"
	return "None Required"

/obj/item/depth_scanner/proc/scan_atom(var/mob/user, var/atom/A)
	if(!power_supply.use_per_use(scan_power_cost))
		balloon_alert(user, "not enough charge!")
		return
	user.visible_message(SPAN_NOTICE("[visual_actor(user)] scans [visual_actor(A)], the air around them humming gently."))
	var/arch_skill = GET_SKILL_LEVEL(user, ARCHAOLOGY_SKILL_COMPONENT) || SKILL_LEVEL_UNFAMILIAR
	if(istype(A,/turf/simulated/mineral))
		var/turf/simulated/mineral/M = A
		if((M.finds && M.finds.len) || M.artifact_find)

			//create a new scanlog entry
			var/datum/depth_scan/D = new()
			D.coords = "[M.x].[rand(0,9)]:[M.y].[rand(0,9)]:[10 * M.z].[rand(0,9)]"
			D.time = worldtime2text()
			D.record_index = positive_locations.len + 1
			D.material = M.mineral ? M.mineral.display_name : "Rock"

			//find the first artifact and store it
			if(M.finds.len)
				var/datum/find/F = M.finds[1]
				D.depth = F.excavation_required * 2		//0-100% and 0-200cm
				D.clearance = F.clearance_range * 2
				D.material = get_responsive_reagent(F.find_type)

			positive_locations.Add(D)

			for(var/mob/L in range(src, 1))
				to_chat(L, SPAN_NOTICE("[icon2html(src, L)] [src] pings."))
				playsound(loc, 'sound/machines/twobeep.ogg', 40)

	else if(istype(A,/obj/structure/boulder))
		var/obj/structure/boulder/B = A
		if(B.artifact_find)
			//create a new scanlog entry
			var/datum/depth_scan/D = new()
			D.coords = "[10 * B.x].[rand(0,9)]:[10 * B.y].[rand(0,9)]:[10 * B.z].[rand(0,9)]"
			D.time = worldtime2text()
			D.record_index = positive_locations.len + 1
			D.is_boulder = TRUE

			//these values are arbitrary unless the user is a Professional xenoarchaeologist
			if(arch_skill >= SKILL_LEVEL_PROFESSIONAL)
				D.depth = 2 * B.excavation_level
				D.clearance = 200 - (2 * B.excavation_level)
			else
				D.depth = rand(75,100)
				D.clearance = rand(5,25)
			D.dissonance_spread = rand(750,2500) / 100

			positive_locations.Add(D)

			for(var/mob/L in range(src, 1))
				to_chat(L, SPAN_NOTICE("[icon2html(src, L)] [src] pings [pick("madly","wildly","excitedly","crazily")]!"))
				playsound(loc, 'sound/machines/triplebeep.ogg', 40)
		else if(arch_skill >= SKILL_LEVEL_PROFESSIONAL)
			to_chat(user, SPAN_NOTICE("[icon2html(src, user)] [src] emits a flat tone—your experience tells you \the [B] is solid rock with no artifact inside (excavated to [2 * B.excavation_level]cm)."))

/obj/item/depth_scanner/attack_self(var/mob/user as mob)
	return src.interact(user)

/obj/item/depth_scanner/interact(var/mob/user as mob)
	var/arch_skill = GET_SKILL_LEVEL(user, ARCHAOLOGY_SKILL_COMPONENT) || SKILL_LEVEL_UNFAMILIAR
	var/dat = "<b>Co-ordinates with positive matches</b><br>"
	dat += "<A href='byond://?src=[REF(src)];clear=0'>== Clear all ==</a><br>"
	if(current)
		dat += "Time: [current.time]<br>"
		dat += "Coords: [current.coords]<br>"
		if(current.is_boulder && arch_skill >= SKILL_LEVEL_PROFESSIONAL)
			dat += "Boulder excavation depth: [current.depth] cm / 200 cm<br>"
			dat += "Remaining margin before collapse: [current.clearance] cm<br>"
		else
			dat += "Anomaly depth: [current.depth] cm<br>"
			dat += "Clearance above anomaly depth: [current.clearance] cm<br>"
		dat += "Dissonance spread: [current.dissonance_spread]<br>"
		var/index = GLOB.responsive_carriers.Find(current.material)
		if(index > 0 && index <= GLOB.finds_as_strings.len)
			dat += "Anomaly material: [GLOB.finds_as_strings[index]]<br>"
			if(arch_skill >= SKILL_LEVEL_TRAINED)
				dat += "Recommended suspension field: <b>[get_suspension_field_name(current.material)]</b><br>"
		else
			dat += "Anomaly material: Unknown<br>"
		dat += "<A href='byond://?src=[REF(src)];clear=[current.record_index]'>clear entry</a><br>"
	else
		dat += "Select an entry from the list<br>"
		dat += "<br>"
		dat += "<br>"
		dat += "<br>"
		dat += "<br>"
	dat += "<hr>"
	if(positive_locations.len)
		for(var/index=1, index<=positive_locations.len, index++)
			var/datum/depth_scan/D = positive_locations[index]
			dat += "<A href='byond://?src=[REF(src)];select=[index]'>[D.time], coords: [D.coords]</a><br>"
	else
		dat += "No entries recorded."
	dat += "<hr>"
	dat += "<A href='byond://?src=[REF(src)];refresh=1'>Refresh</a><br>"
	dat += "<A href='byond://?src=[REF(src)];close=1'>Close</a><br>"

	var/datum/browser/scanner_win = new(user, "depth_scanner", capitalize_first_letters(name), 300, 500)
	scanner_win.set_content(dat)
	scanner_win.open()

/obj/item/depth_scanner/Topic(href, href_list)
	..()
	usr.set_machine(src)

	if(href_list["select"])
		var/index = text2num(href_list["select"])
		if(index && index <= positive_locations.len)
			current = positive_locations[index]
	else if(href_list["clear"])
		var/index = text2num(href_list["clear"])
		if(index)
			if(index <= positive_locations.len)
				var/datum/depth_scan/D = positive_locations[index]
				positive_locations.Remove(D)
				qdel(D)
		else
			//GC will hopefully pick them up before too long
			positive_locations = list()
			qdel(current)
	else if(href_list["close"])
		usr.unset_machine()
		usr << browse(null, "window=depth_scanner")

	updateSelfDialog()
