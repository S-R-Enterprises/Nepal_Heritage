import { describe, expect, it } from 'vitest';
import type { Request } from 'express';
import { MAX_UPLOAD_BYTES, SAARC_COUNTRIES, ticketCategoryFor } from '../src/config/constants';
import { parsePagination } from '../src/common/utils/pagination';
import { uploadSchema } from '../src/modules/uploads/uploads.schemas';

function requestWith(query: Record<string, string>) {
  return { query } as unknown as Request;
}

describe('ticket category from profile country', () => {
  it('prices Nepal as the nepali category', () => {
    expect(ticketCategoryFor('NP')).toBe('nepali');
    expect(ticketCategoryFor('np')).toBe('nepali');
  });

  it('prices every SAARC country as the saarc category', () => {
    for (const code of SAARC_COUNTRIES) {
      expect(ticketCategoryFor(code)).toBe('saarc');
    }
  });

  it('prices other countries as foreign', () => {
    expect(ticketCategoryFor('US')).toBe('foreign');
    expect(ticketCategoryFor('GB')).toBe('foreign');
    expect(ticketCategoryFor('CN')).toBe('foreign');
  });

  it('falls back to foreign for empty or unknown values', () => {
    expect(ticketCategoryFor('')).toBe('foreign');
    expect(ticketCategoryFor('XX')).toBe('foreign');
  });
});

describe('pagination limits', () => {
  it('defaults to page 1 and the default page size', () => {
    expect(parsePagination(requestWith({}))).toEqual({
      page: 1,
      pageSize: 20,
      skip: 0,
      take: 20,
    });
  });

  it('caps pageSize at MAX_PAGE_SIZE', () => {
    const pagination = parsePagination(requestWith({ page: '3', pageSize: '500' }));
    expect(pagination.page).toBe(3);
    expect(pagination.pageSize).toBe(50);
    expect(pagination.take).toBe(50);
    expect(pagination.skip).toBe(100);
  });

  it('falls back to safe values for invalid input', () => {
    const pagination = parsePagination(requestWith({ page: '-2', pageSize: 'abc' }));
    expect(pagination.page).toBe(1);
    expect(pagination.pageSize).toBe(20);
  });
});

describe('upload presign validation', () => {
  it('accepts an allowed image within the size limit', () => {
    expect(
      uploadSchema.safeParse({
        fileName: 'durbar.jpg',
        contentType: 'image/jpeg',
        sizeBytes: 512 * 1024,
      }).success,
    ).toBe(true);
  });

  it('rejects oversized files and non-image content types', () => {
    expect(
      uploadSchema.safeParse({
        fileName: 'huge.jpg',
        contentType: 'image/jpeg',
        sizeBytes: MAX_UPLOAD_BYTES + 1,
      }).success,
    ).toBe(false);
    expect(
      uploadSchema.safeParse({
        fileName: 'notes.pdf',
        contentType: 'application/pdf',
        sizeBytes: 1024,
      }).success,
    ).toBe(false);
  });
});
