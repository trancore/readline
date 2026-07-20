CREATE TABLE app_settings (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  entry_retention_days INTEGER NOT NULL DEFAULT 90
    CHECK (entry_retention_days BETWEEN 30 AND 365),
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO app_settings (id, entry_retention_days) VALUES (1, 90);
