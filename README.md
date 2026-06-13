# Pro Marketplace

Flutter + Supabase marketplace demo for the webapp2606 workshop.

The product model is a two-sided professional services marketplace:

- Hosts publish fixed-price service packages.
- Guests browse, order, pay in demo mode, receive delivery, and accept completion.
- The platform records a 10% fee and a 90% host payout.
- Current funds-flow version: the platform collects payment first; seller KYC/onboarding and Stripe payout happen later through a withdrawal flow.
- Layer A services show professional verification badges; Layer B services are ordinary skill services.

## Architecture Notes

Read [ARCHITECTURE_REVIEW.md](./ARCHITECTURE_REVIEW.md) for the architecture review, Stripe Connect decision, and production upgrade path.

Core backend rule: clients do not decide money or trust state.

- Order money snapshots are calculated in Postgres from the listing.
- Order status transitions are enforced by triggers.
- `is_verified` cannot be self-updated by authenticated users.
- `payouts` are generated when an order reaches `completed`; production should upgrade this into seller balances plus withdrawals.
- Seller withdrawals use Stripe Connect onboarding plus a server-side transfer from platform balance to the seller connected account.
- Seed profiles use stable demo UUIDs and do not require matching Auth users.

## Supabase Setup

Run the SQL files in this order:

1. `supabase/migrations/001_init_schema.sql`
2. `supabase/migrations/002_triggers.sql`
3. `supabase/migrations/003_storage.sql`
4. `supabase/migrations/004_demo_auth_accounts.sql`
5. `supabase/migrations/005_fix_demo_host_auth.sql`
6. `supabase/migrations/006_demo_dual_role_self_order.sql`
7. `supabase/migrations/007_stripe_checkout.sql`
8. `supabase/migrations/008_traditional_hk_demo_copy.sql`
9. `supabase/migrations/009_traditional_hk_runtime_demo_copy.sql`
10. `supabase/migrations/010_traditional_hk_demo_profile_names.sql`
11. `supabase/migrations/011_stripe_connect_withdrawals.sql`
12. `supabase/migrations/seed.sql`

`seed.sql` uses fixed demo UUIDs so the marketplace can be populated before any real login users exist.

## Environment

Create your local env values from `.env.example`, then pass them to Flutter with `--dart-define`.

```sh
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://bhfdccabwajjontkrdsn.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Supabase Edge Functions also need server-side secrets:

- `STRIPE_SECRET_KEY`
- `STRIPE_WEBHOOK_SECRET`
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `SITE_URL`
- `STRIPE_CONNECT_COUNTRY` (defaults to `HK`)

Stripe-related functions:

- `create-checkout-session`: buyer pays the platform.
- `stripe-webhook`: marks orders paid and syncs Connect account state.
- `setup-stripe-connect`: creates or refreshes seller onboarding.
- `request-payout`: transfers completed-order seller earnings to Stripe.

## Run

```sh
flutter pub get
flutter run -d chrome
flutter run -d ios
flutter run -d android
```

For iOS and Android, make sure the relevant simulator/emulator is running first.

## Deploy Web To Vercel

Vercel does not provide Flutter in its default build image, so the most reliable workshop path is local Flutter build, then static deploy:

```sh
export SUPABASE_URL=https://bhfdccabwajjontkrdsn.supabase.co
export SUPABASE_ANON_KEY=your-anon-key

bash scripts/build_web_for_vercel.sh
vercel deploy build/web --prod
```

The script copies `vercel.static.json` into `build/web/vercel.json` so Flutter's client-side routes rewrite to `index.html`.

## Test

```sh
flutter analyze
flutter test
```

## MVP Scope

Included:

- Supabase Auth profile model
- Listings CRUD
- Orders state machine
- Reviews
- Payout simulation
- Stripe Connect seller onboarding and post-completion withdrawal transfer
- Storage buckets for avatars and deliverables
- RLS policies for participant-only order and payout access

Not included:

- Real KYC or professional license workflow
- Refunds, disputes, invoices, or tax handling
- Push notifications
- Production search/recommendation
