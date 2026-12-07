-- Seismic Watch: East Africa
-- Database schema. Times are stored in UTC.

CREATE DATABASE IF NOT EXISTS seismic_watch
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE seismic_watch;

-- One row per USGS earthquake event
CREATE TABLE IF NOT EXISTS earthquake (
  event_id      VARCHAR(64)  NOT NULL PRIMARY KEY,
  event_time    DATETIME     NOT NULL,
  latitude      DECIMAL(9,6) NOT NULL,
  longitude     DECIMAL(9,6) NOT NULL,
  depth_km      DECIMAL(7,2),
  magnitude     DECIMAL(4,2),
  mag_type      VARCHAR(16),
  place         VARCHAR(255),
  tsunami       TINYINT(1)   NOT NULL DEFAULT 0,
  event_type    VARCHAR(32),
  status        VARCHAR(16),
  ingested_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_event_time (event_time),
  INDEX idx_location (latitude, longitude)
) ENGINE=InnoDB;

-- One row per scheduled ingestion run, for auditing
CREATE TABLE IF NOT EXISTS ingestion_log (
  log_id           INT AUTO_INCREMENT PRIMARY KEY,
  run_started      TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  events_fetched   INT,
  events_inserted  INT,
  status           VARCHAR(16),
  message          TEXT
) ENGINE=InnoDB;
