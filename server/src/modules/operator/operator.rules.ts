/**
 * Admins may manage every site. An operator may manage only the sites assigned
 * in operator_sites; the database still enforces the same rule on every write.
 */
export function canManageSite(
  role: string,
  ownedSiteIds: readonly bigint[],
  siteId: bigint,
): boolean {
  return (
    role === 'admin' ||
    (role === 'operator' && ownedSiteIds.some((id) => id === siteId))
  );
}
