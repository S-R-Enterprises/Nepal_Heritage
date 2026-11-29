# Convex file storage

This project uses Convex **only for images**. Relational data stays in Postgres today
(and can move to MySQL later). Convex returns a public HTTPS URL; that URL is saved
in `site_photos.url` or `gem_photos.url`.

## Deployment

```bash
npx convex deploy
```

The deploy key is read from `CONVEX_DEPLOY_KEY`; do not commit it.

## Upload endpoint

```text
POST https://grateful-opossum-376.ap-southeast-2.convex.site/upload
Authorization: Bearer <Firebase ID token>
Content-Type: image/jpeg | image/png | image/webp
Body: raw bytes
```

Response:

```json
{
  "storageId": "...",
  "url": "https://.../api/storage/...",
  "contentType": "image/jpeg",
  "size": 123456
}
```

Firebase ID tokens are verified by `convex/auth.config.ts`, so anonymous uploads
are rejected.
