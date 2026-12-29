# Admin API

Implemented and deployed to Freshlyfish on 30 October 2026.
Live admin: `https://freshlyfish.starlosoft.com/local-offers/admin/`.
Deployment and backup details are recorded in `LIVE_STATUS.md`.
Admin pages and APIs use the existing origin and SQLite file (`AUTH_DB_PATH`).
Start with Node 24+: `npm ci`, `npm run admin:bootstrap`, `npm start`.
Open `http://127.0.0.1:5173/local-offers/admin/`.

Bootstrap is a server-local command only. It refuses to replace an existing admin.
The generated login is stored in `.admin-credentials.local` in the working directory.
Keep it out of web roots, Git, archives and logs. No default/shared admin password.

Authentication: administrator-only `lo_admin` cookie, HttpOnly, SameSite=Strict,
Secure on HTTPS, path `/local-offers/api/admin`, eight-hour absolute expiry.
Session tokens are SHA-256 hashed in SQLite. Passwords use salted scrypt.
Five incorrect passwords lock the admin for 15 minutes; an IP limiter and two
concurrent password comparisons bound login work. All mutations require an exact
configured Origin and `X-Local-Offers: 1`. JSON requests are limited to 16 KiB.

Base: `/local-offers/api/admin`.

| Method | Route | Purpose |
|---|---|---|
| POST | `/login` | `{username,password}`; creates separate admin session |
| GET | `/me` | Current administrator, no secrets |
| POST | `/logout` | Revoke current admin session |
| GET | `/workspace?days=30` | UI snapshot, up to 1,000 records per collection with truncation flag |
| GET | `/dashboard?days=30`, `/analytics?days=30` | Real totals, daily counts, categories; periods 7/30/90 |
| GET | `/shops`, `/offers`, `/customers` | `q`, `status`, `offset`, `limit` (1–100), `archived=1` (include) or `only` |
| GET | `/{collection}/{id}` | A record including archive status |
| POST | `/shops` | `{ownerId,name,area,category,status}`; existing owner, one shop per identity |
| PATCH | `/shops/{id}` | Name, area, category, Active/Pending/Inactive; owner immutable |
| POST | `/offers?shopId=...` | Multipart `post` JSON + 1–3 `photos`, optional `music` |
| PATCH | `/offers/{id}` | Name, description, end date, Active/Expired; cannot change owner |
| PATCH | `/customers/{id}` | Display name, area, Active/Inactive; phone/email immutable |
| DELETE | `/{collection}/{id}` | Recoverable archive, no hard deletion of accounts/posts/media |
| POST | `/{collection}/{id}/restore` | Clear archive marker; previous status is preserved |
| GET | `/owners` | Existing active owner identities for shop creation |
| GET/PATCH | `/settings` | Preferences `{name,email,city,alerts,digest}` |
| GET | `/activity` | Recent admin audit entries, no credentials |
| GET/HEAD | `/media/{id}` | Authenticated admin photo previews, no-store |

Offer multipart `post` uses the existing publisher fields: requestId (16–100 URL-safe
characters, reused for retries), shop, title, category, price, details, showPrice,
showPeriod, startDate, endDate. The server derives true shop/category/owner from shopId.
JPEG/PNG/WebP photos ≤5 MiB each; optional audio ≤25 MiB; total ≤39 MiB.

Additive tables: administrators, admin_sessions, admin_audit, admin_preferences,
user_roles, managed_shops, account_controls, post_controls. Existing users, passwords,
sessions, posts and media are retained. Roles are recorded on future sign-ins and
backfilled from sessions and existing owner posts. Historical customer roles cannot
be reconstructed if sessions and role history were already removed.

Inactive/archived accounts cannot sign in; their sessions are revoked. Inactive or
archived shops and moderated offers are filtered from public feed/detail/media APIs.
Public media now revalidates instead of using year-long immutable caching. Previously
downloaded/cached copies cannot be recalled. Users sign in again after reactivation.

Traffic, historical login events and completed payments are not currently recorded;
those metrics are unavailable rather than simulated. Email preferences do not send emails.
The UI loads up to 1,000 records per collection; CSV exports use the loaded records.

## Freshlyfish deployment

Use the existing scoped release/SQLite backup workflow. The bootstrap script is included
in new packages but does not run automatically. After deploying, create the administrator
as the service user in the private data directory:

```sh
cd /var/lib/local-offers
runuser -u localoffers -- /opt/local-offers/runtime/current/bin/node /opt/local-offers/current/scripts/bootstrap-admin.mjs
```

Credentials are then under `/var/lib/local-offers/.admin-credentials.local`, outside
the web root and owned by the service user. Retrieve through authorized SSH without
printing them in logs. Preserve existing SSL/DNS and other apps. Do not use the local
credential file as a production default.

Validation: 5 admin integration tests plus 14 existing auth/post tests passed.
Coverage includes separate privileges, origin rejection, logout, lockout, immutable
identities, owner-linked photo publishing, idempotency, edit/archive/restore, public
feed/media moderation, disabled-account login rejection and settings persistence.
