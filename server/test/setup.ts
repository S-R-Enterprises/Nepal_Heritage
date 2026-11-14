// Deterministic environment for modules that read config at import time.
process.env.NODE_ENV = 'test';
process.env.DATABASE_URL ??= 'postgresql://test:test@localhost:5432/nepal_heritage_test';
process.env.QR_HMAC_SECRET ??= 'test-qr-secret-with-at-least-32-chars';
