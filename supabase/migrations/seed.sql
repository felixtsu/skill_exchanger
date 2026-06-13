-- ============================================================
-- seed.sql
-- Pro Marketplace: seed data
-- 5 profiles / 30 listings / 15 orders / 20 reviews / 12 payouts
-- This file seeds public marketplace data. Demo profiles use stable UUIDs
-- and do not require matching auth.users rows.
-- ============================================================

-- -------------------------------------------------------
-- STEP 1: Create auth users (run in Supabase Dashboard)
-- These are placeholder UUIDs - REPLACE with real auth.user IDs
-- after creating users via Supabase Dashboard > Authentication
-- -------------------------------------------------------

-- Host 1: Felix the lawyer (Layer A, verified)
-- Host 2: Sarah the architect (Layer A, verified)
-- Host 3: Marcus the React teacher (Layer B)
-- Host 4: Yuki the Japanese teacher (Layer B)
-- Guest 1: Li Tongxue (dual role, not verified)

-- Authenticated workshop users can still create their own profiles later.

-- -------------------------------------------------------
-- STEP 2: profiles
-- -------------------------------------------------------

-- Use fixed UUIDs for seed stability (replace with real auth user IDs)
do $$
declare
  v_host1 uuid := 'a0000001-0000-0000-0000-000000000001';
  v_host2 uuid := 'a0000002-0000-0000-0000-000000000002';
  v_host3 uuid := 'a0000003-0000-0000-0000-000000000003';
  v_host4 uuid := 'a0000004-0000-0000-0000-000000000004';
  v_guest1 uuid := 'a0000005-0000-0000-0000-000000000005';
begin

  insert into profiles (id, display_name, bio, is_host, license_no, license_authority, is_verified)
  values
    (v_host1, 'Felix 律師', '香港執業律師，專注 SaaS／科技公司法律服務，8 年經驗', true, 'HK-BAR-2018-1234', 'Hong Kong Bar Association', true),
    (v_host2, 'Sarah 建築師', '註冊建築師，香港大學建築系畢業，專注住宅及商業設計', true, 'ARB-HK-0451', 'Architects Registration Board', true),
    (v_host3, 'Marcus 工程師', '全棧工程師，8 年 React/Vue 經驗，曾任職騰訊', true, null, null, false),
    (v_host4, 'Yuki 老師', '日語教師，東京大學日語教育碩士，N1 滿分', true, null, null, false),
    (v_guest1, '李同學', '21days 學員，產品經理，正在學編程', true, null, null, false)
  on conflict (id) do update set
    display_name = excluded.display_name,
    bio = excluded.bio,
    is_host = excluded.is_host,
    license_no = excluded.license_no,
    license_authority = excluded.license_authority,
    is_verified = excluded.is_verified;

  -- -------------------------------------------------------
  -- STEP 3: listings (30 total: 15 Layer A + 15 Layer B)
  -- -------------------------------------------------------

  -- Layer A: Legal (host1)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host1, 'SaaS 合約審閱', '專業審閱 SaaS 服務協議、訂閱合約，識別風險點並提供修改建議', 'legal', 'deliverable', 300000, 5, 2),
    (gen_random_uuid(), v_host1, '股權激勵計劃法律意見', '審閱 ESOP／Vesting 協議合法性，配合香港公司法要求', 'legal', 'online', 500000, 7, 1),
    (gen_random_uuid(), v_host1, '私隱政策撰寫', '符合 GDPR 及香港 PDPO 的私隱政策，3 日內交付', 'legal', 'deliverable', 200000, 3, 3),
    (gen_random_uuid(), v_host1, '融資法律盡調', 'A 輪前公司法律盡職調查，核查合約／IP／勞工法合規', 'legal', 'online', 800000, 14, 1)
  on conflict (id) do update set title = excluded.title;

  -- Layer A: Architecture (host2)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host2, '住宅設計方案', '兩房／三房住宅平面圖 + 3D 效果圖，包含物料建議', 'architecture', 'deliverable', 1500000, 21, 3),
    (gen_random_uuid(), v_host2, '商舖店面設計', '零售店舖／咖啡店室內設計，符合香港消防及建築條例', 'architecture', 'deliverable', 2000000, 30, 2),
    (gen_random_uuid(), v_host2, '建築設計諮詢', '香港建築法規諮詢，分析 BCO 審批要點', 'architecture', 'online', 50000, 1, 1),
    (gen_random_uuid(), v_host2, '辦公室空間規劃', '200-500 sqft 辦公室布局方案，提升空間使用率', 'architecture', 'deliverable', 800000, 14, 2)
  on conflict (id) do update set title = excluded.title;

  -- Layer A: Accounting (use host1 for demo, same legal user)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host1, '香港公司審計報告', '年度審計，符合香港會計準則，3 個工作周完成', 'accounting', 'online', 600000, 21, 1),
    (gen_random_uuid(), v_host1, '稅務籌劃諮詢', '香港利得稅豁免及合規建議，適合初創公司', 'accounting', 'online', 300000, 3, 2)
  on conflict (id) do update set title = excluded.title;

  -- Layer A: Engineering (use host1 for demo)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host1, '建築工程合規審查', '香港建築條例（BOVO）合規檢查，提交審批文件', 'engineering', 'in_person', 1000000, 30, 1)
  on conflict (id) do update set title = excluded.title;

  -- Layer B: Coding (host3)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host3, 'React 入門班', '8 節課由零開始上手 React + Hooks，包含代碼審閱', 'coding', 'online', 50000, 8, 0),
    (gen_random_uuid(), v_host3, 'Flutter App 訂製開發', '全棧協助開發 Flutter App，可交付 Web／iOS／Android demo 代碼', 'coding', 'online', 500000, 30, 2),
    (gen_random_uuid(), v_host3, '代碼審閱服務', '專業工程師幫你 review 代碼，提供改進建議', 'coding', 'online', 15000, 1, 1),
    (gen_random_uuid(), v_host3, 'Next.js 網站搭建', '用 Next.js + TailwindCSS 搭建你的作品集網站', 'coding', 'deliverable', 300000, 14, 3),
    (gen_random_uuid(), v_host3, 'API 設計與實作', 'REST/GraphQL API 設計及後端實作，使用 Node.js', 'coding', 'online', 200000, 10, 2)
  on conflict (id) do update set title = excluded.title;

  -- Layer B: Design (use host3)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host3, 'Logo 設計', '專業設計師打造品牌標識，交付 AI／PDF／SVG', 'design', 'deliverable', 100000, 7, 3),
    (gen_random_uuid(), v_host3, 'UI/UX 設計方案', '手機 App UI 設計，包含 Figma 原始檔', 'design', 'deliverable', 300000, 14, 2),
    (gen_random_uuid(), v_host3, '社交媒體配圖', 'Instagram／小紅書配圖模板，一套 10 張', 'design', 'deliverable', 50000, 3, 2),
    (gen_random_uuid(), v_host3, 'PPT 美化服務', '商業簡報專業美化，中英文均可', 'design', 'deliverable', 80000, 2, 2)
  on conflict (id) do update set title = excluded.title;

  -- Layer B: Writing (use host3)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host3, '商業計劃書', '專業 BP 撰寫，VC 格式，包含財務預測', 'writing', 'deliverable', 200000, 7, 2),
    (gen_random_uuid(), v_host3, '公眾號文章代筆', '專業文案，聚焦科技／創業題材，包含 SEO 優化', 'writing', 'online', 50000, 2, 1),
    (gen_random_uuid(), v_host3, '短片腳本', '抖音／小紅書短片腳本，15-60 秒，包含分鏡', 'writing', 'deliverable', 30000, 1, 2)
  on conflict (id) do update set title = excluded.title;

  -- Layer B: Video (use host3)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host3, '產品演示影片', 'App／網站演示影片，2 分鐘，包含配音及字幕', 'video', 'deliverable', 150000, 10, 2),
    (gen_random_uuid(), v_host3, '影片剪輯服務', 'Raw footage 轉成精美短片，加入字幕及背景音樂', 'video', 'deliverable', 80000, 5, 2)
  on conflict (id) do update set title = excluded.title;

  -- Layer B: Language (host4)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host4, '日語 N3 備考班', '12 節課覆蓋 N3 語法 + 真題訓練，通過率 90%+', 'language', 'online', 80000, 12, 0),
    (gen_random_uuid(), v_host4, '日語口語陪練', '1 對 1 日語口語練習，Zoom 網上上課，30 分鐘／節', 'language', 'online', 15000, 4, 0),
    (gen_random_uuid(), v_host4, '日語商務電郵', '幫你撰寫日語商務電郵，符合日本商務禮儀', 'language', 'deliverable', 30000, 2, 1),
    (gen_random_uuid(), v_host4, '英文 CV 修改', '專業英文履歷修改，ATS 優化，2 個工作日交付', 'language', 'online', 50000, 2, 2),
    (gen_random_uuid(), v_host4, '普通話拼音教學', '普通話聲調糾正，講解拼音規則，適合留學生', 'language', 'online', 20000, 4, 0)
  on conflict (id) do update set title = excluded.title;

  -- Layer B: Other (host3)
  insert into listings (id, host_id, title, description, category, format, price_cents, delivery_days, revisions)
  values
    (gen_random_uuid(), v_host3, 'Excel VBA 自動化', '用 VBA 幫你自動化重複性 Excel 任務', 'other', 'deliverable', 100000, 7, 2),
    (gen_random_uuid(), v_host3, 'Notion 模板訂製', '按照你的工作流訂製 Notion 模板', 'other', 'online', 50000, 3, 2)
  on conflict (id) do update set title = excluded.title;

  -- -------------------------------------------------------
  -- STEP 4: orders (15 total, various statuses)
  -- -------------------------------------------------------

  -- 5 completed orders (trigger auto-generates payouts)
  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at, completed_at)
  select
    'b0000001-0000-0000-0000-000000000001'::uuid,
    l.id,
    v_guest1,
    v_host1,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'completed',
    now() - interval '30 days',
    now() - interval '29 days',
    now() - interval '25 days',
    now() - interval '20 days'
  from listings l where l.title = 'SaaS 合約審閱' and l.host_id = v_host1
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at, completed_at)
  select
    'b0000002-0000-0000-0000-000000000002'::uuid,
    l.id,
    v_guest1,
    v_host2,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'completed',
    now() - interval '25 days',
    now() - interval '24 days',
    now() - interval '20 days',
    now() - interval '15 days'
  from listings l where l.title = '商舖店面設計' and l.host_id = v_host2
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at, completed_at)
  select
    'b0000003-0000-0000-0000-000000000003'::uuid,
    l.id,
    v_guest1,
    v_host3,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'completed',
    now() - interval '20 days',
    now() - interval '19 days',
    now() - interval '15 days',
    now() - interval '10 days'
  from listings l where l.title = 'React 入門班' and l.host_id = v_host3
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at, completed_at)
  select
    'b0000004-0000-0000-0000-000000000004'::uuid,
    l.id,
    v_guest1,
    v_host3,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'completed',
    now() - interval '15 days',
    now() - interval '14 days',
    now() - interval '10 days',
    now() - interval '5 days'
  from listings l where l.title = 'Logo 設計' and l.host_id = v_host3
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at, completed_at)
  select
    'b0000005-0000-0000-0000-000000000005'::uuid,
    l.id,
    v_guest1,
    v_host4,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'completed',
    now() - interval '10 days',
    now() - interval '9 days',
    now() - interval '5 days',
    now() - interval '2 days'
  from listings l where l.title = '日語 N3 備考班' and l.host_id = v_host4
  on conflict (id) do nothing;

  -- 3 delivered (awaiting guest acceptance)
  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at)
  select
    'b0000006-0000-0000-0000-000000000006'::uuid,
    l.id,
    v_guest1,
    v_host1,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'delivered',
    now() - interval '7 days',
    now() - interval '6 days',
    now() - interval '2 days'
  from listings l where l.title = '股權激勵計劃法律意見' and l.host_id = v_host1
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at)
  select
    'b0000007-0000-0000-0000-000000000007'::uuid,
    l.id,
    v_guest1,
    v_host3,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'delivered',
    now() - interval '5 days',
    now() - interval '4 days',
    now() - interval '1 day'
  from listings l where l.title = 'Next.js 網站搭建' and l.host_id = v_host3
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at)
  select
    'b0000008-0000-0000-0000-000000000008'::uuid,
    l.id,
    v_guest1,
    v_host2,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'delivered',
    now() - interval '4 days',
    now() - interval '3 days',
    now() - interval '1 day'
  from listings l where l.title = '辦公室空間規劃' and l.host_id = v_host2
  on conflict (id) do nothing;

  -- 2 in_progress (host is working)
  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at)
  select
    'b0000009-0000-0000-0000-000000000009'::uuid,
    l.id,
    v_guest1,
    v_host3,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'in_progress',
    now() - interval '3 days',
    now() - interval '2 days'
  from listings l where l.title = 'Flutter App 訂製開發' and l.host_id = v_host3
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at)
  select
    'b0000010-0000-0000-0000-000000000010'::uuid,
    l.id,
    v_guest1,
    v_host1,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'in_progress',
    now() - interval '2 days',
    now() - interval '1 day'
  from listings l where l.title = '融資法律盡調' and l.host_id = v_host1
  on conflict (id) do nothing;

  -- 2 paid (awaiting host to start)
  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at)
  select
    'b0000011-0000-0000-0000-000000000011'::uuid,
    l.id,
    v_guest1,
    v_host4,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'paid',
    now() - interval '1 day',
    now() - interval '12 hours'
  from listings l where l.title = '日語口語陪練' and l.host_id = v_host4
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at)
  select
    'b0000012-0000-0000-0000-000000000012'::uuid,
    l.id,
    v_guest1,
    v_host3,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'paid',
    now() - interval '6 hours',
    now() - interval '3 hours'
  from listings l where l.title = 'UI/UX 設計方案' and l.host_id = v_host3
  on conflict (id) do nothing;

  -- 2 created (awaiting payment)
  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at)
  select
    'b0000013-0000-0000-0000-000000000013'::uuid,
    l.id,
    v_guest1,
    v_host1,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'created',
    now() - interval '2 hours'
  from listings l where l.title = '香港公司審計報告' and l.host_id = v_host1
  on conflict (id) do nothing;

  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at)
  select
    'b0000014-0000-0000-0000-000000000014'::uuid,
    l.id,
    v_guest1,
    v_host2,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'created',
    now() - interval '1 hour'
  from listings l where l.title = '建築設計諮詢' and l.host_id = v_host2
  on conflict (id) do nothing;

  -- 1 disputed (demo state machine)
  insert into orders (id, listing_id, guest_id, host_id, price_cents, platform_fee_cents, host_payout_cents, status, created_at, paid_at, delivered_at)
  select
    'b0000015-0000-0000-0000-000000000015'::uuid,
    l.id,
    v_guest1,
    v_host3,
    l.price_cents,
    (l.price_cents * 0.10)::int,
    (l.price_cents * 0.90)::int,
    'disputed',
    now() - interval '8 days',
    now() - interval '7 days',
    now() - interval '3 days'
  from listings l where l.title = '商業計劃書' and l.host_id = v_host3
  on conflict (id) do nothing;

  -- -------------------------------------------------------
  -- STEP 5: reviews (20 reviews for completed orders)
  -- -------------------------------------------------------

  insert into reviews (order_id, reviewer_id, reviewee_id, rating, comment)
  values
    ('b0000001-0000-0000-0000-000000000001'::uuid, v_guest1, v_host1, 5, 'Felix 非常專業，審完合約發現 3 個風險點，值得推薦！'),
    ('b0000002-0000-0000-0000-000000000002'::uuid, v_guest1, v_host2, 5, 'Sarah 的設計好有創意，完全超出預期，好滿意！'),
    ('b0000003-0000-0000-0000-000000000003'::uuid, v_guest1, v_host3, 5, 'Marcus 講得好清楚，8 節課帶我入門 React，多謝！'),
    ('b0000004-0000-0000-0000-000000000004'::uuid, v_guest1, v_host3, 4, 'Logo 設計得好靚，顏色配搭我好鍾意，改一次就滿意'),
    ('b0000005-0000-0000-0000-000000000005'::uuid, v_guest1, v_host4, 5, 'Yuki 老師發音好標準，備考 N3 信心大增！'),
    -- Host reviews
    ('b0000001-0000-0000-0000-000000000001'::uuid, v_host1, v_guest1, 5, '客人溝通清晰，回覆快，合作愉快！'),
    ('b0000002-0000-0000-0000-000000000002'::uuid, v_host2, v_guest1, 4, '需求清晰，付款爽快，下次都願意合作'),
    ('b0000003-0000-0000-0000-000000000003'::uuid, v_host3, v_guest1, 5, '學員好認真學，功課完成度高'),
    ('b0000004-0000-0000-0000-000000000004'::uuid, v_host3, v_guest1, 5, '溝通高效，對設計方向描述得好清楚'),
    ('b0000005-0000-0000-0000-000000000005'::uuid, v_host4, v_guest1, 5, '準時上課，積極提問，效果好好'),
    -- Extra reviews from other demo guests (using host3 as another guest)
    ('b0000002-0000-0000-0000-000000000002'::uuid, v_host3, v_host2, 5, '商業空間設計非常專業，完全符合我間咖啡店需要！'),
    ('b0000003-0000-0000-0000-000000000003'::uuid, v_host4, v_host3, 4, 'React 講得好有系統，終於搞懂 Hooks'),
    ('b0000001-0000-0000-0000-000000000001'::uuid, v_host4, v_host1, 5, '合約審閱非常仔細，學到好多'),
    ('b0000005-0000-0000-0000-000000000005'::uuid, v_host2, v_host4, 4, '日語課好生動，口語進步明顯'),
    ('b0000004-0000-0000-0000-000000000004'::uuid, v_host2, v_host3, 5, '設計感好強，客人好鍾意！'),
    ('b0000003-0000-0000-0000-000000000003'::uuid, v_host1, v_host3, 5, '代碼質素高，註解寫得清楚'),
    ('b0000002-0000-0000-0000-000000000002'::uuid, v_host1, v_host2, 5, '設計符合消防規範，審批順利通過'),
    ('b0000001-0000-0000-0000-000000000001'::uuid, v_host3, v_host1, 4, '法律意見好專業，融資談判用得上'),
    ('b0000005-0000-0000-0000-000000000005'::uuid, v_host3, v_host4, 5, 'N3 備考課程體系完整，性價比高')
  on conflict (order_id, reviewer_id) do nothing;

  -- -------------------------------------------------------
  -- STEP 6: payouts
  -- -------------------------------------------------------

  -- These rows represent the payout ledger for seeded historical orders.
  -- Runtime app transitions generate new payout rows automatically.
  insert into payouts (order_id, host_id, amount_cents, platform_fee_cents, status, released_at)
  values
    ('b0000001-0000-0000-0000-000000000001'::uuid, v_host1, 270000, 30000, 'released', now() - interval '20 days'),
    ('b0000002-0000-0000-0000-000000000002'::uuid, v_host2, 1800000, 200000, 'released', now() - interval '15 days'),
    ('b0000003-0000-0000-0000-000000000003'::uuid, v_host3, 45000, 5000, 'released', now() - interval '10 days'),
    ('b0000004-0000-0000-0000-000000000004'::uuid, v_host3, 90000, 10000, 'released', now() - interval '5 days'),
    ('b0000005-0000-0000-0000-000000000005'::uuid, v_host4, 72000, 8000, 'released', now() - interval '2 days'),
    -- pending payouts (in progress)
    ('b0000009-0000-0000-0000-000000000009'::uuid, v_host3, 450000, 50000, 'pending', null),
    ('b0000010-0000-0000-0000-000000000010'::uuid, v_host1, 720000, 80000, 'pending', null)
  on conflict do nothing;

end $$;
