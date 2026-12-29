# Local Offers Admin

Responsive HTML/CSS/JavaScript admin dashboard connected to the Supabase `admin-api` Edge Function.

Open `/admin/` on the Firebase Hosting deployment (`https://local-offers-shop-26.web.app/admin/`).

- Administrator accounts are stored in `public.administrators` with PBKDF2-HMAC-SHA256 salted password hashes and 8-hour sessions in `public.admin_sessions`.
- Shop, offer, customer, subscription, notification, and archive operations persist in Supabase Postgres and Supabase Storage.
- All changes are recorded in `public.admin_audit`.
