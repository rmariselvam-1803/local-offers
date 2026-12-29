# Local Offer Shop

Flutter Web & Mobile application hosted on **Firebase Hosting** with **Supabase** (Auth, Postgres + RLS, Storage, and Edge Functions).

## Architecture

- **Frontend (`Mobile/`):** Flutter application (`Mobile/lib/`) with web PWA support (`Mobile/web/`) and Admin Panel (`Mobile/web/admin/`).
- **Hosting:** Firebase Hosting (`local-offers-shop-26`, `https://local-offers-shop-26.web.app/`) serving `Mobile/build/web`.
- **Backend (`supabase/`):**
  - **Database:** Postgres tables (`profiles`, `user_roles`, `shops`, `posts`, `post_media`, `shop_follows`, `customer_post_activity`, `subscriptions`, `notifications`, `notification_reads`, `administrators`, `admin_sessions`, `admin_audit`, `admin_preferences`) with Row-Level Security.
  - **Storage:** Public media buckets `post-media`, `shop-images`, and `customer-photos` with user-scoped upload/delete RLS policies.
  - **Edge Functions:** `phone-auth` (10-digit mobile + password auth) and `admin-api` (protected admin dashboard APIs).

## Build & Deploy

From `Mobile/`:

```powershell
flutter analyze --no-pub
flutter test --no-pub
flutter build web --base-href /
```

From the project root:

```powershell
npx -y firebase-tools@latest deploy --only hosting
```

## Audio Adapter Checks

```powershell
npm run test:audio
```
