import { mkdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { prisma } from '../db/prisma';

/**
 * Exports the Postgres data as Convex-importable JSONL, one file per table.
 *
 * Usage (from `server/`):
 *   npm run convex:export -- ../convex-import
 *
 * Then import each file into the Convex deployment:
 *   npx convex import --table users ../convex-import/users.jsonl
 *
 * Prisma already returns camelCase field names (the `@map` annotations only
 * rename the physical columns), so the only conversions needed are:
 *   - Date        -> epoch milliseconds (the Convex schema stores numbers)
 *   - bigint      -> number
 *   - Decimal     -> number
 *   - missing `emailLower` on users -> lower-cased `email`
 *   - missing `id` on composite-key join tables -> synthetic numeric ids
 *
 * The script also writes `counters.jsonl` with the highest numeric id, so new
 * inserts from the Convex API continue after the imported ids instead of
 * colliding with them.
 */

/** Prisma delegate name -> Convex table name. */
const TABLES: Array<[delegate: string, table: string]> = [
  ['user', 'users'],
  ['deviceToken', 'deviceTokens'],
  ['operatorSite', 'operatorSites'],
  ['site', 'sites'],
  ['sitePhoto', 'sitePhotos'],
  ['hotel', 'hotels'],
  ['route', 'routes'],
  ['event', 'events'],
  ['eventDay', 'eventDays'],
  ['gem', 'gems'],
  ['gemPhoto', 'gemPhotos'],
  ['gemStatusEvent', 'gemStatusEvents'],
  ['ticketType', 'ticketTypes'],
  ['booking', 'bookings'],
  ['bookingItem', 'bookingItems'],
  ['payment', 'payments'],
  ['paymentEvent', 'paymentEvents'],
  ['ticket', 'tickets'],
  ['visit', 'visits'],
  ['xpEvent', 'xpEvents'],
  ['level', 'levels'],
  ['badge', 'badges'],
  ['userBadge', 'userBadges'],
  ['auditLog', 'auditLogs'],
  ['friendship', 'friendships'],
  ['friendRequest', 'friendRequests'],
  ['conversation', 'conversations'],
  ['conversationRead', 'conversationReads'],
  ['message', 'messages'],
];

/**
 * Prisma composite-key tables have no `id` column, but the Convex schema gives
 * every document a numeric legacy id. These tables get synthetic ids.
 */
const SYNTHETIC_ID_TABLES = new Set(['operatorSites', 'userBadges', 'conversationReads']);

function toConvexValue(value: unknown): unknown {
  if (value === null || value === undefined) return null;
  if (value instanceof Date) return value.getTime();
  if (typeof value === 'bigint') return Number(value);
  if (Array.isArray(value)) return value.map(toConvexValue);
  if (typeof value === 'object') {
    // Prisma Decimal (and other wrappers) expose toJSON used by the driver.
    const maybeDecimal = value as { constructor?: { name?: string } };
    if (maybeDecimal.constructor?.name === 'Decimal') {
      return Number(value as unknown as string);
    }
    return Object.fromEntries(
      Object.entries(value as Record<string, unknown>).map(([key, entry]) => [
        key,
        toConvexValue(entry),
      ]),
    );
  }
  return value;
}

function numericId(row: Record<string, unknown>): number {
  const id = Number(row.id ?? 0);
  return Number.isFinite(id) ? id : 0;
}

async function loadTable(delegate: string): Promise<Array<Record<string, unknown>>> {
  const model = (prisma as unknown as Record<string, { findMany: () => Promise<unknown[]> }>)[
    delegate
  ];
  if (!model) {
    throw new Error(`Prisma delegate "${delegate}" was not found.`);
  }
  return (await model.findMany()) as Array<Record<string, unknown>>;
}

async function main() {
  const outDir = path.resolve(process.argv[2] ?? '../convex-import');
  await mkdir(outDir, { recursive: true });

  // Load everything first: the synthetic ids need the global maximum id.
  const rowsByTable = new Map<string, Array<Record<string, unknown>>>();
  let highestId = 0;
  let totalRows = 0;

  for (const [delegate, table] of TABLES) {
    const rows = await loadTable(delegate);
    rowsByTable.set(table, rows);
    totalRows += rows.length;
    for (const row of rows) highestId = Math.max(highestId, numericId(row));
  }

  for (const [table, rows] of rowsByTable) {
    for (const row of rows) {
      // The Convex schema needs a lower-cased email for lookups.
      if (table === 'users' && typeof row.email === 'string') {
        row.emailLower = row.email.toLowerCase();
      }
      // `levels` uses levelNo as its Postgres primary key.
      if (table === 'levels' && row.id === undefined) {
        row.id = Number(row.levelNo);
        highestId = Math.max(highestId, Number(row.id));
      }
      // Composite-key join tables have no single-column id.
      if (SYNTHETIC_ID_TABLES.has(table) && row.id === undefined) {
        highestId += 1;
        row.id = highestId;
      }
    }
  }

  for (const [table, rows] of rowsByTable) {
    const lines = rows.map((row) => JSON.stringify(toConvexValue(row)));
    await writeFile(
      path.join(outDir, `${table}.jsonl`),
      lines.join('\n') + (lines.length ? '\n' : ''),
      { encoding: 'utf8' },
    );
    console.log(`${table}: ${rows.length} rows`);
  }

  const counters = [{ key: 'global', value: highestId }];
  await writeFile(path.join(outDir, 'counters.jsonl'), JSON.stringify(counters[0]) + '\n', {
    encoding: 'utf8',
  });

  console.log(`\nWrote ${totalRows} rows to ${outDir}`);
  console.log(`Legacy id counter starts after ${highestId}.`);
}

main()
  .catch((error) => {
    console.error('Export failed:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
