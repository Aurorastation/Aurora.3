/singleton/skill/medicine
	name = "Medicine"
	description = "\[PHYSICAL & MENTAL SKILL\] Governs the user's ability to perform basic first-aid, as well as operate medical equipment. " \
		+ "Higher ranks widen tension and spray sweet spots, steady hand control during treatment, improve bleed reduction, and unlock smart limb targeting."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_TRAINED
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_MEDICAL
	required = TRUE
	skill_flags = SKILL_FLAG_PHYSICAL | SKILL_FLAG_MENTAL // First-aid is very physical, but also requires know-how to pull it off
	component_type = MEDICINE_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have little to no experience with medical aid, and would likely fail with CPR in emergencies.<br>" \
			+ " - You have an 80% chance to fail CPR.<br>" \
			+ " - Standard tension and spray sweet spots when bandaging or applying ointment.<br>" \
			+ " - Applying splints takes 10 seconds.<br>" \
			+ " - It takes 2.5 seconds to inject a syringe between the ribs for re-inflating collapsed lungs.<br>" \
			+ " - (With Unfamiliar Pharmacology) Syringe and hypospray injections take 33% longer.<br>" \
			+ " - (With Unfamiliar Pharmacology) Droppers take 3 seconds to use.",
		SKILL_LEVEL_FAMILIAR = "You have some experience with medical aid and are readily-capable of CPR.<br>" \
			+ " - Slightly wider tension/spray sweet spots and steadier hand control.<br>" \
			+ " - Automatically finds a wounded limb if you apply a bandage to an uninjured body part.<br>" \
			+ " - Applying splints takes 7.5 seconds.<br>" \
			+ " - It takes 1.5 seconds to inject a syringe between the ribs for re-inflating collapsed lungs.<br>" \
			+ " - (If higher/same as Pharmacology) Syringe and hypospray injections take no extra time.<br>" \
			+ " - (If higher/same as Pharmacology) Droppers take 2 seconds to use.",
		SKILL_LEVEL_TRAINED = "You have formal training or consistent experience with emergency first aid and medical aid.<br>" \
			+ " - Noticeably wider tension/spray sweet spots and faster, steadier hand control.<br>" \
			+ " - Automatically finds a wounded limb if you apply a bandage to an uninjured body part.<br>" \
			+ " - Applying splints takes 5 seconds.<br>" \
			+ " - It takes 1.2 seconds to inject a syringe between the ribs for re-inflating collapsed lungs.<br>" \
			+ " - (If higher/same as Pharmacology) Syringe and hypospray injections take 25% less time.<br>" \
			+ " - (If higher/same as Pharmacology) Droppers take 1.5 seconds to use.",
		SKILL_LEVEL_PROFESSIONAL = "You are a seasoned medical responder, very experienced and extensively trained in medical aid.<br>" \
			+ " - Widest tension/spray sweet spots, fastest hand control, and bonus bleed reduction per wrap.<br>" \
			+ " - Smart-targets the most severely wounded limb first, and prioritizes the next most severe limb when advancing.<br>" \
			+ " - Applying splints takes 2.5 seconds.<br>" \
			+ " - It takes 1 second to inject a syringe between the ribs for re-inflating collapsed lungs.<br>" \
			+ " - Syringe and hypospray injections take 50% less time.<br>" \
			+ " - Droppers take 1 second to use."
	)

/singleton/skill/surgery
	name = "Surgery"
	description = "\[PHYSICAL SKILL\] Governs the user's ability to perform surgical procedures on organic humanoids, as well as what complexity of procedures can be performed. " \
		+ "A low rank in this skill causes surgery procedures to have a significantly higher chance to fail, while high ranks improve surgical chances. " \
		+ "The more advanced a surgery is, the greater the penalties will be from attempting it unskilled. " \
		+ "Having high ranks in this skill can also help offset the penalties from using non-ideal tools in surgery. " \
		+ "This does not affect \"surgeries\" performed on mechanical prosthetics, robots, or synthetics in general."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_FAMILIAR // Only the most basic of all surgeries could be bought into, you'll need a real doctor education to do anything more.
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_MEDICAL
	skill_flags = SKILL_FLAG_PHYSICAL // Surgery is primarily physical precision
	component_type = SURGERY_SKILL_COMPONENT
	required = TRUE
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have zero training or experience with surgery.<br>" \
			+ " - You suffer a large penalty to the chances of successfully performing any surgery on organic humanoids.",
		SKILL_LEVEL_FAMILIAR = "You have minimal training on the basics of surgery. This is equivalent to a fresh med school graduate, or a military corpsman.<br>" \
			+ "You can perform surgeries slightly faster.<br>" \
			+ "You can perform the following procedures without any penalties: <br>" \
			+ " - Opening or Closing incisions.<br>" \
			+ " - Clamp bleeders.<br>" \
			+ " - Fixing Arterial Bleeding<br>" \
			+ " - Amputating a limb.",
		SKILL_LEVEL_TRAINED = "You have years of formal training and experience with surgery. This is equivalent to a fully licensed surgeon.<br>" \
			+ "You can perform surgeries somewhat faster.<br>" \
			+ "You can perform the following procedures without any penalties:<br>" \
			+ " - Opening or Closing incisions.<br>" \
			+ " - Clamp bleeders.<br>" \
			+ " - Fixing Arterial Bleeding<br>" \
			+ " - Amputating a limb." \
			+ " - Repairing broken bones or muscle tendons.<br>" \
			+ " - Sawing and retracting a ribcage.<br>" \
			+ " - Facial Reconstructions only on organic humanoids, not synthetics.<br>" \
			+ " - Remove or Insert implants.<br>" \
			+ " - Re-attach (organic) limbs. Robotic limbs require the Robotics skill instead.<br>" \
			+ " - Repair non-necrotic organs other than the brain, or mechanical prosthetics.<br>",
		SKILL_LEVEL_PROFESSIONAL = "You are a world class surgeon with decades worth of training and experience.<br>" \
			+ "You can perform surgeries moderately faster.<br>" \
			+ "You can perform the following procedures without any penalties:<br>" \
			+ " - Opening or Closing incisions.<br>" \
			+ " - Clamp bleeders.<br>" \
			+ " - Fixing Arterial Bleeding<br>" \
			+ " - Amputating a limb." \
			+ " - Repairing broken bones or muscle tendons.<br>" \
			+ " - Sawing and retracting a ribcage.<br>" \
			+ " - Facial Reconstructions only on organic humanoids, not synthetics.<br>" \
			+ " - Remove or Insert implants.<br>" \
			+ " - Re-attach (organic) limbs. Robotic limbs require the Robotics skill instead.<br>" \
			+ " - Repair non-necrotic organs other than the brain, or mechanical prosthetics.<br>" \
			+ " - Repair and debride necrotic organs.<br>" \
			+ " - Repair damaged brains."
	)

/singleton/skill/pharmacology
	name = "Pharmacology"
	description = "\[MENTAL SKILL\] Governs the user's knowledge of chemicals, pharmaceuticals, and toxicology, as well as their proficiency with pharmacy machinery, chemical analysis devices, and medication administration."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_TRAINED
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_MEDICAL
	component_type = PHARMACOLOGY_SKILL_COMPONENT
	required = TRUE
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have no formal training in chemistry or pharmacology.<br>" \
			+ " - You cannot visually identify chemicals in beakers or pills, and can only roughly estimate liquid volumes.<br>" \
			+ " - Industrial and medical chemical dispensers and ChemMasters display unfamiliar reagents in containers or buffers as unknown compounds, and your dispensing/transferring is slightly imprecise.<br>" \
			+ " - Health Analyzers and Breath Analyzers only display a general abnormal reagent concentration warning rather than pinpointing which medication is overdosing.<br>" \
			+ " - (If no Trained Medicine) Administering injections with syringes, hyposprays, or droppers is slower and clumsier.<BR>" \
			+ " - (With Unfamiliar Medicine) Syringe and hypospray injections take 33% longer.<BR>" \
			+ " - (With Unfamiliar Medicine) Droppers take 3 seconds to use.",
		SKILL_LEVEL_FAMILIAR = "You have basic familiarity with everyday chemicals and common over-the-counter or first-aid medications.<br>" \
			+ " - You can visually recognize common food/drink reagents and basic first-aid medicines in open or transparent containers when adjacent.<br>" \
			+ " - You can read all reagent names and dispense exact amounts in Chemical Dispensers and ChemMasters.<br>" \
			+ " - Health Analyzers and Breath Analyzers still only display a general abnormal reagent concentration warning rather than pinpointing which specific medication is overdosing.<br>" \
			+ " - You can administer injections and eye drops at standard speed without clumsiness.<BR>" \
			+ " - (If higher/same as Medicine) Syringe and hypospray injections take no extra time.<BR>" \
			+ " - (If higher/same as Medicine) Droppers take 2 seconds to use.",
		SKILL_LEVEL_TRAINED = "You have formal training in pharmacology and clinical chemistry.<br>" \
			+ " - You can visually identify standard medical reagents, psychiatric medications, and chemical precursors with approximate volumes, and notice when open dispenser cartridges do not match their labels.<br>" \
			+ " - Health Analyzers and Breath Analyzers you use pinpoint active overdoses on specific scannable medications, and Mass Spectrometers and Reagent Scanners provide approximate reagent quantities.<br>" \
			+ " - You can produce larger pill batches in the ChemMaster 3000, grind reagents faster with 10% higher yield, and assemble Chemical Heaters from flatpaks.<br>" \
			+ " - Pills you compound have a sugar coating that masks bitter chemical tastes and provides a small morale boost.<br>" \
			+ " - You administer injections and IV drips faster and with a 50% chance to avoid contaminating syringes.<BR>" \
			+ " - (If higher/same as Medicine) Syringe and hypospray injections take 25% less time.<BR>" \
			+ " - (If higher/same as Medicine) Droppers take 1.5 seconds to use.",
		SKILL_LEVEL_PROFESSIONAL = "You are a licensed Doctor of Pharmacy or master toxicologist.<br>" \
			+ " - You can visually identify almost any non-concealed reagent, toxin, or compound with exact volumes, and notice when open dispenser cartridges do not match their labels.<br>" \
			+ " - Health Analyzers and Breath Analyzers you use pinpoint active overdoses on specific scannable medications, and Mass Spectrometers and Reagent Scanners reveal full quantitative reagent breakdowns, including concealed/spectro-hidden compounds.<br>" \
			+ " - You can produce up to 40 pills at once in the ChemMaster 3000, and grind reagents significantly faster with 20% higher yield.<br>" \
			+ " - Pills you compound have a flawless pharmaceutical glaze that masks bitter chemical tastes and provides a moderate morale boost.<br>" \
			+ " - You administer injections and IV drips at maximum speed with a 75% chance to avoid contaminating syringes.<BR>" \
			+ " - Syringe and hypospray injections take 50% less time.<BR>" \
			+ " - Droppers takes 1 second to use."
	)

/singleton/skill/anatomy
	name = "Anatomy"
	description = "\[MENTAL SKILL\] Governs the speed at which you can check yourself for injuries, as well as the quality of the information obtained when doing so."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_PROFESSIONAL
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_MEDICAL
	component_type = ANATOMY_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have zero training or knowledge of anatomy.<br>" \
			+ " - You can only distinguish visible damage like cuts and burns.",
		SKILL_LEVEL_FAMILIAR = "You have minimal training on the basics of anatomy.<br>" \
			+ " - You are 2.5% more likely to succeed when performing surgeries on a patient whose species matches your own.<br>" \
			+ " - You can perform surgeries 5% faster on a patient whose species matches your own.<br>"\
			+ "You can diagnose the following conditions: <br>" \
			+ " - External injuries.<br>" \
			+ " - Limb dislocation.<br>" \
			+ " - Simple bleeds.",
		SKILL_LEVEL_TRAINED = "You have years of formal training and experience with anatomy.<br>" \
			+ " - You are 5% more likely to succeed when performing surgeries on a patient whose species matches your own.<br>" \
			+ " - You can perform surgeries 10% faster on a patient whose species matches your own.<br>"\
			+ "You can diagnose the following conditions: <br>" \
			+ " - External injuries at a high level of detail.<br>" \
			+ " - Limb dislocation.<br>" \
			+ " - Broken bones.<br>" \
			+ " - Distinguish between simple bleeds and severed arteries.<br>" \
			+ " - Limb necrosis.<br>" \
			+ " - Tag injuries by triage priority.",
		SKILL_LEVEL_PROFESSIONAL = "You have extensive training and experience with anatomy.<br>" \
			+ " - You are 7.5% more likely to succeed when performing surgeries on a patient whose species matches your own.<br>" \
			+ " - You can perform surgeries 15% faster on a patient whose species matches your own.<br>"\
			+ "You can diagnose the following conditions at the highest level of detail: <br>" \
			+ " - External injuries at a high level of detail.<br>" \
			+ " - Limb dislocation.<br>" \
			+ " - Broken bones.<br>" \
			+ " - Distinguish between simple bleeds and severed arteries.<br>" \
			+ " - Limb necrosis.<br>" \
			+ " - Tag injuries by triage priority."
	)
	required = TRUE

/singleton/skill/forensics
	name = "Forensics"
	description = "\[MENTAL SKILL\] Governs your knowledge of crime scene evidence preservation, sample collection, forensic laboratory equipment, and post-mortem examination."
	maximum_level = SKILL_LEVEL_PROFESSIONAL
	uneducated_skill_cap = SKILL_LEVEL_TRAINED
	category =  /singleton/skill_category/occupational
	subcategory = SKILL_SUBCATEGORY_MEDICAL
	component_type = FORENSICS_SKILL_COMPONENT
	skill_level_descriptions = alist(
		SKILL_LEVEL_UNFAMILIAR = "You have zero training or knowledge of forensic principles.<br>" \
			+ " - You have a 25% chance to contaminate items with your fingerprints when placing them into evidence bags.<br>" \
			+ " - Taking forensic samples (prints, fibers, swabs) takes 4 seconds and has a 30% chance to smudge, scatter, or contaminate the sample.<br>" \
			+ " - You cannot operate the electron microscope or autopsy scanner, and DNA analyzer scans run at 0.5x speed.",
		SKILL_LEVEL_FAMILIAR = "You have minimal training on the basics of forensics and evidence preservation.<br>" \
			+ "You can do the following: <br>" \
			+ " - Automatically record time, place, and gathering person on evidence bags and photos.<br>" \
			+ " - Safely collect prints, fibers, and swabs in 2.5 seconds without risking contamination.<br>" \
			+ " - Operate the electron microscope (3.5 seconds), DNA analyzer (1x speed), and autopsy scanner.<br>" \
			+ " - Estimate approximate time since death when examining a corpse up close.",
		SKILL_LEVEL_TRAINED = "You have years of formal training and experience with forensic principles.<br>" \
			+ "You can do the following: <br>" \
			+ " - Automatically record time, place, and gathering person on evidence bags and photos.<br>" \
			+ " - Collect prints, fibers, and swabs in 1.5 seconds while preserving the original evidence on the scene.<br>" \
			+ " - Operate the electron microscope faster (2.5 seconds) and run DNA analyzer scans at 1.5x speed.<br>" \
			+ " - Spot faint fingerprints, cloth fibers, and gunshot residue when examining objects up close.<br>" \
			+ " - Estimate approximate time since death when examining a corpse up close.",
		SKILL_LEVEL_PROFESSIONAL = "You have extensive training and experience with forensics.<br>" \
			+ "You can do the following: <br>" \
			+ " - Automatically record time, place, and gathering person on evidence bags and photos.<br>" \
			+ " - Rapidly collect prints, fibers, and swabs in 0.75 seconds while preserving scene evidence and partially reconstructing smudged fingerprints.<br>" \
			+ " - Operate the electron microscope rapidly (1 second) and run DNA analyzer scans at 2x speed.<br>" \
			+ " - Identify hidden trace chemicals and exact reagent volumes even with a standard mass spectrometer.<br>" \
			+ " - Determine exact time of death and apparent cause indicators when examining a corpse up close, and scan surface weapon wounds with an autopsy scanner without requiring a surgical incision.<br>" \
			+ " - Identify the exact number of distinct fingerprint sets, fiber samples, and residue traces when examining objects up close.<br>" \
			+ " - Toggle <b>Noir Vision</b>, desaturating your vision while highlighting blood, severed limbs and organs, spent bullet casings, bullet piles, bullet holes, discarded weapons, and examined clues in view. Alt-click anything in view while Noir Vision is active to place mental evidence markers.",
	)
	required = TRUE
