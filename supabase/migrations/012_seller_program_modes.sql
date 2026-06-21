-- ============================================================
-- 012_seller_program_modes.sql
-- Seller business stages and immutable order settlement snapshots.
-- ============================================================

create type seller_program as enum (
  'directory',
  'invite_connect',
  'self_serve_connect'
);

create type settlement_strategy as enum (
  'external_seller',
  'destination_charge',
  'platform_transfer'
);

alter table profiles
  add column if not exists seller_program seller_program not null default 'directory',
  add column if not exists settlement_strategy settlement_strategy not null default 'external_seller',
  add column if not exists application_fee_bps int not null default 0
    check (application_fee_bps between 0 and 10000),
  add column if not exists external_payment_url text;

alter table orders
  add column if not exists seller_program_snapshot seller_program not null default 'directory',
  add column if not exists settlement_strategy_snapshot settlement_strategy not null default 'external_seller',
  add column if not exists application_fee_bps_snapshot int not null default 0
    check (application_fee_bps_snapshot between 0 and 10000);

-- Existing demo rows used the platform-first withdrawal model.
update profiles
set
  seller_program = 'self_serve_connect',
  settlement_strategy = 'platform_transfer',
  application_fee_bps = 1000;

-- This is a one-time backfill of immutable commercial fields, not an order
-- lifecycle transition. Existing terminal orders are intentionally protected
-- by this trigger, so suspend it only for the migration transaction.
alter table orders disable trigger order_status_transition;

update orders
set
  seller_program_snapshot = 'self_serve_connect',
  settlement_strategy_snapshot = 'platform_transfer',
  application_fee_bps_snapshot = 1000;

alter table orders enable trigger order_status_transition;

-- Three workshop sellers demonstrate the business roadmap. A fourth seller
-- keeps the advanced delayed-settlement model visible in seeded marketplace data.
update profiles
set
  seller_program = 'directory',
  settlement_strategy = 'external_seller',
  application_fee_bps = 0
where id = 'a0000001-0000-0000-0000-000000000001';

update profiles
set
  seller_program = 'invite_connect',
  settlement_strategy = 'destination_charge',
  application_fee_bps = 1000
where id = 'a0000002-0000-0000-0000-000000000002';

update profiles
set
  seller_program = 'self_serve_connect',
  settlement_strategy = 'destination_charge',
  application_fee_bps = 1000
where id = 'a0000003-0000-0000-0000-000000000003';

-- Seller program and settlement configuration are server/admin-owned.
create or replace function prevent_self_verification()
returns trigger as $$
begin
  if auth.role() = 'authenticated' then
    if old.is_verified is distinct from new.is_verified then
      raise exception 'is_verified can only be changed by an admin';
    end if;

    if old.stripe_account_id is distinct from new.stripe_account_id
      or old.stripe_onboarding_status is distinct from new.stripe_onboarding_status
      or old.stripe_charges_enabled is distinct from new.stripe_charges_enabled
      or old.stripe_payouts_enabled is distinct from new.stripe_payouts_enabled then
      raise exception 'Stripe Connect fields can only be changed by the server';
    end if;

    if old.seller_program is distinct from new.seller_program
      or old.settlement_strategy is distinct from new.settlement_strategy
      or old.application_fee_bps is distinct from new.application_fee_bps
      or old.external_payment_url is distinct from new.external_payment_url then
      raise exception 'seller payment configuration can only be changed by an admin';
    end if;
  end if;

  return new;
end;
$$ language plpgsql;

-- The database, not Flutter, chooses the seller and commercial terms.
create or replace function set_order_snapshot()
returns trigger as $$
declare
  listing_price int;
  listing_host uuid;
  host_program seller_program;
  host_strategy settlement_strategy;
  host_fee_bps int;
  demo_dual_role_user uuid := '86ab6827-dc53-4a29-b64f-2214f8c461c9';
begin
  select
    l.price_cents,
    l.host_id,
    p.seller_program,
    p.settlement_strategy,
    p.application_fee_bps
  into
    listing_price,
    listing_host,
    host_program,
    host_strategy,
    host_fee_bps
  from listings l
  join profiles p on p.id = l.host_id
  where l.id = new.listing_id
    and l.is_active = true;

  if listing_price is null then
    raise exception 'listing % is not available', new.listing_id;
  end if;

  if new.guest_id = listing_host and new.guest_id != demo_dual_role_user then
    raise exception 'host cannot order their own listing';
  end if;

  new.host_id := listing_host;
  new.price_cents := listing_price;
  new.seller_program_snapshot := host_program;
  new.settlement_strategy_snapshot := host_strategy;
  new.application_fee_bps_snapshot := host_fee_bps;
  new.platform_fee_cents := round(listing_price * host_fee_bps / 10000.0)::int;
  new.host_payout_cents := listing_price - new.platform_fee_cents;
  new.status := coalesce(new.status, 'created');

  if auth.role() = 'authenticated' and new.status != 'created' then
    raise exception 'new orders must start as created';
  end if;

  return new;
end;
$$ language plpgsql;

create or replace function check_order_status_transition()
returns trigger as $$
begin
  if old.listing_id is distinct from new.listing_id
    or old.guest_id is distinct from new.guest_id
    or old.host_id is distinct from new.host_id
    or old.price_cents is distinct from new.price_cents
    or old.platform_fee_cents is distinct from new.platform_fee_cents
    or old.host_payout_cents is distinct from new.host_payout_cents
    or old.seller_program_snapshot is distinct from new.seller_program_snapshot
    or old.settlement_strategy_snapshot is distinct from new.settlement_strategy_snapshot
    or old.application_fee_bps_snapshot is distinct from new.application_fee_bps_snapshot then
    raise exception 'order commercial fields cannot be changed';
  end if;

  new.paid_at := old.paid_at;
  new.delivered_at := old.delivered_at;
  new.completed_at := old.completed_at;

  if old.status in ('completed', 'cancelled', 'disputed') then
    raise exception 'terminal status % cannot transition', old.status;
  end if;

  if new.status = 'cancelled' then
    if auth.uid() is distinct from old.guest_id
      and auth.uid() is distinct from old.host_id then
      raise exception 'only order participants can cancel';
    end if;
    return new;
  end if;

  if old.status = 'created' and new.status not in ('paid', 'cancelled') then
    raise exception 'created can only transition to paid or cancelled';
  end if;
  if old.status = 'created' and new.status = 'paid' then
    if auth.uid() != old.guest_id then
      raise exception 'only the guest can pay an order';
    end if;
    new.paid_at := now();
  end if;

  if old.status = 'paid' and new.status not in ('in_progress', 'cancelled') then
    raise exception 'paid can only transition to in_progress or cancelled';
  end if;
  if old.status = 'paid' and new.status = 'in_progress' then
    if auth.uid() != old.host_id then
      raise exception 'only the host can start an order';
    end if;
  end if;

  if old.status = 'in_progress' and new.status not in ('delivered', 'cancelled') then
    raise exception 'in_progress can only transition to delivered or cancelled';
  end if;
  if old.status = 'in_progress' and new.status = 'delivered' then
    if auth.uid() != old.host_id then
      raise exception 'only the host can deliver an order';
    end if;
    new.delivered_at := now();
  end if;

  if old.status = 'delivered' and new.status not in ('completed', 'disputed') then
    raise exception 'delivered can only transition to completed or disputed';
  end if;
  if old.status = 'delivered' and new.status in ('completed', 'disputed') then
    if auth.uid() != old.guest_id then
      raise exception 'only the guest can accept or dispute delivery';
    end if;
    if new.status = 'completed' then
      new.completed_at := now();
    end if;
  end if;

  return new;
end;
$$ language plpgsql;

-- Only the platform-transfer strategy creates an internal withdrawable balance.
create or replace function generate_payout_on_completion()
returns trigger as $$
begin
  if new.status = 'completed'
    and old.status != 'completed'
    and new.settlement_strategy_snapshot = 'platform_transfer' then
    insert into payouts (
      order_id,
      host_id,
      amount_cents,
      platform_fee_cents,
      currency,
      status,
      released_at
    )
    values (
      new.id,
      new.host_id,
      new.host_payout_cents,
      new.platform_fee_cents,
      'HKD',
      'pending',
      null
    );
  end if;
  return new;
end;
$$ language plpgsql security definer set search_path = public;
