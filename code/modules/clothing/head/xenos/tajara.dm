ABSTRACT_TYPE(/obj/item/clothing/head/tajaran)
	icon = 'icons/obj/tajara_items.dmi'
	contained_sprite = TRUE
	desc_extended = "Today the fashion that dominates Adhomai shares few similarities to the clothing of old Furs, linen, hemp, silk and other such fabrics were traded for \
	synthetic versions, creating a massive boom in the nylon industry and textile industry in the cities. Jeans, overcoats, army uniforms, parade uniforms, flags, pants, shirts, ties, \
	suspenders, overalls are now the fashion of every Tajara from Nal'Tor to Kaltir. The protests of \"Old fashion\" supporters can't stand against how undeniably effective and cheap \
	to produce Human clothes are. There are a few notable branches, the long-coat and fedora \"gangster style\". Leather jacket wearing \"Greaser\" or the popular amongst females, short \
	and colorful dress wearing \"Flapper\" variety of clothing."

/obj/item/clothing/head/tajaran/circlet
	name = "golden dress circlet"
	desc = "A golden circlet with a pearl in the middle of it."
	icon_state = "taj_circlet"
	item_state = "taj_circlet"

/obj/item/clothing/head/tajaran/circlet/silver
	name = "silver dress circlet"
	desc = "A silver circlet with a pearl in the middle of it."
	icon_state = "taj_circlet_s"
	item_state = "taj_circlet_s"

/obj/item/clothing/head/tajaran/fur
	name = "\improper Adhomian fur hat"
	desc = "A typical tajaran hat, made with the fur of some adhomian animal."
	icon_state = "fur_hat"
	item_state = "fur_hat"

/obj/item/clothing/head/tajaran/matake
	name = "\improper Mata'ke priest hat"
	desc = "An adorned religious crown used by Mata'ke priests."
	icon_state = "matakehat"
	item_state = "matakehat"
	desc_extended = "The priesthood of Mata'ke is comprised of only men and strangely enough, hunters. Like their patron, all priests of Mata'ke must prove themselves capable, \
	practical, strong and masters of Adhomai wilderness. Every clan and temple of Mata'ke has a different way of testing its applicants and these tests are always kept as a strict \
	secret, the only thing known is that the majority of applicants never return. After they're accepted, priests of Mata'ke dress in furs and carry silver \
	weapons, usually daggers for ease of transport and to simulate Mata'ke's sword. There is a remarkably low amount of Njarir'Akhran in the Mata'ke priesthood."

/obj/item/clothing/head/tajaran/cosmonaut_commissar
	name = "\improper Kosmostrelki commissar hat"
	desc = "A peaked cap used by Party Commissars attached to kosmostrelki units."
	icon_state = "space_commissar_hat"
	item_state = "space_commissar_hat"
	desc_extended = "Party Commissars are high ranking members of the Party of the Free Tajara under the Leadership of Hadii attached to army units, who ensures that soldiers and \
	their commanders follow the principles of Hadiism. Their duties are not only limited to enforcing the republican ideals among the troops and reporting possible subversive elements, \
	they are expected to display bravery in combat and lead by example."

/obj/item/clothing/head/tajaran/orbital_captain
	name = "\improper Orbital Fleet captain hat"
	desc = "A cap used by the Orbital Fleet captains."
	icon_state = "orbital_captain_hat"
	item_state = "orbital_captain_hat"

/obj/item/clothing/head/tajaran/raskara
	name = "\improper Raskariim mask"
	desc = "A face concealing mask worn by the members of the cult of Raskara."
	desc_extended = "Raskariim, commonly known as The Cult of Raskara are a prolific cult on Adhomai. The religion has been created on Adhomai but with the free commerce, a few human \
	members have been recorded. While Raskara may seem like a single deity it is in fact split into three aspects, each one leading down a different path and seemingly every path \
	subverting something S'rendarr and Messa stands for."
	flags_inv = HIDEMASK|HIDEEARS|HIDEEYES|HIDEFACE|BLOCKHAIR
	body_parts_covered = HEAD|FACE|EYES
	species_restricted = list(BODYTYPE_TAJARA)
	icon_state = "raskara_mask"
	item_state = "raskara_mask"

ABSTRACT_TYPE(/obj/item/clothing/head/beret/tajaran)
	icon = 'icons/obj/tajara_items.dmi'
	contained_sprite = TRUE

/obj/item/clothing/head/beret/tajaran/pra
	name = "\improper Grand People's Army beret"
	desc = "A green beret issued to Hadiist soldiers."
	icon_state = "praberet"
	item_state = "praberet"

/obj/item/clothing/head/beret/tajaran/dpra
	name = "\improper Adhomian Liberation Army beret"
	desc = "A beret issued to liberation army soldiers."
	icon_state = "alaberet"
	item_state = "alaberet"

/obj/item/clothing/head/beret/tajaran/dpra/ajic
	name = "\improper Protective Services Group of the Adhomai Joint Intelligence Committee beret."
	desc = "A surplus Adhomai Liberation Army beret. The ALA symbol has been replaced with the symbol of the Adhomai Joint Intelligence Committee."

/obj/item/clothing/head/beret/tajaran/dpra/alt
	icon_state = "alaberetalt"
	item_state = "alaberetalt"

/obj/item/clothing/head/beret/tajaran/pvsm
	name = "\improper People's Volunteer Spacer Militia beret"
	desc = "A beret issued to people's volunteer spacer militia."
	icon_state = "alaberetalt"
	item_state = "alaberetalt"

/obj/item/clothing/head/beret/tajaran/nka
	name = "\improper New Kingdom Naval beret"
	desc = "A formal black beret with a blue band. This is worn by NKA naval servicemen and crewmen such as the Imperial Marines."
	icon_state = "navalberetblue"
	item_state = "navalberetblue"

/obj/item/clothing/head/beret/tajaran/nka/officer
	name = "\improper New Kingdom Naval officer beret"
	desc = "A formal black beret with a golden band. This is worn by members of the NKA naval officer corps. These are prized in the New Kingdom thanks to the Navy's popularity."
	icon_state = "navalberetofficer"
	item_state = "navalberetofficer"

/obj/item/clothing/head/beret/tajaran/raakti_shariim
	name = "\improper Raakti Shariim beret"
	desc = "A blue beret with a pale-gold twin-suns insignia, signifying a Constable of the NKA's Raakti Shariim."
	icon_state = "raakti_shariim_beret"
	item_state = "raakti_shariim_beret"
	desc_extended = "The Raakti Shariim (Royal Peacekeepers in Ceti Basic) are the New Kingdom of Adhomai's policing and \
		peacekeeping force, working closely with both the Royal Constabulary and the Royal Ministry of Intelligence to \
		seek out internal threats to the Kingdom such as spies, terrorists, and other domestic enemies to the crown. \
		The Raakti Shariim's uniforms incorporate a dark, navy blue paired with a lilac accent and pale-gold twin-sun \
		insignia."

/obj/item/clothing/head/tajaran/nka_cap
	name = "\improper Imperial Adhomian Army service cap"
	desc = "A simple service cap worn by soldiers of the Imperial Adhomian Army."
	icon_state = "nkahat"
	item_state = "nkahat"

/obj/item/clothing/head/tajaran/nka_cap/commander
	name = "\improper Imperial Adhomian Army commander's service cap"
	desc = "A fancy service cap worn by officer of the Imperial Adhomian Army."
	icon_state = "nka_commander_hat"
	item_state = "nka_commander_hat"

/obj/item/clothing/head/tajaran/nka_cap/sailor
	name = "\improper Royal Navy service hat"
	desc = "A simple service hat worn by sailors of the Royal Navy."
	icon_state = "nka_sailor_hat"
	item_state = "nka_sailor_hat"

/obj/item/clothing/head/tajaran/consular
	name = "\improper People's Republic consular peaked cap"
	desc = "A peaked cap worn by the diplomatic service of the People's Republic of Adhomai."
	icon_state = "pra_consularhat"
	item_state = "pra_consularhat"
	desc_extended = "The People's Republic of Adhomai has enjoyed recognition across the Spur for longer than any other nation on Adhomai. \
	Given the ambitions of the Republic, its Diplomatic Service remains an important part of Hadiist foreign affairs, being seen everywhere \
	from Tau Ceti to the Coalition. The Service's mission is twofold. While ensuring cooperation and cordial affairs with potential trade \
	partners, Consulars are typically expected to assist in intelligence gathering."

/obj/item/clothing/head/tajaran/consular/dpra
	name = "\improper Democratic People's Republic consular beret"
	desc = "A beret worn by the diplomatic service of the Democratic People's Republic of Adhomai."
	icon_state = "dpra_consularhat"
	item_state = "dpra_consularhat"
	desc_extended = "The Democratic People's Republic of Adhomai continues a stance of restrained diplomatic relations. Few nations enjoy a communicative \
	let alone cordial relationship with the rebel nation. However, to achieve its mission in freeing the Tajaran people, off-world or otherwise, the Democratic \
	Republic maintains a small diplomatic service focused entirely on Tajaran communities and little else."

/obj/item/clothing/head/tajaran/consular/nka
	name = "\improper New Kingdom consular peaked cap"
	desc = "A peaked cap worn by the diplomatic service of the New Kingdom of Adhomai."
	icon_state = "nka_consularhat"
	item_state = "nka_consularhat"
	desc_extended = "The New Kingdom of Adhomai has seen a rise in its international relations since it revolted in 2450. Having few working relationships, \
	such as the Empire of Dominia, the New Kingdom's approach remains tied to its continued efforts to bring in Megacorporations. While the focus is improving \
	relations for economic benefit, the Diplomatic Service does have an additional duty of aiding the Royalist communities across the Spur."

/obj/item/clothing/head/tajaran/archeologist
	name = "archeologist hat"
	desc = "A well-worn fedora favored by Adhomian explorers and archeologists. Not very protective but still very stylish."
	icon_state = "explorer_hat"
	item_state = "explorer_hat"

/obj/item/clothing/head/helmet/amohda
	name = "\improper Amohdan swordsman helmet"
	desc = "A helmet used by the traditional warriors of Amohda."
	icon = 'icons/obj/tajara_items.dmi'
	icon_state = "amohdan_helmet"
	item_state = "amohdan_helmet"
	contained_sprite = TRUE
	body_parts_covered = HEAD|FACE|EYES
	flags_inv = HIDEMASK|HIDEEARS|HIDEEYES|HIDEFACE|BLOCKHAIR
	species_restricted = list(BODYTYPE_TAJARA)
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_MINOR
	)
	allow_hair_covering = FALSE
	desc_extended = "The Feudal Era of Amohda is famous for the steel swords which became common. Many renowned swordsmen and famous warriors would travel the land fighting duels of \
	single combat in their quests to become the greatest swordsman. Modern Amohda is under the control of the DPRA's Adhomai Liberation Army, further solidified after the defeat \
	of a Nationalist revolt vying for a truly independent Amohda. The region is still beset by trouble within and without as a deeply divided Amohdan people continue to struggle in the \
	bloody conflict to stamp out Nationalistic and to a lesser extent, divided Monarchistic sentiments while their rivals from the New Kingdom of Adhomai watch from the seas they rule \
	and the People's Republic of Adhomai looms over the southern end of the island..."
	siemens_coefficient = 0.35
	has_storage = FALSE

/obj/item/clothing/head/helmet/kettle
	name = "kettle helmet"
	desc = "A kettle helmet used by the forces of the new Kingdom of Adhomai."
	icon = 'icons/obj/tajara_items.dmi'
	icon_state = "kettle"
	item_state = "kettle"
	contained_sprite = TRUE
	armor = list(
		MELEE = ARMOR_MELEE_PLASTEEL,
		BULLET = ARMOR_BALLISTIC_PISTOL_CALIBER,
		LASER = ARMOR_LASER_LOW_HEAT,
		ENERGY = ARMOR_ENERGY_MINOR,
		BOMB = ARMOR_BOMB_MINOR
	)
	has_storage = FALSE

/obj/item/clothing/head/tajaran/nka_merchant_navy
	name = "\improper Her Majesty's Mercantile Flotilla cap"
	desc = "A cap worn by the crew of the New Kingdom's space merchant navy. It is an essential part of any respectable sailor's uniform."
	icon_state = "nka_merchant_navy_hat"
	item_state = "nka_merchant_navy_hat"

/obj/item/clothing/head/tajaran/nka_merchant_navy/captain
	name = "\improper Her Majesty's Mercantile Flotilla captain cap"
	desc = "A cap worn by the captain of the New Kingdom's space merchant navy. A fancier version of the sailor cap."
	icon_state = "nka_merchant_navy_captain_hat"
	item_state = "nka_merchant_navy_captain_hat"

/obj/item/clothing/head/tajaran/ala_officer
	name = "\improper Adhomai Liberation Army officer hat"
	desc = "A cap issued to adhomai liberation army officers."
	icon_state = "ala-officer_hat"
	item_state = "ala-officer_hat"

/obj/item/clothing/head/tajaran/ala_wraps
	name = "\improper Adhomai Liberation Army face wraps"
	desc = "Face wraps used by soldier and guerilla forces of the adhomai liberation army."
	icon_state = "ala-grunt-wraps-hood"
	item_state = "ala-grunt-wraps-hood"
	flags_inv = HIDEMASK|HIDEEARS|HIDEEYES|HIDEFACE|BLOCKHAIR
	body_parts_covered = HEAD|FACE|EYES
	species_restricted = list(BODYTYPE_TAJARA)

/obj/item/clothing/head/tajaran/army_commissar
	name = "\improper Grand People's Army commissar hat"
	desc = "A peaked cap used by Party Commissars attached to military units."
	desc_extended = "Party Commissars are high ranking members of the Party of the Free Tajara under the Leadership of Hadii attached to army units, who ensures that soldiers and \
	their commanders follow the principles of Hadiism. Their duties are not only limited to enforcing the republican ideals among the troops and reporting possible subversive elements, \
	they are expected to display bravery in combat and lead by example."
	icon_state = "pracommisar_hat"
	item_state = "pracommisar_hat"

/obj/item/clothing/head/tajaran/psis
	name = "\improper People's Strategic Intelligence Service cap"
	desc = "A hat issued to the agents of the People's Strategic Intelligence Service."
	desc_extended = "The People's Strategic Intelligence service is the main intelligence agency of the People's Republic. In the wake of the revolution that had won the species their independence, \
	the budding government recognized the need for covert operations. Several agents and informants are employed by the PSIS, both in domestic and foreign theaters. The agency makes use of \
	espionage, sabotage, assassination, interrogation, blackmail, and all other short of subterfuge, during their operations. Subversive elements within the People's Republican are dealt with \
	quickly, usually through night raids and abductions conducted with aid of black unmarked cars. Tajara residing in other systems are not truly safe from the Intelligence Service, as they are \
	known to deploy their agents against off-world targets. Republican spies, enforces and collaborators are present in Mendell City's district six, carrying out orders or watching their fellow Tajara."
	icon_state = "psis_hat"
	item_state = "psis_hat"

/obj/item/clothing/head/tajaran/pra_cop
	name = "\improper PRA NPD pilotka"
	desc = "A hat issued to the PRA national police department, to be worn during the summer months."
	desc_extended = "The National Police Department is the largest and best equipped police force on Adhomai. \
	Responsible for law enforcement in the People's Republic, the olive drab uniforms and polished badges have maintained peace and order, \
	or inspired fear, within the population since the nation's founding."
	icon_state = "taj_cop_pilotka"
	item_state = "taj_cop_pilotka"

/obj/item/clothing/head/tajaran/pra_cop/winter
	name = "\improper PRA NPD woolen hat"
	desc = "A warm hat issued to the PRA national police department, to be worn during the colder seasons."
	icon_state = "taj_cop_hat"
	item_state = "taj_cop_hat"
	cold_protection = HEAD
	min_cold_protection_temperature = MODERATE_MIN_COLD_PROTECTION_TEMPERATURE

/obj/item/clothing/head/tajaran/pra_cop/rural
	name = "\improper PRA NPD hat"
	desc = "A hat issued to the PRA national police department, to be worn by cops working in the rural parts of the country."
	icon_state = "taj_cop_hat_rural"
	item_state = "taj_cop_hat_rural"
