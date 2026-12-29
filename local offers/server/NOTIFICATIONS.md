# Local Offers web notifications

Status: implementation awaiting Firebase Web app, VAPID public key and private server credentials. Not deployed or tested against real FCM yet.

Existing reference project: `freshly-app-push` (Freshly Android). Do not modify its existing Android app, token database, sender, keys, subscriptions, service worker or PHP API.

Register a separate Firebase Web app named Local Offers Web without enabling Hosting. Configuration lives outside public artifacts:

```
FIREBASE_WEB_CONFIG={"apiKey":"public-web-api-key","authDomain":"freshly-app-push.firebaseapp.com","projectId":"freshly-app-push","messagingSenderId":"193184345145","appId":"separate-web-app-id"}
FIREBASE_VAPID_KEY=public-web-push-certificate-key
FIREBASE_CREDENTIALS_PATH=/var/lib/local-offers/firebase-service-account.json
```

Local configuration: `.firebase.local`. Production configuration: `/var/lib/local-offers/firebase.env`, loaded through `FIREBASE_CONFIG_PATH`. Both private config and service account must be 0600, owned by localoffers. Never put service-account JSON in Mobile/web, public, source archives, logs or chat. Use a dedicated server identity authorized to send FCM messages, not a shared key rotation. Do not change existing Freshlyfish keys or project permissions as a workaround.

The app requests browser permission only through Profile → Settings → Notifications → Enable on this device. Device tokens are stored in this app's SQLite database and bound to the authenticated account/role. Admin endpoints require the separate administrator session and same-origin header. Only Local Offers tokens are sent to; no shared FCM topic broadcast is used. Logout attempts token removal and unsubscribes this app's scoped push subscription.

Admin route: `/local-offers/admin/#push`. API: GET/POST `/local-offers/api/admin/push`, public configuration GET `/local-offers/api/push/config`, authenticated POST/DELETE `/local-offers/api/push/device`. Private server credentials are never returned.

New posts atomically enqueue notifications for opted-in customer devices; replays of the same post do not enqueue duplicates. Worker polls once per minute, up to 20 queued deliveries per pass, retries failures up to three times and excludes archived/inactive content/accounts. These are new-offer updates for all opted-in customers; favourite-shop-only targeting and expiry reminders are not implemented. Admin sends return provider acceptance counts, not proof of device display. A process crash after FCM accepts but before SQLite records acceptance can cause a repeat notification.

The service worker scope is `/local-offers/`. Existing Freshlyfish worker scopes are not changed. On iOS, web push requires a supported OS and Home Screen installation. Browser permission is always controlled by the user. Actual device delivery must be checked after configuration before claiming completion.

Validation: `node --test server/push-api.test.mjs`; full existing API suite; Flutter analyzer/build. Integration test uses a stub sender, never real customer tokens or live broadcasts.
