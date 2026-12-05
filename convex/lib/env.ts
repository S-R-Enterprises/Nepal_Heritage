/**
 * Convex exposes deployment environment variables through `process.env` in
 * both the default V8 runtime and Node actions. This helper keeps the access
 * in one typed place so handlers do not repeat the `globalThis` cast.
 */

type ProcessLike = {
  process?: { env?: Record<string, string | undefined> };
};

export function env(name: string): string | undefined {
  const value = (globalThis as ProcessLike).process?.env?.[name];
  return value === undefined || value === "" ? undefined : value;
}

export function envOr(name: string, fallback: string): string {
  return env(name) ?? fallback;
}

/** The public base of this REST API, used for gateway callbacks. */
export function publicApiUrl(): string {
  return envOr(
    "PUBLIC_API_URL",
    "https://grateful-opossum-376.ap-southeast-2.convex.site/api/v1",
  );
}

export function paymentsMode(): "mock" | "live" {
  return env("PAYMENTS_MODE") === "live" ? "live" : "mock";
}

export function isLivePayments(): boolean {
  return paymentsMode() === "live";
}

export function intEnv(name: string, fallback: number): number {
  const parsed = Number(env(name));
  return Number.isFinite(parsed) && parsed > 0 ? Math.floor(parsed) : fallback;
}
