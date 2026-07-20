PRAGMA foreign_keys = ON;

CREATE TABLE categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE feeds (
  id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, feed_url TEXT NOT NULL UNIQUE,
  site_url TEXT, category_id INTEGER, last_fetched_at TEXT, last_error TEXT,
  fetch_interval_minutes INTEGER NOT NULL DEFAULT 60, enabled INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL
);
CREATE INDEX idx_feeds_category_id ON feeds(category_id);
CREATE INDEX idx_feeds_enabled_last_fetched ON feeds(enabled, last_fetched_at);
CREATE TABLE entries (
  id INTEGER PRIMARY KEY AUTOINCREMENT, feed_id INTEGER NOT NULL, guid TEXT NOT NULL,
  title TEXT NOT NULL, url TEXT NOT NULL, summary TEXT, author TEXT, image_url TEXT,
  published_at TEXT, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (feed_id) REFERENCES feeds(id) ON DELETE CASCADE, UNIQUE(feed_id, guid)
);
CREATE INDEX idx_entries_feed_id ON entries(feed_id);
CREATE INDEX idx_entries_published_at ON entries(published_at DESC, id DESC);
CREATE INDEX idx_entries_created_at ON entries(created_at DESC, id DESC);
CREATE TABLE entry_states (
  entry_id INTEGER PRIMARY KEY, read INTEGER NOT NULL DEFAULT 0, starred INTEGER NOT NULL DEFAULT 0,
  read_at TEXT, starred_at TEXT, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (entry_id) REFERENCES entries(id) ON DELETE CASCADE
);
CREATE INDEX idx_entry_states_read ON entry_states(read);
CREATE INDEX idx_entry_states_starred ON entry_states(starred);
CREATE INDEX idx_entry_states_updated_at ON entry_states(updated_at);
CREATE TABLE notification_rules (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, keyword TEXT, feed_id INTEGER,
  category_id INTEGER, enabled INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (feed_id) REFERENCES feeds(id) ON DELETE CASCADE,
  FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
);
CREATE INDEX idx_notification_rules_enabled ON notification_rules(enabled);
CREATE TABLE devices (
  id INTEGER PRIMARY KEY AUTOINCREMENT, platform TEXT NOT NULL, push_token TEXT NOT NULL UNIQUE,
  enabled INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX idx_devices_enabled ON devices(enabled);
