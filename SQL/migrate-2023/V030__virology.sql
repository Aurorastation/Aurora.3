CREATE TABLE ss13_virology_rotation (
    id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
    visit_id VARCHAR(128) NOT NULL,
    completed_at BIGINT NOT NULL,
    sector_key VARCHAR(96) NOT NULL,
    sector_seen_at BIGINT NOT NULL,
    pool TEXT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE ss13_virology_cases (
    char_id INT NOT NULL PRIMARY KEY,
    illness_id VARCHAR(64) NOT NULL,
    onset_at BIGINT NOT NULL,
    treated_at BIGINT NOT NULL DEFAULT 0,
    recovery_at BIGINT NOT NULL,
    CONSTRAINT fk_virology_character FOREIGN KEY (char_id) REFERENCES ss13_characters (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
