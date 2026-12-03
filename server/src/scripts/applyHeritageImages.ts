import { prisma } from '../db/prisma';
import {
  heritageImageForEvent,
  heritageImageForSite,
  heritageImageForTrek,
} from '../common/data/heritage-images';

/**
 * Fills missing photos for seeded heritage content without touching rows that
 * already have an editor-managed image.
 *
 * Usage:
 *   npm run images:apply            # dry run, prints the planned changes
 *   npm run images:apply -- --apply # writes the changes
 *
 * Site photos are only added when a site has no photos. Event and route covers
 * are only added when cover_url is null, so a real upload always wins.
 */
async function main() {
  const apply = process.argv.includes('--apply');
  const [sites, events, routes] = await Promise.all([
    prisma.site.findMany({
      orderBy: { id: 'asc' },
      include: { photos: { select: { id: true }, take: 1 } },
    }),
    prisma.event.findMany({ orderBy: { id: 'asc' } }),
    prisma.route.findMany({ orderBy: { id: 'asc' } }),
  ]);

  const siteUpdates = sites.flatMap((site) => {
    if (site.photos.length > 0) return [];
    const url = heritageImageForSite(site.name);
    return url ? [{ site, url }] : [];
  });
  const eventUpdates = events.flatMap((event) => {
    if (event.coverUrl) return [];
    const url = heritageImageForEvent(event.name);
    return url ? [{ event, url }] : [];
  });
  const routeUpdates = routes.flatMap((route) => {
    if (route.coverUrl) return [];
    const url = heritageImageForTrek(route.name);
    return url ? [{ route, url }] : [];
  });

  console.log(
    `${apply ? 'Applying' : 'Dry run:'} ${siteUpdates.length} site photo(s), ` +
      `${eventUpdates.length} event cover(s), ${routeUpdates.length} route cover(s).`,
  );
  for (const { site, url } of siteUpdates) console.log(`site ${site.id}: ${site.name} -> ${url}`);
  for (const { event, url } of eventUpdates) {
    console.log(`event ${event.id}: ${event.name} -> ${url}`);
  }
  for (const { route, url } of routeUpdates) {
    console.log(`route ${route.id}: ${route.name} -> ${url}`);
  }

  if (!apply || (!siteUpdates.length && !eventUpdates.length && !routeUpdates.length)) {
    return;
  }

  await prisma.$transaction(async (tx) => {
    for (const { site, url } of siteUpdates) {
      await tx.sitePhoto.create({
        data: { siteId: site.id, url, sortOrder: 0 },
      });
    }
    for (const { event, url } of eventUpdates) {
      await tx.event.update({ where: { id: event.id }, data: { coverUrl: url } });
    }
    for (const { route, url } of routeUpdates) {
      await tx.route.update({ where: { id: route.id }, data: { coverUrl: url } });
    }
  });
  console.log('Done.');
}

main()
  .catch((error) => {
    console.error('Failed to apply heritage images:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
