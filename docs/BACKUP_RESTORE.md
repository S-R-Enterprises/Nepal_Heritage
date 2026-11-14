# Backup and restore runbook

Targets for private beta: **RPO 24 h** (daily backup), **RTO 4 h** (restore into a
fresh MySQL instance). Revisit after the first real restore drill.

> Status: the procedure below has **not** been executed against a live database
> yet. No MySQL instance was available in the development environment. Run the
> drill in staging before Phase 8 and record the result at the bottom.

## What is backed up

| Data | Method | Retention |
| --- | --- | --- |
| MySQL (`nepal_heritage`) | Daily `mysqldump --single-transaction` + provider snapshot | 7 daily, 4 weekly |
| Uploaded photos (R2/S3) | Bucket versioning or provider replication | 30 days |
| Firebase Auth users | Managed by Firebase; export with `firebase auth:export` for audits | 30 days |
| Secrets / env | Password manager, not the database backup | n/a |
| Logs | Hosting provider retention (7–30 days) | 30 days |

Backups must be encrypted at rest and stored in a different region/account from
the database where the provider allows it.

## Create a backup (staging or production)

```bash
# Never put the password on the command line in production; use a defaults file.
mysqldump \
  --single-transaction \
  --routines \
  --triggers \
  --set-gtid-purged=OFF \
  --defaults-extra-file=/secure/mysql-backup.cnf \
  nepal_heritage | gzip > nepal_heritage_$(date +%Y%m%d_%H%M).sql.gz
```

Verify the dump is readable before uploading:

```bash
gzip -t nepal_heritage_*.sql.gz
zcat nepal_heritage_*.sql.gz | tail -n 5
```

## Restore drill

Run against a **separate** database, never over production.

1. Create a scratch database and least-privilege user:
   ```sql
   CREATE DATABASE nepal_heritage_restore;
   CREATE USER 'restore_check'@'%' IDENTIFIED BY '<random>';
   GRANT ALL ON nepal_heritage_restore.* TO 'restore_check'@'%';
   ```
2. Restore:
   ```bash
   zcat nepal_heritage_20260101_0200.sql.gz | mysql nepal_heritage_restore
   ```
3. Point a local API at the restored database and run:
   ```bash
   DATABASE_URL="mysql://restore_check:<random>@localhost:3306/nepal_heritage_restore" \
     npm run prisma:deploy --prefix server
   DATABASE_URL="mysql://restore_check:<random>@localhost:3306/nepal_heritage_restore" \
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
   JOIN bookings b ON b.id = t.booking_id
   WHERE b.status <> 'paid';
   ```
   All three queries after the counts must return zero rows.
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
| _pending_ | | | | | No local MySQL available |
