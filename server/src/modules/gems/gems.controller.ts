import type { Request, Response } from 'express';
import type { z } from 'zod';
import { asyncHandler } from '../../common/utils/asyncHandler';
import { parsePagination } from '../../common/utils/pagination';
import { badRequest, unauthorized } from '../../common/errors/AppError';
import { makeGemUploadSlots } from '../uploads/uploads.service';
import {
  createGem,
  createIdempotentGem,
  deleteOwnPendingGem,
  getGem,
  listGems,
  mineGems,
  myGems,
} from './gems.service';
import type { CreateGemInput, gemListQuery } from './gems.schemas';

function requireUser(req: Request) {
  if (!req.user) throw unauthorized('UNAUTHENTICATED', 'Sign in to continue.');
  return req.user;
}

export const gems = asyncHandler(async (req: Request, res: Response) => {
  const pagination = parsePagination(req);
  res.json(await listGems(req.query as unknown as z.infer<typeof gemListQuery>, pagination));
});

export const gemDetail = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({ data: await getGem(req.params.id as unknown as bigint, user) });
});

/** POST /gems/uploads: short-lived, private PUT slots for one local UUID. */
export const gemUploadSlots = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const uploads = await makeGemUploadSlots(user.id, req.body);
  res.json({ data: { uploads }, uploads });
});

export const submitGem = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const body = req.body as CreateGemInput;

  if (body.localUuid) {
    const key = req.header('Idempotency-Key');
    if (!key || key !== body.localUuid) {
      throw badRequest('IDEMPOTENCY_MISMATCH', 'Idempotency-Key must equal localUuid.');
    }
    const result = await createIdempotentGem(user.id, body, key);
    const payload = { id: result.id, status: result.status };
    // Top-level id/status are kept for clients generated from the guide;
    // data.id is the repository's existing envelope.
    res.status(result.created ? 201 : 409).json({ data: payload, ...payload });
    return;
  }

  // Legacy manual form: keep the original 201 + full gem response.
  res.status(201).json({ data: await createGem(user.id, body) });
});

/** GET /gems/mine: status/flags for offline queue reconciliation. */
export const mineGemList = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const items = await mineGems(user.id);
  res.json({ data: items, items });
});

export const myGemList = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  res.json({ data: await myGems(user.id) });
});

/** DELETE /gems/:id: withdraw a gem that is still awaiting review. */
export const withdrawGem = asyncHandler(async (req: Request, res: Response) => {
  const user = requireUser(req);
  const result = await deleteOwnPendingGem(
    user,
    req.params.id as unknown as bigint,
  );
  res.json({ data: result, ...result });
});
