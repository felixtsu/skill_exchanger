-- ============================================================
-- 007_stripe_checkout.sql
-- Stripe Checkout test-mode integration fields and webhook helper.
-- ============================================================

alter table orders
  add column if not exists stripe_checkout_session_id text,
  add column if not exists stripe_payment_intent_id text,
  add column if not exists stripe_payment_status text;

create index if not exists orders_stripe_checkout_session_id_idx
  on orders(stripe_checkout_session_id);

create or replace function stripe_mark_order_paid(
  p_order_id uuid,
  p_checkout_session_id text,
  p_payment_intent_id text,
  p_payment_status text
)
returns orders
language plpgsql
security definer
set search_path = public
as $$
declare
  current_order orders;
  updated_order orders;
begin
  select * into current_order
  from orders
  where id = p_order_id
  for update;

  if current_order.id is null then
    raise exception 'order % not found', p_order_id;
  end if;

  if current_order.status = 'paid' then
    update orders
    set
      stripe_checkout_session_id = coalesce(stripe_checkout_session_id, p_checkout_session_id),
      stripe_payment_intent_id = coalesce(stripe_payment_intent_id, p_payment_intent_id),
      stripe_payment_status = coalesce(stripe_payment_status, p_payment_status)
    where id = p_order_id
    returning * into updated_order;

    return updated_order;
  end if;

  if current_order.status != 'created' then
    raise exception 'order % cannot be marked paid from status %', p_order_id, current_order.status;
  end if;

  perform set_config('request.jwt.claim.sub', current_order.guest_id::text, true);

  update orders
  set
    status = 'paid',
    stripe_checkout_session_id = p_checkout_session_id,
    stripe_payment_intent_id = p_payment_intent_id,
    stripe_payment_status = p_payment_status
  where id = p_order_id
  returning * into updated_order;

  return updated_order;
end;
$$;

grant execute on function stripe_mark_order_paid(uuid, text, text, text) to service_role;
