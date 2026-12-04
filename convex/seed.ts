import { internalMutation } from "./_generated/server";
import { v } from "convex/values";
import {
  heritageImageForEvent,
  heritageImageForSite,
  heritageImageForTrek,
} from "./lib/heritageImages";
import { nextId } from "./lib/ids";

/**
 * Content seed for a fresh Convex deployment.
 *
 * Run once after the first deploy:
 *   npx convex run seed:seedContent
 *
 * The mutation is idempotent: every site, route, event, level and badge is
 * only inserted when a row with the same natural key is still missing. That
 * makes it safe to re-run after a partial seed without duplicating content.
 * It never deletes data and never creates demo users or bookings.
 *
 * Ticket prices are SAMPLE numbers. Replace them with each site's verified
 * fees before launch. Site, festival and trek photos come from the curated
 * Wikimedia Commons catalog in `convex/lib/heritage-images.ts`.
 */

type Category = "nepali" | "saarc" | "foreign";

const SAMPLE_PRICE: Record<Category, number> = {
  nepali: 100,
  saarc: 300,
  foreign: 1000,
};

const LEVELS = [
  { levelNo: 1, name: "Yatri", xpRequired: 0 },
  { levelNo: 2, name: "Khoji", xpRequired: 300 },
  { levelNo: 3, name: "Ghumante", xpRequired: 600 },
  { levelNo: 4, name: "Sanskriti Premi", xpRequired: 1000 },
  { levelNo: 5, name: "Dharohar Rakshak", xpRequired: 1500 },
];

const BADGES = [
  {
    code: "valley_explorer",
    name: "Valley Explorer",
    description: "Visited all seven Kathmandu Valley monument zones",
    rule: "Visit all 7 Kathmandu Valley monument zones",
  },
  {
    code: "patan_circuit",
    name: "Patan circuit",
    description: "Completed the Patan heritage circuit",
    rule: "Visit 3 sites in Patan",
  },
  {
    code: "indra_jatra_2026",
    name: "Indra Jatra 2026",
    description: "Joined Indra Jatra 2026",
    rule: "Check in at Indra Jatra 2026 events",
  },
  {
    code: "respectful_traveler",
    name: "Respectful traveler",
    description: "Learned site etiquette",
    rule: "Complete the etiquette quiz",
  },
];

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
    hotelType:
      | "star"
      | "tourist_standard"
      | "resort"
      | "heritage_boutique"
      | "lodge"
      | "homestay";
    starGrade?: number;
    locallyOwned?: boolean;
    sponsored?: boolean;
    licenseVerified?: boolean;
  }[];
}

const SITES: SiteSeed[] = [
  {
    key: "patan",
    name: "Patan Durbar Square",
    nameNe: "पाटन दरबार क्षेत्र",
    description:
      "The old royal palace square of Lalitpur, with Newar temples, carved courtyards and the Patan Museum. Known for its fine metal and wood craft.",
    latitude: 27.6727,
    longitude: 85.325,
    address: "Patan, Lalitpur",
    heritageType: "durbar_square",
    hotels: [
      {
        name: "[Sample] Patan Heritage Boutique",
        hotelType: "heritage_boutique",
        locallyOwned: true,
        sponsored: true,
        licenseVerified: true,
      },
      { name: "[Sample] Durbar Lodge", hotelType: "lodge", locallyOwned: true },
    ],
  },
  {
    key: "kathmandu",
    name: "Kathmandu Durbar Square (Hanuman Dhoka)",
    nameNe: "काठमाडौं दरबार क्षेत्र (हनुमानढोका)",
    description:
      "The old royal palace and temple square at the heart of Kathmandu. It is also home to the Kumari Ghar and the main stage for Indra Jatra.",
    latitude: 27.7048,
    longitude: 85.307,
    address: "Basantapur, Kathmandu",
    heritageType: "durbar_square",
    hotels: [
      {
        name: "[Sample] Valley View Hotel",
        hotelType: "star",
        starGrade: 5,
        licenseVerified: true,
      },
      {
        name: "[Sample] Basantapur Guest Inn",
        hotelType: "tourist_standard",
        locallyOwned: true,
      },
    ],
  },
  {
    key: "bhaktapur",
    name: "Bhaktapur Durbar Square",
    nameNe: "भक्तपुर दरबार क्षेत्र",
    description:
      "The medieval royal square of Bhaktapur, set among traditional brick lanes, palace courtyards and temples. A good place to see everyday Newar life.",
    latitude: 27.6721,
    longitude: 85.428,
    address: "Bhaktapur",
    heritageType: "durbar_square",
    hotels: [
      {
        name: "[Sample] Newar Homestay Bhaktapur",
        hotelType: "homestay",
        locallyOwned: true,
        licenseVerified: true,
      },
    ],
  },
  {
    key: "swayambhunath",
    name: "Swayambhunath Stupa",
    nameNe: "स्वयम्भूनाथ",
    description:
      "A hilltop stupa west of Kathmandu with a whitewashed dome and painted eyes on its spire. Sacred to Buddhists and Hindus, with wide views of the valley.",
    latitude: 27.7149,
    longitude: 85.2904,
    address: "Swayambhu, Kathmandu",
    heritageType: "stupa",
    hotels: [
      {
        name: "[Sample] Stupa Guest House",
        hotelType: "tourist_standard",
        locallyOwned: true,
      },
    ],
  },
  {
    key: "boudhanath",
    name: "Boudhanath Stupa",
    nameNe: "बौद्धनाथ",
    description:
      "A very large stupa and the centre of Tibetan Buddhist life in Kathmandu. Walk the circular path clockwise with local pilgrims.",
    latitude: 27.7215,
    longitude: 85.362,
    address: "Boudha, Kathmandu",
    heritageType: "stupa",
    hotels: [],
  },
  {
    key: "pashupatinath",
    name: "Pashupatinath Temple",
    nameNe: "पशुपतिनाथ",
    description:
      "A major Hindu temple complex dedicated to Shiva on the Bagmati river, with riverside ghats. Only Hindus may enter the main temple, but visitors can walk the surrounding grounds.",
    latitude: 27.7109,
    longitude: 85.3487,
    address: "Pashupati, Kathmandu",
    heritageType: "temple",
    hotels: [
      {
        name: "[Sample] Pashupati Resort",
        hotelType: "resort",
        licenseVerified: true,
      },
    ],
  },
  {
    key: "changu",
    name: "Changu Narayan Temple",
    nameNe: "चाँगुनारायण",
    description:
      "A hilltop Vishnu temple near Bhaktapur, among the oldest in the valley, known for its stone and metal sculpture.",
    latitude: 27.716,
    longitude: 85.4277,
    address: "Changunarayan, Bhaktapur",
    heritageType: "temple",
    hotels: [],
  },
];

const ROUTES: {
  name: string;
  region: string;
  difficulty: "easy" | "moderate" | "hard";
  durationDays: number;
  nearestSiteKey: string | null;
  description: string;
}[] = [
  {
    name: "Shivapuri Day Hike",
    region: "Kathmandu Valley",
    difficulty: "easy",
    durationDays: 1,
    nearestSiteKey: null,
    description:
      "A forest day hike on the northern rim of the valley, with views over Kathmandu on clear days.",
  },
  {
    name: "Nagarkot to Changu Narayan Hike",
    region: "Kathmandu Valley",
    difficulty: "easy",
    durationDays: 1,
    nearestSiteKey: "changu",
    description:
      "A half-day downhill walk from the Nagarkot ridge through villages to the Changu Narayan temple.",
  },
  {
    name: "Ghorepani Poon Hill Trek",
    region: "Annapurna",
    difficulty: "moderate",
    durationDays: 5,
    nearestSiteKey: null,
    description:
      "A short Annapurna trek through rhododendron forest, finishing with a sunrise viewpoint over the Himalaya.",
  },
  {
    name: "Langtang Valley Trek",
    region: "Langtang",
    difficulty: "moderate",
    durationDays: 8,
    nearestSiteKey: null,
    description:
      "A valley trek north of Kathmandu through Tamang villages and high pastures.",
  },
  {
    name: "Annapurna Base Camp Trek",
    region: "Annapurna",
    difficulty: "moderate",
    durationDays: 10,
    nearestSiteKey: null,
    description:
      "A trek into the Annapurna sanctuary with steady altitude gain and mountain views on all sides.",
  },
  {
    name: "Everest Base Camp Trek",
    region: "Everest (Khumbu)",
    difficulty: "hard",
    durationDays: 14,
    nearestSiteKey: null,
    description:
      "A long high-altitude trek through Sherpa villages to the foot of Everest. Needs good fitness and time to acclimatize.",
  },
];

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
  days: DaySeed[];
}

const BASANTAPUR = { lat: 27.7048, lng: 85.307 };

const EVENTS: EventSeed[] = [
  {
    name: "Indra Jatra 2026",
    nameNe: "इन्द्रजात्रा २०२६",
    description:
      "Kathmandu's great street festival (Yenya Punhi). The Yosin pole with Indra's banner is raised at Basantapur, the living goddess Kumari, Ganesh and Bhairav are pulled in chariots through the old city, and masked Lakhey dances are performed in the evenings.",
    startDate: "2026-09-23",
    endDate: "2026-09-29",
    nepaliDateText: "Ashwin 7 to 13, 2083 BS",
    city: "Kathmandu",
    days: [
      {
        dayNumber: 1,
        date: "2026-09-23",
        title: "Yosin Thanegu: pole raising",
        place: "Hanuman Dhoka, Basantapur",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The festival opens when the ceremonial Yosin pole with Indra's banner is raised in front of Hanuman Dhoka. Expect crowds around Basantapur.",
      },
      {
        dayNumber: 3,
        date: "2026-09-25",
        title: "Kwaneya: first chariot procession",
        place: "Basantapur, Maru, Jaisidewal, Lagan",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The chariots of Kumari, Ganesh and Bhairav are pulled through the lower (downtown) part of the old city. Expect large crowds and closed streets along the route.",
      },
      {
        dayNumber: 4,
        date: "2026-09-26",
        title: "Thaneya: second chariot procession",
        place: "Basantapur, Asan, Kel Tol, Indra Chowk",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The uptown route runs through Asan and Indra Chowk and returns to Basantapur. Expect large crowds and closed streets along the route.",
      },
      {
        dayNumber: 7,
        date: "2026-09-29",
        title: "Nanichaya: final chariot procession",
        place: "Basantapur, Kilagal, Bhedasing, Indra Chowk",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The midtown route, with the chariots pulled by women. After the chariots return to Basantapur the Yosin pole is lowered to close the festival. Some calendars list the lowering on Sept 30; news reports put it on Sept 29.",
      },
    ],
  },
  {
    name: "Dashain 2026",
    nameNe: "दशैं २०२६",
    description:
      "Nepal's biggest festival, honouring the goddess Durga. Families gather for tika and jamara on Vijaya Dashami, and the main public rituals take place around the Durbar temples in Kathmandu. Small differences exist between published calendars, so confirm the exact days locally.",
    startDate: "2026-10-11",
    endDate: "2026-10-25",
    nepaliDateText: "Ashwin 25 to Kartik 8, 2083 BS",
    city: "Kathmandu",
    days: [
      {
        dayNumber: 1,
        date: "2026-10-11",
        title: "Ghatasthapana",
        place: "Homes and Durga temples across the valley",
        notes:
          "The festival begins. Jamara (barley seeds) is sown in a sacred vessel at home and tended through the festival.",
      },
      {
        dayNumber: 7,
        date: "2026-10-17",
        title: "Fulpati",
        place: "Hanuman Dhoka, Kathmandu Durbar Square",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "A procession of sacred flowers and plants arrives at Hanuman Dhoka. The public holiday period starts on this day. Expect crowds and traffic changes near the Durbar Square.",
      },
      {
        dayNumber: 8,
        date: "2026-10-18",
        title: "Maha Ashtami",
        place: "Hanuman Dhoka and Durga temples",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "Special worship of Goddess Durga. Traditional rituals at the Durbar temples include animal sacrifice, and many families now use symbolic offerings instead. Visitors should be respectful and ask before photographing.",
      },
      {
        dayNumber: 10,
        date: "2026-10-20",
        title: "Maha Navami",
        place: "Durbar temples and homes",
        notes:
          "The ninth day of worship. Families also honour vehicles, tools and machines. Many shops and offices close.",
      },
      {
        dayNumber: 11,
        date: "2026-10-21",
        title: "Vijaya Dashami: tika",
        place: "Family homes",
        time: "10:26",
        notes:
          "The main day of Dashain, when elders give tika and jamara. The auspicious time (sait) was reported as 10:26 AM; check the latest announcement.",
      },
      {
        dayNumber: 15,
        date: "2026-10-25",
        title: "Kojagrat Purnima",
        place: "Homes",
        notes: "The full-moon night that closes the festival.",
      },
    ],
  },
];

function parseDay(value: string): number {
  return Date.parse(`${value}T00:00:00.000Z`);
}

function timeOfDay(value: string): number {
  return Date.parse(`1970-01-01T${value}:00.000Z`);
}

export const seedContent = internalMutation({
  args: {},
  handler: async (ctx) => {
    const now = Date.now();
    const created = {
      levels: 0,
      badges: 0,
      sites: 0,
      sitePhotos: 0,
      ticketTypes: 0,
      hotels: 0,
      routes: 0,
      events: 0,
      eventDays: 0,
    };

    const existingLevels = await ctx.db.query("levels").collect();
    const levelNumbers = new Set(existingLevels.map((row) => row.levelNo));
    for (const level of LEVELS) {
      if (levelNumbers.has(level.levelNo)) continue;
      await ctx.db.insert("levels", { ...level, createdAt: now });
      created.levels += 1;
    }

    const existingBadges = await ctx.db.query("badges").collect();
    const badgeCodes = new Set(existingBadges.map((row) => row.code));
    for (const badge of BADGES) {
      if (badgeCodes.has(badge.code)) continue;
      await ctx.db.insert("badges", {
        id: await nextId(ctx, "badges"),
        ...badge,
        createdAt: now,
      });
      created.badges += 1;
    }

    const existingSites = await ctx.db.query("sites").collect();
    const siteIdByName = new Map(
      existingSites.map((site) => [site.name, site.id]),
    );
    const categories: Category[] = ["nepali", "saarc", "foreign"];

    for (const seed of SITES) {
      let siteId = siteIdByName.get(seed.name);
      if (!siteId) {
        siteId = await nextId(ctx, "sites");
        await ctx.db.insert("sites", {
          id: siteId,
          name: seed.name,
          nameNe: seed.nameNe,
          description: seed.description,
          latitude: seed.latitude,
          longitude: seed.longitude,
          address: seed.address,
          heritageType: seed.heritageType,
          unescoListed: true,
          active: true,
          createdAt: now,
        });
        created.sites += 1;
        siteIdByName.set(seed.name, siteId);
      }

      const photos = await ctx.db
        .query("sitePhotos")
        .withIndex("by_site", (q) => q.eq("siteId", siteId!))
        .collect();
      const curatedPhoto = heritageImageForSite(seed.name);
      if (photos.length === 0 && curatedPhoto) {
        await ctx.db.insert("sitePhotos", {
          id: await nextId(ctx, "sitePhotos"),
          siteId,
          url: curatedPhoto,
          sortOrder: 0,
          createdAt: now,
        });
        created.sitePhotos += 1;
      }

      const tickets = await ctx.db
        .query("ticketTypes")
        .withIndex("by_site", (q) => q.eq("siteId", siteId!))
        .collect();
      if (tickets.length === 0) {
        for (const category of categories) {
          await ctx.db.insert("ticketTypes", {
            id: await nextId(ctx, "ticketTypes"),
            siteId,
            name: "General",
            category,
            priceNpr: SAMPLE_PRICE[category],
            active: true,
            createdAt: now,
          });
          created.ticketTypes += 1;
          if (seed.key === "patan") {
            await ctx.db.insert("ticketTypes", {
              id: await nextId(ctx, "ticketTypes"),
              siteId,
              name: "Guided walk (sample, limited)",
              category,
              priceNpr: SAMPLE_PRICE[category] * 2,
              dailyCapacity: 2,
              active: true,
              createdAt: now,
            });
            created.ticketTypes += 1;
          }
        }
      }

      const hotels = await ctx.db
        .query("hotels")
        .withIndex("by_site", (q) => q.eq("siteId", siteId!))
        .collect();
      if (hotels.length === 0) {
        for (const hotel of seed.hotels) {
          await ctx.db.insert("hotels", {
            id: await nextId(ctx, "hotels"),
            siteId,
            name: hotel.name,
            hotelType: hotel.hotelType,
            starGrade: hotel.starGrade,
            locallyOwned: hotel.locallyOwned ?? false,
            sponsored: hotel.sponsored ?? false,
            licenseVerified: hotel.licenseVerified ?? false,
            createdAt: now,
          });
          created.hotels += 1;
        }
      }
    }

    const existingRoutes = await ctx.db.query("routes").collect();
    const routeNames = new Set(existingRoutes.map((route) => route.name));
    for (const route of ROUTES) {
      if (routeNames.has(route.name)) continue;
      await ctx.db.insert("routes", {
        id: await nextId(ctx, "routes"),
        name: route.name,
        region: route.region,
        difficulty: route.difficulty,
        durationDays: route.durationDays,
        description: route.description,
        coverUrl: heritageImageForTrek(route.name) ?? undefined,
        nearestSiteId: route.nearestSiteKey
          ? siteIdByName.get(route.nearestSiteKey)
          : undefined,
        active: true,
        createdAt: now,
      });
      created.routes += 1;
    }

    const existingEvents = await ctx.db.query("events").collect();
    const eventNames = new Set(existingEvents.map((event) => event.name));
    for (const seed of EVENTS) {
      if (eventNames.has(seed.name)) continue;
      const eventId = await nextId(ctx, "events");
      await ctx.db.insert("events", {
        id: eventId,
        name: seed.name,
        nameNe: seed.nameNe,
        description: seed.description,
        startDate: parseDay(seed.startDate),
        endDate: parseDay(seed.endDate),
        nepaliDateText: seed.nepaliDateText,
        city: seed.city,
        coverUrl: heritageImageForEvent(seed.name) ?? undefined,
        verifiedBy: undefined,
        verifiedAt: undefined,
        active: true,
        createdAt: now,
      });
      created.events += 1;
      for (const day of seed.days) {
        await ctx.db.insert("eventDays", {
          id: await nextId(ctx, "eventDays"),
          eventId,
          dayNumber: day.dayNumber,
          date: parseDay(day.date),
          title: day.title,
          place: day.place,
          latitude: day.lat,
          longitude: day.lng,
          startTime: day.time ? timeOfDay(day.time) : undefined,
          notes: day.notes,
          createdAt: now,
        });
        created.eventDays += 1;
      }
    }

    return created;
  },
});
