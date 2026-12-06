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
  /**
   * Optional key for an existing curated photo when the festival itself has no
   * dedicated image yet. Accepts another event name (for yearly repeats) or a
   * heritage site name from `heritageImages.ts`.
   */
  coverKey?: string;
}

const BASANTAPUR = { lat: 27.7048, lng: 85.307 };
const PASHUPATI = { lat: 27.7104, lng: 85.3487 };
const PATAN = { lat: 27.6727, lng: 85.325 };
const BHAKTAPUR = { lat: 27.671, lng: 85.4298 };
const BOUDHA = { lat: 27.7215, lng: 85.362 };
const SWAYAMBHUNATH = { lat: 27.7149, lng: 85.2903 };
const TUNDIKHEL = { lat: 27.7006, lng: 85.3166 };
const JANAKPUR = { lat: 26.7288, lng: 85.925 };
const LUMBINI = { lat: 27.4833, lng: 83.2767 };
const PANAUTI = { lat: 27.5833, lng: 85.5167 };
const NALA = { lat: 27.6167, lng: 85.5833 };

/** Build a one-day festival entry without repeating the boilerplate fields. */
function oneDay(
  name: string,
  nameNe: string,
  description: string,
  date: string,
  nepaliDateText: string,
  city: string,
  day: Omit<DaySeed, "dayNumber" | "date">,
  coverKey?: string,
): EventSeed {
  return {
    name,
    nameNe,
    description,
    startDate: date,
    endDate: date,
    nepaliDateText,
    city,
    coverKey,
    days: [{ dayNumber: 1, date, ...day }],
  };
}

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

  // Late 2026. The home screen shows the next four festivals, so keeping these
  // first keeps the section useful as soon as the seed is re-run.
  oneDay(
    "Bala Chaturdashi 2026",
    "बाला चतुर्दशी २०२६",
    "An all-night vigil and seed-sowing festival at Pashupatinath. Pilgrims keep lamps burning, scatter a mixture of seven grains (satbiji) along the temple paths in memory of the dead, and take a ritual bath in the Bagmati.",
    "2026-12-07",
    "Mangsir 21, 2083 BS",
    "Kathmandu",
    {
      title: "Bala Chaturdashi mela",
      place: "Pashupatinath Temple",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "Pilgrims light lamps overnight and sow satbiji at the shrines around the Pashupatinath complex. Expect huge crowds and road closures near Gaushala and Tilganga.",
    },
    "Pashupatinath Temple",
  ),
  oneDay(
    "Vivah Panchami 2026",
    "विवाह पञ्चमी २०२६",
    "Marks the divine wedding of Ram and Sita. Janakpur, Sita's birthplace, hosts the largest celebration, with processions, folk music and the Ram-Sita wedding ceremony.",
    "2026-12-14",
    "Mangsir 28, 2083 BS",
    "Janakpur",
    {
      title: "Ram-Sita wedding procession",
      place: "Janaki Mandir, Janakpur",
      lat: JANAKPUR.lat,
      lng: JANAKPUR.lng,
      notes:
        "Chariot processions and wedding rituals draw pilgrims from Nepal and India. Book transport and accommodation early; the town is very busy.",
    },
    "Patan Durbar Square",
  ),
  oneDay(
    "Yomari Punhi 2026",
    "योमरी पुन्ही २०२६",
    "Newar harvest festival on the full moon of Mangsir. Families steam yomari, rice-flour dumplings filled with jaggery and sesame, and offer the first harvest to the household deity.",
    "2026-12-24",
    "Poush 9, 2083 BS",
    "Kathmandu",
    {
      title: "Yomari Punhi",
      place: "Kathmandu Valley",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Newar households prepare yomari and open the festival with offerings at the family shrine. Community feasts and cultural programmes run in the evening.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Udhauli Parva 2026",
    "उधौली पर्व २०२६",
    "Kirat festival marking the migration of people and animals down to the warm lowlands for winter. Sakela dances, traditional drums and ancestral rituals are held in the eastern hills and Kathmandu.",
    "2026-12-24",
    "Poush 9, 2083 BS",
    "Kathmandu",
    {
      title: "Udhauli Sakela",
      place: "Kirat communities, eastern Nepal and Kathmandu",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Sakela dance troupes perform in traditional dress. The main public celebrations are at Sakela grounds in Khotang, Bhojpur and Kathmandu.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Christmas 2026",
    "क्रिसमस २०२६",
    "Christian celebration of the birth of Jesus. Churches across Nepal hold midnight services, carols and community meals, and the day is a public holiday.",
    "2026-12-25",
    "Poush 10, 2083 BS",
    "Kathmandu",
    {
      title: "Christmas mass",
      place: "Churches across Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Midnight and morning services are held in Kathmandu, Pokhara and other cities. Many businesses close for the public holiday.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Tamu Lhosar 2026",
    "तमु ल्होसार २०२६",
    "Gurung New Year. Families gather for feasts, wear traditional dress and perform the Ghatu and Chudka dances; the day is a public holiday.",
    "2026-12-30",
    "Poush 15, 2083 BS",
    "Kathmandu",
    {
      title: "Tamu Lhosar celebrations",
      place: "Gurung communities, Kathmandu and Pokhara",
      lat: SWAYAMBHUNATH.lat,
      lng: SWAYAMBHUNATH.lng,
      notes:
        "Community programmes and dances are held at Tamu settlements and in Kathmandu. The date follows the Gurung calendar.",
    },
    "Swayambhunath Stupa",
  ),

  // 2027 (2083-2084 BS).
  oneDay(
    "Tola Lhosar 2027",
    "तोल ल्होसार २०२७",
    "A Gurung festival celebrated in Poush. Families mark the day with rituals, feasts and community gatherings.",
    "2027-01-08",
    "Poush 24, 2083 BS",
    "Kathmandu",
    {
      title: "Tola Lhosar",
      place: "Gurung communities",
      lat: SWAYAMBHUNATH.lat,
      lng: SWAYAMBHUNATH.lng,
      notes:
        "Local celebrations vary by settlement; ask community organisations for the main programme.",
    },
    "Swayambhunath Stupa",
  ),
  oneDay(
    "Maghe Sankranti 2027",
    "माघे संक्रान्ति २०२७",
    "The first day of Magh and the start of the sun's northward journey (Uttarayan). Families eat sesame sweets, ghee, sweet potato and yam, and take ritual baths at river confluences such as Devghat and Dolalghat.",
    "2027-01-15",
    "Magh 1, 2083 BS",
    "Kathmandu",
    {
      title: "Maghe Sankranti",
      place: "Devghat, Dolalghat and river ghats",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "Pilgrims bathe at holy confluences and donate food. Families share til ko laddu, chaku and root vegetables.",
    },
    "Pashupatinath Temple",
  ),
  oneDay(
    "Sonam Lhosar 2027",
    "सोनाम ल्होसार २०२७",
    "Tamang New Year. Tamang communities celebrate with Damphu drum dances, feasts and rituals, and the day is a public holiday.",
    "2027-02-07",
    "Magh 24, 2083 BS",
    "Kathmandu",
    {
      title: "Sonam Lhosar",
      place: "Tamang communities, Kathmandu Valley and hills",
      lat: BOUDHA.lat,
      lng: BOUDHA.lng,
      notes:
        "Cultural programmes and Damphu dances are held in Boudha, Swayambhu and Tamang settlements.",
    },
    "Boudhanath Stupa",
  ),
  oneDay(
    "Saraswati Puja 2027",
    "सरस्वती पूजा २०२७",
    "Vasant Panchami, dedicated to Saraswati, goddess of learning, music and speech. Students place books and instruments at her shrines and schools hold pujas.",
    "2027-02-11",
    "Magh 28, 2083 BS",
    "Kathmandu",
    {
      title: "Saraswati Puja",
      place: "Saraswati temples and schools",
      lat: SWAYAMBHUNATH.lat,
      lng: SWAYAMBHUNATH.lng,
      notes:
        "Students and musicians offer worship at Saraswati temples, especially at Swayambhu and in Patan. Schools hold cultural programmes.",
    },
    "Swayambhunath Stupa",
  ),
  oneDay(
    "Maha Shivaratri 2027",
    "महाशिवरात्रि २०२७",
    "The great night of Shiva. Thousands gather at Pashupatinath for an all-night vigil, bonfires, fasting and worship; sadhus travel from across South Asia.",
    "2027-03-06",
    "Falgun 22, 2083 BS",
    "Kathmandu",
    {
      title: "Maha Shivaratri",
      place: "Pashupatinath Temple",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "The temple complex is open through the night. Expect very large crowds, traffic diversions and long queues; keep valuables secure.",
    },
    "Pashupatinath Temple",
  ),
  oneDay(
    "Gyalpo Lhosar 2027",
    "ग्याल्पो ल्होसार २०२७",
    "Sherpa and Tibetan New Year. Monasteries hold rituals and mask dances, families clean their homes, and communities feast and exchange greetings.",
    "2027-03-09",
    "Falgun 25, 2083 BS",
    "Kathmandu",
    {
      title: "Gyalpo Lhosar",
      place: "Boudhanath and Sherpa communities",
      lat: BOUDHA.lat,
      lng: BOUDHA.lng,
      notes:
        "Boudhanath and Swayambhu host prayers and cultural programmes. The date follows the Tibetan calendar.",
    },
    "Boudhanath Stupa",
  ),
  oneDay(
    "Eid al-Fitr 2027",
    "ईद उल फितर २०२७",
    "Ramjan Edul Fikra, the festival that ends the month of Ramadan. Muslims gather for Eid prayers, give zakat and share meals with family and neighbours.",
    "2027-03-09",
    "Falgun 25, 2083 BS",
    "Kathmandu",
    {
      title: "Eid prayers",
      place: "Mosques across Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "The date depends on the sighting of the moon. Jama Masjid in Kathmandu and mosques in the Terai hold morning prayers.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  {
    name: "Holi 2027",
    nameNe: "फागु पूर्णिमा २०२७",
    description:
      "Fagu Purnima, the festival of colours. The hills celebrate on Falgun Purnima and the Terai on the following day with coloured powder, water and music.",
    startDate: "2027-03-21",
    endDate: "2027-03-22",
    nepaliDateText: "Chaitra 7 to 8, 2083 BS",
    city: "Kathmandu",
    coverKey: "Kathmandu Durbar Square (Hanuman Dhoka)",
    days: [
      {
        dayNumber: 1,
        date: "2027-03-21",
        title: "Holi in the hills",
        place: "Kathmandu Valley and hill towns",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "Coloured powder and water are thrown in the streets. Use only dry colours if you have sensitive skin, and respect people who do not want to be sprayed.",
      },
      {
        dayNumber: 2,
        date: "2027-03-22",
        title: "Holi in the Terai",
        place: "Janakpur, Birgunj and Terai towns",
        lat: JANAKPUR.lat,
        lng: JANAKPUR.lng,
        notes:
          "The Terai celebrates one day after the hills. Expect music, water play and busy roads in the southern towns.",
      },
    ],
  },
  oneDay(
    "Nala Matsyendranath Jatra 2027",
    "नाला मत्स्येन्द्रनाथ रथ यात्रा २०२७",
    "The chariot festival of Nala, a historic Newar town in Kavre. The image of Matsyendranath is placed in a chariot and pulled through the town with music and masked dances.",
    "2027-03-25",
    "Chaitra 11, 2083 BS",
    "Nala, Kavre",
    {
      title: "Nala Matsyendranath Rath Yatra",
      place: "Nala, Kavre",
      lat: NALA.lat,
      lng: NALA.lng,
      notes:
        "The chariot route passes through the old town. Check local timings; the festival is smaller and less crowded than Patan's Rato Machhindranath Jatra.",
    },
    "Bhaktapur Durbar Square",
  ),
  oneDay(
    "Ghode Jatra 2027",
    "घोडेजात्रा २०२७",
    "A horse parade and Newar festival at Tundikhel. The Nepal Army performs equestrian displays, and the day is a public holiday in the Kathmandu Valley.",
    "2027-04-06",
    "Chaitra 23, 2083 BS",
    "Kathmandu",
    {
      title: "Ghode Jatra parade",
      place: "Tundikhel, Kathmandu",
      lat: TUNDIKHEL.lat,
      lng: TUNDIKHEL.lng,
      notes:
        "The army's horse parade is the main public event. Arrive early for a viewing spot; roads around Tundikhel close.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  {
    name: "Bisket Jatra 2027",
    nameNe: "बिस्का जात्रा २०२७",
    description:
      "Bhaktapur's New Year chariot festival. The chariots of Bhairava and Bhadrakali are pulled through the old city, a tall lingo pole is raised and lowered, and the new year is welcomed with music and feasts.",
    startDate: "2027-04-11",
    endDate: "2027-04-19",
    nepaliDateText: "Chaitra 28, 2083 to Baisakh 6, 2084 BS",
    city: "Bhaktapur",
    coverKey: "Bhaktapur Durbar Square",
    days: [
      {
        dayNumber: 1,
        date: "2027-04-11",
        title: "Chariot procession begins",
        place: "Bhaktapur Durbar Square",
        lat: BHAKTAPUR.lat,
        lng: BHAKTAPUR.lng,
        notes:
          "The Bhairava chariot is prepared and pulled through the old city. The atmosphere builds through the week.",
      },
      {
        dayNumber: 3,
        date: "2027-04-13",
        title: "Lingo pole lowering",
        place: "Bhaktapur",
        lat: BHAKTAPUR.lat,
        lng: BHAKTAPUR.lng,
        notes:
          "The tall lingo pole is brought down in a dramatic public ritual. Crowds fill the square around the pole.",
      },
      {
        dayNumber: 4,
        date: "2027-04-14",
        title: "Nepali New Year and main Bisket day",
        place: "Bhaktapur Durbar Square",
        lat: BHAKTAPUR.lat,
        lng: BHAKTAPUR.lng,
        notes:
          "The new year is welcomed with chariot pulling, music and feasts. This is the busiest day of the festival.",
      },
      {
        dayNumber: 9,
        date: "2027-04-19",
        title: "Festival closes",
        place: "Bhaktapur",
        lat: BHAKTAPUR.lat,
        lng: BHAKTAPUR.lng,
        notes:
          "The final rituals close the festival. Exact timings follow the local calendar and can shift by a day.",
      },
    ],
  },
  oneDay(
    "Nepali New Year 2027",
    "नेपाली नयाँ वर्ष २०२७",
    "Baisakh 1, the first day of the Bikram Sambat year 2084. Families celebrate with feasts, cultural programmes and visits to temples; the day is a public holiday.",
    "2027-04-14",
    "Baisakh 1, 2084 BS",
    "Kathmandu",
    {
      title: "Nepali New Year",
      place: "Kathmandu Valley and across Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Bisket Jatra in Bhaktapur and New Year concerts in Kathmandu are the biggest public events.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Ram Navami 2027",
    "रामनवमी २०२७",
    "Birthday of Ram, celebrated with readings of the Ramayana, processions and temple worship, especially in Janakpur and the Terai.",
    "2027-04-15",
    "Baisakh 2, 2084 BS",
    "Janakpur",
    {
      title: "Ram Navami",
      place: "Ram temples, Janakpur and Terai",
      lat: JANAKPUR.lat,
      lng: JANAKPUR.lng,
      notes:
        "Janakpur and Ayodhya-linked temples hold special pujas and processions. The day is also observed at Patan's Ram temple.",
    },
    "Patan Durbar Square",
  ),
  {
    name: "Rato Machhindranath Jatra 2027",
    nameNe: "रातो मच्छिन्द्रनाथ जात्रा २०२७",
    description:
      "Patan's great chariot festival, also called Bunga Dyah Jatra. The red-faced image of Rato Machhindranath is placed in a towering chariot and pulled through Patan to bring monsoon rains and a good harvest.",
    startDate: "2027-05-07",
    endDate: "2027-05-08",
    nepaliDateText: "Baisakh 24 to 25, 2084 BS",
    city: "Lalitpur",
    coverKey: "Patan Durbar Square",
    days: [
      {
        dayNumber: 1,
        date: "2027-05-07",
        title: "Ratharohan: placing the deity",
        place: "Patan Durbar Square",
        lat: PATAN.lat,
        lng: PATAN.lng,
        notes:
          "The image is installed in the chariot amid rituals. The chariot is then pulled through the old city over the following weeks; the Bhoto Jatra date is announced separately.",
      },
      {
        dayNumber: 2,
        date: "2027-05-08",
        title: "Chariot pulling begins",
        place: "Patan",
        lat: PATAN.lat,
        lng: PATAN.lng,
        notes:
          "Crowds follow the chariot through Patan's narrow streets. Expect delays and busy lanes.",
      },
    ],
  },
  oneDay(
    "Eid al-Adha 2027",
    "ईद उल अजहा २०२७",
    "Edul Aajha, the Feast of the Sacrifice. Muslims offer prayers, sacrifice animals and share meat with family, neighbours and the poor.",
    "2027-05-16",
    "Jestha 2, 2084 BS",
    "Kathmandu",
    {
      title: "Eid al-Adha prayers",
      place: "Mosques across Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "The date depends on the moon. Morning prayers are followed by qurbani and community meals.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Buddha Jayanti 2027",
    "बुद्ध जयन्ती २०२७",
    "Buddha Purnima, marking the birth, enlightenment and passing of the Buddha. Lumbini, Boudhanath and Swayambhunath host prayers, processions and candlelit circumambulation.",
    "2027-05-20",
    "Jestha 6, 2084 BS",
    "Lumbini",
    {
      title: "Buddha Jayanti",
      place: "Lumbini, Boudhanath and Swayambhunath",
      lat: LUMBINI.lat,
      lng: LUMBINI.lng,
      notes:
        "Lumbini hosts the largest official programme. In Kathmandu, butter lamps and processions circle Boudhanath and Swayambhunath.",
    },
    "Boudhanath Stupa",
  ),
  oneDay(
    "Ubhauli Parva 2027",
    "उभौली पर्व २०२७",
    "Kirat festival marking the migration of people and animals up to the high pastures for summer. Sakela dances and ancestral rituals are held in the eastern hills.",
    "2027-05-20",
    "Jestha 6, 2084 BS",
    "Kathmandu",
    {
      title: "Ubhauli Sakela",
      place: "Kirat communities, eastern Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Sakela dance troupes perform at community grounds. The main Kathmandu programme is usually held at the Sakela ground in Budhanilkantha.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Sithi Nakha 2027",
    "सिथि नखः २०२७",
    "Newar festival dedicated to Kumar Kartikeya. Families clean wells, ponds and water sources before the monsoon, and prepare special foods.",
    "2027-06-10",
    "Jestha 27, 2084 BS",
    "Kathmandu",
    {
      title: "Sithi Nakha",
      place: "Kathmandu Valley",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Community groups clean wells and hiti (water spouts). The day is a reminder of water stewardship in the valley.",
    },
    "Patan Durbar Square",
  ),
  oneDay(
    "Jya Punhi / Panauti Jatra 2027",
    "ज्या: पुन्हि / पनौती जात्रा २०२७",
    "Jya Punhi, the full moon of Ashadh, and the Panauti Jatra. The festival includes chariot processions, masked dances and rituals at the Indreshwar Mahadev temple.",
    "2027-06-18",
    "Ashadh 3, 2084 BS",
    "Panauti",
    {
      title: "Panauti Jatra",
      place: "Panauti, Kavre",
      lat: PANAUTI.lat,
      lng: PANAUTI.lng,
      notes:
        "The historic town holds chariot processions and Newar cultural performances. The confluence of the Roshi and Punyamata rivers is central to the rituals.",
    },
    "Bhaktapur Durbar Square",
  ),
  oneDay(
    "Janai Purnima 2027",
    "जनै पूर्णिमा २०२७",
    "Raksha Bandhan and the sacred-thread festival. Hindu men change their janai, families tie rakhi, and pilgrims bathe at Gosainkunda and Pashupatinath.",
    "2027-07-17",
    "Shrawan 32, 2084 BS",
    "Kathmandu",
    {
      title: "Janai Purnima",
      place: "Pashupatinath and Gosainkunda",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "Pashupatinath is crowded with devotees changing sacred threads. The Gosainkunda pilgrimage is a longer high-altitude journey; check conditions.",
    },
    "Pashupatinath Temple",
  ),
  oneDay(
    "Nag Panchami 2027",
    "नाग पञ्चमी २०२७",
    "Worship of the serpent deities (nagas). Families paste images of nagas above their doors and offer milk, rice and flowers for protection from snakes and drought.",
    "2027-08-06",
    "Shrawan 21, 2084 BS",
    "Kathmandu",
    {
      title: "Nag Panchami",
      place: "Kathmandu Valley and across Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Nagpokhari, Taudaha and other naga shrines hold pujas. Look for the painted naga posters above doorways in the old city.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Gai Jatra 2027",
    "गाईजात्रा २०२७",
    "The cow festival, a Newar remembrance of those who died in the past year. Families lead a cow (or a child dressed as one) through the streets, and satirical street theatre fills the old city.",
    "2027-08-18",
    "Bhadra 1, 2084 BS",
    "Kathmandu",
    {
      title: "Gai Jatra procession",
      place: "Kathmandu Durbar Square and old city",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Satirical performances take place in Kathmandu, Patan and Bhaktapur. The day is both mournful and comic; be respectful.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Krishna Janmashtami 2027",
    "कृष्ण जन्माष्टमी २०२७",
    "Birthday of Krishna, celebrated with fasting, bhajan and midnight worship. Patan's Krishna Mandir draws large crowds.",
    "2027-08-25",
    "Bhadra 8, 2084 BS",
    "Lalitpur",
    {
      title: "Krishna Janmashtami",
      place: "Krishna Mandir, Patan",
      lat: PATAN.lat,
      lng: PATAN.lng,
      notes:
        "Devotees fast through the day and gather at Krishna temples at midnight. Patan Durbar Square is extremely crowded.",
    },
    "Patan Durbar Square",
  ),
  oneDay(
    "Gaura Parva 2027",
    "गौरा पर्व २०२७",
    "A festival of the far-western hills celebrating the goddess Gauri and the harvest. Women fast, sing deuda songs and perform the Gaura dance.",
    "2027-08-25",
    "Bhadra 8, 2084 BS",
    "Kathmandu",
    {
      title: "Gaura Parva",
      place: "Far-western Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Kailali, Kanchanpur, Doti and Bajhang host the main celebrations. Communities in Kathmandu also hold Gaura programmes.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Kushe Aunsi 2027",
    "कुशे औंसी २०२७",
    "Father's Day (Buba ko Mukh Herne Din). Families honour their fathers with gifts and a special meal, and visit Shiva temples to offer kushe (Japanese mugwort).",
    "2027-08-31",
    "Bhadra 14, 2084 BS",
    "Kathmandu",
    {
      title: "Kushe Aunsi",
      place: "Pashupatinath and family homes",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "Shiva temples are busy with worshippers offering kushe. Families gather for a meal and give gifts to fathers.",
    },
    "Pashupatinath Temple",
  ),
  oneDay(
    "Haritalika Teej 2027",
    "हरितालिका तीज २०२७",
    "A women's festival of fasting, prayer and dancing. Women wear red, visit Pashupatinath and other Shiva temples, and pray for the wellbeing of their husbands and families.",
    "2027-09-03",
    "Bhadra 17, 2084 BS",
    "Kathmandu",
    {
      title: "Teej",
      place: "Pashupatinath Temple",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "Pashupatinath is packed from early morning. Women fast, sing Teej songs and dance; respect the crowds and the religious atmosphere.",
    },
    "Pashupatinath Temple",
  ),
  oneDay(
    "Ganesh Chaturthi 2027",
    "गणेश चतुर्थी २०२७",
    "Birthday of Ganesh. Devotees offer durva grass and modak at Ganesh temples, and the day marks the start of many public celebrations.",
    "2027-09-04",
    "Bhadra 18, 2084 BS",
    "Kathmandu",
    {
      title: "Ganesh Chaturthi",
      place: "Ganesh temples, Kathmandu Valley",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Chabahil, Bhaktapur and Patan's Ganesh temples hold special pujas. Look for the small street shrines decorated with marigolds.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Rishi Panchami 2027",
    "ऋषि पञ्चमी २०२७",
    "A day to honour the seven sages. Women observe rituals and bathe in sacred rivers; the day follows Teej.",
    "2027-09-05",
    "Bhadra 19, 2084 BS",
    "Kathmandu",
    {
      title: "Rishi Panchami",
      place: "Pashupatinath and river ghats",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "Women perform rituals at Pashupatinath and other Shiva temples. The observances are quieter than Teej.",
    },
    "Pashupatinath Temple",
  ),
  {
    name: "Indra Jatra 2027",
    nameNe: "इन्द्रजात्रा २०२७",
    description:
      "Kathmandu's great street festival (Yenya Punhi). The Yosin pole with Indra's banner is raised at Basantapur, the living goddess Kumari, Ganesh and Bhairav are pulled in chariots through the old city, and masked Lakhey dances are performed in the evenings.",
    startDate: "2027-09-14",
    endDate: "2027-09-21",
    nepaliDateText: "Bhadra 28 to Ashwin 5, 2084 BS",
    city: "Kathmandu",
    coverKey: "Indra Jatra 2026",
    days: [
      {
        dayNumber: 1,
        date: "2027-09-14",
        title: "Yosin Thanegu: pole raising",
        place: "Hanuman Dhoka, Basantapur",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The festival opens when the ceremonial Yosin pole with Indra's banner is raised in front of Hanuman Dhoka. Expect crowds around Basantapur.",
      },
      {
        dayNumber: 3,
        date: "2027-09-16",
        title: "Kwaneya: first chariot procession",
        place: "Basantapur, Maru, Jaisidewal, Lagan",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The chariots of Kumari, Ganesh and Bhairav are pulled through the lower part of the old city. Expect large crowds and closed streets along the route.",
      },
      {
        dayNumber: 4,
        date: "2027-09-17",
        title: "Thaneya: second chariot procession",
        place: "Basantapur, Asan, Kel Tol, Indra Chowk",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The uptown route runs through Asan and Indra Chowk and returns to Basantapur. Expect large crowds and closed streets along the route.",
      },
      {
        dayNumber: 7,
        date: "2027-09-20",
        title: "Nanichaya: final chariot procession",
        place: "Basantapur, Kilagal, Bhedasing, Indra Chowk",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The midtown route, with the chariots pulled by women. After the chariots return to Basantapur the Yosin pole is lowered to close the festival.",
      },
      {
        dayNumber: 8,
        date: "2027-09-21",
        title: "Yosin pole lowering",
        place: "Hanuman Dhoka, Basantapur",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "The closing ritual marks the end of Indra Jatra. Timings follow the local calendar and can shift by a day.",
      },
    ],
  },
  oneDay(
    "Jitiya Parva 2027",
    "जितिया पर्व २०२७",
    "A women's fasting festival observed in the Terai and eastern hills for the wellbeing of sons and family. Mothers keep a strict fast and break it after worship.",
    "2027-09-23",
    "Ashwin 6, 2084 BS",
    "Janakpur",
    {
      title: "Jitiya",
      place: "Terai and eastern Nepal",
      lat: JANAKPUR.lat,
      lng: JANAKPUR.lng,
      notes:
        "The rituals are observed especially by Maithili, Bhojpuri and Tharu women. Community gatherings and fairs are held in the Terai.",
    },
    "Patan Durbar Square",
  ),
  {
    name: "Dashain 2027",
    nameNe: "दशैं २०२७",
    description:
      "Nepal's biggest festival, honouring the goddess Durga. Families gather for tika and jamara on Vijaya Dashami, and the main public rituals take place around the Durbar temples in Kathmandu. Small differences exist between published calendars, so confirm the exact days locally.",
    startDate: "2027-09-30",
    endDate: "2027-10-15",
    nepaliDateText: "Ashwin 13 to 28, 2084 BS",
    city: "Kathmandu",
    coverKey: "Dashain 2026",
    days: [
      {
        dayNumber: 1,
        date: "2027-09-30",
        title: "Ghatasthapana",
        place: "Homes and Durga temples across the valley",
        notes:
          "The festival begins. Jamara (barley seeds) is sown in a sacred vessel at home and tended through the festival.",
      },
      {
        dayNumber: 7,
        date: "2027-10-06",
        title: "Fulpati",
        place: "Hanuman Dhoka, Kathmandu Durbar Square",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "A procession of sacred flowers and plants arrives at Hanuman Dhoka. The public holiday period starts on this day. Expect crowds and traffic changes near the Durbar Square.",
      },
      {
        dayNumber: 8,
        date: "2027-10-07",
        title: "Maha Ashtami",
        place: "Hanuman Dhoka and Durga temples",
        lat: BASANTAPUR.lat,
        lng: BASANTAPUR.lng,
        notes:
          "Special worship of Goddess Durga. Traditional rituals at the Durbar temples include animal sacrifice, and many families now use symbolic offerings instead. Visitors should be respectful and ask before photographing.",
      },
      {
        dayNumber: 9,
        date: "2027-10-09",
        title: "Maha Navami",
        place: "Durbar temples and homes",
        notes:
          "The ninth day of worship. Families also honour vehicles, tools and machines. Many shops and offices close.",
      },
      {
        dayNumber: 10,
        date: "2027-10-10",
        title: "Vijaya Dashami: tika",
        place: "Family homes",
        notes:
          "The main day of Dashain, when elders give tika and jamara. Check the latest announcement for the auspicious time (sait).",
      },
      {
        dayNumber: 15,
        date: "2027-10-15",
        title: "Kojagrat Purnima",
        place: "Homes",
        notes: "The full-moon night that closes the festival.",
      },
    ],
  },
  {
    name: "Tihar 2027",
    nameNe: "तिहार २०२७",
    description:
      "Tihar (Deepawali), the five-day festival of lights. Crows, dogs, cows and oxen are honoured, Laxmi is welcomed with lamps and rangoli, and siblings exchange tika on Bhai Tika.",
    startDate: "2027-10-27",
    endDate: "2027-10-31",
    nepaliDateText: "Kartik 10 to 14, 2084 BS",
    city: "Kathmandu",
    coverKey: "Kathmandu Durbar Square (Hanuman Dhoka)",
    days: [
      {
        dayNumber: 1,
        date: "2027-10-27",
        title: "Kag Tihar",
        place: "Homes",
        notes:
          "Crows are offered food on rooftops and in courtyards. The five-day festival begins.",
      },
      {
        dayNumber: 2,
        date: "2027-10-28",
        title: "Kukur Tihar",
        place: "Homes and streets",
        notes:
          "Dogs are garlanded, given tika and fed treats for their loyalty. Community dog-adoption events are common.",
      },
      {
        dayNumber: 3,
        date: "2027-10-29",
        title: "Laxmi Puja and Gai Tihar",
        place: "Homes and courtyards",
        notes:
          "Homes are cleaned and decorated with rangoli, oil lamps and footprints leading to the door for Laxmi. Cows are worshipped during the day.",
      },
      {
        dayNumber: 4,
        date: "2027-10-30",
        title: "Mha Puja and Nepal Sambat New Year",
        place: "Kathmandu Valley",
        notes:
          "Newar families perform Mha Puja for the self and welcome Nepal Sambat 1148. Cultural processions are held in the old city.",
      },
      {
        dayNumber: 5,
        date: "2027-10-31",
        title: "Bhai Tika",
        place: "Family homes",
        notes:
          "Sisters apply tika to their brothers and pray for long life. The rituals follow the auspicious time announced for the day.",
      },
    ],
  },
  oneDay(
    "Chhath Parva 2027",
    "छठ पर्व २०२७",
    "Chhath Parva, the Terai's great sun festival. Devotees fast for 36 hours and offer arghya to the setting and rising sun at riverbanks and ponds.",
    "2027-11-04",
    "Kartik 18, 2084 BS",
    "Kathmandu",
    {
      title: "Chhath arghya",
      place: "Bagmati, Bishnumati and Terai river ghats",
      lat: PASHUPATI.lat,
      lng: PASHUPATI.lng,
      notes:
        "The main ritual is at sunset and the following sunrise. Kathmandu's ghats and ponds are decorated; expect crowds and traffic diversions.",
    },
    "Pashupatinath Temple",
  ),
  oneDay(
    "Guru Nanak Jayanti 2027",
    "गुरु नानक जयन्ती २०२७",
    "Birthday of Guru Nanak, founder of Sikhism. Sikhs hold akhand path, kirtan and community meals at gurdwaras.",
    "2027-11-14",
    "Kartik 28, 2084 BS",
    "Kathmandu",
    {
      title: "Guru Nanak Jayanti",
      place: "Gurdwaras across Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "The main programme is at the Gurdwara in Kathmandu. Langar (community meal) is open to all.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Yomari Punhi 2027",
    "योमरी पुन्ही २०२७",
    "Newar harvest festival on the full moon of Mangsir. Families steam yomari, rice-flour dumplings filled with jaggery and sesame, and offer the first harvest to the household deity.",
    "2027-12-13",
    "Mangsir 27, 2084 BS",
    "Kathmandu",
    {
      title: "Yomari Punhi",
      place: "Kathmandu Valley",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Newar households prepare yomari and open the festival with offerings at the family shrine. Community feasts and cultural programmes run in the evening.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Udhauli Parva 2027",
    "उधौली पर्व २०२७",
    "Kirat festival marking the migration of people and animals down to the warm lowlands for winter. Sakela dances, traditional drums and ancestral rituals are held in the eastern hills and Kathmandu.",
    "2027-12-13",
    "Mangsir 27, 2084 BS",
    "Kathmandu",
    {
      title: "Udhauli Sakela",
      place: "Kirat communities, eastern Nepal and Kathmandu",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Sakela dance troupes perform in traditional dress. The main public celebrations are at Sakela grounds in Khotang, Bhojpur and Kathmandu.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Christmas 2027",
    "क्रिसमस २०२७",
    "Christian celebration of the birth of Jesus. Churches across Nepal hold midnight services, carols and community meals, and the day is a public holiday.",
    "2027-12-25",
    "Poush 9, 2084 BS",
    "Kathmandu",
    {
      title: "Christmas mass",
      place: "Churches across Nepal",
      lat: BASANTAPUR.lat,
      lng: BASANTAPUR.lng,
      notes:
        "Midnight and morning services are held in Kathmandu, Pokhara and other cities. Many businesses close for the public holiday.",
    },
    "Kathmandu Durbar Square (Hanuman Dhoka)",
  ),
  oneDay(
    "Tamu Lhosar 2027",
    "तमु ल्होसार २०२७",
    "Gurung New Year. Families gather for feasts, wear traditional dress and perform the Ghatu and Chudka dances; the day is a public holiday.",
    "2027-12-30",
    "Poush 14, 2084 BS",
    "Kathmandu",
    {
      title: "Tamu Lhosar celebrations",
      place: "Gurung communities, Kathmandu and Pokhara",
      lat: SWAYAMBHUNATH.lat,
      lng: SWAYAMBHUNATH.lng,
      notes:
        "Community programmes and dances are held at Tamu settlements and in Kathmandu. The date follows the Gurung calendar.",
    },
    "Swayambhunath Stupa",
  ),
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
      const coverUrl =
        heritageImageForEvent(seed.name) ??
        (seed.coverKey
          ? heritageImageForEvent(seed.coverKey) ??
            heritageImageForSite(seed.coverKey)
          : null) ??
        undefined;
      await ctx.db.insert("events", {
        id: eventId,
        name: seed.name,
        nameNe: seed.nameNe,
        description: seed.description,
        startDate: parseDay(seed.startDate),
        endDate: parseDay(seed.endDate),
        nepaliDateText: seed.nepaliDateText,
        city: seed.city,
        coverUrl,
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
