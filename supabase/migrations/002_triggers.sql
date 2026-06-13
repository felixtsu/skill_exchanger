-- ============================================================
-- 002_triggers.sql
-- Order state machine enforcement + payout-on-completion
-- ============================================================

-- -------------------------------------------------------
-- Keep profile verification admin-only.
-- Users can edit their profile, but cannot self-certify as verified.
-- Supabase Dashboard/manual SQL runs outside the authenticated JWT role.
-- -------------------------------------------------------
create or replace function prevent_self_verification()
returns trigger as $$
begin
  if auth.role() = 'authenticated'
    and old.is_verified is distinct from new.is_verified then
    raise exception 'is_verified can only be changed by an admin';
  end if;

  return new;
end;
$$ language plpgsql;

drop trigger if exists profile_verified_admin_only on profiles;
create trigger profile_verified_admin_only
  before update on profiles
  for each row execute function prevent_self_verification();

-- -------------------------------------------------------
-- Create trusted order money snapshots from listings.
-- Frontend may send these fields for convenience, but the database is
-- authoritative for host_id, price, platform fee, and host payout.
-- -------------------------------------------------------
create or replace function set_order_snapshot()
returns trigger as $$
declare
  listing_price int;
  listing_host uuid;
  demo_dual_role_user uuid := '86ab6827-dc53-4a29-b64f-2214f8c461c9';
begin
  select price_cents, host_id
    into listing_price, listing_host
  from listings
  where id = new.listing_id
    and is_active = true;

  if listing_price is null then
    raise exception 'listing % is not available', new.listing_id;
  end if;

  if new.guest_id = listing_host and new.guest_id != demo_dual_role_user then
    raise exception 'host cannot order their own listing';
  end if;

  new.host_id := listing_host;
  new.price_cents := listing_price;
  new.platform_fee_cents := round(listing_price * 0.10)::int;
  new.host_payout_cents := listing_price - new.platform_fee_cents;
  new.status := coalesce(new.status, 'created');

  if auth.role() = 'authenticated' and new.status != 'created' then
    raise exception 'new orders must start as created';
  end if;

  return new;
end;
$$ language plpgsql;

drop trigger if exists order_snapshot_before_insert on orders;
create trigger order_snapshot_before_insert
  before insert on orders
  for each row execute function set_order_snapshot();

-- -------------------------------------------------------
-- Order status transition guard
-- Valid: created->paid->in_progress->delivered->completed
--        any->cancelled (guest or host)
--        delivered->disputed (guest only, demo)
-- -------------------------------------------------------
create or replace function check_order_status_transition()
returns trigger as $$
begin
  -- Money and participants are immutable after order creation.
  if old.listing_id is distinct from new.listing_id
    or old.guest_id is distinct from new.guest_id
    or old.host_id is distinct from new.host_id
    or old.price_cents is distinct from new.price_cents
    or old.platform_fee_cents is distinct from new.platform_fee_cents
    or old.host_payout_cents is distinct from new.host_payout_cents then
    raise exception 'order commercial fields cannot be changed';
  end if;

  -- Server owns lifecycle timestamps.
  new.paid_at := old.paid_at;
  new.delivered_at := old.delivered_at;
  new.completed_at := old.completed_at;

  -- Terminal states: no transitions allowed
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

  -- created: only to paid or cancelled
  if old.status = 'created' and new.status not in ('paid', 'cancelled') then
    raise exception 'created can only transition to paid or cancelled';
  end if;
  if old.status = 'created' and new.status = 'paid' then
    if auth.uid() != old.guest_id then
      raise exception 'only the guest can pay an order';
    end if;
    new.paid_at := now();
  end if;

  -- paid: only to in_progress or cancelled
  if old.status = 'paid' and new.status not in ('in_progress', 'cancelled') then
    raise exception 'paid can only transition to in_progress or cancelled';
  end if;
  if old.status = 'paid' and new.status = 'in_progress' then
    if auth.uid() != old.host_id then
      raise exception 'only the host can start an order';
    end if;
  end if;

  -- in_progress: only to delivered or cancelled
  if old.status = 'in_progress' and new.status not in ('delivered', 'cancelled') then
    raise exception 'in_progress can only transition to delivered or cancelled';
  end if;
  if old.status = 'in_progress' and new.status = 'delivered' then
    if auth.uid() != old.host_id then
      raise exception 'only the host can deliver an order';
    end if;
    new.delivered_at := now();
  end if;

  -- delivered: only to completed or disputed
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

drop trigger if exists order_status_transition on orders;
create trigger order_status_transition
  before update on orders
  for each row execute function check_order_status_transition();

-- -------------------------------------------------------
-- Auto-generate payout when order reaches completed
-- -------------------------------------------------------
create or replace function generate_payout_on_completion()
returns trigger as $$
begin
  if new.status = 'completed' and old.status != 'completed' then
    insert into payouts (order_id, host_id, amount_cents, platform_fee_cents, status, released_at)
    values (
      new.id, new.host_id, new.host_payout_cents, new.platform_fee_cents,
      'released', now()
    );
  end if;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

drop trigger if exists payout_on_completion on orders;
create trigger payout_on_completion
  after update on orders
  for each row execute function generate_payout_on_completion();
