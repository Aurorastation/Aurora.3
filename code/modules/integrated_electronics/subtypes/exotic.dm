/*
 * subtypes/exotic.dm
 * Complexity-efficient, platinum-core integrated circuit components and high-capacity assemblies
 * fabricated exclusively via the Protolathe after unlocking Tier 4 microelectronics research.
 */

// =========================================================================
// High-Capacity Exotic Assemblies
// =========================================================================

/obj/item/electronic_assembly/medium/exotic
	name = "platinum-core medium circuit case"
	desc = "A precision-milled medium circuit assembly reinforced with platinum micro-traces for significantly higher component density."
	max_components = 75
	max_complexity = 220

/obj/item/electronic_assembly/large/exotic
	name = "platinum-core large circuit case"
	desc = "A heavy-duty large circuit assembly featuring platinum-gold busbars for extreme component density."
	max_components = 150
	max_complexity = 380

/obj/item/electronic_assembly/drone/exotic
	name = "platinum-core drone circuit case"
	desc = "An autonomous drone assembly with high-density platinum-lattice routing."
	max_components = 60
	max_complexity = 160

// =========================================================================
// Complexity-Efficient Exotic Circuit Components (Protolathe-only)
// =========================================================================

/obj/item/integrated_circuit/transfer/wireless/exotic
	name = "quantum subspace transceiver"
	desc = "A platinum-core miniaturized subspace transceiver that occupies a fraction of standard assembly complexity."
	complexity = 3
	spawn_flags = 0

/obj/item/integrated_circuit/power/transmitter/exotic
	name = "platinum power transmission circuit"
	desc = "A high-efficiency, miniaturized wireless power transmitter with superconducting platinum coils."
	complexity = 4
	spawn_flags = 0

/obj/item/integrated_circuit/power/transmitter/large/exotic
	name = "high-density power transmission circuit"
	desc = "A compact high-output wireless power transmitter built with platinum-phoron superconductors."
	w_class = WEIGHT_CLASS_SMALL
	complexity = 8
	spawn_flags = 0

/obj/item/integrated_circuit/smart/coordinate_navigator/exotic
	name = "quantum coordinate navigator"
	desc = "A miniaturized, platinum-lattice pathfinding processor with minimal complexity overhead."
	complexity = 5
	size = 1
	spawn_flags = 0

/obj/item/integrated_circuit/input/sensor/exotic
	name = "miniaturized proximity sensor"
	desc = "A compact, platinum-tuned proximity sensor requiring minimal assembly complexity."
	complexity = 3
	spawn_flags = 0

/obj/item/integrated_circuit/input/adv_med_scanner/exotic
	name = "miniaturized advanced medical scanner"
	desc = "A high-density diagnostic array compressed onto a platinum-silver substrate."
	complexity = 3
	spawn_flags = 0

/obj/item/integrated_circuit/input/atmo_scanner/exotic
	name = "miniaturized atmospheric scanner"
	desc = "A compact gas-analysis circuit etched onto a platinum-gold wafer."
	complexity = 2
	spawn_flags = 0

/obj/item/integrated_circuit/output/text_to_speech/exotic
	name = "miniaturized text-to-speech circuit"
	desc = "A compact vocal synthesis chip built on a platinum-core logic board."
	complexity = 3
	spawn_flags = 0

/obj/item/integrated_circuit/output/video_camera/exotic
	name = "miniaturized video camera circuit"
	desc = "A compact optical-relay camera circuit with diamond-lens focusing."
	w_class = WEIGHT_CLASS_TINY
	complexity = 2
	spawn_flags = 0

/obj/item/integrated_circuit/manipulation/grabber/exotic
	name = "miniaturized grabber"
	desc = "A compact magnetic manipulation actuator with platinum-wound micro-servos."
	complexity = 3
	spawn_flags = 0

/obj/item/integrated_circuit/manipulation/thrower/exotic
	name = "miniaturized thrower"
	desc = "A compact kinetic propulsion actuator with platinum-lattice field coils."
	complexity = 4
	spawn_flags = 0

/obj/item/integrated_circuit/manipulation/bubble_shield/exotic
	name = "miniaturized shield generator"
	desc = "A compact defensive field projector stabilized with platinum and diamond emitters."
	complexity = 5
	spawn_flags = 0
