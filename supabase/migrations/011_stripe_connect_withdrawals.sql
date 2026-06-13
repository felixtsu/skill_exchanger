-- ============================================================
-- 011_stripe_connect_withdrawals.sql
-- Platform-first collection, then seller withdrawal via Stripe.
-- ============================================================

alter table profiles
  add column if not exists stripe_account_id text,
  add column if not exists stripe_onboarding_status text not null default 'not_started',
  add column if not exists stripe_charges_enabled boolean not null default false,
  add column if not exists stripe_payouts_enabled boolean not null default false;

create unique index if not exists profiles_stripe_account_id_idx
  on profiles(stripe_account_id)
  where stripe_account_id is not null;

alter table payouts
  add column if not exists currency text not null default 'HKD',
  add column if not exists stripe_account_id text,
  add column if not exists stripe_transfer_id text,
  add column if not exists stripe_transfer_status text,
  add column if not exists withdrawal_requested_at timestamptz,
  add column if not exists failure_reason text;

create index if not exists payouts_host_status_idx
  on payouts(host_id, status);

create index if not exists payouts_stripe_transfer_id_idx
  on payouts(stripe_transfer_id)
  where stripe_transfer_id is not null;

-- Authenticated users can edit their profile, but cannot self-certify
-- or mutate Stripe Connect state. Stripe fields are server-owned.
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
  end if;

  return new;
end;
$$ language plpgsql;

-- Order completion creates withdrawable seller balance, not an immediate
-- payout. "pending" now means available for seller withdrawal.
create or replace function generate_payout_on_completion()
returns trigger as $$
begin
  if new.status = 'completed' and old.status != 'completed' then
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

create or replace function seller_payout_summary(p_host_id uuid)
returns table (
  available_cents bigint,
  paid_out_cents bigint,
  held_cents bigint,
  pending_count bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select
    coalesce(sum(amount_cents) filter (where status = 'pending'), 0)::bigint as available_cents,
    coalesce(sum(amount_cents) filter (where status = 'released'), 0)::bigint as paid_out_cents,
    coalesce(sum(amount_cents) filter (where status = 'held'), 0)::bigint as held_cents,
    count(*) filter (where status = 'pending')::bigint as pending_count
  from payouts
  where host_id = p_host_id
    and auth.uid() = p_host_id;
$$;

grant execute on function seller_payout_summary(uuid) to authenticated;
