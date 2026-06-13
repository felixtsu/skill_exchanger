-- ============================================================
-- 006_demo_dual_role_self_order.sql
-- Allow only the workshop demo buyer account to act as both buyer and host.
-- Production users remain blocked from ordering their own listings.
-- ============================================================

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
