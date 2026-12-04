import { AuthConfig } from "convex/server";

// Firebase ID tokens are OIDC-compatible. Convex verifies the signature using
// Google's JWKS and checks both the issuer and audience (the Firebase project).
export default {
  providers: [
    {
      type: "customJwt",
      applicationID: "nepal-herotage",
      issuer: "https://securetoken.google.com/nepal-herotage",
      jwks:
        "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
      algorithm: "RS256",
    },
  ],
} satisfies AuthConfig;
