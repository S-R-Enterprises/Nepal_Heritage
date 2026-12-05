/**
 * Payments, refunds and hosted checkout pages.
 *
 * The Express version mixed three concerns: database transactions, gateway
 * HTTP calls and HTML pages. Convex separates them:
 *   - `internalMutation` functions own every write (the mutation itself is the
 *     transaction).
 *   - `internalQuery` functions render DB-backed read pages.
 *   - `handleGatewayRequest` runs inside the HTTP action, performs the network
 *     calls, and composes the mutations.
 *
 * Mock mode is still the default (`PAYMENTS_MODE` unset), so the app can test
 * booking -> payment -> ticket without any gateway credentials.
 */

import { v } from "convex/values";
import type { FunctionReference } from "convex/server";
import { internal } from "../_generated/api";
import { internalMutation, internalQuery } from "../_generated/server";
import type { ActionCtx } from "../_generated/server";
import {
  badRequest,
  conflict,
  errorFromAction,
  errorResult,
  forbidden,
  guard,
  html,
  notFound,
  ok,
  serviceUnavailable,
  type RestResult,
} from "../lib/errors";
import { requireRole, requireUser, userByUid } from "../lib/auth";
import { nextId } from "../lib/ids";
import { iso, now } from "../lib/time";
import {
  base64Encode,
  hmacSha256Bytes,
  hmacSha256Hex,
  randomHex,
  sha256Hex,
  timingSafeEqualHex,
} from "../lib/crypto";
import { env, envOr, isLivePayments, publicApiUrl } from "../lib/env";
import { writeAudit } from "../lib/audit";
import { asObject, assertKeys, optEnum, reqInt, reqString } from "../lib/validate";
import { bookingView } from "./bookings";
import { mapAdminBooking } from "./admin";
import type { BookingDoc } from "../lib/documents";
import type { GatewayRequest, QueryHandler } from "./types";

type Gateway = "esewa" | "khalti";
type PaymentFlow = "intent" | "epay";

/**
 * Handlers pass exported `internalMutation`/`internalQuery` functions straight
 * to `ctx.runMutation`/`ctx.runQuery`. The builder type is structurally a
 * function reference at runtime, but `run*` accepts `FunctionReference`, so a
 * narrow cast keeps the direct references type-checking until codegen replaces
 * them with generated `internal.*` references.
 */
type InternalMutationRef = FunctionReference<"mutation", "internal", any, any>;
type InternalQueryRef = FunctionReference<"query", "internal", any, any>;

function mref(fn: unknown): InternalMutationRef {
  return fn as InternalMutationRef;
}

function qref(fn: unknown): InternalQueryRef {
  return fn as InternalQueryRef;
}

const gatewayValidator = v.union(v.literal("esewa"), v.literal("khalti"));
const nullableString = v.union(v.string(), v.null());

const GATEWAYS: readonly Gateway[] = ["esewa", "khalti"] as const;
const FLOWS: readonly PaymentFlow[] = ["intent", "epay"] as const;

const KEY_PATTERN = /^[A-Za-z0-9_.:-]{8,64}$/;

// ---------------------------------------------------------------------------
// Configuration (public, never includes secrets)
// ---------------------------------------------------------------------------

interface PaymentConfigView {
  paymentsMode: "mock" | "live";
  esewaMode: "test" | "production";
  defaultFlow: PaymentFlow;
}

export function paymentConfig(): PaymentConfigView {
  return {
    paymentsMode: isLivePayments() ? "live" : "mock",
    esewaMode: env("ESEWA_MODE") === "production" ? "production" : "test",
    defaultFlow: defaultFlow(),
  };
}

function defaultFlow(): PaymentFlow {
  return env("ESEWA_DEFAULT_FLOW") === "epay" ? "epay" : "intent";
}

const ESEWA_TEST = {
  merchantId: "EPAYTEST",
  secret: "8gBm/:&EnhH.1/q",
  formUrl: "https://rc-epay.esewa.com.np/api/epay/main/v2/form",
  statusUrl: "https://rc.esewa.com.np/api/epay/transaction/status/",
  intent: {
    bookUrl: "https://rc-checkout.esewa.com.np/api/client/intent/payment/book",
    statusUrl: "https://rc-checkout.esewa.com.np/api/client/intent/payment/status",
    cancelUrl: "https://rc-checkout.esewa.com.np/api/client/intent/payment/cancel",
    productCode: "INTENT",
    secret: "LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==",
  },
} as const;

const ESEWA_PRODUCTION = {
  formUrl: "https://epay.esewa.com.np/api/epay/main/v2/form",
  statusUrl: "https://epay.esewa.com.np/api/epay/transaction/status/",
  intent: {
    bookUrl: "https://checkout.esewa.com.np/api/client/intent/payment/book",
    statusUrl: "https://checkout.esewa.com.np/api/client/intent/payment/status",
    cancelUrl: "https://checkout.esewa.com.np/api/client/intent/payment/cancel",
  },
} as const;

interface EsewaSettings {
  mode: "test" | "production";
  merchantId: string | undefined;
  secret: string | undefined;
  formUrl: string;
  statusUrl: string;
  intent: {
    bookUrl: string;
    statusUrl: string;
    cancelUrl: string;
    productCode: string | undefined;
    secret: string | undefined;
  };
}

function esewaSettings(): EsewaSettings {
  const test = env("ESEWA_MODE") !== "production";
  const defaults = test ? ESEWA_TEST : ESEWA_PRODUCTION;
  return {
    mode: test ? "test" : "production",
    merchantId: test
      ? env("ESEWA_MERCHANT_ID") ?? ESEWA_TEST.merchantId
      : env("ESEWA_MERCHANT_ID"),
    secret: test ? env("ESEWA_SECRET") ?? ESEWA_TEST.secret : env("ESEWA_SECRET"),
    formUrl: envOr("ESEWA_FORM_URL", defaults.formUrl),
    statusUrl: envOr("ESEWA_STATUS_URL", defaults.statusUrl),
    intent: {
      bookUrl: envOr("ESEWA_INTENT_BOOK_URL", defaults.intent.bookUrl),
      statusUrl: envOr("ESEWA_INTENT_STATUS_URL", defaults.intent.statusUrl),
      cancelUrl: envOr("ESEWA_INTENT_CANCEL_URL", defaults.intent.cancelUrl),
      productCode: test
        ? env("ESEWA_INTENT_PRODUCT_CODE") ?? ESEWA_TEST.intent.productCode
        : env("ESEWA_INTENT_PRODUCT_CODE"),
      secret: test
        ? env("ESEWA_INTENT_SECRET") ?? ESEWA_TEST.intent.secret
        : env("ESEWA_INTENT_SECRET"),
    },
  };
}

// ---------------------------------------------------------------------------
// Signatures
// ---------------------------------------------------------------------------

const utf8 = (text: string) => new TextEncoder().encode(text);

function hmacBase64(secret: string, message: string): string {
  return base64Encode(hmacSha256Bytes(utf8(secret), utf8(message)));
}

function esewaSignatureMessage(amount: string, uuid: string, code: string): string {
  return `total_amount=${amount},transaction_uuid=${uuid},product_code=${code}`;
}

function signEsewaPayload(amount: string, uuid: string, code: string): string {
  return hmacBase64(esewaSettings().secret ?? "", esewaSignatureMessage(amount, uuid, code));
}

function intentSignatureMessage(payload: Record<string, unknown>, fields: string): string {
  return fields
    .split(",")
    .map((field) => field.trim())
    .filter(Boolean)
    .map((field) => `${field}=${String(payload[field] ?? "")}`)
    .join(",");
}

function signIntentPayload(payload: Record<string, unknown>, fields: string): string {
  const secret = esewaSettings().intent.secret;
  if (!secret) {
    throw serviceUnavailable("ESEWA_NOT_CONFIGURED", "eSewa Intent is not configured yet.");
  }
  return hmacBase64(secret, intentSignatureMessage(payload, fields));
}

function checkoutToken(paymentId: number): string {
  const secret = esewaSettings().secret ?? env("QR_HMAC_SECRET");
  if (!secret) {
    throw serviceUnavailable("ESEWA_NOT_CONFIGURED", "eSewa is not configured on this server yet.");
  }
  return hmacSha256Hex(secret, `checkout:${paymentId}`);
}

function verifyCheckoutToken(paymentId: number, token: string | undefined): boolean {
  if (!token) return false;
  return timingSafeEqualHex(token, checkoutToken(paymentId));
}

function verifyEsewaSignature(payload: Record<string, unknown>): boolean {
  const fields = String(payload.signed_field_names ?? "");
  const signature = String(payload.signature ?? "");

  if ((payload.correlation_id || payload.booking_id) && fields) {
    if (!esewaSettings().intent.secret) return false;
    return timingSafeEqualHex(signature, signIntentPayload(payload, fields));
  }

  const amount = String(payload.total_amount ?? "");
  const uuid = String(payload.transaction_uuid ?? "");
  const code = String(payload.product_code ?? "");
  if (!amount || !uuid || !code || !signature || !esewaSettings().secret) return false;
  return timingSafeEqualHex(signature, signEsewaPayload(amount, uuid, code));
}

// ---------------------------------------------------------------------------
// Payment shapes
// ---------------------------------------------------------------------------

function paymentView(payment: any) {
  return {
    id: payment.id,
    bookingId: payment.bookingId,
    gateway: payment.gateway,
    status: payment.status,
    flow: payment.flow === "intent" ? "intent" : "epay",
    amountNpr: payment.amountNpr,
    gatewayTxnId: payment.gatewayTxnId,
    createdAt: iso(payment.createdAt),
  };
}

function gatewayOf(params: Record<string, string>): Gateway {
  const value = params.gateway;
  if (!GATEWAYS.includes(value as Gateway)) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { gateway: ["Use esewa or khalti."] },
    });
  }
  return value as Gateway;
}

function idempotencyKeyFrom(headers: Record<string, string>): string | null {
  const raw = (headers["idempotency-key"] ?? "").trim();
  if (!raw) return null;
  if (!KEY_PATTERN.test(raw)) {
    throw badRequest(
      "INVALID_IDEMPOTENCY_KEY",
      "The Idempotency-Key must be 8 to 64 letters, digits, dots, colons, dashes or underscores.",
    );
  }
  return raw;
}

function asRecord(value: unknown): Record<string, unknown> {
  if (value === null || value === undefined) return {};
  if (typeof value !== "object" || Array.isArray(value)) return {};
  return value as Record<string, unknown>;
}

// ---------------------------------------------------------------------------
// Network helpers
// ---------------------------------------------------------------------------

async function fetchWithTimeout(
  url: string,
  init: RequestInit,
  timeoutMs: number,
): Promise<Response> {
  return await fetch(url, { ...init, signal: AbortSignal.timeout(timeoutMs) });
}

async function readJson(response: Response): Promise<Record<string, unknown>> {
  const text = await response.text().catch(() => "");
  if (!text) return {};
  try {
    const parsed = JSON.parse(text);
    return typeof parsed === "object" && parsed !== null
      ? (parsed as Record<string, unknown>)
      : { value: parsed };
  } catch {
    return { raw: text };
  }
}

function decodeEsewaPayload(body: Record<string, unknown>): Record<string, unknown> {
  if (typeof body.data !== "string") return body;
  try {
    const binary = atob(body.data);
    const bytes = Uint8Array.from(binary, (char) => char.charCodeAt(0));
    const decoded = new TextDecoder().decode(bytes);
    const parsed = JSON.parse(decoded);
    return typeof parsed === "object" && parsed !== null
      ? (parsed as Record<string, unknown>)
      : body;
  } catch {
    return body;
  }
}

interface InitiateNetworkResult {
  checkoutUrl: string | null;
  providerRef: string;
  mock: boolean;
  gatewayBookingId: string | null;
  gatewayCorrelationId: string | null;
}

interface InitiateNetworkInput {
  gateway: Gateway;
  paymentId: number;
  bookingId: number;
  amountNpr: number;
  providerRef: string;
  idempotencyKey: string;
  description: string;
  customerName: string;
  customerEmail: string;
  flow: PaymentFlow;
}

async function gatewayInitiate(input: InitiateNetworkInput): Promise<InitiateNetworkResult> {
  if (!isLivePayments()) {
    return {
      checkoutUrl: null,
      providerRef: input.providerRef,
      mock: true,
      gatewayBookingId: null,
      gatewayCorrelationId: null,
    };
  }

  if (input.gateway === "khalti") {
    return await initiateKhalti(input);
  }
  return input.flow === "intent" ? await initiateEsewaIntent(input) : initiateEsewaEpay(input);
}

function initiateEsewaEpay(input: InitiateNetworkInput): InitiateNetworkResult {
  const settings = esewaSettings();
  if (!settings.merchantId || !settings.secret) {
    throw serviceUnavailable("ESEWA_NOT_CONFIGURED", "eSewa is not configured on this server yet.");
  }
  const token = checkoutToken(input.paymentId);
  return {
    checkoutUrl: `${publicApiUrl()}/payments/esewa/checkout/${input.paymentId}?token=${token}`,
    providerRef: input.providerRef,
    mock: false,
    gatewayBookingId: null,
    gatewayCorrelationId: null,
  };
}

async function initiateEsewaIntent(input: InitiateNetworkInput): Promise<InitiateNetworkResult> {
  const settings = esewaSettings();
  const code = settings.intent.productCode;
  if (!settings.intent.secret || !code) {
    throw serviceUnavailable("ESEWA_NOT_CONFIGURED", "eSewa Intent is not configured yet.");
  }

  const amount = Number(input.amountNpr.toFixed(2));
  const signedFields = "product_code,amount,transaction_uuid";
  const signedPayload = {
    product_code: code,
    amount,
    transaction_uuid: input.providerRef,
  };
  const body = {
    ...signedPayload,
    signed_field_names: signedFields,
    signature: signIntentPayload(signedPayload, signedFields),
    callback_url: `${publicApiUrl()}/payments/esewa/webhook`,
    redirect_url: `${publicApiUrl()}/payments/esewa/return`,
    properties: {
      customer_id: String(input.paymentId),
      remarks: input.description,
    },
  };

  let response: Response;
  try {
    response = await fetchWithTimeout(
      settings.intent.bookUrl,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          secret: settings.intent.secret,
        },
        body: JSON.stringify(body),
      },
      15_000,
    );
  } catch (error) {
    throw serviceUnavailable(
      "ESEWA_INTENT_UNAVAILABLE",
      `Could not start eSewa Intent payment: ${(error as Error).message}`,
    );
  }

  const raw = await readJson(response);
  const nested = asRecord(raw.data);
  const result = { ...raw, ...nested };
  const checkoutUrl = result.deeplink ?? result.paymentUrl ?? result.checkoutUrl ?? result.url;
  if (!response.ok || !checkoutUrl) {
    throw serviceUnavailable(
      "ESEWA_INTENT_BOOK_FAILED",
      typeof result.error_message === "string"
        ? result.error_message
        : "eSewa did not start the payment.",
    );
  }

  return {
    checkoutUrl: String(checkoutUrl),
    providerRef: input.providerRef,
    mock: false,
    gatewayBookingId: result.booking_id ? String(result.booking_id) : null,
    gatewayCorrelationId: result.correlation_id ? String(result.correlation_id) : null,
  };
}

async function initiateKhalti(input: InitiateNetworkInput): Promise<InitiateNetworkResult> {
  const key = env("KHALTI_SECRET_KEY");
  if (!key) {
    throw serviceUnavailable("KHALTI_NOT_CONFIGURED", "Khalti is not configured on this server yet.");
  }
  const base = envOr("KHALTI_BASE_URL", "https://a.khalti.com/api/v2");

  let response: Response;
  try {
    response = await fetchWithTimeout(
      `${base}/epayment/initiate/`,
      {
        method: "POST",
        headers: {
          Authorization: `key ${key}`,
          "Content-Type": "application/json",
          Accept: "application/json",
        },
        body: JSON.stringify({
          return_url: `${publicApiUrl()}/payments/khalti/return`,
          website_url: publicApiUrl(),
          amount: Math.round(input.amountNpr * 100),
          purchase_order_id: String(input.bookingId),
          purchase_order_name: input.description,
          customer_info: {
            name: input.customerName,
            email: input.customerEmail,
          },
        }),
      },
      20_000,
    );
  } catch (error) {
    throw serviceUnavailable("KHALTI_ERROR", (error as Error).message);
  }

  const payload = await readJson(response);
  if (!response.ok || !payload.pidx || !payload.payment_url) {
    throw serviceUnavailable(
      "KHALTI_ERROR",
      typeof payload.detail === "string"
        ? payload.detail
        : "Khalti did not accept the payment request.",
    );
  }
  return {
    checkoutUrl: String(payload.payment_url),
    providerRef: String(payload.pidx),
    mock: false,
    gatewayBookingId: null,
    gatewayCorrelationId: null,
  };
}

interface ConfirmNetworkInput {
  gateway: Gateway;
  paymentId: number;
  bookingId: number;
  amountNpr: number;
  providerRef: string | null;
  flow: PaymentFlow;
  gatewayBookingId: string | null;
  gatewayCorrelationId: string | null;
}

interface ConfirmNetworkResult {
  state: "paid" | "pending" | "failed";
  providerRef: string;
  raw: unknown;
}

async function gatewayConfirm(input: ConfirmNetworkInput): Promise<ConfirmNetworkResult> {
  if (!isLivePayments()) {
    return {
      state: "paid",
      providerRef: `MOCK-${Date.now()}`,
      raw: { mock: true, message: "Payment auto-approved in mock mode." },
    };
  }
  if (input.gateway === "khalti") return await lookupKhalti(input);
  return input.flow === "intent" ? await lookupEsewaIntent(input) : await lookupEsewaEpay(input);
}

async function lookupEsewaIntent(input: ConfirmNetworkInput): Promise<ConfirmNetworkResult> {
  const settings = esewaSettings();
  const code = settings.intent.productCode;
  if (!code || !settings.intent.secret) {
    throw serviceUnavailable("ESEWA_NOT_CONFIGURED", "eSewa Intent is not configured yet.");
  }
  if (!input.gatewayBookingId || !input.gatewayCorrelationId) {
    return {
      state: "pending",
      providerRef: input.providerRef ?? "",
      raw: { message: "Missing eSewa Intent booking or correlation id." },
    };
  }

  const fields = "booking_id,product_code,correlation_id";
  const signed = {
    booking_id: input.gatewayBookingId,
    product_code: code,
    correlation_id: input.gatewayCorrelationId,
  };

  let response: Response;
  try {
    response = await fetchWithTimeout(
      settings.intent.statusUrl,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          secret: settings.intent.secret,
        },
        body: JSON.stringify({
          ...signed,
          signed_field_names: fields,
          signature: signIntentPayload(signed, fields),
        }),
      },
      15_000,
    );
  } catch (error) {
    return {
      state: "pending",
      providerRef: input.providerRef ?? "",
      raw: { error: (error as Error).message },
    };
  }

  const raw = await readJson(response);
  const nested = asRecord(raw.data);
  const result = { ...raw, ...nested };
  const status = String(result.status ?? result.state ?? "").toUpperCase();
  const reported = Number(result.amount ?? result.total_amount);
  const paidAmount = Number.isFinite(reported) && reported > 0 ? reported : null;

  if (status === "SUCCESS") {
    if (paidAmount !== null && Math.abs(paidAmount - input.amountNpr) > 0.01) {
      return {
        state: "failed",
        providerRef: input.providerRef ?? "",
        raw: { message: "Paid amount does not match the booking total.", result },
      };
    }
    return {
      state: "paid",
      providerRef: result.transaction_id ? String(result.transaction_id) : input.providerRef ?? "",
      raw: result,
    };
  }

  if (["FAILED", "CANCELED", "CANCELLED", "REVERTED"].includes(status)) {
    return { state: "failed", providerRef: input.providerRef ?? "", raw: result };
  }

  return { state: "pending", providerRef: input.providerRef ?? "", raw: result };
}

async function lookupEsewaEpay(input: ConfirmNetworkInput): Promise<ConfirmNetworkResult> {
  const settings = esewaSettings();
  if (!settings.merchantId || !settings.secret) {
    throw serviceUnavailable("ESEWA_NOT_CONFIGURED", "eSewa is not configured on this server yet.");
  }
  if (!input.providerRef) {
    return {
      state: "pending",
      providerRef: "",
      raw: { message: "Missing transaction id" },
    };
  }

  const url = new URL(settings.statusUrl);
  url.searchParams.set("product_code", settings.merchantId);
  url.searchParams.set("total_amount", input.amountNpr.toFixed(2));
  url.searchParams.set("transaction_uuid", input.providerRef);

  let response: Response;
  try {
    response = await fetchWithTimeout(
      url.toString(),
      { headers: { Accept: "application/json" } },
      15_000,
    );
  } catch (error) {
    return {
      state: "pending",
      providerRef: input.providerRef,
      raw: { error: (error as Error).message },
    };
  }

  const raw = await readJson(response);
  const status = String(raw.status ?? "").toUpperCase();
  const reported = Number(raw.total_amount);
  const paidAmount = Number.isFinite(reported) ? reported : null;

  if (status === "COMPLETE") {
    if (paidAmount === null || Math.abs(paidAmount - input.amountNpr) > 0.01) {
      return {
        state: "failed",
        providerRef: input.providerRef,
        raw: { message: "Paid amount does not match the booking total.", raw },
      };
    }
    return {
      state: "paid",
      providerRef: typeof raw.transaction_uuid === "string" ? raw.transaction_uuid : input.providerRef,
      raw,
    };
  }

  if (["CANCELED", "FULL_REFUND", "NOT_FOUND"].includes(status)) {
    return { state: "failed", providerRef: input.providerRef, raw };
  }
  return { state: "pending", providerRef: input.providerRef, raw };
}

async function lookupKhalti(input: ConfirmNetworkInput): Promise<ConfirmNetworkResult> {
  const key = env("KHALTI_SECRET_KEY");
  if (!key) {
    throw serviceUnavailable("KHALTI_NOT_CONFIGURED", "Khalti is not configured on this server yet.");
  }
  if (!input.providerRef) {
    return { state: "pending", providerRef: "", raw: { message: "Missing pidx" } };
  }
  const base = envOr("KHALTI_BASE_URL", "https://a.khalti.com/api/v2");

  let response: Response;
  try {
    response = await fetchWithTimeout(
      `${base}/epayment/lookup/`,
      {
        method: "POST",
        headers: {
          Authorization: `key ${key}`,
          "Content-Type": "application/json",
          Accept: "application/json",
        },
        body: JSON.stringify({ pidx: input.providerRef }),
      },
      20_000,
    );
  } catch (error) {
    return { state: "pending", providerRef: input.providerRef, raw: { error: (error as Error).message } };
  }

  const raw = await readJson(response);
  if (!response.ok) {
    return {
      state: "pending",
      providerRef: input.providerRef,
      raw: typeof raw.detail === "string" ? { error: raw.detail } : raw,
    };
  }

  const status = String(raw.status ?? "").toLowerCase();
  const reported = Number(raw.total_amount) / 100;
  const paidAmount = Number.isFinite(reported) ? reported : null;

  if (status === "completed") {
    if (paidAmount === null || Math.abs(paidAmount - input.amountNpr) > 0.01) {
      return {
        state: "failed",
        providerRef: input.providerRef,
        raw: { message: "Paid amount does not match the booking total.", raw },
      };
    }
    return {
      state: "paid",
      providerRef: typeof raw.transaction_id === "string" ? raw.transaction_id : input.providerRef,
      raw,
    };
  }

  if (["expired", "user canceled", "canceled"].includes(status)) {
    return { state: "failed", providerRef: input.providerRef, raw };
  }
  return { state: "pending", providerRef: input.providerRef, raw };
}

async function gatewayCancel(input: {
  gateway: Gateway;
  providerRef: string | null;
  gatewayBookingId: string | null;
}): Promise<void> {
  if (!isLivePayments() || input.gateway !== "esewa") return;
  const settings = esewaSettings();
  if (!settings.intent.secret || !settings.intent.productCode || !input.gatewayBookingId) return;

  const fields = "booking_id,product_code";
  const signed = {
    booking_id: input.gatewayBookingId,
    product_code: settings.intent.productCode,
  };
  try {
    await fetchWithTimeout(
      settings.intent.cancelUrl,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          secret: settings.intent.secret,
        },
        body: JSON.stringify({
          ...signed,
          signed_field_names: fields,
          signature: signIntentPayload(signed, fields),
        }),
      },
      15_000,
    );
  } catch {
    // Best effort: the gateway expires abandoned authorisations itself.
  }
}

async function gatewayRefund(input: {
  gateway: Gateway;
  providerRef: string | null;
  amountNpr: number;
  reason: string;
}): Promise<void> {
  if (!isLivePayments()) return;
  if (input.gateway === "esewa") {
    throw serviceUnavailable(
      "ESEWA_REFUND_UNSUPPORTED",
      "eSewa refunds must be issued from the eSewa merchant panel.",
    );
  }
  throw serviceUnavailable(
    "KHALTI_REFUND_UNSUPPORTED",
    "Khalti refunds must be issued from the Khalti merchant panel.",
  );
}

// ---------------------------------------------------------------------------
// Read handlers
// ---------------------------------------------------------------------------

/** GET /payments/config */
export const paymentConfigRoute: QueryHandler = async () => {
  const data = paymentConfig();
  return ok({ data, ...data });
};

/** GET /payments/:gateway/return */
export const gatewayReturnRoute: QueryHandler = async ({ params, query }) => {
  const gateway = gatewayOf(params);
  const status = query.status;
  return html(gatewayReturnPage(gateway, status));
};

function escapeHtml(value: string): string {
  return value.replace(
    /[&<>"']/g,
    (character) =>
      ({
        "&": "&amp;",
        "<": "&lt;",
        ">": "&gt;",
        '"': "&quot;",
        "'": "&#39;",
      })[character] ?? character,
  );
}

function page(title: string, body: string): string {
  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${escapeHtml(title)}</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #f6f0e4; color: #211d15; margin: 0; }
    main { max-width: 26rem; margin: 10vh auto; background: #fffdf7; border: 1px solid #e3d9c6;
      border-radius: 1.25rem; padding: 1.75rem; }
    h1 { font-size: 1.4rem; margin-top: 0; }
    p { line-height: 1.5; color: #5f5748; }
    button { width: 100%; padding: 0.9rem 1rem; border: 0; border-radius: 0.9rem;
      background: #1f4d3a; color: #fffdf7; font-size: 1rem; font-weight: 600; }
    .amount { font-size: 2rem; font-weight: 700; color: #6d2e46; margin: 0.25rem 0 1rem; }
    .note { font-size: 0.8rem; margin-top: 1.25rem; }
  </style>
</head>
<body><main>${body}</main></body>
</html>`;
}

export function gatewayReturnPage(gateway: Gateway, status?: string): string {
  const success = status === "success";
  return page(
    success ? "Payment submitted" : "Payment not completed",
    `<h1>${success ? "Payment submitted" : "Payment not completed"}</h1>
     <p>${
       success
         ? "Return to the Nepal Heritage app to confirm the payment and open your tickets."
         : "You can return to the app and try again. Your held tickets will be released when the hold expires."
     }</p>
     <p class="note">Gateway: ${escapeHtml(gateway)}</p>`,
  );
}

/** GET /payments/:gateway/checkout/:paymentId */
export const esewaCheckoutPageRoute: QueryHandler = async ({ ctx, params, query }) => {
  const gateway = gatewayOf(params);
  if (gateway !== "esewa") {
    throw notFound("NOT_FOUND", "No hosted checkout page for that gateway.");
  }
  const paymentId = Number(params.paymentId);
  if (!Number.isSafeInteger(paymentId) || paymentId <= 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { paymentId: ["Expected a positive integer id."] },
    });
  }
  return renderEsewaCheckout(ctx, paymentId, query.token);
};

async function renderEsewaCheckout(
  ctx: Parameters<QueryHandler>[0]["ctx"],
  paymentId: number,
  token: string | undefined,
): Promise<RestResult> {
  if (!verifyCheckoutToken(paymentId, token)) {
    throw forbidden("INVALID_CHECKOUT_TOKEN", "This checkout link is not valid.");
  }
  if (!isLivePayments()) {
    throw conflict(
      "PAYMENTS_IN_MOCK_MODE",
      "Payments are in mock mode. Confirm the payment from the app instead.",
    );
  }
  const settings = esewaSettings();
  if (!settings.merchantId || !settings.secret) {
    throw serviceUnavailable("ESEWA_NOT_CONFIGURED", "eSewa is not configured yet.");
  }

  const payment = await ctx.db
    .query("payments")
    .withIndex("by_legacyId", (q) => q.eq("id", paymentId))
    .unique();
  if (!payment || payment.gateway !== "esewa") {
    throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");
  }
  const booking = await ctx.db
    .query("bookings")
    .withIndex("by_legacyId", (q) => q.eq("id", payment.bookingId))
    .unique();
  if (!booking) throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");

  if (payment.status === "success" || booking.status === "paid") {
    return html(
      page(
        "Already paid",
        "<h1>Payment complete</h1><p>This booking is already paid. Return to the Nepal Heritage app to see your tickets.</p>",
      ),
    );
  }
  if (booking.status !== "pending") {
    return html(
      page(
        "Booking closed",
        "<h1>Booking closed</h1><p>This booking is no longer payable. Return to the app and choose tickets again.</p>",
      ),
    );
  }

  const transactionUuid = payment.gatewayTxnId;
  if (!transactionUuid) {
    throw conflict("PAYMENT_NOT_READY", "The payment is not ready yet.");
  }

  const items = await ctx.db
    .query("bookingItems")
    .withIndex("by_bookingId", (q) => q.eq("bookingId", booking.id))
    .collect();
  let siteName = "Nepal Heritage";
  const firstItem = items[0];
  if (firstItem) {
    const ticketType = await ctx.db
      .query("ticketTypes")
      .withIndex("by_legacyId", (q) => q.eq("id", firstItem.ticketTypeId))
      .unique();
    const site = ticketType
      ? await ctx.db
          .query("sites")
          .withIndex("by_legacyId", (q) => q.eq("id", ticketType.siteId))
          .unique()
      : null;
    if (site) siteName = site.name;
  }

  const amount = Number(payment.amountNpr).toFixed(2);
  const signature = signEsewaPayload(amount, transactionUuid, settings.merchantId);
  const successUrl = `${publicApiUrl()}/payments/esewa/return?status=success`;
  const failureUrl = `${publicApiUrl()}/payments/esewa/return?status=failure`;
  const fields: Record<string, string> = {
    amount,
    tax_amount: "0",
    total_amount: amount,
    transaction_uuid: transactionUuid,
    product_code: settings.merchantId,
    product_service_charge: "0",
    product_delivery_charge: "0",
    success_url: successUrl,
    failure_url: failureUrl,
    signed_field_names: "total_amount,transaction_uuid,product_code",
    signature,
  };
  const inputs = Object.entries(fields)
    .map(
      ([name, value]) =>
        `<input type="hidden" name="${escapeHtml(name)}" value="${escapeHtml(value)}">`,
    )
    .join("\n");

  const body = page(
    "Pay with eSewa",
    `<h1>Pay with eSewa</h1>
     <p>${escapeHtml(siteName)} · Booking #${String(payment.bookingId)}</p>
     <p class="amount">Rs ${escapeHtml(amount)}</p>
     <form method="post" action="${escapeHtml(settings.formUrl)}">
       ${inputs}
       <button type="submit">Continue to eSewa</button>
     </form>
     <p class="note">After paying, return to the Nepal Heritage app. The app confirms the payment with eSewa before issuing tickets.</p>`,
  );

  return {
    status: 200,
    body,
    contentType: "text/html; charset=utf-8",
    headers: {
      "Content-Security-Policy": `default-src 'none'; style-src 'unsafe-inline'; form-action 'self' ${new URL(settings.formUrl).origin}`,
    },
  };
}

// ---------------------------------------------------------------------------
// Internal mutations and queries
// ---------------------------------------------------------------------------

export const prepareInitiate = internalMutation({
  args: {
    uid: v.union(v.string(), v.null()),
    gateway: gatewayValidator,
    body: v.any(),
    idempotencyKey: v.union(v.string(), v.null()),
  },
  handler: async (ctx, args) =>
    guard(async () => {
      const user = requireUser(await userByUid(ctx, args.uid));
      const input = asObject(args.body);
      assertKeys(input, ["bookingId", "flow"]);
      const bookingId = reqInt(input.bookingId, "bookingId", 1);
      const requestedFlow = optEnum(input.flow, "flow", FLOWS);
      const flow = requestedFlow ?? defaultFlow();
      const idempotencyKey = args.idempotencyKey;

      if (idempotencyKey) {
        const existing = await ctx.db
          .query("payments")
          .withIndex("by_legacyIdempotencyKey", (q) => q.eq("idempotencyKey", idempotencyKey))
          .unique();
        if (existing) {
          const existingBooking = await ctx.db
            .query("bookings")
            .withIndex("by_legacyId", (q) => q.eq("id", existing.bookingId))
            .unique();
          if (!existingBooking || existingBooking.userId !== user.id) {
            throw conflict("IDEMPOTENCY_KEY_REUSED", "That request key is already in use.");
          }
          if (existing.bookingId !== bookingId || existing.gateway !== args.gateway) {
            throw conflict(
              "IDEMPOTENCY_KEY_REUSED",
              "That request key was used for a different payment.",
            );
          }
          return {
            reused: true,
            payment: paymentView(existing),
            paymentId: existing.id,
            providerRef: existing.gatewayTxnId ?? "",
            amountNpr: existing.amountNpr,
            description: "Nepal Heritage tickets",
            flow: existing.flow === "intent" ? ("intent" as const) : ("epay" as const),
            idempotencyKey: existing.idempotencyKey,
            customerName: user.name,
            customerEmail: user.email,
          };
        }
      }

      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", bookingId))
        .unique();
      if (!booking || booking.userId !== user.id) {
        throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");
      }
      if (booking.status === "paid") {
        throw conflict("BOOKING_ALREADY_PAID", "This booking is already paid.");
      }
      if (booking.status !== "pending") {
        throw conflict("BOOKING_NOT_PAYABLE", "This booking can no longer be paid.");
      }
      if (booking.holdExpiresAt <= now()) {
        await ctx.db.patch(booking._id, { status: "expired" });
        throw conflict(
          "BOOKING_EXPIRED",
          "The booking hold expired. Choose tickets again to get a fresh price and hold.",
        );
      }

      const items = await ctx.db
        .query("bookingItems")
        .withIndex("by_bookingId", (q) => q.eq("bookingId", booking.id))
        .collect();
      let siteName = "Nepal Heritage";
      const firstItem = items[0];
      if (firstItem) {
        const ticketType = await ctx.db
          .query("ticketTypes")
          .withIndex("by_legacyId", (q) => q.eq("id", firstItem.ticketTypeId))
          .unique();
        const site = ticketType
          ? await ctx.db
              .query("sites")
              .withIndex("by_legacyId", (q) => q.eq("id", ticketType.siteId))
              .unique()
          : null;
        if (site) siteName = site.name;
      }

      const key = idempotencyKey ?? `pay_${booking.id}_${randomHex(8)}`;
      const id = await nextId(ctx);
      const createdAt = now();
      await ctx.db.insert("payments", {
        id,
        bookingId: booking.id,
        gateway: args.gateway,
        gatewayTxnId: null,
        idempotencyKey: key,
        amountNpr: booking.totalNpr,
        status: "initiated",
        flow,
        esewaBookingId: null,
        esewaCorrelationId: null,
        createdAt,
        updatedAt: createdAt,
      });

      return {
        reused: false,
        payment: null,
        paymentId: id,
        providerRef: `NH-${id}-${randomHex(6)}`,
        amountNpr: booking.totalNpr,
        description: `${siteName} tickets`,
        flow,
        idempotencyKey: key,
        customerName: user.name,
        customerEmail: user.email,
      };
    }),
});

export const completeInitiate = internalMutation({
  args: {
    paymentId: v.number(),
    providerRef: v.string(),
    gatewayTxnId: v.union(v.string(), v.null()),
    esewaBookingId: v.union(v.string(), v.null()),
    esewaCorrelationId: v.union(v.string(), v.null()),
  },
  handler: async (ctx, args) =>
    guard(async () => {
      const payment = await ctx.db
        .query("payments")
        .withIndex("by_legacyId", (q) => q.eq("id", args.paymentId))
        .unique();
      if (!payment) throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");
      await ctx.db.patch(payment._id, {
        gatewayTxnId: args.gatewayTxnId ?? args.providerRef,
        esewaBookingId: args.esewaBookingId,
        esewaCorrelationId: args.esewaCorrelationId,
        updatedAt: now(),
      });
      const updated = await ctx.db.get(payment._id);
      return paymentView(updated ?? payment);
    }),
});

export const failInitiate = internalMutation({
  args: { paymentId: v.number() },
  handler: async (ctx, args) =>
    guard(async () => {
      const payment = await ctx.db
        .query("payments")
        .withIndex("by_legacyId", (q) => q.eq("id", args.paymentId))
        .unique();
      if (!payment) return null;
      await ctx.db.patch(payment._id, { status: "failed", updatedAt: now() });
      return null;
    }),
});

interface BeginConfirmResult {
  done: boolean;
  bookingId: number;
  payment?: {
    id: number;
    bookingId: number;
    gateway: Gateway;
    amountNpr: number;
    gatewayTxnId: string | null;
    flow: PaymentFlow;
    gatewayBookingId: string | null;
    gatewayCorrelationId: string | null;
  };
  bookingStatus?: string;
}

export const beginConfirm = internalMutation({
  args: { uid: v.union(v.string(), v.null()), gateway: gatewayValidator, body: v.any() },
  handler: async (ctx, args): Promise<BeginConfirmResult> =>
    guard(async () => {
      const user = requireUser(await userByUid(ctx, args.uid));
      const input = asObject(args.body);
      assertKeys(input, ["paymentId"]);
      const paymentId = reqInt(input.paymentId, "paymentId", 1);

      const payment = await ctx.db
        .query("payments")
        .withIndex("by_legacyId", (q) => q.eq("id", paymentId))
        .unique();
      if (!payment || payment.gateway !== args.gateway) {
        throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");
      }
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", payment.bookingId))
        .unique();
      if (!booking || booking.userId !== user.id) {
        throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");
      }

      if (booking.status === "paid" || payment.status === "success") {
        return { done: true, bookingId: booking.id };
      }
      if (booking.status !== "pending") {
        throw conflict("BOOKING_NOT_PAYABLE", "This booking can no longer be paid.");
      }
      if (booking.holdExpiresAt <= now()) {
        await ctx.db.patch(booking._id, { status: "expired" });
        await ctx.db.patch(payment._id, { status: "failed", updatedAt: now() });
        throw conflict("BOOKING_EXPIRED", "The booking hold expired before payment completed.");
      }

      return {
        done: false,
        bookingId: booking.id,
        bookingStatus: booking.status,
        payment: {
          id: payment.id,
          bookingId: payment.bookingId,
          gateway: payment.gateway,
          amountNpr: payment.amountNpr,
          gatewayTxnId: payment.gatewayTxnId,
          flow: payment.flow === "intent" ? "intent" : "epay",
          gatewayBookingId: payment.esewaBookingId,
          gatewayCorrelationId: payment.esewaCorrelationId,
        },
      };
    }),
});

export const recordPaymentEvent = internalMutation({
  args: {
    paymentId: v.number(),
    eventType: v.string(),
    payload: v.any(),
    signatureValid: v.boolean(),
    rawBody: v.union(v.string(), v.null()),
  },
  handler: async (ctx, args) =>
    guard(async () => {
      const hashSource =
        args.rawBody ?? JSON.stringify(args.payload === undefined ? {} : args.payload);
      await ctx.db.insert("paymentEvents", {
        id: await nextId(ctx),
        paymentId: args.paymentId,
        eventType: args.eventType,
        payloadHash: sha256Hex(hashSource),
        rawPayload: args.payload ?? {},
        signatureValid: args.signatureValid,
        receivedAt: now(),
      });
      return null;
    }),
});

export const applyPaymentFailed = internalMutation({
  args: { paymentId: v.number(), cancelBooking: v.boolean() },
  handler: async (ctx, args) =>
    guard(async () => {
      const payment = await ctx.db
        .query("payments")
        .withIndex("by_legacyId", (q) => q.eq("id", args.paymentId))
        .unique();
      if (!payment) return null;
      await ctx.db.patch(payment._id, { status: "failed", updatedAt: now() });
      if (args.cancelBooking) {
        const booking = await ctx.db
          .query("bookings")
          .withIndex("by_legacyId", (q) => q.eq("id", payment.bookingId))
          .unique();
        if (booking && booking.status === "pending") {
          await ctx.db.patch(booking._id, { status: "cancelled" });
        }
      }
      return null;
    }),
});

export const finalizePayment = internalMutation({
  args: { paymentId: v.number(), providerRef: v.string() },
  handler: async (ctx, args) =>
    guard(async () => {
      const payment = await ctx.db
        .query("payments")
        .withIndex("by_legacyId", (q) => q.eq("id", args.paymentId))
        .unique();
      if (!payment) throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", payment.bookingId))
        .unique();
      if (!booking) throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");

      if (payment.status === "success") return { bookingId: payment.bookingId };
      if (booking.status === "paid") {
        await ctx.db.patch(payment._id, {
          status: "success",
          gatewayTxnId: args.providerRef || payment.gatewayTxnId,
          updatedAt: now(),
        });
        return { bookingId: payment.bookingId };
      }
      if (booking.status !== "pending") {
        throw conflict("BOOKING_NOT_PAYABLE", "This booking can no longer be paid.");
      }

      await ctx.db.patch(payment._id, {
        status: "success",
        gatewayTxnId: args.providerRef || payment.gatewayTxnId,
        updatedAt: now(),
      });
      await ctx.db.patch(booking._id, { status: "paid" });

      const items = await ctx.db
        .query("bookingItems")
        .withIndex("by_bookingId", (q) => q.eq("bookingId", booking.id))
        .collect();
      for (const item of items) {
        const existing = await ctx.db
          .query("tickets")
          .withIndex("by_bookingItemId", (q) => q.eq("bookingItemId", item.id))
          .collect();
        if (existing.length > 0) continue;
        for (let index = 0; index < item.quantity; index += 1) {
          await ctx.db.insert("tickets", {
            id: await nextId(ctx),
            bookingItemId: item.id,
            qrToken: randomHex(32),
            status: "valid",
            validForDate: booking.visitDate,
            usedAt: null,
            scannedBy: null,
            createdAt: now(),
          });
        }
      }
      return { bookingId: payment.bookingId };
    }),
});

export const paymentBookingView = internalQuery({
  args: {
    uid: v.union(v.string(), v.null()),
    bookingId: v.number(),
    lang: v.string(),
  },
  handler: async (ctx, args) => {
    const user = requireUser(await userByUid(ctx, args.uid));
    const booking = await ctx.db
      .query("bookings")
      .withIndex("by_legacyId", (q) => q.eq("id", args.bookingId))
      .unique();
    if (!booking || (booking.userId !== user.id && user.role !== "admin")) {
      throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");
    }
    return await bookingView(ctx, booking as BookingDoc, args.lang === "ne" ? "ne" : "en");
  },
});

export const prepareCancel = internalMutation({
  args: { uid: v.union(v.string(), v.null()), gateway: gatewayValidator, body: v.any() },
  handler: async (ctx, args) =>
    guard(async () => {
      const user = requireUser(await userByUid(ctx, args.uid));
      const input = asObject(args.body);
      assertKeys(input, ["paymentId"]);
      const paymentId = reqInt(input.paymentId, "paymentId", 1);

      if (args.gateway !== "esewa") {
        throw notFound("PAYMENT_NOT_FOUND", "Only eSewa Intent payments can be cancelled.");
      }
      const payment = await ctx.db
        .query("payments")
        .withIndex("by_legacyId", (q) => q.eq("id", paymentId))
        .unique();
      if (!payment || payment.gateway !== "esewa") {
        throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");
      }
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", payment.bookingId))
        .unique();
      if (!booking || booking.userId !== user.id) {
        throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");
      }
      if (payment.status === "success" || booking.status === "paid") {
        throw conflict("PAYMENT_ALREADY_PAID", "A completed payment cannot be cancelled.");
      }
      if (payment.flow !== "intent") {
        throw conflict("CANCEL_UNSUPPORTED", "Only eSewa Intent bookings can be cancelled.");
      }
      if (booking.status !== "pending") {
        throw conflict("BOOKING_NOT_PAYABLE", "This booking can no longer be changed.");
      }

      return {
        paymentId: payment.id,
        gatewayTxnId: payment.gatewayTxnId,
        gatewayBookingId: payment.esewaBookingId,
        gatewayCorrelationId: payment.esewaCorrelationId,
      };
    }),
});

export const findPaymentForWebhook = internalQuery({
  args: { gateway: gatewayValidator, refs: v.array(v.string()) },
  handler: async (ctx, args) => {
    for (const ref of args.refs) {
      if (!ref) continue;
      const candidates = [];
      const byTxn = await ctx.db
        .query("payments")
        .withIndex("by_gatewayTxnId", (q) => q.eq("gatewayTxnId", ref))
        .first();
      if (byTxn) candidates.push(byTxn);
      if (args.gateway === "esewa") {
        const byCorrelation = await ctx.db
          .query("payments")
          .withIndex("by_esewaCorrelationId", (q) => q.eq("esewaCorrelationId", ref))
          .first();
        if (byCorrelation) candidates.push(byCorrelation);
        const byBooking = await ctx.db
          .query("payments")
          .withIndex("by_esewaBookingId", (q) => q.eq("esewaBookingId", ref))
          .first();
        if (byBooking) candidates.push(byBooking);
      }
      const payment = candidates.find((row) => row.gateway === args.gateway);
      if (!payment) continue;
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", payment.bookingId))
        .unique();
      if (!booking) continue;
      return {
        payment: {
          id: payment.id,
          bookingId: payment.bookingId,
          gateway: payment.gateway,
          status: payment.status,
          amountNpr: payment.amountNpr,
          gatewayTxnId: payment.gatewayTxnId,
          flow: payment.flow === "intent" ? "intent" : "epay",
          gatewayBookingId: payment.esewaBookingId,
          gatewayCorrelationId: payment.esewaCorrelationId,
        },
        booking: {
          id: booking.id,
          userId: booking.userId,
          status: booking.status,
          visitDate: booking.visitDate,
          totalNpr: booking.totalNpr,
          holdExpiresAt: booking.holdExpiresAt,
        },
      };
    }
    return null;
  },
});

export const prepareRefund = internalMutation({
  args: { uid: v.union(v.string(), v.null()), bookingId: v.number(), reason: v.string() },
  handler: async (ctx, args) =>
    guard(async () => {
      const admin = requireRole(await userByUid(ctx, args.uid), "admin");
      const reason = reqString(args.reason, "reason", 3, 300);
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", args.bookingId))
        .unique();
      if (!booking) throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");
      if (booking.status === "refunded") {
        return {
          done: true,
          booking: await mapAdminBooking(ctx, booking as any),
        };
      }
      if (booking.status !== "paid") {
        throw conflict("BOOKING_NOT_REFUNDABLE", "Only a paid booking can be refunded.");
      }

      const payments = await ctx.db
        .query("payments")
        .withIndex("by_booking_createdAt", (q) => q.eq("bookingId", booking.id))
        .collect();
      payments.sort((a, b) => b.createdAt - a.createdAt);
      const payment = payments.find((row) => row.status === "success") ?? null;

      return {
        done: false,
        adminId: admin.id,
        bookingId: booking.id,
        reason,
        payment: payment
          ? {
              id: payment.id,
              gateway: payment.gateway,
              amountNpr: payment.amountNpr,
              gatewayTxnId: payment.gatewayTxnId,
            }
          : null,
      };
    }),
});

export const applyRefund = internalMutation({
  args: {
    uid: v.union(v.string(), v.null()),
    bookingId: v.number(),
    paymentId: v.union(v.number(), v.null()),
    reason: v.string(),
  },
  handler: async (ctx, args) =>
    guard(async () => {
      const admin = requireRole(await userByUid(ctx, args.uid), "admin");
      const reason = reqString(args.reason, "reason", 3, 300);
      const booking = await ctx.db
        .query("bookings")
        .withIndex("by_legacyId", (q) => q.eq("id", args.bookingId))
        .unique();
      if (!booking) throw notFound("BOOKING_NOT_FOUND", "That booking was not found.");
      if (booking.status === "refunded") {
        return await mapAdminBooking(ctx, booking as any);
      }
      if (booking.status !== "paid") {
        throw conflict("BOOKING_NOT_REFUNDABLE", "Only a paid booking can be refunded.");
      }

      await ctx.db.patch(booking._id, { status: "refunded" });

      const payments = await ctx.db
        .query("payments")
        .withIndex("by_booking_createdAt", (q) => q.eq("bookingId", booking.id))
        .collect();
      for (const payment of payments) {
        if (payment.status === "success") {
          await ctx.db.patch(payment._id, { status: "refunded", updatedAt: now() });
        }
      }

      const items = await ctx.db
        .query("bookingItems")
        .withIndex("by_bookingId", (q) => q.eq("bookingId", booking.id))
        .collect();
      for (const item of items) {
        const tickets = await ctx.db
          .query("tickets")
          .withIndex("by_bookingItemId", (q) => q.eq("bookingItemId", item.id))
          .collect();
        for (const ticket of tickets) {
          if (ticket.status === "valid") {
            await ctx.db.patch(ticket._id, { status: "cancelled" });
          }
        }
      }

      await writeAudit(ctx, {
        actorId: admin.id,
        action: "admin.payment.refund",
        targetType: args.paymentId ? "payment" : "booking",
        targetId: args.paymentId ?? booking.id,
        details: {
          bookingId: String(booking.id),
          paymentId: args.paymentId === null ? null : String(args.paymentId),
          reason,
          amountNpr: booking.totalNpr,
        },
      });

      const updated = await ctx.db.get(booking._id);
      return await mapAdminBooking(ctx, (updated ?? booking) as any);
    }),
});

// ---------------------------------------------------------------------------
// Action-side orchestration
// ---------------------------------------------------------------------------

export async function handleGatewayRequest(
  ctx: ActionCtx,
  request: GatewayRequest,
): Promise<RestResult> {
  try {
    switch (request.key) {
      case "POST /payments/:gateway/initiate":
        return await initiatePaymentRequest(ctx, request);
      case "POST /payments/:gateway/confirm":
        return await confirmPaymentRequest(ctx, request);
      case "POST /payments/esewa/cancel":
        return await cancelPaymentRequest(ctx, request);
      case "POST /payments/:gateway/webhook":
        return await webhookRequest(ctx, request);
      case "POST /admin/bookings/:id/refund":
        return await refundRequest(ctx, request);
      default:
        throw notFound("NOT_FOUND", "Route not found.");
    }
  } catch (error) {
    return errorResult(errorFromAction(error));
  }
}

async function initiatePaymentRequest(
  ctx: ActionCtx,
  request: GatewayRequest,
): Promise<RestResult> {
  const gateway = gatewayOf(request.params);
  const key = idempotencyKeyFrom(request.headers);
  const prep = await ctx.runMutation(mref(internal.rest.payments.prepareInitiate), {
    uid: request.uid,
    gateway,
    body: request.body ?? {},
    idempotencyKey: key,
  });

  if (prep.reused) {
    return ok({
      data: {
        payment: prep.payment,
        checkoutUrl: null,
        mock: !isLivePayments(),
        reused: true,
      },
    });
  }

  try {
    const result = await gatewayInitiate({
      gateway,
      paymentId: prep.paymentId,
      bookingId: Number((request.body as Record<string, unknown>).bookingId),
      amountNpr: prep.amountNpr,
      providerRef: prep.providerRef,
      idempotencyKey: prep.idempotencyKey,
      description: prep.description,
      customerName: prep.customerName,
      customerEmail: prep.customerEmail,
      flow: prep.flow,
    });

    const payment = await ctx.runMutation(mref(internal.rest.payments.completeInitiate), {
      paymentId: prep.paymentId,
      providerRef: result.providerRef,
      gatewayTxnId: result.providerRef,
      esewaBookingId: result.gatewayBookingId,
      esewaCorrelationId: result.gatewayCorrelationId,
    });

    return ok({
      data: {
        payment,
        checkoutUrl: result.checkoutUrl,
        mock: result.mock,
        reused: false,
      },
    });
  } catch (error) {
    await ctx.runMutation(mref(internal.rest.payments.failInitiate), { paymentId: prep.paymentId });
    throw error;
  }
}

async function confirmPaymentRequest(
  ctx: ActionCtx,
  request: GatewayRequest,
): Promise<RestResult> {
  const gateway = gatewayOf(request.params);
  const begin = await ctx.runMutation(mref(internal.rest.payments.beginConfirm), {
    uid: request.uid,
    gateway,
    body: request.body ?? {},
  });

  if (begin.done) {
    return ok({ data: await bookingFor(ctx, request, begin.bookingId) });
  }
  const payment = begin.payment;
  if (!payment) throw notFound("PAYMENT_NOT_FOUND", "That payment was not found.");

  const result = await gatewayConfirm({
    gateway,
    paymentId: payment.id,
    bookingId: payment.bookingId,
    amountNpr: payment.amountNpr,
    providerRef: payment.gatewayTxnId,
    flow: payment.flow,
    gatewayBookingId: payment.gatewayBookingId,
    gatewayCorrelationId: payment.gatewayCorrelationId,
  });

  await ctx.runMutation(mref(internal.rest.payments.recordPaymentEvent), {
    paymentId: payment.id,
    eventType: `confirm:${result.state}`,
    payload: result.raw,
    signatureValid: true,
    rawBody: null,
  });

  if (result.state === "pending") {
    throw conflict(
      "PAYMENT_PENDING",
      "The gateway has not confirmed the payment yet. Check again in a moment.",
    );
  }
  if (result.state === "failed") {
    await ctx.runMutation(mref(internal.rest.payments.applyPaymentFailed), { paymentId: payment.id, cancelBooking: true });
    if (gateway === "esewa" && payment.flow === "intent") {
      await gatewayCancel({
        gateway,
        providerRef: payment.gatewayTxnId,
        gatewayBookingId: payment.gatewayBookingId,
      });
    }
    throw conflict("PAYMENT_FAILED", "The payment was not completed. Please try again.");
  }

  const finalized = await ctx.runMutation(mref(internal.rest.payments.finalizePayment), {
    paymentId: payment.id,
    providerRef: result.providerRef,
  });
  return ok({ data: await bookingFor(ctx, request, finalized.bookingId) });
}

async function cancelPaymentRequest(
  ctx: ActionCtx,
  request: GatewayRequest,
): Promise<RestResult> {
  const gateway = gatewayOf(request.params);
  const prepared = await ctx.runMutation(mref(internal.rest.payments.prepareCancel), {
    uid: request.uid,
    gateway,
    body: request.body ?? {},
  });

  await gatewayCancel({
    gateway,
    providerRef: prepared.gatewayTxnId,
    gatewayBookingId: prepared.gatewayBookingId,
  });
  await ctx.runMutation(mref(internal.rest.payments.applyPaymentFailed), {
    paymentId: prepared.paymentId,
    cancelBooking: false,
  });
  return ok({ data: { ok: true } });
}

async function webhookRequest(ctx: ActionCtx, request: GatewayRequest): Promise<RestResult> {
  const gateway = gatewayOf(request.params);
  const body = asRecord(request.body);
  const payload = gateway === "esewa" ? decodeEsewaPayload(body) : body;

  const providerRef =
    gateway === "esewa"
      ? String(
          payload.transaction_uuid ??
            payload.transaction_code ??
            payload.correlation_id ??
            payload.booking_id ??
            "",
        )
      : String(payload.pidx ?? payload.purchase_order_id ?? "");
  if (!providerRef) {
    return ok({ received: true, processed: false, reason: "missing_reference" });
  }

  const refs = [providerRef];
  if (gateway === "esewa") {
    for (const key of ["correlation_id", "booking_id"]) {
      const value = String(payload[key] ?? "");
      if (value && !refs.includes(value)) refs.push(value);
    }
  }

  const found = await ctx.runQuery(qref(internal.rest.payments.findPaymentForWebhook), { gateway, refs });
  if (!found) {
    return ok({ received: true, processed: false, reason: "payment_not_found" });
  }

  const paymentRef = found.payment.gatewayTxnId ?? providerRef;
  const signatureValid =
    gateway === "esewa" ? verifyEsewaSignature(payload) : true;

  await ctx.runMutation(mref(internal.rest.payments.recordPaymentEvent), {
    paymentId: found.payment.id,
    eventType: "webhook",
    payload,
    signatureValid,
    rawBody: request.rawBody,
  });

  if (!signatureValid) {
    return ok({ received: true, processed: false, reason: "invalid_signature" });
  }
  if (found.payment.status === "success") {
    return ok({ received: true, processed: true, state: "duplicate" });
  }
  if (found.booking.status !== "pending") {
    return ok({ received: true, processed: false, reason: "booking_not_pending" });
  }

  const result = await gatewayConfirm({
    gateway,
    paymentId: found.payment.id,
    bookingId: found.payment.bookingId,
    amountNpr: found.payment.amountNpr,
    providerRef: paymentRef,
    flow: found.payment.flow,
    gatewayBookingId: found.payment.gatewayBookingId,
    gatewayCorrelationId: found.payment.gatewayCorrelationId,
  });

  if (result.state === "paid") {
    await ctx.runMutation(mref(internal.rest.payments.finalizePayment), {
      paymentId: found.payment.id,
      providerRef: result.providerRef,
    });
    return ok({ received: true, processed: true, state: "paid" });
  }

  if (result.state === "failed") {
    await ctx.runMutation(mref(internal.rest.payments.applyPaymentFailed), {
      paymentId: found.payment.id,
      cancelBooking: true,
    });
    if (gateway === "esewa" && found.payment.flow === "intent") {
      await gatewayCancel({
        gateway,
        providerRef: paymentRef,
        gatewayBookingId: found.payment.gatewayBookingId,
      });
    }
  }

  return ok({ received: true, processed: true, state: result.state });
}

async function refundRequest(ctx: ActionCtx, request: GatewayRequest): Promise<RestResult> {
  const bookingId = Number(request.params.id);
  if (!Number.isSafeInteger(bookingId) || bookingId <= 0) {
    throw badRequest("VALIDATION_ERROR", "Check the request and try again.", {
      formErrors: [],
      fieldErrors: { id: ["Expected a positive integer id."] },
    });
  }
  const input = asObject(request.body);
  assertKeys(input, ["reason"]);
  const reason = reqString(input.reason, "reason", 3, 300);

  const prepared = await ctx.runMutation(mref(internal.rest.payments.prepareRefund), {
    uid: request.uid,
    bookingId,
    reason,
  });
  if (prepared.done) {
    return ok({ data: prepared.booking });
  }

  if (prepared.payment) {
    await gatewayRefund({
      gateway: prepared.payment.gateway,
      providerRef: prepared.payment.gatewayTxnId,
      amountNpr: prepared.payment.amountNpr,
      reason,
    });
  }

  const booking = await ctx.runMutation(mref(internal.rest.payments.applyRefund), {
    uid: request.uid,
    bookingId,
    paymentId: prepared.payment ? prepared.payment.id : null,
    reason,
  });
  return ok({ data: booking });
}

async function bookingFor(
  ctx: ActionCtx,
  request: GatewayRequest,
  bookingId: number,
) {
  return await ctx.runQuery(qref(internal.rest.payments.paymentBookingView), {
    uid: request.uid,
    bookingId,
    lang: (request.headers["accept-language"] ?? "").toLowerCase().startsWith("ne")
      ? "ne"
      : "en",
  });
}
