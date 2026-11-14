# Incident response runbook

Use this when production is degraded, a secret leaks, or user/payment data may
have been exposed. Keep it short enough to follow at 2 a.m.

## Severity

| Level | Examples | Response |
| --- | --- | --- |
| SEV-1 | Data breach, payment double-charge, API down for all users, leaked signing key | Acknowledge in 15 min, fix or mitigate in 2 h, notify users if data was exposed |
| SEV-2 | One gateway failing, scans failing, admin console unavailable | Acknowledge in 1 h, mitigate same day |
| SEV-3 | Slow endpoints, one screen broken, cosmetic auth issue | Next business day |

## First 15 minutes

1. Declare the incident in the team channel: severity, start time, one sentence on
   impact, incident lead.
2. Check health and logs:
   - `GET /api/v1/health`
   - hosting logs filtered by `level >= 40`
   - database CPU/connections and slow query log
   - gateway dashboard status page (eSewa / Khalti)
3. Stop the bleeding before diagnosing:
   - Bad deploy → roll back to the previous release.
   - Leaked secret → rotate it (below).
   - Runaway traffic → lower `RATE_LIMIT_PER_MIN` or block the source at the edge.
   - Payment bug → set `PAYMENTS_MODE=mock` only if you can also stop new real
     payments; otherwise disable checkout in the app release/remote config.
4. Write down the timeline in the incident channel as you go.

## Secret rotation

| Secret | Where to rotate | After rotating |
| --- | --- | --- |
| Firebase service account | Google Cloud Console → IAM → service accounts → keys | Redeploy API; delete the old key |
| `QR_HMAC_SECRET` | Generate 32+ random bytes (`openssl rand -hex 32`) | Redeploy. Already-issued signed tokens become invalid; reissue tickets from the admin console if needed. |
| eSewa / Khalti keys | Gateway merchant dashboard | Update environment, redeploy, run one sandbox/live payment |
| PostgreSQL application password | Database admin | Update `DATABASE_URL`, redeploy, revoke old user |
| Upload storage keys | R2/S3 console | Update environment, redeploy, verify uploads |

Never paste a secret into the incident channel or a commit. Share it through the
password manager.

## Suspected data breach

1. Preserve evidence: export relevant logs before they rotate; do not delete rows.
2. Identify the data classes: account identities, phone/email, booking history,
   payment references, location submissions.
3. Notify the product owner and, if user data is involved, prepare a plain-language
   notice. Nepal's privacy bill is not yet fully in force, but treat 72 hours as the
   working deadline for notification once exposure is confirmed.
4. Force sign-out where possible: revoke Firebase refresh tokens for affected users.
5. Rotate every credential the attacker could have reached.
6. After-action review within 5 days: root cause, detection gap, fix, owner, date.

## Payment incidents

1. Freeze admin refunds until the ledger is understood.
2. Export `payments` and `payment_events` for the affected window, plus gateway
   settlement reports.
3. Match by `gateway_txn_id`; do not trust the app's status field alone.
4. Refund duplicates and failed-but-charged payments from the gateway dashboard,
   then record the refund in the admin console.
5. Reconcile ticket stock: a refunded booking must not leave valid tickets.

## Rollback

- API: redeploy the previous image/release. Database migrations must be
  backward-compatible for one release (see `docs/RELEASE_CHECKLIST.md`).
- App: publish a new build; Play staged rollout can be halted. There is no remote
  kill switch yet, so keep server behaviour backward-compatible for at least two
  app versions.
- Data: restore from the last verified backup only as a last resort. Follow
  `docs/BACKUP_RESTORE.md`.

## Communication template

> **Nepal Heritage service update — [time NPT]**
> We are investigating [symptom] affecting [scope]. [Workaround if any].
> Next update by [time]. We will share what happened and what we changed once the
> service is stable.

## After the incident

- [ ] Service stable and monitored for 24 h
- [ ] Timeline and customer impact written down
- [ ] Root cause and contributing factors identified
- [ ] Fix shipped with a test that would have caught it
- [ ] Runbook updated if a step was missing
