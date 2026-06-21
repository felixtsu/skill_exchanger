-- ============================================================
-- 016_separate_buyer_seller_roles.sql
-- A profile has one marketplace role: buyer or seller.
-- ============================================================

-- Repair the two seeded/demo buyer profiles and remove buyer-created offers
-- from the public catalogue without deleting workshop data.
update profiles
set is_host = false
where id in (
  '86ab6827-dc53-4a29-b64f-2214f8c461c9'::uuid,
  'a0000005-0000-0000-0000-000000000005'::uuid
);

update listings
set is_active = false
where host_id in (
  '86ab6827-dc53-4a29-b64f-2214f8c461c9'::uuid,
  'a0000005-0000-0000-0000-000000000005'::uuid
);

-- Enforce role separation at the database boundary. UI routing is only a
-- convenience; these policies remain authoritative for direct REST calls.
drop policy if exists "listings_auth_insert" on listings;
create policy "listings_seller_insert" on listings for insert
  with check (
    auth.uid() = host_id
    and exists (
      select 1 from profiles
      where profiles.id = auth.uid()
        and profiles.is_host = true
    )
  );

drop policy if exists "orders_guest_insert" on orders;
create policy "orders_buyer_insert" on orders for insert
  with check (
    auth.uid() = guest_id
    and exists (
      select 1 from profiles
      where profiles.id = auth.uid()
        and profiles.is_host = false
    )
  );

-- Account role and server-owned seller settings cannot be changed by the
-- signed-in user after account creation.
create or replace function prevent_self_verification()
returns trigger as $$
begin
  if auth.role() = 'authenticated' then
    if old.is_host is distinct from new.is_host then
      raise exception 'account role can only be changed by an admin';
    end if;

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

-- Derive all commercial fields from the listing and reject self-orders even
-- if a caller bypasses the Flutter UI.
create or replace function set_order_snapshot()
returns trigger as $$
declare
  listing_price int;
  listing_host uuid;
  host_program seller_program;
  host_strategy settlement_strategy;
  host_fee_bps int;
  guest_is_seller boolean;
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

  if new.guest_id = listing_host then
    raise exception 'host cannot order their own listing';
  end if;

  select is_host into guest_is_seller
  from profiles
  where id = new.guest_id;

  if guest_is_seller is null then
    raise exception 'buyer profile % does not exist', new.guest_id;
  end if;

  if guest_is_seller then
    raise exception 'seller accounts cannot place orders';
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
