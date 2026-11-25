-- PostgreSQL 14+. Friends, friend requests and direct messages.
-- Every statement is guarded so the file can be re-run against an existing
-- database. No live database was touched while adding this migration.

DO $$
BEGIN
  CREATE TYPE "FriendRequestStatus" AS ENUM ('pending', 'accepted', 'declined');
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE TYPE "MessageKind" AS ENUM ('text', 'share');
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

-- eSewa flow used for each initiation (kept separate from the gateway status).
ALTER TABLE payments ADD COLUMN IF NOT EXISTS flow VARCHAR(10) NOT NULL DEFAULT 'epay';
ALTER TABLE payments ADD COLUMN IF NOT EXISTS esewa_booking_id VARCHAR(100);
ALTER TABLE payments ADD COLUMN IF NOT EXISTS esewa_correlation_id VARCHAR(100);
CREATE INDEX IF NOT EXISTS payments_esewa_correlation_idx
  ON payments (esewa_correlation_id);
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'payments_flow_valid'
  ) THEN
    ALTER TABLE payments ADD CONSTRAINT payments_flow_valid
      CHECK (flow IN ('intent', 'epay')) NOT VALID;
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS friendships (
  id         BIGSERIAL PRIMARY KEY,
  user_a_id  BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  user_b_id  BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE UNIQUE INDEX IF NOT EXISTS friendship_pair_uq
  ON friendships (user_a_id, user_b_id);
CREATE INDEX IF NOT EXISTS friendships_user_b_idx ON friendships (user_b_id);
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'friendships_ordered_pair'
  ) THEN
    ALTER TABLE friendships ADD CONSTRAINT friendships_ordered_pair
      CHECK (user_a_id < user_b_id) NOT VALID;
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS friend_requests (
  id           BIGSERIAL PRIMARY KEY,
  requester_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  recipient_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  user_low_id  BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  user_high_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status       "FriendRequestStatus" NOT NULL DEFAULT 'pending',
  created_at   TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at   TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
-- One row per pair regardless of request direction. Accepting the reverse
-- request reuses this row instead of creating a duplicate.
CREATE UNIQUE INDEX IF NOT EXISTS friend_request_pair_uq
  ON friend_requests (user_low_id, user_high_id);
CREATE INDEX IF NOT EXISTS friend_requests_recipient_status_idx
  ON friend_requests (recipient_id, status);
CREATE INDEX IF NOT EXISTS friend_requests_requester_status_idx
  ON friend_requests (requester_id, status);
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'friend_requests_ordered_pair'
  ) THEN
    ALTER TABLE friend_requests ADD CONSTRAINT friend_requests_ordered_pair
      CHECK (user_low_id < user_high_id
             AND requester_id IN (user_low_id, user_high_id)
             AND recipient_id IN (user_low_id, user_high_id)
             AND requester_id <> recipient_id) NOT VALID;
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS conversations (
  id          BIGSERIAL PRIMARY KEY,
  user_low_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  user_high_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at  TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE UNIQUE INDEX IF NOT EXISTS conversation_pair_uq
  ON conversations (user_low_id, user_high_id);
CREATE INDEX IF NOT EXISTS conversations_user_high_idx ON conversations (user_high_id);
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'conversations_ordered_pair'
  ) THEN
    ALTER TABLE conversations ADD CONSTRAINT conversations_ordered_pair
      CHECK (user_low_id < user_high_id) NOT VALID;
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS conversation_participants (
  conversation_id BIGINT NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  user_id         BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  unread_count    INTEGER NOT NULL DEFAULT 0,
  last_read_at    TIMESTAMP(3),
  created_at      TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (conversation_id, user_id)
);
CREATE INDEX IF NOT EXISTS conversation_participants_user_idx
  ON conversation_participants (user_id);

CREATE TABLE IF NOT EXISTS conversation_messages (
  id              BIGSERIAL PRIMARY KEY,
  conversation_id BIGINT NOT NULL REFERENCES conversations(id) ON DELETE CASCADE,
  sender_id       BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  body            TEXT NOT NULL,
  kind            "MessageKind" NOT NULL DEFAULT 'text',
  payload         JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at      TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS conversation_messages_conversation_created_idx
  ON conversation_messages (conversation_id, created_at);
CREATE INDEX IF NOT EXISTS conversation_messages_sender_idx
  ON conversation_messages (sender_id);
