-- PostgreSQL 14+. Private archive lifecycle for incoming gem originals.
-- Safe to re-run; no live database was touched here.

DO $$
DECLARE
  c record;
BEGIN
  FOR c IN SELECT * FROM (VALUES
    ('archived_key', 'VARCHAR(500)'),
    ('archived_at',  'TIMESTAMP(3)')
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

CREATE INDEX IF NOT EXISTS gem_photos_archived_at_idx ON gem_photos (archived_at);

-- Legacy incoming rows stay untouched; the processing job archives new ones
-- after it has published a cleaned copy.
