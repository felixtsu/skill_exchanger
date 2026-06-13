-- ============================================================
-- 005_fix_demo_host_auth.sql
-- Rebuild only the workshop host demo auth account.
-- ============================================================

create extension if not exists pgcrypto;

do $$
declare
  v_host uuid := 'a0000001-0000-0000-0000-000000000001';
  v_password text := 'DemoPass2606!';
begin
  delete from auth.identities where user_id = v_host;
  delete from auth.users where id = v_host;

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
  );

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
  );
end $$;
