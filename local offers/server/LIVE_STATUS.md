# Live deployment — 27 October 2026

## Local Offers push notification implementation — 30 October 2026

Firebase connection subsequently enabled using dedicated project `local-offers-a1c09`.
Web app configuration, public VAPID key and service-account credentials installed outside
the public release at `/var/lib/local-offers/firebase.env` and
`/var/lib/local-offers/firebase-service-account.json`, mode 0600, owned by localoffers.
FCM validate-only request passed without sending a notification. Live push admin API
reports configured true, zero devices registered as of this check. Actual device delivery
requires opt-in and remains untested. Existing Freshlyfish apps return 200 and data counts
remain 7 users, 1 post, 2 media. Native Android SDK integration is still pending.

Release: `/opt/local-offers/releases/20261030T153455Z`.
Backup: `/opt/local-offers/backups/20261030T153455Z`, including online SQLite backup.
Build SHA256: `212d92b5c3728d06957cdec835b177018363a0686f43922d9f86e218781bf97a`.

Deployed app-scoped device registration, notification settings controls, protected admin
notification page at `/local-offers/admin/#push`, and transactional new-offer queue.
At initial release Firebase configuration was absent: live API reported `configured:false` and zero
registered devices. Actual notification sending is not enabled or delivery-tested.
Freshlyfish Firebase app, PHP notification API, keys and token database were not changed.

Validation: 26 API tests, clean Flutter analyzer, successful production build.
Live push API/admin authentication/origin protection/assets verified without sending
notifications. Existing FreshlyAPI, app, Beyond and Local Offers all return 200.
Data counts remain 7 users, 1 post and 2 media records.

## Manual subscription renewals + Razorpay — 30 October 2026

Release: `/opt/local-offers/releases/20261030T141841Z`.
Backup: `/opt/local-offers/backups/20261030T141841Z`, including SQLite WAL data.
User approved the existing Learnly live merchant credential and manual monthly renewal.
Learnly code/server/configuration and Razorpay keys, website settings, capture policy,
plans and webhooks were not modified. No recurring mandate or account-wide webhook
was created. Local Offers credentials are private under `/var/lib/local-offers/razorpay.env`.

Owner: first paid calendar month ₹199, later ₹899. Customer: one two-calendar-month
free trial per identity, then ₹29/month. No automatic debit. Server-priced orders,
signature + captured amount/currency verification, durable grants, pending recovery,
expiry handling and payment history replace the old UI-only activation flags.
Owner publishing is now server-gated by an active paid plan. Existing posts remain.
Only Local Offers order IDs are reconciled periodically for capture/full refund status.
Admin Payments and verified gross revenue use this app's SQLite records only.

Validation: 6 billing tests plus 19 auth/admin/post tests; 19 Flutter tests; clean
analyzer and production build. Live read-only Razorpay authentication accepted;
protected billing API, admin login/workspace/Payments page, existing apps/services
and build hash verified. No live order or real payment was created for testing.
Users/posts/media stayed at 7 / 1 / 2. Actual customer payment completion has not
been claimed. See `PAYMENTS.md` for reconciliation and reporting limits.
Flutter main.dart.js SHA-256:
`0e8a90c918eb48b34c8ac76c4a01469c223c4477d0b641c379d905d04725ff33`.

## Authenticated admin backend — 30 October 2026

Live: `https://freshlyfish.starlosoft.com/local-offers/admin/`.
Release: `/opt/local-offers/releases/20261030T134143Z`.
Backup: `/opt/local-offers/backups/20261030T134143Z`, including SQLite WAL data.
Admin HTML/CSS/JS now uses the protected Node/SQLite admin APIs. Separate administrator
credentials were generated as the service user outside the web root; the user's private
local copy is `.admin-freshlyfish-credentials.local` (never included in release archives).
Owner-linked shop/offer management, customer status, recoverable archive/restore,
settings and real dashboard counts are enabled. No simulated traffic/payment metrics.
Live admin login, Secure/HttpOnly/SameSite cookie, workspace/analytics, origin rejection
and logout revocation all passed. Synthetic owner publish/customer feed/photo/music
range/idempotency checks and same-phone/password identity checks passed and cleaned
only their own disposable records. Users/posts/media counts matched before and after:
7 users, 1 post, 2 media objects. Existing Freshlyfish APIs/apps and SSL remained healthy.
Flutter build SHA-256 (unchanged UI build):
`60918407b307ab6e863d451e0e73dbc6e203f376e29cd56768627984d5c0874b`.

## In-image shop header and Follow — 29 October 2026

Release: `/opt/local-offers/releases/20261029T144154Z`.
Backup: `/opt/local-offers/backups/20261029T144154Z`.
Customer, owner and single-post views now use a portrait image with an overlaid shop
icon/name, Follow toggle and post menu. Speaker/progress remain within the image;
a pink View offer action and dark reaction row follow it. Original demo artwork is
framed to avoid duplicated baked-in headers. Uploaded photos retain their actual source.
Follow is an account-scoped browser preference, not a server followers relationship.
Validation: 19 Flutter tests passed, clean analyzer, production build, HTTPS health,
anonymous session 401, matching build hash and existing Freshlyfish services healthy.
main.dart.js SHA-256:
`60918407b307ab6e863d451e0e73dbc6e203f376e29cd56768627984d5c0874b`.

## Persistent owner posts + customer feed — 29 October 2026

Latest release: `/opt/local-offers/releases/20261029T141258Z`.
Backup: `/opt/local-offers/backups/20261029T141258Z`, including committed SQLite WAL data,
the previous release pointer, service unit and Nginx/static-app backups.
Authenticated, password-secured/Google owner sessions can now publish posts using
`POST /local-offers/api/posts`. Customer sessions cannot publish. Metadata and 1–3 photo
BLOBs plus optional music are committed atomically to SQLite `posts`/`post_media`.
`GET /local-offers/api/posts` returns the same newest published posts to both home feeds;
media GET/HEAD supports immutable public photos and byte-range music playback.
The browser now chooses real photos, resizes them, uploads selected music on Publish,
waits for the API response before showing success, and opens the actual saved post.
Home feeds refresh after publishing, every 15 seconds, on app resume and by pull-to-refresh.
Existing demo posts remain below live posts; reaction/comment/save state is still local.
Post music playback retains the 30-second cap and the subtle in-photo progress/speaker controls.
Repeated owner request IDs do not duplicate posts. Uploads validate sizes/signatures and reject SVG/HTML.
Validation: 20 Node tests, 19 Flutter tests, clean analyzer, production Flutter build, zero npm audit vulnerabilities.
Live synthetic-account verification passed owner publish, four media BLOBs, customer feed,
photo round-trip, music byte ranges, idempotent retry and rejected customer publishing.
The check removed only its own synthetic post/media/account; existing user content was preserved.
Current main.dart.js SHA-256:
`ee5a51dc331c25788e25bdd0ae648faeb579518ef3b01a598c11e178ef685f1b`.

## Stable mobile account + password — 28 October 2026

Latest release: `/opt/local-offers/releases/20261028T153824Z`.
Backup: `/opt/local-offers/backups/20261028T153824Z`, including SQLite's committed WAL data.
Mobile entry now requires a ten-digit number and an 8–128 character password for both roles.
`phone_accounts` maps each number to one stable opaque user ID; subsequent correct-password
sign-ins reopen that account after logout or on another device. Incorrect passwords do not
create users. Five failures temporarily lock that number's password login for 15 minutes.
Passwords are randomly salted, asynchronously hashed with scrypt and compared in constant time.
Only hashes are stored, and no password/hash is returned to the client. Number verification
still remains false because no OTP is sent. Google accounts and existing data remain separate.
Legacy duplicates are kept intact; the earliest profile is the canonical phone account.
An existing passwordless profile must set its first password using its owned session;
the refreshed app presents a password-setup screen before restoring its home. A signed-out
legacy profile requires support-assisted recovery rather than number-only account claiming.
Validation: 16 Node tests, 17 Flutter tests, clean analyzer and successful production build.
Production synthetic-account check passed registration, session restore, logout, correct-password
login to the same ID in another role, wrong-password rejection and SQLite hash storage.
Only that check's own generated test identity was removed afterward; no real accounts were deleted.
Current main.dart.js SHA-256:
`fee1bdf4689e23c55a6940106838a2549bab8514b1965cce7e72260acfe9092e`.

## No-OTP phone entry — 28 October 2026

Latest release: `/opt/local-offers/releases/20261028T150833Z`.
Backup: `/opt/local-offers/backups/20261028T150833Z`, including an online SQLite backup
covering committed WAL data, the previous release pointer/service unit and Nginx/static files.
The Mobile Number button now opens a ten-digit input form for both customer and owner roles.
The server validates ten ASCII digits, stores the number in SQLite `phone_profiles` with
`verified=0`, and creates the existing secure, role-specific seven-day session without an OTP.
Phone numbers are contact data rather than account-lookup credentials: another device entering
the same number cannot access an existing account; only its owned cookie resumes that profile.
Google identities and existing sessions are preserved. No Apple provider was deployed.
The profile settings display the entered number. The privacy page describes this flow.
Validation: 13 Node tests, 16 Flutter tests, clean Flutter analyzer, production web build.
Browser validation: local customer and live shop-owner number entry reached the appropriate home.
Live owner session restored the owner home/Add Post controls after a full refresh, with no runtime errors.
Read-only production SQLite check confirmed one phone profile stored and zero verified phone profiles.
HTTPS API healthy; anonymous `/api/auth/me` remains 401. Other Freshlyfish apps remain 200.
Current Flutter main.dart.js SHA-256:
`d5e6605156fb1e2f61b235a2647ee3ac206bfcb1eefd130834ba87bf5b8485c8`.

## Freshlyfish deployment — 28 October 2026

The updated local password successfully authenticated to the original Freshlyfish VPS.
Local Offers is now deployed at https://freshlyfish.starlosoft.com/local-offers/.
Release: `/opt/local-offers/releases/20261028T141222Z`.
Backup: `/opt/local-offers/backups/20261028T141222Z` (Nginx and previous static app).
The original `/var/www/local-offers` remains intact for rollback.
`local-offers.service` runs Node 24.22.1 as `localoffers`, bound only to 127.0.0.1:5183.
HTTPS health returned `{ok:true,googleEnabled:true}` and anonymous `/api/auth/me` returned 401.
Freshly API, `/app/`, `/beyond/`, and `/local-offers/` all returned 200; Nginx/PHP remained active.
Flutter main.dart.js matches the local build hash recorded below.
DNS, SSL, other application routes and existing databases were preserved.

Google origin validation on the historical Learnly client failed. A separate `Local Offers Login`
Google Cloud project (`sunlit-tea-513014-p4`) has been created in the authorized VEEGOOD account.
Dedicated OAuth client: `876319259598-tlpj4cmppikje7clrtgj8v77cjgapb1c.apps.googleusercontent.com`.
Freshlyfish HTTPS, 127.0.0.1:5173 and localhost:5173 origins are saved. Google audience is External,
In production, following the user's explicit policy/client/public-login approval.
The public homepage and `/local-offers/privacy.html` are saved in Google branding.
The server and local source use the dedicated client. The Google login page now sends
`Referrer-Policy: strict-origin-when-cross-origin` as recommended by GIS setup guidance;
API responses retain no-referrer. Existing API/security tests pass with this compatibility change.
The user confirmed phone account selection/login is now shown after the origin_mismatch fix.
No complete user account sign-in/session round trip has been independently verified yet.
Local preview is running again at http://127.0.0.1:5173/local-offers/.

## Removed from Learnly at the user's request

The `/local-offers/` Nginx route and `local-offers.service` were removed from the Learnly VPS.
Verification: Learnly `/app/` returned 200, removed Local Offers path returned 404,
`learnly-api.service` and Nginx remained active, Local Offers service was inactive.
The previous deployment is inactive and retained only as a rollback archive:
`/opt/local-offers-removed-20261027T151410Z`.
The target for further work is the original Freshlyfish server, `65.21.178.153`.
The user confirmed DNS and SSL already exist there. Root password transmission requires
the user's explicit approval after automatic approval review rejected the initial attempt.
That approval was subsequently granted. A fresh root SSH connection reached password
authentication, but the screenshot credential was rejected with `Permission denied`.
No Freshlyfish server files, DNS or SSL settings have been changed. Await verified access.

The supplied screenshot credential was subsequently extracted locally without printing its value.
A password-file SSH helper now verifies the existing known host key and uses that file without
putting the password on the command line. The host-key algorithm mismatch was resolved, but the
server still rejected the extracted credential (`client-authentication`). Current verified
credential entry or a configured SSH key is still required; no Freshlyfish deployment occurred.

## Historical deployment evidence (no longer active)

- Deployed on the existing Learnly VPS, `178.104.239.35`, with its existing SSH key.
- App: https://skill2job.starlosoft.com/local-offers/
- Node service: `local-offers.service`, bound to `127.0.0.1:5183`, running as unprivileged `localoffers`.
- Isolated official Node runtime: v24.22.1. Download verified against Node.js HTTPS SHA-256 checksums.
- Release: `/opt/local-offers/releases/20261027T150558Z`; symlink: `/opt/local-offers/current`.
- Backup: `/opt/local-offers/backups/20261027T150558Z/nginx.before.conf`.
- SQLite: `/var/lib/local-offers/auth.sqlite`, private service-owned directory.
- Existing Learnly `/app/`, API service and Nginx verified healthy after the scoped route addition.
- HTTPS app and API health returned 200; anonymous session endpoint returned 401 as expected.
- Flutter `main.dart.js` SHA-256 matches local build: `0e74e2008eca650bd753cc525c384ce21f2d28bac24d400e5cb3ce6f1adaddb0`.

Google login still needs the deployment origin in the existing Google Web client's Authorized
JavaScript origins. No real Google sign-in success is claimed until that is configured and tested.

The original `freshlyfish.starlosoft.com` resolves to a different VPS, `65.21.178.153`. It did not
accept the Learnly SSH key. Its live files and DNS were not changed. Keeping that original URL
requires access to its current server/routing; moving its DNS without checking the other hosted
services could affect the main site and is not part of this deployment.
