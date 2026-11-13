import { z } from 'zod';
import { ALLOWED_IMAGE_TYPES, MAX_UPLOAD_BYTES } from '../../config/constants';

export const uploadSchema = z
  .object({
    fileName: z.string().trim().min(1).max(200),
    contentType: z.enum(ALLOWED_IMAGE_TYPES),
    sizeBytes: z.number().int().positive().max(MAX_UPLOAD_BYTES),
  })
  .strict();
