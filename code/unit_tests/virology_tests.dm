/datum/unit_test/virology_timeline
	name = "VIROLOGY: Case timeline and recovery"
	groups = list("generic")

/datum/unit_test/virology_timeline/start_test()
	var/singleton/virology_illness/profile = GET_SINGLETON(/singleton/virology_illness/glasslight)
	var/onset = "1796599990"
	var/recovery = virology_time_after(onset, profile.early_duration + profile.peak_duration + profile.recovery_duration)
	var/mob/living/carbon/human/first_patient = new(locate(20, 20, 1))
	var/mob/living/carbon/human/second_patient = new(locate(20, 20, 1))
	var/datum/virology_case/first = new(first_patient, profile, onset, null, recovery)
	var/datum/virology_case/second = new(second_patient, profile, onset, null, recovery)
	var/starts_early = first.stage_at(onset) == 1
	var/reaches_peak = first.stage_at(virology_time_after(onset, profile.early_duration)) == 2
	var/recovers = first.stage_at(recovery) == 0
	first.treated_at = virology_time_after(onset, 1 MINUTE)
	var/independent = first.stage_at(first.treated_at) == 3 && second.stage_at(first.treated_at) == 1
	var/wrong_dose_rejected = !second.treat("dry_voice")
	qdel(first)
	var/cleared = !first_patient.virology_case && second_patient.virology_case == second
	qdel(second)
	qdel(first_patient)
	qdel(second_patient)
	TEST_ASSERT_EQUAL(virology_seconds_between("1796600001", onset), 11, "Second precision survives a carry between timestamp parts.")
	TEST_ASSERT(starts_early && reaches_peak, "The case should enter peak symptoms as time elapses.")
	TEST_ASSERT(recovers, "A case should resolve at its recovery timestamp.")
	TEST_ASSERT(independent && cleared, "Treatment and cleanup should only affect the selected patient.")
	TEST_ASSERT(wrong_dose_rejected, "A mismatched dose should be rejected.")
	return TEST_PASS("Case progression, recovery, and isolation of patient state are correct.")

/datum/unit_test/virology_port_schedule
	name = "VIROLOGY: Consecutive and separate port visits"
	groups = list("generic")

/datum/unit_test/virology_port_schedule/start_test()
	// BYOND calendar day 0 was a Saturday. Day 2 was a Monday.
	var/monday = 10005
	var/sunday = monday + 6
	var/next_monday = monday + 7
	var/list/weekend = list("Saturday", "Sunday")
	var/list/separate = list("Thursday", "Sunday")
	TEST_ASSERT_EQUAL(SSdisease.latest_completed_visit(sunday, weekend), monday, "Sunday is still part of the weekend visit.")
	TEST_ASSERT_EQUAL(SSdisease.latest_completed_visit(next_monday, weekend), next_monday, "Monday starts the new rotation.")
	TEST_ASSERT_EQUAL(SSdisease.latest_completed_visit(next_monday + 2, weekend), next_monday, "Midweek startup should reuse that visit.")
	TEST_ASSERT_EQUAL(SSdisease.latest_completed_visit(sunday, separate), monday + 4, "Thursday is a separate completed visit.")
	return TEST_PASS("Port visits only complete after the last scheduled day.")
