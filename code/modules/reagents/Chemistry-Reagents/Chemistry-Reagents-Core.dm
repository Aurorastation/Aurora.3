/singleton/reagent/blood
	name = "Blood"
	reagent_state = LIQUID
	pharmacology_skill_required = SKILL_LEVEL_FAMILIAR
	metabolism = REM * 5
	color = "#C80000"
	taste_description = "iron"
	taste_mult = 1.3

	glass_icon_state = "glass_red"
	glass_name = "glass of tomato juice"
	glass_desc = "Are you sure this is tomato juice?"

	fallback_specific_heat = 3.617

	value = 2

/singleton/reagent/blood/initialize_data(newdata, datum/reagents/holder)
	. = ..()
	if(.)
		LAZYINITLIST(.["trace_chem"])

/singleton/reagent/blood/proc/handle_trace_chems(var/datum/reagents/holder)
	var/list/trace_chems = holder.reagent_data[type]["trace_chem"]
	for(var/chem in trace_chems)
		var/singleton/reagent/R = GET_SINGLETON(chem)
		trace_chems[chem] = trace_chems[chem] - (R.metabolism / 10) // work your way out of the body but at 10th the speed
		if(trace_chems[chem] < 0)
			trace_chems -= chem
	holder.reagent_data[type]["trace_chem"] = trace_chems

/singleton/reagent/blood/mix_data(var/list/newdata, var/newamount, var/datum/reagents/holder)
	var/list/data = ..()

	if(LAZYACCESS(newdata, "trace_chem"))
		var/list/other_chems = LAZYACCESS(newdata, "trace_chem")
		if(!data)
			data = newdata.Copy()
		else if(!length(data["trace_chem"]))
			data["trace_chem"] = other_chems.Copy()
		else
			var/list/my_chems = data["trace_chem"]
			for(var/chem in other_chems)
				my_chems[chem] = my_chems[chem] + other_chems[chem]

	var/datum/weakref/W = LAZYACCESS(data, "donor")
	var/mob/living/carbon/self = W?.resolve()

	var/is_vampire = (MODE_VAMPIRE in self?.mind?.antag_datums)
	var/incompatible = blood_incompatible(LAZYACCESS(newdata, "blood_type"), LAZYACCESS(data, "blood_type"), LAZYACCESS(newdata, "species"), LAZYACCESS(data, "species"))

	if(incompatible && !is_vampire)
		// remove only half of the blood, so the blood isn't entirely useless
		remove_self(newamount * 0.5, holder)

		// add coagulated blood, a toxin, that may cause kidney failure
		// this is also more or less how it works in real life
		var/mob/living/carbon/human/recipient = holder.my_atom
		if(istype(recipient) && holder == recipient.vessel)
			recipient.reagents.add_reagent(/singleton/reagent/toxin/coagulated_blood, newamount * 0.5)
			// it has no effect if added to the vessel
		else
			holder.add_reagent(/singleton/reagent/toxin/coagulated_blood, newamount * 0.5)

	. = data

/singleton/reagent/blood/touch_turf(var/turf/simulated/T, var/amount, var/datum/reagents/holder)

	if(!istype(T) || amount < 3)
		return
	var/list/rdata = REAGENT_DATA(holder, type)
	var/datum/weakref/W = LAZYACCESS(rdata, "donor")
	var/mob/living/carbon/C = W?.resolve()
	if (!C || istype(C, /mob/living/carbon/human))
		blood_splatter(T, src, 1)
		return

	else if(istype(C, /mob/living/carbon/alien))
		var/obj/effect/decal/cleanable/blood/B = blood_splatter(T, src, 1)
		if(B)
			B.blood_DNA["UNKNOWN DNA STRUCTURE"] = "X*"

/singleton/reagent/blood/affect_ingest(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(ishuman(M))
		if (M.mind && (MODE_VAMPIRE in M.mind.antag_datums))
			if(LAZYLEN(REAGENT_DATA(holder, type) && M.dna.unique_enzymes == LAZYACCESS(holder.reagent_data[type], "blood_DNA"))) //so vampires can't drink their own blood
				return
			var/datum/vampire/vampire = M.mind.antag_datums[MODE_VAMPIRE]
			vampire.blood_usable += removed
			to_chat(M, SPAN_NOTICE("You have accumulated [vampire.blood_usable] unit\s of usable blood. It tastes quite stale."))
			return
	var/dose = M.chem_doses[type]
	if(dose > 15)
		M.adjustToxLoss(removed * 2)
	else if(dose > 5)
		M.adjustToxLoss(removed)

/singleton/reagent/blood/affect_touch(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(alien == IS_MACHINE)
		return

/singleton/reagent/blood/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	M.inject_blood(REAGENT_VOLUME(holder, type), holder)
	remove_self(REAGENT_VOLUME(holder, type), holder)

#define WATER_MOLS_PER_MIL 0.0556 // How many mols of water exist per mL
#define WATER_LATENT_HEAT 19000 // How much heat is removed when applied to a hot turf, in J/unit (19000 makes 120 u of water roughly equivalent to 4L)
/singleton/reagent/water
	name = "Water"
	description = "A ubiquitous chemical substance that is composed of hydrogen and oxygen."
	reagent_state = LIQUID
	pharmacology_skill_required = SKILL_LEVEL_UNFAMILIAR
	color = "#0064C877"
	metabolism = REM * 2
	ingest_met = REM * 10
	touch_met = REM * 30
	taste_description = "water"

	glass_icon_state = "glass_clear"
	glass_name = "glass of water"
	glass_desc = "The father of all refreshments."

	unaffected_species = IS_MACHINE

	specific_heat = 1.541

	germ_adjust = 0.05 // i mean, i guess you could try...

	value = 0

/singleton/reagent/water/affect_ingest(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(!istype(M))
		return
	M.adjustHydrationLoss(-6*removed)

/singleton/reagent/water/touch_turf(var/turf/simulated/T, var/amount, var/datum/reagents/holder)
	if(!istype(T))
		return

	var/datum/gas_mixture/environment = T.return_air()
	var/min_temperature = T0C + 100 // 100C, the boiling point of water

	var/hotspot = (locate(/obj/hotspot) in T)
	if(hotspot && !istype(T, /turf/space))
		var/datum/gas_mixture/lowertemp = T.remove_air(T.air.total_moles)
		lowertemp.temperature = max(lowertemp.temperature-2000, lowertemp.temperature / 2, T0C)
		lowertemp.react()
		T.assume_air(lowertemp)
		qdel(hotspot)

	var/obj/effect/decal/cleanable/napalm/napalm = (locate(/obj/effect/decal/cleanable/napalm) in T)
	if(napalm?.on_fire)
		//Punish players for attempting to put out napalm fires with water by adding more napalm. Simulate spreading it more.
		napalm.add_napalm(amount / 4)
		environment.adjust_gas(GAS_WATERVAPOR, WATER_MOLS_PER_MIL * amount)
		napalm.audible_message(
			SPAN_DANGER("The water sputters violently as it lands on \the [napalm.name]!"),
			deaf_message = SPAN_DANGER("The fire goes down a bit on \the [napalm.name], but immediately returns!"),
			audible_message_flags = LOCAL_MESSAGE
		)
		return

	if (environment && environment.temperature > min_temperature) // Abstracted as steam or something -- NOT ANYMORE! REAL STEAM!
		var/removed_heat = between(0, amount * WATER_LATENT_HEAT, -environment.get_thermal_energy_change(min_temperature))
		environment.add_thermal_energy(-removed_heat)
		if (prob(5))
			T.audible_message(SPAN_WARNING("The water sizzles as it lands on \the [T]!"), audible_message_flags = LOCAL_MESSAGE)

		environment.adjust_gas(GAS_WATERVAPOR, WATER_MOLS_PER_MIL * amount)

	else if(amount >= 10)
		T.wet_floor(WET_TYPE_WATER,amount)

/singleton/reagent/water/touch_obj(var/obj/O, var/amount, var/datum/reagents/holder)
	if(istype(O, /obj/item/reagent_containers/food/snacks/monkeycube))
		var/obj/item/reagent_containers/food/snacks/monkeycube/cube = O
		if(!cube.wrapped)
			cube.Expand()
	if(istype(O, /obj/structure/bonfire))
		var/obj/structure/bonfire/B = O
		B.fuel = max(0, B.fuel - (5 * amount))
	if(istype(O, /obj/turf_fire))
		var/obj/turf_fire/F = O
		F.AddPower(-amount)
		if(F.fire_power <= 0)
			qdel(F)

/singleton/reagent/water/touch_mob(var/mob/M, var/amount, var/datum/reagents/holder)
	. = ..()
	if(istype(M) && isliving(M))
		var/mob/living/L = M
		var/needed = min(L.fire_stacks, amount)
		L.ExtinguishMob(needed)
		remove_self(needed, holder)

	if(istype(M) && !istype(M, /mob/abstract))
		M.color = initial(M.color)

/singleton/reagent/water/affect_touch(var/mob/living/carbon/slime/S, var/alien, var/removed, var/datum/reagents/holder)
	if(istype(S))
		S.adjustToxLoss( REAGENT_VOLUME(holder, type) * (removed/REM) * 0.23 )
		if(!S.client)
			if(S.target) // Like cats
				S.target = null
				++S.discipline
		if(S.chem_doses[type] == removed)
			S.visible_message(SPAN_WARNING("[visual_actor(S)]'s flesh sizzles where the water touches it!"), SPAN_DANGER("Your flesh burns in the water!"))


/singleton/reagent/water/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(istype(M, /mob/living/carbon/slime))
		var/mob/living/carbon/slime/S = M
		S.adjustToxLoss(12 * removed) // A slime having water forced down its throat would cause much more damage then being splashed on it
		if(!S.client && S.target)
			S.target = null
			++S.discipline
#undef WATER_MOLS_PER_MIL

/singleton/reagent/fuel
	name = "Welding Fuel"
	description = "Required for welders. Flammable."
	reagent_state = LIQUID
	color = "#660000"
	touch_met = 5
	taste_description = "gross metal"

	glass_icon_state = "dr_gibb_glass"
	glass_name = "glass of welder fuel"
	glass_desc = "Unless you are an industrial tool, this is probably not safe for consumption."

	fallback_specific_heat = 0.605

	value = 6.8

	accelerant_quality = 10

/singleton/reagent/fuel/touch_turf(var/turf/T, var/amount, var/datum/reagents/holder)
	new /obj/effect/decal/cleanable/liquid_fuel(T, amount)
	remove_self(amount, holder)
	return

/singleton/reagent/fuel/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	var/obj/item/organ/internal/augment/fuel_cell/aug = M.internal_organs_by_name[BP_AUG_FUEL_CELL]
	if(aug && !aug.is_broken())
		M.adjustNutritionLoss(-8 * removed)
	else
		M.adjustToxLoss(2 * removed)

/singleton/reagent/fuel/touch_mob(var/mob/living/L, var/amount, var/datum/reagents/holder)
	. = ..()
	if(istype(L))
		L.adjust_fire_stacks(amount / 10) // Splashing people with welding fuel to make them easy to ignite!

/singleton/reagent/fuel/touch_obj(var/obj/O, var/amount, var/datum/reagents/holder)
	if(istype(O, /obj/structure/bonfire))
		var/obj/structure/bonfire/B = O
		B.fuel = max(0, B.fuel + (15 * amount))
