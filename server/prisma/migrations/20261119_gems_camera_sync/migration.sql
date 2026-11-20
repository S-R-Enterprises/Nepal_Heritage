-- PostgreSQL 14+. Camera/GPS/offline-sync additions for hidden gems.
-- Adapted to this repository's real column names (submitted_by, latitude,
-- longitude, gem_photos.gem_id) and its existing GemStatus enum.
-- Every statement is safe to re-run; no live database was touched here.

-- 1. Distance helpers (plain SQL, no PostGIS needed) ---------------------
CREATE OR REPLACE FUNCTION haversine_m(
  lat1 double precision, lng1 double precision,
  lat2 double precision, lng2 double precision)
RETURNS double precision
LANGUAGE sql IMMUTABLE PARALLEL SAFE AS $$
  SELECT 2 * 6371000 * asin(least(1.0, sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) *
    power(sin(radians(lng2 - lng1) / 2), 2)
  )))
$$;

CREATE OR REPLACE FUNCTION gems_within_radius(
  p_lat double precision,
  p_lng double precision,
  p_radius_m double precision DEFAULT 50,
  p_exclude_id bigint DEFAULT NULL)
RETURNS TABLE (gem_id bigint, distance_m double precision)
LANGUAGE sql STABLE AS $$
  SELECT x.id, x.d
  FROM (
    SELECT g.id, haversine_m(p_lat, p_lng, g.latitude, g.longitude) AS d
    FROM gems g
    WHERE g.status::text IN ('pending', 'approved')
      AND (p_exclude_id IS NULL OR g.id <> p_exclude_id)
      -- Cheap square filter first so the (latitude, longitude) index is used.
      AND g.latitude BETWEEN p_lat - p_radius_m / 111320.0
                         AND p_lat + p_radius_m / 111320.0
      AND g.longitude BETWEEN p_lng - p_radius_m / (111320.0 * cos(radians(p_lat)))
                          AND p_lng + p_radius_m / (111320.0 * cos(radians(p_lat)))
  ) x
  WHERE x.d <= p_radius_m
  ORDER BY x.d
$$;

-- 2. Additive columns on gems -------------------------------------------
DO $$
DECLARE
  c record;
BEGIN
  FOR c IN SELECT * FROM (VALUES
    ('client_uuid',        'UUID'),
    ('original_latitude',  'NUMERIC(9,6)'),
    ('original_longitude', 'NUMERIC(9,6)'),
    ('accuracy_m',         'DOUBLE PRECISION'),
    ('captured_at',        'TIMESTAMP(3)'),
    ('received_at',        'TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP'),
    ('is_mocked',          'BOOLEAN NOT NULL DEFAULT FALSE'),
    ('is_sacred',          'BOOLEAN NOT NULL DEFAULT FALSE'),
    ('source',             'VARCHAR(20) NOT NULL DEFAULT ''manual'''),
    ('flags',              'TEXT[] NOT NULL DEFAULT ''{}'''),
    ('duplicate_of',       'BIGINT'),
    ('municipality',       'VARCHAR(120)'),
    ('address_text',       'VARCHAR(300)'),
    ('published_at',       'TIMESTAMP(3)')
  ) AS t(cname, ctype)
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'gems' AND column_name = c.cname
    ) THEN
      EXECUTE format('ALTER TABLE gems ADD COLUMN %I %s', c.cname, c.ctype);
    END IF;
  END LOOP;
END $$;

-- Additive columns on gem_photos. storage_key stays nullable because old
-- rows only have a public url.
DO $$
DECLARE
  c record;
BEGIN
  FOR c IN SELECT * FROM (VALUES
    ('storage_key',   'VARCHAR(500)'),
    ('processed_key', 'VARCHAR(500)'),
    ('status',        'VARCHAR(20) NOT NULL DEFAULT ''incoming'''),
    ('width',         'INTEGER'),
    ('height',        'INTEGER'),
    ('bytes',         'INTEGER'),
    ('sha256',        'CHAR(64)')
  ) AS t(cname, ctype)
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'gem_photos' AND column_name = c.cname
    ) THEN
      EXECUTE format('ALTER TABLE gem_photos ADD COLUMN %I %s', c.cname, c.ctype);
    END IF;
  END LOOP;
END $$;

-- 3. Constraints. NOT VALID keeps old rows (odd coordinates, old sources)
--    from blocking the migration; new writes are still checked.
DO $$
DECLARE
  c record;
BEGIN
  FOR c IN SELECT * FROM (VALUES
    ('gems_lat_range',
      'CHECK (latitude BETWEEN 26.3 AND 30.5) NOT VALID'),
    ('gems_lng_range',
      'CHECK (longitude BETWEEN 80.0 AND 88.3) NOT VALID'),
    ('gems_orig_lat_range',
      'CHECK (original_latitude IS NULL OR original_latitude BETWEEN 26.3 AND 30.5) NOT VALID'),
    ('gems_orig_lng_range',
      'CHECK (original_longitude IS NULL OR original_longitude BETWEEN 80.0 AND 88.3) NOT VALID'),
    ('gems_accuracy_range',
      'CHECK (accuracy_m IS NULL OR (accuracy_m > 0 AND accuracy_m <= 100)) NOT VALID'),
    ('gems_source_valid',
      'CHECK (source IN (''manual'', ''camera'', ''camera_adjusted'')) NOT VALID'),
    ('gems_camera_needs_uuid',
      'CHECK (source = ''manual'' OR client_uuid IS NOT NULL) NOT VALID'),
    ('gem_photos_status_valid',
      'CHECK (status IN (''incoming'', ''ready'', ''rejected'')) NOT VALID')
  ) AS t(cname, cdef)
  LOOP
    IF c.cname = 'gem_photos_status_valid' THEN
      IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = c.cname AND conrelid = 'gem_photos'::regclass
      ) THEN
        EXECUTE format('ALTER TABLE gem_photos ADD CONSTRAINT %I %s', c.cname, c.cdef);
      END IF;
    ELSIF NOT EXISTS (
      SELECT 1 FROM pg_constraint
      WHERE conname = c.cname AND conrelid = 'gems'::regclass
    ) THEN
      EXECUTE format('ALTER TABLE gems ADD CONSTRAINT %I %s', c.cname, c.cdef);
    END IF;
  END LOOP;
END $$;

-- PostgreSQL allows multiple NULLs in a unique index, so legacy gems
-- (client_uuid IS NULL) are unaffected.
CREATE UNIQUE INDEX IF NOT EXISTS gems_submitted_by_client_uuid_uq
  ON gems (submitted_by, client_uuid);
CREATE INDEX IF NOT EXISTS gems_flags_gin ON gems USING GIN (flags);
CREATE INDEX IF NOT EXISTS gems_lat_lng_idx ON gems (latitude, longitude);
CREATE INDEX IF NOT EXISTS gems_status_received_idx ON gems (status, received_at);
CREATE INDEX IF NOT EXISTS gem_photos_status_idx ON gem_photos (status);

-- 4. Status audit trail --------------------------------------------------
CREATE TABLE IF NOT EXISTS gem_status_events (
  id            BIGSERIAL PRIMARY KEY,
  gem_id        BIGINT NOT NULL REFERENCES gems(id) ON DELETE CASCADE,
  from_status   "GemStatus",
  to_status     "GemStatus" NOT NULL,
  actor_user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
  reason        VARCHAR(500),
  created_at    TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS gem_status_events_gem_idx
  ON gem_status_events (gem_id, created_at);
