-- One stable, human-readable identifier per traveller. Friend requests resolve
-- by this value instead of guessing between nickname and email.
ALTER TABLE "users" ADD COLUMN IF NOT EXISTS "username" VARCHAR(30);

-- Backfill existing rows with a deterministic, guaranteed-unique value.
-- The numeric id suffix makes collisions impossible; app-side generation keeps
-- shorter names for new accounts.
WITH base AS (
  SELECT
    "id",
    LEFT(
      COALESCE(
        NULLIF(
          LOWER(
            REGEXP_REPLACE(
              COALESCE(NULLIF("nickname", ''), SPLIT_PART("email", '@', 1), "name"),
              '[^a-z0-9_.]',
              '',
              'g'
            )
          ),
          ''
        ),
        'traveller'
      ),
      16
    ) AS stem
  FROM "users"
)
UPDATE "users" AS u
SET "username" = base.stem || '_' || RIGHT(u."id"::text, 12)
FROM base
WHERE base."id" = u."id" AND u."username" IS NULL;

ALTER TABLE "users" ALTER COLUMN "username" SET NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS "users_username_key" ON "users"("username");
