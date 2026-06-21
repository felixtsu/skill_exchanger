-- ============================================================
-- 017_cleanup_role_orders_and_reviews.sql
-- Remove dual-role demo residue and make reviews buyer -> seller only.
-- ============================================================

-- Orders hosted by a buyer profile came from the retired dual-role demo.
-- Cascading foreign keys also remove their reviews and payout rows.
delete from orders
where host_id in (
  select id from profiles where is_host = false
);

-- Keep only reviews written by the order buyer about that order's seller.
delete from reviews r
using orders o
where r.order_id = o.id
  and (
    r.reviewer_id is distinct from o.guest_id
    or r.reviewee_id is distinct from o.host_id
  );

drop policy if exists "reviews_insert_reviewer" on reviews;
create policy "reviews_buyer_insert" on reviews for insert
  with check (
    auth.uid() = reviewer_id
    and exists (
      select 1 from orders
      where orders.id = order_id
        and orders.status = 'completed'
        and orders.guest_id = auth.uid()
        and orders.host_id = reviewee_id
    )
  );
