// GENERATED FILE - do not edit by hand.
// Source: tools/heritage_images.json
// Regenerate: python tools/generate_heritage_images.py

const SITE_IMAGES: Record<string, string> = {
  'Patan Durbar Square': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/d53707f5-19bf-4876-86f9-a2a872c07823',
  'Kathmandu Durbar Square (Hanuman Dhoka)': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/9dfc1fe9-b883-42bf-abd4-310b7dcb5ac7',
  'Bhaktapur Durbar Square': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/3e1c6ec2-95cf-473d-b2e0-7c40e3db2a1c',
  'Swayambhunath Stupa': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/739ea231-8e09-4e22-a885-cfbd429d87fe',
  'Boudhanath Stupa': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/8c0ec087-3cae-4944-895e-868fcb3a9c8b',
  'Pashupatinath Temple': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/1c07b4db-974f-4bbe-bc58-09295cb646ba',
  'Changu Narayan Temple': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/ccbeac2a-d355-458a-9e88-c7d6aa569b38',
};

const EVENT_IMAGES: Record<string, string> = {
  'Indra Jatra 2026': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/415da682-231b-4f1b-a469-d0738af36815',
  'Dashain 2026': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/f221a6b9-5a72-4577-b099-22cbc2eec617',
};

const TREK_IMAGES: Record<string, string> = {
  'Shivapuri Day Hike': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/b514213c-ddbd-4184-8165-e63bd56b3a07',
  'Nagarkot to Changu Narayan Hike': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/312e515d-28ae-4331-90e0-b7281adcb6bc',
  'Ghorepani Poon Hill Trek': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/656915c1-4a8a-41f5-8bdc-b58c296417ac',
  'Langtang Valley Trek': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/29069777-f938-45e8-84ab-23c91436af76',
  'Annapurna Base Camp Trek': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/9fe5c860-e27b-4835-9dd0-16c58be95697',
  'Everest Base Camp Trek': 'https://grateful-opossum-376.ap-southeast-2.convex.cloud/api/storage/214a33df-7134-4d06-bfa7-6a6f3ad507e5',
};

export function heritageImageForSite(name: string): string | null {
  return SITE_IMAGES[name] ?? null;
}

export function heritageImageForEvent(name: string): string | null {
  return EVENT_IMAGES[name] ?? null;
}

export function heritageImageForTrek(name: string): string | null {
  return TREK_IMAGES[name] ?? null;
}
