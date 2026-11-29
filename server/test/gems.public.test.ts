import { describe, expect, it } from 'vitest';
import {
  isSensitiveGem,
  mapGem,
  publicCoordinate,
  publicPhotos,
} from '../src/modules/gems/gems.service';

const INCOMING_KEY = 'gems/incoming/7/uuid/1-photo.jpg';
const READY_KEY = 'gems/processed/12/clean.jpg';

function photo(
  id: number,
  storageKey: string | null,
  status: string | null,
  url = storageKey ?? `https://cdn.example.com/legacy-${id}.jpg`,
) {
  return { id: BigInt(id), url, storageKey, status };
}

function gem(overrides: Record<string, unknown> = {}) {
  return {
    id: 12n,
    name: 'Hillside shrine',
    description: 'A small shrine above the valley.',
    category: 'temple',
    latitude: 27.71723,
    longitude: 85.32409,
    status: 'approved',
    reviewNote: null,
    createdAt: new Date('2026-11-19T12:00:00.000Z'),
    clientUuid: '11111111-2222-4333-8444-555555555555',
    flags: [] as string[],
    publishedAt: new Date('2026-11-20T12:00:00.000Z'),
    isSacred: false,
    photos: [
      photo(1, INCOMING_KEY, 'incoming', INCOMING_KEY),
      photo(2, READY_KEY, 'ready', 'https://cdn.example.com/clean.jpg'),
    ],
    submitter: { id: 7n, name: 'Sita', nickname: null },
    ...overrides,
  };
}

describe('publicPhotos', () => {
  it('never exposes a private incoming object as a public URL', () => {
    const result = publicPhotos([
      photo(1, INCOMING_KEY, 'incoming', INCOMING_KEY),
      photo(2, READY_KEY, 'ready', 'https://cdn.example.com/clean.jpg'),
    ]);

    expect(result).toEqual([
      { id: 2n, url: 'https://cdn.example.com/clean.jpg' },
    ]);
    expect(result.some((item) => item.url.includes('gems/incoming'))).toBe(false);
  });

  it('keeps legacy rows that have no storage key', () => {
    const legacy = photo(3, null, null, 'https://cdn.example.com/legacy.jpg');
    expect(publicPhotos([legacy])).toEqual([{ id: 3n, url: legacy.url }]);
  });

  it('hides a camera photo that is still processing or rejected', () => {
    const result = publicPhotos([
      photo(1, INCOMING_KEY, 'incoming', INCOMING_KEY),
      photo(2, 'gems/processed/12/x.jpg', 'rejected', 'https://cdn.example.com/x.jpg'),
      photo(3, READY_KEY, 'ready', 'https://cdn.example.com/clean.jpg'),
    ]);
    expect(result.map((item) => item.id)).toEqual([3n]);
  });
});

describe('isSensitiveGem', () => {
  it('recognises both the editor switch and the server flag', () => {
    expect(isSensitiveGem({ isSacred: true })).toBe(true);
    expect(isSensitiveGem({ flags: ['sacred_or_private'] })).toBe(true);
    expect(isSensitiveGem({ isSacred: false, flags: ['low_accuracy'] })).toBe(false);
  });
});

describe('mapGem', () => {
  it('rounds the public pin of a sacred or private gem', () => {
    const mapped = mapGem(gem({ isSacred: true }));
    expect(mapped.latitude).toBe(27.717);
    expect(mapped.longitude).toBe(85.324);
    expect(publicCoordinate(27.71723)).toBe(27.717);
  });

  it('keeps the exact pin for an ordinary gem', () => {
    const mapped = mapGem(gem());
    expect(mapped.latitude).toBe(27.71723);
    expect(mapped.longitude).toBe(85.32409);
  });

  it('only exposes the processed photo in a public response', () => {
    const mapped = mapGem(gem());
    expect(mapped.photos).toEqual([
      { id: 2n, url: 'https://cdn.example.com/clean.jpg' },
    ]);
  });

  it('lets an owner or editor see pending photos and the exact pin', () => {
    const mapped = mapGem(
      gem({ flags: ['sacred_or_private'] }),
      { includePendingPhotos: true, roundSensitiveCoordinates: false },
    );
    expect(mapped.photos.map((item) => item.id)).toEqual([1n, 2n]);
    expect(mapped.latitude).toBe(27.71723);
    expect(mapped.longitude).toBe(85.32409);
  });

  it('carries the local uuid and flags for offline status chips', () => {
    const mapped = mapGem(gem({ flags: ['near_duplicate'] }));
    expect(mapped.localUuid).toBe('11111111-2222-4333-8444-555555555555');
    expect(mapped.flags).toEqual(['near_duplicate']);
    expect(mapped.publishedAt).toEqual(new Date('2026-11-20T12:00:00.000Z'));
  });
});
