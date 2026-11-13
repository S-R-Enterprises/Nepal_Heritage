import { z } from 'zod';

const ticketCategory = z.enum(['nepali', 'saarc', 'foreign']);

export const operatorSiteIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

export const operatorTicketTypeIdParams = z.object({
  id: z.coerce.bigint().positive(),
});

const siteFields = {
  name: z.string().trim().min(3).max(160),
  nameNe: z.string().trim().max(160).nullable(),
  description: z.string().trim().min(20).max(5000),
  descriptionNe: z.string().trim().max(5000).nullable(),
  address: z.string().trim().max(255).nullable(),
  active: z.boolean(),
};

export const updateOperatorSiteSchema = z
  .object({
    name: siteFields.name.optional(),
    nameNe: siteFields.nameNe.optional(),
    description: siteFields.description.optional(),
    descriptionNe: siteFields.descriptionNe.optional(),
    address: siteFields.address.optional(),
    active: siteFields.active.optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  });

const priceNpr = z.coerce.number().positive().max(1_000_000);

export const createTicketTypeSchema = z.object({
  name: z.string().trim().min(2).max(120),
  category: ticketCategory,
  priceNpr,
  dailyCapacity: z.coerce.number().int().positive().max(100_000).nullable().optional(),
  active: z.boolean().optional(),
});

export const updateTicketTypeSchema = z
  .object({
    name: z.string().trim().min(2).max(120).optional(),
    category: ticketCategory.optional(),
    priceNpr: priceNpr.optional(),
    dailyCapacity: z.coerce.number().int().positive().max(100_000).nullable().optional(),
    active: z.boolean().optional(),
  })
  .refine((value) => Object.keys(value).length > 0, {
    message: 'Send at least one field to update.',
  });

export const operatorScanQuery = z.object({
  page: z.coerce.number().int().positive().optional(),
  pageSize: z.coerce.number().int().positive().max(50).optional(),
  siteId: z.coerce.bigint().positive().optional(),
});

export type UpdateOperatorSiteInput = z.infer<typeof updateOperatorSiteSchema>;
export type CreateTicketTypeInput = z.infer<typeof createTicketTypeSchema>;
export type UpdateTicketTypeInput = z.infer<typeof updateTicketTypeSchema>;
export type OperatorScanQueryInput = z.infer<typeof operatorScanQuery>;
