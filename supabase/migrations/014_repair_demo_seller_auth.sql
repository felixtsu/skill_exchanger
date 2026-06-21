-- ============================================================
-- 014_repair_demo_seller_auth.sql
-- Normalize SQL-seeded demo accounts to the shape GoTrue creates.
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
    update auth.users
    set
      encrypted_password = crypt(demo_password, gen_salt('bf', 10)),
      email_confirmed_at = coalesce(email_confirmed_at, now()),
      raw_app_meta_data = '{"provider":"email","providers":["email"]}'::jsonb,
      raw_user_meta_data = jsonb_build_object(
        'sub', seller.id::text,
        'email', seller.email,
        'email_verified', true,
        'phone_verified', false
      ),
      updated_at = now()
    where id = seller.id
      and email = seller.email;

    update auth.identities
    set
      provider_id = seller.id::text,
      identity_data = jsonb_build_object(
        'sub', seller.id::text,
        'email', seller.email,
        'email_verified', true,
        'phone_verified', false
      ),
      updated_at = now()
    where user_id = seller.id
      and provider = 'email';
  end loop;
end $$;
