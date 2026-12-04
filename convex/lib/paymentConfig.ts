export type PaymentFlow = "intent" | "epay";
export type PaymentsMode = "mock" | "live";
export type EsewaMode = "test" | "production";

const ESEWA_TEST = {
  merchantId: "EPAYTEST",
  secret: "8gBm/:&EnhH.1/q",
  formUrl: "https://rc-epay.esewa.com.np/api/epay/main/v2/form",
  statusUrl: "https://rc.esewa.com.np/api/epay/transaction/status/",
  intent: {
    bookUrl: "https://rc-checkout.esewa.com.np/api/client/intent/payment/book",
    statusUrl:
      "https://rc-checkout.esewa.com.np/api/client/intent/payment/status",
    cancelUrl:
      "https://rc-checkout.esewa.com.np/api/client/intent/payment/cancel",
    productCode: "INTENT",
    secret: "LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==",
  },
} as const;

const ESEWA_PRODUCTION = {
  formUrl: "https://epay.esewa.com.np/api/epay/main/v2/form",
  statusUrl: "https://epay.esewa.com.np/api/epay/transaction/status/",
  intent: {
    bookUrl: "https://checkout.esewa.com.np/api/client/intent/payment/book",
    statusUrl:
      "https://checkout.esewa.com.np/api/client/intent/payment/status",
    cancelUrl:
      "https://checkout.esewa.com.np/api/client/intent/payment/cancel",
  },
} as const;

export function paymentsMode(): PaymentsMode {
  return process.env.PAYMENTS_MODE === "live" ? "live" : "mock";
}

export function esewaMode(): EsewaMode {
  return process.env.ESEWA_MODE === "production" ? "production" : "test";
}

export function defaultFlow(): PaymentFlow {
  return process.env.ESEWA_DEFAULT_FLOW === "epay" ? "epay" : "intent";
}

export function paymentConfigView() {
  return {
    paymentsMode: paymentsMode(),
    esewaMode: esewaMode(),
    defaultFlow: defaultFlow(),
  };
}

export function esewaSettings() {
  const test = esewaMode() === "test";
  const defaults = test ? ESEWA_TEST : ESEWA_PRODUCTION;
  return {
    mode: esewaMode(),
    merchantId: test
      ? process.env.ESEWA_MERCHANT_ID || ESEWA_TEST.merchantId
      : process.env.ESEWA_MERCHANT_ID,
    secret: test
      ? process.env.ESEWA_SECRET || ESEWA_TEST.secret
      : process.env.ESEWA_SECRET,
    formUrl: process.env.ESEWA_FORM_URL ?? defaults.formUrl,
    statusUrl: process.env.ESEWA_STATUS_URL ?? defaults.statusUrl,
    intent: {
      bookUrl: process.env.ESEWA_INTENT_BOOK_URL ?? defaults.intent.bookUrl,
      statusUrl:
        process.env.ESEWA_INTENT_STATUS_URL ?? defaults.intent.statusUrl,
      cancelUrl:
        process.env.ESEWA_INTENT_CANCEL_URL ?? defaults.intent.cancelUrl,
      productCode: test
        ? process.env.ESEWA_INTENT_PRODUCT_CODE || ESEWA_TEST.intent.productCode
        : process.env.ESEWA_INTENT_PRODUCT_CODE,
      secret: test
        ? process.env.ESEWA_INTENT_SECRET || ESEWA_TEST.intent.secret
        : process.env.ESEWA_INTENT_SECRET,
    },
  };
}

export function publicSiteUrl(): string {
  return (
    process.env.CONVEX_SITE_URL ??
    process.env.PUBLIC_API_URL?.replace(/\/api\/v1\/?$/, "") ??
    "https://grateful-opossum-376.ap-southeast-2.convex.site"
  );
}
