-- ============================================================
-- 003_storage.sql
-- Supabase Storage buckets: avatars + deliverables
-- ============================================================

-- -------------------------------------------------------
-- Insert storage buckets (idempotent)
-- -------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'avatars',
  'avatars',
  true,
  5242880,  -- 5MB
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'deliverables',
  'deliverables',
  false,
  52428800,  -- 50MB
  array['application/pdf', 'image/jpeg', 'image/png', 'image/webp', 'application/zip']
)
on conflict (id) do nothing;

-- -------------------------------------------------------
-- Policies on storage.objects
-- -------------------------------------------------------
-- Avatars: anyone can read, authenticated users can upload their own
create policy "avatars_public_read" on storage.objects
  for select using (bucket_id = 'avatars');

create policy "avatars_auth_upload" on storage.objects
  for insert with check (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

create policy "avatars_auth_update" on storage.objects
  for update using (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

-- Deliverables: only guest or host of the order can access
create policy "deliverables_access_by_order" on storage.objects
  for select using (
    bucket_id = 'deliverables'
    and exists (
      select 1 from orders
      where orders.deliverable_url is not null
      and (
        orders.guest_id = auth.uid()
        or orders.host_id = auth.uid()
      )
      and storage.objects.name = split_part(replace(orders.deliverable_url, 'deliverables/', ''), '?', 1)
    )
  );

create policy "deliverables_host_upload" on storage.objects
  for insert with check (
    bucket_id = 'deliverables'
    and auth.uid() is not null
  );
