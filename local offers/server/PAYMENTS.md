# Local Offers subscriptions and Razorpay

User-approved setup: live Razorpay account referenced from Learnly, manual monthly
renewal. Learnly source/configuration, remote app, API keys, website settings, plans,
capture settings and webhooks are not changed. No Razorpay recurring subscriptions,
mandates, global webhooks or account settings are created by this implementation.

## Plans

Amounts are fixed on the server in INR paise, never accepted from checkout input.
Owner Business Plan: first paid calendar month ₹199, later months ₹899.
Customer Standard Plan: two free calendar months once per identity, then ₹29/month.
Renewal becomes available after expiry. There is no automatic debit or saved mandate.
Trials and paid grants survive logout, role changes, reloads and service restarts.
Test/live ledgers are separate. Full refunds do not reset introductory eligibility.

## Flow

Authenticated `/local-offers/api/billing` endpoints:

| Method | Route | Action |
|---|---|---|
| GET | `/status` | Current role's plan, real expiry, price, own order history; no secrets |
| POST | `/trial` | Start one-time customer free trial |
| POST | `/orders` | Reserve/reuse one pending server-priced order for this user/role/mode |
| POST | `/verify` | Verify Razorpay signature and fetch payment; match order/amount/currency and captured state |
| POST | `/check` | Recover a closed/lost checkout using the same owned local order ID |
| POST | `/webhook` | Optional signed raw-body handler; not registered in the shared merchant account |

Flutter Web loads Razorpay's official checkout, receives a payment result and asks
the backend to verify. A success callback alone never grants membership. Uncaptured,
failed, mismatched or forged payments do not activate access. Verified order/payment
IDs and transactional grants make duplicate callbacks idempotent. A receipt lookup
recovers an order created before a response was lost. Authorized-but-uncaptured
payments block another checkout and direct the user to Check payment.

Each minute the service reads up to ten due Local Offers orders to reconcile captured
payments and full refunds. It never creates orders or captures charges in this worker.
Only this app's stored IDs/receipts are reconciled. Shared merchant settings and
Skill2Job records are untouched. This polling and customer Check payment work without
modifying an existing shared-account webhook. Capture follows the merchant's existing
policy; an authorized payment remains pending until Razorpay reports it captured.

`POST /api/posts` now requires an active owner plan on the server, even if a client
changes its local flags. Existing published posts remain visible unless moderated.
Admin publishing remains a privileged management action. Customer premium UI uses
server trial/expiry state; app likes/follows currently remain browser-local features.

Admin `/api/admin/payments` lists only Local Offers orders. Dashboard revenue is gross
captured Local Offers amounts, excluding fully refunded orders. It is not bank payout
or fee-adjusted income; partial refunds and fees are not separately reported.

## Configuration and deployment

`.razorpay.local` contains the authorized copied key/secret and a generated optional
webhook secret. It is git-ignored and excluded from bundles/archives. Production uses
`RAZORPAY_CONFIG_PATH=/var/lib/local-offers/razorpay.env`, owned by `localoffers`, 0600.
Only the public key ID and owned checkout details reach the browser.
Do not put secrets into Flutter assets, source constants, logs or browser storage.

Tables in the existing SQLite DB: billing_trials, billing_orders, billing_webhooks.
Accounts/posts are retained. Invalid/missing gateway configuration fails closed for
paid publishing. The old UI-only activation flags and fake payment method/dates are
replaced with verified state and real expiry/history.

Validation: 6 billing integration tests; existing 19 auth/admin/post API tests;
19 Flutter tests; clean analyzer; production web build. Live key authentication is
tested with a read-only gateway request, not a real charge. A real checkout/capture
cannot be claimed until an actual customer completes their own payment.

Official references:
- https://razorpay.com/docs/payments/payment-gateway/web-integration/standard/integration-steps/
- https://razorpay.com/docs/webhooks/validate-test/
