-- ============================================================
-- 001_init_schema.sql
-- Pro Marketplace: 5 core tables + indexes + RLS
-- ============================================================

-- Enable UUID extension
create extension if not exists "uuid-ossp";

-- -------------------------------------------------------
-- profiles (extends auth.users)
-- -------------------------------------------------------
create table if not exists profiles (
  -- Demo profiles can be seeded before real auth users exist.
  -- Authenticated users still use auth.uid() as their profile id.
  id uuid primary key,
  display_name text not null,
  bio text,
  avatar_url text,

  -- Dual role: every 21days student is both buyer and seller
  is_host boolean not null default true,

  -- Layer A professional certification
  license_no text,
  license_authority text,
  is_verified boolean not null default false,

  created_at timestamptz not null default now()
);

-- -------------------------------------------------------
-- enums
-- -------------------------------------------------------
create type listing_category as enum (
  'legal', 'architecture', 'accounting', 'engineering',
  'coding', 'design', 'writing', 'video', 'language', 'other'
);

create type listing_format as enum ('online', 'in_person', 'deliverable');

create type order_status as enum (
  'created', 'paid', 'in_progress', 'delivered', 'completed', 'disputed', 'cancelled'
);

create type payout_status as enum ('pending', 'released', 'held');

-- -------------------------------------------------------
-- listings
-- -------------------------------------------------------
create table if not exists listings (
  id uuid primary key default gen_random_uuid(),
  host_id uuid not null references profiles(id) on delete cascade,

  title text not null,
  description text not null,
  category listing_category not null,
  format listing_format not null,

  -- Fiverr-style pricing
  price_cents int not null check (price_cents >= 100),
  currency text not null default 'HKD',

  -- Delivery parameters
  delivery_days int not null check (delivery_days between 1 and 60),
  revisions int not null default 1 check (revisions >= 0),

  -- Display
  cover_image_url text,
  is_active boolean not null default true,

  created_at timestamptz not null default now()
);

create index listings_host_id_idx on listings(host_id);
create index listings_category_idx on listings(category);
create index listings_created_at_idx on listings(created_at desc);

-- -------------------------------------------------------
-- orders
-- -------------------------------------------------------
create table if not exists orders (
  id uuid primary key default gen_random_uuid(),

  listing_id uuid not null references listings(id) on delete restrict,
  guest_id uuid not null references profiles(id) on delete restrict,
  host_id uuid not null references profiles(id) on delete restrict,

  -- Fund snapshots (no real payment)
  price_cents int not null check (price_cents >= 100),
  platform_fee_cents int not null check (platform_fee_cents >= 0),
  host_payout_cents int not null check (host_payout_cents >= 0),

  -- State machine
  status order_status not null default 'created',

  -- Timestamps
  created_at timestamptz not null default now(),
  paid_at timestamptz,
  delivered_at timestamptz,
  completed_at timestamptz,

  -- Deliverables (URL -> Supabase Storage)
  deliverable_url text,
  deliverable_note text
);

create index orders_guest_id_idx on orders(guest_id);
create index orders_host_id_idx on orders(host_id);
create index orders_listing_id_idx on orders(listing_id);
create index orders_status_idx on orders(status);

-- -------------------------------------------------------
-- reviews (based on order_id, not listing_id)
-- -------------------------------------------------------
create table if not exists reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references orders(id) on delete cascade,
  reviewer_id uuid not null references profiles(id) on delete cascade,
  reviewee_id uuid not null references profiles(id) on delete cascade,
  rating int not null check (rating between 1 and 5),
  comment text not null,
  created_at timestamptz not null default now(),
  unique (order_id, reviewer_id)
);

-- -------------------------------------------------------
-- payouts (Stripe Connect simulation)
-- -------------------------------------------------------
create table if not exists payouts (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references orders(id) on delete cascade,
  host_id uuid not null references profiles(id) on delete restrict,

  amount_cents int not null check (amount_cents >= 0),
  platform_fee_cents int not null check (platform_fee_cents >= 0),
  status payout_status not null default 'pending',

  released_at timestamptz,
  created_at timestamptz not null default now()
);

-- -------------------------------------------------------
-- RLS: Enable on all tables
-- -------------------------------------------------------
alter table profiles enable row level security;
alter table listings enable row level security;
alter table orders enable row level security;
alter table reviews enable row level security;
alter table payouts enable row level security;

-- -------------------------------------------------------
-- profiles RLS
-- -------------------------------------------------------
create policy "profiles_public_read" on profiles for select using (true);
create policy "profiles_insert_own" on profiles for insert with check (auth.uid() = id);
create policy "profiles_update_own" on profiles for update using (auth.uid() = id);

-- -------------------------------------------------------
-- listings RLS
-- -------------------------------------------------------
create policy "listings_public_read" on listings for select using (is_active = true);
create policy "listings_auth_insert" on listings for insert with check (auth.uid() = host_id);
create policy "listings_host_update" on listings for update using (auth.uid() = host_id);
create policy "listings_host_delete" on listings for delete using (auth.uid() = host_id);

-- -------------------------------------------------------
-- orders RLS
-- -------------------------------------------------------
-- Guest sees own orders; host sees own orders
create policy "orders_participant_read" on orders for select
  using (auth.uid() = guest_id or auth.uid() = host_id);

-- Only guest can create an order
create policy "orders_guest_insert" on orders for insert
  with check (auth.uid() = guest_id);

-- Participants may request updates; 002_triggers.sql enforces the exact
-- transition, actor role, immutable money fields, and server timestamps.
create policy "orders_participant_update" on orders for update
  using (auth.uid() = guest_id or auth.uid() = host_id)
  with check (auth.uid() = guest_id or auth.uid() = host_id);

-- -------------------------------------------------------
-- reviews RLS
-- -------------------------------------------------------
create policy "reviews_public_read" on reviews for select using (true);
create policy "reviews_insert_reviewer" on reviews for insert
  with check (
    auth.uid() = reviewer_id
    and exists (
      select 1 from orders
      where orders.id = order_id
      and orders.status = 'completed'
      and (orders.guest_id = auth.uid() or orders.host_id = auth.uid())
    )
  );
create policy "reviews_no_update" on reviews for update using (false);
create policy "reviews_no_delete" on reviews for delete using (false);

-- -------------------------------------------------------
-- payouts RLS
-- -------------------------------------------------------
create policy "payouts_host_read" on payouts for select using (auth.uid() = host_id);
-- Insert/update only via trigger (no direct access)
create policy "payouts_no_insert" on payouts for insert with check (false);
create policy "payouts_no_update" on payouts for update using (false);
