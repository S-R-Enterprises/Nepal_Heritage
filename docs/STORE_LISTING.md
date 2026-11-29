# Play Store listing draft — Nepal Heritage

Draft for the private-beta listing. Replace placeholders before publishing; keep
the data-safety answers in sync with `docs/legal/PRIVACY.md`.

## App identity

| Field | Value |
| --- | --- |
| App name | Nepal Heritage |
| Package | `com.example.nepal_heritage` (change to the final id before first upload) |
| Category | Travel & Local |
| Contact email | **[support@example.com]** |
| Privacy policy URL | **[https://example.com/privacy]** |
| Default language | English (Nepali translation included) |

## Short description (80 chars max)

> Discover Nepal's heritage, book tickets, and collect your travel passport.

## Full description

> Nepal Heritage helps you explore the temples, palaces, museums and trails that
> tell Nepal's story — and support the communities that keep them alive.
>
> • Discover heritage sites, festivals, treks and locally-owned hotels
> • Buy entry tickets at the correct Nepali, SAARC or foreign price, with secure
>   eSewa or Khalti checkout
> • Get a QR ticket on your phone; no printing needed
> • Scan in at partner sites and collect XP, levels and badges
> • Share hidden gems you find and see them on the community map
> • Switch between English and Nepali at any time
>
> Tickets are issued only after the payment gateway confirms your payment. Site
> operators manage their own listings. Some hotels are labelled as sponsored;
> sponsorship never changes the price you pay.
>
> Built for travellers and for Nepal's heritage community.

## Graphics checklist

- [ ] App icon 512×512 PNG, no alpha, no rounded corners baked in
- [ ] Feature graphic 1024×500
- [ ] At least 4 phone screenshots (home, site detail, ticket QR, passport)
- [ ] 7-inch and 10-inch tablet screenshots if tablets are supported
- [ ] Screenshots use real seeded content, not placeholder text
- [ ] Nepali screenshots included where space allows

## Data safety form (draft answers)

| Question | Answer |
| --- | --- |
| Does the app collect or share user data? | Yes |
| Data types collected | Name, email, phone (optional), country, approximate and precise location (optional), photos, app interactions, device or other IDs |
| Data shared with third parties | Name/ticket status with site operators; booking reference and amount with payment gateways; crash/log data with infrastructure providers |
| Is data encrypted in transit? | Yes (HTTPS) |
| Can users request deletion? | Yes, in-app and by email |
| Is data used for advertising? | No |
| Is data used for personalisation? | Language, country-based pricing and nearby suggestions only |
| Is data sale disclosed? | No |

## Content rating

- Violence: no
- Sexual content: no
- Profanity: no
- Controlled substances: no
- User-generated content: yes (gem submissions, photos) — moderation and reporting
  are required
- Location sharing: optional
- Purchases: yes (digital tickets for real-world entry)

## Release tracks

1. Internal testing — team devices only, mock or sandbox payments.
2. Closed testing (private beta) — seeded operators, real sandbox payments, crash
   reporting enabled.
3. Production — after `docs/SECURITY.md` sign-off, real gateway credentials, and
   one successful live refund rehearsal.

## Store review notes

Provide the reviewer with:

- a test traveller account and a test operator account;
- a short note that tickets are for real-world heritage entry and payments are
  verified server-side;
- instructions to use the seeded site if live data is not available in their
  region.
