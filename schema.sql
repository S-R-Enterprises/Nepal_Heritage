-- Nepal Heritage: LEGACY MySQL 8.0.16+ schema (23 tables)
--
-- The active schema is PostgreSQL. Use server/prisma/schema.prisma with Prisma
-- Migrate, or the generated SQL in server/prisma/migrations/20261114000000_init.
-- This file is kept only as a historical MySQL reference and must not be used
-- for the Render PostgreSQL database.
--
-- Notes
-- - InnoDB and utf8mb4 so Nepali text and foreign keys work.
-- - Ids are BIGINT UNSIGNED. Money is DECIMAL(10,2) in NPR. Times are UTC.
-- - Tables are ordered so every foreign key points at a table that already exists.
-- - CHECK constraints are enforced from MySQL 8.0.16. Prisma does not model them; if you use
--   Prisma Migrate, run "prisma migrate dev --create-only" and paste them into the first migration.
-- - xp_events.source_id points at a visit, gem or other record by type, so it has no foreign key.

-- CREATE DATABASE IF NOT EXISTS nepal_heritage CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
-- USE nepal_heritage;

SET NAMES utf8mb4;

-- ===========================================================================
-- Tables with no dependencies
-- ===========================================================================

-- 1. users: app users, linked to Firebase by firebase_uid
CREATE TABLE users (
  id                 BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  firebase_uid       VARCHAR(128)    NOT NULL,
  name               VARCHAR(120)    NOT NULL,
  email              VARCHAR(255)    NOT NULL,
  phone              VARCHAR(20)     NULL,
  country_code       CHAR(2)         NOT NULL,
  role               ENUM('traveler','operator','admin') NOT NULL DEFAULT 'traveler',
  nickname           VARCHAR(40)     NULL,
  leaderboard_opt_in TINYINT(1)      NOT NULL DEFAULT 0,
  language           ENUM('en','ne') NOT NULL DEFAULT 'en',
  total_xp           INT             NOT NULL DEFAULT 0,  -- cache; xp_events is the source of truth
  level_no           INT             NOT NULL DEFAULT 1,
  created_at         DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  deleted_at         DATETIME(3)     NULL,
  PRIMARY KEY (id),
  UNIQUE KEY users_firebase_uid_key (firebase_uid),
  UNIQUE KEY users_email_key (email),
  UNIQUE KEY users_nickname_key (nickname),
  KEY users_leaderboard_opt_in_total_xp_idx (leaderboard_opt_in, total_xp),
  CONSTRAINT users_total_xp_nonneg CHECK (total_xp >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. sites: heritage sites
CREATE TABLE sites (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name           VARCHAR(160)    NOT NULL,
  name_ne        VARCHAR(160)    NULL,
  description    TEXT            NOT NULL,
  description_ne TEXT            NULL,
  latitude       DECIMAL(9,6)    NOT NULL,
  longitude      DECIMAL(9,6)    NOT NULL,
  address        VARCHAR(255)    NULL,
  heritage_type  VARCHAR(40)     NOT NULL,
  unesco_listed  TINYINT(1)      NOT NULL DEFAULT 0,
  active         TINYINT(1)      NOT NULL DEFAULT 1,
  created_at     DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY sites_active_idx (active),
  FULLTEXT KEY sites_name_description_idx (name, description)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. events: festivals and cultural events
CREATE TABLE events (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name             VARCHAR(160)    NOT NULL,
  name_ne          VARCHAR(160)    NULL,
  description      TEXT            NOT NULL,
  start_date       DATE            NOT NULL,
  end_date         DATE            NOT NULL,
  nepali_date_text VARCHAR(80)     NOT NULL,
  city             VARCHAR(80)     NOT NULL,
  verified_by      VARCHAR(120)    NULL,
  verified_at      DATE            NULL,
  active           TINYINT(1)      NOT NULL DEFAULT 1,
  created_at       DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY events_start_date_end_date_idx (start_date, end_date),
  CONSTRAINT events_dates_ordered CHECK (end_date >= start_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. levels: level names and XP thresholds (reference data)
CREATE TABLE levels (
  level_no    INT          NOT NULL,
  name        VARCHAR(60)  NOT NULL,
  xp_required INT          NOT NULL,
  created_at  DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (level_no),
  CONSTRAINT levels_xp_required_nonneg CHECK (xp_required >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. badges: badge definitions (the awarding logic lives in the backend)
CREATE TABLE badges (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  code        VARCHAR(40)     NOT NULL,
  name        VARCHAR(80)     NOT NULL,
  description VARCHAR(255)    NOT NULL,
  rule        VARCHAR(255)    NOT NULL,
  created_at  DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY badges_code_key (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ===========================================================================
-- Accounts
-- ===========================================================================

-- 6. device_tokens: push notification tokens
CREATE TABLE device_tokens (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  fcm_token  VARCHAR(255)    NOT NULL,
  platform   ENUM('android','ios') NOT NULL,
  created_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY device_tokens_fcm_token_key (fcm_token),
  KEY device_tokens_user_id_idx (user_id),
  CONSTRAINT device_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. operator_sites: which sites an operator manages
CREATE TABLE operator_sites (
  user_id    BIGINT UNSIGNED NOT NULL,
  site_id    BIGINT UNSIGNED NOT NULL,
  created_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (user_id, site_id),
  KEY operator_sites_site_id_idx (site_id),
  CONSTRAINT operator_sites_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT operator_sites_site_id_fkey FOREIGN KEY (site_id) REFERENCES sites (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ===========================================================================
-- Content
-- ===========================================================================

-- 8. site_photos
CREATE TABLE site_photos (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  site_id    BIGINT UNSIGNED NOT NULL,
  url        VARCHAR(500)    NOT NULL,
  sort_order INT             NOT NULL DEFAULT 0,
  created_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY site_photos_site_id_idx (site_id),
  CONSTRAINT site_photos_site_id_fkey FOREIGN KEY (site_id) REFERENCES sites (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. hotels: nearby hotels with official type labels
CREATE TABLE hotels (
  id               BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  site_id          BIGINT UNSIGNED NOT NULL,
  name             VARCHAR(160)    NOT NULL,
  hotel_type       ENUM('star','tourist_standard','resort','heritage_boutique','lodge','homestay') NOT NULL,
  star_grade       TINYINT         NULL,
  locally_owned    TINYINT(1)      NOT NULL DEFAULT 0,
  sponsored        TINYINT(1)      NOT NULL DEFAULT 0,
  license_verified TINYINT(1)      NOT NULL DEFAULT 0,
  contact          VARCHAR(120)    NULL,
  url              VARCHAR(500)    NULL,
  created_at       DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY hotels_site_id_sponsored_idx (site_id, sponsored),
  CONSTRAINT hotels_star_grade_range CHECK (star_grade IS NULL OR star_grade BETWEEN 1 AND 5),
  CONSTRAINT hotels_site_id_fkey FOREIGN KEY (site_id) REFERENCES sites (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. routes: trekking routes
CREATE TABLE routes (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  name            VARCHAR(160)    NOT NULL,
  name_ne         VARCHAR(160)    NULL,
  region          VARCHAR(80)     NOT NULL,
  difficulty      ENUM('easy','moderate','hard') NOT NULL,
  duration_days   INT             NOT NULL,
  description     TEXT            NOT NULL,
  nearest_site_id BIGINT UNSIGNED NULL,
  active          TINYINT(1)      NOT NULL DEFAULT 1,
  created_at      DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY routes_region_idx (region),
  KEY routes_nearest_site_id_idx (nearest_site_id),
  CONSTRAINT routes_duration_positive CHECK (duration_days > 0),
  CONSTRAINT routes_nearest_site_id_fkey FOREIGN KEY (nearest_site_id) REFERENCES sites (id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. event_days: day-by-day schedule for an event
CREATE TABLE event_days (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  event_id   BIGINT UNSIGNED NOT NULL,
  day_number INT             NOT NULL,
  date       DATE            NOT NULL,
  title      VARCHAR(160)    NOT NULL,
  place      VARCHAR(160)    NOT NULL,
  latitude   DECIMAL(9,6)    NULL,
  longitude  DECIMAL(9,6)    NULL,
  start_time TIME(0)         NULL,
  notes      TEXT            NULL,  -- crowds, road closures, etiquette
  created_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY event_days_event_id_day_number_key (event_id, day_number),
  CONSTRAINT event_days_day_number_positive CHECK (day_number > 0),
  CONSTRAINT event_days_event_id_fkey FOREIGN KEY (event_id) REFERENCES events (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 12. gems: hidden gems submitted by locals (public only when approved)
CREATE TABLE gems (
  id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  submitted_by BIGINT UNSIGNED NOT NULL,
  name         VARCHAR(160)    NOT NULL,
  description  TEXT            NOT NULL,
  category     ENUM('viewpoint','temple','eatery','trail','other') NOT NULL,
  latitude     DECIMAL(9,6)    NOT NULL,
  longitude    DECIMAL(9,6)    NOT NULL,
  status       ENUM('pending','approved','rejected','needs_changes') NOT NULL DEFAULT 'pending',
  review_note  VARCHAR(500)    NULL,
  reviewed_by  BIGINT UNSIGNED NULL,
  reviewed_at  DATETIME(3)     NULL,
  created_at   DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY gems_status_created_at_idx (status, created_at),
  KEY gems_submitted_by_idx (submitted_by),
  KEY gems_reviewed_by_idx (reviewed_by),
  CONSTRAINT gems_submitted_by_fkey FOREIGN KEY (submitted_by) REFERENCES users (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT gems_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES users (id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 13. gem_photos
CREATE TABLE gem_photos (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  gem_id     BIGINT UNSIGNED NOT NULL,
  url        VARCHAR(500)    NOT NULL,
  created_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY gem_photos_gem_id_idx (gem_id),
  CONSTRAINT gem_photos_gem_id_fkey FOREIGN KEY (gem_id) REFERENCES gems (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ===========================================================================
-- Commerce (foreign keys use RESTRICT so financial records are never deleted by accident)
-- ===========================================================================

-- 14. ticket_types: one price per site, ticket name and nationality category
CREATE TABLE ticket_types (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  site_id        BIGINT UNSIGNED NOT NULL,
  name           VARCHAR(120)    NOT NULL,
  category       ENUM('nepali','saarc','foreign') NOT NULL,
  price_npr      DECIMAL(10,2)   NOT NULL,
  daily_capacity INT             NULL,
  active         TINYINT(1)      NOT NULL DEFAULT 1,
  created_at     DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY ticket_types_site_id_name_category_key (site_id, name, category),
  CONSTRAINT ticket_types_price_nonneg CHECK (price_npr >= 0),
  CONSTRAINT ticket_types_capacity_positive CHECK (daily_capacity IS NULL OR daily_capacity > 0),
  CONSTRAINT ticket_types_site_id_fkey FOREIGN KEY (site_id) REFERENCES sites (id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 15. bookings
CREATE TABLE bookings (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id         BIGINT UNSIGNED NOT NULL,
  status          ENUM('pending','paid','cancelled','expired','refunded') NOT NULL DEFAULT 'pending',
  visit_date      DATE            NOT NULL,
  total_npr       DECIMAL(10,2)   NOT NULL,
  hold_expires_at DATETIME(3)     NOT NULL,
  idempotency_key VARCHAR(64)     NULL,
  created_at      DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY bookings_idempotency_key_key (idempotency_key),
  KEY bookings_user_id_created_at_idx (user_id, created_at),
  KEY bookings_status_hold_expires_at_idx (status, hold_expires_at),
  CONSTRAINT bookings_total_nonneg CHECK (total_npr >= 0),
  CONSTRAINT bookings_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 16. booking_items
CREATE TABLE booking_items (
  id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  booking_id     BIGINT UNSIGNED NOT NULL,
  ticket_type_id BIGINT UNSIGNED NOT NULL,
  quantity       INT             NOT NULL,
  unit_price_npr DECIMAL(10,2)   NOT NULL,
  created_at     DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY booking_items_booking_id_idx (booking_id),
  KEY booking_items_ticket_type_id_idx (ticket_type_id),
  CONSTRAINT booking_items_quantity_positive CHECK (quantity > 0),
  CONSTRAINT booking_items_price_nonneg CHECK (unit_price_npr >= 0),
  CONSTRAINT booking_items_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT booking_items_ticket_type_id_fkey FOREIGN KEY (ticket_type_id) REFERENCES ticket_types (id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 17. payments: gateway_txn_id and idempotency_key are unique so a retry never charges twice
CREATE TABLE payments (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  booking_id      BIGINT UNSIGNED NOT NULL,
  gateway         ENUM('esewa','khalti') NOT NULL,
  gateway_txn_id  VARCHAR(100)    NULL,
  idempotency_key VARCHAR(64)     NOT NULL,
  amount_npr      DECIMAL(10,2)   NOT NULL,
  status          ENUM('initiated','success','failed','refunded') NOT NULL DEFAULT 'initiated',
  created_at      DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at      DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY payments_gateway_txn_id_key (gateway_txn_id),
  UNIQUE KEY payments_idempotency_key_key (idempotency_key),
  KEY payments_booking_id_idx (booking_id),
  CONSTRAINT payments_amount_nonneg CHECK (amount_npr >= 0),
  CONSTRAINT payments_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings (id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 18. payment_events: log of gateway notifications (restrict access; set a retention period)
CREATE TABLE payment_events (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  payment_id      BIGINT UNSIGNED NOT NULL,
  event_type      VARCHAR(60)     NOT NULL,
  payload_hash    VARCHAR(64)     NOT NULL,
  raw_payload     JSON            NOT NULL,
  signature_valid TINYINT(1)      NOT NULL,
  received_at     DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY payment_events_payment_id_idx (payment_id),
  CONSTRAINT payment_events_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES payments (id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 19. tickets: QR tickets scanned at the gate
CREATE TABLE tickets (
  id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  booking_item_id BIGINT UNSIGNED NOT NULL,
  qr_token        CHAR(64)        NOT NULL,
  status          ENUM('valid','used','expired','cancelled') NOT NULL DEFAULT 'valid',
  valid_for_date  DATE            NOT NULL,
  used_at         DATETIME(3)     NULL,
  scanned_by      BIGINT UNSIGNED NULL,
  created_at      DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY tickets_qr_token_key (qr_token),
  KEY tickets_booking_item_id_idx (booking_item_id),
  KEY tickets_scanned_by_idx (scanned_by),
  CONSTRAINT tickets_booking_item_id_fkey FOREIGN KEY (booking_item_id) REFERENCES booking_items (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT tickets_scanned_by_fkey FOREIGN KEY (scanned_by) REFERENCES users (id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ===========================================================================
-- Progress and audit
-- ===========================================================================

-- 20. visits: one verified visit per scanned ticket (ticket_id is unique)
CREATE TABLE visits (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  site_id    BIGINT UNSIGNED NOT NULL,
  ticket_id  BIGINT UNSIGNED NOT NULL,
  visited_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY visits_ticket_id_key (ticket_id),
  KEY visits_user_id_idx (user_id),
  KEY visits_site_id_idx (site_id),
  CONSTRAINT visits_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT visits_site_id_fkey FOREIGN KEY (site_id) REFERENCES sites (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT visits_ticket_id_fkey FOREIGN KEY (ticket_id) REFERENCES tickets (id)
    ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 21. xp_events: XP ledger. The unique key stops a ticket or gem paying out XP twice.
CREATE TABLE xp_events (
  id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id    BIGINT UNSIGNED NOT NULL,
  type       ENUM('site_visit','event_checkin','trek_complete','gem_approved','package_complete','review') NOT NULL,
  source_id  BIGINT UNSIGNED NOT NULL,
  points     INT             NOT NULL,
  created_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY xp_events_user_id_type_source_id_key (user_id, type, source_id),
  KEY xp_events_user_id_created_at_idx (user_id, created_at),
  KEY xp_events_created_at_user_id_idx (created_at, user_id),
  CONSTRAINT xp_events_points_positive CHECK (points > 0),
  CONSTRAINT xp_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 22. user_badges
CREATE TABLE user_badges (
  user_id   BIGINT UNSIGNED NOT NULL,
  badge_id  BIGINT UNSIGNED NOT NULL,
  earned_at DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (user_id, badge_id),
  KEY user_badges_badge_id_idx (badge_id),
  CONSTRAINT user_badges_user_id_fkey FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT user_badges_badge_id_fkey FOREIGN KEY (badge_id) REFERENCES badges (id)
    ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 23. audit_logs: record of admin and operator actions
CREATE TABLE audit_logs (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  actor_id    BIGINT UNSIGNED NULL,
  action      VARCHAR(60)     NOT NULL,
  target_type VARCHAR(40)     NOT NULL,
  target_id   BIGINT UNSIGNED NOT NULL,
  details     JSON            NULL,
  created_at  DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY audit_logs_actor_id_created_at_idx (actor_id, created_at),
  KEY audit_logs_target_type_target_id_idx (target_type, target_id),
  CONSTRAINT audit_logs_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES users (id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ===========================================================================
-- Reference data (starting values; tune later)
-- ===========================================================================

INSERT INTO levels (level_no, name, xp_required) VALUES
  (1, 'Yatri', 0),
  (2, 'Khoji', 300),
  (3, 'Ghumante', 600),
  (4, 'Sanskriti Premi', 1000),
  (5, 'Dharohar Rakshak', 1500);

INSERT INTO badges (code, name, description, rule) VALUES
  ('valley_explorer', 'Valley Explorer', 'Visited all seven Kathmandu Valley monument zones', 'Visit all 7 Kathmandu Valley monument zones'),
  ('patan_circuit', 'Patan circuit', 'Completed the Patan heritage circuit', 'Visit 3 sites in Patan'),
  ('indra_jatra_2026', 'Indra Jatra 2026', 'Joined Indra Jatra 2026', 'Check in at Indra Jatra 2026 events'),
  ('respectful_traveler', 'Respectful traveler', 'Learned site etiquette', 'Complete the etiquette quiz');

-- Check: this should return 23
-- SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE';
