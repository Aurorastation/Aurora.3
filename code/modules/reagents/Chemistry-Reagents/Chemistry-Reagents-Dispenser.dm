/singleton/reagent/acetone
	name = "Acetone"
	description = "A colorless liquid solvent used in chemical synthesis."
	reagent_state = LIQUID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = COLOR_GRAY
	metabolism = REM * 0.2
	taste_description = "acid"
	fallback_specific_heat = 0.567

	value = 0.27
	accelerant_quality = 3

/singleton/reagent/acetone/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	M.adjustToxLoss(removed * 3)

/singleton/reagent/acetone/touch_obj(var/obj/O, var/amount, var/datum/reagents/holder)
	if(istype(O, /obj/item/paper))
		var/obj/item/paper/paperaffected = O
		paperaffected.clearpaper()
		to_chat(usr, "The solution dissolves the ink on the paper.")
		return
	if(istype(O, /obj/item/book))
		if(amount < 5)
			return
		if(istype(O, /obj/item/book/tome))
			to_chat(usr, SPAN_NOTICE("The solution does nothing. Whatever this is, it isn't normal ink."))
			return
		var/obj/item/book/affectedbook = O
		affectedbook.dat = null
		to_chat(usr, SPAN_NOTICE("The solution dissolves the ink on the book."))
	return

/singleton/reagent/aluminum
	name = "Aluminum"
	description = "A silvery white and ductile member of the boron group of chemical elements."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#A8A8A8"
	taste_description = "metal"
	taste_mult = 1.1
	fallback_specific_heat = 0.811
	value = 0.02

/singleton/reagent/ammonia
	name = "Ammonia"
	description = "A caustic substance commonly used in fertilizer or household cleaners. Poisonous to most lifeforms, lingers for a while if inhaled."
	reagent_state = LIQUID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#404030"
	metabolism = REM * 0.5
	taste_description = "mordant"
	taste_mult = 2
	breathe_mul = 2
	breathe_met = REM * 0.25
	fallback_specific_heat = 1.048
	value = 0.01

/singleton/reagent/ammonia/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(alien == IS_DIONA)
		M.adjustNutritionLoss(-removed*3)
	else
		if(prob(15))
			M.add_chemical_effect(CE_NEPHROTOXIC, 1)

/singleton/reagent/ammonia/affect_breathe(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(alien == IS_DIONA)
		M.adjustNutritionLoss(-removed*3)
	else if(REAGENT_VOLUME(holder, type) > 15)
		M.adjustOxyLoss(2 * removed)
		if(M.losebreath < 15)
			M.losebreath++
		if(prob(5))
			to_chat(M, SPAN_WARNING(pick("Your throat burns!", "Your insides are on fire!", "Your feel a burning pain in your chest!")))
	else
		if(prob(5))
			to_chat(M, SPAN_WARNING(pick("Your throat stings a bit.", "You can taste something really disgusting.", "Your chest doesn't feel so great.")))

/singleton/reagent/ammonia/affect_touch(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(!(alien == IS_DIONA))
		M.adjustFireLoss(20)
		to_chat(M, SPAN_WARNING(pick("Your skin burns!", "The chemical is melting your skin!", "Wash it off, wash it off!")))
		remove_self(REAGENT_VOLUME(holder, type), holder)

/singleton/reagent/boron
	name = "Boron"
	description = "A dark, silvery metalloid with a small handful of industrial applications."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#888888"
	taste_description = "metal"
	taste_mult = 1.1
	fallback_specific_heat = 0.811
	value = 0.02

/**
 * Boron has very little affect on mammals, but is moderately toxic to arthopods and commonly used in insecticides. Hi Vaurca.
 */
/singleton/reagent/boron/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if (alien == IS_VAURCA)
		M.adjustToxLoss(2 * removed)

/singleton/reagent/carbon
	name = "Carbon"
	description = "A chemical element, the building block of life."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_UNFAMILIAR
	color = "#1C1300"
	ingest_met = REM * 5
	taste_description = "sour chalk"
	taste_mult = 1.5
	fallback_specific_heat = 0.018
	value = 0.2
	scannable = TRUE

/singleton/reagent/carbon/affect_ingest(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	var/datum/reagents/ingested = M.get_ingested_reagents()
	if(ingested && LAZYLEN(ingested.reagent_volumes) > 1) // Need to have at least 2 reagents - cabon and something to remove
		var/effect = 1 / (ingested.reagent_volumes.len - 1)
		for(var/_R in ingested.reagent_volumes)
			if(_R == type)
				continue
			ingested.remove_reagent(_R, removed * effect)

/singleton/reagent/carbon/touch_turf(var/turf/T, var/amount, var/datum/reagents/holder)
	if(!istype(T, /turf/space))
		var/obj/effect/decal/cleanable/dirt/dirtoverlay = locate(/obj/effect/decal/cleanable/dirt, T)
		if (!dirtoverlay)
			dirtoverlay = new/obj/effect/decal/cleanable/dirt(T)
			dirtoverlay.alpha = amount * 30
		else
			dirtoverlay.alpha = min(dirtoverlay.alpha + amount * 30, 255)

/singleton/reagent/copper
	name = "Copper"
	description = "A highly ductile metal."
	color = "#6E3B08"
	pharmacology_skill_required = SKILL_LEVEL_UNFAMILIAR
	taste_description = "copper"
	fallback_specific_heat = 1.148
	value = 0.02
	scannable = TRUE

/singleton/reagent/copper/affect_ingest(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if (alien & IS_SKRELL)
		M.add_chemical_effect(CE_BLOODRESTORE, 3 * removed)

/**
 * #Alcoholic Reagents
 *
 * Parent class for all alcoholic reagents, though this one shouldn't be used anywhere
 */
ABSTRACT_TYPE(/singleton/reagent/alcohol)
	name = null
	description = DESC_PARENT
	reagent_state = LIQUID
	color = "#404030"
	ingest_met = REM * 2.5
	fallback_specific_heat = 0.605
	germ_adjust = 20 // as good as sterilizine, but only if you have pure ethanol. or rubbing alcohol if we get that eventually

	unaffected_species = IS_MACHINE

	taste_description = "mistakes"

	glass_icon_state = "glass_clear"
	glass_name = "glass of coder fuckups"
	glass_desc = "A glass of distilled maintainer tears."
	pharmacology_skill_required = SKILL_LEVEL_UNFAMILIAR

	accelerant_quality = 5
	fire_color = COLOR_CYAN_BLUE

	var/hydration_factor = 1 //How much hydration to add per unit.
	var/nutriment_factor = 0.5 //How much nutrition to add per unit.
	var/strength = 100 // This is the Alcohol By Volume of the drink, value is in the range 0-100 unless you wanted to create some bizarre bluespace alcohol with <100

	var/druggy = 0
	var/adj_temp = 0
	var/targ_temp = 310
	var/halluci = 0
	var/caffeine  = 0

	var/flammability_divisor = 10

	var/distillation_point = T0C + 100

	var/blood_to_ingest_scale = 2

/singleton/reagent/alcohol/touch_mob(mob/living/L, amount, var/datum/reagents/holder)
	. = ..()
	if (istype(L) && strength > 40)
		L.adjust_fire_stacks((amount / (flammability_divisor || 1)) * (strength / 100))

/singleton/reagent/alcohol/affect_blood(mob/living/carbon/M, alien, removed, var/datum/reagents/holder)
	if(prob(10*(strength/100)))
		to_chat(M, SPAN_DANGER("Your insides are burning!")) // it would be quite painful to inject alcohol or otherwise get it in your bloodstream directly, without metabolising any
	M.adjustToxLoss(removed * blood_to_ingest_scale * (strength/100) )
	affect_ingest(M,alien,removed * blood_to_ingest_scale, holder)
	return

/singleton/reagent/alcohol/affect_ingest(mob/living/carbon/M, alien, removed, var/datum/reagents/holder)
	if(alien != IS_DIONA && ishuman(M))
		var/has_valid_aug = FALSE
		var/obj/item/organ/internal/augment/ethanol_burner/aug = M.internal_organs_by_name[BP_AUG_ETHANOL_BURNER]
		if(aug && !aug.is_broken())
			has_valid_aug = TRUE

		var/obj/item/organ/internal/parasite/P = M.internal_organs_by_name["blackkois"]
		if(!has_valid_aug && (alien == IS_VAURCA || (istype(P) && P.stage >= 3)))//Vaurca are damaged instead of getting nutrients, but they can still get drunk
			M.adjustToxLoss(3 * removed * (strength / 100))

		M.set_intoxication(M.intoxication + (strength / 100) * removed * 6)
		if (druggy != 0)
			M.druggy = max(M.druggy, druggy)
		if (halluci)
			M.hallucination = max(M.hallucination, halluci)
		if(caffeine)
			M.add_chemical_effect(CE_PULSE, caffeine*2)
		M.adjustNutritionLoss(-nutriment_factor * removed)
		M.adjustHydrationLoss(-hydration_factor * removed)

	if (adj_temp > 0 && M.bodytemperature < targ_temp) // 310 is the normal bodytemp. 310.055
		M.bodytemperature = min(targ_temp, M.bodytemperature + (adj_temp * TEMPERATURE_DAMAGE_COEFFICIENT))
	if (adj_temp < 0 && M.bodytemperature > targ_temp)
		M.bodytemperature = min(targ_temp, M.bodytemperature - (adj_temp * TEMPERATURE_DAMAGE_COEFFICIENT))

/singleton/reagent/alcohol/touch_obj(var/obj/O, var/amount, var/datum/reagents/holder)
	if(istype(O, /obj/item/paper))
		var/obj/item/paper/paperaffected = O
		paperaffected.clearpaper()
		to_chat(usr, "The solution dissolves the ink on the paper.")
		return
	if(istype(O, /obj/item/book))
		if(amount < 5)
			return
		if(istype(O, /obj/item/book/tome))
			to_chat(usr, SPAN_NOTICE("The solution does nothing. Whatever this is, it isn't normal ink."))
			return
		var/obj/item/book/affectedbook = O
		affectedbook.dat = null
		to_chat(usr, SPAN_NOTICE("The solution dissolves the ink on the book."))
	return

/**
 * # Ethanol
 */
/singleton/reagent/alcohol/ethanol
	name = "Ethanol"
	description = "A well-known alcohol with a variety of applications."
	taste_description = "pure alcohol"

	glass_name = "glass of ethanol"
	glass_desc = "A well-known alcohol with a variety of applications."

	distillation_point = T0C + 78.37

	value = 0.01

/**
 * # Butanol
 *
 * Butanol is a common alcohol that is fairly ineffective for humans and most other species, but highly intoxicating to unathi
 *
 */
/singleton/reagent/alcohol/butanol
	name = "Butanol"
	description = "A fairly harmless alcohol that has intoxicating effects on certain species."
	reagent_state = LIQUID
	color = "#404030"
	ingest_met = REM * 2.5
	flammability_divisor = 7	//Butanol is a bit less flammable than ethanol

	taste_description = "alcohol"

	glass_icon_state = "glass_clear"
	glass_name = "glass of butanol"
	glass_desc = "A fairly harmless alcohol that has intoxicating effects on certain species."

	fallback_specific_heat = 0.549
	value = 0.02

	distillation_point = T0C + 117.7

/singleton/reagent/alcohol/butanol/affect_ingest(var/mob/living/carbon/human/M, var/alien, var/removed, var/datum/reagents/holder)
	if (alien == IS_UNATHI)
		M.set_intoxication(M.intoxication + (strength / 100) * removed * 6)
		if (druggy != 0)
			M.druggy = max(M.druggy, druggy)
		if (halluci)
			M.hallucination = max(M.hallucination, halluci)
		if(caffeine)
			M.add_chemical_effect(CE_PULSE, caffeine*2)
			M.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/alcohol/butanol, TRUE, caffeine*2)

		M.adjustNutritionLoss(-nutriment_factor * removed)
		M.adjustHydrationLoss(-hydration_factor * removed)

	if (adj_temp > 0 && M.bodytemperature < targ_temp) // 310 is the normal bodytemp. 310.055
		M.bodytemperature = min(targ_temp, M.bodytemperature + (adj_temp * TEMPERATURE_DAMAGE_COEFFICIENT))
	if (adj_temp < 0 && M.bodytemperature > targ_temp)
		M.bodytemperature = min(targ_temp, M.bodytemperature - (adj_temp * TEMPERATURE_DAMAGE_COEFFICIENT))

/singleton/reagent/alcohol/butanol/final_effect(mob/living/carbon/M, datum/reagents/holder)
	M.remove_movespeed_modifier(/datum/movespeed_modifier/alcohol/butanol)
	. = ..()


/singleton/reagent/hydrazine
	name = "Hydrazine"
	description = "A toxic, colorless, flammable liquid with a strong ammonia-like odor, in hydrate form."
	reagent_state = LIQUID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = COLOR_GRAY
	metabolism = REM * 0.2
	touch_met = 5
	taste_description = "sweet tasting metal"

	fallback_specific_heat = 0.549 //Unknown
	value = 0.017

/singleton/reagent/hydrazine/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	var/obj/item/organ/internal/augment/fuel_cell/aug = M.internal_organs_by_name[BP_AUG_FUEL_CELL]
	if(aug && !aug.is_broken())
		M.adjustNutritionLoss(-12 * removed)
	else
		M.adjustToxLoss(4 * removed)

/singleton/reagent/hydrazine/affect_touch(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder) // Hydrazine is both toxic and flammable.
	M.adjust_fire_stacks(removed / 12)
	M.adjustToxLoss(0.2 * removed)

/singleton/reagent/hydrazine/touch_turf(var/turf/T, var/amount, var/datum/reagents/holder)
	new /obj/effect/decal/cleanable/liquid_fuel(T, amount)
	remove_self(amount, holder)
	return

/singleton/reagent/hydrazine/affect_breathe(var/mob/living/carbon/human/H, var/alien, var/removed, var/datum/reagents/holder)
	. = ..()
	H.add_chemical_effect(CE_PNEUMOTOXIC, removed * 0.5)

/singleton/reagent/iron
	name = "Iron"
	description = "Pure iron is a metal."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_UNFAMILIAR
	color = "#353535"
	taste_description = "metal"
	scannable = TRUE

	fallback_specific_heat = 1.181
	value = 0.01

/singleton/reagent/iron/affect_ingest(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if (!(alien & (IS_SKRELL | IS_VAURCA)))
		M.add_chemical_effect(CE_BLOODRESTORE, 3 * removed)

/singleton/reagent/lithium
	name = "Lithium"
	description = "A chemical element, used as an antidepressant."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = COLOR_GRAY
	taste_description = "metal"

	fallback_specific_heat = 0.633
	value = 6

/singleton/reagent/lithium/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(M.canmove && !M.restrained() && !(istype(M.loc, /turf/space)))
		step(M, pick(GLOB.cardinals))
	if(prob(5) && ishuman(M))
		M.emote(pick("twitch", "drool", "moan"))

/singleton/reagent/mercury
	name = "Mercury"
	description = "A poisonous chemical element, one of two that is a liquid at human room temperature and pressure."
	reagent_state = LIQUID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#484848"
	ingest_met = REM*0.1
	breathe_met = REM*0.4
	breathe_mul = 2 //mercury vapours and skin absorption more dangerous than eating mercury.
	touch_met = REM*0.1
	touch_mul = 1.25
	taste_mult = 0 //mercury apparently is tasteless
	scannable = TRUE

	fallback_specific_heat = 0.631
	value = 0.02

/singleton/reagent/mercury/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	M.add_chemical_effect(CE_NEUROTOXIC, 1*removed)
	var/dose = M.chem_doses[type]
	if(dose > 1)
		if(prob(dose/2))
			to_chat(M, SPAN_WARNING(pick("You feel a tingly sensation in your body.", "You can smell something unusual.", "You can taste something unusual.", "You hear a faint white-noise that's gradually getting louder.")))
		M.confused = max(M.confused, 10)
	if(dose > 4)
		M.add_chemical_effect(CE_CLUMSY, 1)
		if(prob(dose/4) && ishuman(M))
			M.emote(pick("twitch", "shiver", "drool"))
		if(prob(dose/4))
			M.visible_message("<b>[M]</b> chuckles spontaneously.", "You chuckle spontaneously.")
	if(dose > 8)
		if(prob(2))
			to_chat(M, SPAN_WARNING("You can't feel any sensation in your extremities."))
		M.add_chemical_effect(CE_UNDEXTROUS, 1) //A budget dextrotoxin that's a tad more dangerous and slower to take effect.
		M.Weaken(10)

/singleton/reagent/phosphorus
	name = "Phosphorus"
	description = "A chemical element, the backbone of biological energy carriers."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#832828"
	taste_description = "vinegar"

	fallback_specific_heat = 0.569
	value = 0.4

/singleton/reagent/potassium
	name = "Potassium"
	description = "A soft, low-melting solid that can easily be cut with a knife. Reacts violently with water."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#A0A0A0"
	taste_description = "sweetness" //potassium is bitter in higher doses but sweet in lower ones.

	fallback_specific_heat = 0.214
	value = 1

/singleton/reagent/potassium/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if(REAGENT_VOLUME(holder, type) > 3)
		M.add_chemical_effect(CE_PULSE, 1)
	if(REAGENT_VOLUME(holder, type) > 10)
		M.add_chemical_effect(CE_PULSE, 1)

/singleton/reagent/radium
	name = "Radium"
	description = "Radium is an alkaline earth metal. It is extremely radioactive."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#C7C7C7"
	taste_description = "the color blue, and regret"
	unaffected_species = IS_MACHINE

	fallback_specific_heat = 0.220
	value = 50 // Radium is crazy expensive, like 100k+ per gram. So probably a bit less expensive in the future.

	var/message_shown = FALSE

/singleton/reagent/radium/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	M.apply_effect(10 * removed, DAMAGE_RADIATION, blocked = 0) // Radium may increase your chances to cure a disease

/singleton/reagent/radium/touch_turf(var/turf/T, var/amount, var/datum/reagents/holder)
	if(amount >= 3)
		if(!istype(T, /turf/space))
			var/obj/effect/decal/cleanable/greenglow/glow = locate(/obj/effect/decal/cleanable/greenglow, T)
			if(!glow)
				new /obj/effect/decal/cleanable/greenglow/radioactive/low(T)
			return

/singleton/reagent/acid
	name = "Sulphuric Acid"
	description = "A very corrosive mineral acid with the molecular formula H2SO4."
	reagent_state = LIQUID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#DB5008"
	metabolism = REM * 2
	touch_met = 50 // It's acid!
	var/power = 4
	var/meltdose = 10 // How much is needed to melt
	taste_description = "acid"

	fallback_specific_heat = 0.815
	value = 0.2

/singleton/reagent/acid/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	M.take_organ_damage(0, removed * power, used_weapon = "Acid burns", damage_flags = DAMAGE_FLAG_IGNORE_PROSTHETICS, silent = TRUE)


/singleton/reagent/acid/affect_breathe(var/mob/living/carbon/human/H, var/alien, var/removed, var/datum/reagents/holder)
	. = ..()
	H.add_chemical_effect(CE_PNEUMOTOXIC, removed * power * 0.5)

/singleton/reagent/acid/affect_touch(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder) // This is the most interesting
	if(ishuman(M))
		var/mob/living/carbon/human/H = M
		if(H.head)
			if(H.head.unacidable)
				to_chat(H, SPAN_DANGER("Your [H.head] protects you from the acid."))
				remove_self(REAGENT_VOLUME(holder, type))
				return
			else if(removed > meltdose)
				to_chat(H, SPAN_DANGER("Your [H.head] melts away!"))
				qdel(H.head)
				H.update_inv_head(1)
				H.update_hair(1)
				removed -= meltdose
		if(removed <= 0)
			return

		if(H.wear_mask)
			if(H.wear_mask.unacidable)
				to_chat(H, SPAN_DANGER("Your [H.wear_mask] protects you from the acid."))
				remove_self(REAGENT_VOLUME(holder, type))
				return
			else if(removed > meltdose)
				to_chat(H, SPAN_DANGER("Your [H.wear_mask] melts away!"))
				qdel(H.wear_mask)
				H.update_inv_wear_mask(1)
				H.update_hair(1)
				removed -= meltdose
		if(removed <= 0)
			return

		if(H.glasses)
			if(H.glasses.unacidable)
				to_chat(H, SPAN_DANGER("Your [H.glasses] partially protect you from the acid!"))
				removed /= 2
			else if(removed > meltdose)
				to_chat(H, SPAN_DANGER("Your [H.glasses] melt away!"))
				qdel(H.glasses)
				H.update_inv_glasses(1)
				removed -= meltdose / 2
		if(removed <= 0)
			return

	if(REAGENT_VOLUME(holder, type) < meltdose) // Not enough to melt anything
		M.take_organ_damage(0, removed * power * 0.2, used_weapon = "Acid burns", damage_flags = DAMAGE_FLAG_IGNORE_PROSTHETICS, silent = TRUE) //burn damage, since it causes chemical burns. Acid doesn't make bones shatter, like brute trauma would.
		return
	if(!M.unacidable && removed > 0)
		if(ishuman(M) && REAGENT_VOLUME(holder, type) >= meltdose)
			var/mob/living/carbon/human/H = M
			var/obj/item/organ/external/affecting = H.get_organ(BP_HEAD)
			if(affecting)
				if(affecting.take_damage(0, removed * power * 0.1))
					H.UpdateDamageIcon()
				if(prob(100 * removed / meltdose)) // Applies disfigurement
					H.emote("scream")
					H.status_flags |= DISFIGURED
		else
			M.take_organ_damage(0, removed * power * 0.1, used_weapon = "Acid burns", damage_flags = DAMAGE_FLAG_IGNORE_PROSTHETICS, silent = TRUE) // Balance. The damage is instant, so it's weaker. 10 units -> 5 damage, double for pacid. 120 units beaker could deal 60, but a) it's burn, which is not as dangerous, b) it's a one-use weapon, c) missing with it will splash it over the ground and d) clothes give some protection, so not everything will hit

/singleton/reagent/acid/touch_obj(var/obj/O,  var/amount, var/datum/reagents/holder)
	if(O.unacidable)
		return
	if((istype(O, /obj/item) || istype(O, /obj/effect/plant)) && (amount > meltdose))
		var/obj/effect/decal/cleanable/molten_item/I = new/obj/effect/decal/cleanable/molten_item(get_turf(O))
		I.desc = "Looks like this was \an [O] some time ago."
		for(var/mob/M in viewers(get_turf(O), 5))
			to_chat(M, SPAN_WARNING("\The [O] melts."))
		qdel(O)
		remove_self(meltdose, holder) // 10 units of acid will not melt EVERYTHING on the tile

/singleton/reagent/acid/hydrochloric //Like sulfuric, but less toxic and more acidic.
	name = "Hydrochloric Acid"
	description = "A very corrosive mineral acid with the molecular formula HCl."
	reagent_state = LIQUID
	color = COLOR_GRAY
	power = 3
	meltdose = 8
	taste_description = "stomach acid"
	fallback_specific_heat = 1.710

/singleton/reagent/acid/polyacid //Not in dispensers, but it should be here
	name = "Polytrinic Acid"
	description = "Polytrinic acid is a an extremely corrosive chemical substance."
	reagent_state = LIQUID
	color = "#8E18A9"
	power = 6
	meltdose = 4
	taste_description = "acid"
	value = 2

/singleton/reagent/acid/stomach
	name = "Stomach Acid"
	taste_description = "coppery foulness"
	power = 2
	color = "#d8ff00"
	value = 0

/// Acid used by Greimorians. More toxic but significantly less acidic
/singleton/reagent/acid/greimorian
	name = "Greimorian Acid"
	description = "Greimorian acid commonly used by bombardiers. Very toxic but hardly acidic."
	taste_description = "coppery foulness"
	reagent_state = LIQUID
	color = "#aecc04"
	power = 2
	meltdose = 100 // it fires 15u per shot, this needs to be very high
	value = 2

/singleton/reagent/silicon
	name = "Silicon"
	description = "A tetravalent metalloid, silicon is less reactive than its chemical analog carbon."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#A8A8A8"
	taste_description = "metal"
	fallback_specific_heat = 2.650

/singleton/reagent/sodium
	name = "Sodium"
	description = "A chemical element, readily reacts with water."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_UNFAMILIAR
	color = COLOR_GRAY
	taste_description = "salty metal"
	fallback_specific_heat = 0.483
	value = 0.1

/singleton/reagent/sugar
	name = "Sugar"
	description = "The organic compound commonly known as table sugar and sometimes called saccharose. This white, odorless, crystalline powder has a pleasing, sweet taste."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_UNFAMILIAR
	color = "#FFFFFF"
	taste_description = "sugar"
	taste_mult = 1.8

	glass_icon_state = "iceglass"
	glass_name = "glass of sugar"
	glass_desc = "You can feel your blood sugar rising just looking at this."

	fallback_specific_heat = 0.332
	value = 0.1

	condiment_name = "sugar sack"
	condiment_desc = "Tasty space sugar!"
	condiment_icon_state = "sugar"

/singleton/reagent/sugar/affect_blood(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	M.adjustNutritionLoss(-removed*3)

/singleton/reagent/sulfur
	name = "Sulfur"
	description = "A chemical element with a pungent smell."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#BF8C00"
	taste_description = "rotten eggs"
	scannable = TRUE

	fallback_specific_heat = 0.503
	value = 2

/singleton/reagent/sulfur/affect_ingest(var/mob/living/carbon/M, var/alien, var/removed, var/datum/reagents/holder)
	if (alien & IS_VAURCA)
		M.add_chemical_effect(CE_BLOODRESTORE, 3 * removed)

/singleton/reagent/tungsten
	name = "Tungsten"
	description = "A chemical element, and a strong oxidising agent."
	reagent_state = SOLID
	pharmacology_skill_required = SKILL_LEVEL_TRAINED
	color = "#DCDCDC"
	taste_mult = 0 //no taste

	fallback_specific_heat = 0.859
