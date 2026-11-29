# Privacy Policy — Nepal Heritage (draft)

**Draft for review by a Nepali lawyer before launch. Last updated: [date].**

This policy explains what **[company legal name]** ("we") collects, why, and the
choices you have. It covers the Nepal Heritage app, the admin console and the API.

## 1. Data we collect

| Data | Why | Source |
| --- | --- | --- |
| Firebase user id, email address, display name | Sign-in and account recovery | You / Firebase Authentication |
| Country and preferred language | Ticket category, language, leaderboard scope | You |
| Phone number (optional) | Booking support and operator contact | You |
| Bookings, tickets, payment references | Issue tickets, support, refunds, fraud checks | Your use of the Service |
| XP, levels, badges, leaderboard position | Passport and progress features | Your use of the Service |
| Gem submissions, photos, reviews, reports | Community content and moderation | You |
| Approximate or precise location (optional) | Suggest nearby sites and verify gem submissions | Your device, only when you allow it |
| Device push token | Ticket reminders and event notices | Your device |
| Log data: IP address, user agent, request path, error codes | Security, rate limiting, debugging | Automatically |
| Audit log of operator/admin actions | Accountability and fraud investigation | Staff actions |

We do **not** store card numbers, wallet PINs or gateway passwords. Payment
credentials are entered on the gateway's own page.

## 2. How we use data

- Provide the Service: authenticate you, price tickets correctly, hold stock,
  verify payments, issue and scan tickets.
- Keep the platform safe: rate limiting, fraud detection, abuse investigations,
  audit trails.
- Support you: answer questions about bookings and refunds.
- Improve the Service: aggregate usage and error reporting, not advertising
  profiles.
- Comply with law and enforce our terms.

We do not sell personal data. We do not use your data for third-party advertising.

## 3. Who we share it with

- **Site operators**: the name on a booking, ticket category and ticket status
  for tickets valid at their site, plus scan events. They need this to admit and
  support you.
- **Payment gateways** (eSewa, Khalti): booking reference and amount, so the
  payment can be completed and verified.
- **Infrastructure providers**: hosting, PostgreSQL, object storage, crash reporting
  and email/push delivery, under contract and only as needed.
- **Authorities**: when required by law or to investigate fraud or a threat to
  safety.

We choose providers that protect data and, where relevant, store it outside Nepal.
By using the Service you consent to that transfer; we apply the same protections
described here.

## 4. Location data

Location is requested on first-launch onboarding, from the camera help card, or
when you choose a nearby-sites feature. You can deny or revoke the permission in
system settings; the rest of the app still works. The camera reads the device
fix but never asks for permission itself.

The exact pin is stored for moderation. When an editor marks a gem sacred or
private, public responses round its coordinates to roughly a 100 m grid. The
exact pin remains visible only to you and the editor.

## 5. Photos and retention

Camera photos are uploaded to a private `gems/incoming/` prefix. Editors see
them through short-lived signed links; those originals never become public
URLs. A processing job strips EXIF/GPS metadata, auto-orients the image and
publishes only the cleaned copy under `gems/processed/`. The private original is
then moved to an archive prefix and deleted after 30 days.

- Account and booking records: while your account exists, then up to 6 years for
  tax, accounting and dispute purposes.
- Payment references: as required for reconciliation and tax.
- Logs: 7–30 days, unless retained for an investigation. Request logs contain a
  pathname and gem id, never coordinates or private storage keys.
- Audit logs: 2 years.
- Deleted account content: removed from live systems promptly; backups expire on
  their normal cycle (up to 30 days).

## 6. Your choices and rights

In the app you can:

- view and edit your name, country, language and phone number;
- export your data (`GET /me/export`);
- withdraw a gem while it is still awaiting review (`DELETE /gems/:id`); after
  an editor decides, the record is kept for the audit trail and you can ask us
  to remove it instead;
- delete your account (`DELETE /me`). This deletes your gem submissions, their
  photo rows and their private/processed/archived storage objects, plus your
  profile, tokens and personal identifiers from bookings. Financial records are
  retained as required by law.

You may also email us to access, correct, export or delete your data, or to object
to a use. We respond within 30 days. You can complain to the relevant Nepali
authority once data protection rules are in force.

## 7. Security

We use HTTPS, hashed/signed QR tickets, role-based access, audit logs, rate limits
and secret management. No system is perfect; if a breach affects your data we will
notify you and the authorities as required.

## 8. Children

The Service is for people aged 16 and over. If you believe a child created an
account, contact us and we will remove it.

## 9. Changes

We will notify material changes in the app before they take effect and update the
date above.

## 10. Contact

Privacy contact: **[privacy@example.com]**
**[company legal name]**, **[address]**, Nepal
