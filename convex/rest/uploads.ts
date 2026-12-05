import { ok } from "../lib/errors";
import { requireUser } from "../lib/auth";
import { randomHex } from "../lib/crypto";
import { asObject, assertKeys, reqNumber, reqString } from "../lib/validate";
import type { MutationHandler } from "./types";

/**
 * POST /uploads
 *
 * The old API minted S3 PUT URLs. Convex storage does not accept presigned
 * PUTs, so clients should send bytes to `/upload` (see convex/http.ts). This
 * endpoint keeps the old success shape and points at the equivalent Convex
 * URL, which is useful for older builds that still call it.
 */
export const createUploadUrl: MutationHandler = async ({ user, body }) => {
  const current = requireUser(user);
  const input = asObject(body);
  assertKeys(input, ["fileName", "contentType", "sizeBytes"]);
  const fileName = reqString(input.fileName, "fileName", 1, 200);
  const contentType = reqString(input.contentType, "contentType", 1, 100);
  reqNumber(input.sizeBytes, "sizeBytes", 1, 8 * 1024 * 1024);

  const site = (
    (globalThis as { process?: { env?: Record<string, string | undefined> } }).process?.env
      ?.CONVEX_SITE_URL ?? ""
  ).replace(/\/$/, "");
  const key = `gems/${current.id}/${randomHex(8)}`;

  return ok(
    {
      data: {
        uploadUrl: site ? `${site}/upload` : "/upload",
        method: "POST",
        key,
        publicUrl: "",
        expiresIn: 300,
        fileName,
        contentType,
        headers: { "Content-Type": contentType },
        note: "PUT bytes directly to POST /upload; the response contains the public url.",
      },
    },
    201,
  );
};
