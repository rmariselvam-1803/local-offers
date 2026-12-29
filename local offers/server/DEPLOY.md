# Local Offers Node.js + Flutter Web deployment

Use Node.js 24 or newer (SQLite storage uses the built-in `node:sqlite`).
The dedicated Local Offers Web Client ID is configured in `server/config.mjs` and `.env.example`.
Only basic profile/email sign-in is requested; no Gmail inbox access or Google client secret is needed.

## Google Cloud setup (VEEGOOD ACADEMY account)

Project: `Local Offers Login` (`sunlit-tea-513014-p4`), client: `Local Offers Web`.
Client ID: `876319259598-tlpj4cmppikje7clrtgj8v77cjgapb1c.apps.googleusercontent.com`.
These **Authorized JavaScript origins** are configured (origin only, no `/local-offers/` path):

- `http://127.0.0.1:5173`
- `http://localhost:5173` (set local APP_ORIGIN to match the address used)
- `https://freshlyfish.starlosoft.com`

The Google app is published for external production users. The GIS popup ID-token flow does not
require an OAuth redirect URI. Your Chrome profile does not automatically
authenticate the app: choose the intended Google account in the actual Google popup.

## Local

Run `npm install`, then `npm run dev`. Open exactly `http://127.0.0.1:5173/local-offers/`.
The Google button opens a same-origin sign-in window with Google's account chooser.
The Node API verifies Google's token, checks its browser-bound nonce, stores the user,
and issues an HttpOnly session cookie. Refresh restores the role-specific session.

## Production (review before applying to the server)

1. Back up the existing `/local-offers/` web files and Nginx virtual host configuration.
2. Put this application in a dedicated directory (for example `/opt/local-offers`).
   Include `server/`, `scripts/`, `package.json`, `package-lock.json` and `Mobile/build/web/`.
3. Run `npm ci --omit=dev`. Copy `.env.example` to `.env` and set:

   ```dotenv
   APP_ORIGIN=https://freshlyfish.starlosoft.com
   PORT=5183
   HOST=127.0.0.1
   AUTH_DB_PATH=/var/lib/local-offers/auth.sqlite
   ```

4. Run `node scripts/preview-flutter.mjs` as an unprivileged persistent service.
   Grant that service user access to its database directory. Keep the database and `.env`
   outside the public web root; back up the database with the site's private data.
5. In the existing HTTPS virtual host, replace only the existing `/local-offers/` location:

   ```nginx
   location ^~ /local-offers/ {
       proxy_pass http://127.0.0.1:5183;
       proxy_set_header Host $host;
       proxy_set_header X-Forwarded-Proto $scheme;
       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
   }
   ```

6. Validate Nginx config before reloading. Confirm `/local-offers/api/health`, sign-in,
   refresh, both roles and logout over HTTPS. Preserve a rollback copy of the previous site.

Static-only cPanel hosting cannot run this Node authentication API without Node.js app support
or a separate Node server. Uploading only Flutter's build folder is insufficient for real sign-in.

## Current boundaries

The Mobile Number button accepts exactly ten ASCII digits and an 8–128 character password.
`phone_accounts` has one stable account per mobile number. Correct password sign-ins restore
the same opaque user ID after logout or in another browser; wrong passwords never create users.
Passwords use random 16-byte salts and asynchronous scrypt (N=32768, r=8, p=3), with constant-time
comparison. Five wrong attempts lock that phone's password login for 15 minutes. No OTP is sent;
`phone_profiles.verified` stays 0. Google accounts remain separate and verified through Google.
Legacy duplicates are preserved, and the earliest profile is the canonical account. Their first
password can only be set with the canonical profile's existing session; refresh presents a
password-setup gate. A signed-out legacy user needs support-assisted recovery, not number-only
claiming. Automatic password recovery is not implemented. Back up SQLite before deploying.

User identities, sessions, published posts and uploaded media persist in SQLite. Profiles/preferences
remain browser-local, namespaced per signed-in user and role. Reactions, comments and saves remain
local interactions; subscriptions and payments remain demonstrations.

## Published posts API

- `POST /local-offers/api/posts`: authenticated owner session, same-origin `X-Local-Offers: 1`,
  multipart form with one JSON `post` field, 1–3 `photos` files, optional `music` file.
- `GET /local-offers/api/posts`: latest 50 published posts, newest first, public.
- `GET /local-offers/api/posts/:id`: one published post.
- `GET|HEAD /local-offers/api/media/:id`: public immutable media; audio supports byte ranges.

Post JSON: `requestId` (16–100 alphanumeric/underscore/hyphen), `shop`, `title`, `category`,
`price`, `details`, booleans `showPrice`/`showPeriod`, ISO `startDate`/`endDate`.
Owner ID is taken from the server session, never the payload. Request IDs are unique per owner,
so retrying a publish does not create duplicates. Metadata and media are committed atomically.
Images: JPEG/PNG/WebP, max 5 MB each. Music: max 25 MB. Combined request: under 39 MB.
The browser resizes chosen photos to at most 2048 pixels on the longest side. Media types are
checked from file signatures; SVG/HTML are rejected. Files are SQLite BLOBs outside the web root.
The customer and owner home feeds refresh every 15 seconds, on app resume and with pull-to-refresh.
Owner publish refreshes its visible feed immediately. Both feed and single-post view show the
uploaded photo carousel and optional music, with the existing thirty-second playback limit.
Mobile-number sign-in is intentionally unavailable until a verified OTP service is connected.
Local Delete Account clears local settings and signs out; it does not delete the server identity.

Checks: `node --test server/auth-api.test.mjs`, Flutter analyze/tests, and live Google account sign-in.
The tests inject a verifier for security cases; they do not claim to complete a real Google consent flow.
