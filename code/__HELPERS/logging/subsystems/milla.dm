/proc/log_subsystem_milla(text)
// SUppress this in case of unit tests, it's essentially useless
#if defined(UNIT_TEST)
	LOG_GITHUB_DEBUG("MILLA: [text]")
#else
	if (GLOB.config.logsettings["log_subsystems_milla"])
		WRITE_LOG(GLOB.config.logfiles["world_subsystems_milla"], "MILLA: [text]")
#endif

/proc/log_subsystem_milla_debug(text)
// SUppress this in case of unit tests, it's essentially useless
#if defined(UNIT_TEST)
	LOG_GITHUB_DEBUG("MILLA-Debug: [text]")
#else
	if (GLOB.config.logsettings["log_subsystems_milla_debug"])
		WRITE_LOG(GLOB.config.logfiles["world_subsystems_milla_debug"], "MILLA-Debug: [text]")
#endif
