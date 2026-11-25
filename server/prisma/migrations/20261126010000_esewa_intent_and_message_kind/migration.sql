-- Follow-up to 20261125120000_friends_chat:
--  * store the identifiers eSewa Intent needs for status/cancel/webhook lookup
--  * give conversation message kinds a real enum instead of a varchar
-- Safe to apply whether or not the earlier migration already exists.

ALTER TABLE payments ADD COLUMN IF NOT EXISTS esewa_booking_id VARCHAR(100);
ALTER TABLE payments ADD COLUMN IF NOT EXISTS esewa_correlation_id VARCHAR(100);
CREATE INDEX IF NOT EXISTS payments_esewa_correlation_idx
  ON payments (esewa_correlation_id);

DO $$
BEGIN
  CREATE TYPE "MessageKind" AS ENUM ('text', 'share');
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$
DECLARE
  column_type text;
BEGIN
  SELECT data_type
    INTO column_type
    FROM information_schema.columns
   WHERE table_name = 'conversation_messages'
     AND column_name = 'kind';

  IF column_type = 'character varying' THEN
    ALTER TABLE conversation_messages
      ALTER COLUMN kind DROP DEFAULT,
      ALTER COLUMN kind TYPE "MessageKind" USING kind::text::"MessageKind",
      ALTER COLUMN kind SET DEFAULT 'text';
  END IF;
END $$;
