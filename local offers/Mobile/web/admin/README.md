# Local Offers admin

Responsive HTML/CSS/JavaScript connected to protected Node.js + SQLite APIs.
Open /local-offers/admin/ using the existing Node server (npm start).
Node 24+ is required. Run npm run admin:bootstrap once; generated credentials
are saved to .admin-credentials.local in the working directory, never printed.
Existing credentials are never overwritten. No public administrator signup.

Records come from the app database; old demo localStorage data is ignored.
Shop-owner posts are linked automatically. Add shops for existing unlinked owners;
add offers with 1–3 photos. Customer phone/email identities are read-only.
Editing status, archiving and restoration persist in SQLite and affect app access.
Archiving retains identities/media; inactive accounts cannot log in and lose sessions.

Dashboard totals, registration/publication counts and category breakdown are real.
Views/clicks and billing are not currently tracked, so no fake metrics are displayed.
Email preferences are saved but no outbound email delivery is implemented.
The UI loads up to 1,000 records per collection and labels truncated snapshots.
CSV exports include loaded records, never passwords/hashes/session tokens.

npm run test:api verifies admin and existing authentication/publishing behavior.
See server/ADMIN_API.md for routes and Freshlyfish deployment notes.
