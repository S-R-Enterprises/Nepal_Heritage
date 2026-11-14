import { describe, expect, it } from 'vitest';
import {
  awardsGemXp,
  blocksLastAdmin,
  canRefundBooking,
} from '../src/modules/admin/admin.rules';
import { canManageSite } from '../src/modules/operator/operator.rules';

describe('canManageSite', () => {
  it('lets an admin manage any site', () => {
    expect(canManageSite('admin', [], 42n)).toBe(true);
  });

  it('lets an operator manage only assigned sites', () => {
    expect(canManageSite('operator', [1n, 7n], 7n)).toBe(true);
    expect(canManageSite('operator', [1n, 7n], 8n)).toBe(false);
    expect(canManageSite('operator', [], 1n)).toBe(false);
  });

  it('never grants a traveler site access', () => {
    expect(canManageSite('traveler', [1n], 1n)).toBe(false);
  });
});

describe('canRefundBooking', () => {
  it('refunds only a paid booking', () => {
    expect(canRefundBooking('paid')).toBe(true);
    expect(canRefundBooking('pending')).toBe(false);
    expect(canRefundBooking('cancelled')).toBe(false);
    expect(canRefundBooking('expired')).toBe(false);
    expect(canRefundBooking('refunded')).toBe(false);
  });
});

describe('awardsGemXp', () => {
  it('pays XP when a gem is first approved', () => {
    expect(awardsGemXp('pending', 'approved')).toBe(true);
    expect(awardsGemXp('needs_changes', 'approved')).toBe(true);
  });

  it('does not pay XP twice or for a rejection', () => {
    expect(awardsGemXp('approved', 'approved')).toBe(false);
    expect(awardsGemXp('pending', 'rejected')).toBe(false);
    expect(awardsGemXp('pending', 'needs_changes')).toBe(false);
  });
});

describe('blocksLastAdmin', () => {
  it('protects the final admin from demotion', () => {
    expect(blocksLastAdmin('admin', 'traveler', 1)).toBe(true);
    expect(blocksLastAdmin('admin', 'operator', 1)).toBe(true);
  });

  it('allows demotion when another admin remains', () => {
    expect(blocksLastAdmin('admin', 'traveler', 2)).toBe(false);
  });

  it('does not block non-admin changes', () => {
    expect(blocksLastAdmin('operator', 'traveler', 1)).toBe(false);
    expect(blocksLastAdmin('admin', 'admin', 1)).toBe(false);
  });
});
