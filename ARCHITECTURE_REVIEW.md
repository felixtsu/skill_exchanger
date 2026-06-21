# Pro Marketplace Architecture Review

> Workshop 目标：用一个能跑通的 marketplace demo 讲清楚“平台型 webapp”的核心结构，并保留升级到 Web / iOS / Android 真实产品的路径。

## 结论

当前方向是对的：Flutter 三端 + Supabase Auth/Postgres/RLS 很适合 workshop。它能把“平台型产品”的重点放在双边用户、订单状态机、资金流和权限边界，而不是陷入多端工程细节。

最需要守住的边界是：客户端不能决定钱、身份认证结果、订单状态机合法性。Flutter 可以负责体验，Supabase/Postgres 必须负责平台规则。

## 当前架构

```mermaid
flowchart LR
  subgraph Clients["Flutter clients"]
    Web["Web"]
    IOS["iOS"]
    Android["Android"]
  end

  subgraph Supabase["Supabase backend"]
    Auth["Auth"]
    DB["Postgres + RLS"]
    Storage["Storage"]
    Triggers["Triggers"]
  end

  Web --> Supabase
  IOS --> Supabase
  Android --> Supabase
  Auth --> DB
  DB --> Triggers
  Storage --> DB
```

## What Is Strong

- One backend for three clients: good workshop story, low operational overhead.
- Data model has the right marketplace nouns: `profiles`, `listings`, `orders`, `reviews`, `payouts`.
- `orders.status` is explicit and teachable: `created -> paid -> in_progress -> delivered -> completed`.
- Layer A/B service design is useful: professional services need trust signals, skill services need lower friction.
- Payout simulation is the right MVP scope. It teaches the money flow without requiring real KYC, webhooks, disputes, or compliance setup.

## Issues Fixed

- RLS policies referenced `old.status`. Postgres RLS policies cannot use trigger variables like `old`, so the migration would fail.
- Client-created orders could previously submit `host_id`, `platform_fee_cents`, and `host_payout_cents`. Money fields are now calculated by a database trigger from the listing snapshot.
- A user could previously update their own `is_verified`. A trigger now blocks self-verification for authenticated users.
- Payouts now have a unique `order_id`, preventing duplicate payout rows for the same completed order.
- Seed profiles no longer require matching `auth.users` rows, so demo data can load before real workshop users sign in.

## Remaining Architecture Risks

- Seed data inserts historical non-`created` orders. This is acceptable for SQL Editor demo seeding, but app-created orders are constrained to start at `created`.
- `profiles.id` is not a hard foreign key to `auth.users` in the demo schema. This keeps seeding simple. For production, restore the FK or add cleanup for orphaned profiles.
- Real payment is not implemented. The `paid` state is a demo transition, not a Stripe-confirmed payment.
- Storage deliverable access relies on `deliverable_url` matching object names. For production, store a normalized `deliverable_object_path` instead of parsing URLs.
- Search is partly client-side. Fine for 30 demo listings; for real use, move keyword and price filters into Postgres queries or full-text search.
- Reviews are public and immutable, which is simple and teachable. Real products usually need moderation and abuse handling.

## Seller Programs And Funds Flow

The buyer experience is shared. The seller profile chooses a server-owned business program, while every order stores an immutable settlement snapshot:

| Seller program | Default settlement | Seller experience |
|----------------|--------------------|-------------------|
| Directory | External seller payment | Listing fee model; no Connect balance in the platform |
| Invite Connect | Destination charge | Admin-approved seller completes hosted onboarding |
| Self-serve Connect | Destination charge | Seller starts hosted onboarding and the app follows capabilities |

The existing platform-first withdrawal path remains available as the independent `platform_transfer` strategy. It is an advanced teaching example, not the mandatory next step after self-serve onboarding.

Server invariants:

- Flutter never sends or selects settlement strategy during Checkout.
- Postgres copies seller program, settlement strategy, fee basis points, seller, and price into the order.
- `create-checkout-session` routes from the order snapshot.
- Only `platform_transfer` completion generates a row in `payouts`.
- `request-payout` rejects every other settlement strategy.

Directory payment can share the app's order shell, but a real external seller payment does not give the platform the same receipt and webhook guarantees. The workshop sandbox can simulate success; production must integrate a seller-owned payment callback or keep payment confirmation manual.

## Production Upgrade Path

1. Add columns:

```sql
alter table profiles add column stripe_account_id text;
alter table profiles add column stripe_charges_enabled boolean not null default false;
alter table profiles add column stripe_payouts_enabled boolean not null default false;

alter table orders add column stripe_payment_intent_id text;
alter table orders add column stripe_checkout_session_id text;

alter table payouts add column stripe_transfer_id text;
```

2. Add server-only endpoints or Supabase Edge Functions:

- `setup-stripe-connect`
- `create-checkout-session`
- `stripe-webhook`
- `request-payout`

3. Change state source of truth:

- `created -> paid` only after Stripe webhook confirms payment.
- `completed -> payout pending` creates seller available balance.
- `pending payout -> released` only after Stripe transfer succeeds.
- App buttons request actions; server/webhooks commit money state.

4. Keep Flutter SDK out of the Connect secret path:

- Frontend can use publishable keys or hosted Checkout links.
- Secret keys, account creation, application fees, transfers, and webhooks must stay server-side.

## Workshop Talking Point

The core platform lesson is not “how to call Stripe”. It is:

> A platform product is a trusted state machine around many users' money, rights, work, and reputation.

Stripe Connect is just the real payment rail. The demo should first make the state machine visible, then show where Stripe plugs in.
