ALTER TABLE `ss13_characters_flavour`
    ADD COLUMN `portrait_url` VARCHAR(512) DEFAULT NULL AFTER `flavour_feet`,
    ADD COLUMN `flavour_ooc` TEXT DEFAULT NULL AFTER `portrait_url`;
