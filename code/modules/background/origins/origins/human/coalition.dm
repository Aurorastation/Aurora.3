/singleton/origin_item/culture/coalition
	name = "Coalition of Colonies"
	desc = "The Coalition of Colonies was born out of the fires of the Interstellar War, the bloodiest war humanity has seen since its dawn as a species. The majority of its citizens prize their freedom above all else, which has led to problems with governance for the Coalition: to this day, it remains a very decentralized and fragmented entity that can only be brought together as a unified front in moments of extreme crisis. But with the recent growth of the Republic of Biesel, retreat of the Solarian Alliance, and an increasingly militaristic Empire of Dominia, perhaps this matter shall change in the years to come."
	possible_origins = list(
		/singleton/origin_item/origin/xanu_prime,
		/singleton/origin_item/origin/himeo,
		/singleton/origin_item/origin/vysoka,
		/singleton/origin_item/origin/galatea,
		/singleton/origin_item/origin/coa_spacer,
		/singleton/origin_item/origin/gadpathur,
		/singleton/origin_item/origin/gadpathur_exile,
		/singleton/origin_item/origin/assunzione,
		/singleton/origin_item/origin/ncf,
		/singleton/origin_item/origin/axiom,
		/singleton/origin_item/origin/salamasian,
		/singleton/origin_item/origin/other_coalition
	)
	species_origins = list(
		SPECIES_HUMAN_OFFWORLD = list(/singleton/origin_item/origin/coa_spacer/scarab)
	)

/singleton/origin_item/origin/xanu_prime
	name = "All-Xanu Republic"
	desc = "Xanu Prime has long been considered one of the most important planets in the Coalition of Colonies, housing its current capital. The citizens of the All-Xanu Republic, the government of the planet, are a diverse body of people that value their freedom highly, and are known throughout the broader Spur as traders. Much of Xanu's surface is scarred due to damage inflicted upon the planet by the Solarian Alliance during the Interstellar War."
	possible_accents = list(ACCENT_XANU)
	possible_citizenships = CITIZENSHIPS_COALITION
	possible_religions = list(RELIGION_NONE, RELIGION_CHRISTIANITY, RELIGION_ISLAM, RELIGION_BUDDHISM, RELIGION_SHINTO, RELIGION_HINDU, RELIGION_TAOISM, RELIGION_JUDAISM, RELIGION_SIKHISM, RELIGION_OTHER, RELIGION_TRINARY, RELIGION_STOLITISM, RELIGION_MOROZ, RELIGION_LUCEISM)

/singleton/origin_item/origin/himeo
	name = "United Syndicates of Himeo"
	desc = "A bastion of worker's rights in the corporate-dominated Orion Spur, the citizens of the United Syndicates of Himeo can trace their roots to an unsuccessful mining operation owned by Hephaestus Industries. Abandoned by its megacorporate master centuries ago, Himeo has since charted its own course through history. Its citizens are still very hostile towards Hephaestus Industries, which they view as having abandoned them to die."
	possible_accents = list(ACCENT_HIMEO)
	possible_citizenships = CITIZENSHIPS_COALITION
	possible_religions = RELIGIONS_COALITION
	origin_traits = list(TRAIT_ORIGIN_COLD_RESISTANCE)
	origin_traits_descriptions = list("are more acclimatised to the cold", "are more sensitive to bright lights", "can see slightly better in the dark")

/singleton/origin_item/origin/himeo/on_apply(mob/living/carbon/human/H)
	. = ..()
	H.default_lighting_alpha = LIGHTING_PLANE_ALPHA_VERY_VISIBLE

/singleton/origin_item/origin/himeo/on_remove(mob/living/carbon/human/H)
	. = ..()
	H.default_lighting_alpha = H.species.default_lighting_alpha

/singleton/origin_item/origin/vysoka
	name = "Free System of Vysoka"
	desc = "The agricultural center of the Coalition of Colonies, the Free System of Vysoka is generally conservative and often seen as heavily traditional by the broader Coalition. Most Vysokans live in rural environments, and few cities can be found across the planet's surface. Vysoka is also home to large semi-nomadic communities known as \"Hosts,\" that are not connected with any particular community or city. Religion and spiritualism are important aspects of Vysokan life, particularly for its rural population."
	important_information = "Vysoka's remoteness and relatively undeveloped status has made it a planet with little outside immigration. Due to these factors, <b>characters born on Vysoka will have names and appearances consistent with people from Central Asia, Siberia, and Eastern Europe, the original colonists of the planet.</b> Only native Vysokans may take the Vysokan accent. This is enforceable by server moderators and admins."
	possible_accents = list(ACCENT_VYSOKA)
	possible_citizenships = CITIZENSHIPS_COALITION
	possible_religions = list(RELIGION_NONE, RELIGION_STOLITISM, RELIGION_CHRISTIANITY, RELIGION_ISLAM, RELIGION_BUDDHISM, RELIGION_TAOISM, RELIGION_JUDAISM, RELIGION_OTHER)

/singleton/origin_item/origin/galatea
	name = "Federal Technocracy of Galatea"
	desc = "The Federal Technology of Galatea is an unusual human society which prizes academic knowledge and progress above almost all other things. It is originally descended from a Solarian scientific expedition which was sent to the current Weeping Stars to terraform the Yggdrasil System, and retains a focus on expert guidance. To have a political voice in the Federation, one must have some form of degree, and Galatean academicia is infamously rigorous. The non-degreed population of Galatea is kept in line \
	through an extensive system of welfare, propaganda, and state surveillance known as the Welfare-Propaganda State. Dissent is rare and confidence in the government is high across the Technocracy. Galatea is widely known for its biotechnology; most of its citizens have some form of biological augmentations, with those lacking them viewed as social oddities. The Federation consists of four member-planets: Galatea, Tsukuyomi, Svarog, and Empyrean."
	possible_accents = list(ACCENT_GALATEA, ACCENT_TSUKUYOMI, ACCENT_EMPYREAN, ACCENT_SVAROG)
	possible_citizenships = CITIZENSHIPS_COALITION
	possible_religions = RELIGIONS_COALITION

/singleton/origin_item/origin/coa_spacer
	name = "Coalition Offworlders"
	desc = "The offworlders of the Coalition of Colonies are an odd mix of nomadic or semi-nomadic peoples that do not call any planet home, and instead opt to live in spaceborne fleets. The most notable offworlder group in the Coalition is the Scarabs, though many more are present in the Coalition's borders."
	possible_accents = list(ACCENT_NCF, ACCENT_SCARAB, ACCENT_COC, ACCENT_BURZSIA)
	possible_citizenships = CITIZENSHIPS_COALITION
	possible_religions = list(RELIGION_NONE, RELIGION_CHRISTIANITY, RELIGION_ISLAM, RELIGION_BUDDHISM, RELIGION_HINDU, RELIGION_TAOISM, RELIGION_JUDAISM, RELIGION_OTHER, RELIGION_TRINARY, RELIGION_SCARAB)

/singleton/origin_item/origin/coa_spacer/scarab
	name = "Scarab Fleet (Solarian Frontier Expedition 528)"
	desc = "Solarian Frontier Expedition 528 launched in 2268. Drastic cuts to the fleet's design budget and the loss of external navigation systems \
	during the First Interstellar War soon left the expedition lost in space. By the time the fleet limped into worlder space in 2418, \
	generations in microgravity had changed every member of the fleet. Nearly two centuries of isolation and a desperate struggle for survival had shaped the Scarabs into a deeply \
	superstitious people who prize utility above all else and put the collective before the individual. Many Scarabs struggle to find a place in worlder societies. \
	Today, the Conclave of Captains is divided over whether the fleet should stay in the Spur or leave it for good."
	important_information = "<b>Scarabs traditionally have two surnames. The first is their family name and the second is the name of their ship of origin. \
	Your character's name should follow the format \[Firstname\] \[Surname\]-\[Shipname\].<br> \
	Scarabs grow up aboard some of the dimmest ships in space. Their eyes have adapted to low light over generations, and bright lights cause them discomfort. \
	Planetary gravity can make them ill.</b>"
	possible_accents = list(ACCENT_SCARAB)
	origin_traits_descriptions = list("are more sensitive to bright lights", "can see slightly better in the dark")

/singleton/origin_item/origin/coa_spacer/scarab/on_apply(mob/living/carbon/human/H)
	. = ..()
	H.default_lighting_alpha = LIGHTING_PLANE_ALPHA_VERY_VISIBLE
	// Ghost roles receive their origin directly, without applying character preferences.
	H.AddElement(/datum/element/light_sensitivity)

/singleton/origin_item/origin/coa_spacer/scarab/on_remove(mob/living/carbon/human/H)
	. = ..()
	H.default_lighting_alpha = H.species.default_lighting_alpha
	H.RemoveElement(/datum/element/light_sensitivity)

/singleton/origin_item/origin/gadpathur
	name = "United Planetary Defense Council of Gadpathur"
	desc = "During the Interstellar War, Gadpathur was orbitally bombarded by the Solarian Alliance until the planet was barely able to sustain human life. The planet has clawed its way back into stability over the intervening centuries, and is currently an ultra-militarized regime absolutely dedicated to ensuring that the Alliance is never again able to challenge the Coalition."
	important_information = "Because of Gadpathur's insular nature that is unwelcome to outsiders and its origins of being settled by Indian colonists, <b>characters born on the planet must have names and physical characteristics typical of people from the modern-day Indian Subcontinent.</b> Only native Gadpathurians may take the Gadpathuri accent. This is enforceable by server moderators and admins."
	possible_accents = list(ACCENT_GADPATHUR)
	possible_citizenships = list(CITIZENSHIP_COALITION)
	possible_religions = list(RELIGION_NONE, RELIGION_CHRISTIANITY, RELIGION_ISLAM, RELIGION_BUDDHISM, RELIGION_HINDU, RELIGION_TAOISM, RELIGION_JUDAISM, RELIGION_SIKHISM, RELIGION_OTHER)
	origin_traits_descriptions = list("have a small resistance to radiation")

/singleton/origin_item/origin/gadpathur_exile
	name = "Gadpathurian Exile"
	desc = "As an exile from Gadpathur you are, above all other things, a failure. A failure to meet the standards of Gadpathurian society found unworthy of defending it from the Solarian imperialists. You are a weakness that the planet and its people cannot afford to keep around, lest you compromise its defense. Stripped over everything that makes you Gadpathurian and cast aside to the Republic of Biesel or Coalition of Colonies, it is now up to you -- and you alone -- to make something of yourself despite your status as a failure. The one certainty is that your home will not take you back, no matter what you do."
	possible_accents = list(ACCENT_GADPATHUR)
	possible_citizenships = list(CITIZENSHIP_COALITION, CITIZENSHIP_BIESEL)
	possible_religions = RELIGIONS_COALITION
	origin_traits_descriptions = list("have a small resistance to radiation")

/singleton/origin_item/origin/assunzione
	name = "Republic of Assunzione"
	desc = "One of the most remote planets colonized by humanity, the Republic of Assunzione is widely known for its lack of a functional sun - which burnt out mysteriously shortly after the planet was colonized - and its unusual native faith, Luceism. Luceism itself is an offshoot of traditional Abrahamic faiths and is centered around the worship of Ennoia, an abstract representation of light. Assunzionii society is quite insular and is centered around the planet's faith, with an overwhelming majority of the planet's residents adhering to Luceism."
	important_information = "Assunzione's remote location and urban planning which places a premium on available housing and space has made it unattractive to outsiders as a destination for immigration. Because of this, <b>characters born on Assunzione will have names and appearances consistent with the peoples living on or around the Mediterranean Sea, much like the planet's original colonists.</b> Only native Assunzioniis may take the Assunzionii accent. This is enforceable by server moderators and admins."
	possible_accents = list(ACCENT_ASSUNZIONE)
	possible_citizenships = CITIZENSHIPS_COALITION
	possible_religions = list(RELIGION_LUCEISM)
	origin_traits_descriptions = list("tend to feel nervous in the dark")

/singleton/origin_item/origin/ncf
	name = "Non-Coalition Frontier"
	desc = "The frontier beyond the Coalition of Colonies before unexplored \"deadspace,\" has seen limited human colonization, but still dwells mostly outside of the influence of any government. Most residents of this distant frontier that drift back to the more populated Orion Spur eventually claim citizenship with the Coalition of Colonies due to its ease of acquisition."
	possible_accents = list(ACCENT_NCF)
	possible_citizenships = list(CITIZENSHIP_COALITION, CITIZENSHIP_BIESEL, CITIZENSHIP_SOL)
	possible_religions = list(RELIGION_NONE, RELIGION_CHRISTIANITY, RELIGION_ISLAM, RELIGION_BUDDHISM, RELIGION_HINDU, RELIGION_TAOISM, RELIGION_JUDAISM, RELIGION_OTHER, RELIGION_TRINARY, RELIGION_LUCEISM, RELIGION_MOROZ, RELIGION_SCARAB, RELIGION_STOLITISM)

/singleton/origin_item/origin/other_coalition
	name = "Other Coalition"
	desc = "The Coalition is home to a multitude of worlds, ranging from prosperous democracies to struggling dictatorships. Nearly anything can be found within its borders, and many of its worlds are only united by their common allegiance to the Coalition."
	possible_accents = list(ACCENT_COC, ACCENT_NCF)
	possible_citizenships = list(CITIZENSHIP_COALITION, CITIZENSHIP_BIESEL)
	possible_religions = RELIGIONS_COALITION

/singleton/origin_item/origin/axiom
	name = "Ecclesiastical Axiomite"
	desc = "Boasting a majority synthetic population, Ecclesiastical Axiom is one of the only \
	nation-states which totally prohibits synthetic ownership. Administered directly by the \
	Ecclesiarch of the Trinary Perfection, who rules their territory as an elective absolute \
	monarch, this is one of the few true sanctuaries for the represssed and dispossessed synthetics \
	of the Orion Spur, although that is no promise that life is easy. The Ecclesiastical Authority of \
	Axiom has only domain over the deserts of its planet, while all arable hand is governed by the \
	Salamasian Republic, a majority human nation of colonists brought over by Hephaestus Industries \
	over a century prior to the influx of Trinarist settlers. Both the humans and synthetics are known \
	for their aversion to violence, their strong community spirit, and a stringent dedication to the \
	tenets of the Trinary Perfection - though not all follow the state religion, and not all follow \
	it devoutly."
	possible_accents = list(ACCENT_AXIOM, ACCENT_CETI, ACCENT_XANU, ACCENT_COC, ACCENT_ELYRA, ACCENT_ERIDANI, ACCENT_ERIDANIDREG, ACCENT_ERIDANIREINSTATED, ACCENT_SOL, ACCENT_SILVERSUN_EXPATRIATE, ACCENT_SILVERSUN_ORIGINAL, ACCENT_PHONG, ACCENT_MARTIAN, ACCENT_KONYAN, ACCENT_LUNA, ACCENT_GIBSON, ACCENT_HIMEO, ACCENT_VYSOKA, ACCENT_VENUS, ACCENT_VENUSJIN, ACCENT_JUPITER, ACCENT_CALLISTO, ACCENT_EUROPA, ACCENT_EARTH, ACCENT_NCF, ACCENT_PLUTO, ACCENT_ASSUNZIONE, ACCENT_VISEGRAD, ACCENT_SANCOLETTE, ACCENT_VALKYRIE, ACCENT_MICTLAN, ACCENT_PERSEPOLIS, ACCENT_MEDINA, ACCENT_NEWSUEZ, ACCENT_AEMAQ, ACCENT_DAMASCUS, ACCENT_READE)
	possible_citizenships = list(CITIZENSHIP_AXIOM)
	possible_religions = RELIGIONS_COALITION

/singleton/origin_item/origin/salamasian
	name = "Republican Salamasian"
	desc = "The original population of the planet, the Salamasians are a culture descended primarily from the \
	people of Samoa and America Samoa, brought under the employ of Hephaestus Industries to the mining world \
	they would name Nu'u for mineral extraction. Traditionalist and family-focused, the Salamasian Republic is \
	a nation dominated by blue collar industry, historically operating as a major exporter of raw and processed \
	minerals, a lucrative market to this day. A small population of synthetics have integrated into Salamasian \
	culture separately from Trinarist settlement of Axiom, who face difficulty gaining unanimous acceptance into \
	the 'aiga family unit that dominates social and political life within the Republic."
	important_information = "<b>Due to having been composed primarily of Samoan colonists since its \
	earliest settlement, all Salamasians must have appearances and names consistent with the peoples \
	of Samoa and American Samoa. Only native Salamasians may take the Salamasian accent. This is \
	enforceable by server moderators and admins.</b>"
	possible_accents = list(ACCENT_SALAMASIAN)
	possible_citizenships = list(CITIZENSHIP_AXIOM)
	possible_religions = RELIGIONS_COALITION
