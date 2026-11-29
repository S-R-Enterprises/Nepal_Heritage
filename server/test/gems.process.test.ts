import { describe, expect, it } from 'vitest';
import sharp from 'sharp';
import {
  PROCESSED_GEM_MAX_DIMENSION,
  buildProcessedGemPhoto,
} from '../src/jobs/processGem';

async function solidJpeg(width: number, height: number, orientation?: number) {
  const image = sharp({
    create: { width, height, channels: 3, background: '#336699' },
  });
  if (orientation) image.withMetadata({ orientation });
  return image.jpeg().toBuffer();
}

describe('buildProcessedGemPhoto', () => {
  it('auto-orients the photo and strips EXIF metadata', async () => {
    const source = await solidJpeg(40, 20, 6);
    const processed = await buildProcessedGemPhoto(source);

    expect(processed.width).toBe(20);
    expect(processed.height).toBe(40);

    const metadata = await sharp(processed.bytes).metadata();
    expect(metadata.exif).toBeUndefined();
    expect(metadata.orientation ?? 1).toBe(1);
  });

  it('resizes oversized photos to at most 1600 px on the long edge', async () => {
    const source = await solidJpeg(2000, 1000);
    const processed = await buildProcessedGemPhoto(source);

    expect(Math.max(processed.width, processed.height)).toBe(PROCESSED_GEM_MAX_DIMENSION);
    expect(processed.width).toBe(1600);
    expect(processed.height).toBe(800);
  });

  it('rejects bytes that are not a decodable image', async () => {
    await expect(buildProcessedGemPhoto(Buffer.from('not an image'))).rejects.toThrow();
  });
});
