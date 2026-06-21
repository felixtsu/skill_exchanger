-- ============================================================
-- 013_demo_seller_program_accounts.sql
-- Auth accounts for the three seller-program workshop demos.
-- ============================================================

create extension if not exists pgcrypto;

do $$
declare
  demo_password text := 'DemoPass2606!';
  seller record;
begin
  for seller in
    select * from (values
      ('a0000001-0000-0000-0000-000000000001'::uuid, 'host.demo.2606@cubicbird.com'),
      ('a0000002-0000-0000-0000-000000000002'::uuid, 'invite.demo.2606@cubicbird.com'),
      ('a0000003-0000-0000-0000-000000000003'::uuid, 'selfserve.demo.2606@cubicbird.com')
    ) as demo_sellers(id, email)
  loop
    insert into auth.users (
      instance_id,
      id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      confirmation_token,
      recovery_token,
      email_change_token_new,
      email_change,
      raw_app_meta_data,
      raw_user_meta_data,
      created_at,
      updated_at,
      is_anonymous
    )
    values (
      '00000000-0000-0000-0000-000000000000',
      seller.id,
      'authenticated',
      'authenticated',
      seller.email,
      crypt(demo_password, gen_salt('bf', 10)),
      now(),
      '',
      '',
      '',
      '',
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object(
        'sub', seller.id::text,
        'email', seller.email,
        'email_verified', true,
        'phone_verified', false
      ),
      now(),
      now(),
      false
    )
    on conflict (id) do update set
      email = excluded.email,
      encrypted_password = excluded.encrypted_password,
      email_confirmed_at = coalesce(auth.users.email_confirmed_at, now()),
      confirmation_token = '',
      recovery_token = '',
      email_change_token_new = '',
      email_change = '',
      raw_user_meta_data = excluded.raw_user_meta_data,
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
      seller.id::text,
      seller.id,
      seller.id,
      jsonb_build_object(
        'sub', seller.id::text,
        'email', seller.email,
        'email_verified', true,
        'phone_verified', false
      ),
      'email',
      now(),
      now(),
      now()
    )
    on conflict (id) do update set
      provider_id = excluded.provider_id,
      identity_data = excluded.identity_data,
      updated_at = now();
  end loop;
end $$;
