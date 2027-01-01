//
// Role and Faction Defines
//

// Job flags
#define NUM_JOB_DEPTS 4 // ENGSEC, MEDSCI, SERVICE and EVENTDEPT

// ENGSEC
#define JOB_FLAG_ENGSEC (1<<0)
#define JOB_FLAG_CAPTAIN (1<<0)
#define JOB_FLAG_HOS (1<<1)
#define JOB_FLAG_WARDEN (1<<2)
#define JOB_FLAG_FORENSICS (1<<3)
#define JOB_FLAG_OFFICER (1<<4)
#define JOB_FLAG_CHIEF (1<<5)
#define JOB_FLAG_ENGINEER (1<<6)
#define JOB_FLAG_ATMOSTECH (1<<7)
#define JOB_FLAG_AI (1<<8)
#define JOB_FLAG_CYBORG (1<<9)
#define JOB_FLAG_INTERN_SEC (1<<10)
#define JOB_FLAG_INTERN_ENG (1<<11)
#define JOB_FLAG_BRIDGE_CREW (1<<12)
#define JOB_FLAG_OPERATIONS_MANAGER (1<<13)
#define JOB_FLAG_HRA (1<<14)
#define JOB_FLAG_CONSULAR_ASST (1<<15)
#define JOB_FLAG_DIPLOMAT_GUARD (1<<16)

// MEDSCI
#define JOB_FLAG_MEDSCI (1<<1)
#define JOB_FLAG_RD (1<<0)
#define JOB_FLAG_SCIENTIST (1<<1)
#define JOB_FLAG_CHEMIST (1<<2)
#define JOB_FLAG_CMO (1<<3)
#define JOB_FLAG_DOCTOR (1<<4)
#define JOB_FLAG_SURGEON (1<<5)
#define JOB_FLAG_VIROLOGIST (1<<6)
#define JOB_FLAG_PSYCHIATRIST (1<<7)
#define JOB_FLAG_ROBOTICIST (1<<8)
#define JOB_FLAG_XENOBIOLOGIST (1<<9)
#define JOB_FLAG_MED_TECH (1<<10)
#define JOB_FLAG_INTERN_MED (1<<11)
#define JOB_FLAG_INTERN_SCI (1<<12)
#define JOB_FLAG_XENOBOTANIST (1<<13)
#define JOB_FLAG_XENOARCHEOLOGIST (1<<14)

// SERVICE
#define JOB_FLAG_SERVICE (1<<2)
#define JOB_FLAG_XO (1<<0)
#define JOB_FLAG_BARTENDER (1<<1)
#define JOB_FLAG_BOTANIST (1<<2)
#define JOB_FLAG_CHEF (1<<3)
#define JOB_FLAG_JANITOR (1<<4)
#define JOB_FLAG_LIBRARIAN (1<<5)
#define JOB_FLAG_PASSENGER (1<<6)
#define JOB_FLAG_CARGOTECH (1<<7)
#define JOB_FLAG_MINER (1<<8)
#define JOB_FLAG_LAWYER (1<<9)
#define JOB_FLAG_CHAPLAIN (1<<10)
#define JOB_FLAG_VISITOR (1<<11)
#define JOB_FLAG_CONSULAR (1<<12)
#define JOB_FLAG_MERCHANT (1<<13)
#define JOB_FLAG_JOURNALIST (1<<14)
#define JOB_FLAG_ASSISTANT (1<<15)

// EVENTDEPT
// This is needed because there are just not enough bitflags available across the other departments
#define JOB_FLAG_EVENTDEPT (1<<3)
#define JOB_FLAG_EVENTSEC (1<<0)
#define JOB_FLAG_EVENTENG (1<<1)
#define JOB_FLAG_EVENTMED (1<<2)
#define JOB_FLAG_EVENTSCI (1<<3)
#define JOB_FLAG_EVENTOPS (1<<4)
#define JOB_FLAG_EVENTSRV (1<<5)

// Singular Roles
#define OFF_DUTY_CREW_MEMBER_ROLE /datum/job/visitor
#define REPRESENTATIVE_ROLE /datum/job/representative
#define CONSULAR_ROLE /datum/job/consular
#define JOURNALIST_ROLE /datum/job/journalist
#define CHAPLAIN_ROLE /datum/job/chaplain
#define DIPLOMATIC_AIDE_ROLE /datum/job/diplomatic_aide
#define DIPLOMATIC_BODYGUARD_ROLE /datum/job/diplomatic_bodyguard
#define CORPORATE_AIDE_ROLE /datum/job/corporate_aide

//Event Roles
//Used for generic department jobs for off-ship events
#define EVENTSEC_ROLE /datum/job/eventsec
#define EVENTMED_ROLE /datum/job/eventmed
#define EVENTENG_ROLE /datum/job/eventsec
#define EVENTSCI_ROLE /datum/job/eventsci
#define EVENTOPS_ROLE /datum/job/eventops
#define EVENT_ROLES list(/datum/job/eventsec, /datum/job/eventmed, /datum/job/eventeng, /datum/job/eventsci, /datum/job/eventops, /datum/job/eventsrv)

// Departments
// Used to know what roles are part of which department.
// Notes on COMMAND_SUPPORT_ROLES: HRA is an admin job. Representative is under ALL_FACTION_ROLES. Consular intentionally not included as they are independent.
#define ADMIN_ROLES list(/datum/job/hra)

#define COMMAND_ROLES list(/datum/job/captain, /datum/job/xo, /datum/job/chief_engineer, /datum/job/cmo, /datum/job/rd, /datum/job/hos, /datum/job/operations_manager)
#define COMMAND_SUPPORT_ROLES list(/datum/job/bridge_crew)
#define SCIENCE_ROLES list(/datum/job/scientist, /datum/job/xenoarchaeologist, /datum/job/xenobiologist, /datum/job/xenobotanist, /datum/job/intern_sci, /datum/job/eventsci)
#define MEDICAL_ROLES list(/datum/job/doctor, /datum/job/surgeon, /datum/job/pharmacist, /datum/job/psychiatrist, /datum/job/med_tech, /datum/job/intern_med, /datum/job/eventmed)
#define ENGINEERING_ROLES list(/datum/job/engineer, /datum/job/atmos, /datum/job/intern_eng, /datum/job/eventeng)
#define SERVICE_ROLES list(/datum/job/chaplain, /datum/job/bartender, /datum/job/chef, /datum/job/hydro, /datum/job/janitor, /datum/job/librarian, /datum/job/eventsrv)
#define CIVILIAN_ROLES list(/datum/job/assistant, /datum/job/visitor, /datum/job/journalist)
#define NON_CREW_CIVILIAN_ROLES list(/datum/job/passenger, /datum/job/merchant)
#define SECURITY_ROLES list(/datum/job/warden, /datum/job/investigator, /datum/job/officer, /datum/job/intern_sec, /datum/job/eventsec)
#define OPERATIONS_ROLES list(/datum/job/hangar_tech, /datum/job/mining, /datum/job/machinist, /datum/job/eventops)
#define EQUIPMENT_ROLES list(/datum/job/ai, /datum/job/cyborg)

#define ALL_ROLES list(COMMAND_ROLES, COMMAND_SUPPORT_ROLES, ENGINEERING_ROLES, SERVICE_ROLES, CIVILIAN_ROLES, NON_CREW_CIVILIAN_ROLES, OPERATIONS_ROLES, MEDICAL_ROLES, SCIENCE_ROLES, SECURITY_ROLES, EQUIPMENT_ROLES)

// Factions
// Used to know what what roles are allowed to play as which factions.
#define SCC_ROLES list(COMMAND_ROLES, COMMAND_SUPPORT_ROLES, EQUIPMENT_ROLES, OFF_DUTY_CREW_MEMBER_ROLE)
#define NT_ROLES list(SCIENCE_ROLES, MEDICAL_ROLES, SERVICE_ROLES, CIVILIAN_ROLES, REPRESENTATIVE_ROLE)
#define PMC_ROLES list(SECURITY_ROLES, MEDICAL_ROLES, CIVILIAN_ROLES, REPRESENTATIVE_ROLE)
#define IDRIS_ROLES list(SECURITY_ROLES, SERVICE_ROLES, CIVILIAN_ROLES, REPRESENTATIVE_ROLE)
#define ZAVOD_ROLES list(SECURITY_ROLES, SCIENCE_ROLES, ENGINEERING_ROLES, CIVILIAN_ROLES, REPRESENTATIVE_ROLE)
#define ZENG_ROLES list(SCIENCE_ROLES, MEDICAL_ROLES, CIVILIAN_ROLES, REPRESENTATIVE_ROLE)
#define HEPH_ROLES list(OPERATIONS_ROLES, ENGINEERING_ROLES, CIVILIAN_ROLES, REPRESENTATIVE_ROLE)
#define ORION_ROLES list(OPERATIONS_ROLES, CIVILIAN_ROLES, REPRESENTATIVE_ROLE, SERVICE_ROLES)
#define INDEP_ROLES list(NON_CREW_CIVILIAN_ROLES, CONSULAR_ROLE, JOURNALIST_ROLE, CHAPLAIN_ROLE, OFF_DUTY_CREW_MEMBER_ROLE, JOURNALIST_ROLE, DIPLOMATIC_AIDE_ROLE, DIPLOMATIC_BODYGUARD_ROLE)

// Each category is ordered from least to most impaired.
#define JOB_MOBILITY_UNIMPAIRED 0
#define JOB_MOBILITY_IMPAIRED 1
#define JOB_MOBILITY_HEAVILY_IMPAIRED 2

#define JOB_EYESIGHT_PERFECT 0
#define JOB_EYESIGHT_FLAWED 1
#define JOB_EYESIGHT_BLIND 2

#define JOB_SPEECH_MINIMAL_IMPEDIMENT 0
#define JOB_SPEECH_IMPEDIMENT 1
#define JOB_SPEECH_HEAVY_IMPEDIMENT 2
#define JOB_SPEECH_MUTE 3

#define JOB_HEARING_HEALTHY 0
#define JOB_HEARING_IMPAIRED 1

#define JOB_LIMBS_UNIMPAIRED 0
#define JOB_LIMBS_IMPAIRED 1
#define JOB_LIMBS_BILATERAL_LOSS 2
