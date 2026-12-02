CREATE INDEX `idx_history_type_id` ON `ss13_persistent_history` (`type`, `id`);
CREATE INDEX `idx_history_type_attribute_id` ON `ss13_persistent_history` (`type`, `attribute`, `id`);
