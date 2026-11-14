# Nepal Heritage API contract

`openapi.yaml` is the single source of truth for the HTTP API. The Flutter app,
the mock server and the backend all follow this file.

## Contract-first rule

Add or change an endpoint here **before** writing the mobile or server code for
it. Review changes in a pull request like any other code. A change is not done
until the contract, the server implementation and the client agree.

Breaking changes go to `/v2`; within `/api/v1` only additive changes are
allowed.

## Conventions

- Base path: `/api/v1`.
- JSON over HTTPS, camelCase fields, ISO-8601 dates in UTC, money in NPR.
- `Authorization: Bearer <Firebase ID token>` on every endpoint except
  `/health` and payment webhooks.
- `Accept-Language: en` or `ne`.
- Lists use `page` and `pageSize` (default 20, maximum 50) and return
  `{ "data": [...], "page": 1, "pageSize": 20, "total": 48 }`.
- Errors return `{ "error": { "code", "message", "details" } }` with status
  400, 401, 403, 404, 409, 429 or 500.
- `Idempotency-Key` is required on `POST /bookings` and payment initiation.
- Roles: `traveler`, `operator`, `admin`. The server checks them on every
  request; an admin can do anything an operator can.

## Commands

Run these from `packages/api-spec` after `npm install`:

```bash
npm run lint      # validate the contract with Redocly
npm run bundle    # write dist/openapi.bundle.yaml
npm run mock      # Prism mock server on http://localhost:4010
npm run types     # generate generated/api-types.ts
```

Point the app's dev flavor at `http://localhost:4010/api/v1` while using the
mock server. Prism responds with example data from this file, so add realistic
`example` values when you add a schema.

## Generated clients

TypeScript types are generated with `openapi-typescript` (script `types`).

The Dart client is generated from the same file with
`openapi-generator-cli` using the `dart-dio` generator:

```bash
npx @openapitools/openapi-generator-cli generate \
  -i openapi.yaml \
  -g dart-dio \
  -o ../mobile/lib/generated/api
```

The script `npm run dart` runs the same command. Generation is currently a
manual step because the mobile app is still being built; keep the generated
output out of hand edits and regenerate it whenever this contract changes.

## Notes on the current server

The contract documents the intended paths in `Database_and_API.txt`. A few
current server routes still differ (for example admin content CRUD and refund
paths). Treat this file as the target; update the server to match in the same
pull request that changes the contract.
