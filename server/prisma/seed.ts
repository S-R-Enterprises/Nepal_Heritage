/**
 * Nepal Heritage: development seed (Prisma 6, PostgreSQL)
 *
 * Put this file at apps/api/prisma/seed.ts and add to apps/api/package.json:
 *   "prisma": { "seed": "tsx prisma/seed.ts" }
 * Install the runner once:  npm i -D tsx @types/node
 * Run it:                   npx prisma db seed      (also runs after: npx prisma migrate reset)
 *
 * DEVELOPMENT AND STAGING ONLY. It deletes every row in all 23 tables first and refuses to run
 * when NODE_ENV is "production". Never point it at real user data.
 *
 * What it creates
 * - Levels and badges (reference data, same values as schema.sql)
 * - 7 Kathmandu Valley heritage sites with curated photos, ticket types and sample hotels
 * - 6 trekking routes with curated cover photos
 * - Indra Jatra 2026 and Dashain 2026 with day-by-day schedules and cover photos
 * - 10 test users (admin, 2 operators, travelers, contributors, leaderboard users)
 * - 5 hidden gems in different review states
 * - Demo activity: paid bookings, scanned tickets, visits, XP, badges, plus a few tickets still valid
 *   so you can test the gate scanner
 *
 * Things you must know
 * - Ticket PRICES are SAMPLE numbers. Replace them with each site's verified fees before launch.
 * - Festival dates come from public calendars and news reports (checked November 2026). Calendars
 *   disagree on small details, so events are seeded with verified_by empty. A local editor should
 *   confirm them before you publish.
 * - Hotel names and gems are made-up samples (marked "[Sample]"). Site, festival and
 *   trek photos come from the curated Wikimedia Commons catalog in
 *   src/common/data/heritage-images.ts. See docs/image-credits.md.
 * - Test users have fake Firebase UIDs. To sign in as one, create a Firebase user with the same email
 *   and pass its real UID when seeding, for example:
 *     SEED_FIREBASE_UIDS='{"admin@example.com":"realFirebaseUid1","traveler.np@example.com":"realFirebaseUid2"}'
 *
 * Optional environment flags
 *   SEED_DEMO_ACTIVITY=false       skip bookings, visits, XP and badges (leaves a clean content-only database)
 *   SEED_EVENTS_FROM_TODAY=true    shift both festivals so they start soon (Indra Jatra in 3 days, Dashain in
 *                                  10), which makes the Home "upcoming festival" card show up. Sample dates only.
 *   SEED_FIREBASE_UIDS=...         JSON map of email to real Firebase UID (see above)
 */

import { createHash } from 'node:crypto';
import { PrismaClient } from '@prisma/client';
import {
  heritageImageForEvent,
  heritageImageForSite,
  heritageImageForTrek,
} from '../src/common/data/heritage-images';

const prisma = new PrismaClient();

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

const DEMO_ACTIVITY = process.env.SEED_DEMO_ACTIVITY !== 'false';
const EVENTS_FROM_TODAY = process.env.SEED_EVENTS_FROM_TODAY === 'true';
// Sites now use the curated Convex photos above. This flag only adds the old
// example.com placeholders as extra photos for content without a curated image.
const SAMPLE_PHOTOS = process.env.SEED_SAMPLE_PHOTOS === 'true';
const UID_OVERRIDES: Record<string, string> = process.env.SEED_FIREBASE_UIDS
  ? JSON.parse(process.env.SEED_FIREBASE_UIDS)
  : {};

type Category = 'nepali' | 'saarc' | 'foreign';

const SAARC = ['AF', 'BD', 'BT', 'IN', 'LK', 'MV', 'PK'];
function categoryFor(countryCode: string): Category {
  if (countryCode === 'NP') return 'nepali';
  return SAARC.includes(countryCode) ? 'saarc' : 'foreign';
}

// SAMPLE prices in NPR. Replace with verified fees per site.
const SAMPLE_PRICE: Record<Category, number> = { nepali: 100, saarc: 300, foreign: 1000 };

const XP = { site_visit: 100, event_checkin: 80, trek_complete: 300, gem_approved: 150 } as const;

const LEVELS = [
  { levelNo: 1, name: 'Yatri', xpRequired: 0 },
  { levelNo: 2, name: 'Khoji', xpRequired: 300 },
  { levelNo: 3, name: 'Ghumante', xpRequired: 600 },
  { levelNo: 4, name: 'Sanskriti Premi', xpRequired: 1000 },
  { levelNo: 5, name: 'Dharohar Rakshak', xpRequired: 1500 },
];

function levelFor(totalXp: number): number {
  return [...LEVELS].reverse().find((l) => totalXp >= l.xpRequired)!.levelNo;
}

// ---------------------------------------------------------------------------
// Date helpers (everything is UTC)
// ---------------------------------------------------------------------------

const DAY_MS = 86_400_000;
const addDays = (d: Date, n: number) => new Date(d.getTime() + n * DAY_MS);
const addMinutes = (d: Date, n: number) => new Date(d.getTime() + n * 60_000);
const dateOnly = (d: Date) =>
  new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
const parseDay = (s: string) => new Date(`${s}T00:00:00.000Z`);
const timeOfDay = (hhmm: string) => new Date(`1970-01-01T${hhmm}:00.000Z`);
const daysAgo = (n: number, hour = 10) => {
  const d = addDays(dateOnly(new Date()), -n);
  d.setUTCHours(hour, 0, 0, 0);
  return d;
};
const today = dateOnly(new Date());

// ---------------------------------------------------------------------------
// Content: sites
// ---------------------------------------------------------------------------

interface SiteSeed {
  key: string;
  name: string;
  nameNe: string;
  description: string;
  latitude: number;
  longitude: number;
  address: string;
  heritageType: string;
  hotels: {
    name: string;
    hotelType: 'star' | 'tourist_standard' | 'resort' | 'heritage_boutique' | 'lodge' | 'homestay';
    starGrade?: number;
    locallyOwned?: boolean;
    sponsored?: boolean;
    licenseVerified?: boolean;
  }[];
}

// All seven are part of the Kathmandu Valley World Heritage property. Coordinates are approximate.
const SITES: SiteSeed[] = [
  {
    key: 'patan',
    name: 'Patan Durbar Square',
    nameNe: 'पाटन दरबार क्षेत्र',
    description:
      'The old royal palace square of Lalitpur, with Newar temples, carved courtyards and the Patan Museum. Known for its fine metal and wood craft.',
    latitude: 27.6727,
    longitude: 85.325,
    address: 'Patan, Lalitpur',
    heritageType: 'durbar_square',
    hotels: [
      {
        name: '[Sample] Patan Heritage Boutique',
        hotelType: 'heritage_boutique',
        locallyOwned: true,
        sponsored: true,
        licenseVerified: true,
      },
      { name: '[Sample] Durbar Lodge', hotelType: 'lodge', locallyOwned: true },
    ],
  },
  {
    key: 'kathmandu',
    name: 'Kathmandu Durbar Square (Hanuman Dhoka)',
    nameNe: 'काठमाडौं दरबार क्षेत्र (हनुमानढोका)',
    description:
      'The old royal palace and temple square at the heart of Kathmandu. It is also home to the Kumari Ghar and the main stage for Indra Jatra.',
    latitude: 27.7048,
    longitude: 85.307,
    address: 'Basantapur, Kathmandu',
    heritageType: 'durbar_square',
    hotels: [
      {
        name: '[Sample] Valley View Hotel',
        hotelType: 'star',
        starGrade: 5,
        licenseVerified: true,
      },
      { name: '[Sample] Basantapur Guest Inn', hotelType: 'tourist_standard', locallyOwned: true },
    ],
  },
  {
    key: 'bhaktapur',
    name: 'Bhaktapur Durbar Square',
    nameNe: 'भक्तपुर दरबार क्षेत्र',
    description:
      'The medieval royal square of Bhaktapur, set among traditional brick lanes, palace courtyards and temples. A good place to see everyday Newar life.',
    latitude: 27.6721,
    longitude: 85.428,
    address: 'Bhaktapur',
    heritageType: 'durbar_square',
    hotels: [
      {
        name: '[Sample] Newar Homestay Bhaktapur',
        hotelType: 'homestay',
        locallyOwned: true,
        licenseVerified: true,
      },
    ],
  },
  {
    key: 'swayambhunath',
    name: 'Swayambhunath Stupa',
    nameNe: 'स्वयम्भूनाथ',
    description:
      'A hilltop stupa west of Kathmandu with a whitewashed dome and painted eyes on its spire. Sacred to Buddhists and Hindus, with wide views of the valley.',
    latitude: 27.7149,
    longitude: 85.2904,
    address: 'Swayambhu, Kathmandu',
    heritageType: 'stupa',
    hotels: [
      { name: '[Sample] Stupa Guest House', hotelType: 'tourist_standard', locallyOwned: true },
    ],
  },
  {
    key: 'boudhanath',
    name: 'Boudhanath Stupa',
    nameNe: 'बौद्धनाथ',
    description:
      'A very large stupa and the centre of Tibetan Buddhist life in Kathmandu. Walk the circular path clockwise with local pilgrims.',
    latitude: 27.7215,
    longitude: 85.362,
    address: 'Boudha, Kathmandu',
    heritageType: 'stupa',
    hotels: [],
  },
  {
    key: 'pashupatinath',
    name: 'Pashupatinath Temple',
    nameNe: 'पशुपतिनाथ',
    description:
      'A major Hindu temple complex dedicated to Shiva on the Bagmati river, with riverside ghats. Only Hindus may enter the main temple, but visitors can walk the surrounding grounds.',
    latitude: 27.7109,
    longitude: 85.3487,
    address: 'Pashupati, Kathmandu',
    heritageType: 'temple',
    hotels: [{ name: '[Sample] Pashupati Resort', hotelType: 'resort', licenseVerified: true }],
  },
  {
    key: 'changu',
    name: 'Changu Narayan Temple',
    nameNe: 'चाँगुनारायण',
    description:
      'A hilltop Vishnu temple near Bhaktapur, among the oldest in the valley, known for its stone and metal sculpture.',
    latitude: 27.716,
    longitude: 85.4277,
    address: 'Changunarayan, Bhaktapur',
    heritageType: 'temple',
    hotels: [],
  },
];

// ---------------------------------------------------------------------------
// Content: trekking routes (typical durations; sample descriptions)
// ---------------------------------------------------------------------------

const ROUTES = [
  {
    name: 'Shivapuri Day Hike',
    region: 'Kathmandu Valley',
    difficulty: 'easy',
    durationDays: 1,
    nearestSiteKey: null as string | null,
    description:
      'A forest day hike on the northern rim of the valley, with views over Kathmandu on clear days.',
  },
  {
    name: 'Nagarkot to Changu Narayan Hike',
    region: 'Kathmandu Valley',
    difficulty: 'easy',
    durationDays: 1,
    nearestSiteKey: 'changu',
    description:
      'A half-day downhill walk from the Nagarkot ridge through villages to the Changu Narayan temple.',
  },
  {
    name: 'Ghorepani Poon Hill Trek',
    region: 'Annapurna',
    difficulty: 'moderate',
    durationDays: 5,
    nearestSiteKey: null,
    description:
      'A short Annapurna trek through rhododendron forest, finishing with a sunrise viewpoint over the Himalaya.',
  },
  {
    name: 'Langtang Valley Trek',
    region: 'Langtang',
    difficulty: 'moderate',
    durationDays: 8,
    nearestSiteKey: null,
    description: 'A valley trek north of Kathmandu through Tamang villages and high pastures.',
  },
  {
    name: 'Annapurna Base Camp Trek',
    region: 'Annapurna',
    difficulty: 'moderate',
    durationDays: 10,
    nearestSiteKey: null,
    description:
      'A trek into the Annapurna sanctuary with steady altitude gain and mountain views on all sides.',
  },
  {
    name: 'Everest Base Camp Trek',
    region: 'Everest (Khumbu)',
    difficulty: 'hard',
    durationDays: 14,
    nearestSiteKey: null,
    description:
      'A long high-altitude trek through Sherpa villages to the foot of Everest. Needs good fitness and time to acclimatize.',
  },
] as const;

// ---------------------------------------------------------------------------
// Content: festivals (2026 dates from public calendars and news reports)
//
// day_number counts calendar days from the start of the festival period in the app, so it can skip
// numbers. verified_by stays empty on purpose: a local editor should confirm before publishing.
// ---------------------------------------------------------------------------

interface DaySeed {
  dayNumber: number;
  date: string;
  title: string;
  place: string;
  lat?: number;
  lng?: number;
  time?: string;
  notes: string;
}

interface EventSeed {
  name: string;
  nameNe: string;
  description: string;
  startDate: string;
  endDate: string;
  nepaliDateText: string;
  city: string;
  devStartInDays: number;
  days: DaySeed[];
}

const BASANTAPUR = { lat: 27.7048, lng: 85.307 };

const EVENTS: EventSeed[] = [
  {
    name: 'Indra Jatra 2026',
    nameNe: 'इन्द्रजात्रा २०२६',
    description:
      "Kathmandu's great street festival (Yenya Punhi). The Yosin pole with Indra's banner is raised at Basantapur, the living goddess Kumari, Ganesh and Bhairav are pulled in chariots through the old city, and masked Lakhey dances are performed in the evenings.",
    startDate: '2026-09-23',
    endDate: '2026-09-29',
    nepaliDateText: 'Ashwin 7 to 13, 2083 BS',
    city: 'Kathmandu',
    devStartInDays: 3,
    days: [
      {
        dayNumber: 1,
        date: '2026-09-23',
        title: 'Yosin Thanegu: pole raising',
        place: 'Hanuman Dhoka, Basantapur',
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The festival opens when the ceremonial Yosin pole with Indra's banner is raised in front of Hanuman Dhoka. Expect crowds around Basantapur.",
      },
      {
        dayNumber: 3,
        date: '2026-09-25',
        title: 'Kwaneya: first chariot procession',
        place: 'Basantapur, Maru, Jaisidewal, Lagan',
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          'The chariots of Kumari, Ganesh and Bhairav are pulled through the lower (downtown) part of the old city. Expect large crowds and closed streets along the route.',
      },
      {
        dayNumber: 4,
        date: '2026-09-26',
        title: 'Thaneya: second chariot procession',
        place: 'Basantapur, Asan, Kel Tol, Indra Chowk',
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          'The uptown route runs through Asan and Indra Chowk and returns to Basantapur. Expect large crowds and closed streets along the route.',
      },
      {
        dayNumber: 7,
        date: '2026-09-29',
        title: 'Nanichaya: final chariot procession',
        place: 'Basantapur, Kilagal, Bhedasing, Indra Chowk',
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          'The midtown route, with the chariots pulled by women. After the chariots return to Basantapur the Yosin pole is lowered to close the festival. Some calendars list the lowering on Sept 30; news reports put it on Sept 29.',
      },
    ],
  },
  {
    name: 'Dashain 2026',
    nameNe: 'दशैं २०२६',
    description:
      "Nepal's biggest festival, honouring the goddess Durga. Families gather for tika and jamara on Vijaya Dashami, and the main public rituals take place around the Durbar temples in Kathmandu. Small differences exist between published calendars, so confirm the exact days locally.",
    startDate: '2026-10-11',
    endDate: '2026-10-25',
    nepaliDateText: 'Ashwin 25 to Kartik 8, 2083 BS',
    city: 'Kathmandu',
    devStartInDays: 10,
    days: [
      {
        dayNumber: 1,
        date: '2026-10-11',
        title: 'Ghatasthapana',
        place: 'Homes and Durga temples across the valley',
        notes:
          'The festival begins. Jamara (barley seeds) is sown in a sacred vessel at home and tended through the festival.',
      },
      {
        dayNumber: 7,
        date: '2026-10-17',
        title: 'Fulpati',
        place: 'Hanuman Dhoka, Kathmandu Durbar Square',
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          'A procession of sacred flowers and plants arrives at Hanuman Dhoka. The public holiday period starts on this day. Expect crowds and traffic changes near the Durbar Square.',
      },
      {
        dayNumber: 8,
        date: '2026-10-18',
        title: 'Maha Ashtami',
        place: 'Hanuman Dhoka and Durga temples',
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          'Special worship of Goddess Durga. Traditional rituals at the Durbar temples include animal sacrifice, and many families now use symbolic offerings instead. Visitors should be respectful and ask before photographing.',
      },
      {
        dayNumber: 10,
        date: '2026-10-20',
        title: 'Maha Navami',
        place: 'Durbar temples and homes',
        notes:
          'The ninth day of worship. Families also honour vehicles, tools and machines. Many shops and offices close.',
      },
      {
        dayNumber: 11,
        date: '2026-10-21',
        title: 'Vijaya Dashami: tika',
        place: 'Family homes',
        time: '10:26',
        notes:
          'The main day of Dashain, when elders give tika and jamara. The auspicious time (sait) was reported as 10:26 AM; check the latest announcement.',
      },
      {
        dayNumber: 15,
        date: '2026-10-25',
        title: 'Kojagrat Purnima',
        place: 'Homes',
        notes: 'The full-moon night that closes the festival.',
      },
    ],
  },
];

// ---------------------------------------------------------------------------
// Test users
// ---------------------------------------------------------------------------

interface UserSeed {
  key: string;
  name: string;
  email: string;
  countryCode: string;
  role?: 'traveler' | 'operator' | 'admin';
  nickname?: string;
  leaderboardOptIn?: boolean;
  language?: 'en' | 'ne';
}

const USERS: UserSeed[] = [
  {
    key: 'admin',
    name: 'Admin Test',
    email: 'admin@example.com',
    countryCode: 'NP',
    role: 'admin',
  },
  {
    key: 'opPatan',
    name: 'Patan Operator Test',
    email: 'operator.patan@example.com',
    countryCode: 'NP',
    role: 'operator',
  },
  {
    key: 'opBhaktapur',
    name: 'Bhaktapur Operator Test',
    email: 'operator.bhaktapur@example.com',
    countryCode: 'NP',
    role: 'operator',
  },
  {
    key: 'travelerNp',
    name: 'Test Traveler Nepal',
    email: 'traveler.np@example.com',
    countryCode: 'NP',
    language: 'ne',
  },
  {
    key: 'travelerIn',
    name: 'Test Traveler India',
    email: 'traveler.in@example.com',
    countryCode: 'IN',
  },
  {
    key: 'maya',
    name: 'Test Traveler Foreign',
    email: 'traveler.foreign@example.com',
    countryCode: 'US',
    nickname: 'Maya',
    leaderboardOptIn: true,
  },
  {
    key: 'contributor',
    name: 'Test Contributor',
    email: 'contributor@example.com',
    countryCode: 'NP',
  },
  {
    key: 'sagar',
    name: 'Sagar (test)',
    email: 'sagar.test@example.com',
    countryCode: 'NP',
    nickname: 'Sagar',
    leaderboardOptIn: true,
  },
  {
    key: 'anna',
    name: 'Anna (test)',
    email: 'anna.test@example.com',
    countryCode: 'DE',
    nickname: 'Anna',
    leaderboardOptIn: true,
  },
  {
    key: 'dilmaya',
    name: 'Dil Maya (test)',
    email: 'dilmaya.test@example.com',
    countryCode: 'NP',
    nickname: 'Dil Maya',
    leaderboardOptIn: true,
  },
];

const BADGES = [
  {
    code: 'valley_explorer',
    name: 'Valley Explorer',
    description: 'Visited all seven Kathmandu Valley monument zones',
    rule: 'Visit all 7 Kathmandu Valley monument zones',
  },
  {
    code: 'patan_circuit',
    name: 'Patan circuit',
    description: 'Completed the Patan heritage circuit',
    rule: 'Visit 3 sites in Patan',
  },
  {
    code: 'indra_jatra_2026',
    name: 'Indra Jatra 2026',
    description: 'Joined Indra Jatra 2026',
    rule: 'Check in at Indra Jatra 2026 events',
  },
  {
    code: 'respectful_traveler',
    name: 'Respectful traveler',
    description: 'Learned site etiquette',
    rule: 'Complete the etiquette quiz',
  },
];

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

let counter = 0; // makes payment ids, idempotency keys and QR tokens unique and repeatable

const qrToken = () => createHash('sha256').update(`seed-ticket-${++counter}`).digest('hex'); // 64 hex chars

async function wipe() {
  // Children first, so no foreign key blocks a delete.
  await prisma.paymentEvent.deleteMany();
  await prisma.payment.deleteMany();
  await prisma.visit.deleteMany();
  await prisma.xpEvent.deleteMany();
  await prisma.userBadge.deleteMany();
  await prisma.ticket.deleteMany();
  await prisma.bookingItem.deleteMany();
  await prisma.booking.deleteMany();
  await prisma.gemPhoto.deleteMany();
  await prisma.gem.deleteMany();
  await prisma.ticketType.deleteMany();
  await prisma.hotel.deleteMany();
  await prisma.sitePhoto.deleteMany();
  await prisma.route.deleteMany();
  await prisma.eventDay.deleteMany();
  await prisma.event.deleteMany();
  await prisma.operatorSite.deleteMany();
  await prisma.deviceToken.deleteMany();
  await prisma.auditLog.deleteMany();
  await prisma.site.deleteMany();
  await prisma.user.deleteMany();
  await prisma.badge.deleteMany();
  await prisma.level.deleteMany();

  // Start ids from 1 again so site 1 is always Patan Durbar Square, and so on.
  const tables = [
    'users',
    'device_tokens',
    'sites',
    'site_photos',
    'hotels',
    'routes',
    'events',
    'event_days',
    'gems',
    'gem_photos',
    'ticket_types',
    'bookings',
    'booking_items',
    'payments',
    'payment_events',
    'tickets',
    'visits',
    'xp_events',
    'badges',
    'audit_logs',
  ];
  for (const t of tables) {
    await prisma.$queryRawUnsafe(`SELECT setval(pg_get_serial_sequence('"${t}"', 'id'), 1, false)`);
  }
}

async function main() {
  if (process.env.NODE_ENV === 'production') {
    throw new Error('Refusing to seed: NODE_ENV is "production". This script deletes all data.');
  }

  console.log('Clearing tables...');
  await wipe();

  // Reference data
  await prisma.level.createMany({ data: LEVELS });
  await prisma.badge.createMany({ data: BADGES });

  // Sites with photos, ticket types and hotels
  const sites: Record<string, Awaited<ReturnType<typeof createSite>>> = {};
  async function createSite(s: SiteSeed) {
    const categories: Category[] = ['nepali', 'saarc', 'foreign'];
    const curatedPhoto = heritageImageForSite(s.name);
    return prisma.site.create({
      data: {
        name: s.name,
        nameNe: s.nameNe,
        description: s.description,
        latitude: s.latitude,
        longitude: s.longitude,
        address: s.address,
        heritageType: s.heritageType,
        unescoListed: true,
        photos: curatedPhoto
          ? { create: [{ url: curatedPhoto, sortOrder: 0 }] }
          : SAMPLE_PHOTOS
            ? {
                create: [
                  { url: `https://example.com/seed/${s.key}-1.jpg`, sortOrder: 0 },
                  { url: `https://example.com/seed/${s.key}-2.jpg`, sortOrder: 1 },
                ],
              }
            : undefined,
        ticketTypes: {
          create: [
            ...categories.map((category) => ({
              name: 'General',
              category,
              priceNpr: SAMPLE_PRICE[category],
            })),
            // A tiny daily capacity on one site, so you can test "sold out" and stock holds.
            ...(s.key === 'patan'
              ? categories.map((category) => ({
                  name: 'Guided walk (sample, limited)',
                  category,
                  priceNpr: SAMPLE_PRICE[category] * 2,
                  dailyCapacity: 2,
                }))
              : []),
          ],
        },
        hotels: {
          create: s.hotels.map((h) => ({
            name: h.name,
            hotelType: h.hotelType,
            starGrade: h.starGrade ?? null,
            locallyOwned: h.locallyOwned ?? false,
            sponsored: h.sponsored ?? false,
            licenseVerified: h.licenseVerified ?? false,
          })),
        },
      },
      include: { ticketTypes: true },
    });
  }
  for (const s of SITES) sites[s.key] = await createSite(s);

  // Trekking routes
  for (const r of ROUTES) {
    await prisma.route.create({
      data: {
        name: r.name,
        region: r.region,
        difficulty: r.difficulty,
        durationDays: r.durationDays,
        description: r.description,
        coverUrl: heritageImageForTrek(r.name),
        nearestSiteId: r.nearestSiteKey ? sites[r.nearestSiteKey].id : null,
      },
    });
  }
  const routes = await prisma.route.findMany();

  // Events with days (optionally shifted so they start soon, for development)
  const eventDays: Record<string, { id: bigint; dayNumber: number }[]> = {};
  for (const e of EVENTS) {
    const shiftDays = EVENTS_FROM_TODAY
      ? Math.round(
          (addDays(today, e.devStartInDays).getTime() - parseDay(e.startDate).getTime()) / DAY_MS,
        )
      : 0;
    const shift = (d: string) => addDays(parseDay(d), shiftDays);
    const event = await prisma.event.create({
      data: {
        name: e.name,
        nameNe: e.nameNe,
        description: e.description,
        startDate: shift(e.startDate),
        endDate: shift(e.endDate),
        nepaliDateText: EVENTS_FROM_TODAY
          ? `${e.nepaliDateText} (sample dates shifted)`
          : e.nepaliDateText,
        city: e.city,
        coverUrl: heritageImageForEvent(e.name),
        verifiedBy: null,
        verifiedAt: null,
        days: {
          create: e.days.map((d) => ({
            dayNumber: d.dayNumber,
            date: shift(d.date),
            title: d.title,
            place: d.place,
            latitude: d.lat ?? null,
            longitude: d.lng ?? null,
            startTime: d.time ? timeOfDay(d.time) : null,
            notes: d.notes,
          })),
        },
      },
      include: { days: true },
    });
    eventDays[e.name] = event.days.map((d) => ({ id: d.id, dayNumber: d.dayNumber }));
  }

  // Users
  const users: Record<string, Awaited<ReturnType<typeof prisma.user.create>>> = {};
  for (const u of USERS) {
    users[u.key] = await prisma.user.create({
      data: {
        firebaseUid: UID_OVERRIDES[u.email] ?? `seed-${u.key}`,
        name: u.name,
        email: u.email,
        countryCode: u.countryCode,
        role: u.role ?? 'traveler',
        nickname: u.nickname ?? null,
        leaderboardOptIn: u.leaderboardOptIn ?? false,
        language: u.language ?? 'en',
      },
    });
  }
  await prisma.operatorSite.createMany({
    data: [
      { userId: users.opPatan.id, siteId: sites.patan.id },
      { userId: users.opBhaktapur.id, siteId: sites.bhaktapur.id },
    ],
  });

  // Hidden gems in different review states (coordinates are near real places, but the gems are samples)
  const gemSeeds = [
    {
      by: 'dilmaya',
      name: '[Sample] Rooftop tea house near Patan Durbar Square',
      category: 'eatery',
      lat: 27.6735,
      lng: 85.3258,
      status: 'approved',
      note: null,
    },
    {
      by: 'dilmaya',
      name: '[Sample] Quiet courtyard shrine in Bhaktapur',
      category: 'temple',
      lat: 27.6709,
      lng: 85.4291,
      status: 'approved',
      note: null,
    },
    {
      by: 'contributor',
      name: '[Sample] Sunrise viewpoint above Nagarkot',
      category: 'viewpoint',
      lat: 27.7172,
      lng: 85.52,
      status: 'pending',
      note: null,
    },
    {
      by: 'contributor',
      name: '[Sample] Old stone water spout and shrine',
      category: 'other',
      lat: 27.7051,
      lng: 85.3112,
      status: 'needs_changes',
      note: 'Please add a clearer photo and the exact location.',
    },
    {
      by: 'contributor',
      name: '[Sample] Private garden',
      category: 'other',
      lat: 27.69,
      lng: 85.33,
      status: 'rejected',
      note: 'This is private property, so it is not suitable for a public listing.',
    },
  ] as const;
  const gems = [];
  for (const g of gemSeeds) {
    const reviewed = g.status !== 'pending';
    gems.push(
      await prisma.gem.create({
        data: {
          submittedBy: users[g.by].id,
          name: g.name,
          description: 'Sample hidden gem for testing the approval flow.',
          category: g.category,
          latitude: g.lat,
          longitude: g.lng,
          status: g.status,
          reviewNote: g.note,
          reviewedBy: reviewed ? users.admin.id : null,
          reviewedAt: reviewed ? daysAgo(2) : null,
          photos: SAMPLE_PHOTOS
            ? { create: [{ url: `https://example.com/seed/gem-${gems.length + 1}.jpg` }] }
            : undefined,
        },
      }),
    );
  }
  for (const g of gems.filter((x) => x.status !== 'pending')) {
    await prisma.auditLog.create({
      data: {
        actorId: users.admin.id,
        action:
          g.status === 'approved'
            ? 'gem.approve'
            : g.status === 'rejected'
              ? 'gem.reject'
              : 'gem.request_changes',
        targetType: 'gem',
        targetId: g.id,
        details: { note: g.reviewNote },
        createdAt: daysAgo(2),
      },
    });
  }

  if (DEMO_ACTIVITY) await seedActivity(users, sites, eventDays, routes, gems);

  // Totals and levels are computed from the XP ledger, the same way the API should do it.
  const totals = await prisma.xpEvent.groupBy({ by: ['userId'], _sum: { points: true } });
  for (const t of totals) {
    const totalXp = t._sum.points ?? 0;
    await prisma.user.update({
      where: { id: t.userId },
      data: { totalXp, levelNo: levelFor(totalXp) },
    });
  }

  await printSummary();
}

// ---------------------------------------------------------------------------
// Demo activity: paid bookings, scanned tickets, visits, XP and badges
// ---------------------------------------------------------------------------

type Users = Record<string, Awaited<ReturnType<typeof prisma.user.create>>>;

async function seedActivity(
  users: Users,
  sites: Record<string, any>,
  eventDays: Record<string, { id: bigint; dayNumber: number }[]>,
  routes: { id: bigint; name: string }[],
  gems: { id: bigint; status: string; submittedBy: bigint }[],
) {
  const operatorId = users.opPatan.id;

  // A paid booking whose tickets have already been scanned: booking -> ticket -> visit -> XP.
  async function recordVisit(userKey: string, siteKey: string, ago: number) {
    const user = users[userKey];
    const site = sites[siteKey];
    const type = site.ticketTypes.find(
      (t: any) => t.name === 'General' && t.category === categoryFor(user.countryCode),
    );
    const visitedAt = daysAgo(ago);
    const createdAt = addDays(visitedAt, -1);
    const n = ++counter;
    const booking = await prisma.booking.create({
      data: {
        userId: user.id,
        status: 'paid',
        visitDate: dateOnly(visitedAt),
        totalNpr: type.priceNpr,
        holdExpiresAt: addMinutes(createdAt, 15),
        createdAt,
        items: {
          create: {
            ticketTypeId: type.id,
            quantity: 1,
            unitPriceNpr: type.priceNpr,
            tickets: {
              create: [
                {
                  qrToken: qrToken(),
                  status: 'used',
                  validForDate: dateOnly(visitedAt),
                  usedAt: visitedAt,
                  scannedBy: operatorId,
                },
              ],
            },
          },
        },
        payments: {
          create: {
            gateway: n % 2 ? 'khalti' : 'esewa',
            gatewayTxnId: `SEED-TXN-${n}`,
            idempotencyKey: `seed-idem-${n}`,
            amountNpr: type.priceNpr,
            status: 'success',
          },
        },
      },
      include: { items: { include: { tickets: true } } },
    });
    const visit = await prisma.visit.create({
      data: {
        userId: user.id,
        siteId: site.id,
        ticketId: booking.items[0].tickets[0].id,
        visitedAt,
      },
    });
    await prisma.xpEvent.create({
      data: {
        userId: user.id,
        type: 'site_visit',
        sourceId: visit.id,
        points: XP.site_visit,
        createdAt: visitedAt,
      },
    });
  }

  async function checkIn(userKey: string, eventName: string, dayNumber: number, ago: number) {
    const day = eventDays[eventName].find((d) => d.dayNumber === dayNumber)!;
    await prisma.xpEvent.create({
      data: {
        userId: users[userKey].id,
        type: 'event_checkin',
        sourceId: day.id,
        points: XP.event_checkin,
        createdAt: daysAgo(ago),
      },
    });
  }

  // Maya: 6 visits and one check-in = 680 XP (level 3), 6 of 7 passport stamps
  const mayaSites = [
    'patan',
    'kathmandu',
    'swayambhunath',
    'boudhanath',
    'pashupatinath',
    'bhaktapur',
  ];
  for (const [i, s] of mayaSites.entries()) await recordVisit('maya', s, 30 - i * 3);
  await checkIn('maya', 'Indra Jatra 2026', 3, 20);

  // Sagar: all 7 sites, 4 Indra Jatra check-ins and a finished trek = 1,320 XP (level 4)
  for (const [i, s] of Object.keys(sites).entries()) await recordVisit('sagar', s, 40 - i * 4);
  for (const d of [1, 3, 4, 7]) await checkIn('sagar', 'Indra Jatra 2026', d, 15);
  await prisma.xpEvent.create({
    data: {
      userId: users.sagar.id,
      type: 'trek_complete',
      sourceId: routes.find((r) => r.name.startsWith('Ghorepani'))!.id,
      points: XP.trek_complete,
      createdAt: daysAgo(10),
    },
  });

  // Anna: 5 visits and 2 check-ins = 660 XP (level 3)
  for (const [i, s] of ['patan', 'kathmandu', 'boudhanath', 'swayambhunath', 'changu'].entries())
    await recordVisit('anna', s, 25 - i * 3);
  await checkIn('anna', 'Indra Jatra 2026', 3, 14);
  await checkIn('anna', 'Indra Jatra 2026', 4, 13);

  // Dil Maya: 3 visits and 2 approved gems = 600 XP (level 3)
  for (const [i, s] of ['patan', 'bhaktapur', 'changu'].entries())
    await recordVisit('dilmaya', s, 18 - i * 4);
  for (const g of gems.filter(
    (x) => x.status === 'approved' && x.submittedBy === users.dilmaya.id,
  )) {
    await prisma.xpEvent.create({
      data: {
        userId: users.dilmaya.id,
        type: 'gem_approved',
        sourceId: g.id,
        points: XP.gem_approved,
        createdAt: daysAgo(2),
      },
    });
  }

  // Badges
  const badge = async (code: string) =>
    (await prisma.badge.findUniqueOrThrow({ where: { code } })).id;
  await prisma.userBadge.createMany({
    data: [
      { userId: users.maya.id, badgeId: await badge('indra_jatra_2026') },
      { userId: users.sagar.id, badgeId: await badge('valley_explorer') },
      { userId: users.sagar.id, badgeId: await badge('indra_jatra_2026') },
      { userId: users.anna.id, badgeId: await badge('indra_jatra_2026') },
      { userId: users.dilmaya.id, badgeId: await badge('respectful_traveler') },
    ],
  });

  // --- Tickets for testing the gate scanner and the booking rules ---------------------------------

  // 1) Two valid Patan tickets for today. Operator Patan can scan them; they should work once each.
  const patanGeneral = sites.patan.ticketTypes.find(
    (t: any) => t.name === 'General' && t.category === 'nepali',
  );
  const nepalBooking = await prisma.booking.create({
    data: {
      userId: users.travelerNp.id,
      status: 'paid',
      visitDate: today,
      totalNpr: Number(patanGeneral.priceNpr) * 2,
      holdExpiresAt: addMinutes(new Date(), 15),
      items: {
        create: {
          ticketTypeId: patanGeneral.id,
          quantity: 2,
          unitPriceNpr: patanGeneral.priceNpr,
          tickets: {
            create: [0, 1].map(() => ({
              qrToken: qrToken(),
              status: 'valid' as const,
              validForDate: today,
            })),
          },
        },
      },
      payments: {
        create: {
          gateway: 'esewa',
          gatewayTxnId: `SEED-TXN-${++counter}`,
          idempotencyKey: `seed-idem-${counter}`,
          amountNpr: Number(patanGeneral.priceNpr) * 2,
          status: 'success',
        },
      },
    },
    include: { items: { include: { tickets: true } } },
  });

  // 2) A valid Bhaktapur ticket for today. Operator Patan scanning it should get "Wrong site".
  const bhaktapurGeneral = sites.bhaktapur.ticketTypes.find(
    (t: any) => t.name === 'General' && t.category === 'saarc',
  );
  const indiaBooking = await prisma.booking.create({
    data: {
      userId: users.travelerIn.id,
      status: 'paid',
      visitDate: today,
      totalNpr: bhaktapurGeneral.priceNpr,
      holdExpiresAt: addMinutes(new Date(), 15),
      items: {
        create: {
          ticketTypeId: bhaktapurGeneral.id,
          quantity: 1,
          unitPriceNpr: bhaktapurGeneral.priceNpr,
          tickets: { create: [{ qrToken: qrToken(), status: 'valid', validForDate: today }] },
        },
      },
      payments: {
        create: {
          gateway: 'khalti',
          gatewayTxnId: `SEED-TXN-${++counter}`,
          idempotencyKey: `seed-idem-${counter}`,
          amountNpr: bhaktapurGeneral.priceNpr,
          status: 'success',
        },
      },
    },
    include: { items: { include: { tickets: true } } },
  });

  // 3) A pending booking whose hold expires in 10 minutes, for testing the hold-expiry job.
  const kathmanduGeneral = sites.kathmandu.ticketTypes.find(
    (t: any) => t.name === 'General' && t.category === 'foreign',
  );
  await prisma.booking.create({
    data: {
      userId: users.maya.id,
      status: 'pending',
      visitDate: addDays(today, 1),
      totalNpr: Number(kathmanduGeneral.priceNpr) * 2,
      holdExpiresAt: addMinutes(new Date(), 10),
      items: {
        create: {
          ticketTypeId: kathmanduGeneral.id,
          quantity: 2,
          unitPriceNpr: kathmanduGeneral.priceNpr,
        },
      },
      payments: {
        create: {
          gateway: 'khalti',
          idempotencyKey: `seed-idem-${++counter}`,
          amountNpr: Number(kathmanduGeneral.priceNpr) * 2,
          status: 'initiated',
        },
      },
    },
  });

  scanTokens = {
    'Valid Patan ticket (scan as operator.patan)': nepalBooking.items[0].tickets[0].qrToken,
    'Second valid Patan ticket': nepalBooking.items[0].tickets[1].qrToken,
    'Bhaktapur ticket (expect "Wrong site" for operator.patan)':
      indiaBooking.items[0].tickets[0].qrToken,
  };
}

let scanTokens: Record<string, string> = {};

// ---------------------------------------------------------------------------
// Summary
// ---------------------------------------------------------------------------

async function printSummary() {
  const count = async (label: string, n: Promise<number>) =>
    console.log(`  ${label.padEnd(22)} ${await n}`);
  console.log('\nSeed finished. Rows created:');
  await count('sites', prisma.site.count());
  await count('ticket types', prisma.ticketType.count());
  await count('hotels', prisma.hotel.count());
  await count('routes', prisma.route.count());
  await count('events', prisma.event.count());
  await count('event days', prisma.eventDay.count());
  await count('users', prisma.user.count());
  await count('gems', prisma.gem.count());
  await count('bookings', prisma.booking.count());
  await count('visits', prisma.visit.count());
  await count('xp events', prisma.xpEvent.count());

  console.log('\nTest users (fake Firebase UIDs unless you passed SEED_FIREBASE_UIDS):');
  for (const u of USERS)
    console.log(
      `  ${u.email.padEnd(34)} ${(u.role ?? 'traveler').padEnd(9)} ${u.countryCode}  ${u.nickname ? `nickname "${u.nickname}"` : ''}`,
    );

  const lead = await prisma.user.findMany({
    where: { leaderboardOptIn: true },
    orderBy: { totalXp: 'desc' },
  });
  console.log('\nLeaderboard (opted in):');
  for (const u of lead)
    console.log(
      `  ${(u.nickname ?? u.name).padEnd(10)} ${String(u.totalXp).padStart(5)} XP  level ${u.levelNo}`,
    );

  if (Object.keys(scanTokens).length) {
    console.log('\nQR tokens for testing the scanner:');
    for (const [label, token] of Object.entries(scanTokens))
      console.log(`  ${label}\n    ${token}`);
  }
}

main()
  .catch((e) => {
    console.error(e);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
