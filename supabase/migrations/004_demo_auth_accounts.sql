-- ============================================================
-- 004_demo_auth_accounts.sql
-- Workshop demo auth users. These accounts let the demo use normal
-- Supabase Auth + RLS without weakening table policies.
-- ============================================================

create extension if not exists pgcrypto;

do $$
declare
  v_host uuid := 'a0000001-0000-0000-0000-000000000001';
  v_buyer uuid := '86ab6827-dc53-4a29-b64f-2214f8c461c9';
  v_password text := 'DemoPass2606!';
begin
  -- Confirm the buyer account created through Auth signup.
  update auth.users
  set
    email_confirmed_at = coalesce(email_confirmed_at, now()),
    updated_at = now()
  where id = v_buyer;

  insert into auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_app_meta_data,
    raw_user_meta_data,
    created_at,
    updated_at,
    is_anonymous
  )
  values (
    '00000000-0000-0000-0000-000000000000',
    v_host,
    'authenticated',
    'authenticated',
    'host.demo.2606@cubicbird.com',
    crypt(v_password, gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"email":"host.demo.2606@cubicbird.com","email_verified":true,"phone_verified":false}'::jsonb,
    now(),
    now(),
    false
  )
  on conflict (id) do update set
    encrypted_password = excluded.encrypted_password,
    email_confirmed_at = coalesce(auth.users.email_confirmed_at, now()),
    updated_at = now();

  insert into auth.identities (
    provider_id,
    id,
    user_id,
    identity_data,
    provider,
    last_sign_in_at,
    created_at,
    updated_at
  )
  values (
    'host.demo.2606@cubicbird.com',
    v_host,
    v_host,
    jsonb_build_object(
      'sub', v_host::text,
      'email', 'host.demo.2606@cubicbird.com',
      'email_verified', true,
      'phone_verified', false
    ),
    'email',
    now(),
    now(),
    now()
  )
  on conflict (id) do update set
    identity_data = excluded.identity_data,
    updated_at = now();

  insert into profiles (id, display_name, bio, is_host, is_verified)
  values (
    v_buyer,
    'Demo 買家',
    'Workshop demo 買家帳戶',
    false,
    false
  )
  on conflict (id) do update set
    display_name = excluded.display_name,
    bio = excluded.bio,
    is_host = excluded.is_host;
end $$;
