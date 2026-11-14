# Backup and restore runbook

Targets for private beta: **RPO 24 h** (daily backup), **RTO 4 h** (restore into a
fresh PostgreSQL instance). Revisit after the first real restore drill.

> Status: the procedure below has **not** been executed against the production
> Render database yet. Run the drill in staging before Phase 8 and record the
> result at the bottom.

## What is backed up

| Data | Method | Retention |
| --- | --- | --- |
| PostgreSQL (`nepal_heritage`) | Daily `pg_dump --format=custom` + Render database snapshot | 7 daily, 4 weekly |
| Uploaded photos (R2/S3) | Bucket versioning or provider replication | 30 days |
| Firebase Auth users | Managed by Firebase; export with `firebase auth:export` for audits | 30 days |
| Secrets / env | Password manager, not the database backup | n/a |
| Logs | Hosting provider retention (7–30 days) | 30 days |

Backups must be encrypted at rest and stored in a different region/account from
the database where the provider allows it.

## Create a backup (staging or production)

```bash
# Keep the connection string and password out of shell history.
# PGPASSFILE points to a file with the host/port/database/user/password fields.
PGPASSFILE=/secure/pgpass pg_dump \
  --format=custom \
  --no-owner \
  --no-privileges \
  --file=nepal_heritage_$(date +%Y%m%d_%H%M).dump \
  "$DATABASE_URL"
```

Verify the dump is readable before uploading:

```bash
pg_restore --list nepal_heritage_*.dump >/dev/null
```

## Restore drill

Run against a **separate** database, never over production.

1. Create a scratch database and least-privilege user:
   ```sql
   CREATE DATABASE nepal_heritage_restore;
   CREATE USER restore_check WITH PASSWORD '<random>';
   GRANT ALL PRIVILEGES ON DATABASE nepal_heritage_restore TO restore_check;
   \c nepal_heritage_restore
   GRANT ALL ON SCHEMA public TO restore_check;
   ```
2. Restore:
   ```bash
   pg_restore \
     --no-owner \
     --no-privileges \
     --dbname="postgresql://restore_check:<random>@localhost:5432/nepal_heritage_restore" \
     nepal_heritage_20260101_0200.dump
   ```
3. Point a local API at the restored database and run:
   ```bash
   DATABASE_URL="postgresql://restore_check:<random>@localhost:5432/nepal_heritage_restore?schema=public" \
     npm run prisma:deploy --prefix server
   DATABASE_URL="postgresql://restore_check:<random>@localhost:5432/nepal_heritage_restore?schema=public" \
     npm run dev --prefix server
   ```
4. Verify row counts and money-critical invariants:
   ```sql
   SELECT COUNT(*) FROM users;
   SELECT COUNT(*) FROM bookings;
   SELECT COUNT(*) FROM payments WHERE status = 'success';
   SELECT COUNT(*) FROM tickets;
   SELECT COUNT(*) FROM audit_logs;
   -- No paid booking without a successful payment
   SELECT b.id FROM bookings b
   LEFT JOIN payments p ON p.booking_id = b.id AND p.status = 'success'
   WHERE b.status = 'paid' AND p.id IS NULL;
   -- No ticket without a paid booking
   SELECT t.id FROM tickets t
   JOIN booking_items bi ON bi.id = t.booking_item_id
   JOIN bookings b ON b.id = bi.booking_id
   WHERE b.status <> 'paid';
   ```
   Both invariant queries must return zero rows.
5. Spot-check five recent bookings and their tickets through the API, including one
   QR scan in mock/staging mode.
6. Time the drill from "start restore" to "API healthy". Record it.

## Actual production restore

1. Declare an incident (`docs/INCIDENT_RESPONSE.md`).
2. Put the API in maintenance mode (stop the service or block writes at the edge).
3. Restore the newest verified dump into a **new** database, then switch
   `DATABASE_URL` to it. Do not overwrite the damaged database until the new one
   is verified.
4. Run `npm run prisma:deploy`.
5. Start the API, check `/api/v1/health`, then verify the queries above.
6. Reconcile payments created after the backup timestamp with the gateway
   dashboard before reopening checkout.
7. Reopen traffic and keep watch for 24 h.

## Drill log

| Date | Backup used | Restore time | Row-count check | Invariant queries | Notes |
| --- | --- | --- | --- | --- | --- |
| _pending_ | | | | | No production PostgreSQL restore yet |
