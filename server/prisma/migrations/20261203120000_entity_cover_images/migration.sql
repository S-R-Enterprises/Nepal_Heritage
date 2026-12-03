-- Add optional cover photos for festivals and trekking routes. Existing rows
-- stay valid; the API and app also have a curated fallback for rows without a
-- stored URL.
ALTER TABLE "routes" ADD COLUMN "cover_url" VARCHAR(500);
ALTER TABLE "events" ADD COLUMN "cover_url" VARCHAR(500);
