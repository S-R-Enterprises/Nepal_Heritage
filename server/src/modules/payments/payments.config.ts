import { env } from '../../config/env';
import type { Env } from '../../config/envSchema';

export type PaymentFlow = 'intent' | 'epay';
export type PaymentsMode = 'mock' | 'live';
export type EsewaMode = 'test' | 'production';

/**
 * Developer-mode defaults. Test values are intentionally committed: they are
 * eSewa's public sandbox credentials, never production secrets.
 */
const ESEWA_TEST = {
  merchantId: 'EPAYTEST',
  secret: '8gBm/:&EnhH.1/q',
  formUrl: 'https://rc-epay.esewa.com.np/api/epay/main/v2/form',
  statusUrl: 'https://rc.esewa.com.np/api/epay/transaction/status/',
  intent: {
    bookUrl: 'https://rc-checkout.esewa.com.np/api/client/intent/payment/book',
    statusUrl: 'https://rc-checkout.esewa.com.np/api/client/intent/payment/status',
    cancelUrl: 'https://rc-checkout.esewa.com.np/api/client/intent/payment/cancel',
    productCode: 'INTENT',
    secret: 'LB0REg8HUSw3MTYrI1s6JTE8Kyc6JyAqJiA3MQ==',
  },
} as const;

const ESEWA_PRODUCTION = {
  formUrl: 'https://epay.esewa.com.np/api/epay/main/v2/form',
  statusUrl: 'https://epay.esewa.com.np/api/epay/transaction/status/',
  intent: {
    bookUrl: 'https://checkout.esewa.com.np/api/client/intent/payment/book',
    statusUrl: 'https://checkout.esewa.com.np/api/client/intent/payment/status',
    cancelUrl: 'https://checkout.esewa.com.np/api/client/intent/payment/cancel',
  },
} as const;

/** The subset of the environment needed to describe developer mode. */
type ConfigEnv = Pick<
  Env,
  | 'PAYMENTS_MODE'
  | 'ESEWA_MODE'
  | 'ESEWA_DEFAULT_FLOW'
  | 'ESEWA_MERCHANT_ID'
  | 'ESEWA_SECRET'
  | 'ESEWA_FORM_URL'
  | 'ESEWA_STATUS_URL'
  | 'ESEWA_INTENT_BOOK_URL'
  | 'ESEWA_INTENT_STATUS_URL'
  | 'ESEWA_INTENT_CANCEL_URL'
  | 'ESEWA_INTENT_PRODUCT_CODE'
  | 'ESEWA_INTENT_SECRET'
>;

export interface PaymentConfigView {
  paymentsMode: PaymentsMode;
  esewaMode: EsewaMode;
  defaultFlow: PaymentFlow;
}

export function paymentConfigFrom(source: ConfigEnv): PaymentConfigView {
  return {
    paymentsMode: source.PAYMENTS_MODE,
    esewaMode: source.ESEWA_MODE,
    defaultFlow: source.ESEWA_DEFAULT_FLOW,
  };
}

/** Public response for the app. No secret or credential is exposed here. */
export function paymentConfig(): PaymentConfigView {
  return paymentConfigFrom(env);
}

export interface EsewaSettings {
  mode: EsewaMode;
  /** ePay v2 merchant/service code. */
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

export function esewaSettingsFrom(source: ConfigEnv): EsewaSettings {
  const test = source.ESEWA_MODE === 'test';
  const defaultUrls = test ? ESEWA_TEST : ESEWA_PRODUCTION;

  return {
    mode: source.ESEWA_MODE,
    merchantId: test ? source.ESEWA_MERCHANT_ID || ESEWA_TEST.merchantId : source.ESEWA_MERCHANT_ID,
    secret: test ? source.ESEWA_SECRET || ESEWA_TEST.secret : source.ESEWA_SECRET,
    formUrl: source.ESEWA_FORM_URL ?? defaultUrls.formUrl,
    statusUrl: source.ESEWA_STATUS_URL ?? defaultUrls.statusUrl,
    intent: {
      bookUrl: source.ESEWA_INTENT_BOOK_URL ?? defaultUrls.intent.bookUrl,
      statusUrl: source.ESEWA_INTENT_STATUS_URL ?? defaultUrls.intent.statusUrl,
      cancelUrl: source.ESEWA_INTENT_CANCEL_URL ?? defaultUrls.intent.cancelUrl,
      productCode: test
        ? source.ESEWA_INTENT_PRODUCT_CODE || ESEWA_TEST.intent.productCode
        : source.ESEWA_INTENT_PRODUCT_CODE,
      secret: test
        ? source.ESEWA_INTENT_SECRET || ESEWA_TEST.intent.secret
        : source.ESEWA_INTENT_SECRET,
    },
  };
}

export function esewaSettings(): EsewaSettings {
  return esewaSettingsFrom(env);
}
