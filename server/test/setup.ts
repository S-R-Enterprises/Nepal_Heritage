// Deterministic environment for modules that read config at import time.
process.env.NODE_ENV = 'test';
process.env.DATABASE_URL ??= 'mysql://test:test@localhost:3306/nepal_heritage_test';
process.env.QR_HMAC_SECRET ??= 'test-qr-secret-with-at-least-32-chars';
