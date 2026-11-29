/** A username is the one unambiguous public identifier used for friend requests. */
export const USERNAME_MIN_LENGTH = 3;
export const USERNAME_MAX_LENGTH = 24;

const USERNAME_PATTERN = /^[a-z0-9_.]+$/;

export function normalizeUsername(value: string): string | null {
  const cleaned = value.trim().toLowerCase().replace(/^@/, '');
  if (cleaned.length < USERNAME_MIN_LENGTH || cleaned.length > USERNAME_MAX_LENGTH) return null;
  return USERNAME_PATTERN.test(cleaned) ? cleaned : null;
}

/** Turns a name or email local part into a usable, lowercase username stem. */
export function usernameStem(value: string): string {
  const stem = value
    .normalize('NFKD')
    .replace(/\s+/g, '_')
    .replace(/[^a-zA-Z0-9_.]+/g, '')
    .replace(/[._]{2,}/g, '_')
    .replace(/^[._]+|[._]+$/g, '')
    .toLowerCase()
    .slice(0, USERNAME_MAX_LENGTH);
  return stem.length >= USERNAME_MIN_LENGTH
    ? stem
    : `traveller${stem}`.slice(0, USERNAME_MAX_LENGTH);
}

interface UsernameLookup {
  user: {
    findUnique(args: { where: { username: string } }): Promise<{ id: bigint } | null>;
  };
}

/** Finds an unused username, appending _2, _3, ... when the stem is taken. */
export async function uniqueUsername(
  tx: UsernameLookup,
  source: string,
  excludeId?: bigint,
): Promise<string> {
  const stem = usernameStem(source);
  let suffix = 1;
  while (suffix < 10000) {
    const tail = suffix === 1 ? '' : `_${suffix}`;
    const username = `${stem.slice(0, USERNAME_MAX_LENGTH - tail.length)}${tail}`;
    const taken = await tx.user.findUnique({ where: { username } });
    if (!taken || (excludeId !== undefined && taken.id === excludeId)) return username;
    suffix += 1;
  }
  throw new Error('Could not allocate a unique username.');
}
