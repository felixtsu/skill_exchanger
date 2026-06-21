-- ============================================================
-- 018_directory_order_messages.sql
-- Private order conversation and external-seller fulfillment path.
-- ============================================================

create table if not exists order_messages (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references orders(id) on delete cascade,
  sender_id uuid not null references profiles(id) on delete cascade,
  body text not null check (
    char_length(trim(body)) between 1 and 2000
  ),
  created_at timestamptz not null default now()
);

create index if not exists order_messages_order_created_idx
  on order_messages(order_id, created_at);

alter table order_messages enable row level security;

create policy "order_messages_participant_read" on order_messages for select
  using (
    exists (
      select 1 from orders
      where orders.id = order_messages.order_id
        and (orders.guest_id = auth.uid() or orders.host_id = auth.uid())
    )
  );

create policy "order_messages_participant_insert" on order_messages for insert
  with check (
    auth.uid() = sender_id
    and exists (
      select 1 from orders
      where orders.id = order_messages.order_id
        and (orders.guest_id = auth.uid() or orders.host_id = auth.uid())
        and orders.status != 'cancelled'
    )
  );

create policy "order_messages_no_update" on order_messages for update
  using (false);
create policy "order_messages_no_delete" on order_messages for delete
  using (false);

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

  if old.status = 'created' then
    if old.settlement_strategy_snapshot = 'external_seller' then
      if new.status != 'in_progress' then
        raise exception 'external seller request can only start or cancel';
      end if;
      if auth.uid() != old.host_id then
        raise exception 'only the host can start an external seller request';
      end if;
    else
      if new.status != 'paid' then
        raise exception 'created can only transition to paid or cancelled';
      end if;
      if auth.uid() != old.guest_id then
        raise exception 'only the guest can pay an order';
      end if;
      new.paid_at := now();
    end if;
  end if;

  if old.status = 'paid' then
    if new.status != 'in_progress' then
      raise exception 'paid can only transition to in_progress or cancelled';
    end if;
    if auth.uid() != old.host_id then
      raise exception 'only the host can start an order';
    end if;
  end if;

  if old.status = 'in_progress' then
    if new.status != 'delivered' then
      raise exception 'in_progress can only transition to delivered or cancelled';
    end if;
    if auth.uid() != old.host_id then
      raise exception 'only the host can deliver an order';
    end if;
    new.delivered_at := now();
  end if;

  if old.status = 'delivered' then
    if new.status not in ('completed', 'disputed') then
      raise exception 'delivered can only transition to completed or disputed';
    end if;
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
