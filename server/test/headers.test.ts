import type { AddressInfo } from 'node:net';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { app } from '../src/app';
import { env } from '../src/config/env';
import type { Server } from 'node:http';

let server: Server;
let baseUrl: string;

beforeAll(async () => {
  await new Promise<void>((resolve) => {
    server = app.listen(0, '127.0.0.1', () => {
      const address = server.address() as AddressInfo;
      baseUrl = `http://127.0.0.1:${address.port}`;
      resolve();
    });
  });
});

afterAll(async () => {
  await new Promise<void>((resolve, reject) => {
    server.close((error) => (error ? reject(error) : resolve()));
  });
});

describe('security headers', () => {
  it('serves the health check with hardened headers', async () => {
    const response = await fetch(`${baseUrl}/api/v1/health`);
    expect(response.status).toBe(200);

    const csp = response.headers.get('content-security-policy') ?? '';
    expect(csp).toContain("default-src 'self'");
    expect(csp).toContain("form-action 'self' https://rc-epay.esewa.com.np");
    expect(response.headers.get('x-powered-by')).toBeNull();
    expect(response.headers.get('x-content-type-options')).toBe('nosniff');
    expect(csp).toContain("frame-ancestors 'self'");
  });

  it('returns a JSON 404 for unknown non-API routes', async () => {
    const response = await fetch(`${baseUrl}/does-not-exist`);
    expect(response.status).toBe(404);
    const body = (await response.json()) as { error?: { code?: string } };
    expect(body.error?.code).toBe('NOT_FOUND');
  });

  it('rejects unknown API routes before routing them', async () => {
    const response = await fetch(`${baseUrl}/api/v1/does-not-exist`);
    expect(response.status).toBe(401);
    const body = (await response.json()) as { error?: { code?: string } };
    expect(body.error?.code).toBe('UNAUTHENTICATED');
  });

  it('does not rate-limit health checks', async () => {
    for (let i = 0; i < 3; i += 1) {
      const response = await fetch(`${baseUrl}/api/v1/health`);
      expect(response.status).toBe(200);
    }
  });
});

describe('rate limit scoping', () => {
  it('does not spend the public webhook budget on normal API traffic', async () => {
    // More requests than PUBLIC_RATE_LIMIT_PER_MIN would allow if the public
    // limiter were mounted across all of /api/v1.
    const attempts = env.PUBLIC_RATE_LIMIT_PER_MIN + 5;
    for (let i = 0; i < attempts; i += 1) {
      const response = await fetch(`${baseUrl}/api/v1/does-not-exist`);
      expect(response.status).toBe(401);
    }
  });

  it('rate-limits the public payment webhook per IP', async () => {
    const attempts = env.PUBLIC_RATE_LIMIT_PER_MIN + 1;
    const statuses: number[] = [];
    for (let i = 0; i < attempts; i += 1) {
      const response = await fetch(`${baseUrl}/api/v1/payments/unknown/webhook`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: '{}',
      });
      statuses.push(response.status);
    }
    expect(statuses.at(-1)).toBe(429);
    expect(statuses.slice(0, -1).every((status) => status === 400)).toBe(true);
  });
});
