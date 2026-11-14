/**
 * k6 load test: browse, booking hold, cancel, and scan-rejection throughput.
 *
 * Run only against staging, never production. Payments are NOT captured here;
 * this exercises the read path and the booking/capacity transaction, then
 * releases each hold so stock is not drained.
 *
 *   k6 run \
 *     -e BASE_URL=https://staging-api.example.com/api/v1 \
 *     -e TRAVELER_TOKEN="<firebase id token>" \
 *     -e OPERATOR_TOKEN="<firebase id token for an operator>" \
 *     server/test/load/booking-scan.k6.js
 *
 * Optional:
 *   -e SITE_ID=12            skip auto-discovery
 *   -e TICKET_TYPE_ID=34     skip auto-discovery
 *   -e LANGUAGE=ne           send Accept-Language: ne
 *   -e VUS=20 -e DURATION=2m override the default load
 */
import http from 'k6/http';
import { check, fail, group, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

const BASE_URL = __ENV.BASE_URL;
const TRAVELER_TOKEN = __ENV.TRAVELER_TOKEN;
const OPERATOR_TOKEN = __ENV.OPERATOR_TOKEN;
const LANGUAGE = __ENV.LANGUAGE || 'en';
const VUS = Number(__ENV.VUS || 20);
const DURATION = __ENV.DURATION || '2m';

const bookingLatency = new Trend('booking_create_duration', true);
const cancelLatency = new Trend('booking_cancel_duration', true);
const scanRejectRate = new Rate('scan_reject_expected');

export const options = {
  scenarios: {
    browse: {
      executor: 'constant-vus',
      exec: 'browse',
      vus: Math.max(1, Math.round(VUS / 2)),
      duration: DURATION,
      tags: { scenario: 'browse' },
    },
    booking: {
      executor: 'ramping-vus',
      exec: 'bookingHoldAndCancel',
      startVUs: 1,
      stages: [
        { duration: '30s', target: Math.max(1, Math.round(VUS / 4)) },
        { duration: DURATION, target: Math.max(1, Math.round(VUS / 2)) },
        { duration: '15s', target: 0 },
      ],
      tags: { scenario: 'booking' },
    },
    scanReject: {
      executor: 'constant-vus',
      exec: 'scanRejection',
      vus: 2,
      duration: DURATION,
      tags: { scenario: 'scan' },
    },
  },
  thresholds: {
    http_req_failed: ['rate<0.02'],
    http_req_duration: ['p(95)<800', 'p(99)<1500'],
    booking_create_duration: ['p(95)<1200'],
    scan_reject_expected: ['rate>0.99'],
    checks: ['rate>0.98'],
  },
};

function headers(token) {
  return {
    Authorization: `Bearer ${token}`,
    'Content-Type': 'application/json',
    'Accept-Language': LANGUAGE,
  };
}

function expect(statuses) {
  return { responseCallback: http.expectedStatuses(...statuses) };
}

export function setup() {
  if (!BASE_URL) fail('BASE_URL is required');
  if (!TRAVELER_TOKEN) fail('TRAVELER_TOKEN is required');
  if (!OPERATOR_TOKEN) fail('OPERATOR_TOKEN is required');

  let siteId = __ENV.SITE_ID;
  let ticketTypeId = __ENV.TICKET_TYPE_ID;

  if (!siteId || !ticketTypeId) {
    const sites = http.get(`${BASE_URL}/sites?page=1&pageSize=20`, {
      headers: headers(TRAVELER_TOKEN),
    });
    if (!check(sites, { 'sites list is 200': (r) => r.status === 200 })) {
      fail(`Could not list sites (${sites.status}): ${sites.body}`);
    }
    const list = sites.json('data') || [];
    if (!list.length) fail('No sites returned by staging; seed data first');

    // Ticket types are filtered by the traveller's country category, so a site
    // may have none. Try sites until one has a bookable type.
    for (const site of list.slice(0, 10)) {
      if (!__ENV.SITE_ID) siteId = site.id;
      const types = http.get(`${BASE_URL}/sites/${siteId}/ticket-types`, {
        headers: headers(TRAVELER_TOKEN),
      });
      if (types.status !== 200) {
        if (!__ENV.SITE_ID) siteId = undefined;
        continue;
      }
      const typeList = types.json('data') || [];
      if (typeList.length) {
        ticketTypeId = typeList[0].id;
        break;
      }
      if (!__ENV.SITE_ID) siteId = undefined;
    }
    if (!siteId || !ticketTypeId) {
      fail(`No site with a bookable ticket type for this traveller (site ${siteId})`);
    }
  }

  const visitDate = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000)
    .toISOString()
    .slice(0, 10);

  return { siteId: String(siteId), ticketTypeId: String(ticketTypeId), visitDate };
}

export function browse(data) {
  group('browse', () => {
    const responses = http.batch([
      ['GET', `${BASE_URL}/home`, null, { headers: headers(TRAVELER_TOKEN) }],
      ['GET', `${BASE_URL}/sites?page=1&pageSize=10`, null, { headers: headers(TRAVELER_TOKEN) }],
      [
        'GET',
        `${BASE_URL}/sites/${data.siteId}`,
        null,
        { headers: headers(TRAVELER_TOKEN) },
      ],
      ['GET', `${BASE_URL}/routes?page=1&pageSize=10`, null, { headers: headers(TRAVELER_TOKEN) }],
    ]);
    for (const response of responses) {
      check(response, { 'browse response is 200': (r) => r.status === 200 });
    }
  });
  sleep(0.5 + Math.random());
}

export function bookingHoldAndCancel(data) {
  group('booking', () => {
    const idempotencyKey = `k6-${__VU}-${__ITER}-${Date.now()}`.slice(0, 64);
    const payload = JSON.stringify({
      visitDate: data.visitDate,
      items: [{ ticketTypeId: data.ticketTypeId, quantity: 1 }],
    });

    const created = http.post(`${BASE_URL}/bookings`, payload, {
      headers: { ...headers(TRAVELER_TOKEN), 'Idempotency-Key': idempotencyKey },
      tags: { name: 'POST /bookings' },
      ...expect([200, 201, 409]),
    });
    bookingLatency.add(created.timings.duration);

    const ok = check(created, {
      'booking created or sold out': (r) => r.status === 201 || r.status === 409,
      'booking is not a server error': (r) => r.status < 500,
    });
    if (!ok) return;

    if (created.status === 201) {
      const body = JSON.parse(created.body);
      const booking = body.data && (body.data.booking || body.data);
      const id = booking && booking.id;
      if (!id) return;

      const cancelled = http.post(
        `${BASE_URL}/bookings/${id}/cancel`,
        null,
        { headers: headers(TRAVELER_TOKEN), tags: { name: 'POST /bookings/:id/cancel' } },
      );
      cancelLatency.add(cancelled.timings.duration);
      check(cancelled, {
        'cancel is 200': (r) => r.status === 200,
        'cancel is not a server error': (r) => r.status < 500,
      });
    }
  });
  sleep(0.5 + Math.random());
}

/**
 * Sends an unknown but well-formed token. A 404/409 proves the validator,
 * ownership check and audit path handle load without 5xx responses. Capturing a
 * real successful scan throughput requires pre-issued ticket fixtures.
 */
export function scanRejection() {
  const randomToken = Array.from({ length: 64 }, () =>
    '0123456789abcdef'[Math.floor(Math.random() * 16)],
  ).join('');

  const response = http.post(
    `${BASE_URL}/tickets/scan`,
    JSON.stringify({ qrToken: randomToken }),
    {
      headers: headers(OPERATOR_TOKEN),
      tags: { name: 'POST /tickets/scan (invalid)' },
      ...expect([200, 400, 404, 409, 422]),
    },
  );

  scanRejectRate.add(response.status < 500);
  check(response, { 'scan rejection has no 5xx': (r) => r.status < 500 });
  sleep(0.5 + Math.random());
}
