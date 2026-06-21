# Pro Marketplace

Flutter + Supabase marketplace demo for the webapp2606 workshop.

The product model is a two-sided professional services marketplace:

- Hosts publish fixed-price service packages.
- Guests browse, order, pay in demo mode, receive delivery, and accept completion.
- Buyer browse, order, Checkout, and fulfillment screens stay the same across seller programs.
- Seller program and settlement strategy are server-owned and snapshotted onto every order.
- Directory sellers collect directly; invited and self-serve Connect sellers can use destination charges; the advanced path keeps platform-first collection and later transfers.
- Layer A services show professional verification badges; Layer B services are ordinary skill services.

## Seller Programs

| Program | Business model | Default settlement |
|---------|----------------|--------------------|
| `directory` | Seller pays listing/subscription fees and collects from buyers directly | `external_seller` |
| `invite_connect` | Admin-approved sellers complete hosted onboarding, platform commission | `destination_charge` |
| `self_serve_connect` | Seller self-service onboarding and capability gating | `destination_charge` |

`seller_program` describes how a seller joins and is operated. `settlement_strategy` independently describes how each order moves money:

- `external_seller`: seller-owned payment path; no platform payout ledger.
- `destination_charge`: Checkout routes the seller share to the connected account and keeps an application fee.
- `platform_transfer`: platform Checkout first, completion creates an internal available balance, and withdrawal creates a Connect Transfer.

Existing orders keep immutable snapshots, so changing a seller's program never rewrites historical commercial terms.

## Architecture Notes

Read [ARCHITECTURE_REVIEW.md](./ARCHITECTURE_REVIEW.md) for the architecture review, Stripe Connect decision, and production upgrade path.

Core backend rule: clients do not decide money or trust state.

- Order money snapshots are calculated in Postgres from the listing.
- Seller program, settlement strategy, and application-fee policy are copied into immutable order snapshots.
- Order status transitions are enforced by triggers.
- Trust, Stripe, and seller-payment configuration cannot be self-updated by authenticated users.
- `payouts` are generated only for completed `platform_transfer` orders.
- Destination-charge and external-seller orders never create a fake platform withdrawal balance.
- Seed profiles use stable demo UUIDs and do not require matching Auth users.

## Supabase Setup

This demo connects directly to the hosted Supabase project configured by
`SUPABASE_URL` and `SUPABASE_ANON_KEY`. Running the Flutter app, testing the
workshop flow, and deploying the web build do not require Docker, Colima, a VM,
or a local Supabase stack.

> **Agent note:** Do not run `supabase start` as part of the normal setup or
> verification flow. That command creates a separate local Supabase stack in
> Docker and may depend on Colima on macOS. It is unrelated to the hosted
> runtime used by this demo. Use it only when someone explicitly asks for an
> isolated local Supabase environment.

Apply the SQL files to the hosted Supabase project in this order, using the
Supabase dashboard SQL editor or an explicitly configured remote migration
workflow:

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
12. `supabase/migrations/012_seller_program_modes.sql`
13. `supabase/migrations/013_demo_seller_program_accounts.sql`
14. `supabase/migrations/014_repair_demo_seller_auth.sql`
15. `supabase/migrations/015_repair_demo_auth_token_columns.sql`
16. `supabase/migrations/016_separate_buyer_seller_roles.sql`
17. `supabase/migrations/017_cleanup_role_orders_and_reviews.sql`
18. `supabase/migrations/018_directory_order_messages.sql`
19. `supabase/migrations/seed.sql`

`seed.sql` uses fixed demo UUIDs so the marketplace can be populated before any real login users exist.

Workshop password for all demo accounts: `DemoPass2606!`

- Buyer: `buyer.demo.2606@cubicbird.com`
- Stage 1 Directory seller: `host.demo.2606@cubicbird.com`
- Stage 2 Invite Connect seller: `invite.demo.2606@cubicbird.com`
- Stage 3 Self-serve Connect seller: `selfserve.demo.2606@cubicbird.com`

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

- `create-checkout-session`: routes the same buyer action using the order's server-owned settlement snapshot.
- `stripe-webhook`: marks orders paid and syncs Connect account state.
- `setup-stripe-connect`: approved invite sellers and self-serve sellers create or refresh Stripe hosted onboarding; the `seller_program` assignment remains admin-owned.
- `create-connect-dashboard-link`: creates an on-demand, single-use Express Dashboard login link for the authenticated connected seller.
- `request-payout`: only `platform_transfer` sellers can transfer completed-order earnings to a connected account.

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
- Three seller business programs behind one buyer experience
- Server-side Checkout routing and immutable order settlement snapshots
- Stripe Connect destination-charge parameters
- Self-serve Connect onboarding and advanced post-completion transfer
- Storage buckets for avatars and deliverables
- RLS policies for participant-only order and payout access

Not included:

- Production Accounts v2 provisioning for invited sellers
- Real KYC or professional license workflow
- Refunds, disputes, invoices, or tax handling
- Push notifications
- Production search/recommendation
