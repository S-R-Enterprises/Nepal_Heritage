import type { QueryCtx, MutationCtx } from "../_generated/server";
import type { RestResult } from "../lib/errors";
import type { UserDoc } from "../lib/documents";

export interface RestIdentity {
  uid: string;
  email: string | null;
  name: string | null;
  emailVerified: boolean;
}

export interface RestArgs<C extends QueryCtx | MutationCtx> {
  ctx: C;
  user: UserDoc | null;
  uid: string | null;
  params: Record<string, string>;
  query: Record<string, string>;
  body: unknown;
  headers: Record<string, string>;
  identity: RestIdentity | null;
  rawBody: string | null;
}

export type QueryHandler = (args: RestArgs<QueryCtx>) => Promise<RestResult>;
export type MutationHandler = (args: RestArgs<MutationCtx>) => Promise<RestResult>;

export type Json = Record<string, unknown>;

/**
 * Everything an HTTP action needs to hand a route to the gateway layer. The
 * gateway runs as an action because it calls eSewa/Khalti over the network;
 * database writes still happen in the internal mutations it invokes.
 */
export interface GatewayRequest {
  key: string;
  uid: string | null;
  params: Record<string, string>;
  query: Record<string, string>;
  body: unknown;
  headers: Record<string, string>;
  rawBody: string | null;
}
